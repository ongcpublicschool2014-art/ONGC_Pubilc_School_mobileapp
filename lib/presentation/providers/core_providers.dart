import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/app_lock.dart';
import '../../core/services/crew_api.dart';
import '../../core/services/device_identity.dart';
import '../../core/services/key_store.dart';
import '../../core/services/location_service.dart';
import '../../core/services/photo_service.dart';
import '../../core/services/session_store.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/trip_repository.dart';

/// The services the app is built from. Tests override them with fakes
/// (MemoryKeyStore, an in-memory database, a fake CrewApi).
final keyStoreProvider = Provider<KeyStore>((ref) => const SecureKeyStore());

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final crewApiProvider = Provider<CrewApi>((ref) => SupabaseCrewApi(Supabase.instance.client));

final sessionStoreProvider = Provider<SessionStore>((ref) => SessionStore(ref.watch(keyStoreProvider)));

final appLockProvider = Provider<AppLock>((ref) => AppLock(ref.watch(keyStoreProvider)));

/// The phone as sent at sign-in (DeviceIdentity: id, platform, model,
/// Android and app versions). Tests give a fixed one: reading the real
/// phone's details is platform I/O.
final deviceDescriberProvider =
    Provider<Future<Map<String, dynamic>> Function()>((ref) => () => DeviceIdentity.describe(ref.read(keyStoreProvider)));

final tripRepositoryProvider = Provider<TripRepository>((ref) => TripRepository(ref.watch(databaseProvider), ref.watch(crewApiProvider)));

/// Photos waiting on the phone for their upload.
final photoStoreProvider = Provider<PhotoStore>((ref) => PhotoStore(ref.watch(databaseProvider)));

/// The camera (tests give a fixed picture).
final photoTakerProvider = Provider<PhotoTaker>((ref) => takePhoto);

/// Where the phone is, once (tests give a fixed place or none).
final locatorProvider = Provider<PositionFinder>((ref) => () => currentPosition());

/// The phone's clock (tests set the time).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
