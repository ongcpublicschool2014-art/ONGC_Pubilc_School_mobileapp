import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/services/crew_api.dart';
import '../../core/utils/api_error.dart';
import '../../core/utils/formatters.dart';
import '../local/app_database.dart';
import '../models/trip.dart';

/// The day's trips: what the phone has (shown at once, with no signal) and,
/// when online, what the server has now.
class TripsView {
  final String date; // yyyy-MM-dd
  final List<Trip> trips;

  /// The trips as the server sent them (TripOverlay lays the phone's own
  /// writes over these).
  final List<Map<String, dynamic>> raw;
  final DateTime? fetchedAt;

  /// Why the last refresh did not work (null when it did): OFFLINE shows the
  /// "no signal" banner over the trips the phone already had.
  final ApiError? lastError;

  const TripsView({required this.date, required this.trips, this.raw = const [], this.fetchedAt, this.lastError});

  bool get offline => lastError?.transient == true;

  TripsView withTrips(List<Trip> t) => TripsView(date: date, trips: sortTrips(t), raw: raw, fetchedAt: fetchedAt, lastError: lastError);

  TripsView withError(ApiError e) => TripsView(date: date, trips: trips, raw: raw, fetchedAt: fetchedAt, lastError: e);
}

/// By planned start (then id).
List<Trip> sortTrips(List<Trip> t) => t
  ..sort((a, b) {
    final x = a.plannedStart, y = b.plannedStart;
    if (x == null || y == null) return a.tripId.compareTo(b.tripId);
    return x.compareTo(y);
  });

class TripRepository {
  final AppDatabase db;
  final CrewApi api;
  TripRepository(this.db, this.api);

  static String _fetchedKey(String date) => 'trips_fetched_$date';

  Future<TripsView> cached(String date) async {
    final rows = await (db.select(db.cachedTrips)..where((t) => t.tripDate.equals(date))).get();
    final at = await db.getValue(_fetchedKey(date));
    final raw = [for (final r in rows) jsonDecode(r.json) as Map<String, dynamic>];
    return TripsView(
      date: date,
      trips: sortTrips(raw.map(Trip.fromJson).toList()),
      raw: raw,
      fetchedAt: at == null ? null : DateTime.tryParse(at),
    );
  }

  /// Asks the server and keeps its answer as the phone's copy of the day.
  /// Throws [ApiError]; the caller falls back to [cached].
  Future<TripsView> refresh(String token, String date) async {
    final res = await api.trips(token, date);
    final list = [for (final t in (res['trips'] as List? ?? const [])) Map<String, dynamic>.from(t as Map)];
    final now = DateTime.now();
    await db.transaction(() async {
      await (db.delete(db.cachedTrips)..where((t) => t.tripDate.equals(date))).go();
      await db.batch((b) => b.insertAll(db.cachedTrips, [
            for (final t in list)
              CachedTripsCompanion.insert(tripId: Value(asInt(t['trip_id']) ?? 0), tripDate: date, json: jsonEncode(t), fetchedAt: now),
          ]));
      await db.setValue(_fetchedKey(date), now.toIso8601String());
    });
    return TripsView(date: date, trips: sortTrips(list.map(Trip.fromJson).toList()), raw: list, fetchedAt: now);
  }
}
