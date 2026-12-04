import '../../data/models/trip.dart';
import '../enums/transport_enums.g.dart';

/// What is wrong with an odometer reading.
enum OdometerProblem { missing, belowLast, belowStart, tooFar }

/// The server's rules (transport_35), checked on the phone first: a wrong
/// reading is caught while the driver is still at the meter, not later when
/// the write reaches the server.
class TripRules {
  TripRules._();

  /// "12345" or "12345.6" as typed (a comma taken as the decimal point);
  /// null when it is not a sensible reading.
  static double? parseKm(String text) {
    final v = double.tryParse(text.trim().replaceAll(',', '.'));
    if (v == null || v <= 0 || v >= 10000000) return null;
    return (v * 10).roundToDouble() / 10;
  }

  /// A start reading may be at most [toleranceKm] below the vehicle's last
  /// reading [lastKm] (ODOMETER_BELOW_LAST).
  static OdometerProblem? start(double? km, {double? lastKm, required double toleranceKm}) {
    if (km == null) return OdometerProblem.missing;
    if (lastKm != null && km < lastKm - toleranceKm) return OdometerProblem.belowLast;
    return null;
  }

  /// An end reading: not below the start (ODOMETER_END_BELOW_START), and
  /// the trip not longer than the school's limit (ODOMETER_JUMP).
  static OdometerProblem? end(double? km, {double? startKm, required double maxKm}) {
    if (km == null) return OdometerProblem.missing;
    if (startKm != null && km < startKm) return OdometerProblem.belowStart;
    if (startKm != null && km - startKm > maxKm) return OdometerProblem.tooFar;
    return null;
  }

  /// From when the trip may be started (TOO_EARLY before it).
  static DateTime? earliestStart(Trip t, int earlyMinutes) => t.plannedStart?.subtract(Duration(minutes: earlyMinutes));

  /// The trip is on [now]'s day (NOT_TODAY otherwise).
  static bool isToday(Trip t, DateTime now) {
    final d = t.date;
    return d != null && d.year == now.year && d.month == now.month && d.day == now.day;
  }

  /// Its riders can be marked (transport_36): from the trip's day on (a
  /// drop's children board before the start; a late mark still counts after
  /// the end), and not once it is cancelled.
  static bool canMarkRiders(Trip t, DateTime now) {
    final d = t.date;
    if (d == null || t.status == TripStatus.cancelled) return false;
    return !DateTime(d.year, d.month, d.day).isAfter(DateTime(now.year, now.month, now.day));
  }
}
