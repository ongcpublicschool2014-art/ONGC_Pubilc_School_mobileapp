import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import '../../data/local/app_database.dart';
import '../utils/api_error.dart';
import '../utils/formatters.dart';

/// Calls a crew function with the session token added (CrewApi.call).
typedef RpcCaller = Future<dynamic> Function(String rpc, Map<String, dynamic> params);

/// Uploads a photo kept on the phone (CrewApi.uploadPhoto); returns its link.
typedef PhotoUploader = Future<String> Function(String token, String kind, String photoId, Uint8List bytes);

enum SyncStop { done, waiting, offline, sessionEnded, noSession }

/// What one [SyncEngine.drain] did.
class SyncReport {
  final int sent, failed;
  final SyncStop stop;
  const SyncReport(this.sent, this.failed, this.stop);
}

/// The outbox engine (docs/DRIVER_APP_DESIGN.md section 5).
///
/// * Every write is local first: [enqueue] stores it with a new UUID v4
///   `p_client_uuid`; the screen shows it at once.
/// * [drain] sends PENDING rows strictly in the order they were made, so a
///   trip's start goes before its attendance and its end.
/// * A transient failure (no signal, server fault) stops the run and tries
///   that row again after 30 s, 1, 2, 4 ... minutes, up to 30; the rows behind
///   it wait (order is kept).
/// * A refusal (a rule, e.g. ODOMETER_BELOW_LAST) marks the row FAILED with
///   the server's message and the run goes on; the user corrects and resends
///   ([retry]) or drops it ([discard]).
/// * SESSION_REVOKED stops everything: the app signs out.
/// * A row that needs photos carries `{"$photo": id}` where a link goes;
///   each photo is uploaded just before its row is sent (once: its link is
///   kept), and its bytes are dropped once the row is sent.
class SyncEngine {
  final AppDatabase db;
  final RpcCaller caller;
  final PhotoUploader? uploader;
  final Future<String?> Function() tokenOf;
  final DateTime Function() _now;
  bool _running = false;

  SyncEngine({required this.db, required this.caller, required this.tokenOf, this.uploader, DateTime Function()? clock})
      : _now = clock ?? DateTime.now;

  static const pending = 'PENDING', failed = 'FAILED', synced = 'SYNCED';

  /// 30 s, 1, 2, 4, 8, 16 minutes, then every 30 minutes.
  static Duration backoff(int attempts) => Duration(seconds: min(30 * pow(2, max(0, attempts - 1)).toInt(), 1800));

  /// Stores a write for the server; returns its client uuid. A call that
  /// takes one row (`p_row`, the trip writes) gets it as the row's
  /// `client_uuid`; any other as `p_client_uuid`.
  Future<String> enqueue({
    required String kind,
    required String rpc,
    required Map<String, dynamic> payload,
    required String label,
    String? clientUuid,
  }) async {
    final id = clientUuid ?? newClientUuid();
    final body = payload['p_row'] is Map
        ? {...payload, 'p_row': {...(payload['p_row'] as Map), 'client_uuid': id}}
        : {...payload, 'p_client_uuid': id};
    await db.into(db.outbox).insert(OutboxCompanion.insert(
          clientUuid: id,
          kind: kind,
          rpc: rpc,
          payload: jsonEncode(body),
          label: label,
          createdAt: _now(),
        ));
    return id;
  }

  /// Sends what waits, in order. [force]: try now even a row that waits for
  /// its next try (the signal came back, "Send now", a new write such as an
  /// SOS), instead of keeping to the back-off.
  Future<SyncReport> drain({bool force = false}) async {
    if (_running) return const SyncReport(0, 0, SyncStop.done);
    _running = true;
    var sent = 0, refused = 0;
    try {
      final token = await tokenOf();
      if (token == null) return SyncReport(sent, refused, SyncStop.noSession);
      while (true) {
        final row = await (db.select(db.outbox)
              ..where((o) => o.state.equals(pending))
              ..orderBy([(o) => OrderingTerm.asc(o.seq)])
              ..limit(1))
            .getSingleOrNull();
        if (row == null) break;
        if (!force && row.nextTryAt != null && row.nextTryAt!.isAfter(_now())) {
          return SyncReport(sent, refused, SyncStop.waiting);
        }
        try {
          final photoIds = <String>{};
          final params = Map<String, dynamic>.from(await _withPhotos(jsonDecode(row.payload), token, photoIds) as Map)
            ..['p_token'] = token;
          final res = await caller(row.rpc, params);
          await db.transaction(() async {
            await (db.update(db.outbox)..where((o) => o.seq.equals(row.seq))).write(OutboxCompanion(
                  state: const Value(synced),
                  doneAt: Value(_now()),
                  result: Value(res == null ? null : jsonEncode(res)),
                  errorCode: const Value(null),
                  lastError: const Value(null),
                ));
            if (photoIds.isNotEmpty) {
              await (db.update(db.photos)..where((p) => p.id.isIn(photoIds))).write(const PhotosCompanion(bytes: Value(null)));
            }
          });
          sent++;
        } on ApiError catch (e) {
          if (e.sessionEnded) return SyncReport(sent, refused, SyncStop.sessionEnded);
          if (e.transient) {
            final attempts = row.attempts + 1;
            await (db.update(db.outbox)..where((o) => o.seq.equals(row.seq))).write(OutboxCompanion(
                  attempts: Value(attempts),
                  nextTryAt: Value(_now().add(backoff(attempts))),
                  errorCode: Value(e.code),
                  lastError: Value(e.message),
                ));
            return SyncReport(sent, refused, SyncStop.offline);
          }
          await (db.update(db.outbox)..where((o) => o.seq.equals(row.seq))).write(OutboxCompanion(
                state: const Value(failed),
                attempts: Value(row.attempts + 1),
                errorCode: Value(e.code),
                lastError: Value(e.message),
              ));
          refused++;
        }
      }
      final weekAgo = _now().subtract(const Duration(days: 7));
      await (db.delete(db.outbox)..where((o) => o.state.equals(synced) & o.doneAt.isSmallerThanValue(weekAgo))).go();
      await (db.delete(db.photos)..where((p) => p.bytes.isNull() & p.uploadedAt.isSmallerThanValue(weekAgo))).go();
      return SyncReport(sent, refused, SyncStop.done);
    } finally {
      _running = false;
    }
  }

  /// The payload with each `{"$photo": id}` swapped for the photo's link,
  /// uploading the photo first when it has none yet. Throws [ApiError] (the
  /// row then waits or is refused like any other).
  Future<Object?> _withPhotos(Object? v, String token, Set<String> used) async {
    if (v is List) return [for (final x in v) await _withPhotos(x, token, used)];
    if (v is! Map) return v;
    final id = v[r'$photo'];
    if (id is String && v.length == 1) {
      used.add(id);
      return _photoUrl(id, token);
    }
    return {for (final e in v.entries) '${e.key}': await _withPhotos(e.value, token, used)};
  }

  Future<String> _photoUrl(String id, String token) async {
    final p = await (db.select(db.photos)..where((x) => x.id.equals(id))).getSingleOrNull();
    if (p?.url != null) return p!.url!;
    if (p == null || p.bytes == null) throw const ApiError('PHOTO_MISSING', 'The photo is no longer on this phone. Take it again.');
    if (uploader == null) throw const ApiError('PHOTO_MISSING', 'Photos cannot be sent from here.', transient: true);
    final url = await uploader!(token, p.kind, id, p.bytes!);
    await (db.update(db.photos)..where((x) => x.id.equals(id))).write(PhotosCompanion(url: Value(url), uploadedAt: Value(_now())));
    return url;
  }

  /// Writes not yet accepted by the server (waiting or refused).
  Stream<int> watchWaiting() {
    final c = db.outbox.seq.count();
    return (db.selectOnly(db.outbox)
          ..addColumns([c])
          ..where(db.outbox.state.isIn([pending, failed])))
        .map((r) => r.read(c) ?? 0)
        .watchSingle();
  }

  /// A write by its client uuid (null once removed).
  Future<OutboxData?> byUuid(String clientUuid) =>
      (db.select(db.outbox)..where((o) => o.clientUuid.equals(clientUuid))).getSingleOrNull();

  /// The outbox, newest first (the waiting-items screen).
  Stream<List<OutboxData>> watchAll() =>
      (db.select(db.outbox)..orderBy([(o) => OrderingTerm.desc(o.seq)])).watch();

  /// Sends a refused or waiting row again on the next run.
  Future<void> retry(int seq) => (db.update(db.outbox)..where((o) => o.seq.equals(seq))).write(const OutboxCompanion(
        state: Value(pending),
        nextTryAt: Value(null),
        errorCode: Value(null),
        lastError: Value(null),
      ));

  /// Drops a write (and the photos it was to send).
  Future<void> discard(int seq) => db.transaction(() async {
        final row = await (db.select(db.outbox)..where((o) => o.seq.equals(seq))).getSingleOrNull();
        if (row == null) return;
        final ids = <String>{};
        void walk(Object? v) {
          if (v is List) v.forEach(walk);
          if (v is Map) {
            if (v[r'$photo'] is String) ids.add(v[r'$photo'] as String);
            v.values.forEach(walk);
          }
        }
        try {
          walk(jsonDecode(row.payload));
        } catch (_) {}
        if (ids.isNotEmpty) await (db.delete(db.photos)..where((p) => p.id.isIn(ids))).go();
        await (db.delete(db.outbox)..where((o) => o.seq.equals(seq))).go();
      });
}
