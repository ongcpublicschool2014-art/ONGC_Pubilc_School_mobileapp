import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/routes.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../core/services/location_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/trip_rules.dart';
import '../../../data/models/rider.dart';
import '../../../data/models/trip.dart';
import '../../../data/repositories/trip_actions.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/core_providers.dart';
import '../../providers/trip_providers.dart';
import '../../widgets/crew_form.dart';
import '../../widgets/labels.dart';
import '../../widgets/trip_widgets.dart';

/// The attender's roster (master prompt, attender flow): the trip's riders
/// stop by stop in the order the bus calls, students and staff in their own
/// tabs.
///
/// * One tap boards a rider; on a drop a second tap is "got off at their
///   stop". Holding a rider (or tapping one already marked) offers the rest:
///   absent, no-show, parent pickup, returned to school, and who took the
///   child at the drop.
/// * A drop's "All boarded at school" boards everyone at once (untick who
///   did not come); a pickup's "All got off at school" ends the morning.
/// * "Arrived" marks the bus at a stop.
///
/// Each mark is one write: kept on the phone, shown at once, sent in order
/// when there is signal. The trip cannot end while anyone is on the bus.
class RosterScreen extends ConsumerStatefulWidget {
  final int tripId;
  const RosterScreen({super.key, required this.tripId});

  @override
  ConsumerState<RosterScreen> createState() => _RosterScreenState();
}

class _RosterScreenState extends ConsumerState<RosterScreen> {
  bool _staffTab = false;

  Future<void> _mark(Trip trip, List<RiderMark> marks) async {
    if (marks.isEmpty) return;
    final l = AppLocalizations.of(context);
    final first = marks.first;
    final what = l.riderMark(first.to, trip.direction);
    final label = marks.length == 1
        ? l.labelMark(what, first.rider.name, TripActions.tripName(trip))
        : l.labelMarkMany(what, marks.length, TripActions.tripName(trip));
    await ref.read(tripActionsProvider).mark(trip, marks, label: label);
    ref.sendSoon();
  }

  Future<void> _tap(Trip trip, Rider r) async {
    final to = r.tapTo(trip.direction);
    if (to == null) return _choose(trip, r);
    await _mark(trip, [RiderMark(r, to)]);
  }

  Future<void> _choose(Trip trip, Rider r) async {
    final mark = await showModalBottomSheet<RiderMark>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MarkSheet(rider: r, direction: trip.direction),
    );
    if (mark != null && mounted) await _mark(trip, [mark]);
  }

  Future<void> _arrive(Trip trip, TripStop stop) async {
    final l = AppLocalizations.of(context);
    GeoPoint? at;
    try {
      at = await ref.read(locatorProvider)().timeout(const Duration(seconds: 4));
    } catch (_) {}
    await ref.read(tripActionsProvider).arrive(trip, stop, at: at, label: l.labelArrive(stop.name, TripActions.tripName(trip)));
    ref.sendSoon();
  }

  /// A drop: everyone not marked yet boards at school, but who is unticked.
  Future<void> _allBoarded(Trip trip, List<Rider> waiting) async {
    final picked = await showModalBottomSheet<List<Rider>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AllBoardedSheet(riders: waiting),
    );
    if (picked == null || !mounted) return;
    await _mark(trip, [for (final r in picked) RiderMark(r, TripStudentStatus.boarded)]);
  }

  /// A pickup at school: everyone on the bus got off.
  Future<void> _allOff(Trip trip, List<Rider> onBus) async {
    final l = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(l.allOffConfirm(onBus.length), style: AppFonts.body(size: 17, weight: FontWeight.w600)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(key: const ValueKey('all-off-yes'), onPressed: () => Navigator.pop(c, true), child: Text(l.yesMark)),
        ],
      ),
    );
    if (yes == true && mounted) await _mark(trip, [for (final r in onBus) RiderMark(r, TripStudentStatus.alighted)]);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final trip = ref.watch(tripProvider(widget.tripId));
    if (trip == null) {
      return Scaffold(appBar: AppBar(title: Text(l.riders)), body: const Center(child: CircularProgressIndicator()));
    }
    final rules = ref.watch(crewRulesProvider);
    final now = ref.watch(clockProvider)();
    final canMark = TripRules.canMarkRiders(trip, now);
    final staffTab = _staffTab && trip.staffRiders.isNotEmpty;
    final list = staffTab ? trip.staffRiders : trip.students;
    final all = trip.riders;
    final drop = trip.direction == TripDirection.drop;
    final waiting = trip.students.where((r) => r.status == TripStudentStatus.expected).toList();
    final onBus = trip.onBus;

    // the stops in the order the bus calls, each with its riders; riders of a stop the trip does not call at last
    final stopIds = {for (final s in trip.stops) s.stopId};
    final others = list.where((r) => !stopIds.contains(r.stopId)).toList();

    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: Text(l.rosterTitle(trip.scheduleCode))),
      floatingActionButton: canMark && rules.mayAddRiders && !trip.isOver
          ? FloatingActionButton.extended(
              key: const ValueKey('add-rider'),
              onPressed: () => context.push(Routes.tripExtraRider(trip.tripId)),
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(l.addRider),
            )
          : null,
      body: ListView(padding: const EdgeInsets.fromLTRB(AppUi.pad, AppUi.pad, AppUi.pad, 110), children: [
        Text(l.rosterSummary(onBus.length, all.where((r) => r.isMarked).length, all.length),
            key: const ValueKey('roster-summary'), style: AppFonts.heading(size: 19)),
        const SizedBox(height: 4),
        Text(drop ? l.rosterHowDrop : l.rosterHowPickup, style: AppFonts.body(size: 14.5, color: AppColors.ink2)),
        if (trip.staffRiders.isNotEmpty) ...[
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            key: const ValueKey('roster-tabs'),
            segments: [
              ButtonSegment(value: false, label: Text(l.tabStudents(trip.students.length))),
              ButtonSegment(value: true, label: Text(l.tabStaff(trip.staffRiders.length))),
            ],
            selected: {staffTab},
            showSelectedIcon: false,
            onSelectionChanged: (v) => setState(() => _staffTab = v.first),
          ),
        ],
        if (canMark && !staffTab && drop && waiting.isNotEmpty && !trip.isOver) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: AppUi.tap,
            child: FilledButton.icon(
              key: const ValueKey('all-boarded'),
              onPressed: () => _allBoarded(trip, waiting),
              icon: const Icon(Icons.done_all),
              label: Text(l.allBoarded),
            ),
          ),
        ],
        if (canMark && !drop && onBus.isNotEmpty && trip.isRunning) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: AppUi.tap,
            child: FilledButton.icon(
              key: const ValueKey('all-off'),
              onPressed: () => _allOff(trip, onBus),
              icon: const Icon(Icons.school_outlined),
              label: Text(l.allOff),
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 30),
            child: Text(staffTab ? l.noStaffRiders : l.noStudents, textAlign: TextAlign.center, style: AppFonts.body(size: 16, color: AppColors.ink2)),
          ),
        for (final s in trip.stops)
          if (list.any((r) => r.stopId == s.stopId) || (trip.isRunning && !s.arrived && trip.tapsArrived)) ...[
            // "Arrived" only on a bus nobody follows: a tracker or the
            // driver's phone marks the stops by GPS (transport_39)
            _StopHeader(stop: s, canArrive: canMark && trip.isRunning && trip.tapsArrived, onArrive: () => _arrive(trip, s)),
            for (final r in list.where((r) => r.stopId == s.stopId))
              _RiderTile(rider: r, onTap: canMark ? () => _tap(trip, r) : null, onHold: canMark ? () => _choose(trip, r) : null),
          ],
        if (others.isNotEmpty) ...[
          SectionTitle(l.otherStops),
          for (final r in others)
            _RiderTile(rider: r, onTap: canMark ? () => _tap(trip, r) : null, onHold: canMark ? () => _choose(trip, r) : null),
        ],
      ]),
    );
  }
}

/// A stop: its order, name and time; "Arrived" while the trip runs on a bus
/// nobody follows by GPS, or when it arrived.
class _StopHeader extends StatelessWidget {
  final TripStop stop;
  final bool canArrive;
  final VoidCallback onArrive;
  const _StopHeader({required this.stop, required this.canArrive, required this.onArrive});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Row(children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: stop.arrived ? AppColors.primary : AppColors.card,
          child: Text('${stop.visitSeq}',
              style: AppFonts.body(size: 13, weight: FontWeight.w800, color: stop.arrived ? AppColors.onPrimary : AppColors.primary)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(stop.name, style: AppFonts.body(size: 17, weight: FontWeight.w800)),
            Text(stop.arrived ? l.arrivedAt(fmtTime(stop.arrivedAt)) : fmtTime(stop.plannedAt),
                style: AppFonts.body(size: 14, weight: FontWeight.w600, color: stop.arrived ? AppColors.primaryDark : AppColors.ink3)),
          ]),
        ),
        if (!stop.arrived && canArrive)
          OutlinedButton.icon(
            key: ValueKey('arrive-${stop.stopId}'),
            onPressed: onArrive,
            icon: const Icon(Icons.place_outlined),
            label: Text(l.arrived),
          ),
      ]),
    );
  }
}

/// One rider: name, admission no and class (or code and designation), how
/// they ride when not on the list, and where they are now.
class _RiderTile extends StatelessWidget {
  final Rider rider;
  final VoidCallback? onTap, onHold;
  const _RiderTile({required this.rider, this.onTap, this.onHold});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = rider;
    final (fg, bg) = riderColors(r.status);
    final sub = [
      if (r.code.isNotEmpty) r.code,
      if (r.detail.isNotEmpty) r.detail,
      if (r.riderType == TripStudentRiderType.otherVehicle) l.riderOtherBus,
      if (r.riderType == TripStudentRiderType.nonEnrolled) l.riderNotEnrolled,
      if (r.toldBefore) l.toldBefore,
      if (r.status == TripStudentStatus.alighted && r.handedOverTo.isNotEmpty)
        l.handedTo(r.handoverRelation == null ? r.handedOverTo : '${r.handedOverTo} (${l.relation(r.handoverRelation!)})'),
    ].join(' · ');
    return Card(
      key: ValueKey('rider-${r.key}'),
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppUi.radius),
        side: BorderSide(color: r.onBus ? AppColors.primary : AppColors.line, width: r.onBus ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppUi.radius),
        onTap: onTap,
        onLongPress: onHold,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppUi.tap + 8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              Icon(r.onBus ? Icons.check_circle : (r.isMarked ? Icons.task_alt : Icons.radio_button_unchecked),
                  color: r.onBus ? AppColors.primary : AppColors.ink3, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.name, style: AppFonts.body(size: 17, weight: FontWeight.w700)),
                  if (sub.isNotEmpty) Text(sub, style: AppFonts.body(size: 13.5, color: AppColors.ink2)),
                ]),
              ),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
                Tag(l.riderStatus(r.status), key: ValueKey('rider-status-${r.key}'), fg: fg, bg: bg),
                if (r.pending) const Padding(padding: EdgeInsets.only(top: 4), child: Icon(Icons.cloud_upload_outlined, size: 18, color: AppColors.goldDark)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Every mark a rider can have on this trip; "got off" (on a drop) can say
/// who took the child. Pops with the mark chosen.
class _MarkSheet extends StatefulWidget {
  final Rider rider;
  final TripDirection? direction;
  const _MarkSheet({required this.rider, required this.direction});

  @override
  State<_MarkSheet> createState() => _MarkSheetState();
}

class _MarkSheetState extends State<_MarkSheet> {
  bool _handover = false;
  final _name = TextEditingController();
  TripStudentHandoverRelation? _relation;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = widget.rider;
    final drop = widget.direction == TripDirection.drop;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppUi.pad, 0, AppUi.pad, AppUi.pad + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(r.name, style: AppFonts.heading(size: 20)),
          Text(l.riderStatus(r.status), style: AppFonts.body(size: 15, color: AppColors.ink2)),
          const SizedBox(height: 12),
          if (!_handover) ...[
            for (final s in r.choices(widget.direction))
              if (s != r.status || s == TripStudentStatus.alighted)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SizedBox(
                    height: AppUi.tap,
                    child: OutlinedButton(
                      key: ValueKey('mark-${s.name}'),
                      onPressed: () {
                        // got off at their stop on a drop: who took the child, if anyone
                        if (s == TripStudentStatus.alighted && drop && !r.isStaff) {
                          setState(() => _handover = true);
                        } else {
                          Navigator.pop(context, RiderMark(r, s));
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: riderColors(s).$1 == AppColors.onPrimary ? AppColors.primaryDark : riderColors(s).$1,
                        alignment: Alignment.centerLeft,
                      ),
                      child: Text(l.riderMark(s, widget.direction), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
          ] else ...[
            Text(l.handover, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('handover-name'),
              controller: _name,
              maxLength: 100,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l.handoverName, counterText: ''),
            ),
            const SizedBox(height: 12),
            Text(l.handoverWho, style: AppFonts.body(size: 15, weight: FontWeight.w600, color: AppColors.ink2)),
            const SizedBox(height: 6),
            ChoiceWrap<TripStudentHandoverRelation>(
              keyPrefix: 'relation',
              values: TripStudentHandoverRelation.values,
              selected: _relation,
              label: l.relation,
              onSelected: (v) => setState(() => _relation = _relation == v ? null : v),
            ),
            const SizedBox(height: 16),
            BigButton(
              buttonKey: const ValueKey('save-dropped'),
              label: l.saveDropped,
              onPressed: () => Navigator.pop(context, RiderMark(r, TripStudentStatus.alighted, handedOverTo: _name.text, relation: _relation)),
            ),
          ],
        ]),
      ),
    );
  }
}

/// A drop at school: the children not marked yet, all ticked; untick who did
/// not come. Pops with the ones ticked.
class _AllBoardedSheet extends StatefulWidget {
  final List<Rider> riders;
  const _AllBoardedSheet({required this.riders});

  @override
  State<_AllBoardedSheet> createState() => _AllBoardedSheetState();
}

class _AllBoardedSheetState extends State<_AllBoardedSheet> {
  late final Set<String> _on = {for (final r in widget.riders) r.key};

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final picked = [for (final r in widget.riders) if (_on.contains(r.key)) r];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppUi.pad, 0, AppUi.pad, AppUi.pad),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text(l.allBoardedTitle, style: AppFonts.heading(size: 20)),
          Text(l.allBoardedHint, style: AppFonts.body(size: 14.5, color: AppColors.ink2)),
          const SizedBox(height: 8),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final r in widget.riders)
                CheckboxListTile(
                  key: ValueKey('board-${r.key}'),
                  value: _on.contains(r.key),
                  onChanged: (v) => setState(() => v == true ? _on.add(r.key) : _on.remove(r.key)),
                  title: Text(r.name, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
                  subtitle: Text([r.code, r.detail].where((s) => s.isNotEmpty).join(' · ')),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
            ]),
          ),
          const SizedBox(height: 10),
          BigButton(
            buttonKey: const ValueKey('confirm-boarded'),
            label: l.boardedCount(picked.length),
            onPressed: picked.isEmpty ? null : () => Navigator.pop(context, picked),
          ),
        ]),
      ),
    );
  }
}
