import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/services/location_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/trip_rules.dart';
import '../../../data/repositories/trip_actions.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/core_providers.dart';
import '../../providers/trip_providers.dart';
import '../../widgets/crew_form.dart';
import '../../widgets/trip_widgets.dart';

/// Start the trip (its driver; tr_crew_trip_start): the odometer reading and,
/// when the school asks for it, a photo of the meter. A reading below the
/// bus's last one (less the school's tolerance) is refused here already, as
/// the server would. Saved on the phone and sent when there is signal.
class StartScreen extends ConsumerStatefulWidget {
  final int tripId;
  const StartScreen({super.key, required this.tripId});

  @override
  ConsumerState<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends ConsumerState<StartScreen> {
  final _km = TextEditingController();
  String? _photoId, _kmError, _photoError, _message;
  bool _busy = false;

  @override
  void dispose() {
    _km.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final l = AppLocalizations.of(context);
    final trip = ref.read(tripProvider(widget.tripId));
    if (trip == null || _busy) return;
    final rules = ref.read(crewRulesProvider);
    final now = ref.read(clockProvider)();
    final km = TripRules.parseKm(_km.text);
    final problem = TripRules.start(km, lastKm: trip.vehicleOdometer, toleranceKm: rules.odometerToleranceKm);
    final earliest = TripRules.earliestStart(trip, rules.startEarlyMinutes);
    setState(() {
      _kmError = switch (problem) {
        OdometerProblem.missing => l.odometerMissing,
        OdometerProblem.belowLast => l.odometerBelowLast(fmtKm(trip.vehicleOdometer)),
        _ => null,
      };
      _photoError = rules.requireOdometerPhoto && _photoId == null ? l.meterPhotoNeeded : null;
      _message = !TripRules.isToday(trip, now)
          ? l.notToday(fmtDate(trip.date))
          : (earliest != null && now.isBefore(earliest) ? l.tooEarly(fmtTime(earliest)) : null);
    });
    if (_kmError != null || _photoError != null || _message != null) return;
    setState(() => _busy = true);
    GeoPoint? at;
    try {
      at = await ref.read(locatorProvider)().timeout(const Duration(seconds: 4));
    } catch (_) {}
    await ref.read(tripActionsProvider).start(trip,
        km: km!, photoId: _photoId, at: at, label: l.labelStart(TripActions.tripName(trip), fmtKm(km)));
    ref.sendSoon();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.tripStarted)));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final trip = ref.watch(tripProvider(widget.tripId));
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.startTitle)),
      body: trip == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
              Text('${trip.vehicleCode} · ${trip.registrationNo}', style: AppFonts.heading(size: 20)),
              Text('${trip.scheduleCode} · ${fmtTime(trip.plannedStart)}', style: AppFonts.body(size: 15, color: AppColors.ink2)),
              const SizedBox(height: 20),
              KmField(
                fieldKey: const ValueKey('start-km'),
                controller: _km,
                label: l.odometerLabel,
                helper: trip.vehicleOdometer == null ? null : l.lastReading(trip.vehicleCode, fmtKm(trip.vehicleOdometer)),
                errorText: _kmError,
                onChanged: (_) => _kmError == null ? null : setState(() => _kmError = null),
              ),
              const SizedBox(height: 16),
              PhotoField(
                buttonKey: const ValueKey('start-photo'),
                kind: 'odometer',
                label: l.meterPhoto,
                photoId: _photoId,
                errorText: _photoError,
                onChanged: (id) => setState(() {
                  _photoId = id;
                  _photoError = null;
                }),
              ),
              if (_message != null) FormMessage(_message!),
              const SizedBox(height: 20),
              BigButton(buttonKey: const ValueKey('confirm-start'), label: l.startTrip, busy: _busy, onPressed: _start),
            ]),
    );
  }
}
