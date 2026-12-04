import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:fit_transport_crew/core/enums/transport_enums.g.dart';
import 'package:fit_transport_crew/core/services/sync_engine.dart';
import 'package:fit_transport_crew/data/local/app_database.dart';
import 'package:fit_transport_crew/data/models/records.dart';
import 'package:fit_transport_crew/data/repositories/record_actions.dart';
import 'package:fit_transport_crew/data/repositories/records_overlay.dart';
import 'package:fit_transport_crew/data/repositories/trip_overlay.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// The crew member's own records (transport_37) laid over the phone's copy:
/// leave, fuel, service, alternate vehicle; what the server refused.
void main() {
  late AppDatabase db;
  late SyncEngine engine;
  late RecordActions actions;
  final at = DateTime.parse('2026-12-01T06:50:00+05:30');
  final fetched = DateTime.parse('2026-12-01T06:00:00+05:30');

  setUp(() {
    db = memoryDb();
    engine = SyncEngine(db: db, caller: (_, _) async => throw offline, tokenOf: () async => 'tok', clock: () => at);
    actions = RecordActions(engine, clock: () => at);
  });
  tearDown(() => db.close());

  Future<List<OutboxData>> rows() => db.select(db.outbox).get();
  Map<String, dynamic> rowOf(OutboxData o) => Map<String, dynamic>.from(jsonDecode(o.payload)['p_row'] as Map);
  Future<CrewRequests> seen([Map<String, dynamic>? server]) async => RecordsOverlay.apply(server ?? sampleRequests(), await rows(), fetched);
  const bus = CrewVehicle(id: 3, code: 'BUS-07', odometer: 1000, mine: true);

  test('leave applied with no signal shows first, waiting; withdrawn by its uuid; the server copy then rules', () async {
    final id = await actions.applyLeave(
        from: DateTime(2026, 12, 8), to: DateTime(2026, 12, 9), type: StaffLeaveType.casual, reason: ' Wedding ', label: 'Leave');
    var r = await seen();
    final mine = r.leaves.first;
    expect((mine.uuid, mine.status, mine.days, mine.reason, mine.pending), (id, StaffLeaveStatus.applied, 2, 'Wedding', true));
    expect(r.leaves[1].status, StaffLeaveStatus.approved, reason: "the server's own stay below");

    await actions.cancelLeave(mine, label: 'Withdraw');
    r = await seen();
    expect(r.leaves.first.status, StaffLeaveStatus.cancelled);
    expect(rowOf((await rows()).last), allOf(containsPair('leave_uuid', id), containsPair('from_date', '2026-12-08')));
    expect(rowOf((await rows()).last).containsKey('staff_leave_id'), isFalse);

    // both sent before the copy was fetched again: the copy (with the uuid) is what shows
    await db.update(db.outbox).write(OutboxCompanion(state: const Value(SyncEngine.synced), doneAt: Value(fetched.subtract(const Duration(minutes: 1)))));
    final server = sampleRequests();
    (server['leaves'] as List).insert(0, {'staff_leave_id': 71, 'leave_uuid': id, 'from_date': '2026-12-08', 'to_date': '2026-12-09',
                                          'leave_type': 'CASUAL', 'status': 'CANCELLED'});
    r = await seen(server);
    expect(r.leaves.where((x) => x.uuid == id).map((x) => (x.id, x.status, x.pending)), [(71, StaffLeaveStatus.cancelled, false)]);
  });

  test('a fuel fill: the amount as entered, the vehicle named; the office has not checked it yet', () async {
    await actions.addFuel(vehicle: bus, date: DateTime(2026, 12, 1), quantity: 40, rate: 92.5, amount: 3600, odometer: 1010,
        payMode: FuelLogPaymentMode.upi, billPhotoId: 'p1', label: 'Fuel');
    final f = (await seen()).fuel.first;
    expect((f.quantity, f.amount, f.vehicleCode, f.verify, f.payMode, f.pending), (40.0, 3600.0, 'BUS-07', FuelLogVerifyStatus.pending, FuelLogPaymentMode.upi, true));
    final row = rowOf((await rows()).single);
    expect(row['bill_photo_url'], {r'$photo': 'p1'});
    expect((row['vehicle_id'], row['fill_date'], row['rate']), (3, '2026-12-01', 92.5));
  });

  test('a problem reported here is followed up by its uuid; one from the server by its id', () async {
    await actions.addService(vehicle: bus, record: false, type: VehicleServiceType.tyre, description: 'Flat', label: 'Problem');
    var mine = (await seen()).services.first;
    expect((mine.status, mine.isOpen, mine.id), (VehicleServiceStatus.reported, true, null));
    await actions.updateService(mine, to: VehicleServiceStatus.inWorkshop, expectedReady: DateTime(2026, 12, 3), label: 'Workshop');
    mine = (await seen()).services.first;
    expect((mine.status, mine.expectedReady), (VehicleServiceStatus.inWorkshop, DateTime(2026, 12, 3)));
    expect(rowOf((await rows()).last), allOf(containsPair('service_uuid', mine.uuid), containsPair('status', 'IN_WORKSHOP')));

    final server = (await seen()).services.firstWhere((s) => s.id == 90);
    await actions.updateService(server, to: VehicleServiceStatus.completed, amount: 4500, label: 'Done');
    final done = (await seen()).services.firstWhere((s) => s.id == 90);
    expect((done.status, done.amount, done.verify, done.isOpen), (VehicleServiceStatus.completed, 4500.0, VehicleServiceVerifyStatus.pending, false));
    expect(rowOf((await rows()).last), containsPair('service_id', 90));
  });

  test('an alternate vehicle asked and withdrawn; a refused write is a problem; trips ignore the records', () async {
    final id = await actions.askVehicleChange(
        vehicle: bus,
        from: DateTime(2026, 12, 2),
        to: DateTime(2026, 12, 2),
        schedules: const [CrewSchedule(id: 21, code: 'R5-P', vehicleId: 3)],
        reason: VehicleChangeRequestReasonCode.breakdown,
        label: 'Ask');
    var v = (await seen()).vehicleChanges.first;
    expect((v.uuid, v.originalCode, v.status, v.canCancel), (id, 'BUS-07', VehicleChangeRequestStatus.requested, true));
    expect(v.scheduleCodes, ['R5-P']);
    await actions.cancelVehicleChange(v, label: 'Withdraw');
    v = (await seen()).vehicleChanges.first;
    expect(v.status, VehicleChangeRequestStatus.cancelled);

    await db.update(db.outbox).write(const OutboxCompanion(state: Value(SyncEngine.failed), lastError: Value('VCR_OVERLAP: A request is open.')));
    final r = await seen();
    expect(r.problems.map((p) => p.kind), [WriteKind.vehicleChange, WriteKind.vehicleChangeCancel]);
    expect(r.vehicleChanges.where((x) => x.uuid == id), isEmpty);

    // a fuel fill naming a trip is not a write of that trip
    await engine.enqueue(kind: WriteKind.fuel, rpc: WriteKind.rpc[WriteKind.fuel]!, label: 'Fuel', payload: {
      'p_row': {'trip_id': 41, 'trip_date': '2026-12-01', 'vehicle_id': 3, 'quantity': 5, 'amount': 500},
    });
    await db.update(db.outbox).write(const OutboxCompanion(state: Value(SyncEngine.failed), lastError: Value('x')));
    final trip = TripOverlay.apply([sampleTrip()], await rows(), fetched).single;
    expect(trip.problems, isEmpty);
  });
}
