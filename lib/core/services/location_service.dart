import 'package:geolocator/geolocator.dart';

/// A place on the map.
class GeoPoint {
  final double lat, lng;
  const GeoPoint(this.lat, this.lng);
}

/// Where the phone is, once: for a trip's start and end, and with an SOS.
/// Best effort, never in the way: no permission, location off or no fix in
/// time gives null, and the write goes without a position. (Following the
/// bus during a trip is phase 5, and only for vehicles without a tracker.)
typedef PositionFinder = Future<GeoPoint?> Function();

Future<GeoPoint?> currentPosition({Duration wait = const Duration(seconds: 6)}) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return null;
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(accuracy: LocationAccuracy.high, timeLimit: wait),
    );
    return GeoPoint(pos.latitude, pos.longitude);
  } catch (_) {
    try {
      final last = await Geolocator.getLastKnownPosition(); // not in a browser
      if (last != null) return GeoPoint(last.latitude, last.longitude);
    } catch (_) {}
    return null;
  }
}
