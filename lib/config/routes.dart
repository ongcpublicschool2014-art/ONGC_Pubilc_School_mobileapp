import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/enums/transport_enums.g.dart';
import '../presentation/providers/auth_controller.dart';
import '../presentation/screens/auth/lock_screen.dart';
import '../presentation/screens/auth/login_screen.dart';
import '../presentation/screens/auth/otp_screen.dart';
import '../presentation/screens/auth/set_password_screen.dart';
import '../presentation/screens/home/home_screen.dart';
import '../presentation/screens/records/fuel_screen.dart';
import '../presentation/screens/records/history_screen.dart';
import '../presentation/screens/records/leave_screen.dart';
import '../presentation/screens/records/records_screen.dart';
import '../presentation/screens/records/service_screen.dart';
import '../presentation/screens/records/vehicle_change_screen.dart';
import '../presentation/screens/settings/pin_setup_screen.dart';
import '../presentation/screens/settings/settings_screen.dart';
import '../presentation/screens/settings/waiting_screen.dart';
import '../presentation/screens/splash/splash_screen.dart';
import '../presentation/screens/trip/checklist_screen.dart';
import '../presentation/screens/trip/end_screen.dart';
import '../presentation/screens/trip/expense_screen.dart';
import '../presentation/screens/trip/extra_rider_screen.dart';
import '../presentation/screens/trip/roster_screen.dart';
import '../presentation/screens/trip/start_screen.dart';
import '../presentation/screens/trip/status_screen.dart';
import '../presentation/screens/trip/trip_screen.dart';
import '../presentation/widgets/main_scaffold.dart';

class Routes {
  Routes._();
  static const splash = '/';
  static const login = '/login';
  static const otp = '/login/otp';
  static const setPassword = '/set-password';
  static const lock = '/lock';
  static const trips = '/trips';
  static String trip(int id) => '/trips/$id';
  static String tripChecklist(int id) => '/trips/$id/checklist';
  static String tripStart(int id) => '/trips/$id/start';
  static String tripEnd(int id) => '/trips/$id/end';
  static String tripExpense(int id) => '/trips/$id/expense';
  static String tripRoster(int id) => '/trips/$id/roster';
  static String tripExtraRider(int id) => '/trips/$id/roster/extra';

  /// Cancel ([TripStatus.cancelled]) or stop ([TripStatus.aborted]) the trip.
  static String tripStatus(int id, TripStatus to) => '/trips/$id/status?to=${to.code}';
  // the crew member's own records (transport_37)
  static const records = '/records';
  static const leave = '/records/leave';
  static const leaveNew = '/records/leave/new';
  static const fuel = '/records/fuel';
  static const fuelNew = '/records/fuel/new';
  static const service = '/records/service';
  static String serviceNew({required bool record}) => '/records/service/new?kind=${record ? 'record' : 'report'}';
  static const vehicleChange = '/records/vehicle-change';
  static const vehicleChangeNew = '/records/vehicle-change/new';
  static const month = '/records/month';
  static const settings = '/settings';
  static const waiting = '/settings/waiting';
  static const pin = '/settings/pin';
  static const changePassword = '/settings/password';
}

/// Where the crew member may be, from who is signed in (as the parent app's
/// redirect): signed out -> sign-in; locked -> PIN; a password to choose ->
/// that screen; otherwise the trips and settings tabs.
String? crewRedirect(AuthState a, String location) {
  final authPage = location == Routes.login || location == Routes.otp;
  switch (a.status) {
    case AuthStatus.unknown:
      return location == Routes.splash ? null : Routes.splash;
    case AuthStatus.signedOut:
      return authPage ? null : Routes.login;
    case AuthStatus.locked:
      return location == Routes.lock ? null : Routes.lock;
    case AuthStatus.signedIn:
      if (a.mustSetPassword) return location == Routes.setPassword ? null : Routes.setPassword;
      if (authPage || location == Routes.splash || location == Routes.lock || location == Routes.setPassword) {
        return Routes.trips;
      }
      return null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);
  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) => crewRedirect(ref.read(authControllerProvider), state.matchedLocation),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: Routes.otp, builder: (_, s) => OtpScreen(mobile: s.uri.queryParameters['mobile'] ?? '')),
      GoRoute(path: Routes.setPassword, builder: (_, _) => const SetPasswordScreen()),
      GoRoute(path: Routes.lock, builder: (_, _) => const LockScreen()),
      ShellRoute(
        builder: (context, state, child) => MainScaffold(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: Routes.trips,
            builder: (_, _) => const HomeScreen(),
            routes: [tripRoute],
          ),
          GoRoute(
            path: Routes.records,
            builder: (_, _) => const RecordsScreen(),
            routes: recordRoutes,
          ),
          GoRoute(
            path: Routes.settings,
            builder: (_, _) => const SettingsScreen(),
            routes: [
              GoRoute(path: 'waiting', builder: (_, _) => const WaitingScreen()),
              GoRoute(path: 'pin', builder: (_, _) => const PinSetupScreen()),
              GoRoute(path: 'password', builder: (_, _) => const SetPasswordScreen(fromSettings: true)),
            ],
          ),
        ],
      ),
    ],
  );
});

/// A trip (/trips/:id) and its steps: the pre-trip checklist, start, end,
/// cancel or stop, expense, and its riders (the roster, adding a rider).
final tripRoute = GoRoute(
  path: ':id',
  builder: (_, s) => TripScreen(tripId: _id(s)),
  routes: [
    GoRoute(path: 'checklist', builder: (_, s) => ChecklistScreen(tripId: _id(s))),
    GoRoute(path: 'start', builder: (_, s) => StartScreen(tripId: _id(s))),
    GoRoute(path: 'end', builder: (_, s) => EndScreen(tripId: _id(s))),
    GoRoute(path: 'expense', builder: (_, s) => ExpenseScreen(tripId: _id(s))),
    GoRoute(
      path: 'roster',
      builder: (_, s) => RosterScreen(tripId: _id(s)),
      routes: [GoRoute(path: 'extra', builder: (_, s) => ExtraRiderScreen(tripId: _id(s)))],
    ),
    GoRoute(
      path: 'status',
      builder: (_, s) => StatusScreen(
        tripId: _id(s),
        to: TripStatus.fromCode(s.uri.queryParameters['to']) == TripStatus.aborted ? TripStatus.aborted : TripStatus.cancelled,
      ),
    ),
  ],
);

int _id(GoRouterState s) => int.tryParse(s.pathParameters['id'] ?? '') ?? 0;

/// "My work" (/records) and its screens: leave, fuel, service, alternate
/// vehicle, the month.
final recordRoutes = <RouteBase>[
  GoRoute(path: 'leave', builder: (_, _) => const LeaveScreen(), routes: [GoRoute(path: 'new', builder: (_, _) => const LeaveFormScreen())]),
  GoRoute(path: 'fuel', builder: (_, _) => const FuelScreen(), routes: [GoRoute(path: 'new', builder: (_, _) => const FuelFormScreen())]),
  GoRoute(
    path: 'service',
    builder: (_, _) => const ServiceScreen(),
    routes: [GoRoute(path: 'new', builder: (_, s) => ServiceFormScreen(record: s.uri.queryParameters['kind'] == 'record'))],
  ),
  GoRoute(
    path: 'vehicle-change',
    builder: (_, _) => const VehicleChangeScreen(),
    routes: [GoRoute(path: 'new', builder: (_, _) => const VehicleChangeFormScreen())],
  ),
  GoRoute(path: 'month', builder: (_, _) => const HistoryScreen()),
];
