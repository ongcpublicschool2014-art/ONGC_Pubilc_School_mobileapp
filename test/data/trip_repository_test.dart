import 'package:fit_transport_crew/core/enums/transport_enums.g.dart';
import 'package:fit_transport_crew/data/repositories/trip_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// The day's trips: the server's answer becomes the phone's copy of the day.
void main() {
  test("the server's trips are kept for the day and read back with no signal", () async {
    final db = memoryDb();
    addTearDown(db.close);
    final api = FakeCrewApi()
      ..tripsReply = {
        'trips': [sampleTrip(id: 42, direction: 'DROP', start: '2026-12-01T15:30:00+05:30'), sampleTrip(id: 41)],
      };
    final repo = TripRepository(db, api);
    expect((await repo.cached('2026-12-01')).trips, isEmpty);

    final fresh = await repo.refresh('t' * 64, '2026-12-01');
    expect(fresh.trips.map((t) => t.tripId), [41, 42], reason: 'in the order they start');
    final t = fresh.trips.first;
    expect(t.direction, TripDirection.pickup);
    expect(t.status, TripStatus.scheduled);
    expect(t.isDriver, isTrue);
    expect(t.crew.map((c) => c.role), [TripStaffDutyRole.driver, TripStaffDutyRole.attender]);
    expect(t.stops.map((s) => s.name), ['Bus Depot', 'Temple Street'], reason: 'stops in visit order');
    expect(t.studentsExpected, 23);

    final cached = await repo.cached('2026-12-01');
    expect(cached.trips.map((t) => t.tripId), [41, 42]);
    expect(cached.fetchedAt, isNotNull);
    expect((await repo.cached('2026-12-02')).trips, isEmpty, reason: 'another day has nothing');
  });

  test('a refresh replaces the day: a trip taken off the crew member is gone', () async {
    final db = memoryDb();
    addTearDown(db.close);
    final api = FakeCrewApi()..tripsReply = {'trips': [sampleTrip(id: 41), sampleTrip(id: 42)]};
    final repo = TripRepository(db, api);
    await repo.refresh('t' * 64, '2026-12-01');
    api.tripsReply = {'trips': [sampleTrip(id: 42, status: 'CANCELLED')]};
    final v = await repo.refresh('t' * 64, '2026-12-01');
    expect(v.trips.single.status, TripStatus.cancelled);
    expect((await repo.cached('2026-12-01')).trips.single.tripId, 42);
  });

  test('no signal: the error is thrown and the copy is untouched', () async {
    final db = memoryDb();
    addTearDown(db.close);
    final api = FakeCrewApi()..tripsReply = {'trips': [sampleTrip()]};
    final repo = TripRepository(db, api);
    await repo.refresh('t' * 64, '2026-12-01');
    api.tripsError = offline;
    await expectLater(repo.refresh('t' * 64, '2026-12-01'), throwsA(offline));
    expect((await repo.cached('2026-12-01')).trips, hasLength(1));
  });
}
