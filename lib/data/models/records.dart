import '../../core/enums/transport_enums.g.dart';
import '../../core/utils/formatters.dart';

double? _num(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
String? _uuid(Object? v) => asText(v).isEmpty ? null : asText(v);

/// Leave of the crew member (tr_staff_leave, transport_37).
class LeaveEntry {
  final int? id;
  final String? uuid; // the write that applied it on this phone
  final DateTime? from, to;
  final StaffLeaveType? type;
  final bool halfDay;
  final String reason, decisionRemarks;
  final StaffLeaveStatus? status;
  final bool pending;

  /// Cancelled by the office after approving it (Daily Trips' Staff Leave,
  /// transport_40), not withdrawn by the crew member: the office decided it.
  final bool takenBack;

  const LeaveEntry({
    this.id,
    this.uuid,
    this.from,
    this.to,
    this.type,
    this.halfDay = false,
    this.reason = '',
    this.decisionRemarks = '',
    this.status,
    this.pending = false,
    this.takenBack = false,
  });

  factory LeaveEntry.fromJson(Map<String, dynamic> j) => LeaveEntry(
        takenBack: j['status'] == 'CANCELLED' && j['decided_at'] != null,
        id: asInt(j['staff_leave_id']),
        uuid: _uuid(j['leave_uuid']),
        from: parseTime(j['from_date']),
        to: parseTime(j['to_date']),
        type: StaffLeaveType.fromCode(j['leave_type']),
        halfDay: j['half_day'] == true,
        reason: asText(j['reason']),
        decisionRemarks: asText(j['decision_remarks']),
        status: StaffLeaveStatus.fromCode(j['status']),
        pending: j['_pending'] == true,
      );

  /// The crew member may withdraw it while the office has not decided.
  bool get canCancel => status == StaffLeaveStatus.applied;
  int get days => from == null || to == null ? 0 : to!.difference(from!).inDays + 1;
}

/// A fuel fill (tr_fuel_log).
class FuelEntry {
  final int? id;
  final String? uuid;
  final int? vehicleId;
  final String vehicleCode, billNo, station, verifyRemarks;
  final DateTime? fillDate;
  final double quantity, amount;
  final double? rate, odometer;
  final FuelLogPaymentMode? payMode;
  final bool fullTank;
  final FuelLogVerifyStatus? verify;
  final bool pending;

  const FuelEntry({
    this.id,
    this.uuid,
    this.vehicleId,
    this.vehicleCode = '',
    this.billNo = '',
    this.station = '',
    this.verifyRemarks = '',
    this.fillDate,
    this.quantity = 0,
    this.amount = 0,
    this.rate,
    this.odometer,
    this.payMode,
    this.fullTank = true,
    this.verify,
    this.pending = false,
  });

  factory FuelEntry.fromJson(Map<String, dynamic> j) => FuelEntry(
        id: asInt(j['fuel_log_id']),
        uuid: _uuid(j['fuel_uuid']),
        vehicleId: asInt(j['vehicle_id']),
        vehicleCode: asText(j['vehicle_code']),
        billNo: asText(j['bill_no']),
        station: asText(j['fuel_station']),
        verifyRemarks: asText(j['verify_remarks']),
        fillDate: parseTime(j['fill_date']),
        quantity: _num(j['quantity']) ?? 0,
        amount: _num(j['amount']) ?? 0,
        rate: _num(j['rate']),
        odometer: _num(j['odometer_km']),
        payMode: FuelLogPaymentMode.fromCode(j['payment_mode']),
        fullTank: j['is_full_tank'] != false,
        verify: FuelLogVerifyStatus.fromCode(j['verify_status']),
        pending: j['_pending'] == true,
      );
}

/// A problem reported or a service done (tr_vehicle_service).
class ServiceEntry {
  final int? id;
  final String? uuid;
  final int? vehicleId;
  final String vehicleCode, description, workshop, billNo, verifyRemarks;
  final VehicleServiceType? type;
  final VehicleServiceStatus? status;
  final DateTime? date, expectedReady, completedOn, nextDueDate;
  final double? odometer, amount, nextDueKm;
  final int? downtimeDays;
  final VehicleServiceVerifyStatus? verify;
  final bool mine, pending;

  const ServiceEntry({
    this.id,
    this.uuid,
    this.vehicleId,
    this.vehicleCode = '',
    this.description = '',
    this.workshop = '',
    this.billNo = '',
    this.verifyRemarks = '',
    this.type,
    this.status,
    this.date,
    this.expectedReady,
    this.completedOn,
    this.nextDueDate,
    this.odometer,
    this.amount,
    this.nextDueKm,
    this.downtimeDays,
    this.verify,
    this.mine = true,
    this.pending = false,
  });

  factory ServiceEntry.fromJson(Map<String, dynamic> j) => ServiceEntry(
        id: asInt(j['service_id']),
        uuid: _uuid(j['service_uuid']),
        vehicleId: asInt(j['vehicle_id']),
        vehicleCode: asText(j['vehicle_code']),
        description: asText(j['description']),
        workshop: asText(j['workshop']),
        billNo: asText(j['bill_no']),
        verifyRemarks: asText(j['verify_remarks']),
        type: VehicleServiceType.fromCode(j['service_type']),
        status: VehicleServiceStatus.fromCode(j['status']),
        date: parseTime(j['service_date']),
        expectedReady: parseTime(j['expected_ready_date']),
        completedOn: parseTime(j['completed_on']),
        nextDueDate: parseTime(j['next_due_date']),
        odometer: _num(j['odometer_km']),
        amount: _num(j['amount']),
        nextDueKm: _num(j['next_due_km']),
        downtimeDays: asInt(j['downtime_days']),
        verify: VehicleServiceVerifyStatus.fromCode(j['verify_status']),
        mine: j['mine'] != false,
        pending: j['_pending'] == true,
      );

  /// Still open: the crew member follows it up (workshop, done, cancelled).
  bool get isOpen => status == VehicleServiceStatus.reported || status == VehicleServiceStatus.inWorkshop;

  /// What names it in a follow-up write.
  Map<String, dynamic> get ref => {'service_id': ?id, if (id == null) 'service_uuid': ?uuid};
}

/// An alternate vehicle asked for (tr_vehicle_change_request).
class VehicleChange {
  final int? id;
  final String? uuid;
  final int? originalVehicleId;
  final String originalCode, alternateCode, remarks, decisionRemarks;
  final DateTime? from, to;
  final List<String> scheduleCodes;
  final VehicleChangeRequestReasonCode? reason;
  final VehicleChangeRequestStatus? status;
  final int? tripsChanged;
  final bool pending;

  const VehicleChange({
    this.id,
    this.uuid,
    this.originalVehicleId,
    this.originalCode = '',
    this.alternateCode = '',
    this.remarks = '',
    this.decisionRemarks = '',
    this.from,
    this.to,
    this.scheduleCodes = const [],
    this.reason,
    this.status,
    this.tripsChanged,
    this.pending = false,
  });

  factory VehicleChange.fromJson(Map<String, dynamic> j) => VehicleChange(
        id: asInt(j['change_id']),
        uuid: _uuid(j['change_uuid']),
        originalVehicleId: asInt(j['original_vehicle_id']),
        originalCode: asText(j['original_vehicle_code']),
        alternateCode: asText(j['alternate_vehicle_code']),
        remarks: asText(j['remarks']),
        decisionRemarks: asText(j['decision_remarks']),
        from: parseTime(j['from_date']),
        to: parseTime(j['to_date']),
        scheduleCodes: [for (final c in (j['schedule_codes'] as List? ?? const [])) '$c'],
        reason: VehicleChangeRequestReasonCode.fromCode(j['reason_code']),
        status: VehicleChangeRequestStatus.fromCode(j['status']),
        tripsChanged: asInt(j['trips_changed']),
        pending: j['_pending'] == true,
      );

  bool get canCancel => status == VehicleChangeRequestStatus.requested;
}

/// A vehicle the crew member may choose (their own buses first).
class CrewVehicle {
  final int id;
  final String code, registrationNo;
  final double? odometer;
  final bool mine;
  const CrewVehicle({required this.id, this.code = '', this.registrationNo = '', this.odometer, this.mine = false});

  factory CrewVehicle.fromJson(Map<String, dynamic> j) => CrewVehicle(
        id: asInt(j['vehicle_id']) ?? 0,
        code: asText(j['vehicle_code']),
        registrationNo: asText(j['registration_no']),
        odometer: _num(j['odometer_km']),
        mine: j['mine'] == true,
      );
}

/// A schedule of one of their buses (for a vehicle change).
class CrewSchedule {
  final int id;
  final int? vehicleId;
  final String code, name, plannedStart;
  final TripDirection? direction;
  const CrewSchedule({required this.id, this.vehicleId, this.code = '', this.name = '', this.plannedStart = '', this.direction});

  factory CrewSchedule.fromJson(Map<String, dynamic> j) => CrewSchedule(
        id: asInt(j['schedule_id']) ?? 0,
        vehicleId: asInt(j['vehicle_id']),
        code: asText(j['schedule_code']),
        name: asText(j['schedule_name']),
        plannedStart: asText(j['planned_start']),
        direction: TripDirection.fromCode(j['direction']),
      );
}

/// A write about the records the server refused: shown with its reason, to
/// remove or send again.
class RecordProblem {
  final int seq;
  final String kind, label, message;
  const RecordProblem({required this.seq, required this.kind, required this.label, required this.message});
}

/// Everything the records screens show: the server's answer (tr_crew_requests)
/// with this phone's waiting writes laid over it (RecordsOverlay).
class CrewRequests {
  final List<LeaveEntry> leaves;
  final List<FuelEntry> fuel;
  final List<ServiceEntry> services;
  final List<VehicleChange> vehicleChanges;
  final List<CrewVehicle> vehicles;
  final List<CrewSchedule> schedules;
  final List<RecordProblem> problems;
  final DateTime? fetchedAt;

  const CrewRequests({
    this.leaves = const [],
    this.fuel = const [],
    this.services = const [],
    this.vehicleChanges = const [],
    this.vehicles = const [],
    this.schedules = const [],
    this.problems = const [],
    this.fetchedAt,
  });

  static List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) f) =>
      [for (final x in (v is List ? v : const [])) if (x is Map) f(Map<String, dynamic>.from(x))];

  factory CrewRequests.fromJson(Map<String, dynamic> j, {List<RecordProblem> problems = const [], DateTime? fetchedAt}) => CrewRequests(
        leaves: _list(j['leaves'], LeaveEntry.fromJson),
        fuel: _list(j['fuel'], FuelEntry.fromJson),
        services: _list(j['services'], ServiceEntry.fromJson),
        vehicleChanges: _list(j['vehicle_changes'], VehicleChange.fromJson),
        vehicles: _list(j['vehicles'], CrewVehicle.fromJson),
        schedules: _list(j['schedules'], CrewSchedule.fromJson),
        problems: problems,
        fetchedAt: fetchedAt,
      );
}

/// The crew member's month (tr_crew_history).
class CrewHistory {
  final String month;
  final List<HistoryTrip> trips;
  final int tripsDone;
  final double km;
  final List<({String month, double km, int trips})> kmMonths;
  final List<({TripExpenseApprovalStatus? status, int count, double amount})> expenses;
  final List<({StaffDocumentDocType? type, String number, DateTime? expiry, int daysLeft})> documents;

  const CrewHistory({
    required this.month,
    this.trips = const [],
    this.tripsDone = 0,
    this.km = 0,
    this.kmMonths = const [],
    this.expenses = const [],
    this.documents = const [],
  });

  factory CrewHistory.fromJson(Map<String, dynamic> j) => CrewHistory(
        month: asText(j['month']),
        trips: [for (final t in (j['trips'] as List? ?? const [])) if (t is Map) HistoryTrip.fromJson(Map<String, dynamic>.from(t))],
        tripsDone: asInt(j['trips_done']) ?? 0,
        km: _num(j['km']) ?? 0,
        kmMonths: [
          for (final m in (j['km_months'] as List? ?? const []))
            if (m is Map) (month: asText(m['month']), km: _num(m['km']) ?? 0, trips: asInt(m['trips']) ?? 0),
        ],
        expenses: [
          for (final e in (j['expenses'] as List? ?? const []))
            if (e is Map)
              (status: TripExpenseApprovalStatus.fromCode(e['approval_status']), count: asInt(e['count']) ?? 0, amount: _num(e['amount']) ?? 0),
        ],
        documents: [
          for (final d in (j['documents'] as List? ?? const []))
            if (d is Map)
              (
                type: StaffDocumentDocType.fromCode(d['doc_type']),
                number: asText(d['doc_no']),
                expiry: parseTime(d['expiry_date']),
                daysLeft: asInt(d['days_left']) ?? 0,
              ),
        ],
      );
}

/// A trip of the month in the records.
class HistoryTrip {
  final int id;
  final DateTime? date;
  final String scheduleCode, vehicleCode;
  final TripDirection? direction;
  final TripStatus? status;
  final double? km;
  final bool asDriver;
  const HistoryTrip({
    required this.id,
    this.date,
    this.scheduleCode = '',
    this.vehicleCode = '',
    this.direction,
    this.status,
    this.km,
    this.asDriver = false,
  });

  factory HistoryTrip.fromJson(Map<String, dynamic> j) => HistoryTrip(
        id: asInt(j['trip_id']) ?? 0,
        date: parseTime(j['trip_date']),
        scheduleCode: asText(j['schedule_code']),
        vehicleCode: asText(j['vehicle_code']),
        direction: TripDirection.fromCode(j['direction']),
        status: TripStatus.fromCode(j['status']),
        km: _num(j['running_km']),
        asDriver: (j['roles'] as List? ?? const []).contains('DRIVER'),
      );
}
