import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/routes.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/records.dart';
import '../../../data/repositories/trip_overlay.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/core_providers.dart';
import '../../providers/records_providers.dart';
import '../../providers/trip_providers.dart';
import '../../widgets/crew_form.dart';
import '../../widgets/labels.dart';
import '../../widgets/record_widgets.dart';
import '../../widgets/trip_widgets.dart';

/// Their requests for an alternate vehicle: waiting, approved (which bus runs
/// instead, how many trips changed), rejected, withdrawn or closed.
class VehicleChangeScreen extends ConsumerWidget {
  const VehicleChangeScreen({super.key});

  Future<void> _withdraw(BuildContext context, WidgetRef ref, VehicleChange v) async {
    final l = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(l.withdrawRequest, style: AppFonts.body(size: 17, weight: FontWeight.w600)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(key: const ValueKey('withdraw-yes'), onPressed: () => Navigator.pop(c, true), child: Text(l.withdraw)),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(recordActionsProvider).cancelVehicleChange(v, label: l.labelVehicleChangeCancel(v.originalCode));
    ref.sendSoon();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final list = ref.watch(crewRequestsProvider).valueOrNull?.vehicleChanges ?? const <VehicleChange>[];
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.vcTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('ask-vehicle'),
        onPressed: () => context.push(Routes.vehicleChangeNew),
        icon: const Icon(Icons.add),
        label: Text(l.askVehicle),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(AppUi.pad, AppUi.pad, AppUi.pad, 96), children: [
        const AsOfNote(),
        const RecordProblems(kinds: {WriteKind.vehicleChange, WriteKind.vehicleChangeCancel}),
        if (list.isEmpty) Padding(padding: const EdgeInsets.only(top: 30), child: Text(l.noVehicleChanges, textAlign: TextAlign.center)),
        for (final v in list)
          Card(
            key: ValueKey('vc-${v.id ?? v.uuid}'),
            margin: const EdgeInsets.only(bottom: AppUi.gap),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text('${v.originalCode} · ${fmtDays(v.from, v.to)}', style: AppFonts.body(size: 17, weight: FontWeight.w800))),
                  if (v.pending) const WaitingIcon(),
                ]),
                const SizedBox(height: 6),
                StatusTag(l.vcStatus(v.status), v.status?.code),
                const SizedBox(height: 4),
                Text(
                  [l.vcWhy(v.reason), if (v.scheduleCodes.isNotEmpty) v.scheduleCodes.join(', '), if (v.remarks.isNotEmpty) v.remarks].join(' · '),
                  style: AppFonts.body(size: 14.5, color: AppColors.ink2),
                ),
                if (v.alternateCode.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      [l.vcRuns(v.alternateCode), if (v.tripsChanged != null && v.tripsChanged! > 0) l.vcTripsChanged(v.tripsChanged!)].join(' · '),
                      style: AppFonts.body(size: 14.5, weight: FontWeight.w700, color: AppColors.primaryDark),
                    ),
                  ),
                if (v.decisionRemarks.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(l.officeSays(v.decisionRemarks), style: AppFonts.body(size: 14.5, weight: FontWeight.w600)),
                  ),
                if (v.canCancel)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(key: ValueKey('withdraw-vc-${v.id ?? v.uuid}'), onPressed: () => _withdraw(context, ref, v), child: Text(l.withdraw)),
                  ),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// Ask for another vehicle: the bus off the road, the days (from today, at
/// most 31), which of its trips (none chosen: all), why.
class VehicleChangeFormScreen extends ConsumerStatefulWidget {
  const VehicleChangeFormScreen({super.key});

  @override
  ConsumerState<VehicleChangeFormScreen> createState() => _VehicleChangeFormScreenState();
}

class _VehicleChangeFormScreenState extends ConsumerState<VehicleChangeFormScreen> {
  late final DateTime _today;
  late DateTime _from, _to;
  int? _vehicleId;
  final Set<int> _schedules = {};
  VehicleChangeRequestReasonCode? _reason;
  final _remarks = TextEditingController();
  bool _showErrors = false, _busy = false;

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)();
    _today = DateTime(now.year, now.month, now.day);
    _from = _today;
    _to = _today;
  }

  @override
  void dispose() {
    _remarks.dispose();
    super.dispose();
  }

  bool get _tooLong => _to.difference(_from).inDays > 30;

  Future<void> _save(CrewRequests r) async {
    final l = AppLocalizations.of(context);
    setState(() => _showErrors = true);
    final v = r.vehicles.where((x) => x.id == _vehicleId).firstOrNull;
    final needRemarks = _reason == VehicleChangeRequestReasonCode.other && _remarks.text.trim().isEmpty;
    if (v == null || _to.isBefore(_from) || _tooLong || _reason == null || needRemarks || _busy) return;
    setState(() => _busy = true);
    await ref.read(recordActionsProvider).askVehicleChange(
          vehicle: v,
          from: _from,
          to: _to,
          schedules: [for (final s in r.schedules) if (_schedules.contains(s.id)) s],
          reason: _reason!,
          remarks: _remarks.text,
          label: l.labelVehicleChange(v.code, fmtDate(_from)),
        );
    ref.sendSoon();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.vcSaved)));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = ref.watch(crewRequestsProvider).valueOrNull ?? const CrewRequests();
    _vehicleId ??= r.vehicles.where((v) => v.mine).firstOrNull?.id;
    final schedules = [for (final s in r.schedules) if (s.vehicleId == _vehicleId) s];
    final last = _today.add(const Duration(days: 60));
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.askVehicle)),
      body: ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
        SectionTitle(l.vcVehicle),
        VehicleChoice(
          vehicles: r.vehicles,
          selected: _vehicleId,
          onSelected: (x) => setState(() {
            _vehicleId = x.id;
            _schedules.clear();
          }),
        ),
        FieldError(_showErrors && _vehicleId == null ? l.chooseVehicle : null),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: DateField(
              buttonKey: const ValueKey('vc-from'),
              label: l.fromLabel,
              value: _from,
              first: _today,
              last: last,
              onChanged: (d) => setState(() {
                _from = d;
                if (_to.isBefore(d)) _to = d;
              }),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DateField(
              buttonKey: const ValueKey('vc-to'),
              label: l.toLabel,
              value: _to,
              first: _today,
              last: last.add(const Duration(days: 30)),
              onChanged: (d) => setState(() => _to = d),
            ),
          ),
        ]),
        FieldError(_showErrors && _to.isBefore(_from) ? l.toBeforeFrom : (_showErrors && _tooLong ? l.vcTooLong : null)),
        if (schedules.isNotEmpty) ...[
          SectionTitle(l.vcTrips),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in schedules)
              FilterChip(
                key: ValueKey('vc-schedule-${s.id}'),
                label: Text('${s.code} · ${s.plannedStart}'),
                selected: _schedules.contains(s.id),
                onSelected: (on) => setState(() => on ? _schedules.add(s.id) : _schedules.remove(s.id)),
              ),
          ]),
        ],
        SectionTitle(l.vcReason),
        ChoiceWrap<VehicleChangeRequestReasonCode>(
          keyPrefix: 'vc-reason',
          values: VehicleChangeRequestReasonCode.values,
          selected: _reason,
          label: l.vcWhy,
          onSelected: (x) => setState(() => _reason = x),
        ),
        FieldError(_showErrors && _reason == null ? l.chooseWhy : null),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('vc-remarks'),
          controller: _remarks,
          maxLength: 300,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: l.remarksLabel,
            counterText: '',
            errorText: _showErrors && _reason == VehicleChangeRequestReasonCode.other && _remarks.text.trim().isEmpty ? l.writeWhy : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 20),
        BigButton(buttonKey: const ValueKey('save-vc'), label: l.send, busy: _busy, onPressed: () => _save(r)),
      ]),
    );
  }
}
