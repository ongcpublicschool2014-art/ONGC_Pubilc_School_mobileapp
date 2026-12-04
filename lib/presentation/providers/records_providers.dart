import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/api_error.dart';
import '../../data/local/app_database.dart';
import '../../data/models/records.dart';
import '../../data/repositories/record_actions.dart';
import '../../data/repositories/records_overlay.dart';
import '../../data/repositories/records_repository.dart';
import 'auth_controller.dart';
import 'core_providers.dart';
import 'notice_providers.dart';
import 'sync_providers.dart';

final recordsRepositoryProvider =
    Provider<RecordsRepository>((ref) => RecordsRepository(ref.watch(databaseProvider), ref.watch(crewApiProvider)));

/// The server's answer about the crew member's requests (or the phone's copy
/// of it), and why it could not be fetched now, if it could not.
typedef RecordsSnapshot = ({Map<String, dynamic> json, DateTime? fetchedAt, ApiError? error});

/// The phone's copy at once, then the server's when there is signal.
class RecordsController extends AsyncNotifier<RecordsSnapshot> {
  @override
  Future<RecordsSnapshot> build() async {
    final token = ref.watch(authControllerProvider.select((a) => a.session?.token));
    final c = await ref.read(recordsRepositoryProvider).cached();
    if (token != null) Future.microtask(refresh);
    return (json: c.json, fetchedAt: c.fetchedAt, error: null);
  }

  Future<void> refresh() async {
    final token = ref.read(authControllerProvider).session?.token;
    if (token == null) return;
    final repo = ref.read(recordsRepositoryProvider);
    try {
      final r = await repo.refresh(token);
      state = AsyncData((json: r.json, fetchedAt: r.fetchedAt, error: null));
      // what the office decided since the phone last looked: a notification (phase 5)
      try {
        await ref.read(decisionWatcherProvider).records(r.json);
      } catch (_) {}
    } on ApiError catch (e) {
      if (e.sessionEnded) {
        await ref.read(authControllerProvider.notifier).sessionEnded();
        return;
      }
      final c = await repo.cached();
      state = AsyncData((json: c.json, fetchedAt: c.fetchedAt, error: e));
    }
  }
}

final recordsControllerProvider = AsyncNotifierProvider<RecordsController, RecordsSnapshot>(RecordsController.new);

/// The records as the screens show them: the copy with this phone's waiting
/// writes laid over it (RecordsOverlay).
final crewRequestsProvider = Provider<AsyncValue<CrewRequests>>((ref) {
  final base = ref.watch(recordsControllerProvider);
  final outbox = ref.watch(outboxItemsProvider).valueOrNull ?? const <OutboxData>[];
  return base.whenData((v) => RecordsOverlay.apply(v.json, outbox, v.fetchedAt));
});

/// The writes about the crew member's records.
final recordActionsProvider = Provider<RecordActions>((ref) => RecordActions(ref.watch(syncEngineProvider), clock: ref.watch(clockProvider)));

/// A month's records ('YYYY-MM'): the server's, or the copy kept when there is no signal.
final historyProvider = FutureProvider.autoDispose.family<({CrewHistory? history, bool offline}), String>((ref, month) async {
  final token = ref.watch(authControllerProvider.select((a) => a.session?.token));
  if (token == null) return (history: null, offline: true);
  try {
    return await ref.read(recordsRepositoryProvider).history(token, month);
  } on ApiError catch (e) {
    if (e.sessionEnded) await ref.read(authControllerProvider.notifier).sessionEnded();
    return (history: null, offline: true);
  }
});
