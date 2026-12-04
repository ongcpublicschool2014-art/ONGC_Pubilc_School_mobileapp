import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// The day's trips as the server last sent them (tr_crew_trips), so the app
/// shows them with no signal. One row per trip; [json] is the trip object.
class CachedTrips extends Table {
  IntColumn get tripId => integer()();
  TextColumn get tripDate => text()(); // yyyy-MM-dd
  TextColumn get json => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {tripId};
}

/// Every write waiting for the server, in the order it was made (docs/
/// DRIVER_APP_DESIGN.md section 5). [payload] is the call's parameters
/// without the token; it carries `p_client_uuid`, so a retry is never a
/// second record. [state]: PENDING, FAILED (the server refused; [lastError]
/// says why) or SYNCED (kept a week, for the item badges).
class Outbox extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get clientUuid => text().unique()();
  TextColumn get kind => text()();
  TextColumn get rpc => text()();
  TextColumn get payload => text()();
  TextColumn get label => text()();
  TextColumn get state => text().withDefault(const Constant('PENDING'))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextTryAt => dateTime().nullable()();
  TextColumn get errorCode => text().nullable()();
  TextColumn get lastError => text().nullable()();
  TextColumn get result => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get doneAt => dateTime().nullable()();
}

/// Small values the app remembers between runs (when trips were last fetched,
/// the last sync, ...).
class KeyValues extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// A photo taken on the phone (odometer, bill, checklist, event), already
/// made small (<= 200 KB), kept until it is uploaded. An outbox row that
/// needs it carries `{"$photo": id}`; the sync engine uploads it just before
/// that row ([url] then holds the stored link) and drops the bytes once the
/// row is sent.
class Photos extends Table {
  TextColumn get id => text()(); // UUID v4, also its name in storage
  TextColumn get kind => text()(); // odometer, bill, checklist, event
  BlobColumn get bytes => blob().nullable()();
  TextColumn get url => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get uploadedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Where the bus was, on a trip of a bus the driver's phone follows
/// (MOBILE_GPS, phase 5): one position every few seconds (Transport Setup's
/// GPS interval), kept until tr_crew_gps_pings takes it. Sent oldest first,
/// apart from the outbox (a position is never "refused" by the trip's
/// rules); kept 7 days at most, as the server takes none older.
class GpsPings extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get tripId => integer()();
  TextColumn get tripDate => text()(); // yyyy-MM-dd
  DateTimeColumn get recordedAt => dateTime()();
  RealColumn get lat => real()();
  RealColumn get lon => real()();
  RealColumn get speedKmph => real().nullable()();
  RealColumn get heading => real().nullable()();
  RealColumn get accuracyM => real().nullable()();
  RealColumn get altitudeM => real().nullable()();
  IntColumn get batteryPct => integer().nullable()();
}

@DriftDatabase(tables: [CachedTrips, Outbox, KeyValues, Photos, GpsPings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// The phone's database file (app documents folder).
  factory AppDatabase.open() => AppDatabase(driftDatabase(
        name: 'fit_crew',
        // the browser preview (flutter run -d edge): web/sqlite3.wasm and web/drift_worker.js
        web: DriftWebOptions(sqlite3Wasm: Uri.parse('sqlite3.wasm'), driftWorker: Uri.parse('drift_worker.js')),
      ));

  /// 1: trips, outbox, key values. 2: photos (phase 2, the driver's trip).
  /// 3: the bus's positions (phase 5, the driver's phone as its GPS).
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) await m.createTable(photos);
          if (from < 3) await m.createTable(gpsPings);
        },
      );

  Future<String?> getValue(String key) async =>
      (await (select(keyValues)..where((k) => k.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setValue(String key, String value) =>
      into(keyValues).insertOnConflictUpdate(KeyValuesCompanion.insert(key: key, value: value));

  /// Signing out: nothing of the crew member stays on the phone.
  Future<void> clearAll() => transaction(() async {
        await delete(cachedTrips).go();
        await delete(outbox).go();
        await delete(keyValues).go();
        await delete(photos).go();
        await delete(gpsPings).go();
      });
}
