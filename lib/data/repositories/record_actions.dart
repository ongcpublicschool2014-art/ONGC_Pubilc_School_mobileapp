import '../../core/enums/transport_enums.g.dart';
import '../../core/services/sync_engine.dart';
import '../../core/utils/formatters.dart';
import '../models/records.dart';
import 'trip_overlay.dart';

/// The crew member's own requests as writes (transport_37): leave, fuel,
/// service, an alternate vehicle. Each goes to the outbox at once (shown
/// straight away, with or without signal) and to the server in order.
/// A field named for the phone's own list (vehicle_code, schedule_codes) is
/// ignored by the server. Each returns the write's client uuid.
class RecordActions {
  final SyncEngine engine;
  final DateTime Function() _now;
  RecordActions(this.engine, {DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  Map<String, dynamic> get _base => {'client_at': _now().toUtc().toIso8601String()};

  Future<String> _put(String kind, Map<String, dynamic> row, String label) =>
      engine.enqueue(kind: kind, rpc: WriteKind.rpc[kind]!, payload: {'p_row': row}, label: label);

  static Map<String, String> _photo(String id) => {r'$photo': id};
  static String? _text(String s) => s.trim().isEmpty ? null : s.trim();

  Future<String> applyLeave({
    required DateTime from,
    required DateTime to,
    required StaffLeaveType type,
    bool halfDay = false,
    required String reason,
    required String label,
  }) =>
      _put(WriteKind.leave, {
        ..._base,
        'from_date': isoDate(from),
        'to_date': isoDate(to),
        'leave_type': type.code,
        'half_day': halfDay,
        'reason': reason.trim(),
      }, label);

  Future<String> cancelLeave(LeaveEntry l, {required String label}) => _put(WriteKind.leaveCancel, {
        ..._base,
        'from_date': l.from == null ? null : isoDate(l.from!),
        'staff_leave_id': ?l.id,
        if (l.id == null) 'leave_uuid': ?l.uuid,
      }, label);

  Future<String> addFuel({
    required CrewVehicle vehicle,
    required DateTime date,
    required double quantity,
    double? rate,
    required double amount,
    double? odometer,
    String billNo = '',
    String station = '',
    FuelLogPaymentMode? payMode,
    bool fullTank = true,
    String? billPhotoId,
    String? meterPhotoId,
    required String label,
  }) =>
      _put(WriteKind.fuel, {
        ..._base,
        'vehicle_id': vehicle.id,
        'vehicle_code': vehicle.code,
        'fill_date': isoDate(date),
        'quantity': quantity,
        'rate': ?rate,
        'amount': amount,
        'odometer_km': ?odometer,
        'bill_no': ?_text(billNo),
        'fuel_station': ?_text(station),
        if (payMode != null) 'payment_mode': payMode.code,
        'is_full_tank': fullTank,
        if (billPhotoId != null) 'bill_photo_url': _photo(billPhotoId),
        if (meterPhotoId != null) 'odometer_photo_url': _photo(meterPhotoId),
      }, label);

  /// A problem reported (today), or a service done ([record]).
  Future<String> addService({
    required CrewVehicle vehicle,
    required bool record,
    required VehicleServiceType type,
    String description = '',
    DateTime? date,
    double? odometer,
    String workshop = '',
    double? amount,
    DateTime? nextDueDate,
    double? nextDueKm,
    int? downtimeDays,
    String billNo = '',
    String? photoId,
    String? billPhotoId,
    required String label,
  }) =>
      _put(WriteKind.service, {
        ..._base,
        'kind': record ? 'RECORD' : 'REPORT',
        'vehicle_id': vehicle.id,
        'vehicle_code': vehicle.code,
        'service_type': type.code,
        'description': ?_text(description),
        if (record && date != null) 'service_date': isoDate(date),
        'odometer_km': ?odometer,
        'workshop': ?_text(workshop),
        'amount': ?amount,
        if (nextDueDate != null) 'next_due_date': isoDate(nextDueDate),
        'next_due_km': ?nextDueKm,
        'downtime_days': ?downtimeDays,
        'bill_no': ?_text(billNo),
        if (photoId != null) 'photo_url': _photo(photoId),
        if (billPhotoId != null) 'bill_photo_url': _photo(billPhotoId),
      }, label);

  /// A problem they reported, followed up: to the workshop, done, or cancelled.
  Future<String> updateService(
    ServiceEntry s, {
    required VehicleServiceStatus to,
    DateTime? expectedReady,
    String workshop = '',
    double? amount,
    String billNo = '',
    String? billPhotoId,
    DateTime? nextDueDate,
    double? nextDueKm,
    int? downtimeDays,
    required String label,
  }) =>
      _put(WriteKind.serviceUpdate, {
        ..._base,
        ...s.ref,
        'status': to.code,
        if (expectedReady != null) 'expected_ready_date': isoDate(expectedReady),
        'workshop': ?_text(workshop),
        'amount': ?amount,
        'bill_no': ?_text(billNo),
        if (billPhotoId != null) 'bill_photo_url': _photo(billPhotoId),
        if (nextDueDate != null) 'next_due_date': isoDate(nextDueDate),
        'next_due_km': ?nextDueKm,
        'downtime_days': ?downtimeDays,
      }, label);

  Future<String> askVehicleChange({
    required CrewVehicle vehicle,
    required DateTime from,
    required DateTime to,
    List<CrewSchedule> schedules = const [],
    required VehicleChangeRequestReasonCode reason,
    String remarks = '',
    required String label,
  }) =>
      _put(WriteKind.vehicleChange, {
        ..._base,
        'original_vehicle_id': vehicle.id,
        'original_vehicle_code': vehicle.code,
        'from_date': isoDate(from),
        'to_date': isoDate(to),
        if (schedules.isNotEmpty) 'schedule_ids': [for (final s in schedules) s.id],
        if (schedules.isNotEmpty) 'schedule_codes': [for (final s in schedules) s.code],
        'reason_code': reason.code,
        'remarks': ?_text(remarks),
      }, label);

  Future<String> cancelVehicleChange(VehicleChange v, {required String label}) => _put(WriteKind.vehicleChangeCancel, {
        ..._base,
        'from_date': v.from == null ? null : isoDate(v.from!),
        'change_id': ?v.id,
        if (v.id == null) 'change_uuid': ?v.uuid,
      }, label);
}
