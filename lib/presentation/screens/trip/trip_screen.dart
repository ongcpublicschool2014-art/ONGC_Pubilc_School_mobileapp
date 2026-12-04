import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../config/routes.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/enums/transport_enums.g.dart';
import '../../../core/services/sync_engine.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/trip_rules.dart';
import '../../../data/models/checklist.dart';
import '../../../data/models/trip.dart';
import '../../../data/repositories/trip_actions.dart';
import '../../../data/repositories/trip_overlay.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/auth_controller.dart';
import '../../providers/core_providers.dart';
import '../../providers/sync_providers.dart';
import '../../providers/tracking_providers.dart';
import '../../providers/trip_providers.dart';
import '../../widgets/crew_form.dart';
import '../../widgets/labels.dart';
import '../../widgets/trip_card.dart';
import 'sos_sheet.dart';

/// A trip: what to do next (by its status and the crew member's role on it),
/// what is waiting to send or was not accepted, its expenses, stops and crew.
///
/// The driver's way through it: check in, the pre-trip checklist, start
/// (odometer and its photo), then end (odometer, photo, the post-trip
/// checks). The driver or a supervisor may cancel a trip not started or
/// stop one that has. SOS is a red button while the trip runs. Riders (any
/// role) opens the roster: who boarded, got off, is absent.
class TripScreen extends ConsumerWidget {
  final int tripId;
  const TripScreen({super.key, required this.tripId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(tripProvider(tripId));
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.pop()),
        title: Text(trip == null ? '' : (trip.scheduleName.isEmpty ? trip.scheduleCode : trip.scheduleName)),
      ),
      floatingActionButton: trip != null && trip.isRunning ? SosButton(trip: trip) : null,
      body: trip == null ? const Center(child: CircularProgressIndicator()) : _Body(trip: trip),
    );
  }
}

/// On a bus the driver's phone follows (phase 5): the phone sends where the
/// bus is, or says why it cannot (location off, not allowed) with the way
/// to fix it.
class _FollowingBox extends ConsumerWidget {
  final Trip trip;
  const _FollowingBox({required this.trip});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(trackingProvider);
    final following = s.tripId == trip.tripId ? s.state : Following.off;
    if (following == Following.on || following == Following.off) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Tag(l.gpsOn, key: const ValueKey('gps-on'), icon: Icons.my_location, fg: AppColors.primaryDark, bg: AppColors.primarySoft),
        ),
      );
    }
    final off = following == Following.locationOff;
    return Container(
      key: const ValueKey('gps-problem'),
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.coralBg, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(off ? l.gpsLocationOff : l.gpsNotAllowed, style: AppFonts.body(size: 15, weight: FontWeight.w700, color: AppColors.coralInk)),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(
            onPressed: () async {
              await (off ? Geolocator.openLocationSettings() : Geolocator.openAppSettings());
            },
            child: Text(off ? l.gpsTurnOn : l.gpsAllow),
          ),
          FilledButton(key: const ValueKey('gps-retry'), onPressed: () => ref.read(trackingProvider.notifier).retry(), child: Text(l.tryAgain)),
        ]),
      ]),
    );
  }
}

class _Body extends ConsumerWidget {
  final Trip trip;
  const _Body({required this.trip});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final me = ref.watch(authControllerProvider.select((a) => a.session?.staffId));
    final expenses = ref.watch(tripExpensesProvider(trip.tripId));
    return ListView(padding: const EdgeInsets.fromLTRB(AppUi.pad, AppUi.pad, AppUi.pad, 96), children: [
      TripCard(trip: trip),
      if (trip.isRunning && trip.followedByMe) _FollowingBox(trip: trip),
      for (final p in trip.problems) _ProblemBox(trip: trip, problem: p),
      if (trip.pending.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Tag(l.waitingToSend, key: const ValueKey('trip-pending'), icon: Icons.cloud_upload_outlined, fg: AppColors.goldInk, bg: AppColors.goldSoft),
          ),
        ),
      const SizedBox(height: 16),
      _Actions(trip: trip),
      if (expenses.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text(l.tripExpenses, style: AppFonts.heading(size: 20)),
        const SizedBox(height: 8),
        for (final e in expenses) _ExpenseRow(e: e),
      ],
      const SizedBox(height: 20),
      Text(l.stops, style: AppFonts.heading(size: 20)),
      const SizedBox(height: 8),
      for (final s in trip.stops) _StopRow(stop: s, last: s == trip.stops.last),
      const SizedBox(height: 20),
      Text(l.crew, style: AppFonts.heading(size: 20)),
      const SizedBox(height: 8),
      for (final c in trip.crew)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: c.staffId == me ? AppColors.primarySoft : AppColors.segmentBg,
            child: Icon(Icons.person, color: c.staffId == me ? AppColors.primary : AppColors.ink2),
          ),
          title: Text(c.staffId == me ? '${c.fullName} (${l.you})' : c.fullName, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
          subtitle: Text([l.role(c.role), if (c.mobile.isNotEmpty) c.mobile].join(' · '), style: AppFonts.body(size: 14, color: AppColors.ink2)),
          trailing: c.staffId != me && c.mobile.isNotEmpty
              ? IconButton(
                  tooltip: c.mobile,
                  icon: const Icon(Icons.call_outlined, color: AppColors.primary),
                  onPressed: () => launchUrl(Uri(scheme: 'tel', path: c.mobile)),
                )
              : null,
        ),
    ]);
  }
}

/// What to do next on the trip.
class _Actions extends ConsumerWidget {
  final Trip trip;
  const _Actions({required this.trip});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final rules = ref.watch(crewRulesProvider);
    final items = ref.watch(checklistItemsProvider);
    final now = ref.watch(clockProvider)();
    final pre = checklistGaps(items, trip.answers, ChecklistItemPhase.preTrip, trip.direction);
    final preItems = items.where((i) => i.phase == ChecklistItemPhase.preTrip && i.askedOn(trip.direction)).toList();
    final preDone = preItems.where((i) => trip.answers.containsKey(i.id)).length;
    final children = <Widget>[];

    void secondary(List<Widget> buttons) => children.add(Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Wrap(spacing: 10, runSpacing: 10, children: buttons),
        ));

    final expenseButton = OutlinedButton.icon(
      key: const ValueKey('add-expense'),
      onPressed: () => context.push(Routes.tripExpense(trip.tripId)),
      icon: const Icon(Icons.receipt_long_outlined),
      label: Text(l.addExpense),
    );

    // the riders (any role: on a small van the driver is the attender too)
    void roster() => children.add(Padding(
          padding: const EdgeInsets.only(top: 10),
          child: _StepTile(
            key: const ValueKey('roster'),
            icon: Icons.groups_outlined,
            color: trip.onBus.isNotEmpty ? AppColors.primary : AppColors.goldDark,
            title: l.riders,
            subtitle: l.rosterSummary(trip.onBus.length, trip.riders.where((r) => r.isMarked).length, trip.riders.length),
            onTap: () => context.push(Routes.tripRoster(trip.tripId)),
          ),
        ));

    if (trip.isScheduled) {
      // 1. check in
      children.add(trip.myCheckInAt == null
          ? SizedBox(
              height: AppUi.tap,
              child: OutlinedButton.icon(
                key: const ValueKey('check-in'),
                onPressed: () async {
                  await ref.read(tripActionsProvider).checkIn(trip, label: l.labelCheckIn(TripActions.tripName(trip)));
                  ref.sendSoon();
                },
                icon: const Icon(Icons.how_to_reg_outlined),
                label: Text(l.checkIn),
              ),
            )
          : _Done(text: l.checkedInAt(fmtTime(trip.myCheckInAt))));
      // 2. the pre-trip checklist
      if (preItems.isNotEmpty) {
        children.add(const SizedBox(height: 10));
        children.add(_StepTile(
          key: const ValueKey('pre-checklist'),
          icon: pre.failed.isNotEmpty ? Icons.report_gmailerrorred : (pre.ok ? Icons.check_circle : Icons.checklist),
          color: pre.failed.isNotEmpty ? AppColors.coral : (pre.ok ? AppColors.primary : AppColors.goldDark),
          title: l.preTripChecklist,
          subtitle: pre.failed.isNotEmpty
              ? l.checklistBlocks(pre.failed.map((i) => i.text).join(', '))
              : (pre.ok ? l.checklistAllOk : l.checklistProgress(preDone, preItems.length)),
          onTap: () => context.push(Routes.tripChecklist(trip.tripId)),
        ));
      }
      // the riders: a drop's children board at school before the start
      roster();
      // 3. start (the driver)
      if (trip.isDriver) {
        final earliest = TripRules.earliestStart(trip, rules.startEarlyMinutes);
        final String? why = !TripRules.isToday(trip, now)
            ? l.notToday(fmtDate(trip.date))
            : (earliest != null && now.isBefore(earliest))
                ? l.startFrom(fmtTime(earliest))
                : (rules.requirePreTripChecklist && !pre.ok && pre.failed.isEmpty)
                    ? l.answerMarked
                    : null;
        final blocked = why != null || (rules.requirePreTripChecklist && pre.failed.isNotEmpty);
        children.add(const SizedBox(height: 14));
        children.add(BigButton(
          buttonKey: const ValueKey('start-trip'),
          label: l.startTrip,
          onPressed: blocked ? null : () => context.push(Routes.tripStart(trip.tripId)),
        ));
        if (why != null) children.add(_Note(why));
      } else {
        children.add(_Note(l.driverOnly));
      }
      secondary([
        expenseButton,
        if (trip.canChangeStatus)
          TextButton.icon(
            key: const ValueKey('cancel-trip'),
            onPressed: () => context.push(Routes.tripStatus(trip.tripId, TripStatus.cancelled)),
            icon: const Icon(Icons.block, color: AppColors.coral),
            label: Text(l.cancelTrip, style: const TextStyle(color: AppColors.coral)),
          ),
      ]);
    } else if (trip.isRunning) {
      children.add(_Done(
          icon: Icons.play_circle_outline,
          text: l.startedAt(fmtTime(trip.actualStart), fmtKm(trip.startOdometer))));
      roster();
      children.add(const SizedBox(height: 14));
      if (trip.isDriver) {
        children.add(BigButton(buttonKey: const ValueKey('end-trip'), label: l.endTrip, onPressed: () => context.push(Routes.tripEnd(trip.tripId))));
      } else {
        children.add(_Note(l.driverOnly));
      }
      secondary([
        expenseButton,
        if (trip.canChangeStatus)
          OutlinedButton.icon(
            key: const ValueKey('stop-trip'),
            onPressed: () => context.push(Routes.tripStatus(trip.tripId, TripStatus.aborted)),
            icon: const Icon(Icons.pan_tool_outlined, color: AppColors.coral),
            label: Text(l.stopTrip, style: const TextStyle(color: AppColors.coral)),
            style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.coral)),
          ),
      ]);
    } else if (trip.status == TripStatus.completed) {
      children.add(_Done(icon: Icons.play_circle_outline, text: l.startedAt(fmtTime(trip.actualStart), fmtKm(trip.startOdometer))));
      children.add(_Done(
          icon: Icons.flag_outlined,
          text: '${l.endedAt(fmtTime(trip.actualEnd), fmtKm(trip.endOdometer))}'
              '${trip.runningKm == null ? '' : ' · ${l.kmRun(fmtKm(trip.runningKm))}'}'));
      roster();
      secondary([expenseButton]);
    } else if (trip.reasonCode != null) {
      children.add(_Note(trip.status == TripStatus.aborted
          ? l.stoppedBecause(l.reason(trip.reasonCode))
          : l.cancelledBecause(l.reason(trip.reasonCode))));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }
}

class _Done extends StatelessWidget {
  final String text;
  final IconData icon;
  const _Done({required this.text, this.icon = Icons.check_circle});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: AppFonts.body(size: 16, weight: FontWeight.w700, color: AppColors.primaryDark))),
        ]),
      );
}

class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(text, key: const ValueKey('trip-note'), style: AppFonts.body(size: 14.5, color: AppColors.ink2, weight: FontWeight.w600)),
      );
}

class _StepTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final VoidCallback onTap;
  const _StepTile({super.key, required this.icon, required this.color, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          minVerticalPadding: 12,
          leading: Icon(icon, color: color, size: 30),
          title: Text(title, style: AppFonts.body(size: 17, weight: FontWeight.w700)),
          subtitle: Text(subtitle, style: AppFonts.body(size: 14.5, color: color == AppColors.coral ? AppColors.coralInk : AppColors.ink2)),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}

/// A write the server did not accept: why, and Fix (the form again) or
/// Remove.
class _ProblemBox extends ConsumerWidget {
  final Trip trip;
  final TripProblem problem;
  const _ProblemBox({required this.trip, required this.problem});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final engine = ref.read(syncEngineProvider);
    final fix = switch (problem.kind) {
      WriteKind.start => Routes.tripStart(trip.tripId),
      WriteKind.end => Routes.tripEnd(trip.tripId),
      WriteKind.checklist => Routes.tripChecklist(trip.tripId),
      WriteKind.expense => Routes.tripExpense(trip.tripId),
      WriteKind.extraRider => Routes.tripExtraRider(trip.tripId),
      _ => null,
    };
    return Container(
      key: ValueKey('problem-${problem.seq}'),
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      decoration: BoxDecoration(color: AppColors.coralBg, borderRadius: BorderRadius.circular(AppUi.controlRadius)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.error_outline, color: AppColors.coralInk),
          const SizedBox(width: 8),
          Expanded(
            child: Text('${problem.label}\n${l.notAccepted(problem.message)}',
                style: AppFonts.body(size: 14.5, color: AppColors.coralInk, weight: FontWeight.w600)),
          ),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(onPressed: () => engine.discard(problem.seq), child: Text(l.discard)),
          if (fix != null)
            TextButton(
              onPressed: () async {
                // the corrected write replaces this one
                await engine.discard(problem.seq);
                if (context.mounted) context.push(fix);
              },
              child: Text(l.fixIt),
            )
          else
            TextButton(
              onPressed: () async {
                await engine.retry(problem.seq);
                ref.sendSoon();
              },
              child: Text(l.retry),
            ),
        ]),
      ]),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  final ExpenseEntry e;
  const _ExpenseRow({required this.e});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (String status, Color fg, Color bg) = switch (e.state) {
      SyncEngine.pending => (l.waitingToSend, AppColors.goldInk, AppColors.goldSoft),
      SyncEngine.failed => (l.notAccepted(e.error), AppColors.coralInk, AppColors.coralBg),
      _ => switch (e.approval) {
          TripExpenseApprovalStatus.approved || TripExpenseApprovalStatus.reimbursed => (l.approval(e.approval), AppColors.primaryDark, AppColors.primarySoft),
          TripExpenseApprovalStatus.rejected => (l.approval(e.approval), AppColors.coralInk, AppColors.coralBg),
          _ => (l.approval(e.approval), AppColors.ink2, AppColors.segmentBg),
        },
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.receipt_long_outlined, color: AppColors.ink2),
        title: Text('${l.expenseType(e.type)} · ${fmtRupees(e.amount)}', style: AppFonts.body(size: 16, weight: FontWeight.w700)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (e.remarks.isNotEmpty) Text(e.remarks, style: AppFonts.body(size: 14, color: AppColors.ink2)),
            Tag(status, fg: fg, bg: bg),
          ]),
        ),
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  final TripStop stop;
  final bool last;
  const _StopRow({required this.stop, required this.last});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arrived = stop.arrivedAt != null;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 36,
          child: Column(children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: arrived ? AppColors.primary : AppColors.card,
              child: Text('${stop.visitSeq}',
                  style: AppFonts.body(size: 13, weight: FontWeight.w800, color: arrived ? AppColors.onPrimary : AppColors.primary)),
            ),
            if (!last) Expanded(child: Container(width: 2, color: AppColors.primaryLine)),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(stop.name, style: AppFonts.body(size: 16, weight: FontWeight.w700)),
              if (stop.landmark.isNotEmpty) Text(stop.landmark, style: AppFonts.body(size: 14, color: AppColors.ink2)),
              Text(
                [fmtTime(stop.plannedAt), if (stop.expected > 0) l.expectedAtStop(stop.expected), if (arrived) '✓ ${fmtTime(stop.arrivedAt)}']
                    .join(' · '),
                style: AppFonts.body(size: 14, weight: FontWeight.w600, color: AppColors.ink3),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
