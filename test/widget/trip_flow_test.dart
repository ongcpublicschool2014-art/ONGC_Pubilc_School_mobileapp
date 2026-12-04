import 'dart:convert';

import 'package:fit_transport_crew/core/constants/app_ui.dart';
import 'package:fit_transport_crew/core/services/key_store.dart';
import 'package:fit_transport_crew/data/local/app_database.dart';
import 'package:fit_transport_crew/presentation/providers/core_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// The driver's trip on the phone (master prompt, phase 2): the checklist
/// before the start, the start and the end with the odometer, cancel, SOS
/// and an expense. Writes go to the outbox (the fake server has no signal
/// unless a test gives it one) and show on the trip at once.
void main() {
  setUpAll(() => AppFonts.useGoogleFonts = false);

  // 6:45 in India on the trips' day: the 7:00 trip may start (30 minutes early)
  final clock = DateTime.parse('2026-12-01T06:45:00+05:30');

  Future<(FakeCrewApi, AppDatabase)> open(WidgetTester t, List<Map<String, dynamic>> trips, {bool online = false}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(412, 1600);
    addTearDown(t.view.reset);
    final keys = MemoryKeyStore();
    await saveSession(keys);
    final db = memoryDb();
    addTearDown(db.close);
    final api = FakeCrewApi()..tripsReply = {'trips': trips};
    if (!online) api.onCall = (_, _) async => throw offline;
    await t.pumpWidget(testRouterApp('/trips/${trips.first['trip_id']}', [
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

  Future<void> type(WidgetTester t, String key, String text) async {
    final f = find.byKey(ValueKey(key));
    await t.ensureVisible(f);
    await t.enterText(f, text);
    await t.pumpAndSettle();
  }

  ElevatedButton startButton(WidgetTester t) => t.widget<ElevatedButton>(find.byKey(const ValueKey('start-trip')));

  Future<List<OutboxData>> outbox(AppDatabase db) => db.select(db.outbox).get();

  Map<String, dynamic> rowOf(OutboxData o) => Map<String, dynamic>.from(jsonDecode(o.payload)['p_row'] as Map);

  final running = {
    ...sampleTrip(status: 'IN_PROGRESS', direction: 'DROP'),
    'start_odometer_km': 1002,
    'actual_start_at': '2026-12-01T06:50:00+05:30',
    'my_check_in_at': '2026-12-01T06:40:00+05:30',
  };

  testWidgets('not started: check in, then the pre-trip checklist; a failed mandatory check stops the start', (t) async {
    final (_, db) = await open(t, [sampleTrip()]);
    expect(startButton(t).onPressed, isNull, reason: 'the checklist is not answered yet');
    expect(find.text('0 of 2 answered'), findsOneWidget, reason: 'the drop-only item is not asked on a pickup');

    await tapKey(t, 'check-in');
    expect(find.textContaining('Checked in at'), findsOneWidget);

    await tapKey(t, 'pre-checklist');
    await tapKey(t, 'save-checklist');
    expect(find.text('Answer every item marked *.'), findsWidgets);
    await tapKey(t, 'check-1-FAIL');
    await tapKey(t, 'save-checklist');
    expect(find.text('Write what is wrong.'), findsOneWidget);
    await type(t, 'check-1-remarks', 'Pedal soft');
    await tapKey(t, 'save-checklist');
    expect(find.textContaining('Not OK: Brakes work. The trip cannot start.'), findsOneWidget);
    expect(startButton(t).onPressed, isNull);

    await tapKey(t, 'pre-checklist');
    await tapKey(t, 'check-1-OK');
    await tapKey(t, 'save-checklist');
    expect(find.text('All checks done'), findsOneWidget);
    expect(startButton(t).onPressed, isNotNull);
    expect(find.byKey(const ValueKey('trip-pending')), findsOneWidget, reason: 'no signal: waiting to send');

    final rows = await outbox(db);
    expect(rows.map((r) => r.kind), ['check_in', 'checklist', 'checklist']);
    expect(rowOf(rows[1])['items'], [
      {'item_id': 1, 'result': 'FAIL', 'remarks': 'Pedal soft'},
    ]);
    expect(rowOf(rows[0])['client_uuid'], rows[0].clientUuid);
    await disposeApp(t);
  });

  testWidgets("start: the reading is checked against the bus's last one; the meter photo; then the trip shows started", (t) async {
    final (_, db) = await open(t, [
      {
        ...sampleTrip(),
        'checklist': [
          {'item_id': 1, 'result': 'OK'},
        ],
      },
    ]);
    await tapKey(t, 'start-trip');
    await type(t, 'start-km', '990');
    await tapKey(t, 'confirm-start');
    expect(find.text("This is below 1,000 km, the bus's last reading. Check the meter."), findsOneWidget);
    expect(find.text('Take a photo of the meter.'), findsOneWidget);
    expect(await outbox(db), isEmpty);

    await type(t, 'start-km', '1002');
    await tapKey(t, 'start-photo');
    await tapKey(t, 'confirm-start');
    expect(find.textContaining('at 1,002 km'), findsWidgets);
    expect(find.byKey(const ValueKey('end-trip')), findsOneWidget);
    expect(find.byKey(const ValueKey('sos')), findsOneWidget, reason: 'SOS while the trip runs');

    final row = (await outbox(db)).single;
    final p = rowOf(row);
    expect(row.kind, 'trip_start');
    expect((p['start_odometer_km'], p['latitude'], p['longitude'], p['trip_date']), (1002, 13.07, 80.26, '2026-12-01'));
    expect((p['start_odometer_photo_url'] as Map).keys, [r'$photo']);
    await disposeApp(t);
  });

  testWidgets('end: who is still on the bus stops it, the km of the trip as typed, the post-trip check', (t) async {
    final (api, db) = await open(t, [running]);
    api.closeCheckReply = {
      'ok': false,
      'problems': [
        {'code': 'STUDENT_STILL_ON_BOARD', 'message': 'Still marked on the bus', 'names': ['Kavya R']},
        {'code': 'POST_TRIP_CHECK_MISSING', 'message': 'Post-trip checks not done', 'names': ['No child is left in the bus']},
      ],
    };
    await tapKey(t, 'end-trip');
    expect(find.text('Still marked on the bus: Kavya R'), findsOneWidget);
    expect(find.textContaining('Post-trip checks not done'), findsNothing, reason: 'answered on this screen');

    await type(t, 'end-km', '1040');
    expect(find.text('38 km this trip'), findsOneWidget);
    await type(t, 'end-km', '1200');
    await tapKey(t, 'confirm-end');
    expect(find.text('198 km in one trip is more than the limit of 150 km. Check the meter.'), findsOneWidget);

    await type(t, 'end-km', '1040');
    await tapKey(t, 'end-photo');
    await tapKey(t, 'confirm-end');
    expect(find.text('Answer the post-trip checks.'), findsOneWidget);
    await tapKey(t, 'check-9-OK');
    await tapKey(t, 'confirm-end');
    expect(find.text('Still marked on the bus: Kavya R'), findsNWidgets(2));
    expect(await outbox(db), isEmpty);
    await disposeApp(t);
  });

  testWidgets('end with no signal: the server checks later; the trip shows ended with its km', (t) async {
    final (api, db) = await open(t, [running]);
    api.closeCheckError = offline;
    await tapKey(t, 'end-trip');
    expect(find.textContaining('No signal now'), findsOneWidget);
    await type(t, 'end-km', '1040');
    await tapKey(t, 'end-photo');
    await tapKey(t, 'check-9-OK');
    await tapKey(t, 'confirm-end');
    expect(find.textContaining('at 1,040 km · 38 km'), findsWidgets);
    expect(find.byKey(const ValueKey('sos')), findsNothing);

    final p = rowOf((await outbox(db)).single);
    expect(p['end_odometer_km'], 1040);
    expect(p['checklist'], [
      {'item_id': 9, 'result': 'OK'},
    ]);
    await disposeApp(t);
  });

  testWidgets('cancel: a reason and what happened, both', (t) async {
    final (_, db) = await open(t, [sampleTrip()]);
    await tapKey(t, 'cancel-trip');
    await tapKey(t, 'confirm-status');
    expect(find.text('Choose the reason.'), findsOneWidget);
    expect(find.text('Write what happened.'), findsOneWidget);
    await tapKey(t, 'reason-roadBlock');
    await type(t, 'status-remarks', 'Road dug up');
    await tapKey(t, 'confirm-status');
    expect(find.text('Cancelled: Road blocked · Road dug up'), findsOneWidget);
    expect(find.byKey(const ValueKey('start-trip')), findsNothing);
    final p = rowOf((await outbox(db)).single);
    expect((p['status'], p['status_reason_code'], p['remarks']), ('CANCELLED', 'ROAD_BLOCK', 'Road dug up'));
    await disposeApp(t);
  });

  testWidgets('SOS with signal: sent at once; the in-charge one tap away', (t) async {
    final (api, _) = await open(t, [running], online: true);
    api.onCall = (rpc, p) async => {'event_id': 5, 'incharge_mobile': '9876543210'};
    await tapKey(t, 'sos');
    await tapKey(t, 'sos-BREAKDOWN');
    await type(t, 'sos-remarks', 'Engine stopped');
    await tapKey(t, 'sos-send');
    expect(find.text('Alert sent to the transport office.'), findsOneWidget);
    expect(find.textContaining('9876543210'), findsOneWidget);
    expect(api.calls, contains('call tr_crew_event_save'));
    await disposeApp(t);
  });

  testWidgets('an expense: what for and how much; it shows on the trip as waiting', (t) async {
    final (_, db) = await open(t, [sampleTrip()]);
    await tapKey(t, 'add-expense');
    await tapKey(t, 'save-expense');
    expect(find.text('Choose what the expense is for.'), findsOneWidget);
    expect(find.text('Enter the amount (up to ₹1,00,000).'), findsOneWidget);
    await tapKey(t, 'expense-toll');
    await type(t, 'expense-amount', '120');
    await tapKey(t, 'pay-fastag');
    await tapKey(t, 'save-expense');
    expect(find.text('Toll · ₹120'), findsOneWidget);
    final p = rowOf((await outbox(db)).single);
    expect((p['expense_type'], p['amount'], p['payment_mode'], p['expense_date']), ('TOLL', 120, 'FASTAG', '2026-12-01'));
    await disposeApp(t);
  });
}
