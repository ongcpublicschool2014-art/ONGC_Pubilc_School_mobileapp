import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../core/services/location_service.dart';
import '../../../core/utils/api_error.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/trip_rules.dart';
import '../../../data/models/checklist.dart';
import '../../../data/models/rider.dart';
import '../../../data/models/trip.dart';
import '../../../data/repositories/trip_actions.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/auth_controller.dart';
import '../../providers/core_providers.dart';
import '../../providers/trip_providers.dart';
import '../../widgets/crew_form.dart';
import '../../widgets/trip_widgets.dart';

/// End the trip (its driver; tr_crew_trip_end): who is still marked on the
/// bus (asked from the server when there is signal; it checks again when the
/// end arrives), the odometer with the km of this trip, a photo of the
/// meter, and the post-trip checks ("no child is left in the bus").
class EndScreen extends ConsumerStatefulWidget {
  final int tripId;
  const EndScreen({super.key, required this.tripId});

  @override
  ConsumerState<EndScreen> createState() => _EndScreenState();
}

/// A rider problem the server named: what, and who.
typedef _OnBoard = ({String message, List<String> names});

class _EndScreenState extends ConsumerState<EndScreen> {
  final _km = TextEditingController();
  String? _photoId, _kmError, _photoError, _message;
  final _answers = <int, ChecklistAnswer>{};
  bool _busy = false, _showErrors = false;
  List<_OnBoard>? _onBoard; // null: not known (no signal)

  @override
  void initState() {
    super.initState();
    _checkOnBoard();
  }

  @override
  void dispose() {
    _km.dispose();
    super.dispose();
  }

  /// The riders still marked on the bus (the post-trip checks are answered here).
  Future<void> _checkOnBoard() async {
    final trip = ref.read(tripProvider(widget.tripId));
    final token = ref.read(authControllerProvider).session?.token;
    if (trip == null || token == null) return;
    try {
      final r = await ref.read(crewApiProvider).closeCheck(token, trip.tripId, trip.isoDay);
      final list = <_OnBoard>[
        for (final p in (r['problems'] as List? ?? const []))
          if ((p as Map)['code'] != 'POST_TRIP_CHECK_MISSING')
            (message: asText(p['message']), names: [for (final n in (p['names'] as List? ?? const [])) '$n']),
      ];
      if (mounted) setState(() => _onBoard = list);
    } on ApiError {
      // no signal: the server checks when the end is sent
    }
  }

  List<ChecklistItem> _postItems(Trip trip) => ref
      .read(checklistItemsProvider)
      .where((i) => i.phase == ChecklistItemPhase.postTrip && i.askedOn(trip.direction))
      .toList();

  Future<void> _end() async {
    final l = AppLocalizations.of(context);
    final trip = ref.read(tripProvider(widget.tripId));
    if (trip == null || _busy) return;
    final rules = ref.read(crewRulesProvider);
    final km = TripRules.parseKm(_km.text);
    final problem = TripRules.end(km, startKm: trip.startOdometer, maxKm: rules.maxTripKm);
    final items = _postItems(trip);
    final gaps = checklistGaps(items, _answers, ChecklistItemPhase.postTrip, trip.direction);
    final badAnswer = _answers.values.any((a) => a.result == TripChecklistResult.fail && a.remarks.trim().isEmpty);
    final onBus = trip.onBus; // the phone's roster, with or without signal
    setState(() {
      _showErrors = true;
      _kmError = switch (problem) {
        OdometerProblem.missing => l.odometerMissing,
        OdometerProblem.belowStart => l.odometerBelowStart(fmtKm(trip.startOdometer)),
        OdometerProblem.tooFar => l.odometerTooFar(fmtKm(km! - trip.startOdometer!), fmtKm(rules.maxTripKm)),
        _ => null,
      };
      _photoError = rules.requireOdometerPhoto && _photoId == null ? l.meterPhotoNeeded : null;
      _message = (rules.requireChildCheck && !gaps.ok) || badAnswer
          ? l.postChecksNeeded
          : onBus.isNotEmpty
              ? l.stillOnBusNames(onBus.map((r) => r.name).join(', '))
              : (_onBoard?.isNotEmpty ?? false)
                  ? _onBoard!.map((p) => l.stillOnBus(p.message, p.names.join(', '))).join('\n')
                  : null;
    });
    if (_kmError != null || _photoError != null || _message != null) return;
    setState(() => _busy = true);
    GeoPoint? at;
    try {
      at = await ref.read(locatorProvider)().timeout(const Duration(seconds: 4));
    } catch (_) {}
    await ref.read(tripActionsProvider).end(trip,
        km: km!,
        photoId: _photoId,
        post: [for (final i in items) ?_answers[i.id]],
        at: at,
        label: l.labelEnd(TripActions.tripName(trip), fmtKm(km)));
    ref.sendSoon();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.tripEnded)));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final trip = ref.watch(tripProvider(widget.tripId));
    ref.watch(checklistItemsProvider);
    if (trip == null) {
      return Scaffold(appBar: AppBar(title: Text(l.endTitle)), body: const Center(child: CircularProgressIndicator()));
    }
    final items = _postItems(trip);
    final km = TripRules.parseKm(_km.text);
    final run = km != null && trip.startOdometer != null && km >= trip.startOdometer! ? km - trip.startOdometer! : null;
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.endTitle)),
      body: ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
        Text('${trip.vehicleCode} · ${trip.registrationNo}', style: AppFonts.heading(size: 20)),
        Text(l.startedAt(fmtTime(trip.actualStart), fmtKm(trip.startOdometer)), style: AppFonts.body(size: 15, color: AppColors.ink2)),
        SectionTitle(l.beforeYouEnd),
        _OnBoardBox(onBoard: _onBoard, onBusHere: trip.onBus),
        const SizedBox(height: 16),
        KmField(
          fieldKey: const ValueKey('end-km'),
          controller: _km,
          label: l.odometerLabel,
          helper: run == null ? null : l.thisTripKm(fmtKm(run)),
          errorText: _kmError,
          onChanged: (_) => setState(() => _kmError = null),
        ),
        const SizedBox(height: 16),
        PhotoField(
          buttonKey: const ValueKey('end-photo'),
          kind: 'odometer',
          label: l.meterPhoto,
          photoId: _photoId,
          errorText: _photoError,
          onChanged: (id) => setState(() {
            _photoId = id;
            _photoError = null;
          }),
        ),
        if (items.isNotEmpty) ...[
          SectionTitle(l.postTripChecklist),
          for (final i in items)
            ChecklistTile(
              item: i,
              answer: _answers[i.id],
              showErrors: _showErrors,
              onChanged: (a) => setState(() => _answers[i.id] = a),
            ),
        ],
        if (_message != null) FormMessage(_message!, key: const ValueKey('end-message')),
        const SizedBox(height: 20),
        BigButton(buttonKey: const ValueKey('confirm-end'), label: l.endTrip, busy: _busy, onPressed: _end),
      ]),
    );
  }
}

/// Who is still marked on the bus: the phone's roster first (it knows with
/// no signal), then the server's check (it knows the other phones' marks).
class _OnBoardBox extends StatelessWidget {
  final List<_OnBoard>? onBoard;
  final List<Rider> onBusHere;
  const _OnBoardBox({required this.onBoard, required this.onBusHere});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (onBusHere.isNotEmpty) {
      return FormMessage(l.stillOnBusNames(onBusHere.map((r) => r.name).join(', ')), key: const ValueKey('on-board'));
    }
    final list = onBoard;
    if (list == null) return FormMessage(l.closeCheckOffline, isError: false);
    if (list.isEmpty) {
      return Row(children: [
        const Icon(Icons.check_circle, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(l.nobodyOnBus, style: AppFonts.body(size: 16, weight: FontWeight.w700, color: AppColors.primaryDark))),
      ]);
    }
    return FormMessage(list.map((p) => l.stillOnBus(p.message, p.names.join(', '))).join('\n'), key: const ValueKey('on-board'));
  }
}
