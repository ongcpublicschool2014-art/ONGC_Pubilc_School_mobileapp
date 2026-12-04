import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:fit_transport_crew/core/services/gps_service.dart';
import 'package:fit_transport_crew/core/utils/api_error.dart';
import 'package:fit_transport_crew/data/local/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// The driver's phone as the bus's GPS (master prompt, phase 5): positions
/// kept one per interval with the battery level, sent oldest first in
/// batches a trip at a time, kept with no signal, dropped when the server
/// will never take them or they are older than 7 days, and held while the
/// trip's start still waits to be sent.
void main() {
  late AppDatabase db;
  late FakeCrewApi api;
  final t0 = DateTime.utc(2026, 12, 1, 1, 30); // 7:00 AM in India

  setUp(() {
    db = memoryDb();
    api = FakeCrewApi();
  });
  tearDown(() => db.close());

  GpsFix fix(int seconds, {double lat = 13.1}) => GpsFix(at: t0.add(Duration(seconds: seconds)), lat: lat, lon: 80.3, speedKmph: 20, accuracyM: 8);

  Future<List<GpsPing>> kept() => (db.select(db.gpsPings)..orderBy([(p) => OrderingTerm.asc(p.id)])).get();

  GpsSender sender({Set<int> held = const {}, DateTime? now}) => GpsSender(
        db: db,
        api: api,
        tokenOf: () async => 't' * 64,
        held: () async => held,
        clock: () => now ?? t0.add(const Duration(hours: 1)),
      );

  test('the recorder keeps one position per interval, with the battery read once a minute', () async {
    var reads = 0;
    final r = GpsRecorder(db: db, battery: () async => 90 - reads++, tripId: 41, tripDate: '2026-12-01', every: const Duration(seconds: 10));
    final keptNow = [for (final s in [0, 3, 9, 10, 20, 61, 65]) await r.record(fix(s))];
    expect(keptNow, [true, false, true, false, true, true, false], reason: '3 s is too soon; 9 s is within a fifth of 10 s');
    final rows = await kept();
    expect(rows.map((p) => p.recordedAt.difference(t0).inSeconds), [0, 9, 20, 61]);
    expect(rows.map((p) => p.batteryPct), [90, 90, 90, 89], reason: 'read again after a minute');
    expect((rows.first.tripId, rows.first.tripDate, rows.first.speedKmph, rows.first.accuracyM), (41, '2026-12-01', 20.0, 8.0));
  });

  test('the sender sends oldest first, 50 at a time, a trip at a time; sent ones leave the phone', () async {
    final a = GpsRecorder(db: db, battery: () async => null, tripId: 41, tripDate: '2026-12-01', every: const Duration(seconds: 10));
    final b = GpsRecorder(db: db, battery: () async => null, tripId: 42, tripDate: '2026-12-01', every: const Duration(seconds: 10));
    for (var i = 0; i < 60; i++) {
      await a.record(fix(i * 10));
    }
    await b.record(fix(5000));
    final report = await sender().flush();
    expect(api.gpsBatches.map((x) => (x.$1, x.$2.length)), [(41, 50), (41, 10), (42, 1)]);
    expect(api.gpsBatches.first.$2.first['at'], '2026-12-01T01:30:00.000Z');
    expect(api.gpsBatches.first.$2[1]['at'], '2026-12-01T01:30:10.000Z');
    expect(report.sent, 61);
    expect(await kept(), isEmpty);
  });

  test('with no signal they wait; a refusal of the whole trip drops them; refused ones are settled too', () async {
    final a = GpsRecorder(db: db, battery: () async => null, tripId: 41, tripDate: '2026-12-01', every: const Duration(seconds: 10));
    await a.record(fix(0));
    await a.record(fix(10));
    api.gpsError = offline;
    var r = await sender().flush();
    expect((r.stoppedOffline, (await kept()).length), (true, 2));

    api.gpsError = null;
    api.gpsReply = (p) => {'accepted': 1, 'duplicates': 0, 'refused': [{'i': 1, 'reason': 'no usable position'}]};
    r = await sender().flush();
    expect((r.sent, r.refused, (await kept()).length), (1, 1, 0));

    await a.record(fix(30));
    api.gpsError = const ApiError('NOT_PHONE_TRACKED', 'Bus BUS-07 is not followed by the phone.');
    r = await sender().flush();
    expect((r.dropped, (await kept()).length), (1, 0));
  });

  test('positions older than 7 days are dropped unsent; a trip whose start waits is held', () async {
    final a = GpsRecorder(db: db, battery: () async => null, tripId: 41, tripDate: '2026-12-01', every: const Duration(seconds: 10));
    final b = GpsRecorder(db: db, battery: () async => null, tripId: 42, tripDate: '2026-12-01', every: const Duration(seconds: 10));
    await a.record(fix(0));
    await b.record(fix(100));
    var r = await sender(now: t0.add(const Duration(days: 7, minutes: 1))).flush();
    expect((r.dropped, (await kept()).length), (1, 0), reason: "trip 41's is over 7 days old; trip 42's is sent");
    expect(api.gpsBatches.single.$1, 42);

    await a.record(fix(8 * 24 * 3600));
    r = await sender(held: {41}, now: t0.add(const Duration(days: 8, hours: 1))).flush();
    expect((await kept()).single.tripId, 41, reason: 'held while its start waits');
    expect(api.gpsBatches.length, 1);
  });

  test("startsWaiting names the trips whose start is still in the outbox", () async {
    Future<void> add(String uuid, String kind, String state, int trip) => db.into(db.outbox).insert(OutboxCompanion.insert(
          clientUuid: uuid,
          kind: kind,
          rpc: 'tr_crew_x',
          payload: jsonEncode({'p_row': {'trip_id': trip}}),
          label: 'x',
          state: Value(state),
          createdAt: t0,
        ));
    await add('a', 'trip_start', 'PENDING', 41);
    await add('b', 'trip_start', 'SYNCED', 42);
    await add('c', 'check_in', 'PENDING', 43);
    expect(await startsWaiting(db), {41});
  });
}
