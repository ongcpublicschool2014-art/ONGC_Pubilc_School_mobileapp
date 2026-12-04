import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;

import 'package:fit_transport_crew/core/services/sync_engine.dart';
import 'package:fit_transport_crew/core/utils/api_error.dart';
import 'package:fit_transport_crew/data/local/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// The outbox engine: order, retry with backoff, refusals, an ended session.
void main() {
  late AppDatabase db;
  late List<(String, Map<String, dynamic>)> sent;
  late Object? Function(String rpc, Map<String, dynamic> p) answer;
  late DateTime now;
  late SyncEngine engine;

  setUp(() {
    db = memoryDb();
    sent = [];
    answer = (_, _) => {'ok': true};
    now = DateTime(2026, 12, 1, 7);
    engine = SyncEngine(
      db: db,
      caller: (rpc, p) async {
        sent.add((rpc, p));
        final a = answer(rpc, p);
        if (a is ApiError) throw a;
        return a;
      },
      tokenOf: () async => 'tok',
      clock: () => now,
    );
  });
  tearDown(() => db.close());

  Future<List<OutboxData>> rows() => (db.select(db.outbox)..orderBy([(o) => OrderingTerm.asc(o.seq)])).get();

  test('writes go in the order made, with the token and the client uuid', () async {
    final a = await engine.enqueue(kind: 'trip_start', rpc: 'tr_crew_trip_start', payload: {'p_trip_id': 1}, label: 'Start');
    await engine.enqueue(kind: 'trip_end', rpc: 'tr_crew_trip_end', payload: {'p_trip_id': 1}, label: 'End');
    final r = await engine.drain();
    expect(r.sent, 2);
    expect(r.stop, SyncStop.done);
    expect(sent.map((s) => s.$1), ['tr_crew_trip_start', 'tr_crew_trip_end']);
    expect(sent.first.$2, {'p_trip_id': 1, 'p_client_uuid': a, 'p_token': 'tok'});
    expect((await rows()).map((o) => o.state), [SyncEngine.synced, SyncEngine.synced]);
    expect(jsonDecode((await rows()).first.result!), {'ok': true});
  });

  test('no signal: the row waits 30 s, then 1 minute, and the rows behind it keep their place', () async {
    await engine.enqueue(kind: 'a', rpc: 'first', payload: {}, label: 'A');
    await engine.enqueue(kind: 'b', rpc: 'second', payload: {}, label: 'B');
    answer = (_, _) => offline;
    var r = await engine.drain();
    expect(r.stop, SyncStop.offline);
    expect(sent.map((s) => s.$1), ['first'], reason: 'the second must not overtake the first');
    var first = (await rows()).first;
    expect(first.attempts, 1);
    expect(first.nextTryAt, now.add(const Duration(seconds: 30)));
    expect(first.errorCode, ApiError.offline);

    r = await engine.drain();
    expect(r.stop, SyncStop.waiting, reason: 'not yet time to try again');
    expect(sent, hasLength(1));

    now = now.add(const Duration(seconds: 31));
    await engine.drain();
    first = (await rows()).first;
    expect(first.attempts, 2);
    expect(first.nextTryAt, now.add(const Duration(minutes: 1)));

    answer = (_, _) => {'ok': true};
    now = now.add(const Duration(minutes: 2));
    r = await engine.drain();
    expect(r.sent, 2);
    expect(sent.map((s) => s.$1), ['first', 'first', 'first', 'second']);
  });

  test('backoff grows to 30 minutes', () {
    expect(SyncEngine.backoff(1), const Duration(seconds: 30));
    expect(SyncEngine.backoff(4), const Duration(minutes: 4));
    expect(SyncEngine.backoff(12), const Duration(minutes: 30));
  });

  test('a refusal is kept with the reason; the rest still go; send again or remove', () async {
    await engine.enqueue(kind: 'a', rpc: 'start', payload: {}, label: 'Start');
    await engine.enqueue(kind: 'b', rpc: 'fuel', payload: {}, label: 'Fuel');
    answer = (rpc, _) => rpc == 'start' ? const ApiError('ODOMETER_BELOW_LAST', 'Start 1200 is below the last reading 1500.') : {'ok': 1};
    final r = await engine.drain();
    expect(r.sent, 1);
    expect(r.failed, 1);
    final start = (await rows()).first;
    expect(start.state, SyncEngine.failed);
    expect(start.errorCode, 'ODOMETER_BELOW_LAST');
    expect(start.lastError, contains('below the last reading'));
    expect(await engine.watchWaiting().first, 1);

    answer = (_, _) => {'ok': 1};
    await engine.retry(start.seq);
    await engine.drain();
    expect((await rows()).first.state, SyncEngine.synced);
    expect(await engine.watchWaiting().first, 0);

    await engine.enqueue(kind: 'c', rpc: 'x', payload: {}, label: 'X');
    final x = (await rows()).last;
    await engine.discard(x.seq);
    expect(await rows(), hasLength(2));
  });

  test('an ended session stops everything and keeps the rows', () async {
    await engine.enqueue(kind: 'a', rpc: 'start', payload: {}, label: 'Start');
    answer = (_, _) => const ApiError(ApiError.sessionRevoked, 'Please sign in again.');
    final r = await engine.drain();
    expect(r.stop, SyncStop.sessionEnded);
    expect((await rows()).single.state, SyncEngine.pending);
  });

  test('nothing is sent without a session; sent rows are forgotten after a week', () async {
    final noToken = SyncEngine(db: db, caller: (_, _) async => null, tokenOf: () async => null, clock: () => now);
    await noToken.enqueue(kind: 'a', rpc: 'x', payload: {}, label: 'X');
    expect((await noToken.drain()).stop, SyncStop.noSession);

    await engine.drain();
    expect((await rows()).single.state, SyncEngine.synced);
    now = now.add(const Duration(days: 8));
    await engine.drain();
    expect(await rows(), isEmpty);
  });
}
