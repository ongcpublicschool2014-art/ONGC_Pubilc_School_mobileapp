import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/records.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/core_providers.dart';
import '../../providers/records_providers.dart';
import '../../widgets/labels.dart';
import '../../widgets/trip_widgets.dart';

/// Their month (master prompt, "my records"): km driven and trips done, km
/// by month, the month's trips, their expenses and what the office decided,
/// and their documents' expiry dates (red when 30 days or less are left).
/// It needs signal the first time; then the copy kept shows without.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  late final DateTime _thisMonth;
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)();
    _thisMonth = DateTime(now.year, now.month);
    _month = _thisMonth;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final key = DateFormat('yyyy-MM').format(_month);
    final async = ref.watch(historyProvider(key));
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.monthTitle)),
      body: ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
        Row(children: [
          IconButton(
            key: const ValueKey('month-back'),
            onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(DateFormat('MMMM yyyy').format(_month), key: const ValueKey('month-name'), textAlign: TextAlign.center,
                style: AppFonts.heading(size: 20)),
          ),
          IconButton(
            key: const ValueKey('month-next'),
            onPressed: _month == _thisMonth ? null : () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
            icon: const Icon(Icons.chevron_right),
          ),
        ]),
        ...async.when(
          loading: () => [const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))],
          error: (_, _) => [Text(l.historyNone)],
          data: (r) => r.history == null ? [Padding(padding: const EdgeInsets.only(top: 20), child: Text(l.historyNone, key: const ValueKey('history-none')))] : _body(l, r.history!, r.offline),
        ),
      ]),
    );
  }

  List<Widget> _body(AppLocalizations l, CrewHistory h, bool offline) => [
        if (offline)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(l.historyOffline, key: const ValueKey('history-offline'), style: AppFonts.body(size: 14, color: AppColors.ink2, weight: FontWeight.w600)),
          ),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const Icon(Icons.speed, color: AppColors.primary, size: 34),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.kmDriven(fmtKm(h.km)), key: const ValueKey('month-km'), style: AppFonts.heading(size: 22)),
                  Text(l.tripsDone(h.tripsDone), style: AppFonts.body(size: 15, color: AppColors.ink2)),
                ]),
              ),
            ]),
          ),
        ),
        if (h.documents.isNotEmpty) ...[
          SectionTitle(l.myDocuments),
          for (final d in h.documents)
            ListTile(
              key: ValueKey('doc-${d.type?.code}'),
              contentPadding: EdgeInsets.zero,
              leading: Icon(d.daysLeft < 0 ? Icons.error : (d.daysLeft <= 30 ? Icons.warning_amber : Icons.badge_outlined),
                  color: d.daysLeft <= 30 ? AppColors.coral : AppColors.primary),
              title: Text([l.docType(d.type), if (d.number.isNotEmpty) d.number].join(' · '), style: AppFonts.body(size: 16, weight: FontWeight.w700)),
              subtitle: Text(d.daysLeft < 0 ? l.docExpired(fmtDate(d.expiry)) : l.docExpires(fmtDate(d.expiry), d.daysLeft),
                  style: AppFonts.body(size: 14, color: d.daysLeft <= 30 ? AppColors.coralInk : AppColors.ink2, weight: FontWeight.w600)),
            ),
        ],
        if (h.kmMonths.isNotEmpty) ...[
          SectionTitle(l.kmByMonth),
          for (final m in h.kmMonths)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(child: Text(_monthName(m.month), style: AppFonts.body(size: 15.5, weight: FontWeight.w600))),
                Text('${fmtKm(m.km)} km · ${l.tripsDone(m.trips)}', style: AppFonts.body(size: 15, color: AppColors.ink2)),
              ]),
            ),
        ],
        if (h.expenses.isNotEmpty) ...[
          SectionTitle(l.myExpenses),
          for (final e in h.expenses)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(child: Text('${l.approval(e.status)} · ${e.count}', style: AppFonts.body(size: 15.5, weight: FontWeight.w600))),
                Text(fmtRupees(e.amount), style: AppFonts.body(size: 15, weight: FontWeight.w700)),
              ]),
            ),
        ],
        SectionTitle(l.monthTrips),
        if (h.trips.isEmpty) Text(l.noTripsMonth),
        for (final t in h.trips)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text('${fmtDate(t.date)} · ${t.scheduleCode} · ${t.vehicleCode}', style: AppFonts.body(size: 15, weight: FontWeight.w700)),
            subtitle: Text([l.direction(t.direction), l.tripStatus(t.status), if (t.km != null && t.status == TripStatus.completed) '${fmtKm(t.km)} km'].join(' · ')),
          ),
      ];

  static String _monthName(String ym) {
    final d = DateTime.tryParse('$ym-01');
    return d == null ? ym : DateFormat('MMMM yyyy').format(d);
  }
}
