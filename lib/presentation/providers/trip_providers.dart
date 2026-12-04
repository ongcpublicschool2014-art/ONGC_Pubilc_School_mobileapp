import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/app_database.dart';
import '../../data/models/checklist.dart';
import '../../data/models/trip.dart';
import '../../data/repositories/trip_actions.dart';
import '../../data/repositories/trip_overlay.dart';
import '../../data/repositories/trip_repository.dart';
import 'auth_controller.dart';
import 'core_providers.dart';
import 'sync_providers.dart';
import 'trips_controller.dart';

/// The day's trips as the screens show them: the phone's copy of the
/// server's answer with the crew member's own writes laid over it
/// (TripOverlay), so what was done with no signal shows at once.
final tripsViewProvider = Provider<AsyncValue<TripsView>>((ref) {
  final base = ref.watch(tripsControllerProvider);
  final outbox = ref.watch(outboxItemsProvider).valueOrNull ?? const <OutboxData>[];
  return base.whenData((v) => v.withTrips(TripOverlay.apply(v.raw, outbox, v.fetchedAt)));
});

/// One trip of the day, or null (not one of theirs, or not loaded yet).
final tripProvider = Provider.family<Trip?, int>(
    (ref, id) => ref.watch(tripsViewProvider).valueOrNull?.trips.where((t) => t.tripId == id).firstOrNull);

/// The trip's expenses entered on this phone.
final tripExpensesProvider = Provider.family<List<ExpenseEntry>, int>(
    (ref, id) => ExpenseEntry.ofTrip(id, ref.watch(outboxItemsProvider).valueOrNull ?? const <OutboxData>[]));

Map<String, dynamic> _me(Ref ref) => ref.watch(authControllerProvider.select((a) => a.session?.me)) ?? const {};

/// The school's rules for the app (Transport Setup), from the profile.
final crewRulesProvider = Provider<CrewRules>((ref) => CrewRules.fromMe(_me(ref)));

/// The school's checklist (Transport Setup), from the profile.
final checklistItemsProvider = Provider<List<ChecklistItem>>((ref) => checklistOf(_me(ref)));

/// The trip writes (each to the outbox, then sent at once when there is signal).
final tripActionsProvider = Provider<TripActions>((ref) => TripActions(ref.watch(syncEngineProvider), clock: ref.watch(clockProvider)));

extension SendSoon on WidgetRef {
  /// After a write: send it now if there is signal (the screen never waits for it).
  void sendSoon() => unawaited(read(syncCoordinatorProvider).kick(force: true));
}
