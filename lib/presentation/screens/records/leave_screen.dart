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

/// Their leave: applied (waiting for the office), approved, rejected (with
/// the office's words) or withdrawn. One waiting can be withdrawn.
class LeaveScreen extends ConsumerWidget {
  const LeaveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final leaves = ref.watch(crewRequestsProvider).valueOrNull?.leaves ?? const <LeaveEntry>[];
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.leaveTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('apply-leave'),
        onPressed: () => context.push(Routes.leaveNew),
        icon: const Icon(Icons.add),
        label: Text(l.applyLeave),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(AppUi.pad, AppUi.pad, AppUi.pad, 96), children: [
        const AsOfNote(),
        const RecordProblems(kinds: {WriteKind.leave, WriteKind.leaveCancel}),
        if (leaves.isEmpty) Padding(padding: const EdgeInsets.only(top: 30), child: Text(l.noLeave, textAlign: TextAlign.center)),
        for (final x in leaves) _LeaveCard(leave: x),
      ]),
    );
  }
}

class _LeaveCard extends ConsumerWidget {
  final LeaveEntry leave;
  const _LeaveCard({required this.leave});

  Future<void> _withdraw(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(l.withdrawLeave, style: AppFonts.body(size: 17, weight: FontWeight.w600)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(key: const ValueKey('withdraw-yes'), onPressed: () => Navigator.pop(c, true), child: Text(l.withdraw)),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(recordActionsProvider).cancelLeave(leave, label: l.labelLeaveCancel(fmtDate(leave.from)));
    ref.sendSoon();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final x = leave;
    return Card(
      key: ValueKey('leave-${x.id ?? x.uuid}'),
      margin: const EdgeInsets.only(bottom: AppUi.gap),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(fmtDays(x.from, x.to), style: AppFonts.body(size: 17, weight: FontWeight.w800))),
            if (x.pending) const WaitingIcon(),
          ]),
          const SizedBox(height: 6),
          StatusTag(l.leaveStatus(x.status, takenBack: x.takenBack), x.status?.code),
          const SizedBox(height: 4),
          Text('${l.leaveKind(x.type)} · ${x.halfDay ? l.halfDay : l.leaveDays(x.days)}${x.reason.isEmpty ? '' : ' · ${x.reason}'}',
              style: AppFonts.body(size: 14.5, color: AppColors.ink2)),
          if (x.decisionRemarks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(l.officeSays(x.decisionRemarks), style: AppFonts.body(size: 14.5, weight: FontWeight.w600)),
            ),
          if (x.canCancel)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(key: ValueKey('withdraw-${x.id ?? x.uuid}'), onPressed: () => _withdraw(context, ref), child: Text(l.withdraw)),
            ),
        ]),
      ),
    );
  }
}

/// Apply for leave: the days (a half day is one day), the kind, why.
class LeaveFormScreen extends ConsumerStatefulWidget {
  const LeaveFormScreen({super.key});

  @override
  ConsumerState<LeaveFormScreen> createState() => _LeaveFormScreenState();
}

class _LeaveFormScreenState extends ConsumerState<LeaveFormScreen> {
  late DateTime _from, _to;
  late final DateTime _today;
  bool _half = false, _showErrors = false, _busy = false;
  StaffLeaveType? _type;
  final _reason = TextEditingController();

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
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    setState(() => _showErrors = true);
    if (_to.isBefore(_from) || _type == null || _reason.text.trim().isEmpty || (_half && _to != _from) || _busy) return;
    setState(() => _busy = true);
    await ref.read(recordActionsProvider).applyLeave(
        from: _from, to: _to, type: _type!, halfDay: _half, reason: _reason.text, label: l.labelLeave(fmtDate(_from), fmtDate(_to)));
    ref.sendSoon();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.leaveApplied)));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final first = _today.subtract(const Duration(days: 30)), last = _today.add(const Duration(days: 180));
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.applyLeave)),
      body: ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
        Row(children: [
          Expanded(
            child: DateField(
              buttonKey: const ValueKey('leave-from'),
              label: l.fromLabel,
              value: _from,
              first: first,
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
              buttonKey: const ValueKey('leave-to'),
              label: l.toLabel,
              value: _to,
              first: first,
              last: last,
              onChanged: (d) => setState(() => _to = d),
            ),
          ),
        ]),
        FieldError(_showErrors && _to.isBefore(_from) ? l.toBeforeFrom : null),
        SwitchListTile(
          key: const ValueKey('half-day'),
          contentPadding: EdgeInsets.zero,
          value: _half,
          onChanged: (v) => setState(() => _half = v),
          title: Text(l.halfDay, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
        ),
        FieldError(_showErrors && _half && _to != _from ? l.halfDayOneDay : null),
        SectionTitle(l.leaveType),
        ChoiceWrap<StaffLeaveType>(
          keyPrefix: 'leave-type',
          values: StaffLeaveType.values,
          selected: _type,
          label: l.leaveKind,
          onSelected: (t) => setState(() => _type = t),
        ),
        FieldError(_showErrors && _type == null ? l.chooseLeaveType : null),
        const SizedBox(height: 14),
        TextField(
          key: const ValueKey('leave-reason'),
          controller: _reason,
          maxLength: 300,
          minLines: 1,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: l.leaveReason,
            counterText: '',
            errorText: _showErrors && _reason.text.trim().isEmpty ? l.writeWhy : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 20),
        BigButton(buttonKey: const ValueKey('save-leave'), label: l.send, busy: _busy, onPressed: _save),
      ]),
    );
  }
}
