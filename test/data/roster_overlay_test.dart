import 'dart:convert';

import 'package:fit_transport_crew/core/enums/transport_enums.g.dart';
import 'package:fit_transport_crew/core/services/sync_engine.dart';
import 'package:fit_transport_crew/core/utils/trip_rules.dart';
import 'package:fit_transport_crew/data/local/app_database.dart';
import 'package:fit_transport_crew/data/models/rider.dart';
import 'package:fit_transport_crew/data/models/trip.dart';
import 'package:fit_transport_crew/data/repositories/trip_actions.dart';
import 'package:fit_transport_crew/data/repositories/trip_overlay.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// The roster (transport_36): the riders of a trip, the attendance marks and
/// "Arrived" laid over the phone's copy, riders added on the phone.
void main() {
  late AppDatabase db;
  late SyncEngine engine;
  late TripActions actions;
  var at = DateTime.parse('2026-12-01T15:05:00+05:30');
  final fetched = DateTime.parse('2026-12-01T15:00:00+05:30');

  setUp(() {
    at = DateTime.parse('2026-12-01T15:05:00+05:30');
    db = memoryDb();
    engine = SyncEngine(db: db, caller: (_, _) async => throw offline, tokenOf: () async => 'tok', clock: () => at);
    actions = TripActions(engine, clock: () => at);
  });
  tearDown(() => db.close());

  Future<List<OutboxData>> rows() => db.select(db.outbox).get();
  Map<String, dynamic> rowOf(OutboxData o) => Map<String, dynamic>.from(jsonDecode(o.payload)['p_row'] as Map);
  Future<Trip> seen(Map<String, dynamic> server) async => TripOverlay.apply([server], await rows(), fetched).single;
  Rider who(Trip t, String key) => t.riders.firstWhere((r) => r.key == key);

  test('the riders come with the trip, in their kinds; a rider knows what one tap does', () {
    final t = Trip.fromJson(rosterTrip());
    expect(t.students.map((r) => r.key), ['s101', 's102', 's103']);
    expect(t.staffRiders.single.key, 'f5');
    final chitra = who(t, 's103');
    expect((chitra.status, chitra.toldBefore, chitra.code, chitra.detail), (TripStudentStatus.absent, true, 'A103', 'I A'));
    expect(who(t, 's101').ref, {'kind': 'STUDENT', 'trip_student_id': 101});
    expect(who(t, 'f5').ref, {'kind': 'STAFF', 'enrollment_id': 5});

    const anu = Rider(kind: RiderKind.student, tripStudentId: 1);
    expect(anu.tapTo(TripDirection.drop), TripStudentStatus.boarded);
    const onBus = Rider(kind: RiderKind.student, tripStudentId: 1, status: TripStudentStatus.boarded);
    expect(onBus.tapTo(TripDirection.drop), TripStudentStatus.alighted, reason: 'a drop: the second tap drops them at their stop');
    expect(onBus.tapTo(TripDirection.pickup), isNull, reason: 'a pickup: the choices instead (they get off at school, all together)');
    expect(anu.choices(TripDirection.pickup), isNot(contains(TripStudentStatus.returnedToSchool)));
    expect(anu.choices(TripDirection.drop), contains(TripStudentStatus.returnedToSchool));
    expect(who(t, 'f5').choices(TripDirection.drop), isNot(anyOf(contains(TripStudentStatus.parentPickup), contains(TripStudentStatus.returnedToSchool))));
  });

  test('marks with no signal show at once, as waiting; staff too; the handover only when they got off', () async {
    final server = rosterTrip(status: 'IN_PROGRESS');
    var t = Trip.fromJson(server);
    await actions.mark(t, [RiderMark(who(t, 's101'), TripStudentStatus.boarded), RiderMark(who(t, 'f5'), TripStudentStatus.boarded)], label: 'Board');
    at = at.add(const Duration(minutes: 10));
    t = await seen(server);
    expect(t.onBus.map((r) => r.key), ['s101', 'f5']);
    expect(who(t, 's101').pending, isTrue);
    await actions.mark(t, [
      RiderMark(who(t, 's101'), TripStudentStatus.alighted, handedOverTo: 'Kumar', relation: TripStudentHandoverRelation.father),
      RiderMark(who(t, 'f5'), TripStudentStatus.absent, handedOverTo: 'nobody'),
    ], label: 'Drop');
    t = await seen(server);
    final anu = who(t, 's101');
    expect((anu.status, anu.handedOverTo, anu.handoverRelation, anu.alightedAt != null, anu.boardedAt != null),
        (TripStudentStatus.alighted, 'Kumar', TripStudentHandoverRelation.father, true, true));
    expect((who(t, 'f5').status, who(t, 'f5').handedOverTo), (TripStudentStatus.absent, ''));
    expect(t.onBus, isEmpty);
    expect(t.pending, {WriteKind.attendance});

    final marks = rowOf((await rows()).last)['marks'] as List;
    expect(marks, [
      {'kind': 'STUDENT', 'trip_student_id': 101, 'status': 'ALIGHTED', 'at': at.toUtc().toIso8601String(),
       'handed_over_to': 'Kumar', 'handover_relation': 'FATHER'},
      {'kind': 'STAFF', 'enrollment_id': 5, 'status': 'ABSENT', 'at': at.toUtc().toIso8601String()},
    ]);
  });

  test("an older mark from this phone does not undo a newer one in the server's copy (another phone's)", () async {
    final server = rosterTrip(status: 'IN_PROGRESS');
    (server['students'] as List)[0] = {
      ...(server['students'] as List)[0] as Map<String, dynamic>,
      'status': 'ALIGHTED',
      'marked_client_at': '2026-12-01T15:30:00+05:30',
    };
    final t = Trip.fromJson(server);
    await actions.mark(t, [RiderMark(who(t, 's101'), TripStudentStatus.boarded)], label: 'Board');
    expect(who(await seen(server), 's101').status, TripStudentStatus.alighted);
  });

  test('"Arrived" at a stop: the first time stays', () async {
    final server = rosterTrip(status: 'IN_PROGRESS');
    var t = Trip.fromJson(server);
    final depot = t.stops.firstWhere((s) => s.stopId == 1);
    await actions.arrive(t, depot, label: 'Arrived');
    final first = at;
    at = at.add(const Duration(minutes: 3));
    await actions.arrive(await seen(server), depot, label: 'Arrived again');
    t = await seen(server);
    final s = t.stops.firstWhere((s) => s.stopId == 1);
    expect((s.status, s.arrivalSource, s.arrivedAt), (TripStopStatus.arrived, TripStopArrivalSource.manual, first.toUtc()));
    expect(t.stops.firstWhere((s) => s.stopId == 2).arrived, isFalse);
  });

  test('a rider added on the phone joins the list under their uuid and can be marked at once; the server copy then keeps them', () async {
    final server = rosterTrip(status: 'IN_PROGRESS');
    final t = Trip.fromJson(server);
    const devi = RiderCandidate(studentId: 777, enrollmentId: 70, name: 'Devi', admNo: 'A777', className: 'IV C', onTripCode: 'R3-D');
    final id = await actions.addRider(t,
        type: TripStudentRiderType.otherVehicle, who: devi, stopId: 2, reason: TripStudentExtraReason.ownBusBreakdown,
        boardNow: true, label: 'Add', boardLabel: 'Board');
    final out = await rows();
    expect(out.map((o) => o.kind), [WriteKind.extraRider, WriteKind.attendance]);
    expect(out.first.clientUuid, id);
    expect(rowOf(out.first), containsPair('rider_type', 'OTHER_VEHICLE'));
    expect(rowOf(out.first), containsPair('extra_reason', 'OWN_BUS_BREAKDOWN'));
    expect((rowOf(out.last)['marks'] as List).single, containsPair('rider_uuid', id));

    var seenTrip = await seen(server);
    final added = seenTrip.students.last;
    expect((added.key, added.name, added.riderType, added.status, added.stopId, added.pending),
        ('u$id', 'Devi', TripStudentRiderType.otherVehicle, TripStudentStatus.boarded, 2, true));

    // the server's copy now has her (its place and the uuid): one Devi, still on the bus
    final later = {
      ...server,
      'students': [
        ...server['students'] as List,
        {'trip_student_id': 140, 'rider_uuid': id, 'student_id': 777, 'name': 'Devi', 'stop_id': 2, 'status': 'EXPECTED', 'rider_type': 'OTHER_VEHICLE'},
      ],
    };
    seenTrip = await seen(later);
    expect(seenTrip.students.where((r) => r.name == 'Devi').map((r) => (r.key, r.status)), [('s140', TripStudentStatus.boarded)]);
  });

  test('riders can be marked from the trip\'s day on, not on a cancelled trip', () {
    final now = DateTime.parse('2026-12-01T06:45:00+05:30');
    expect(TripRules.canMarkRiders(Trip.fromJson(rosterTrip()), now), isTrue);
    expect(TripRules.canMarkRiders(Trip.fromJson(rosterTrip(status: 'COMPLETED')), now), isTrue, reason: 'a late mark still counts');
    expect(TripRules.canMarkRiders(Trip.fromJson(rosterTrip(status: 'CANCELLED')), now), isFalse);
    expect(TripRules.canMarkRiders(Trip.fromJson({...rosterTrip(), 'trip_date': '2026-12-02'}), now), isFalse);
  });
}
