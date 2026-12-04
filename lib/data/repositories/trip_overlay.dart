import 'dart:convert';

import '../../core/enums/transport_enums.g.dart';
import '../../core/services/sync_engine.dart';
import '../../core/utils/formatters.dart';
import '../local/app_database.dart';
import '../models/trip.dart';

/// The kinds of the crew member's writes (OutboxData.kind) and the crew
/// function each one calls (transport_35 and 36).
class WriteKind {
  WriteKind._();
  static const checkIn = 'check_in';
  static const checklist = 'checklist';
  static const start = 'trip_start';
  static const status = 'trip_status';
  static const end = 'trip_end';
  static const expense = 'expense';
  static const event = 'event';
  // the roster (transport_36)
  static const attendance = 'attendance';
  static const stopArrive = 'stop_arrive';
  static const extraRider = 'extra_rider';
  // the crew member's own records (transport_37)
  static const leave = 'leave';
  static const leaveCancel = 'leave_cancel';
  static const fuel = 'fuel';
  static const service = 'service';
  static const serviceUpdate = 'service_update';
  static const vehicleChange = 'vehicle_change';
  static const vehicleChangeCancel = 'vehicle_change_cancel';

  /// The writes about a trip (TripOverlay); the others are the records' (RecordsOverlay).
  static const tripKinds = {checkIn, checklist, start, status, end, expense, event, attendance, stopArrive, extraRider};

  static const rpc = {
    leave: 'tr_crew_leave_save',
    leaveCancel: 'tr_crew_leave_cancel',
    fuel: 'tr_crew_fuel_save',
    service: 'tr_crew_service_save',
    serviceUpdate: 'tr_crew_service_update',
    vehicleChange: 'tr_crew_vehicle_change_save',
    vehicleChangeCancel: 'tr_crew_vehicle_change_cancel',
    checkIn: 'tr_crew_check_in',
    checklist: 'tr_crew_checklist_save',
    start: 'tr_crew_trip_start',
    status: 'tr_crew_trip_status',
    end: 'tr_crew_trip_end',
    expense: 'tr_crew_expense_save',
    event: 'tr_crew_event_save',
    attendance: 'tr_crew_attendance_save',
    stopArrive: 'tr_crew_stop_arrive',
    extraRider: 'tr_crew_extra_rider_add',
  };
}

/// The `p_row` of an outbox row (the crew functions' one parameter besides
/// the token), or null.
Map<String, dynamic>? outboxRow(OutboxData o) {
  try {
    final p = jsonDecode(o.payload);
    if (p is Map && p['p_row'] is Map) return Map<String, dynamic>.from(p['p_row'] as Map);
  } catch (_) {}
  return null;
}

/// The day's trips as the crew member should see them: the phone's copy of
/// the server's answer with their own writes laid over it, in the order they
/// were made, so a trip started with no signal shows as started at once.
///
/// * PENDING writes are laid over and named in Trip.pending.
/// * SYNCED writes are laid over only when sent after the copy was fetched
///   (the server has them, the copy not yet), so nothing flickers back.
/// * FAILED writes are not: the server refused them. They are Trip.problems.
class TripOverlay {
  TripOverlay._();

  static List<Trip> apply(List<Map<String, dynamic>> cached, List<OutboxData> outbox, DateTime? fetchedAt) {
    final byTrip = <int, List<(OutboxData, Map<String, dynamic>)>>{};
    for (final o in [...outbox]..sort((a, b) => a.seq.compareTo(b.seq))) {
      if (!WriteKind.tripKinds.contains(o.kind)) continue; // a fuel fill may name a trip too
      final row = outboxRow(o);
      final id = asInt(row?['trip_id']);
      if (row != null && id != null) byTrip.putIfAbsent(id, () => []).add((o, row));
    }
    return [for (final j in cached) _one(j, byTrip[asInt(j['trip_id'])] ?? const [], fetchedAt)];
  }

  static Trip _one(Map<String, dynamic> server, List<(OutboxData, Map<String, dynamic>)> writes, DateTime? fetchedAt) {
    if (writes.isEmpty) return Trip.fromJson(server);
    final j = Map<String, dynamic>.from(jsonDecode(jsonEncode(server)) as Map);
    final pending = <String>{};
    final problems = <TripProblem>[];
    for (final (o, row) in writes) {
      if (o.state == SyncEngine.failed) {
        problems.add(TripProblem(seq: o.seq, kind: o.kind, label: o.label, message: o.lastError ?? ''));
        continue;
      }
      if (o.state == SyncEngine.synced && (fetchedAt == null || o.doneAt == null || o.doneAt!.isBefore(fetchedAt))) {
        continue; // the copy already has it
      }
      if (o.state == SyncEngine.pending) pending.add(o.kind);
      final at = row['client_at'];
      switch (o.kind) {
        case WriteKind.checkIn:
          j['my_check_in_at'] ??= at;
        case WriteKind.checklist:
          _answers(j, row['items']);
        case WriteKind.start:
          j['status'] = TripStatus.inProgress.code;
          j['actual_start_at'] ??= at;
          j['start_odometer_km'] = row['start_odometer_km'];
          j['my_check_in_at'] ??= at;
        case WriteKind.status:
          j['status'] = row['status'];
          j['status_reason_code'] = row['status_reason_code'];
          j['cancel_reason'] = row['remarks'];
          if (row['status'] == TripStatus.aborted.code) j['actual_end_at'] ??= at;
        case WriteKind.end:
          _answers(j, row['checklist']);
          j['status'] = TripStatus.completed.code;
          j['actual_end_at'] = at;
          j['end_odometer_km'] = row['end_odometer_km'];
          final s = j['start_odometer_km'], e = row['end_odometer_km'];
          if (s is num && e is num) j['running_km'] = e - s;
        case WriteKind.attendance:
          _marks(j, row['marks'], o.state == SyncEngine.pending);
        case WriteKind.stopArrive:
          _arrive(j, asInt(row['stop_id']), at);
        case WriteKind.extraRider:
          _addRider(j, row, o.state == SyncEngine.pending);
      }
    }
    return Trip.fromJson(j, pending: pending, problems: problems);
  }

  static List<dynamic> _list(Map<String, dynamic> j, String key) => (j[key] as List?) ?? (j[key] = <dynamic>[]);

  /// Attendance marks, as the server keeps them: a rider's newer mark (from
  /// another phone, in the server's copy) is not undone by an older one.
  static void _marks(Map<String, dynamic> j, Object? marks, bool pending) {
    if (marks is! List) return;
    for (final m in marks) {
      if (m is! Map) continue;
      final staff = m['kind'] == 'STAFF';
      final list = _list(j, staff ? 'staff_riders' : 'students');
      final i = list.indexWhere((x) {
        if (x is! Map) return false;
        if (staff) return asInt(x['enrollment_id']) == asInt(m['enrollment_id']);
        final id = asInt(m['trip_student_id']), uuid = asText(m['rider_uuid']);
        return (id != null && asInt(x['trip_student_id']) == id) || (uuid.isNotEmpty && asText(x['rider_uuid']) == uuid);
      });
      if (i < 0) continue;
      final x = Map<String, dynamic>.from(list[i] as Map);
      final prev = parseTime(x['marked_client_at']), at = parseTime(m['at']);
      if (prev != null && at != null && prev.isAfter(at)) continue;
      final to = TripStudentStatus.fromCode(m['status']);
      if (to == null) continue;
      final wasOn = x['status'] == TripStudentStatus.boarded.code;
      x['status'] = to.code;
      x['marked_client_at'] = m['at'];
      x['told_before'] = false;
      x['boarded_at'] = switch (to) {
        TripStudentStatus.boarded => wasOn ? (x['boarded_at'] ?? m['at']) : m['at'],
        TripStudentStatus.alighted || TripStudentStatus.returnedToSchool => x['boarded_at'] ?? m['at'],
        _ => null,
      };
      final off = to == TripStudentStatus.alighted || to == TripStudentStatus.returnedToSchool;
      x['alighted_at'] = off ? m['at'] : null;
      x['handed_over_to'] = to == TripStudentStatus.alighted ? m['handed_over_to'] : null;
      x['handover_relation'] = to == TripStudentStatus.alighted ? m['handover_relation'] : null;
      if (pending) x['_pending'] = true;
      list[i] = x;
    }
  }

  /// "Arrived" at a stop: the first time stays.
  static void _arrive(Map<String, dynamic> j, int? stopId, Object? at) {
    final stops = _list(j, 'stops');
    final i = stops.indexWhere((s) => s is Map && asInt(s['stop_id']) == stopId);
    if (i < 0) return;
    final s = Map<String, dynamic>.from(stops[i] as Map);
    if (s['actual_arrival_at'] != null) return;
    s['actual_arrival_at'] = at;
    s['arrival_source'] = TripStopArrivalSource.manual.code;
    if (s['status'] == null || s['status'] == TripStopStatus.pending.code || s['status'] == TripStopStatus.approaching.code) {
      s['status'] = TripStopStatus.arrived.code;
    }
    stops[i] = s;
  }

  /// A rider added on this phone joins the list (named by the write's uuid
  /// until the server gives their place); one already on it takes the uuid,
  /// so marks made by it apply.
  static void _addRider(Map<String, dynamic> j, Map<String, dynamic> row, bool pending) {
    final students = _list(j, 'students');
    final sid = asInt(row['student_id']);
    final i = students.indexWhere((x) => x is Map && asInt(x['student_id']) == sid);
    if (i >= 0) {
      final x = Map<String, dynamic>.from(students[i] as Map);
      if (asText(x['rider_uuid']).isEmpty) x['rider_uuid'] = row['client_uuid'];
      students[i] = x;
      return;
    }
    students.add({
      'rider_uuid': row['client_uuid'],
      'student_id': sid,
      'enrollment_id': row['enrollment_id'],
      'name': row['name'],
      'adm_no': row['adm_no'],
      'class': row['class'],
      'stop_id': row['stop_id'],
      'status': TripStudentStatus.expected.code,
      'rider_type': row['rider_type'],
      'extra_reason': row['extra_reason'],
      if (pending) '_pending': true,
    });
  }

  /// Answers given again replace the earlier ones of the same item.
  static void _answers(Map<String, dynamic> j, Object? items) {
    if (items is! List) return;
    final byItem = {
      for (final a in (j['checklist'] as List? ?? const [])) asInt((a as Map)['item_id']): Map<String, dynamic>.from(a),
    };
    for (final a in items) {
      if (a is Map) byItem[asInt(a['item_id'])] = Map<String, dynamic>.from(a);
    }
    j['checklist'] = byItem.values.toList();
  }
}

/// An expense the crew member entered on this phone, as the trip screen
/// lists it: what it was and, once sent, what the office decided.
class ExpenseEntry {
  final int seq;
  final String state; // the outbox row's: PENDING, FAILED, SYNCED
  final TripExpenseType? type;
  final double amount;
  final String remarks, error;
  final TripExpenseApprovalStatus? approval;
  final DateTime createdAt;

  const ExpenseEntry({
    required this.seq,
    required this.state,
    required this.type,
    required this.amount,
    required this.createdAt,
    this.remarks = '',
    this.error = '',
    this.approval,
  });

  /// The trip's expenses entered on this phone in the last week (sent ones
  /// stay a week in the outbox), oldest first.
  static List<ExpenseEntry> ofTrip(int tripId, List<OutboxData> outbox) {
    final out = <ExpenseEntry>[];
    for (final o in [...outbox]..sort((a, b) => a.seq.compareTo(b.seq))) {
      if (o.kind != WriteKind.expense) continue;
      final row = outboxRow(o);
      if (row == null || asInt(row['trip_id']) != tripId) continue;
      Map<String, dynamic>? res;
      try {
        res = o.result == null ? null : Map<String, dynamic>.from(jsonDecode(o.result!) as Map);
      } catch (_) {}
      out.add(ExpenseEntry(
        seq: o.seq,
        state: o.state,
        type: TripExpenseType.fromCode(row['expense_type']),
        amount: (row['amount'] as num?)?.toDouble() ?? 0,
        remarks: asText(row['remarks']),
        error: o.lastError ?? '',
        approval: TripExpenseApprovalStatus.fromCode(res?['approval_status']),
        createdAt: o.createdAt,
      ));
    }
    return out;
  }
}
