import 'dart:convert';

import 'package:fit_transport_crew/core/constants/app_ui.dart';
import 'package:fit_transport_crew/core/services/key_store.dart';
import 'package:fit_transport_crew/data/local/app_database.dart';
import 'package:fit_transport_crew/presentation/providers/core_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// The attender's roster on the phone (master prompt, phase 3): one tap
/// boards, a second (on a drop) drops at the stop, holding offers the rest;
/// "All boarded at school" with an untick, "All got off at school";
/// "Arrived"; a rider added from the search; the end stopped while anyone is
/// on the bus. With no signal, each mark is a write that shows at once.
void main() {
  setUpAll(() => AppFonts.useGoogleFonts = false);

  final clock = DateTime.parse('2026-12-01T06:45:00+05:30');

  Future<(FakeCrewApi, AppDatabase)> open(WidgetTester t, Map<String, dynamic> trip, String path, {bool online = false}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(412, 1800);
    addTearDown(t.view.reset);
    final keys = MemoryKeyStore();
    await saveSession(keys);
    final db = memoryDb();
    addTearDown(db.close);
    final api = FakeCrewApi()..tripsReply = {'trips': [trip]};
    if (!online) api.onCall = (_, _) async => throw offline;
    await t.pumpWidget(testRouterApp('/trips/${trip['trip_id']}$path', [
      ...testOverrides(api: api, keys: keys, db: db),
      clockProvider.overrideWithValue(() => clock),
    ]));
    await t.pumpAndSettle();
    return (api, db);
  }

  Future<void> tapKey(WidgetTester t, String key) async {
    final f = find.byKey(ValueKey(key));
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> holdKey(WidgetTester t, String key) async {
    final f = find.byKey(ValueKey(key));
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.longPress(f);
    await t.pumpAndSettle();
  }

  String status(WidgetTester t, String key) =>
      t.widget<Text>(find.descendant(of: find.byKey(ValueKey('rider-status-$key')), matching: find.byType(Text))).data!;

  Future<List<OutboxData>> outbox(AppDatabase db) => db.select(db.outbox).get();
  List<dynamic> marksOf(OutboxData o) => (jsonDecode(o.payload)['p_row'] as Map)['marks'] as List;

  testWidgets('a drop at school: all boarded but who is unticked; then dropped with a tap, absent by holding', (t) async {
    final (_, db) = await open(t, rosterTrip(), '/roster');
    expect(find.text('0 on the bus · 1 of 4 marked'), findsOneWidget, reason: "Chitra's parents told the school");
    expect(status(t, 's103'), 'Absent');
    expect(find.text('A103 · I A · Parents told'), findsOneWidget);

    await tapKey(t, 'all-boarded');
    expect(find.byKey(const ValueKey('board-s101')), findsOneWidget);
    expect(find.byKey(const ValueKey('board-s103')), findsNothing, reason: 'only those not marked yet');
    await tapKey(t, 'board-s102');
    expect(find.text('Boarded (1)'), findsOneWidget);
    await tapKey(t, 'confirm-boarded');
    expect((status(t, 's101'), status(t, 's102')), ('On the bus', 'Not marked'));
    expect(find.text('1 on the bus · 2 of 4 marked'), findsOneWidget);

    await tapKey(t, 'rider-s101');
    expect(status(t, 's101'), 'Got off', reason: 'on a drop the second tap drops the child');
    await holdKey(t, 'rider-s102');
    await tapKey(t, 'mark-absent');
    expect(status(t, 's102'), 'Absent');

    final rows = await outbox(db);
    expect(rows.map((r) => r.kind), ['attendance', 'attendance', 'attendance']);
    expect(marksOf(rows[0]).map((m) => (m['trip_student_id'], m['status'])), [(101, 'BOARDED')]);
    expect(marksOf(rows[1]).single['status'], 'ALIGHTED');
    expect(marksOf(rows[2]).single, containsPair('status', 'ABSENT'));
    expect(rows.first.label, 'Boarded at school · Anu · R5-P · 7:00 AM');
    await disposeApp(t);
  });

  testWidgets('a running pickup: board with a tap, "Arrived" at a stop, then all got off at school', (t) async {
    final (_, db) = await open(t, rosterTrip(direction: 'PICKUP', status: 'IN_PROGRESS'), '/roster');
    expect(find.byKey(const ValueKey('all-boarded')), findsNothing);
    await tapKey(t, 'arrive-1');
    expect(find.byKey(const ValueKey('arrive-1')), findsNothing);
    expect(find.text('Arrived 6:45 AM'), findsOneWidget);

    await tapKey(t, 'rider-s101');
    await tapKey(t, 'rider-s102');
    expect((status(t, 's101'), status(t, 's102')), ('On the bus', 'On the bus'));
    await tapKey(t, 'rider-s101');
    expect(find.byKey(const ValueKey('mark-alighted')), findsOneWidget, reason: 'a pickup: tapping one on the bus offers the choices');
    await t.tapAt(const Offset(200, 40)); // close the sheet
    await t.pumpAndSettle();

    await tapKey(t, 'all-off');
    await tapKey(t, 'all-off-yes');
    expect((status(t, 's101'), status(t, 's102')), ('Got off', 'Got off'));
    expect(find.text('0 on the bus · 3 of 4 marked'), findsOneWidget, reason: 'Mr Ravi (staff tab) is not marked');

    final rows = await outbox(db);
    expect(rows.map((r) => r.kind), ['stop_arrive', 'attendance', 'attendance', 'attendance']);
    expect((jsonDecode(rows.first.payload)['p_row'] as Map)['stop_id'], 1);
    expect(marksOf(rows.last).map((m) => m['status']), ['ALIGHTED', 'ALIGHTED']);
    await disposeApp(t);
  });

  testWidgets('dropped at the stop, handed to the father; the staff tab', (t) async {
    final trip = rosterTrip(status: 'IN_PROGRESS');
    (trip['students'] as List)[0] = {...(trip['students'] as List)[0] as Map<String, dynamic>, 'status': 'BOARDED'};
    final (_, db) = await open(t, trip, '/roster');
    await holdKey(t, 'rider-s101');
    await tapKey(t, 'mark-alighted');
    await t.enterText(find.byKey(const ValueKey('handover-name')), 'Kumar');
    await tapKey(t, 'relation-father');
    await tapKey(t, 'save-dropped');
    expect(status(t, 's101'), 'Got off');
    expect(find.text('A101 · II B · Handed to Kumar (Father)'), findsOneWidget);
    expect(marksOf((await outbox(db)).single).single, containsPair('handover_relation', 'FATHER'));

    await t.tap(find.text('Staff · 1'));
    await t.pumpAndSettle();
    expect(find.text('Mr Ravi'), findsOneWidget);
    expect(find.text('Anu'), findsNothing);
    await disposeApp(t);
  });

  testWidgets('a rider from another bus: the search needs signal; then picked, their stop and why, and on the bus', (t) async {
    final (api, db) = await open(t, rosterTrip(status: 'IN_PROGRESS'), '/roster');
    await tapKey(t, 'add-rider');
    api.searchError = offline;
    await t.enterText(find.byKey(const ValueKey('rider-search')), 'de');
    await tapKey(t, 'rider-search-go');
    expect(find.text('Searching needs signal. Try again when you have it.'), findsOneWidget);

    api.searchError = null;
    api.searchReply = [
      {'student_id': 777, 'enrollment_id': 70, 'name': 'Devi', 'adm_no': 'A777', 'class': 'IV C', 'on_trip_code': 'R3-D', 'on_vehicle_code': 'BUS-02', 'stop_id': 2},
    ];
    await tapKey(t, 'rider-search-go');
    expect(api.calls, contains('search OTHER_VEHICLE de'));
    expect(find.text('A777 · IV C · On R3-D · BUS-02'), findsOneWidget);
    await tapKey(t, 'candidate-777');
    await tapKey(t, 'save-rider');
    expect(find.text('Choose why.'), findsOneWidget);
    expect(find.text('Choose their stop.'), findsNothing, reason: 'her own stop is on this trip');
    await tapKey(t, 'extra-reason-ownBusBreakdown');
    await tapKey(t, 'save-rider');

    expect(find.text('Devi'), findsOneWidget, reason: 'back on the roster, with her');
    expect(find.textContaining('Other bus'), findsOneWidget);
    final rows = await outbox(db);
    expect(rows.map((r) => r.kind), ['extra_rider', 'attendance']);
    expect(marksOf(rows.last).single, containsPair('rider_uuid', rows.first.clientUuid));
    final devi = find.ancestor(of: find.text('Devi'), matching: find.byType(Card));
    expect(find.descendant(of: devi, matching: find.text('On the bus')), findsOneWidget);
    await disposeApp(t);
  });

  testWidgets('the end is stopped while the roster has a child on the bus, by name, with no signal', (t) async {
    final trip = {...rosterTrip(status: 'IN_PROGRESS', roles: ['DRIVER']), 'checklist': []};
    (trip['students'] as List)[1] = {...(trip['students'] as List)[1] as Map<String, dynamic>, 'status': 'BOARDED'};
    final (api, db) = await open(t, trip, '');
    expect(find.text('1 on the bus · 2 of 4 marked'), findsOneWidget, reason: 'the trip screen sums the roster');
    api.closeCheckError = offline;
    await tapKey(t, 'end-trip');
    expect(find.text('Still marked on the bus: Bala. Mark them in Riders first.'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('end-km')), '1030');
    await tapKey(t, 'end-photo');
    await tapKey(t, 'check-9-OK');
    await tapKey(t, 'confirm-end');
    expect(find.byKey(const ValueKey('end-message')), findsOneWidget);
    expect(await outbox(db), isEmpty, reason: 'nothing sent: Bala is on the bus');
    await disposeApp(t);
  });
}
