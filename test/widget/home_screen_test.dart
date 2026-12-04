import 'package:fit_transport_crew/core/constants/app_ui.dart';
import 'package:fit_transport_crew/core/services/key_store.dart';
import 'package:fit_transport_crew/core/services/sync_engine.dart';
import 'package:fit_transport_crew/presentation/providers/core_providers.dart';
import 'package:fit_transport_crew/presentation/providers/sync_providers.dart';
import 'package:fit_transport_crew/presentation/screens/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// Today's trips: the server's, the phone's copy with no signal, none.
void main() {
  setUpAll(() => AppFonts.useGoogleFonts = false);

  Future<(FakeCrewApi, ProviderContainer)> open(WidgetTester t, FakeCrewApi api, {Future<void> Function(ProviderContainer c)? before}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(412, 915);
    addTearDown(t.view.reset);
    final keys = MemoryKeyStore();
    await saveSession(keys);
    final db = memoryDb();
    addTearDown(db.close);
    // the morning of the session's day (a later phone date would win, as it should)
    await t.pumpWidget(testApp(const HomeScreen(), [
      ...testOverrides(api: api, keys: keys, db: db),
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 1, 6, 45)),
    ]));
    final c = ProviderScope.containerOf(t.element(find.byType(HomeScreen)));
    if (before != null) await before(c);
    await t.pumpAndSettle();
    return (api, c);
  }

  testWidgets("today's trips, each with its way, time, route, bus and count", (t) async {
    final api = FakeCrewApi()
      ..tripsReply = {
        'trips': [
          sampleTrip(),
          {...sampleTrip(id: 42, direction: 'DROP', start: '2026-12-01T15:30:00+05:30'), 'replaces_vehicle_code': 'BUS-03'},
        ],
      };
    await open(t, api);
    expect(api.calls, contains('trips 2026-12-01'), reason: "the school's today from the session");
    expect(find.byKey(const ValueKey('trip-41')), findsOneWidget);
    expect(find.text('Pickup'), findsOneWidget);
    expect(find.text('7:00 AM - 7:40 AM'), findsOneWidget);
    expect(find.text('R5 · North Line'), findsNWidgets(2));
    expect(find.text('BUS-07 · TN01AB1234'), findsNWidgets(2));
    expect(find.text('23 students'), findsNWidgets(2));
    expect(find.text('Driver'), findsNWidgets(2));
    expect(find.textContaining('Replacement trip: BUS-03'), findsOneWidget);
    expect(find.byKey(const ValueKey('offline-banner')), findsNothing);
    await disposeApp(t);
  });

  testWidgets('no signal: the saved trips, with when they were saved', (t) async {
    final api = FakeCrewApi()..tripsReply = {'trips': [sampleTrip()]};
    await open(t, api);
    api.tripsError = offline;
    await t.drag(find.byKey(const ValueKey('trip-41')), const Offset(0, 300));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('offline-banner')), findsOneWidget);
    expect(find.textContaining('No signal. Showing the trips saved at'), findsOneWidget);
    expect(find.byKey(const ValueKey('trip-41')), findsOneWidget, reason: 'still shown from the phone');
    await disposeApp(t);
  });

  testWidgets('no trips today, and the waiting items', (t) async {
    final api = FakeCrewApi();
    await open(t, api, before: (c) async {
      final e = c.read(syncEngineProvider);
      await e.enqueue(kind: 'x', rpc: 'tr_crew_x', payload: {}, label: 'Fuel 40 L');
      await e.enqueue(kind: 'x', rpc: 'tr_crew_x', payload: {}, label: 'Toll 85');
    });
    expect(find.byKey(const ValueKey('no-trips')), findsOneWidget);
    expect(find.text('2 items waiting to send'), findsOneWidget);
    expect(SyncEngine.pending, 'PENDING');
    await disposeApp(t);
  });
}
