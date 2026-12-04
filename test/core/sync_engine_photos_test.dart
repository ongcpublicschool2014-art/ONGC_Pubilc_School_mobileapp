import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:fit_transport_crew/core/services/photo_service.dart';
import 'package:fit_transport_crew/core/services/sync_engine.dart';
import 'package:fit_transport_crew/core/utils/api_error.dart';
import 'package:fit_transport_crew/data/local/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// The outbox with the trip writes: the client uuid in the row, photos
/// uploaded just before the write that needs them.
void main() {
  late AppDatabase db;
  late List<(String, Map<String, dynamic>)> sent;
  late List<String> uploads;
  Object? uploadAnswer;
  late SyncEngine engine;
  late PhotoStore photos;
  var now = DateTime(2026, 12, 1, 7);

  setUp(() {
    db = memoryDb();
    sent = [];
    uploads = [];
    uploadAnswer = null;
    now = DateTime(2026, 12, 1, 7);
    photos = PhotoStore(db);
    engine = SyncEngine(
      db: db,
      caller: (rpc, p) async {
        sent.add((rpc, p));
        return {'ok': true};
      },
      uploader: (token, kind, id, bytes) async {
        if (uploadAnswer is ApiError) throw uploadAnswer!;
        uploads.add('$kind/$id');
        return 'https://x/$kind/$id.jpg';
      },
      tokenOf: () async => 'tok',
      clock: () => now,
    );
  });
  tearDown(() => db.close());

  test("a trip write: its client uuid in the row; its photo uploaded first and the link sent; the bytes then dropped", () async {
    final p = await photos.save('odometer', fakePhoto);
    final id = await engine.enqueue(
      kind: 'trip_start',
      rpc: 'tr_crew_trip_start',
      payload: {
        'p_row': {'trip_id': 41, 'start_odometer_km': 1001, 'start_odometer_photo_url': {r'$photo': p}},
      },
      label: 'Start',
    );
    final r = await engine.drain();
    expect((r.sent, r.stop), (1, SyncStop.done));
    expect(uploads, ['odometer/$p']);
    final params = sent.single.$2;
    expect(params.keys.toSet(), {'p_row', 'p_token'}, reason: 'no p_client_uuid beside the row');
    expect(params['p_row'], {'trip_id': 41, 'start_odometer_km': 1001, 'start_odometer_photo_url': 'https://x/odometer/$p.jpg', 'client_uuid': id});
    final kept = await (db.select(db.photos)..where((x) => x.id.equals(p))).getSingle();
    expect(kept.bytes, isNull);
    expect(kept.url, 'https://x/odometer/$p.jpg');
  });

  test('a photo in a list (checklist answers) too; one uploaded before is not uploaded again', () async {
    final p = await photos.save('checklist', fakePhoto);
    await db.update(db.photos).write(const PhotosCompanion(url: Value('https://x/before.jpg')));
    await engine.enqueue(
      kind: 'checklist',
      rpc: 'tr_crew_checklist_save',
      payload: {
        'p_row': {
          'items': [
            {'item_id': 1, 'result': 'OK'},
            {'item_id': 2, 'result': 'FAIL', 'remarks': 'cracked', 'photo_url': {r'$photo': p}},
          ],
        },
      },
      label: 'Checklist',
    );
    await engine.drain();
    expect(uploads, isEmpty);
    expect((sent.single.$2['p_row'] as Map)['items'][1]['photo_url'], 'https://x/before.jpg');
  });

  test('no signal for the upload: the write waits like any other; a forced run tries again at once', () async {
    final p = await photos.save('bill', fakePhoto);
    await engine.enqueue(
      kind: 'expense',
      rpc: 'tr_crew_expense_save',
      payload: {
        'p_row': {'amount': 50, 'bill_photo_url': {r'$photo': p}},
      },
      label: 'Toll',
    );
    uploadAnswer = offline;
    expect((await engine.drain()).stop, SyncStop.offline);
    expect(sent, isEmpty);
    uploadAnswer = null;
    expect((await engine.drain()).stop, SyncStop.waiting, reason: 'its next try is in 30 s');
    expect((await engine.drain(force: true)).sent, 1, reason: 'the signal came back');
    expect(uploads, ['bill/$p']);
  });

  test('a photo no longer on the phone: the write is refused with the reason; removing a write removes its photos', () async {
    final gone = await engine.enqueue(
      kind: 'trip_end',
      rpc: 'tr_crew_trip_end',
      payload: {
        'p_row': {'end_odometer_photo_url': {r'$photo': 'nowhere'}},
      },
      label: 'End',
    );
    await engine.drain();
    final row = await engine.byUuid(gone);
    expect((row!.state, row.errorCode), (SyncEngine.failed, 'PHOTO_MISSING'));

    final p = await photos.save('odometer', fakePhoto);
    final id = await engine.enqueue(
      kind: 'trip_start',
      rpc: 'tr_crew_trip_start',
      payload: {
        'p_row': {'start_odometer_photo_url': {r'$photo': p}},
      },
      label: 'Start',
    );
    await engine.discard((await engine.byUuid(id))!.seq);
    expect(await photos.bytes(p), isNull);
    expect(await engine.byUuid(id), isNull);
    expect(jsonDecode(row.payload)['p_row']['client_uuid'], gone);
  });
}
