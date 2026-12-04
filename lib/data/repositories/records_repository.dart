import 'dart:convert';

import '../../core/services/crew_api.dart';
import '../../core/utils/api_error.dart';
import '../local/app_database.dart';
import '../models/records.dart';

/// The phone's copy of the crew member's requests (tr_crew_requests) and of
/// each month's records (tr_crew_history), in the key-value table: what was
/// last fetched shows with no signal.
class RecordsRepository {
  final AppDatabase db;
  final CrewApi api;
  RecordsRepository(this.db, this.api);

  static const _key = 'requests', _atKey = 'requests_at';
  static String _historyKey(String month) => 'history-$month';

  Future<({Map<String, dynamic> json, DateTime? fetchedAt})> cached() async {
    final raw = await db.getValue(_key);
    final at = await db.getValue(_atKey);
    Map<String, dynamic> json = const {};
    try {
      if (raw != null) json = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {}
    return (json: json, fetchedAt: at == null ? null : DateTime.tryParse(at));
  }

  /// Throws [ApiError]; the caller falls back to [cached].
  Future<({Map<String, dynamic> json, DateTime? fetchedAt})> refresh(String token) async {
    final json = await api.requests(token);
    final now = DateTime.now();
    await db.setValue(_key, jsonEncode(json));
    await db.setValue(_atKey, now.toIso8601String());
    return (json: json, fetchedAt: now);
  }

  /// A month's records: from the server when there is signal (kept for next
  /// time), else the copy kept before. [offline] says which.
  Future<({CrewHistory? history, bool offline})> history(String token, String month) async {
    try {
      final json = await api.history(token, month);
      await db.setValue(_historyKey(month), jsonEncode(json));
      return (history: CrewHistory.fromJson(json), offline: false);
    } on ApiError catch (e) {
      if (e.sessionEnded) rethrow;
      final raw = await db.getValue(_historyKey(month));
      if (raw == null) return (history: null, offline: true);
      return (history: CrewHistory.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map)), offline: true);
    }
  }
}
