import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../config/routes.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_ui.dart';
import '../../../core/utils/formatters.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/auth_controller.dart';
import '../../providers/sync_providers.dart';
import '../../providers/trip_providers.dart';
import '../../providers/trips_controller.dart';
import '../../widgets/trip_card.dart';
import '../trip/sos_sheet.dart';

/// Today's trips of the crew member (tr_crew_trips), from the phone's copy
/// at once and then the server's; pull down to refresh. With no signal, a
/// banner says when the shown trips were saved. "N items waiting to send"
/// opens the waiting list.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final view = ref.watch(tripsViewProvider);
    final running = view.valueOrNull?.trips.where((t) => t.isRunning).firstOrNull;
    final session = ref.watch(authControllerProvider.select((a) => a.session));
    final waiting = ref.watch(waitingCountProvider).valueOrNull ?? 0;
    final date = DateTime.tryParse(view.valueOrNull?.date ?? '') ?? DateTime.now();
    return Scaffold(
      // the master prompt: SOS always at hand while a trip runs
      floatingActionButton: running == null ? null : SosButton(trip: running),
      appBar: AppBar(
        titleSpacing: AppUi.pad,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.homeTitle),
          Text(
            '${fmtDay(date)} · ${session?.name ?? ''}',
            style: AppFonts.body(size: 14, color: AppColors.ink2),
          ),
        ]),
        actions: [
          IconButton(
            key: const ValueKey('refresh'),
            tooltip: l.tryAgain,
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(tripsControllerProvider.notifier).refresh(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(syncCoordinatorProvider).kick(force: true);
          await ref.read(tripsControllerProvider.notifier).refresh();
          await ref.read(authControllerProvider.notifier).refreshProfile();
        },
        child: view.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(children: [Padding(padding: const EdgeInsets.all(24), child: Text('$e'))]),
          data: (v) => ListView(
            padding: const EdgeInsets.fromLTRB(AppUi.pad, 4, AppUi.pad, AppUi.pad),
            children: [
              if (waiting > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppUi.gap),
                  child: ActionChip(
                    key: const ValueKey('waiting-chip'),
                    avatar: const Icon(Icons.cloud_upload_outlined, size: 18, color: AppColors.goldInk),
                    label: Text(l.waitingItems(waiting)),
                    backgroundColor: AppColors.goldSoft,
                    side: const BorderSide(color: AppColors.goldLine),
                    onPressed: () => context.push(Routes.waiting),
                  ),
                ),
              if (v.offline)
                _OfflineBanner(text: v.fetchedAt == null ? l.offlineNever : l.offlineBanner(fmtTime(v.fetchedAt))),
              if (v.trips.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 64),
                  child: Column(children: [
                    const Icon(Icons.event_available_outlined, size: 56, color: AppColors.ink3),
                    const SizedBox(height: 12),
                    Text(l.noTrips, key: const ValueKey('no-trips'), style: AppFonts.body(size: 18, weight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(l.noTripsWhy, textAlign: TextAlign.center, style: AppFonts.body(size: 15, color: AppColors.ink2)),
                  ]),
                )
              else
                for (final t in v.trips)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppUi.gap),
                    child: TripCard(trip: t, onTap: () => context.push(Routes.trip(t.tripId))),
                  ),
              if (v.fetchedAt != null && !v.offline)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(l.updatedAt(fmtTime(v.fetchedAt)), textAlign: TextAlign.center, style: AppFonts.body(size: 13, color: AppColors.ink3)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  final String text;
  const _OfflineBanner({required this.text});

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('offline-banner'),
        margin: const EdgeInsets.only(bottom: AppUi.gap),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.segmentBg, borderRadius: BorderRadius.circular(AppUi.controlRadius)),
        child: Row(children: [
          const Icon(Icons.signal_wifi_off, color: AppColors.ink2),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppFonts.body(size: 14.5, weight: FontWeight.w600, color: AppColors.ink2))),
        ]),
      );
}
