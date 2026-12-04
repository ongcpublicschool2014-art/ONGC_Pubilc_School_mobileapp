import 'dart:async';

import 'package:fit_transport_crew/core/constants/app_ui.dart';
import 'package:fit_transport_crew/core/services/gps_service.dart';
import 'package:fit_transport_crew/core/services/key_store.dart';
import 'package:fit_transport_crew/data/local/app_database.dart';
import 'package:fit_transport_crew/presentation/providers/core_providers.dart';
import 'package:fit_transport_crew/presentation/providers/tracking_providers.dart';
import 'package:fit_transport_crew/presentation/providers/trips_controller.dart';
import 'package:fit_transport_crew/presentation/screens/trip/trip_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// The driver's phone as the bus's GPS (master prompt feature 10, phase 5):
/// only while a trip of a MOBILE_GPS bus runs and this crew member drives it;
/// it says when the location is off or not allowed; a bus followed by GPS
/// has no "Arrived" buttons; the end stops it and sends what is left.
void main() {
  setUpAll(() => AppFonts.useGoogleFonts = false);

  final clock = DateTime.parse('2026-12-01T06:45:00+05:30');

  Map<String, dynamic> trip({String mode = 'MOBILE_GPS', String status = 'IN_PROGRESS', List<String> roles = const ['DRIVER', 'ATTENDER']}) =>
      {...rosterTrip(status: status, roles: roles), 'tracking_mode': mode};

  Future<(FakeCrewApi, AppDatabase)> open(WidgetTester t, Map<String, dynamic> trip, {String path = '', FixSource? source}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(412, 1800);
    addTearDown(t.view.reset);
    final keys = MemoryKeyStore();
    await saveSession(keys);
    final db = memoryDb();
    addTearDown(db.close);
    final api = FakeCrewApi()..tripsReply = {'trips': [trip]};
    api.onCall = (_, _) async => throw offline;
    await t.pumpWidget(testRouterApp('/trips/${trip['trip_id']}$path', [
      ...testOverrides(api: api, keys: keys, db: db),
      clockProvider.overrideWithValue(() => clock),
      if (source != null) fixSourceProvider.overrideWithValue(source),
    ]));
    await t.pumpAndSettle();
    return (api, db);
  }

  ProviderContainer container(WidgetTester t) => ProviderScope.containerOf(t.element(find.byType(TripScreen)));

  GpsFix at(int minutes) => GpsFix(at: DateTime.utc(2026, 12, 1, 1, 20 + minutes), lat: 13.1, lon: 80.3, speedKmph: 25, accuracyM: 6);

  testWidgets('a running trip of a bus the phone follows, driven by me: positions kept; the end stops it and sends them', (t) async {
    fixes = StreamController<GpsFix>.broadcast();
    final (api, db) = await open(t, trip());
    expect(find.byKey(const ValueKey('gps-on')), findsOneWidget);
    expect(find.text("Sharing the bus's position"), findsOneWidget);
    final c = container(t);
    expect(c.read(trackingProvider), (tripId: 41, state: Following.on));

    fixes.add(at(0));
    fixes.add(at(1));
    await t.pumpAndSettle();
    final kept = await db.select(db.gpsPings).get();
    expect(kept.map((p) => (p.tripId, p.tripDate, p.batteryPct, p.speedKmph)), [(41, '2026-12-01', 77, 25.0), (41, '2026-12-01', 77, 25.0)]);

    // the server says the trip ended: the phone stops following and sends what is left
    api.tripsReply = {'trips': [trip(status: 'COMPLETED')]};
    await c.read(tripsControllerProvider.notifier).refresh();
    await t.pumpAndSettle();
    expect(c.read(trackingProvider), (tripId: null, state: Following.off));
    expect(api.gpsBatches.single.$2.map((p) => p['at']), ['2026-12-01T01:20:00.000Z', '2026-12-01T01:21:00.000Z']);
    expect(await db.select(db.gpsPings).get(), isEmpty);
    fixes.add(at(2));
    await t.pumpAndSettle();
    expect(await db.select(db.gpsPings).get(), isEmpty, reason: 'nothing is followed once the trip is over');
    await disposeApp(t);
  });

  testWidgets('not followed: a bus nobody follows, a tracker bus, or when I am not the driver', (t) async {
    for (final tr in [trip(mode: 'NONE'), trip(mode: 'HARDWARE_GPS'), trip(roles: ['ATTENDER'])]) {
      await open(t, tr);
      expect(find.byKey(const ValueKey('gps-on')), findsNothing);
      expect(container(t).read(trackingProvider).state, Following.off);
      await disposeApp(t);
    }
  });

  testWidgets('location not allowed: said, with the way to allow it; tried again', (t) async {
    var refuse = true;
    Stream<GpsFix> source({required Duration every, required String title, required String text}) =>
        refuse ? Stream<GpsFix>.error(const GpsUnavailable(off: false)) : const Stream<GpsFix>.empty();
    await open(t, trip(), source: source);
    expect(find.byKey(const ValueKey('gps-problem')), findsOneWidget);
    expect(find.text('The app may not use the location: parents and the office cannot see the bus.'), findsOneWidget);
    expect(find.text('Allow'), findsOneWidget);
    refuse = false;
    await t.tap(find.byKey(const ValueKey('gps-retry')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('gps-on')), findsOneWidget);
    await disposeApp(t);
  });

  testWidgets('the roster has no "Arrived" on a bus followed by GPS; it has on a bus nobody follows', (t) async {
    await open(t, trip(mode: 'HARDWARE_GPS', roles: ['ATTENDER']), path: '/roster');
    expect(find.byKey(const ValueKey('arrive-1')), findsNothing);
    expect(find.byKey(const ValueKey('arrive-2')), findsNothing);
    await disposeApp(t);
    await open(t, trip(mode: 'NONE', roles: ['ATTENDER']), path: '/roster');
    expect(find.byKey(const ValueKey('arrive-1')), findsOneWidget);
    await disposeApp(t);
  });
}
