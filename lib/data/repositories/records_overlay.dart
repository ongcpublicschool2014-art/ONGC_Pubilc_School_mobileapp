import 'dart:convert';

import '../../core/enums/transport_enums.g.dart';
import '../../core/services/sync_engine.dart';
import '../../core/utils/formatters.dart';
import '../local/app_database.dart';
import '../models/records.dart';
import 'trip_overlay.dart';

/// The crew member's records as they should see them: the phone's copy of
/// tr_crew_requests with their own writes laid over it in the order made, so
/// leave applied with no signal shows at once as applied (and waiting).
///
/// As TripOverlay: PENDING writes are laid over (marked waiting); SYNCED ones
/// only when sent after the copy was fetched; FAILED ones are problems. A
/// record is matched by the server's id or by the uuid of the write that
/// made it on this phone (the server keeps that uuid on it).
class RecordsOverlay {
  RecordsOverlay._();

  static const kinds = {
    WriteKind.leave,
    WriteKind.leaveCancel,
    WriteKind.fuel,
    WriteKind.service,
    WriteKind.serviceUpdate,
    WriteKind.vehicleChange,
    WriteKind.vehicleChangeCancel,
  };

  static CrewRequests apply(Map<String, dynamic> cached, List<OutboxData> outbox, DateTime? fetchedAt) {
    final j = Map<String, dynamic>.from(jsonDecode(jsonEncode(cached)) as Map);
    final problems = <RecordProblem>[];
    final today = isoDate(DateTime.now());
    for (final o in [...outbox]..sort((a, b) => a.seq.compareTo(b.seq))) {
      if (!kinds.contains(o.kind)) continue;
      if (o.state == SyncEngine.failed) {
        problems.add(RecordProblem(seq: o.seq, kind: o.kind, label: o.label, message: o.lastError ?? ''));
        continue;
      }
      if (o.state == SyncEngine.synced && (fetchedAt == null || o.doneAt == null || o.doneAt!.isBefore(fetchedAt))) continue;
      final row = outboxRow(o);
      if (row == null) continue;
      final pending = o.state == SyncEngine.pending;
      final uuid = asText(row['client_uuid']);
      switch (o.kind) {
        case WriteKind.leave:
          _add(j, 'leaves', 'leave_uuid', uuid, {
            'from_date': row['from_date'],
            'to_date': row['to_date'] ?? row['from_date'],
            'leave_type': row['leave_type'],
            'half_day': row['half_day'] == true,
            'reason': row['reason'],
            'status': StaffLeaveStatus.applied.code,
          }, pending);
        case WriteKind.leaveCancel:
          _change(j, 'leaves', 'staff_leave_id', 'leave_uuid', row, {'status': StaffLeaveStatus.cancelled.code}, pending);
        case WriteKind.fuel:
          final qty = row['quantity'], rate = row['rate'];
          _add(j, 'fuel', 'fuel_uuid', uuid, {
            ...row,
            'fill_date': row['fill_date'] ?? today,
            'amount': row['amount'] ?? (qty is num && rate is num ? double.parse((qty * rate).toStringAsFixed(2)) : null),
            'is_full_tank': row['is_full_tank'] != false,
            'verify_status': FuelLogVerifyStatus.pending.code,
          }, pending);
        case WriteKind.service:
          final record = row['kind'] == 'RECORD';
          _add(j, 'services', 'service_uuid', uuid, {
            ...row,
            'service_type': row['service_type'] ?? VehicleServiceType.repair.code,
            'service_date': row['service_date'] ?? today,
            'status': record ? VehicleServiceStatus.completed.code : VehicleServiceStatus.reported.code,
            if (record) 'completed_on': row['service_date'],
            'verify_status': VehicleServiceVerifyStatus.pending.code,
            'mine': true,
          }, pending);
        case WriteKind.serviceUpdate:
          _change(j, 'services', 'service_id', 'service_uuid', row, {
            for (final k in ['status', 'expected_ready_date', 'workshop', 'amount', 'bill_no', 'odometer_km', 'next_due_date', 'next_due_km',
                             'downtime_days', 'description'])
              if (row[k] != null) k: row[k],
            if (row['status'] == VehicleServiceStatus.completed.code) 'completed_on': row['completed_on'] ?? today,
            'verify_status': VehicleServiceVerifyStatus.pending.code,
          }, pending);
        case WriteKind.vehicleChange:
          _add(j, 'vehicle_changes', 'change_uuid', uuid, {
            ...row,
            'to_date': row['to_date'] ?? row['from_date'],
            'status': VehicleChangeRequestStatus.requested.code,
          }, pending);
        case WriteKind.vehicleChangeCancel:
          _change(j, 'vehicle_changes', 'change_id', 'change_uuid', row, {'status': VehicleChangeRequestStatus.cancelled.code}, pending);
      }
    }
    return CrewRequests.fromJson(j, problems: problems, fetchedAt: fetchedAt);
  }

  static List<dynamic> _list(Map<String, dynamic> j, String key) => (j[key] as List?) ?? (j[key] = <dynamic>[]);

  /// A record made on this phone: listed first, unless the copy has it already.
  static void _add(Map<String, dynamic> j, String key, String uuidKey, String uuid, Map<String, dynamic> fields, bool pending) {
    final list = _list(j, key);
    if (list.any((x) => x is Map && asText(x[uuidKey]) == uuid)) return;
    list.insert(0, {...fields, uuidKey: uuid, if (pending) '_pending': true}..remove('client_uuid'));
  }

  /// A change to a record, found by its id or by the uuid it was made with.
  static void _change(Map<String, dynamic> j, String key, String idKey, String uuidKey, Map<String, dynamic> row,
      Map<String, dynamic> fields, bool pending) {
    final list = _list(j, key);
    final id = asInt(row[idKey]);
    final uuid = asText(row[uuidKey]);
    final i = list.indexWhere((x) =>
        x is Map && ((id != null && asInt(x[idKey]) == id) || (uuid.isNotEmpty && asText(x[uuidKey]) == uuid)));
    if (i < 0) return;
    list[i] = {...Map<String, dynamic>.from(list[i] as Map), ...fields, if (pending) '_pending': true};
  }
}
