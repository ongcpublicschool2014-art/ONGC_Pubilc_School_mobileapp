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

/// Their fuel fills, each with the office's check.
class FuelScreen extends ConsumerWidget {
  const FuelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final fuel = ref.watch(crewRequestsProvider).valueOrNull?.fuel ?? const <FuelEntry>[];
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.fuelTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('add-fuel'),
        onPressed: () => context.push(Routes.fuelNew),
        icon: const Icon(Icons.add),
        label: Text(l.addFuel),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(AppUi.pad, AppUi.pad, AppUi.pad, 96), children: [
        const AsOfNote(),
        const RecordProblems(kinds: {WriteKind.fuel}),
        if (fuel.isEmpty) Padding(padding: const EdgeInsets.only(top: 30), child: Text(l.noFuel, textAlign: TextAlign.center)),
        for (final f in fuel)
          Card(
            key: ValueKey('fuel-${f.id ?? f.uuid}'),
            margin: const EdgeInsets.only(bottom: AppUi.gap),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text('${fmtKm(f.quantity)} L · ${fmtRupees(f.amount)}', style: AppFonts.body(size: 17, weight: FontWeight.w800)),
                  ),
                  if (f.pending) const WaitingIcon(),
                ]),
                const SizedBox(height: 6),
                StatusTag(l.checkStatus(f.verify?.code), f.verify?.code),
                const SizedBox(height: 4),
                Text(
                  [f.vehicleCode, fmtDate(f.fillDate), if (f.payMode != null) l.fuelPay(f.payMode!), if (f.station.isNotEmpty) f.station].join(' · '),
                  style: AppFonts.body(size: 14.5, color: AppColors.ink2),
                ),
                if (f.verifyRemarks.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(l.officeSays(f.verifyRemarks), style: AppFonts.body(size: 14.5, weight: FontWeight.w600)),
                  ),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// A fuel fill: the bus, the day, litres and rate (the amount follows; a
/// different amount is said, not refused), the reading (not below the bus's
/// last one, as on the server), the bill and the meter.
class FuelFormScreen extends ConsumerStatefulWidget {
  const FuelFormScreen({super.key});

  @override
  ConsumerState<FuelFormScreen> createState() => _FuelFormScreenState();
}

class _FuelFormScreenState extends ConsumerState<FuelFormScreen> {
  final _qty = TextEditingController(), _rate = TextEditingController(), _amount = TextEditingController();
  final _km = TextEditingController(), _bill = TextEditingController(), _station = TextEditingController();
  late final DateTime _today;
  late DateTime _date;
  int? _vehicleId;
  FuelLogPaymentMode? _pay;
  bool _full = true, _amountTyped = false, _showErrors = false, _busy = false;
  String? _billPhoto, _meterPhoto;

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)();
    _today = DateTime(now.year, now.month, now.day);
    _date = _today;
  }

  @override
  void dispose() {
    for (final c in [_qty, _rate, _amount, _km, _bill, _station]) {
      c.dispose();
    }
    super.dispose();
  }

  static double? _n(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.'));

  /// Litres x rate, when both are typed.
  double? get _expected {
    final q = _n(_qty), r = _n(_rate);
    return q == null || r == null ? null : double.parse((q * r).toStringAsFixed(2));
  }

  void _follow() {
    final e = _expected;
    if (!_amountTyped && e != null) _amount.text = e.toStringAsFixed(2);
    setState(() {});
  }

  Future<void> _save(List<CrewVehicle> vehicles) async {
    final l = AppLocalizations.of(context);
    setState(() => _showErrors = true);
    final v = vehicles.where((x) => x.id == _vehicleId).firstOrNull;
    final qty = _n(_qty), amount = _n(_amount), km = TripRules.parseKm(_km.text);
    if (v == null || qty == null || qty <= 0 || amount == null || amount <= 0 || _kmError(v, km) != null || _busy) return;
    setState(() => _busy = true);
    await ref.read(recordActionsProvider).addFuel(
          vehicle: v,
          date: _date,
          quantity: qty,
          rate: _n(_rate),
          amount: amount,
          odometer: km,
          billNo: _bill.text,
          station: _station.text,
          payMode: _pay,
          fullTank: _full,
          billPhotoId: _billPhoto,
          meterPhotoId: _meterPhoto,
          label: l.labelFuel(fmtKm(qty), v.code),
        );
    ref.sendSoon();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.fuelSaved)));
    context.pop();
  }

  String? _kmError(CrewVehicle? v, double? km) {
    final l = AppLocalizations.of(context);
    if (km == null || v == null) return null;
    final p = TripRules.start(km, lastKm: v.odometer, toleranceKm: ref.read(crewRulesProvider).odometerToleranceKm);
    return p == OdometerProblem.belowLast ? l.odometerBelowLast(fmtKm(v.odometer)) : null;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final vehicles = ref.watch(crewRequestsProvider).valueOrNull?.vehicles ?? const <CrewVehicle>[];
    _vehicleId ??= vehicles.where((v) => v.mine).firstOrNull?.id;
    final v = vehicles.where((x) => x.id == _vehicleId).firstOrNull;
    final e = _expected, amount = _n(_amount);
    final mismatch = e != null && amount != null && (e - amount).abs() > 1 ? l.amountMismatch(fmtRupees(e)) : null;
    InputDecoration deco(String label, {String? error, String? helper}) =>
        InputDecoration(labelText: label, errorText: error, helperText: helper, helperMaxLines: 2, errorMaxLines: 2);
    final digits = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')), LengthLimitingTextInputFormatter(9)];
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.addFuel)),
      body: ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
        SectionTitle(l.vehicleLabel),
        VehicleChoice(vehicles: vehicles, selected: _vehicleId, onSelected: (x) => setState(() => _vehicleId = x.id)),
        FieldError(_showErrors && v == null ? l.chooseVehicle : null),
        const SizedBox(height: 14),
        DateField(
          buttonKey: const ValueKey('fuel-date'),
          label: l.dateLabel,
          value: _date,
          first: _today.subtract(const Duration(days: 30)),
          last: _today,
          onChanged: (d) => setState(() => _date = d),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: TextField(
              key: const ValueKey('fuel-litres'),
              controller: _qty,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: digits,
              decoration: deco(l.litres, error: _showErrors && (_n(_qty) ?? 0) <= 0 ? l.litresInvalid : null),
              onChanged: (_) => _follow(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              key: const ValueKey('fuel-rate'),
              controller: _rate,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: digits,
              decoration: deco(l.rateLabel),
              onChanged: (_) => _follow(),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('fuel-amount'),
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')), LengthLimitingTextInputFormatter(10)],
          decoration: deco(l.fuelAmount, error: _showErrors && (_n(_amount) ?? 0) <= 0 ? l.amountInvalid : null, helper: mismatch),
          onChanged: (_) => setState(() => _amountTyped = _amount.text.trim().isNotEmpty),
        ),
        const SizedBox(height: 12),
        KmField(
          fieldKey: const ValueKey('fuel-km'),
          controller: _km,
          label: l.odometerLabel,
          errorText: _kmError(v, TripRules.parseKm(_km.text)),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        TextField(key: const ValueKey('fuel-bill'), controller: _bill, maxLength: 40, decoration: InputDecoration(labelText: l.billNo, counterText: '')),
        TextField(key: const ValueKey('fuel-station'), controller: _station, maxLength: 120, decoration: InputDecoration(labelText: l.fuelStation, counterText: '')),
        SectionTitle(l.paidBy),
        ChoiceWrap<FuelLogPaymentMode>(
          keyPrefix: 'fuel-pay',
          values: FuelLogPaymentMode.values,
          selected: _pay,
          label: l.fuelPay,
          onSelected: (m) => setState(() => _pay = m),
        ),
        SwitchListTile(
          key: const ValueKey('fuel-full'),
          contentPadding: EdgeInsets.zero,
          value: _full,
          onChanged: (x) => setState(() => _full = x),
          title: Text(l.fullTank, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
        ),
        const SizedBox(height: 8),
        PhotoField(buttonKey: const ValueKey('fuel-bill-photo'), kind: 'bill', label: l.billPhoto, photoId: _billPhoto,
            onChanged: (id) => setState(() => _billPhoto = id)),
        const SizedBox(height: 10),
        PhotoField(buttonKey: const ValueKey('fuel-meter-photo'), kind: 'odometer', label: l.meterPhoto, photoId: _meterPhoto,
            onChanged: (id) => setState(() => _meterPhoto = id)),
        const SizedBox(height: 20),
        BigButton(buttonKey: const ValueKey('save-fuel'), label: l.send, busy: _busy, onPressed: () => _save(vehicles)),
        if (vehicles.isEmpty) Text(l.recordsNever, style: AppFonts.body(size: 14, color: AppColors.ink2)),
      ]),
    );
  }
}
