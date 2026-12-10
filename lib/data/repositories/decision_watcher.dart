import 'dart:convert';

import '../../core/services/crew_api.dart';
import '../../core/services/notification_service.dart';
import '../../core/utils/formatters.dart';
import '../../l10n/app_localizations.dart';
import '../local/app_database.dart';
import 'records_repository.dart';
import 'trip_repository.dart';

/// A notice for the crew member.
class Notice {
  final String key, title, body;
  const Notice(this.key, this.title, this.body);

  /// The phone's notification id: the same news is one notification.
  int get id => 1000 + (key.hashCode & 0x7fffffff) % 100000;
}

/// What the office decided since the phone last looked, shown as
/// notifications (master prompt: "push on decision"; decision 9: no
/// Firebase, the news comes with the next fetch):
///
/// * leave approved or not; an alternate vehicle approved or not;
/// * an expense approved, rejected or paid; a fuel or service entry rejected;
/// * one of today's trips run by another bus, or cancelled.
///
/// The phone keeps the last status of each record it saw (KeyValues
/// 'seen-records' and 'seen-trips'); news is a record that was waiting and
/// now is decided. The first look after signing in only remembers.
class DecisionWatcher {
  final AppDatabase db;
  final NoticeShower show;
  final AppLocalizations Function() texts;

  DecisionWatcher({required this.db, required this.show, required this.texts});

  static const recordsKey = 'seen-records', tripsKey = 'seen-trips';

  Future<Map<String, String>?> _load(String key) async {
    final v = await db.getValue(key);
    if (v == null) return null;
    try {
      return Map<String, String>.from(jsonDecode(v) as Map);
    } catch (_) {
      return null;
    }
  }

  Future<List<Notice>> _tell(List<Notice> out) async {
    for (final n in out) {
      await show(n.id, n.title, n.body);
    }
    return out;
  }

  static List<Map<String, dynamic>> _list(Object? v) =>
      [for (final x in (v is List ? v : const [])) if (x is Map) Map<String, dynamic>.from(x)];

  static double _num(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;

  /// The crew member's requests (tr_crew_requests) and, when fetched, their
  /// expenses (tr_crew_expenses).
  Future<List<Notice>> records(Map<String, dynamic> requests, {List<dynamic>? expenses}) async {
    final l = texts();
    final now = <String, String>{};
    final rows = <String, Map<String, dynamic>>{};
    void put(String kind, Map<String, dynamic> j, String idKey, String statusKey) {
      final id = asInt(j[idKey]);
      final st = asText(j[statusKey]);
      if (id == null || st.isEmpty) return;
      now['$kind:$id'] = st;
      rows['$kind:$id'] = j;
    }

    for (final j in _list(requests['leaves'])) {
      put('leave', j, 'staff_leave_id', 'status');
    }
    for (final j in _list(requests['fuel'])) {
      put('fuel', j, 'fuel_log_id', 'verify_status');
    }
    for (final j in _list(requests['services'])) {
      put('service', j, 'service_id', 'verify_status');
    }
    for (final j in _list(requests['vehicle_changes'])) {
      put('vc', j, 'change_id', 'status');
    }
    for (final j in _list(expenses)) {
      put('expense', j, 'expense_id', 'approval_status');
    }
    final before = await _load(recordsKey);
    // expenses not fetched this time: what was seen of them stays
    if (expenses == null && before != null) {
      for (final e in before.entries) {
        if (e.key.startsWith('expense:')) now[e.key] = e.value;
      }
    }
    await db.setValue(recordsKey, jsonEncode(now));
    if (before == null) return const [];
    final out = <Notice>[];
    for (final e in rows.entries) {
      final was = before[e.key];
      final n = _recordNotice(l, e.key, was, now[e.key]!, e.value);
      if (n != null) out.add(n);
    }
    return _tell(out);
  }

  static String _remarks(AppLocalizations l, Object? v) => asText(v).isEmpty ? '' : '\n${l.officeSays(asText(v))}';

  Notice? _recordNotice(AppLocalizations l, String key, String? was, String now, Map<String, dynamic> j) {
    if (was == null || was == now) return null;
    final kind = key.split(':').first;
    final k = '$key:$now';
    switch (kind) {
      case 'leave':
        final days = '${fmtDate(parseTime(j['from_date']))} – ${fmtDate(parseTime(j['to_date']))}';
        // an approved leave the office took back (Daily Trips' Staff Leave)
        if (was == 'APPROVED' && now == 'CANCELLED') {
          return Notice(k, l.noticeLeaveTakenBack, days + _remarks(l, j['decision_remarks']));
        }
        if (was != 'APPLIED' || (now != 'APPROVED' && now != 'REJECTED')) return null;
        return Notice(k, now == 'APPROVED' ? l.noticeLeaveApproved : l.noticeLeaveRejected, days + _remarks(l, j['decision_remarks']));
      case 'fuel':
        if (was != 'PENDING' || now != 'REJECTED') return null;
        return Notice(k, l.noticeFuelRejected,
            '${asText(j['vehicle_code'])} · ${fmtDate(parseTime(j['fill_date']))} · ${fmtRupees(_num(j['amount']))}${_remarks(l, j['verify_remarks'])}');
      case 'service':
        if (was != 'PENDING' || now != 'REJECTED') return null;
        return Notice(k, l.noticeServiceRejected,
            '${asText(j['vehicle_code'])} · ${fmtDate(parseTime(j['service_date']))}${_remarks(l, j['verify_remarks'])}');
      case 'vc':
        if (was != 'REQUESTED' || (now != 'APPROVED' && now != 'REJECTED')) return null;
        final orig = asText(j['original_vehicle_code']);
        final body = now == 'APPROVED' && asText(j['alternate_vehicle_code']).isNotEmpty
            ? l.noticeRunsInstead(asText(j['alternate_vehicle_code']), orig)
            : '$orig · ${fmtDate(parseTime(j['from_date']))}';
        return Notice(k, now == 'APPROVED' ? l.noticeVehicleApproved : l.noticeVehicleRejected, body + _remarks(l, j['decision_remarks']));
      case 'expense':
        final title = switch ((was, now)) {
          ('PENDING', 'APPROVED') => l.noticeExpenseApproved,
          ('PENDING', 'REJECTED') => l.noticeExpenseRejected,
          ('APPROVED', 'REIMBURSED') || ('PENDING', 'REIMBURSED') => l.noticeExpensePaid,
          _ => null,
        };
        if (title == null) return null;
        return Notice(k, title,
            '${fmtRupees(_num(j['amount']))} · ${fmtDate(parseTime(j['expense_date']))}${_remarks(l, j['approver_remarks'])}');
    }
    return null;
  }

  /// The day's trips (tr_crew_trips): run by another bus, or cancelled.
  Future<List<Notice>> trips(List<dynamic> trips) async {
    final l = texts();
    final now = <String, String>{};
    final rows = <String, Map<String, dynamic>>{};
    for (final j in _list(trips)) {
      final id = asInt(j['trip_id']);
      if (id == null) continue;
      now['trip:$id'] = '${asText(j['status'])}|${asText(j['vehicle_code'])}|${asText(j['original_vehicle_code'])}';
      rows['trip:$id'] = j;
    }
    final before = await _load(tripsKey);
    await db.setValue(tripsKey, jsonEncode(now));
    if (before == null) return const [];
    final out = <Notice>[];
    for (final e in rows.entries) {
      final j = e.value;
      final was = before[e.key]?.split('|');
      final name = asText(j['schedule_code']).isEmpty ? asText(j['route_name']) : asText(j['schedule_code']);
      final status = asText(j['status']);
      if (status == 'CANCELLED') {
        if (was != null && was.first != 'CANCELLED') {
          out.add(Notice('${e.key}:cancelled', l.noticeTripCancelled(name), asText(j['cancel_reason'])));
        }
        continue;
      }
      final bus = asText(j['vehicle_code']);
      final usual = asText(j['original_vehicle_code']).isNotEmpty ? asText(j['original_vehicle_code']) : (was != null && was[1] != bus ? was[1] : '');
      final changed = was == null ? asText(j['original_vehicle_code']).isNotEmpty : was[1] != bus && was[1].isNotEmpty;
      if (changed && usual.isNotEmpty && status != 'COMPLETED') {
        out.add(Notice('${e.key}:$bus', l.noticeTripVehicle(name), l.noticeRunsInstead(bus, usual)));
      }
    }
    return _tell(out);
  }

  /// Fetches what the office may have decided, keeps it as the screens'
  /// copy, and shows the news (the background task; the app every few
  /// minutes). Throws ApiError with no signal.
  Future<List<Notice>> check(CrewApi api, String token, String today) async {
    final req = await RecordsRepository(db, api).refresh(token);
    final exp = await api.expenses(token);
    final found = [...await records(req.json, expenses: exp['expenses'] as List? ?? const [])];
    final view = await TripRepository(db, api).refresh(token, today);
    found.addAll(await trips(view.raw));
    return found;
  }
}
