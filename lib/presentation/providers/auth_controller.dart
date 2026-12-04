import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/session_store.dart';
import '../../core/utils/api_error.dart';
import 'core_providers.dart';

enum AuthStatus { unknown, signedOut, locked, signedIn }

class AuthState {
  final AuthStatus status;
  final CrewSession? session;

  /// Shown once on the sign-in screen after the server ended the session.
  final String? notice;

  const AuthState(this.status, {this.session, this.notice});

  bool get mustSetPassword => session?.mustSetPassword == true;
}

/// The result of a sign-in attempt: null when signed in, else the server's
/// status (INVALID_LOGIN, NO_PASSWORD, LOCKED, ...) and message to show.
typedef SignInProblem = ({String status, String message})?;

/// Who is signed in, on this phone (docs/DRIVER_APP_DESIGN.md decision 2).
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(_restore);
    return const AuthState(AuthStatus.unknown);
  }

  SessionStore get _store => ref.read(sessionStoreProvider);

  Future<void> _restore() async {
    final s = await _store.load();
    if (s == null) {
      state = const AuthState(AuthStatus.signedOut);
      return;
    }
    final locked = await ref.read(appLockProvider).enabled;
    state = AuthState(locked ? AuthStatus.locked : AuthStatus.signedIn, session: s);
    _refreshQuietly(s);
  }

  /// Keeps the session going (30 more days) and the profile current; an
  /// ended session signs out. No signal: nothing changes.
  Future<void> _refreshQuietly(CrewSession s) async {
    try {
      final r = await ref.read(crewApiProvider).refresh(s.token);
      final now = state.session;
      if (now == null || now.token != s.token) return;
      final me = Map<String, dynamic>.from(r['me'] as Map? ?? now.me);
      final updated = now.copyWith(
        expiresAt: DateTime.tryParse('${r['expires_at']}') ?? now.expiresAt,
        me: me,
        mustSetPassword: now.mustSetPassword || me['must_change'] == true,
      );
      await _store.save(updated);
      state = AuthState(state.status, session: updated);
    } on ApiError catch (e) {
      if (e.sessionEnded) await sessionEnded();
    }
  }

  /// The profile again (the school's rules and checklist may have changed
  /// at the office); quiet with no signal.
  Future<void> refreshProfile() async {
    final s = state.session;
    if (s != null) await _refreshQuietly(s);
  }

  Future<SignInProblem> _finish(Map<String, dynamic> r) async {
    if (r['status'] != 'OK') {
      return (status: '${r['status']}', message: '${r['message'] ?? ''}');
    }
    final s = CrewSession.fromLogin(r);
    await _store.save(s);
    state = AuthState(AuthStatus.signedIn, session: s);
    return null;
  }

  /// The password just used to sign in, in memory only: when the office's
  /// starting password must be changed, the new-password screen sends it as
  /// the current one instead of asking for it again.
  String? lastPassword;

  Future<SignInProblem> signInWithPassword(String mobile, String password) async {
    final device = await ref.read(deviceDescriberProvider)();
    final problem = await _finish(await ref.read(crewApiProvider).login(mobile, password, device));
    if (problem == null) lastPassword = password;
    return problem;
  }

  /// {status: SENT | NOT_FOUND | WAIT | LIMIT | NOT_SET | FAILED | ERROR, wait_seconds?}
  Future<Map<String, dynamic>> requestOtp(String mobile) => ref.read(crewApiProvider).requestOtp(mobile);

  Future<SignInProblem> signInWithOtp(String mobile, String otp) async {
    final device = await ref.read(deviceDescriberProvider)();
    return _finish(await ref.read(crewApiProvider).loginOtp(mobile, otp, device));
  }

  /// Sets the crew member's own password; throws [ApiError] when refused.
  Future<void> setPassword({String? oldPassword, required String newPassword}) async {
    final s = state.session!;
    await ref.read(crewApiProvider).setPassword(s.token, oldPassword ?? lastPassword, newPassword);
    lastPassword = null;
    final updated = s.copyWith(mustSetPassword: false, me: {...s.me, 'must_change': false, 'has_password': true});
    await _store.save(updated);
    state = AuthState(AuthStatus.signedIn, session: updated);
  }

  void unlock() {
    if (state.session != null) state = AuthState(AuthStatus.signedIn, session: state.session);
  }

  Future<void> lock() async {
    if (state.status == AuthStatus.signedIn && await ref.read(appLockProvider).enabled) {
      state = AuthState(AuthStatus.locked, session: state.session);
    }
  }

  /// Signs out here and on the server, and clears everything the phone kept
  /// of the crew member (trips, waiting items). The app lock and the phone's
  /// id stay: they belong to the phone.
  Future<void> signOut({String? notice, bool tellServer = true}) async {
    final s = state.session;
    if (s != null && tellServer) {
      try {
        await ref.read(crewApiProvider).logout(s.token);
      } catch (_) {}
    }
    lastPassword = null;
    await _store.clear();
    await ref.read(databaseProvider).clearAll();
    state = AuthState(AuthStatus.signedOut, notice: notice);
  }

  /// The server ended the session (signed out elsewhere, phone removed,
  /// password changed, staff relieved).
  Future<void> sessionEnded() => signOut(notice: ApiError.sessionRevoked, tellServer: false);
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);
