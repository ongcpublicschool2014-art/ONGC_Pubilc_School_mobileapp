import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../core/utils/api_error.dart';
import '../../../data/models/rider.dart';
import '../../../data/models/trip.dart';
import '../../../data/repositories/trip_actions.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/auth_controller.dart';
import '../../providers/core_providers.dart';
import '../../providers/trip_providers.dart';
import '../../widgets/crew_form.dart';
import '../../widgets/labels.dart';
import '../../widgets/trip_widgets.dart';

/// A rider who is not on the trip's list (master prompt): a student enrolled
/// for another bus (OTHER_VEHICLE) or one not enrolled for the bus at all
/// (NON_ENROLLED), each only when the school allows it (Transport Setup).
/// Search (it needs signal), pick, their stop on this trip and why;
/// "On the bus now" also marks them boarded. The add is a write like the
/// others: kept on the phone, shown on the roster at once, sent when there
/// is signal.
class ExtraRiderScreen extends ConsumerStatefulWidget {
  final int tripId;
  const ExtraRiderScreen({super.key, required this.tripId});

  @override
  ConsumerState<ExtraRiderScreen> createState() => _ExtraRiderScreenState();
}

class _ExtraRiderScreenState extends ConsumerState<ExtraRiderScreen> {
  TripStudentRiderType? _type;
  final _query = TextEditingController();
  final _remarks = TextEditingController();
  List<RiderCandidate>? _results;
  String? _searchNote;
  bool _searching = false, _busy = false, _showErrors = false, _boardNow = true;
  RiderCandidate? _picked;
  int? _stopId;
  TripStudentExtraReason? _reason;

  @override
  void dispose() {
    _query.dispose();
    _remarks.dispose();
    super.dispose();
  }

  List<TripStudentRiderType> _types() {
    final rules = ref.read(crewRulesProvider);
    return [
      if (rules.allowOtherVehicleRiders) TripStudentRiderType.otherVehicle,
      if (rules.allowNonEnrolledRiders) TripStudentRiderType.nonEnrolled,
    ];
  }

  Future<void> _search(Trip trip) async {
    final l = AppLocalizations.of(context);
    final q = _query.text.trim();
    final type = _type ?? _types().first;
    FocusScope.of(context).unfocus();
    if (q.length < 2) {
      setState(() {
        _results = null;
        _searchNote = l.typeTwoLetters;
      });
      return;
    }
    final token = ref.read(authControllerProvider).session?.token;
    if (token == null) return;
    setState(() {
      _searching = true;
      _searchNote = null;
    });
    try {
      final r = await ref.read(crewApiProvider).riderSearch(token, trip.tripId, trip.isoDay, type.code, q);
      final list = [
        for (final s in (r['students'] as List? ?? const []))
          if (s is Map) RiderCandidate.fromJson(Map<String, dynamic>.from(s)),
      ];
      if (!mounted) return;
      setState(() {
        _results = list;
        _searchNote = list.isEmpty ? l.noStudentFound : null;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _results = null;
        _searchNote = e.transient ? l.searchNeedsSignal : e.message;
      });
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _pick(Trip trip, RiderCandidate c) => setState(() {
        _picked = c;
        _stopId = trip.stops.any((s) => s.stopId == c.stopId) ? c.stopId : null;
        _showErrors = false;
      });

  Future<void> _save(Trip trip) async {
    final l = AppLocalizations.of(context);
    final who = _picked;
    if (who == null || _busy) return;
    final needRemarks = _reason == TripStudentExtraReason.other && _remarks.text.trim().isEmpty;
    if (_stopId == null || _reason == null || needRemarks) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() => _busy = true);
    final name = TripActions.tripName(trip);
    await ref.read(tripActionsProvider).addRider(
          trip,
          type: _type ?? _types().first,
          who: who,
          stopId: _stopId!,
          reason: _reason!,
          remarks: _remarks.text,
          boardNow: _boardNow,
          label: l.labelAddRider(who.name, name),
          boardLabel: l.labelMark(l.riderMark(TripStudentStatus.boarded, trip.direction), who.name, name),
        );
    ref.sendSoon();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.riderAdded)));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final trip = ref.watch(tripProvider(widget.tripId));
    final types = _types();
    if (trip == null || types.isEmpty) {
      return Scaffold(appBar: AppBar(title: Text(l.addRider)), body: const SizedBox.shrink());
    }
    final type = _type ?? types.first;
    final who = _picked;
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.addRider)),
      body: ListView(padding: const EdgeInsets.all(AppUi.pad), children: [
        if (types.length > 1)
          SegmentedButton<TripStudentRiderType>(
            key: const ValueKey('rider-type'),
            segments: [
              ButtonSegment(value: TripStudentRiderType.otherVehicle, label: Text(l.fromOtherBus)),
              ButtonSegment(value: TripStudentRiderType.nonEnrolled, label: Text(l.notEnrolled)),
            ],
            selected: {type},
            showSelectedIcon: false,
            onSelectionChanged: (v) => setState(() {
              _type = v.first;
              _results = null;
              _searchNote = null;
              _picked = null;
            }),
          )
        else
          Text(type == TripStudentRiderType.otherVehicle ? l.fromOtherBus : l.notEnrolled, style: AppFonts.heading(size: 19)),
        const SizedBox(height: 14),
        if (who == null) ...[
          Row(children: [
            Expanded(
              child: TextField(
                key: const ValueKey('rider-search'),
                controller: _query,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(labelText: l.searchHint, prefixIcon: const Icon(Icons.search)),
                onSubmitted: (_) => _search(trip),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: AppUi.tap,
              child: FilledButton(
                key: const ValueKey('rider-search-go'),
                onPressed: _searching ? null : () => _search(trip),
                child: _searching
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.onPrimary))
                    : Text(l.search),
              ),
            ),
          ]),
          if (_searchNote != null) FormMessage(_searchNote!, key: const ValueKey('search-note'), isError: false),
          for (final c in _results ?? const <RiderCandidate>[])
            Card(
              key: ValueKey('candidate-${c.studentId}'),
              margin: const EdgeInsets.only(top: 8),
              child: ListTile(
                minVerticalPadding: 10,
                title: Text(c.name, style: AppFonts.body(size: 16.5, weight: FontWeight.w700)),
                subtitle: Text(
                  [
                    if (c.admNo.isNotEmpty) c.admNo,
                    if (c.className.isNotEmpty) c.className,
                    if (c.onTripCode.isNotEmpty) l.onTrip(c.onTripCode, c.onVehicleCode),
                  ].join(' · '),
                  style: AppFonts.body(size: 14, color: AppColors.ink2),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _pick(trip, c),
              ),
            ),
        ] else ...[
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.person, color: AppColors.primary),
              title: Text(who.name, style: AppFonts.body(size: 17, weight: FontWeight.w800)),
              subtitle: Text(
                [
                  if (who.admNo.isNotEmpty) who.admNo,
                  if (who.className.isNotEmpty) who.className,
                  if (who.onTripCode.isNotEmpty) l.onTrip(who.onTripCode, who.onVehicleCode),
                ].join(' · '),
              ),
              trailing: TextButton(key: const ValueKey('change-student'), onPressed: () => setState(() => _picked = null), child: Text(l.changeStudent)),
            ),
          ),
          SectionTitle(l.theirStop),
          ChoiceWrap<int>(
            keyPrefix: 'extra-stop',
            values: [for (final s in trip.stops) s.stopId],
            selected: _stopId,
            label: (id) {
              final s = trip.stops.firstWhere((s) => s.stopId == id);
              return '${s.visitSeq}. ${s.name}';
            },
            onSelected: (id) => setState(() => _stopId = id),
          ),
          FieldError(_showErrors && _stopId == null ? l.chooseStop : null),
          SectionTitle(l.whyRides),
          ChoiceWrap<TripStudentExtraReason>(
            keyPrefix: 'extra-reason',
            values: TripStudentExtraReason.values,
            selected: _reason,
            label: l.extraReason,
            onSelected: (r) => setState(() => _reason = r),
          ),
          FieldError(_showErrors && _reason == null ? l.chooseWhy : null),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('extra-remarks'),
            controller: _remarks,
            maxLength: 300,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: l.remarksLabel,
              counterText: '',
              errorText: _showErrors && _reason == TripStudentExtraReason.other && _remarks.text.trim().isEmpty ? l.writeWhy : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            key: const ValueKey('board-now'),
            contentPadding: EdgeInsets.zero,
            value: _boardNow,
            onChanged: (v) => setState(() => _boardNow = v),
            title: Text(l.onBusNow, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
          ),
          const SizedBox(height: 12),
          BigButton(buttonKey: const ValueKey('save-rider'), label: l.saveRider, busy: _busy, onPressed: () => _save(trip)),
        ],
      ]),
    );
  }
}
