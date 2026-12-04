import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:fit_transport_crew/core/enums/transport_enums.g.dart';
import 'package:fit_transport_crew/core/services/sync_engine.dart';
import 'package:fit_transport_crew/data/local/app_database.dart';
import 'package:fit_transport_crew/data/models/checklist.dart';
import 'package:fit_transport_crew/data/models/trip.dart';
import 'package:fit_transport_crew/data/repositories/trip_actions.dart';
import 'package:fit_transport_crew/data/repositories/trip_overlay.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// The crew member's own writes laid over the phone's copy of the trips.
void main() {
  late AppDatabase db;
  late SyncEngine engine;
  late TripActions actions;
  final at = DateTime.parse('2026-12-01T06:50:00+05:30');

  setUp(() {
    db = memoryDb();
    engine = SyncEngine(db: db, caller: (_, _) async => throw offline, tokenOf: () async => 'tok', clock: () => at);
    actions = TripActions(engine, clock: () => at);
  });
  tearDown(() => db.close());

  Future<List<OutboxData>> rows() => db.select(db.outbox).get();

  Future<void> markSent(DateTime when) =>
      db.update(db.outbox).write(OutboxCompanion(state: const Value(SyncEngine.synced), doneAt: Value(when)));

  test('a trip started with no signal shows as started; once the server has it and the copy too, the copy is what shows', () async {
    final trip = Trip.fromJson(sampleTrip());
    await actions.checkIn(trip, label: 'Check in');
    await actions.saveChecklist(trip, ChecklistItemPhase.preTrip, [const ChecklistAnswer(1, TripChecklistResult.ok)], label: 'Checklist');
    await actions.start(trip, km: 1001, photoId: 'p1', label: 'Start');
    final fetched = DateTime.parse('2026-12-01T06:00:00+05:30');

    var t = TripOverlay.apply([sampleTrip()], await rows(), fetched).single;
    expect(t.status, TripStatus.inProgress);
    expect((t.startOdometer, t.actualStart, t.myCheckInAt), (1001.0, at.toUtc(), at.toUtc()));
    expect(t.answers[1]?.result, TripChecklistResult.ok);
    expect(t.pending, {WriteKind.checkIn, WriteKind.checklist, WriteKind.start});

    // sent after the copy was fetched: still laid over, nothing pending
    await markSent(DateTime.parse('2026-12-01T06:55:00+05:30'));
    t = TripOverlay.apply([sampleTrip()], await rows(), fetched).single;
    expect(t.status, TripStatus.inProgress);
    expect(t.pending, isEmpty);

    // the copy fetched after it was sent has it (here: the server's own answer)
    t = TripOverlay.apply([sampleTrip(status: 'IN_PROGRESS')], await rows(), DateTime.parse('2026-12-01T07:00:00+05:30')).single;
    expect(t.status, TripStatus.inProgress);
    expect(t.startOdometer, isNull, reason: "the server's copy, not the phone's guess");
  });

  test('the end: its reading, the km of the trip and the post-trip answers; a refused write is a problem, not laid over', () async {
    final running = {...sampleTrip(status: 'IN_PROGRESS'), 'start_odometer_km': 1001, 'actual_start_at': '2026-12-01T06:50:00+05:30'};
    final trip = Trip.fromJson(running);
    await actions.end(trip, km: 1039.5, photoId: 'p2', post: [const ChecklistAnswer(9, TripChecklistResult.ok)], label: 'End');
    var t = TripOverlay.apply([running], await rows(), null).single;
    expect((t.status, t.endOdometer, t.runningKm), (TripStatus.completed, 1039.5, 38.5));
    expect(t.answers[9]?.result, TripChecklistResult.ok);

    await db.update(db.outbox).write(const OutboxCompanion(state: Value(SyncEngine.failed), lastError: Value('Still marked on the bus: Kavya R.')));
    t = TripOverlay.apply([running], await rows(), null).single;
    expect(t.status, TripStatus.inProgress);
    expect(t.problems.single.message, 'Still marked on the bus: Kavya R.');
    expect(t.problems.single.kind, WriteKind.end);
  });

  test('cancel and stop lay over the status, the reason and the remarks', () async {
    final trip = Trip.fromJson(sampleTrip());
    await actions.changeStatus(trip, to: TripStatus.cancelled, reason: TripStatusReasonCode.roadBlock, remarks: ' Road dug up ', label: 'Cancel');
    final t = TripOverlay.apply([sampleTrip()], await rows(), null).single;
    expect((t.status, t.reasonCode, t.cancelReason), (TripStatus.cancelled, TripStatusReasonCode.roadBlock, 'Road dug up'));
  });

  test("the trip's expenses from the outbox, with the office's decision once sent; other trips' are not listed", () async {
    final trip = Trip.fromJson(sampleTrip());
    await actions.addExpense(trip, type: TripExpenseType.toll, amount: 50, mode: TripExpensePaymentMode.fastag, label: 'Toll');
    await actions.addExpense(Trip.fromJson(sampleTrip(id: 42)), type: TripExpenseType.wash, amount: 150, label: 'Wash');
    var list = ExpenseEntry.ofTrip(41, await rows());
    expect(list.map((e) => (e.type, e.amount, e.state)), [(TripExpenseType.toll, 50.0, SyncEngine.pending)]);
    await (db.update(db.outbox)..where((o) => o.kind.equals(WriteKind.expense)))
        .write(OutboxCompanion(state: const Value(SyncEngine.synced), result: Value(jsonEncode({'approval_status': 'APPROVED'}))));
    list = ExpenseEntry.ofTrip(41, await rows());
    expect(list.single.approval, TripExpenseApprovalStatus.approved);
  });
}
