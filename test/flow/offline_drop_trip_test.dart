import 'package:fit_transport_crew/core/enums/transport_enums.g.dart';
import 'package:fit_transport_crew/core/services/location_service.dart';
import 'package:fit_transport_crew/core/services/photo_service.dart';
import 'package:fit_transport_crew/core/services/sync_engine.dart';
import 'package:fit_transport_crew/data/models/checklist.dart';
import 'package:fit_transport_crew/data/models/rider.dart';
import 'package:fit_transport_crew/data/models/trip.dart';
import 'package:fit_transport_crew/data/repositories/trip_actions.dart';
import 'package:fit_transport_crew/data/repositories/trip_overlay.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// The master prompt's offline test: a whole DROP trip with no signal
/// (check in, checklist, the children and a teacher boarded at school, start
/// with the meter photo, "Arrived" and the drops at each stop, an expense
/// with its bill, a breakdown, the end with its photo and the post-trip
/// check), shown on the phone as it goes; then the signal comes back and
/// every write reaches the server once, in the order made, each photo
/// uploaded just before it.
void main() {
  test('a DROP trip done with no signal is shown as done, then sent in order when the signal comes back', () async {
    final db = memoryDb();
    addTearDown(db.close);
    var online = false;
    final calls = <(String, Map<String, dynamic>)>[];
    final uploads = <String>[];
    var now = DateTime.parse('2026-12-01T15:20:00+05:30');
    final engine = SyncEngine(
      db: db,
      caller: (rpc, p) async {
        if (!online) throw offline;
        calls.add((rpc, Map<String, dynamic>.from(p['p_row'] as Map)));
        return {'ok': true};
      },
      uploader: (token, kind, id, bytes) async {
        if (!online) throw offline;
        uploads.add(id);
        return 'https://zt/$kind/$id.jpg';
      },
      tokenOf: () async => 'tok',
      clock: () => now,
    );
    final actions = TripActions(engine, clock: () => now);
    final photos = PhotoStore(db);
    final roster = rosterTrip();
    final server = {
      ...sampleTrip(direction: 'DROP', start: '2026-12-01T15:30:00+05:30'),
      'vehicle_odometer_km': 1000,
      'students': roster['students'],
      'staff_riders': roster['staff_riders'],
    };
    final fetched = DateTime.parse('2026-12-01T15:00:00+05:30');
    Future<Trip> seen() async => TripOverlay.apply([server], await db.select(db.outbox).get(), fetched).single;
    Rider who(Trip t, String key) => t.riders.firstWhere((r) => r.key == key);
    const bus = GeoPoint(13.07, 80.26);

    var trip = Trip.fromJson(server);
    await actions.checkIn(trip, label: 'Check in');
    await actions.saveChecklist(trip, ChecklistItemPhase.preTrip,
        const [ChecklistAnswer(1, TripChecklistResult.ok), ChecklistAnswer(3, TripChecklistResult.ok)], label: 'Checklist');
    trip = await seen();
    expect(checklistGaps(checklistOf(sampleMe), trip.answers, ChecklistItemPhase.preTrip, trip.direction).ok, isTrue);
    // at school: Anu, Bala and Mr Ravi board (Chitra's parents said she is absent)
    await actions.mark(trip, [for (final k in ['s101', 's102', 'f5']) RiderMark(who(trip, k), TripStudentStatus.boarded)], label: 'Boarded');

    final meter1 = await photos.save('odometer', fakePhoto);
    await actions.start(await seen(), km: 1001, photoId: meter1, at: bus, label: 'Start');
    now = now.add(const Duration(minutes: 10));
    // the depot: the children get off, Anu to her father
    trip = await seen();
    await actions.arrive(trip, trip.stops.firstWhere((s) => s.stopId == 1), at: bus, label: 'Arrived depot');
    await actions.mark(trip, [
      RiderMark(who(trip, 's101'), TripStudentStatus.alighted, handedOverTo: 'Kumar', relation: TripStudentHandoverRelation.father),
      RiderMark(who(trip, 's102'), TripStudentStatus.alighted),
    ], label: 'Dropped');
    now = now.add(const Duration(minutes: 10));
    final bill = await photos.save('bill', fakePhoto);
    await actions.addExpense(await seen(), type: TripExpenseType.toll, amount: 45, photoId: bill, label: 'Toll');
    await actions.raiseEvent(await seen(), TripEventType.breakdown, remarks: 'Flat tyre, fixed', at: bus, label: 'Breakdown');
    // Temple Street: the teacher gets off
    trip = await seen();
    await actions.arrive(trip, trip.stops.firstWhere((s) => s.stopId == 2), at: bus, label: 'Arrived temple');
    await actions.mark(trip, [RiderMark(who(trip, 'f5'), TripStudentStatus.alighted)], label: 'Dropped');
    expect((await seen()).onBus, isEmpty, reason: 'nobody on the bus: the trip may end');
    now = now.add(const Duration(minutes: 25));
    final meter2 = await photos.save('odometer', fakePhoto);
    await actions.end(await seen(), km: 1034, photoId: meter2, post: const [ChecklistAnswer(9, TripChecklistResult.ok)], at: bus, label: 'End');

    // no signal: nothing went, but the phone shows the trip as done
    expect((await engine.drain()).stop, SyncStop.offline);
    trip = await seen();
    expect((trip.status, trip.startOdometer, trip.endOdometer, trip.runningKm), (TripStatus.completed, 1001.0, 1034.0, 33.0));
    expect(trip.pending, containsAll([WriteKind.start, WriteKind.end, WriteKind.expense, WriteKind.event, WriteKind.attendance, WriteKind.stopArrive]));
    expect(trip.stops.every((s) => s.arrived), isTrue);
    expect([for (final r in trip.riders) (r.key, r.status)], [
      ('s101', TripStudentStatus.alighted), ('s102', TripStudentStatus.alighted), ('s103', TripStudentStatus.absent),
      ('f5', TripStudentStatus.alighted),
    ]);
    expect(calls, isEmpty);
    expect(uploads, isEmpty);

    // the signal comes back
    online = true;
    final r = await engine.drain(force: true);
    expect((r.sent, r.failed, r.stop), (11, 0, SyncStop.done));
    expect(calls.map((c) => c.$1), [
      'tr_crew_check_in', 'tr_crew_checklist_save', 'tr_crew_attendance_save', 'tr_crew_trip_start',
      'tr_crew_stop_arrive', 'tr_crew_attendance_save', 'tr_crew_expense_save', 'tr_crew_event_save',
      'tr_crew_stop_arrive', 'tr_crew_attendance_save', 'tr_crew_trip_end',
    ]);
    expect(uploads, [meter1, bill, meter2], reason: 'each photo just before its write');
    expect((calls[5].$2['marks'] as List).first, containsPair('handover_relation', 'FATHER'));
    final start = calls[3].$2, end = calls[10].$2;
    expect((start['start_odometer_km'], start['start_odometer_photo_url'], start['latitude']), (1001.0, 'https://zt/odometer/$meter1.jpg', 13.07));
    expect((end['end_odometer_km'], end['end_odometer_photo_url']), (1034.0, 'https://zt/odometer/$meter2.jpg'));
    expect(end['checklist'], [
      {'item_id': 9, 'result': 'OK'},
    ]);
    expect(calls[6].$2['bill_photo_url'], 'https://zt/bill/$bill.jpg');
    expect(calls.map((c) => c.$2['client_uuid']).toSet().length, 11, reason: 'each write its own client uuid');
    expect(DateTime.parse(end['client_at'] as String).isAfter(DateTime.parse(start['client_at'] as String)), isTrue,
        reason: "the phone's time of each step, not the time it was sent");

    // all sent: the photos' bytes are gone, nothing waits, a second run sends nothing
    expect(await (db.select(db.photos)..where((p) => p.bytes.isNotNull())).get(), isEmpty);
    expect(await engine.watchWaiting().first, 0);
    expect((await engine.drain()).sent, 0);
  });
}
