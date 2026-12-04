import '../../core/enums/transport_enums.g.dart';
import '../../core/utils/formatters.dart';
import 'checklist.dart';
import 'rider.dart';

/// A stop of a trip, in the order the bus calls at it (tr_trip_stop).
class TripStop {
  final int stopId;
  final int visitSeq;
  final String name;
  final String landmark;
  final double? latitude, longitude;
  final DateTime? plannedAt;
  final DateTime? arrivedAt;
  final TripStopStatus? status;
  final int expected;

  /// How the arrival was known: the crew's "Arrived" (MANUAL) or GPS.
  final TripStopArrivalSource? arrivalSource;

  const TripStop({
    required this.stopId,
    required this.visitSeq,
    required this.name,
    this.landmark = '',
    this.latitude,
    this.longitude,
    this.plannedAt,
    this.arrivedAt,
    this.status,
    this.expected = 0,
    this.arrivalSource,
  });

  bool get arrived => arrivedAt != null;

  factory TripStop.fromJson(Map<String, dynamic> j) => TripStop(
        stopId: asInt(j['stop_id']) ?? 0,
        visitSeq: asInt(j['visit_seq']) ?? 0,
        name: asText(j['stop_name']),
        landmark: asText(j['landmark']),
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        plannedAt: parseTime(j['planned_at']),
        arrivedAt: parseTime(j['actual_arrival_at']),
        status: TripStopStatus.fromCode(j['status']),
        expected: asInt(j['expected_students']) ?? 0,
        arrivalSource: TripStopArrivalSource.fromCode(j['arrival_source']),
      );
}

/// A crew member on a trip (tr_trip_staff).
class TripCrew {
  final int staffId;
  final String fullName;
  final TripStaffDutyRole? role;
  final bool isSubstitute;
  final String mobile;

  const TripCrew({required this.staffId, required this.fullName, this.role, this.isSubstitute = false, this.mobile = ''});

  factory TripCrew.fromJson(Map<String, dynamic> j) => TripCrew(
        staffId: asInt(j['staff_id']) ?? 0,
        fullName: asText(j['full_name']),
        role: TripStaffDutyRole.fromCode(j['duty_role']),
        isSubstitute: j['is_substitute'] == true,
        mobile: asText(j['mobile']),
      );
}

/// The checklist answers of a trip by item.
Map<int, ChecklistAnswer> _answersOf(Object? list) {
  final out = <int, ChecklistAnswer>{};
  for (final a in (list is List ? list : const [])) {
    if (a is! Map) continue;
    final x = ChecklistAnswer.fromJson(Map<String, dynamic>.from(a));
    if (x != null) out[x.itemId] = x;
  }
  return out;
}

/// A write of this crew member about a trip that the server refused (an
/// outbox row in FAILED): shown on the trip with its reason, to fix and send
/// again, or remove.
class TripProblem {
  final int seq;
  final String kind, label, message;
  const TripProblem({required this.seq, required this.kind, required this.label, required this.message});
}

/// One of the day's trips the crew member is on (tr_crew_trips), with the
/// crew member's own writes that the server has not answered yet laid over
/// it (TripOverlay): [pending] names their kinds (check_in, trip_start, ...),
/// [problems] the ones it refused.
class Trip {
  final int tripId;
  final DateTime? date;
  final TripDirection? direction;
  final TripStatus? status;
  final DateTime? plannedStart, plannedEnd, actualStart, actualEnd;
  final String scheduleCode, scheduleName, routeCode, routeName;
  final int? vehicleId;
  final String vehicleCode, registrationNo;
  final int capacity;
  final bool hasGps;

  /// How the bus is followed (Vehicles, transport_39): its tracker, the
  /// driver's phone, or nobody (the crew tap "Arrived" at each stop).
  final VehicleTrackingMode trackingMode;
  final List<TripStaffDutyRole> myRoles;
  final List<TripCrew> crew;
  final int studentsExpected, studentsTotal, boarded, staffExpected;
  final String cancelReason;
  final TripStatusReasonCode? reasonCode;
  final String replacesVehicleCode;

  /// The usual vehicle, when an alternate one the office approved runs the trip (transport_37).
  final String originalVehicleCode;
  final List<TripStop> stops;
  // the driver's trip (transport_35)
  final double? startOdometer, endOdometer, runningKm;
  final double? vehicleOdometer; // the vehicle's last reading
  final DateTime? myCheckInAt;
  final Map<int, ChecklistAnswer> answers;
  final Set<String> pending;
  final List<TripProblem> problems;
  // the roster (transport_36): in the order of the stops
  final List<Rider> students, staffRiders;

  /// As the server (or the phone's copy) sent it, for TripOverlay.
  final Map<String, dynamic> json;

  const Trip({
    required this.tripId,
    this.date,
    this.direction,
    this.status,
    this.plannedStart,
    this.plannedEnd,
    this.actualStart,
    this.actualEnd,
    this.scheduleCode = '',
    this.scheduleName = '',
    this.routeCode = '',
    this.routeName = '',
    this.vehicleId,
    this.vehicleCode = '',
    this.registrationNo = '',
    this.capacity = 0,
    this.hasGps = false,
    this.trackingMode = VehicleTrackingMode.none,
    this.myRoles = const [],
    this.crew = const [],
    this.studentsExpected = 0,
    this.studentsTotal = 0,
    this.boarded = 0,
    this.staffExpected = 0,
    this.cancelReason = '',
    this.reasonCode,
    this.replacesVehicleCode = '',
    this.originalVehicleCode = '',
    this.stops = const [],
    this.startOdometer,
    this.endOdometer,
    this.runningKm,
    this.vehicleOdometer,
    this.myCheckInAt,
    this.answers = const {},
    this.pending = const {},
    this.problems = const [],
    this.students = const [],
    this.staffRiders = const [],
    this.json = const {},
  });

  /// Everyone on the trip's list, students first.
  List<Rider> get riders => [...students, ...staffRiders];

  /// Marked on the bus now: the trip cannot end while anyone is.
  List<Rider> get onBus => riders.where((r) => r.onBus).toList();

  bool get isDriver => myRoles.contains(TripStaffDutyRole.driver);
  bool get isAttender => myRoles.any((r) => r != TripStaffDutyRole.driver);
  bool get isPickup => direction == TripDirection.pickup;

  /// The driver (or the supervisor) may cancel or stop the trip, as on the server.
  bool get canChangeStatus => myRoles.any((r) => r == TripStaffDutyRole.driver || r == TripStaffDutyRole.supervisor);

  /// Nobody follows the bus: the crew tap "Arrived" at each stop. A tracker
  /// or the driver's phone marks the stops by GPS instead.
  bool get tapsArrived => trackingMode == VehicleTrackingMode.none;

  /// This phone sends the bus's position while the trip runs: the bus is
  /// followed by the driver's phone, and this is the driver.
  bool get followedByMe => trackingMode == VehicleTrackingMode.mobileGps && isDriver;

  bool get isScheduled => status == TripStatus.scheduled;
  bool get isRunning => status == TripStatus.inProgress;
  bool get isOver => status == TripStatus.completed || status == TripStatus.cancelled || status == TripStatus.aborted;

  /// "yyyy-MM-dd", as the crew functions take it with the trip id.
  String get isoDay => asText(json['trip_date']).isNotEmpty ? asText(json['trip_date']) : (date == null ? '' : isoDate(date!));

  /// A replacement trip (Daily Trips, Replace Trip): another vehicle runs
  /// the cancelled trip of [replacesVehicleCode].
  bool get isReplacement => replacesVehicleCode.isNotEmpty;

  factory Trip.fromJson(Map<String, dynamic> j, {Set<String> pending = const {}, List<TripProblem> problems = const []}) => Trip(
        json: j,
        pending: pending,
        problems: problems,
        vehicleId: asInt(j['vehicle_id']),
        reasonCode: TripStatusReasonCode.fromCode(j['status_reason_code']),
        startOdometer: (j['start_odometer_km'] as num?)?.toDouble(),
        endOdometer: (j['end_odometer_km'] as num?)?.toDouble(),
        runningKm: (j['running_km'] as num?)?.toDouble(),
        vehicleOdometer: (j['vehicle_odometer_km'] as num?)?.toDouble(),
        myCheckInAt: parseTime(j['my_check_in_at']),
        answers: _answersOf(j['checklist']),
        tripId: asInt(j['trip_id']) ?? 0,
        date: parseTime(j['trip_date']),
        direction: TripDirection.fromCode(j['direction']),
        status: TripStatus.fromCode(j['status']),
        plannedStart: parseTime(j['planned_start_at']),
        plannedEnd: parseTime(j['planned_end_at']),
        actualStart: parseTime(j['actual_start_at']),
        actualEnd: parseTime(j['actual_end_at']),
        scheduleCode: asText(j['schedule_code']),
        scheduleName: asText(j['schedule_name']),
        routeCode: asText(j['route_code']),
        routeName: asText(j['route_name']),
        vehicleCode: asText(j['vehicle_code']),
        registrationNo: asText(j['registration_no']),
        capacity: asInt(j['capacity']) ?? 0,
        hasGps: j['has_gps'] == true,
        trackingMode: VehicleTrackingMode.fromCode(j['tracking_mode']) ?? VehicleTrackingMode.none,
        myRoles: [
          for (final r in (j['my_roles'] as List? ?? const []))
            ?TripStaffDutyRole.fromCode(r),
        ],
        crew: [for (final c in (j['crew'] as List? ?? const [])) TripCrew.fromJson(Map<String, dynamic>.from(c as Map))],
        studentsExpected: asInt(j['students_expected']) ?? 0,
        studentsTotal: asInt(j['students_total']) ?? 0,
        boarded: asInt(j['boarded']) ?? 0,
        staffExpected: asInt(j['staff_expected']) ?? 0,
        cancelReason: asText(j['cancel_reason']),
        replacesVehicleCode: asText(j['replaces_vehicle_code']),
        originalVehicleCode: asText(j['original_vehicle_code']),
        stops: [for (final s in (j['stops'] as List? ?? const [])) TripStop.fromJson(Map<String, dynamic>.from(s as Map))]
          ..sort((a, b) => a.visitSeq.compareTo(b.visitSeq)),
        students: [for (final r in (j['students'] as List? ?? const [])) Rider.student(Map<String, dynamic>.from(r as Map))],
        staffRiders: [for (final r in (j['staff_riders'] as List? ?? const [])) Rider.staff(Map<String, dynamic>.from(r as Map))],
      );
}
