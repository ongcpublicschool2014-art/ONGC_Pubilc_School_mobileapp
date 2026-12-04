import 'dart:convert';

import 'package:fit_transport_crew/core/constants/app_ui.dart';
import 'package:fit_transport_crew/core/services/key_store.dart';
import 'package:fit_transport_crew/data/local/app_database.dart';
import 'package:fit_transport_crew/presentation/providers/core_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// My work on the phone (master prompt, phase 4): leave, fuel, service, an
/// alternate vehicle, the month. With no signal for the writes, each shows at
/// once as waiting and goes to the outbox.
void main() {
  setUpAll(() => AppFonts.useGoogleFonts = false);

  final clock = DateTime.parse('2026-12-01T06:45:00+05:30');

  Future<(FakeCrewApi, AppDatabase)> open(WidgetTester t, String location, {FakeCrewApi? api, List<Map<String, dynamic>>? trips}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(412, 2000);
    addTearDown(t.view.reset);
    final keys = MemoryKeyStore();
    await saveSession(keys);
    final db = memoryDb();
    addTearDown(db.close);
    final a = (api ?? FakeCrewApi())..onCall = (_, _) async => throw offline;
    if (trips != null) a.tripsReply = {'trips': trips};
    final overrides = [...testOverrides(api: a, keys: keys, db: db), clockProvider.overrideWithValue(() => clock)];
    await t.pumpWidget(trips != null ? testRouterApp(location, overrides) : testRecordsApp(location, overrides));
    await t.pumpAndSettle();
    return (a, db);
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

  Future<List<OutboxData>> outbox(AppDatabase db) => db.select(db.outbox).get();
  Map<String, dynamic> rowOf(OutboxData o) => Map<String, dynamic>.from(jsonDecode(o.payload)['p_row'] as Map);

  testWidgets('My work: what waits for the office, kind by kind', (t) async {
    await open(t, '/records');
    expect(find.descendant(of: find.byKey(const ValueKey('hub-fuel')), matching: find.text('1 waiting for the office')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('hub-service')), matching: find.text('1 waiting for the office')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('hub-vehicle-change')), matching: find.text('1 waiting for the office')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('hub-leave')), matching: find.textContaining('waiting')), findsNothing,
        reason: 'the one leave is approved');
    await disposeApp(t);
  });

  testWidgets('leave: the kind and why are needed; applied, it shows waiting; then withdrawn', (t) async {
    final (_, db) = await open(t, '/records/leave');
    expect(find.text('Get well'), findsNothing);
    expect(find.text('Office: Get well'), findsOneWidget);
    await tapKey(t, 'apply-leave');
    await tapKey(t, 'save-leave');
    expect(find.text('Choose the kind of leave.'), findsOneWidget);
    expect(find.text('Write why.'), findsOneWidget);
    await tapKey(t, 'leave-type-sick');
    await type(t, 'leave-reason', 'Fever');
    await tapKey(t, 'save-leave');
    expect(find.text('Waiting for the office'), findsOneWidget, reason: 'back on the list');
    final row = rowOf((await outbox(db)).single);
    expect((row['from_date'], row['to_date'], row['leave_type'], row['half_day'], row['reason']), ('2026-12-01', '2026-12-01', 'SICK', false, 'Fever'));

    final mine = find.byKey(ValueKey('withdraw-${(await outbox(db)).single.clientUuid}'));
    await t.tap(mine);
    await t.pumpAndSettle();
    await tapKey(t, 'withdraw-yes');
    expect(find.text('Withdrawn'), findsOneWidget);
    expect((await outbox(db)).last.kind, 'leave_cancel');
    await disposeApp(t);
  });

  testWidgets('fuel: the amount follows litres x rate; a different one is said; the reading is checked; saved', (t) async {
    final (_, db) = await open(t, '/records/fuel/new');
    await type(t, 'fuel-litres', '40');
    await type(t, 'fuel-rate', '92.5');
    expect(find.widgetWithText(TextField, '3700.00'), findsOneWidget);
    await type(t, 'fuel-amount', '3600');
    expect(find.text('Litres × rate is ₹3,700. Check the amount.'), findsOneWidget);
    await type(t, 'fuel-km', '900');
    expect(find.textContaining("below 1,000 km, the bus's last reading"), findsOneWidget);
    await type(t, 'fuel-km', '1005');
    await tapKey(t, 'fuel-pay-upi');
    await tapKey(t, 'save-fuel');
    expect(find.text('40 L · ₹3,600'), findsOneWidget);
    final row = rowOf((await outbox(db)).single);
    expect((row['vehicle_id'], row['quantity'], row['rate'], row['amount'], row['odometer_km'], row['payment_mode']),
        (3, 40.0, 92.5, 3600.0, 1005.0, 'UPI'));
    await disposeApp(t);
  });

  testWidgets('service: a problem needs what is wrong; reported; the one reported before goes to the workshop', (t) async {
    final (_, db) = await open(t, '/records/service');
    await tapKey(t, 'report-problem');
    await tapKey(t, 'save-service');
    expect(find.text('Write what is wrong.'), findsOneWidget);
    await type(t, 'service-desc', 'Wiper broken');
    await tapKey(t, 'save-service');
    expect(find.text('Repair · BUS-07'), findsOneWidget);

    await tapKey(t, 'follow-up-90');
    await tapKey(t, 'to-inWorkshop');
    await type(t, 'follow-workshop', 'Raja Tyres');
    await tapKey(t, 'save-follow-up');
    expect(find.descendant(of: find.byKey(const ValueKey('service-status-90')), matching: find.text('In the workshop')), findsOneWidget);
    final rows = await outbox(db);
    expect(rows.map((r) => r.kind), ['service', 'service_update']);
    expect(rowOf(rows[0]), allOf(containsPair('kind', 'REPORT'), containsPair('description', 'Wiper broken')));
    expect(rowOf(rows[1]), allOf(containsPair('service_id', 90), containsPair('status', 'IN_WORKSHOP'), containsPair('workshop', 'Raja Tyres'),
        containsPair('expected_ready_date', '2026-12-02')));
    await disposeApp(t);
  });

  testWidgets('alternate vehicle: the bus, its trips, why; sent', (t) async {
    final (_, db) = await open(t, '/records/vehicle-change/new');
    await tapKey(t, 'save-vc');
    expect(find.text('Choose why.'), findsOneWidget);
    await tapKey(t, 'vc-schedule-21');
    await tapKey(t, 'vc-reason-breakdown');
    await tapKey(t, 'save-vc');
    expect(find.text('BUS-07 · 01-12-2026'), findsOneWidget);
    final row = rowOf((await outbox(db)).single);
    expect((row['original_vehicle_id'], row['from_date'], row['reason_code']), (3, '2026-12-01', 'BREAKDOWN'));
    expect(row['schedule_ids'], [21]);
    await disposeApp(t);
  });

  testWidgets('the month: km, trips, documents (expired and soon); no signal the first time', (t) async {
    await open(t, '/records/month');
    expect(find.text('34.5 km driven'), findsOneWidget);
    expect(find.text('1 trip done'), findsWidgets);
    expect(find.text('Expired on 25-11-2026'), findsOneWidget);
    expect(find.text('Expires 21-12-2026 · 20 days left'), findsOneWidget);
    await disposeApp(t);

    final api = FakeCrewApi()..historyError = offline;
    await open(t, '/records/month', api: api);
    expect(find.text('This needs signal the first time.'), findsOneWidget);
    await disposeApp(t);
  });

  testWidgets("a trip run by an alternate vehicle says so", (t) async {
    await open(t, '/trips/41', trips: [{...sampleTrip(), 'original_vehicle_code': 'BUS-03'}]);
    expect(find.text('Alternate vehicle today: BUS-07 runs instead of BUS-03'), findsOneWidget);
    await disposeApp(t);
  });
}
