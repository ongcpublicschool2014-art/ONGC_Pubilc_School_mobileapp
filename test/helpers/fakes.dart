import 'dart:async';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:fit_transport_crew/config/routes.dart';
import 'package:fit_transport_crew/core/services/crew_api.dart';
import 'package:fit_transport_crew/core/services/gps_service.dart';
import 'package:fit_transport_crew/core/services/key_store.dart';
import 'package:fit_transport_crew/core/services/location_service.dart';
import 'package:fit_transport_crew/core/services/session_store.dart';
import 'package:fit_transport_crew/core/services/update_service.dart';
import 'package:fit_transport_crew/core/utils/api_error.dart';
import 'package:fit_transport_crew/data/local/app_database.dart';
import 'package:fit_transport_crew/l10n/app_localizations.dart';
import 'package:fit_transport_crew/presentation/providers/core_providers.dart';
import 'package:fit_transport_crew/presentation/providers/notice_providers.dart';
import 'package:fit_transport_crew/presentation/providers/tracking_providers.dart';
import 'package:fit_transport_crew/presentation/widgets/update_dialog.dart';
import 'package:fit_transport_crew/presentation/screens/home/home_screen.dart';
import 'package:fit_transport_crew/presentation/screens/records/records_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

AppDatabase memoryDb() => AppDatabase(NativeDatabase.memory());

const sampleMe = {
  'staff_id': 7, 'full_name': 'Murugan', 'staff_code': 'DRV-07', 'staff_type': 'DRIVER', 'mobile': '9876500001',
  'school': {'ins_id': 1, 'name': 'ONGC Public School'}, 'today': '2026-12-01', 'must_change': false, 'has_password': true,
  'settings': {
    'require_odometer_photo': true, 'max_trip_km': 150, 'odometer_tolerance_km': 5, 'trip_start_early_min': 30,
    'require_pre_trip_checklist': true, 'require_child_check_on_close': true, 'transport_incharge_mobile': '9876543210',
  },
  'checklist_items': [
    {'item_id': 1, 'phase': 'PRE_TRIP', 'item_code': 'BRAKES', 'item_text': 'Brakes work', 'applies_to': 'ANY', 'for_role': 'DRIVER', 'is_mandatory': true, 'needs_photo': false, 'sort_order': 10},
    {'item_id': 2, 'phase': 'PRE_TRIP', 'item_code': 'CLEAN', 'item_text': 'The bus is clean inside', 'applies_to': 'ANY', 'for_role': 'DRIVER', 'is_mandatory': false, 'needs_photo': false, 'sort_order': 20},
    {'item_id': 3, 'phase': 'PRE_TRIP', 'item_code': 'DROP_LIST', 'item_text': 'Drop list in hand', 'applies_to': 'DROP', 'for_role': 'DRIVER', 'is_mandatory': true, 'needs_photo': false, 'sort_order': 30},
    {'item_id': 9, 'phase': 'POST_TRIP', 'item_code': 'NO_CHILD_LEFT', 'item_text': 'No child is left in the bus', 'applies_to': 'ANY', 'for_role': 'ANY', 'is_mandatory': true, 'needs_photo': false, 'sort_order': 10},
  ],
};

Map<String, dynamic> sampleTrip({int id = 41, String direction = 'PICKUP', String status = 'SCHEDULED', String start = '2026-12-01T07:00:00+05:30'}) => {
      'trip_id': id, 'trip_date': '2026-12-01', 'direction': direction, 'status': status,
      'planned_start_at': start, 'planned_end_at': '2026-12-01T07:40:00+05:30',
      'schedule_code': 'R5-P', 'schedule_name': 'North Line Morning', 'route_code': 'R5', 'route_name': 'North Line',
      'vehicle_id': 3, 'vehicle_code': 'BUS-07', 'registration_no': 'TN01AB1234', 'capacity': 40, 'has_gps': true, 'vehicle_odometer_km': 1000,
      'my_roles': ['DRIVER'], 'students_expected': 23, 'students_total': 25, 'boarded': 0, 'staff_expected': 2,
      'crew': [
        {'staff_id': 7, 'full_name': 'Murugan', 'duty_role': 'DRIVER', 'is_substitute': false, 'mobile': '9876500001'},
        {'staff_id': 9, 'full_name': 'Selvi', 'duty_role': 'ATTENDER', 'is_substitute': false, 'mobile': '9876500002'},
      ],
      'stops': [
        {'stop_id': 2, 'visit_seq': 2, 'stop_name': 'Temple Street', 'planned_at': '2026-12-01T07:20:00+05:30', 'expected_students': 8, 'status': 'PENDING'},
        {'stop_id': 1, 'visit_seq': 1, 'stop_name': 'Bus Depot', 'landmark': 'Near the market', 'planned_at': '2026-12-01T07:05:00+05:30', 'expected_students': 15, 'status': 'PENDING'},
      ],
    };

/// [sampleTrip] with its riders (transport_36), for an attender: Anu and
/// Bala at the depot (stop 1), Chitra at Temple Street (stop 2, absent as
/// her parents told the school), and Mr Ravi, a teacher, at Temple Street.
Map<String, dynamic> rosterTrip({String direction = 'DROP', String status = 'SCHEDULED', List<String> roles = const ['ATTENDER']}) => {
      ...sampleTrip(direction: direction, status: status),
      'my_roles': roles,
      if (status == 'IN_PROGRESS') ...{'actual_start_at': '2026-12-01T06:40:00+05:30', 'start_odometer_km': 1002},
      'students': <Map<String, dynamic>>[
        {'trip_student_id': 101, 'enrollment_id': 11, 'student_id': 501, 'name': 'Anu', 'adm_no': 'A101', 'class': 'II B', 'stop_id': 1, 'status': 'EXPECTED', 'rider_type': 'ENROLLED'},
        {'trip_student_id': 102, 'enrollment_id': 12, 'student_id': 502, 'name': 'Bala', 'adm_no': 'A102', 'class': 'III A', 'stop_id': 1, 'status': 'EXPECTED', 'rider_type': 'ENROLLED'},
        {'trip_student_id': 103, 'enrollment_id': 13, 'student_id': 503, 'name': 'Chitra', 'adm_no': 'A103', 'class': 'I A', 'stop_id': 2, 'status': 'ABSENT', 'rider_type': 'ENROLLED', 'told_before': true},
      ],
      'staff_riders': <Map<String, dynamic>>[
        {'enrollment_id': 5, 'staf_id': 77, 'name': 'Mr Ravi', 'emp_code': 'T-77', 'designation': 'Teacher', 'stop_id': 2, 'status': 'EXPECTED'},
      ],
    };

/// What tr_crew_requests answers for the sample driver (transport_37): an
/// approved leave, a fuel fill waiting for the office's check, a problem
/// reported on BUS-07, a vehicle change asked; their two buses and the
/// trips of BUS-07.
Map<String, dynamic> sampleRequests() => {
      'today': '2026-12-01',
      'leaves': <Map<String, dynamic>>[
        {'staff_leave_id': 70, 'from_date': '2026-11-20', 'to_date': '2026-11-21', 'leave_type': 'SICK', 'half_day': false,
         'reason': 'Fever', 'status': 'APPROVED', 'decision_remarks': 'Get well'},
      ],
      'fuel': <Map<String, dynamic>>[
        {'fuel_log_id': 80, 'vehicle_id': 3, 'vehicle_code': 'BUS-07', 'fill_date': '2026-11-30', 'quantity': 40, 'rate': 92.5,
         'amount': 3700, 'payment_mode': 'UPI', 'is_full_tank': true, 'verify_status': 'PENDING'},
      ],
      'services': <Map<String, dynamic>>[
        {'service_id': 90, 'vehicle_id': 3, 'vehicle_code': 'BUS-07', 'service_type': 'TYRE', 'service_date': '2026-11-29',
         'status': 'REPORTED', 'description': 'Front tyre worn', 'verify_status': 'PENDING', 'mine': true},
      ],
      'vehicle_changes': <Map<String, dynamic>>[
        {'change_id': 60, 'original_vehicle_id': 3, 'original_vehicle_code': 'BUS-07', 'from_date': '2026-12-03', 'to_date': '2026-12-04',
         'reason_code': 'SERVICE', 'status': 'REQUESTED'},
      ],
      'vehicles': <Map<String, dynamic>>[
        {'vehicle_id': 3, 'vehicle_code': 'BUS-07', 'registration_no': 'TN01AB1234', 'status': 'ACTIVE', 'odometer_km': 1000, 'mine': true},
        {'vehicle_id': 4, 'vehicle_code': 'BUS-09', 'registration_no': 'TN01AB9999', 'status': 'ACTIVE', 'odometer_km': 5000, 'mine': false},
      ],
      'schedules': <Map<String, dynamic>>[
        {'schedule_id': 21, 'schedule_code': 'R5-P', 'schedule_name': 'North Line Morning', 'direction': 'PICKUP', 'planned_start': '07:00', 'vehicle_id': 3},
        {'schedule_id': 22, 'schedule_code': 'R5-D', 'schedule_name': 'North Line Evening', 'direction': 'DROP', 'planned_start': '15:00', 'vehicle_id': 3},
      ],
    };

/// What tr_crew_history answers for November 2026.
Map<String, dynamic> sampleHistory() => {
      'month': '2026-11',
      'trips': [
        {'trip_id': 1, 'trip_date': '2026-11-28', 'schedule_code': 'R5-P', 'direction': 'PICKUP', 'status': 'COMPLETED',
         'vehicle_code': 'BUS-07', 'roles': ['DRIVER'], 'running_km': 34.5},
        {'trip_id': 2, 'trip_date': '2026-11-27', 'schedule_code': 'R5-D', 'direction': 'DROP', 'status': 'CANCELLED',
         'vehicle_code': 'BUS-07', 'roles': ['DRIVER']},
      ],
      'trips_done': 1,
      'km': 34.5,
      'km_months': [
        {'month': '2026-11', 'km': 34.5, 'trips': 1},
        {'month': '2026-10', 'km': 702, 'trips': 21},
      ],
      'expenses': [
        {'approval_status': 'APPROVED', 'count': 2, 'amount': 150},
      ],
      'documents': [
        {'doc_type': 'PSV_BADGE', 'doc_no': 'PSV-7', 'expiry_date': '2026-12-21', 'days_left': 20},
        {'doc_type': 'DRIVING_LICENCE', 'doc_no': 'TN01 2019', 'expiry_date': '2026-11-25', 'days_left': -6},
      ],
    };

/// A server that answers what each test sets, and records every call.
class FakeCrewApi implements CrewApi {
  final calls = <String>[];
  Map<String, dynamic> loginReply = {'status': 'INVALID_LOGIN', 'message': 'Wrong mobile number or password.'};
  Map<String, dynamic> otpReply = {'status': 'SENT'};
  Map<String, dynamic> loginOtpReply = {'status': 'OTP_WRONG', 'message': 'Wrong OTP.'};
  Map<String, dynamic> tripsReply = {'trips': []};
  Object? tripsError, refreshError, setPasswordError;
  Future<dynamic> Function(String rpc, Map<String, dynamic> params)? onCall;
  Map<String, dynamic>? lastSetPassword;

  static Map<String, dynamic> ok({bool mustSet = false, String via = 'PASSWORD'}) => {
        'status': 'OK', 'token': 't' * 64, 'expires_at': '2099-01-01T00:00:00Z', 'via': via,
        'must_set_password': mustSet, 'me': {...sampleMe, 'must_change': mustSet},
      };

  @override
  Future<Map<String, dynamic>> login(String mobile, String password, Map<String, dynamic> device) async {
    calls.add('login $mobile');
    return loginReply;
  }

  @override
  Future<Map<String, dynamic>> requestOtp(String mobile) async {
    calls.add('otp $mobile');
    return otpReply;
  }

  @override
  Future<Map<String, dynamic>> loginOtp(String mobile, String otp, Map<String, dynamic> device) async {
    calls.add('loginOtp $mobile $otp');
    return loginOtpReply;
  }

  @override
  Future<void> setPassword(String token, String? oldPassword, String newPassword) async {
    calls.add('setPassword');
    lastSetPassword = {'old': oldPassword, 'new': newPassword};
    if (setPasswordError != null) throw setPasswordError!;
  }

  @override
  Future<Map<String, dynamic>> refresh(String token) async {
    calls.add('refresh');
    if (refreshError != null) throw refreshError!;
    return {'expires_at': '2099-01-01T00:00:00Z', 'me': sampleMe};
  }

  @override
  Future<void> logout(String token) async => calls.add('logout');

  @override
  Future<Map<String, dynamic>> me(String token) async => sampleMe;

  @override
  Future<Map<String, dynamic>> trips(String token, String date) async {
    calls.add('trips $date');
    if (tripsError != null) throw tripsError!;
    return tripsReply;
  }

  Map<String, dynamic> closeCheckReply = {'ok': true, 'problems': []};
  Object? closeCheckError, uploadError;
  final uploads = <String>[];

  @override
  Future<Map<String, dynamic>> closeCheck(String token, int tripId, String tripDate) async {
    calls.add('closeCheck $tripId');
    if (closeCheckError != null) throw closeCheckError!;
    return closeCheckReply;
  }

  @override
  Future<Map<String, dynamic>> expenses(String token, {String? from, String? to}) async {
    calls.add('expenses');
    return expensesReply;
  }

  Map<String, dynamic> requestsReply = sampleRequests();
  Object? requestsError;
  Map<String, dynamic> historyReply = sampleHistory();
  Object? historyError;

  @override
  Future<Map<String, dynamic>> requests(String token) async {
    calls.add('requests');
    if (requestsError != null) throw requestsError!;
    return requestsReply;
  }

  @override
  Future<Map<String, dynamic>> history(String token, String month) async {
    calls.add('history $month');
    if (historyError != null) throw historyError!;
    return historyReply;
  }

  List<Map<String, dynamic>> searchReply = [];
  Object? searchError;

  @override
  Future<Map<String, dynamic>> riderSearch(String token, int tripId, String tripDate, String scope, String query) async {
    calls.add('search $scope $query');
    if (searchError != null) throw searchError!;
    return {'scope': scope, 'students': searchReply};
  }

  /// The positions each gpsPings call sent (trip id, the pings).
  final gpsBatches = <(int, List<Map<String, dynamic>>)>[];
  Object? gpsError;
  Map<String, dynamic> Function(List<Map<String, dynamic>> pings)? gpsReply;

  @override
  Future<Map<String, dynamic>> gpsPings(String token, int tripId, String tripDate, List<Map<String, dynamic>> pings) async {
    calls.add('gps $tripId ${pings.length}');
    if (gpsError != null) throw gpsError!;
    gpsBatches.add((tripId, pings));
    return gpsReply?.call(pings) ?? {'accepted': pings.length, 'duplicates': 0, 'refused': [], 'stops_arrived': 0};
  }

  Map<String, dynamic> expensesReply = {'expenses': []};

  @override
  Future<String> uploadPhoto(String token, String kind, String photoId, Uint8List bytes) async {
    calls.add('upload $kind');
    if (uploadError != null) throw uploadError!;
    uploads.add(photoId);
    return 'https://zt.supabase.co/storage/v1/object/public/transport-crew/1/2026-12/$kind/$photoId.jpg';
  }

  @override
  Future<dynamic> call(String rpc, Map<String, dynamic> params) async {
    calls.add('call $rpc');
    return onCall == null ? null : await onCall!(rpc, params);
  }
}

/// The camera fake's picture: a valid 1 x 1 PNG (a screen may show it).
final fakePhoto = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, //
  0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, //
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, //
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

const offline = ApiError(ApiError.offline, 'No internet connection.', transient: true);

/// A saved, signed-in session in [keys].
Future<void> saveSession(KeyStore keys, {bool mustSet = false}) => SessionStore(keys).save(CrewSession.fromLogin(FakeCrewApi.ok(mustSet: mustSet)));

/// The notifications a test's app showed (title, body).
final shownNotices = <(String, String)>[];

/// The phone's positions in a test: whatever is added to [fixes] (none by default).
StreamController<GpsFix> fixes = StreamController<GpsFix>.broadcast();

List<Override> testOverrides({required FakeCrewApi api, required KeyStore keys, required AppDatabase db}) => [
      crewApiProvider.overrideWithValue(api),
      keyStoreProvider.overrideWithValue(keys),
      databaseProvider.overrideWithValue(db),
      deviceDescriberProvider.overrideWithValue(() async => {'device_uid': 'test-phone', 'platform': 'ANDROID'}),
      photoTakerProvider.overrideWithValue(() async => fakePhoto),
      locatorProvider.overrideWithValue(() async => const GeoPoint(13.07, 80.26)),
      // phase 5: no phone GPS, battery, notifications or update check in a test
      fixSourceProvider.overrideWithValue(({required every, required title, required text}) => fixes.stream),
      batteryReaderProvider.overrideWithValue(() async => 77),
      noticeShowerProvider.overrideWithValue((id, title, body) async => shownNotices.add((title, body))),
      updateServiceProvider.overrideWithValue(UpdateService(fetch: (_) async => null)),
    ];

/// A screen with the app's localisations, inside a ProviderScope.
Widget testApp(Widget home, List<Override> overrides) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

/// Ends a widget test cleanly: the screen (and its ProviderScope) is taken
/// down and Drift's zero-length "close this live query" timers run, so the
/// test framework finds no timer still pending.
Future<void> disposeApp(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(Duration.zero);
}

/// The My work tab with its screens (go_router), opened at [location]
/// (e.g. /records/leave).
Widget testRecordsApp(String location, List<Override> overrides) {
  final router = GoRouter(
    initialLocation: location,
    routes: [GoRoute(path: Routes.records, builder: (_, _) => const RecordsScreen(), routes: recordRoutes)],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

/// The trips tab with its trip routes (go_router), opened at [location]
/// (e.g. /trips/41), for the trip screens that move between steps.
Widget testRouterApp(String location, List<Override> overrides) {
  final router = GoRouter(
    initialLocation: location,
    routes: [GoRoute(path: Routes.trips, builder: (_, _) => const HomeScreen(), routes: [tripRoute])],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}
