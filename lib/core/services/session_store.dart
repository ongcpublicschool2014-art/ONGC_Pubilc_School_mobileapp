import 'dart:convert';

import '../utils/formatters.dart';
import 'key_store.dart';

/// A signed-in crew member as the phone keeps it (tr_crew_login /
/// tr_crew_login_otp): the 30-day token, how they signed in, whether they
/// must choose a password now, and `me` (tr_crew_me).
class CrewSession {
  final String token;
  final DateTime expiresAt;
  final String via; // PASSWORD or OTP
  final bool mustSetPassword;
  final Map<String, dynamic> me;

  const CrewSession({required this.token, required this.expiresAt, required this.via, required this.mustSetPassword, required this.me});

  int? get staffId => asInt(me['staff_id']);
  String get name => asText(me['full_name']);
  String get schoolName => asText((me['school'] as Map?)?['name']);

  CrewSession copyWith({DateTime? expiresAt, bool? mustSetPassword, Map<String, dynamic>? me}) => CrewSession(
        token: token,
        expiresAt: expiresAt ?? this.expiresAt,
        via: via,
        mustSetPassword: mustSetPassword ?? this.mustSetPassword,
        me: me ?? this.me,
      );

  /// From a sign-in answer with status OK.
  factory CrewSession.fromLogin(Map<String, dynamic> r) {
    final me = Map<String, dynamic>.from(r['me'] as Map? ?? const {});
    return CrewSession(
      token: r['token'] as String,
      expiresAt: parseTime(r['expires_at']) ?? DateTime.now().add(const Duration(days: 30)),
      via: asText(r['via']).isEmpty ? 'PASSWORD' : asText(r['via']),
      mustSetPassword: r['must_set_password'] == true || me['must_change'] == true,
      me: me,
    );
  }

  Map<String, dynamic> toJson() =>
      {'token': token, 'expires_at': expiresAt.toIso8601String(), 'via': via, 'must_set_password': mustSetPassword, 'me': me};

  factory CrewSession.fromJson(Map<String, dynamic> j) => CrewSession(
        token: j['token'] as String,
        expiresAt: DateTime.parse(j['expires_at'] as String),
        via: j['via'] as String? ?? 'PASSWORD',
        mustSetPassword: j['must_set_password'] == true,
        me: Map<String, dynamic>.from(j['me'] as Map? ?? const {}),
      );
}

class SessionStore {
  final KeyStore keys;
  SessionStore(this.keys);

  static const _key = 'crew_session';

  Future<CrewSession?> load() async {
    final raw = await keys.read(_key);
    if (raw == null) return null;
    try {
      final s = CrewSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      return s.expiresAt.isAfter(DateTime.now()) ? s : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(CrewSession s) => keys.write(_key, jsonEncode(s.toJson()));

  Future<void> clear() => keys.write(_key, null);
}
