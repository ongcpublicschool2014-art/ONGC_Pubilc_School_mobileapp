import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/sync_engine.dart';
import '../../data/local/app_database.dart';
import 'auth_controller.dart';
import 'core_providers.dart';
import 'notice_providers.dart';
import 'records_providers.dart';
import 'tracking_providers.dart';
import 'trips_controller.dart';

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final api = ref.watch(crewApiProvider);
  return SyncEngine(
    db: ref.watch(databaseProvider),
    caller: api.call,
    uploader: api.uploadPhoto,
    tokenOf: () async => ref.read(authControllerProvider).session?.token,
  );
});

/// "N items waiting to send" on the home screen.
final waitingCountProvider = StreamProvider<int>((ref) => ref.watch(syncEngineProvider).watchWaiting());

/// The waiting / refused / sent items (Settings -> Waiting to send), and what
/// the trip screens lay over the phone's copy of the trips (TripOverlay).
final outboxItemsProvider = StreamProvider<List<OutboxData>>((ref) => ref.watch(syncEngineProvider).watchAll());

/// Runs the sync engine while the app is open: when the network comes back,
/// every 30 seconds while something waits, and when asked ([kick]; a new
/// write asks at once). In the background, workmanager runs it every 15
/// minutes (main.dart). After something was sent the trips are fetched again,
/// so the server's answer replaces the phone's guess.
class SyncCoordinator {
  final Ref ref;
  StreamSubscription<List<ConnectivityResult>>? _net;
  Timer? _timer, _news;

  SyncCoordinator(this.ref);

  void start({Stream<List<ConnectivityResult>>? connectivity}) {
    _net ??= (connectivity ?? Connectivity().onConnectivityChanged).listen((r) {
      if (r.any((c) => c != ConnectivityResult.none)) kick(force: true);
    });
    _timer ??= Timer.periodic(const Duration(seconds: 30), (_) async {
      final waiting = ref.read(waitingCountProvider).valueOrNull ?? 0;
      if (waiting > 0) await kick();
    });
    // what the office decided reaches the open app within 10 minutes (phase 5)
    _news ??= Timer.periodic(const Duration(minutes: 10), (_) => lookForNews());
  }

  /// [force]: try now even what waits for its next try (see SyncEngine.drain).
  /// The bus's positions go after the writes (a trip's start first).
  Future<SyncReport> kick({bool force = false}) async {
    final report = await ref.read(syncEngineProvider).drain(force: force);
    if (report.stop == SyncStop.sessionEnded) {
      await ref.read(authControllerProvider.notifier).sessionEnded();
      return report;
    }
    if (report.sent > 0 || report.failed > 0) {
      await ref.read(tripsControllerProvider.notifier).refresh();
      // the records (leave, fuel ...) too, once their screens have been opened
      if (ref.exists(recordsControllerProvider)) await ref.read(recordsControllerProvider.notifier).refresh();
    }
    final gps = await ref.read(gpsSenderProvider).flush();
    if (gps.sessionEnded) await ref.read(authControllerProvider.notifier).sessionEnded();
    return report;
  }

  /// The trips, the records and the expenses again, for what the office
  /// decided (each refresh shows the news as notifications). Quiet with no
  /// signal or signed out.
  Future<void> lookForNews() async {
    final token = ref.read(authControllerProvider).session?.token;
    if (token == null) return;
    await ref.read(tripsControllerProvider.notifier).refresh();
    await ref.read(recordsControllerProvider.notifier).refresh();
    final requests = ref.read(recordsControllerProvider).valueOrNull;
    if (requests == null || requests.error != null) return;
    try {
      final exp = await ref.read(crewApiProvider).expenses(token);
      await ref.read(decisionWatcherProvider).records(requests.json, expenses: exp['expenses'] as List? ?? const []);
    } catch (_) {}
  }

  void dispose() {
    _net?.cancel();
    _timer?.cancel();
    _news?.cancel();
  }
}

final syncCoordinatorProvider = Provider<SyncCoordinator>((ref) {
  final c = SyncCoordinator(ref);
  ref.onDispose(c.dispose);
  return c;
});
