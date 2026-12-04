import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_ui.dart';
import '../../core/enums/transport_enums.g.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/trip.dart';
import '../../l10n/app_localizations.dart';
import 'labels.dart';

/// One trip on the home screen: way, time, route, bus, how many are
/// expected, the crew member's role, and a banner on a replacement trip.
class TripCard extends StatelessWidget {
  final Trip trip;
  final VoidCallback? onTap;
  const TripCard({super.key, required this.trip, this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (fg, bg) = tripStatusColors(trip.status);
    final cancelled = trip.status == TripStatus.cancelled || trip.status == TripStatus.aborted;
    return Card(
      key: ValueKey('trip-${trip.tripId}'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppUi.pad),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // a Wrap, not a Row: on a narrow phone or with large text the
            // time goes to the next line instead of running off the card
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Tag(
                l.direction(trip.direction),
                icon: trip.isPickup ? Icons.wb_sunny_outlined : Icons.home_outlined,
                fg: trip.isPickup ? AppColors.primaryDark : AppColors.purple,
                bg: trip.isPickup ? AppColors.primarySoft : AppColors.purpleBg,
              ),
              Tag(l.tripStatus(trip.status), fg: fg, bg: bg),
              Text(
                '${fmtTime(trip.plannedStart)} - ${fmtTime(trip.plannedEnd)}',
                style: AppFonts.body(size: 17, weight: FontWeight.w700, color: cancelled ? AppColors.ink3 : AppColors.ink),
              ),
            ]),
            const SizedBox(height: 12),
            Text(
              trip.scheduleName.isEmpty ? trip.scheduleCode : trip.scheduleName,
              style: AppFonts.body(size: 19, weight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text('${trip.routeCode} · ${trip.routeName}', style: AppFonts.body(size: 15, color: AppColors.ink2)),
            const SizedBox(height: 10),
            Wrap(spacing: 16, runSpacing: 6, children: [
              _fact(Icons.directions_bus_outlined, '${trip.vehicleCode} · ${trip.registrationNo}'),
              _fact(Icons.groups_outlined, l.studentsCount(trip.studentsExpected)),
              if (trip.staffExpected > 0) _fact(Icons.badge_outlined, l.staffCount(trip.staffExpected)),
              _fact(Icons.person_outline, trip.myRoles.map(l.role).join(' + ')),
            ]),
            if (trip.isReplacement) ...[
              const SizedBox(height: 10),
              _banner(Icons.swap_horiz, l.replacementOf(trip.replacesVehicleCode), AppColors.goldInk, AppColors.goldSoft),
            ],
            // an alternate vehicle the office approved (transport_37)
            if (trip.originalVehicleCode.isNotEmpty) ...[
              const SizedBox(height: 10),
              _banner(Icons.swap_horiz, l.alternateToday(trip.vehicleCode, trip.originalVehicleCode), AppColors.goldInk, AppColors.goldSoft),
            ],
            if (cancelled && (trip.cancelReason.isNotEmpty || trip.reasonCode != null)) ...[
              const SizedBox(height: 10),
              _banner(
                Icons.block,
                (trip.status == TripStatus.aborted ? l.stoppedBecause : l.cancelledBecause)(
                    [if (trip.reasonCode != null) l.reason(trip.reasonCode), if (trip.cancelReason.isNotEmpty) trip.cancelReason].join(' · ')),
                AppColors.coralInk,
                AppColors.coralBg,
              ),
            ],
            if (trip.status == TripStatus.inProgress && trip.startOdometer != null) ...[
              const SizedBox(height: 10),
              _banner(Icons.play_circle_outline, l.startedAt(fmtTime(trip.actualStart), fmtKm(trip.startOdometer)),
                  AppColors.primaryDark, AppColors.primarySoft),
            ],
            if (trip.status == TripStatus.completed && trip.runningKm != null) ...[
              const SizedBox(height: 10),
              _banner(Icons.flag_outlined, '${l.endedAt(fmtTime(trip.actualEnd), fmtKm(trip.endOdometer))} · ${l.kmRun(fmtKm(trip.runningKm))}',
                  AppColors.ink2, AppColors.segmentBg),
            ],
            if (trip.problems.isNotEmpty) ...[
              const SizedBox(height: 10),
              _banner(Icons.error_outline, l.notAccepted(trip.problems.first.message), AppColors.coralInk, AppColors.coralBg),
            ] else if (trip.pending.isNotEmpty) ...[
              const SizedBox(height: 10),
              _banner(Icons.cloud_upload_outlined, l.waitingToSend, AppColors.goldInk, AppColors.goldSoft),
            ],
          ]),
        ),
      ),
    );
  }

  static Widget _fact(IconData icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 18, color: AppColors.ink3),
        const SizedBox(width: 4),
        Text(text, style: AppFonts.body(size: 14.5, weight: FontWeight.w600, color: AppColors.ink2)),
      ]);

  static Widget _banner(IconData icon, String text, Color fg, Color bg) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Row(children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: AppFonts.body(size: 14, weight: FontWeight.w600, color: fg))),
        ]),
      );
}
