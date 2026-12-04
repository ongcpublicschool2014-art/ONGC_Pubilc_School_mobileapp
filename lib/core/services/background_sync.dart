import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:workmanager/workmanager.dart';

import '../../config/supabase_config.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/decision_watcher.dart';
import '../../presentation/providers/language_provider.dart';
import '../utils/formatters.dart';
import 'crew_api.dart';
import 'gps_service.dart';
import 'key_store.dart';
import 'notification_service.dart';
import 'session_store.dart';
import 'sync_engine.dart';

const backgroundSyncTask = 'fit-crew-sync';

/// Runs in its own isolate when Android's WorkManager wakes the app
/// (every 15 minutes, only with a network): sends what waits in the outbox,
/// then the bus's positions (phase 5), then looks for what the office
/// decided and shows it as notifications. The server takes each write and
/// position once (client_uuid, the position's time), so a run that overlaps
/// the open app's own sync does no harm.
@pragma('vm:entry-point')
void backgroundSyncDispatcher() {
  Workmanager().executeTask((task, input) async {
    WidgetsFlutterBinding.ensureInitialized();
    const keys = SecureKeyStore();
    final session = await SessionStore(keys).load();
    if (session == null) return true;
    try {
      await Supabase.initialize(url: SupabaseConfig.url, publishableKey: SupabaseConfig.anonKey);
    } catch (_) {} // already initialised in this isolate
    final db = AppDatabase.open();
    try {
      final api = SupabaseCrewApi(Supabase.instance.client);
      final sync = await SyncEngine(db: db, caller: api.call, uploader: api.uploadPhoto, tokenOf: () async => session.token).drain(force: true);
      if (sync.stop == SyncStop.sessionEnded) return true; // the app signs out when it opens
      await GpsSender(db: db, api: api, tokenOf: () async => session.token, held: () => startsWaiting(db)).flush();
      final texts = await textsFromStore(keys);
      try {
        await DecisionWatcher(db: db, show: CrewNotifications.show, texts: () => texts).check(api, session.token, isoDate(DateTime.now()));
      } catch (_) {} // no signal: next time
    } finally {
      await db.close();
    }
    return true;
  });
}

/// Registers the 15-minute background sync (Android only).
Future<void> registerBackgroundSync() async {
  if (kIsWeb || !Platform.isAndroid) return;
  await Workmanager().initialize(backgroundSyncDispatcher);
  await Workmanager().registerPeriodicTask(
    backgroundSyncTask,
    backgroundSyncTask,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}
