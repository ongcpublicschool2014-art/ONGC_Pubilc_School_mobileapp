import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/gps_service.dart';
import '../../data/models/trip.dart';
import 'auth_controller.dart';
import 'core_providers.dart';
import 'language_provider.dart';
import 'trip_providers.dart';

/// Where the phone's positions come from (tests give a stream of their own).
final fixSourceProvider = Provider<FixSource>((ref) => phoneFixes);

/// The phone's battery level (tests give a fixed one).
final batteryReaderProvider = Provider<BatteryReader>((ref) => phoneBattery);

/// Sends the bus's positions kept on the phone.
final gpsSenderProvider = Provider<GpsSender>((ref) => GpsSender(
      db: ref.watch(databaseProvider),
      api: ref.watch(crewApiProvider),
      tokenOf: () async => ref.read(authControllerProvider).session?.token,
      held: () => startsWaiting(ref.read(databaseProvider)),
      clock: ref.watch(clockProvider),
    ));

/// How the bus is followed by this phone now.
enum Following {
  /// No trip of a bus this phone follows is running.
  off,

  /// Positions are kept (and sent when there is signal).
  on,

  /// The phone's location is switched off.
  locationOff,

  /// The app may not use the location.
  notAllowed,
}

typedef TrackingState = ({int? tripId, Following state});

/// The driver's phone as the bus's GPS (phase 5, master prompt feature 10):
/// while a trip of a MOBILE_GPS bus runs and this crew member drives it, the
/// phone keeps a position every Transport Setup's GPS interval (an Android
/// foreground service with its notification) and sends them in batches.
/// It stops by itself when the trip ends (or is stopped), and follows
/// nothing at any other time; a tracker's bus or a bus nobody follows is
/// never followed by the phone.
class TrackingController extends Notifier<TrackingState> {
  StreamSubscription<GpsFix>? _sub;
  Timer? _timer;
  GpsRecorder? _recorder;
  List<Trip> _trips = const [];

  @override
  TrackingState build() {
    ref.listen(tripsViewProvider, (_, next) {
      _trips = next.valueOrNull?.trips ?? const [];
      _decide();
    });
    ref.onDispose(_stopFollowing);
    Future.microtask(() {
      _trips = ref.read(tripsViewProvider).valueOrNull?.trips ?? const [];
      _decide();
    });
    return (tripId: null, state: Following.off);
  }

  /// The trip to follow: running, on a bus the driver's phone follows, driven by this crew member.
  static Trip? tripToFollow(List<Trip> trips) => trips.where((t) => t.isRunning && t.followedByMe).lastOrNull;

  Duration get _every {
    final s = ref.read(authControllerProvider).session?.me['settings'];
    final v = s is Map ? (s['gps_ping_interval_sec'] as num?)?.toInt() : null;
    return Duration(seconds: (v ?? 10).clamp(5, 120));
  }

  void _decide() {
    final t = tripToFollow(_trips);
    if (t == null) {
      if (_recorder != null || _sub != null || state.tripId != null) {
        _stopFollowing();
        state = (tripId: null, state: Following.off);
        unawaited(send()); // what the end left on the phone
      }
      return;
    }
    if (_recorder?.tripId == t.tripId) return; // already following it (or waiting for the location)
    _follow(t);
  }

  void _follow(Trip t) {
    _stopFollowing();
    final every = _every;
    final l = textsFor(ref.read(languageProvider));
    final recorder = GpsRecorder(
      db: ref.read(databaseProvider),
      battery: ref.read(batteryReaderProvider),
      tripId: t.tripId,
      tripDate: t.isoDay,
      every: every,
    );
    _recorder = recorder;
    state = (tripId: t.tripId, state: Following.on);
    _sub = ref.read(fixSourceProvider)(every: every, title: l.gpsNoticeTitle(t.vehicleCode), text: l.gpsNoticeText).listen(
      (f) => unawaited(recorder.record(f)),
      onError: (Object e) {
        _sub?.cancel();
        _sub = null;
        state = (tripId: t.tripId, state: e is GpsUnavailable && !e.off ? Following.notAllowed : Following.locationOff);
      },
      cancelOnError: true,
    );
    final sendEvery = every < const Duration(seconds: 15) ? const Duration(seconds: 15) : every;
    _timer = Timer.periodic(sendEvery, (_) => unawaited(send()));
  }

  void _stopFollowing() {
    _sub?.cancel();
    _sub = null;
    _timer?.cancel();
    _timer = null;
    _recorder = null;
  }

  /// Sends the positions kept on the phone (quiet with no signal).
  Future<void> send() async {
    final r = await ref.read(gpsSenderProvider).flush();
    if (r.sessionEnded) await ref.read(authControllerProvider.notifier).sessionEnded();
  }

  /// After the crew member switched the location on or allowed it.
  void retry() {
    _stopFollowing();
    _decide();
  }
}

final trackingProvider = NotifierProvider<TrackingController, TrackingState>(TrackingController.new);
