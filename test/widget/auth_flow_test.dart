import 'package:fit_transport_crew/config/routes.dart';
import 'package:fit_transport_crew/core/constants/app_ui.dart';
import 'package:fit_transport_crew/core/services/key_store.dart';
import 'package:fit_transport_crew/core/services/session_store.dart';
import 'package:fit_transport_crew/core/utils/api_error.dart';
import 'package:fit_transport_crew/presentation/providers/auth_controller.dart';
import 'package:fit_transport_crew/presentation/screens/auth/login_screen.dart';
import 'package:fit_transport_crew/presentation/screens/auth/set_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// Signing in, choosing a password, and where the router sends the crew.
void main() {
  setUpAll(() => AppFonts.useGoogleFonts = false);

  group('where the crew member may be', () {
    const signedIn = AuthState(AuthStatus.signedIn);
    test('signed out: only the sign-in pages', () {
      const s = AuthState(AuthStatus.signedOut);
      expect(crewRedirect(s, Routes.trips), Routes.login);
      expect(crewRedirect(s, Routes.login), isNull);
      expect(crewRedirect(s, Routes.otp), isNull);
    });
    test('locked: the PIN page', () => expect(crewRedirect(const AuthState(AuthStatus.locked), Routes.trips), Routes.lock));
    test('signed in: the tabs; the sign-in pages lead to the trips', () {
      expect(crewRedirect(signedIn, Routes.trips), isNull);
      expect(crewRedirect(signedIn, Routes.settings), isNull);
      expect(crewRedirect(signedIn, Routes.login), Routes.trips);
      expect(crewRedirect(signedIn, Routes.lock), Routes.trips);
    });
    test('a password to choose comes first', () {
      final s = AuthState(AuthStatus.signedIn, session: CrewSession.fromLogin(FakeCrewApi.ok(mustSet: true)));
      expect(crewRedirect(s, Routes.trips), Routes.setPassword);
      expect(crewRedirect(s, Routes.setPassword), isNull);
    });
  });

  Future<(FakeCrewApi, ProviderContainer)> openLogin(WidgetTester t) async {
    final api = FakeCrewApi();
    final keys = MemoryKeyStore();
    final db = memoryDb();
    addTearDown(db.close);
    await t.pumpWidget(testApp(const LoginScreen(), testOverrides(api: api, keys: keys, db: db)));
    await t.pumpAndSettle();
    final container = ProviderScope.containerOf(t.element(find.byType(LoginScreen)));
    return (api, container);
  }

  testWidgets('the mobile number and the password are checked here first', (t) async {
    final (api, _) = await openLogin(t);
    await t.enterText(find.byKey(const ValueKey('mobile')), '98765');
    await t.tap(find.byKey(const ValueKey('sign-in')));
    await t.pump();
    expect(find.text('Enter your 10-digit mobile number.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(api.calls, isEmpty);
    await disposeApp(t);
  });

  testWidgets("the server's refusal is shown; then a good password signs in", (t) async {
    final (api, container) = await openLogin(t);
    await t.enterText(find.byKey(const ValueKey('mobile')), '9876500001');
    await t.enterText(find.byKey(const ValueKey('password')), 'wrong');
    await t.tap(find.byKey(const ValueKey('sign-in')));
    await t.pumpAndSettle();
    expect(api.calls, ['login 9876500001']);
    expect(find.text('Wrong mobile number or password.'), findsOneWidget);
    expect(container.read(authControllerProvider).status, AuthStatus.signedOut);

    api.loginReply = FakeCrewApi.ok();
    await t.enterText(find.byKey(const ValueKey('password')), 'right-one');
    await t.tap(find.byKey(const ValueKey('sign-in')));
    await t.pumpAndSettle();
    final a = container.read(authControllerProvider);
    expect(a.status, AuthStatus.signedIn);
    expect(a.session!.name, 'Murugan');
    expect(container.read(authControllerProvider.notifier).lastPassword, 'right-one');
    await disposeApp(t);
  });

  testWidgets('no signal at sign-in', (t) async {
    final keys = MemoryKeyStore();
    final db = memoryDb();
    addTearDown(db.close);
    await t.pumpWidget(testApp(const LoginScreen(), testOverrides(api: _OfflineLoginApi(), keys: keys, db: db)));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('mobile')), '9876500001');
    await t.enterText(find.byKey(const ValueKey('password')), 'x');
    await t.tap(find.byKey(const ValueKey('sign-in')));
    await t.pumpAndSettle();
    expect(find.text('No internet connection. Try again when you have signal.'), findsOneWidget);
    await disposeApp(t);
  });

  testWidgets("after the office's starting password, a new one is chosen without typing the old one again", (t) async {
    final api = FakeCrewApi()..loginReply = FakeCrewApi.ok(mustSet: true);
    final keys = MemoryKeyStore();
    final db = memoryDb();
    addTearDown(db.close);
    await t.pumpWidget(testApp(const SetPasswordScreen(), testOverrides(api: api, keys: keys, db: db)));
    await t.pumpAndSettle();
    final container = ProviderScope.containerOf(t.element(find.byType(SetPasswordScreen)));
    await container.read(authControllerProvider.notifier).signInWithPassword('9876500001', 'office-123');
    await t.pumpAndSettle();
    expect(container.read(authControllerProvider).mustSetPassword, isTrue);

    expect(find.byKey(const ValueKey('current-password')), findsNothing);
    await t.enterText(find.byKey(const ValueKey('new-password')), 'mine12');
    await t.enterText(find.byKey(const ValueKey('again-password')), 'mine13');
    await t.tap(find.byKey(const ValueKey('save-password')));
    await t.pump();
    expect(find.text('The two passwords are not the same.'), findsOneWidget);

    await t.enterText(find.byKey(const ValueKey('again-password')), 'mine12');
    await t.tap(find.byKey(const ValueKey('save-password')));
    await t.pumpAndSettle();
    expect(api.lastSetPassword, {'old': 'office-123', 'new': 'mine12'});
    expect(container.read(authControllerProvider).mustSetPassword, isFalse);
    expect((await SessionStore(keys).load())!.mustSetPassword, isFalse);
    await disposeApp(t);
  });

  testWidgets('a session the server ended signs out and clears the phone', (t) async {
    final api = FakeCrewApi()..refreshError = const ApiError(ApiError.sessionRevoked, 'Please sign in again.');
    final keys = MemoryKeyStore();
    await saveSession(keys);
    final db = memoryDb();
    addTearDown(db.close);
    await t.pumpWidget(testApp(const LoginScreen(), testOverrides(api: api, keys: keys, db: db)));
    await t.pumpAndSettle();
    final container = ProviderScope.containerOf(t.element(find.byType(LoginScreen)));
    expect(container.read(authControllerProvider).status, AuthStatus.signedOut);
    expect(await SessionStore(keys).load(), isNull);
    expect(find.text('You were signed out. Please sign in again.'), findsOneWidget);
    await disposeApp(t);
  });
}

class _OfflineLoginApi extends FakeCrewApi {
  @override
  Future<Map<String, dynamic>> login(String mobile, String password, Map<String, dynamic> device) async => throw offline;
}
