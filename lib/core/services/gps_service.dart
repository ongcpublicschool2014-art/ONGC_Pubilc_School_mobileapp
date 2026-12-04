import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/local/app_database.dart';
import '../utils/api_error.dart';
import 'crew_api.dart';

/// One position of the bus, as the phone's location service gives it.
class GpsFix {
  final DateTime at;
  final double lat, lon;
  final double? speedKmph, heading, accuracyM, altitudeM;
  const GpsFix({required this.at, required this.lat, required this.lon, this.speedKmph, this.heading, this.accuracyM, this.altitudeM});
}

/// Why the bus cannot be followed: location switched off, or not allowed.
class GpsUnavailable implements Exception {
  final bool off;
  const GpsUnavailable({required this.off});
}

/// Positions every [every], with Android's foreground notification ([title],
/// [text]) keeping them coming while the phone is locked or another app is
/// open. Throws [GpsUnavailable] when there can be none. Tests give a
/// stream of their own.
typedef FixSource = Stream<GpsFix> Function({required Duration every, required String title, required String text});

/// The phone's location service (geolocator), as a foreground service on
/// Android: one notification shows while the bus is followed, and nothing is
/// followed at any other time (the master prompt's rule).
Stream<GpsFix> phoneFixes({required Duration every, required String title, required String text}) async* {
  if (!await Geolocator.isLocationServiceEnabled()) throw const GpsUnavailable(off: true);
  var p = await Geolocator.checkPermission();
  if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
  if (p == LocationPermission.denied || p == LocationPermission.deniedForever) throw const GpsUnavailable(off: false);
  final LocationSettings settings = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? AndroidSettings(
          accuracy: LocationAccuracy.high,
          intervalDuration: every,
          foregroundNotificationConfig: ForegroundNotificationConfig(
            notificationTitle: title,
            notificationText: text,
            notificationChannelName: 'Bus position',
            enableWakeLock: true,
            setOngoing: true,
          ),
        )
      : const LocationSettings(accuracy: LocationAccuracy.high);
  yield* Geolocator.getPositionStream(locationSettings: settings).map((pos) => GpsFix(
        at: pos.timestamp.toUtc(),
        lat: pos.latitude,
        lon: pos.longitude,
        speedKmph: pos.speed >= 0 ? pos.speed * 3.6 : null,
        heading: pos.heading >= 0 ? pos.heading : null,
        accuracyM: pos.accuracy >= 0 ? pos.accuracy : null,
        altitudeM: pos.altitude,
      ));
}

/// The phone's battery level (0-100), or null: the app's own small Android
/// call (MainActivity, channel in.fitschool.crew/battery).
typedef BatteryReader = Future<int?> Function();

const _battery = MethodChannel('in.fitschool.crew/battery');

Future<int?> phoneBattery() async {
  if (kIsWeb) return null;
  try {
    final v = await _battery.invokeMethod<int>('level');
    return v != null && v >= 0 && v <= 100 ? v : null;
  } catch (_) {
    return null;
  }
}

/// Keeps the bus's positions of one trip on the phone (GpsPings), one per
/// [every] at most; the battery level is read once a minute.
class GpsRecorder {
  final AppDatabase db;
  final BatteryReader battery;
  final int tripId;
  final String tripDate;
  final Duration every;
  DateTime? _last;
  int? _batteryPct;
  DateTime? _batteryAt;

  GpsRecorder({required this.db, required this.battery, required this.tripId, required this.tripDate, required this.every});

  /// Keeps [f] unless it came sooner than [every] after the last one kept
  /// (a fifth of the interval is allowed early). True when kept.
  Future<bool> record(GpsFix f) async {
    if (_last != null && f.at.difference(_last!) < every * 0.8) return false;
    _last = f.at;
    if (_batteryAt == null || f.at.difference(_batteryAt!) >= const Duration(minutes: 1)) {
      _batteryAt = f.at;
      _batteryPct = await battery();
    }
    await db.into(db.gpsPings).insert(GpsPingsCompanion.insert(
          tripId: tripId,
          tripDate: tripDate,
          recordedAt: f.at,
          lat: f.lat,
          lon: f.lon,
          speedKmph: Value(f.speedKmph),
          heading: Value(f.heading),
          accuracyM: Value(f.accuracyM),
          altitudeM: Value(f.altitudeM),
          batteryPct: Value(_batteryPct),
        ));
    return true;
  }
}

/// The trips whose start still waits in the outbox (trip_start, PENDING):
/// their positions wait too, so the server knows the trip has started when
/// they come (a stop is reached by GPS only after the start).
Future<Set<int>> startsWaiting(AppDatabase db) async {
  final rows = await (db.select(db.outbox)..where((o) => o.state.equals('PENDING') & o.kind.equals('trip_start'))).get();
  final out = <int>{};
  for (final o in rows) {
    try {
      final row = (jsonDecode(o.payload) as Map)['p_row'] as Map;
      final id = (row['trip_id'] as num?)?.toInt();
      if (id != null) out.add(id);
    } catch (_) {}
  }
  return out;
}

/// What one [GpsSender.flush] did.
class GpsSendReport {
  int sent = 0, refused = 0, dropped = 0;
  bool sessionEnded = false, stoppedOffline = false;
}

/// Sends the positions waiting on the phone (tr_crew_gps_pings), oldest
/// first, a trip at a time, [batch] at once. The server's answer settles
/// each position (taken, taken before, or refused with why), so a sent batch
/// leaves the phone; with no signal they wait. A trip the server will never
/// take positions for (not a phone-followed bus any more, cancelled, not
/// theirs) loses them. Positions older than 7 days are dropped unsent.
class GpsSender {
  final AppDatabase db;
  final CrewApi api;
  final Future<String?> Function() tokenOf;

  /// The trips whose positions wait for now ([startsWaiting]).
  final Future<Set<int>> Function()? held;
  final DateTime Function() clock;
  final int batch;
  bool _busy = false;

  GpsSender({required this.db, required this.api, required this.tokenOf, this.held, DateTime Function()? clock, this.batch = 50})
      : clock = clock ?? DateTime.now;

  static const _gone = {'NOT_PHONE_TRACKED', 'TRIP_CANCELLED', 'NOT_ON_TRIP', 'BAD_REQUEST'};

  Future<int> waiting() async => (await db.select(db.gpsPings).get()).length;

  static Map<String, dynamic> _json(GpsPing p) => {
        'at': p.recordedAt.toUtc().toIso8601String(),
        'lat': p.lat,
        'lon': p.lon,
        'speed_kmph': p.speedKmph,
        'heading': p.heading,
        'accuracy_m': p.accuracyM,
        'altitude_m': p.altitudeM,
        'battery_pct': p.batteryPct,
      };

  Future<GpsSendReport> flush() async {
    final report = GpsSendReport();
    if (_busy) return report;
    _busy = true;
    try {
      final old = clock().subtract(const Duration(days: 7));
      report.dropped += await (db.delete(db.gpsPings)..where((p) => p.recordedAt.isSmallerThanValue(old))).go();
      final token = await tokenOf();
      if (token == null) return report;
      final hold = held == null ? const <int>{} : await held!();
      while (true) {
        final first = await (db.select(db.gpsPings)
              ..where((p) => p.tripId.isNotIn(hold))
              ..orderBy([(p) => OrderingTerm.asc(p.id)])
              ..limit(1))
            .getSingleOrNull();
        if (first == null) break;
        final rows = await (db.select(db.gpsPings)
              ..where((p) => p.tripId.equals(first.tripId))
              ..orderBy([(p) => OrderingTerm.asc(p.recordedAt), (p) => OrderingTerm.asc(p.id)])
              ..limit(batch))
            .get();
        final ids = rows.map((r) => r.id).toList();
        try {
          final r = await api.gpsPings(token, first.tripId, first.tripDate, [for (final p in rows) _json(p)]);
          report.sent += (r['accepted'] as num? ?? 0).toInt() + (r['duplicates'] as num? ?? 0).toInt();
          report.refused += (r['refused'] as List? ?? const []).length;
          await (db.delete(db.gpsPings)..where((p) => p.id.isIn(ids))).go();
        } on ApiError catch (e) {
          if (e.sessionEnded) {
            report.sessionEnded = true;
            break;
          }
          if (_gone.contains(e.code)) {
            report.dropped += await (db.delete(db.gpsPings)..where((p) => p.tripId.equals(first.tripId))).go();
            continue;
          }
          report.stoppedOffline = true; // no signal or a server fault: they wait
          break;
        }
      }
      return report;
    } finally {
      _busy = false;
    }
  }
}
