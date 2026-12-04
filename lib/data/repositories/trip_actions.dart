import '../../core/enums/transport_enums.g.dart';
import '../../core/services/location_service.dart';
import '../../core/services/sync_engine.dart';
import '../../core/utils/formatters.dart';
import '../models/checklist.dart';
import '../models/rider.dart';
import '../models/trip.dart';
import 'trip_overlay.dart';

/// The driver's trip as writes: each one goes to the outbox at once (the
/// screen shows it straight away, with or without signal) and to the server
/// in order (transport_35's tr_crew_* functions). [label] is what the
/// waiting list shows. Each returns the write's client uuid.
class TripActions {
  final SyncEngine engine;
  final DateTime Function() _now;
  TripActions(this.engine, {DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  Map<String, dynamic> _row(Trip t, {GeoPoint? at}) => {
        'trip_id': t.tripId,
        'trip_date': t.isoDay,
        'client_at': _now().toUtc().toIso8601String(),
        if (at != null) 'latitude': at.lat,
        if (at != null) 'longitude': at.lng,
      };

  Future<String> _put(String kind, Map<String, dynamic> row, String label) =>
      engine.enqueue(kind: kind, rpc: WriteKind.rpc[kind]!, payload: {'p_row': row}, label: label);

  static Map<String, String> _photo(String id) => {r'$photo': id};

  Future<String> checkIn(Trip t, {required String label}) => _put(WriteKind.checkIn, _row(t), label);

  Future<String> saveChecklist(Trip t, ChecklistItemPhase phase, Iterable<ChecklistAnswer> answers, {required String label}) =>
      _put(WriteKind.checklist, {..._row(t), 'phase': phase.code, 'items': [for (final a in answers) a.toPayload()]}, label);

  Future<String> start(Trip t, {required double km, String? photoId, GeoPoint? at, required String label}) => _put(
        WriteKind.start,
        {..._row(t, at: at), 'start_odometer_km': km, if (photoId != null) 'start_odometer_photo_url': _photo(photoId)},
        label,
      );

  /// Cancel (not started) or stop (running): [to] is cancelled or aborted.
  Future<String> changeStatus(Trip t,
          {required TripStatus to, required TripStatusReasonCode reason, required String remarks, GeoPoint? at, required String label}) =>
      _put(WriteKind.status, {..._row(t, at: at), 'status': to.code, 'status_reason_code': reason.code, 'remarks': remarks.trim()}, label);

  Future<String> end(Trip t,
          {required double km, String? photoId, required Iterable<ChecklistAnswer> post, GeoPoint? at, required String label}) =>
      _put(
        WriteKind.end,
        {
          ..._row(t, at: at),
          'end_odometer_km': km,
          if (photoId != null) 'end_odometer_photo_url': _photo(photoId),
          'checklist': [for (final a in post) a.toPayload()],
        },
        label,
      );

  /// An expense of a trip (its vehicle and day).
  Future<String> addExpense(Trip t,
          {required TripExpenseType type,
          required double amount,
          TripExpensePaymentMode? mode,
          String billNo = '',
          String remarks = '',
          String? photoId,
          GeoPoint? at,
          required String label}) =>
      _put(
        WriteKind.expense,
        {
          ..._row(t, at: at),
          'expense_date': t.isoDay,
          'expense_type': type.code,
          'amount': amount,
          if (mode != null) 'payment_mode': mode.code,
          if (billNo.trim().isNotEmpty) 'bill_no': billNo.trim(),
          if (remarks.trim().isNotEmpty) 'remarks': remarks.trim(),
          if (photoId != null) 'bill_photo_url': _photo(photoId),
        },
        label,
      );

  /// SOS, breakdown, accident or another event on the trip.
  Future<String> raiseEvent(Trip t, TripEventType type, {String remarks = '', String? photoId, GeoPoint? at, required String label}) => _put(
        WriteKind.event,
        {
          ..._row(t, at: at),
          'event_type': type.code,
          if (remarks.trim().isNotEmpty) 'remarks': remarks.trim(),
          if (photoId != null) 'photo_url': _photo(photoId),
        },
        label,
      );

  /// Attendance marks, saved together (one tap, or "all boarded at school").
  Future<String> mark(Trip t, Iterable<RiderMark> marks, {required String label}) {
    final at = _now().toUtc().toIso8601String();
    return _put(WriteKind.attendance, {..._row(t), 'marks': [for (final m in marks) m.payload(at)]}, label);
  }

  /// "Arrived" at a stop.
  Future<String> arrive(Trip t, TripStop stop, {GeoPoint? at, required String label}) =>
      _put(WriteKind.stopArrive, {..._row(t, at: at), 'stop_id': stop.stopId}, label);

  /// A rider who is not on the trip's list. The write's uuid names them until
  /// the server gives their place, so [boardNow] can mark them at once.
  Future<String> addRider(Trip t,
      {required TripStudentRiderType type,
      required RiderCandidate who,
      required int stopId,
      required TripStudentExtraReason reason,
      String remarks = '',
      bool boardNow = false,
      required String label,
      required String boardLabel}) async {
    final id = newClientUuid();
    await engine.enqueue(
      kind: WriteKind.extraRider,
      rpc: WriteKind.rpc[WriteKind.extraRider]!,
      clientUuid: id,
      label: label,
      payload: {
        'p_row': {
          ..._row(t),
          'rider_type': type.code,
          'student_id': who.studentId,
          'stop_id': stopId,
          'extra_reason': reason.code,
          if (remarks.trim().isNotEmpty) 'extra_remarks': remarks.trim(),
          // for the phone's own list until the server answers (the server ignores them)
          'name': who.name,
          'adm_no': who.admNo,
          'class': who.className,
          'enrollment_id': ?who.enrollmentId,
        },
      },
    );
    if (boardNow) {
      await mark(t, [RiderMark(Rider(kind: RiderKind.student, riderUuid: id, name: who.name), TripStudentStatus.boarded)], label: boardLabel);
    }
    return id;
  }

  /// "Trip R5-P · 07:05": the trip in a waiting-list label.
  static String tripName(Trip t) => '${t.scheduleCode} · ${fmtTime(t.plannedStart)}';
}
