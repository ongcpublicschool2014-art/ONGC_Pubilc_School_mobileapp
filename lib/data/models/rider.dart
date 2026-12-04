import '../../core/enums/transport_enums.g.dart';
import '../../core/utils/formatters.dart';

/// A student (tr_trip_student) or a staff member who rides
/// (tr_trip_staff_rider).
enum RiderKind { student, staff }

/// A rider of a trip as the roster shows them: tr_crew_trips' `students` and
/// `staff_riders`, with the phone's own marks laid over them (TripOverlay).
/// Staff take the students' statuses but RETURNED_TO_SCHOOL and
/// PARENT_PICKUP.
class Rider {
  final RiderKind kind;

  /// A student's place on the trip (null for one added on this phone and not
  /// sent yet: [riderUuid] names them then).
  final int? tripStudentId;
  final String? riderUuid;
  final int? enrollmentId;
  final int? personId; // student_id / staf_id
  final String name;
  final String code; // admission no / employee code
  final String detail; // class / designation
  final int? stopId;
  final TripStudentStatus status;
  final TripStudentRiderType riderType;
  final TripStudentExtraReason? extraReason;
  final DateTime? boardedAt, alightedAt, markedAt;
  final String handedOverTo;
  final TripStudentHandoverRelation? handoverRelation;

  /// Absent or parent pickup as the parents told the school (a day
  /// exception), not marked on the bus.
  final bool toldBefore;

  /// A mark of this phone about them waits to be sent.
  final bool pending;

  const Rider({
    required this.kind,
    this.tripStudentId,
    this.riderUuid,
    this.enrollmentId,
    this.personId,
    this.name = '',
    this.code = '',
    this.detail = '',
    this.stopId,
    this.status = TripStudentStatus.expected,
    this.riderType = TripStudentRiderType.enrolled,
    this.extraReason,
    this.boardedAt,
    this.alightedAt,
    this.markedAt,
    this.handedOverTo = '',
    this.handoverRelation,
    this.toldBefore = false,
    this.pending = false,
  });

  static String? _text(Object? v) => asText(v).isEmpty ? null : asText(v);

  factory Rider.student(Map<String, dynamic> j) => Rider(
        kind: RiderKind.student,
        tripStudentId: asInt(j['trip_student_id']),
        riderUuid: _text(j['rider_uuid']),
        enrollmentId: asInt(j['enrollment_id']),
        personId: asInt(j['student_id']),
        name: asText(j['name']),
        code: asText(j['adm_no']),
        detail: asText(j['class']),
        stopId: asInt(j['stop_id']),
        status: TripStudentStatus.fromCode(j['status']) ?? TripStudentStatus.expected,
        riderType: TripStudentRiderType.fromCode(j['rider_type']) ?? TripStudentRiderType.enrolled,
        extraReason: TripStudentExtraReason.fromCode(j['extra_reason']),
        boardedAt: parseTime(j['boarded_at']),
        alightedAt: parseTime(j['alighted_at']),
        markedAt: parseTime(j['marked_client_at']),
        handedOverTo: asText(j['handed_over_to']),
        handoverRelation: TripStudentHandoverRelation.fromCode(j['handover_relation']),
        toldBefore: j['told_before'] == true,
        pending: j['_pending'] == true,
      );

  factory Rider.staff(Map<String, dynamic> j) => Rider(
        kind: RiderKind.staff,
        enrollmentId: asInt(j['enrollment_id']),
        personId: asInt(j['staf_id']),
        name: asText(j['name']),
        code: asText(j['emp_code']),
        detail: asText(j['designation']),
        stopId: asInt(j['stop_id']),
        status: TripStudentStatus.fromCode(j['status']) ?? TripStudentStatus.expected,
        riderType: j['is_extra'] == true ? TripStudentRiderType.otherVehicle : TripStudentRiderType.enrolled,
        boardedAt: parseTime(j['boarded_at']),
        alightedAt: parseTime(j['alighted_at']),
        markedAt: parseTime(j['marked_client_at']),
        pending: j['_pending'] == true,
      );

  bool get isStaff => kind == RiderKind.staff;
  bool get onBus => status == TripStudentStatus.boarded;
  bool get isExtra => riderType != TripStudentRiderType.enrolled;
  bool get isMarked => status != TripStudentStatus.expected;

  /// Unique on the trip: "s12" (a student's place), `u<uuid>` (a student
  /// added on this phone), "f4" (a staff member's enrollment).
  String get key => isStaff ? 'f$enrollmentId' : (tripStudentId != null ? 's$tripStudentId' : 'u$riderUuid');

  /// What names the rider in an attendance mark (tr_crew_attendance_save).
  Map<String, dynamic> get ref => isStaff
      ? {'kind': 'STAFF', 'enrollment_id': enrollmentId}
      : {'kind': 'STUDENT', 'trip_student_id': ?tripStudentId, 'rider_uuid': ?riderUuid};

  /// The statuses a crew member may give this rider on a trip that way
  /// (as the server takes them).
  List<TripStudentStatus> choices(TripDirection? direction) => [
        TripStudentStatus.boarded,
        TripStudentStatus.alighted,
        if (!isStaff && direction == TripDirection.drop) TripStudentStatus.returnedToSchool,
        if (!isStaff) TripStudentStatus.parentPickup,
        TripStudentStatus.absent,
        TripStudentStatus.noShow,
        TripStudentStatus.expected,
      ];

  /// What one tap does (the master prompt: one tap boards): a rider not
  /// marked boards; on a drop, one on the bus gets off at their stop. Null:
  /// the tap offers the choices instead.
  TripStudentStatus? tapTo(TripDirection? direction) => switch (status) {
        TripStudentStatus.expected => TripStudentStatus.boarded,
        TripStudentStatus.boarded when direction == TripDirection.drop => TripStudentStatus.alighted,
        _ => null,
      };
}

/// One mark of an attendance write.
class RiderMark {
  final Rider rider;
  final TripStudentStatus to;
  final String handedOverTo;
  final TripStudentHandoverRelation? relation;
  const RiderMark(this.rider, this.to, {this.handedOverTo = '', this.relation});

  /// The mark as tr_crew_attendance_save takes it; [at] is the phone's time.
  Map<String, dynamic> payload(String at) => {
        ...rider.ref,
        'status': to.code,
        'at': at,
        if (to == TripStudentStatus.alighted && handedOverTo.trim().isNotEmpty) 'handed_over_to': handedOverTo.trim(),
        if (to == TripStudentStatus.alighted && relation != null) 'handover_relation': relation!.code,
      };
}

/// A student the crew may add to a trip (tr_crew_rider_search).
class RiderCandidate {
  final int studentId;
  final int? enrollmentId;
  final String name, admNo, className, routeCode, stopName, onTripCode, onVehicleCode;

  /// Their own stop, when the trip calls at it.
  final int? stopId;
  final TripStudentStatus? onStatus;

  const RiderCandidate({
    required this.studentId,
    this.enrollmentId,
    this.name = '',
    this.admNo = '',
    this.className = '',
    this.routeCode = '',
    this.stopName = '',
    this.onTripCode = '',
    this.onVehicleCode = '',
    this.stopId,
    this.onStatus,
  });

  factory RiderCandidate.fromJson(Map<String, dynamic> j) => RiderCandidate(
        studentId: asInt(j['student_id']) ?? 0,
        enrollmentId: asInt(j['enrollment_id']),
        name: asText(j['name']),
        admNo: asText(j['adm_no']),
        className: asText(j['class']),
        routeCode: asText(j['route_code']),
        stopName: asText(j['stop_name']),
        onTripCode: asText(j['on_trip_code']),
        onVehicleCode: asText(j['on_vehicle_code']),
        stopId: asInt(j['stop_id']),
        onStatus: TripStudentStatus.fromCode(j['on_status']),
      );
}
