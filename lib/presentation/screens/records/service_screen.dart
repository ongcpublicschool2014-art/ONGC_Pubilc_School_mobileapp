import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/routes.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/trip_rules.dart';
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

/// Problems they reported and services they recorded, with where each
/// stands and the office's check. An open problem is followed up here: to
/// the workshop (the bus is then off the road), done, or cancelled.
class ServiceScreen extends ConsumerWidget {
  const ServiceScreen({super.key});

  Future<void> _followUp(BuildContext context, WidgetRef ref, ServiceEntry s) async {
    final l = AppLocalizations.of(context);
    final step = await showModalBottomSheet<_FollowUp>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FollowUpSheet(service: s, today: ref.read(clockProvider)()),
    );
    if (step == null) return;
    await ref.read(recordActionsProvider).updateService(s,
        to: step.to,
        expectedReady: step.readyBy,
        workshop: step.workshop,
        amount: step.amount,
        billNo: step.billNo,
        label: l.labelServiceUpdate(l.serviceStatus(step.to), s.vehicleCode));
    ref.sendSoon();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final list = ref.watch(crewRequestsProvider).valueOrNull?.services ?? const <ServiceEntry>[];
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.serviceTitle)),
      body: ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
        Row(children: [
          Expanded(
            child: SizedBox(
              height: AppUi.tap,
              child: FilledButton.icon(
                key: const ValueKey('report-problem'),
                onPressed: () => context.push(Routes.serviceNew(record: false)),
                icon: const Icon(Icons.report_problem_outlined),
                label: Text(l.reportProblem),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: AppUi.tap,
              child: OutlinedButton.icon(
                key: const ValueKey('record-service'),
                onPressed: () => context.push(Routes.serviceNew(record: true)),
                icon: const Icon(Icons.build_outlined),
                label: Text(l.recordService),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        const AsOfNote(),
        const RecordProblems(kinds: {WriteKind.service, WriteKind.serviceUpdate}),
        if (list.isEmpty) Padding(padding: const EdgeInsets.only(top: 30), child: Text(l.noServices, textAlign: TextAlign.center)),
        for (final s in list)
          Card(
            key: ValueKey('service-${s.id ?? s.uuid}'),
            margin: const EdgeInsets.only(bottom: AppUi.gap),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text('${l.serviceType(s.type)} · ${s.vehicleCode}', style: AppFonts.body(size: 17, weight: FontWeight.w800))),
                  if (s.pending) const WaitingIcon(),
                ]),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Tag(l.serviceStatus(s.status), key: ValueKey('service-status-${s.id ?? s.uuid}'), fg: AppColors.ink, bg: AppColors.segmentBg),
                  StatusTag(l.checkStatus(s.verify?.code), s.verify?.code),
                ]),
                const SizedBox(height: 6),
                Text(
                  [
                    fmtDate(s.date),
                    if (s.description.isNotEmpty) s.description,
                    if (s.workshop.isNotEmpty) s.workshop,
                    if (s.status == VehicleServiceStatus.inWorkshop && s.expectedReady != null) l.readyBy(fmtDate(s.expectedReady)),
                    if (s.amount != null) fmtRupees(s.amount!),
                  ].join(' · '),
                  style: AppFonts.body(size: 14.5, color: AppColors.ink2),
                ),
                if (s.verifyRemarks.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(l.officeSays(s.verifyRemarks), style: AppFonts.body(size: 14.5, weight: FontWeight.w600)),
                  ),
                if (s.isOpen && s.mine)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: ValueKey('follow-up-${s.id ?? s.uuid}'),
                      onPressed: () => _followUp(context, ref, s),
                      icon: const Icon(Icons.update),
                      label: Text(l.followUp),
                    ),
                  ),
              ]),
            ),
          ),
      ]),
    );
  }
}

typedef _FollowUp = ({VehicleServiceStatus to, DateTime? readyBy, String workshop, double? amount, String billNo});

/// Where an open problem stands now: in the workshop (ready by when, which
/// workshop), done (what it cost, the bill), or cancelled.
class _FollowUpSheet extends StatefulWidget {
  final ServiceEntry service;
  final DateTime today;
  const _FollowUpSheet({required this.service, required this.today});

  @override
  State<_FollowUpSheet> createState() => _FollowUpSheetState();
}

class _FollowUpSheetState extends State<_FollowUpSheet> {
  VehicleServiceStatus? _to;
  late DateTime _ready = DateTime(widget.today.year, widget.today.month, widget.today.day).add(const Duration(days: 1));
  final _workshop = TextEditingController(), _amount = TextEditingController(), _bill = TextEditingController();

  @override
  void dispose() {
    _workshop.dispose();
    _amount.dispose();
    _bill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = widget.service;
    final today = DateTime(widget.today.year, widget.today.month, widget.today.day);
    void done() => Navigator.pop(context, (
          to: _to!,
          readyBy: _to == VehicleServiceStatus.inWorkshop ? _ready : null,
          workshop: _workshop.text,
          amount: double.tryParse(_amount.text.trim()),
          billNo: _bill.text,
        ));
    return Padding(
      padding: EdgeInsets.fromLTRB(AppUi.pad, 0, AppUi.pad, AppUi.pad + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text('${l.serviceType(s.type)} · ${s.vehicleCode}', style: AppFonts.heading(size: 20)),
          const SizedBox(height: 12),
          if (_to == null) ...[
            for (final (to, label) in [
              if (s.status == VehicleServiceStatus.reported) (VehicleServiceStatus.inWorkshop, l.toWorkshop),
              (VehicleServiceStatus.completed, l.markDone),
              (VehicleServiceStatus.cancelled, l.cancelIt),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  height: AppUi.tap,
                  child: OutlinedButton(
                    key: ValueKey('to-${to.name}'),
                    onPressed: () => to == VehicleServiceStatus.cancelled ? Navigator.pop(context, (to: to, readyBy: null, workshop: '', amount: null, billNo: '')) : setState(() => _to = to),
                    child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
          ] else ...[
            if (_to == VehicleServiceStatus.inWorkshop)
              DateField(
                buttonKey: const ValueKey('ready-by'),
                label: l.expectedReady,
                value: _ready,
                first: today,
                last: today.add(const Duration(days: 90)),
                onChanged: (d) => setState(() => _ready = d),
              ),
            TextField(key: const ValueKey('follow-workshop'), controller: _workshop, maxLength: 120,
                decoration: InputDecoration(labelText: l.workshop, counterText: '')),
            if (_to == VehicleServiceStatus.completed) ...[
              TextField(
                key: const ValueKey('follow-amount'),
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                decoration: InputDecoration(labelText: l.serviceAmount),
              ),
              TextField(key: const ValueKey('follow-bill'), controller: _bill, maxLength: 40, decoration: InputDecoration(labelText: l.billNo, counterText: '')),
            ],
            const SizedBox(height: 12),
            BigButton(buttonKey: const ValueKey('save-follow-up'), label: l.send, onPressed: done),
          ],
        ]),
      ),
    );
  }
}

/// Report a problem (what is wrong, a photo) or record a service done (when,
/// the reading, the workshop, the cost, the next one due, the days off the
/// road, the bill).
class ServiceFormScreen extends ConsumerStatefulWidget {
  final bool record;
  const ServiceFormScreen({super.key, required this.record});

  @override
  ConsumerState<ServiceFormScreen> createState() => _ServiceFormScreenState();
}

class _ServiceFormScreenState extends ConsumerState<ServiceFormScreen> {
  final _desc = TextEditingController(), _km = TextEditingController(), _workshop = TextEditingController();
  final _amount = TextEditingController(), _nextKm = TextEditingController(), _down = TextEditingController(), _bill = TextEditingController();
  late final DateTime _today;
  late DateTime _date;
  DateTime? _nextDate;
  int? _vehicleId;
  late VehicleServiceType _type = widget.record ? VehicleServiceType.periodic : VehicleServiceType.repair;
  String? _photo, _billPhoto;
  bool _showErrors = false, _busy = false;

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)();
    _today = DateTime(now.year, now.month, now.day);
    _date = _today;
  }

  @override
  void dispose() {
    for (final c in [_desc, _km, _workshop, _amount, _nextKm, _down, _bill]) {
      c.dispose();
    }
    super.dispose();
  }

  static double? _n(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.'));

  Future<void> _save(List<CrewVehicle> vehicles) async {
    final l = AppLocalizations.of(context);
    setState(() => _showErrors = true);
    final v = vehicles.where((x) => x.id == _vehicleId).firstOrNull;
    if (v == null || (!widget.record && _desc.text.trim().isEmpty) || _busy) return;
    setState(() => _busy = true);
    await ref.read(recordActionsProvider).addService(
          vehicle: v,
          record: widget.record,
          type: _type,
          description: _desc.text,
          date: _date,
          odometer: TripRules.parseKm(_km.text),
          workshop: _workshop.text,
          amount: _n(_amount),
          nextDueDate: _nextDate,
          nextDueKm: _n(_nextKm),
          downtimeDays: int.tryParse(_down.text.trim()),
          billNo: _bill.text,
          photoId: _photo,
          billPhotoId: _billPhoto,
          label: widget.record ? l.labelServiceRecord(v.code) : l.labelServiceReport(v.code),
        );
    ref.sendSoon();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.serviceSaved)));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final vehicles = ref.watch(crewRequestsProvider).valueOrNull?.vehicles ?? const <CrewVehicle>[];
    _vehicleId ??= vehicles.where((v) => v.mine).firstOrNull?.id;
    final numbers = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')), LengthLimitingTextInputFormatter(10)];
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(widget.record ? l.recordService : l.reportProblem)),
      body: ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
        SectionTitle(l.vehicleLabel),
        VehicleChoice(vehicles: vehicles, selected: _vehicleId, onSelected: (x) => setState(() => _vehicleId = x.id)),
        FieldError(_showErrors && _vehicleId == null ? l.chooseVehicle : null),
        SectionTitle(l.serviceKind),
        ChoiceWrap<VehicleServiceType>(
          keyPrefix: 'service-type',
          values: VehicleServiceType.values,
          selected: _type,
          label: l.serviceType,
          onSelected: (t) => setState(() => _type = t),
        ),
        const SizedBox(height: 14),
        TextField(
          key: const ValueKey('service-desc'),
          controller: _desc,
          maxLength: 500,
          minLines: 1,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: l.whatIsWrong,
            counterText: '',
            errorText: _showErrors && !widget.record && _desc.text.trim().isEmpty ? l.writeWhatIsWrong : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        if (!widget.record) ...[
          const SizedBox(height: 10),
          PhotoField(buttonKey: const ValueKey('service-photo'), kind: 'service', label: l.problemPhoto, photoId: _photo,
              onChanged: (id) => setState(() => _photo = id)),
        ] else ...[
          const SizedBox(height: 10),
          DateField(
            buttonKey: const ValueKey('service-date'),
            label: l.serviceDate,
            value: _date,
            first: _today.subtract(const Duration(days: 60)),
            last: _today,
            onChanged: (d) => setState(() => _date = d),
          ),
          const SizedBox(height: 12),
          KmField(fieldKey: const ValueKey('service-km'), controller: _km, label: l.odometerLabel),
          TextField(key: const ValueKey('service-workshop'), controller: _workshop, maxLength: 120,
              decoration: InputDecoration(labelText: l.workshop, counterText: '')),
          TextField(key: const ValueKey('service-amount'), controller: _amount, inputFormatters: numbers,
              keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l.serviceAmount)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('service-next-date'),
                onPressed: () async {
                  final d = await showDatePicker(
                      context: context, initialDate: _date.add(const Duration(days: 90)), firstDate: _date.add(const Duration(days: 1)),
                      lastDate: _today.add(const Duration(days: 730)));
                  if (d != null) setState(() => _nextDate = d);
                },
                icon: const Icon(Icons.event_repeat),
                label: Text(_nextDate == null ? l.nextDueDate : '${l.nextDueDate}: ${fmtDate(_nextDate)}'),
              ),
            ),
          ]),
          TextField(key: const ValueKey('service-next-km'), controller: _nextKm, inputFormatters: numbers, keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.nextDueKm)),
          TextField(key: const ValueKey('service-down'), controller: _down,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)], keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.downtimeDays)),
          TextField(key: const ValueKey('service-bill'), controller: _bill, maxLength: 40, decoration: InputDecoration(labelText: l.billNo, counterText: '')),
          PhotoField(buttonKey: const ValueKey('service-bill-photo'), kind: 'bill', label: l.billPhoto, photoId: _billPhoto,
              onChanged: (id) => setState(() => _billPhoto = id)),
        ],
        const SizedBox(height: 20),
        BigButton(buttonKey: const ValueKey('save-service'), label: l.send, busy: _busy, onPressed: () => _save(vehicles)),
      ]),
    );
  }
}
