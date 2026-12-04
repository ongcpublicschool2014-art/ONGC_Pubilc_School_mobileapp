import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/supabase_config.dart';
import '../utils/api_error.dart';

/// The crew app's only way to the server: the public.tr_crew_* functions
/// (migrations/desktop/transport_33_driver_app.sql in the school app's repo)
/// and the Edge Function crew-otp. Every failure is an [ApiError].
///
/// Sign-in calls answer a `status` (OK, INVALID_LOGIN, LOCKED, ...) rather
/// than failing, so the server can count wrong tries.
abstract class CrewApi {
  Future<Map<String, dynamic>> login(String mobile, String password, Map<String, dynamic> device);
  Future<Map<String, dynamic>> requestOtp(String mobile);
  Future<Map<String, dynamic>> loginOtp(String mobile, String otp, Map<String, dynamic> device);
  Future<void> setPassword(String token, String? oldPassword, String newPassword);
  Future<Map<String, dynamic>> refresh(String token);
  Future<void> logout(String token);
  Future<Map<String, dynamic>> me(String token);
  Future<Map<String, dynamic>> trips(String token, String date);

  /// What still stops a trip from closing (tr_crew_close_check): {ok,
  /// problems: [{code, message, names}]}. Online only; the end itself is
  /// checked again by the server.
  Future<Map<String, dynamic>> closeCheck(String token, int tripId, String tripDate);

  /// The crew member's own expenses (tr_crew_expenses): {expenses: [...]}.
  Future<Map<String, dynamic>> expenses(String token, {String? from, String? to});

  /// Students one may add to a trip (tr_crew_rider_search; online only):
  /// [scope] OTHER_VEHICLE or NON_ENROLLED, [query] a name or the start of an
  /// admission number. {scope, students: [...]}.
  Future<Map<String, dynamic>> riderSearch(String token, int tripId, String tripDate, String scope, String query);

  /// The crew member's leave, fuel, services, vehicle changes and the
  /// vehicles to choose (tr_crew_requests, transport_37).
  Future<Map<String, dynamic>> requests(String token);

  /// Their trips, km, expenses and documents of a month 'YYYY-MM' (tr_crew_history).
  Future<Map<String, dynamic>> history(String token, String month);

  /// The bus's positions on one trip, oldest first, 100 at most
  /// (tr_crew_gps_pings, transport_39): {accepted, duplicates, refused:
  /// [{i, reason}], stops_arrived}.
  Future<Map<String, dynamic>> gpsPings(String token, int tripId, String tripDate, List<Map<String, dynamic>> pings);

  /// Uploads a photo kept on the phone (Edge Function crew-upload, then the
  /// signed upload to the bucket transport-crew); returns its link.
  Future<String> uploadPhoto(String token, String kind, String photoId, Uint8List bytes);

  /// Any crew function, for the outbox: [params] already hold `p_token`.
  Future<dynamic> call(String rpc, Map<String, dynamic> params);
}

class SupabaseCrewApi implements CrewApi {
  final SupabaseClient client;
  final http.Client _http;
  SupabaseCrewApi(this.client, [http.Client? httpClient]) : _http = httpClient ?? http.Client();

  static const _timeout = Duration(seconds: 25);

  Future<dynamic> _rpc(String fn, Map<String, dynamic> params) async {
    try {
      return await client.rpc(fn, params: params).timeout(_timeout);
    } catch (e) {
      throw ApiError.from(e);
    }
  }

  Map<String, dynamic> _map(dynamic v) => Map<String, dynamic>.from(v as Map);

  @override
  Future<Map<String, dynamic>> login(String mobile, String password, Map<String, dynamic> device) async =>
      _map(await _rpc('tr_crew_login', {'p_mobile': mobile, 'p_password': password, 'p_device': device}));

  @override
  Future<Map<String, dynamic>> loginOtp(String mobile, String otp, Map<String, dynamic> device) async =>
      _map(await _rpc('tr_crew_login_otp', {'p_mobile': mobile, 'p_otp': otp, 'p_device': device}));

  /// POSTs to the Edge Function with the project's key only (it is deployed
  /// without a JWT check): {status: SENT | NOT_FOUND | WAIT | LIMIT | NOT_SET |
  /// FAILED | ERROR, wait_seconds?}.
  @override
  Future<Map<String, dynamic>> requestOtp(String mobile) async {
    try {
      final res = await _http
          .post(
            Uri.parse('${SupabaseConfig.url}/functions/v1/crew-otp'),
            headers: {'apikey': SupabaseConfig.anonKey, 'Content-Type': 'application/json'},
            body: jsonEncode({'mobile': mobile}),
          )
          .timeout(_timeout);
      final body = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body);
      if (body is Map && body['status'] != null) return Map<String, dynamic>.from(body);
      throw ApiError('SERVER', 'The OTP service answered ${res.statusCode}.', transient: res.statusCode >= 500);
    } catch (e) {
      throw ApiError.from(e);
    }
  }

  @override
  Future<void> setPassword(String token, String? oldPassword, String newPassword) =>
      _rpc('tr_crew_set_password', {'p_token': token, 'p_old': oldPassword, 'p_new': newPassword});

  @override
  Future<Map<String, dynamic>> refresh(String token) async => _map(await _rpc('tr_crew_refresh', {'p_token': token}));

  @override
  Future<void> logout(String token) => _rpc('tr_crew_logout', {'p_token': token});

  @override
  Future<Map<String, dynamic>> me(String token) async => _map(await _rpc('tr_crew_me', {'p_token': token}));

  @override
  Future<Map<String, dynamic>> trips(String token, String date) async =>
      _map(await _rpc('tr_crew_trips', {'p_token': token, 'p_date': date}));

  @override
  Future<Map<String, dynamic>> closeCheck(String token, int tripId, String tripDate) async =>
      _map(await _rpc('tr_crew_close_check', {'p_token': token, 'p_row': {'trip_id': tripId, 'trip_date': tripDate}}));

  @override
  Future<Map<String, dynamic>> expenses(String token, {String? from, String? to}) async =>
      _map(await _rpc('tr_crew_expenses', {'p_token': token, 'p_from': from, 'p_to': to}));

  @override
  Future<Map<String, dynamic>> riderSearch(String token, int tripId, String tripDate, String scope, String query) async =>
      _map(await _rpc('tr_crew_rider_search', {
        'p_token': token,
        'p_row': {'trip_id': tripId, 'trip_date': tripDate, 'scope': scope, 'query': query},
      }));

  @override
  Future<Map<String, dynamic>> requests(String token) async => _map(await _rpc('tr_crew_requests', {'p_token': token}));

  @override
  Future<Map<String, dynamic>> history(String token, String month) async =>
      _map(await _rpc('tr_crew_history', {'p_token': token, 'p_month': month}));

  @override
  Future<Map<String, dynamic>> gpsPings(String token, int tripId, String tripDate, List<Map<String, dynamic>> pings) async =>
      _map(await _rpc('tr_crew_gps_pings', {
        'p_token': token,
        'p_row': {'trip_id': tripId, 'trip_date': tripDate, 'pings': pings},
      }));

  static const photoBucket = 'transport-crew';

  @override
  Future<String> uploadPhoto(String token, String kind, String photoId, Uint8List bytes) async {
    Map<String, dynamic> r;
    try {
      final res = await _http
          .post(
            Uri.parse('${SupabaseConfig.url}/functions/v1/crew-upload'),
            headers: {'apikey': SupabaseConfig.anonKey, 'Content-Type': 'application/json'},
            body: jsonEncode({'token': token, 'kind': kind, 'photo_uuid': photoId}),
          )
          .timeout(_timeout);
      final body = res.body.isEmpty ? null : jsonDecode(res.body);
      if (body is! Map || body['status'] == null) {
        throw ApiError('SERVER', 'The photo service answered ${res.statusCode}.', transient: true);
      }
      r = Map<String, dynamic>.from(body);
    } catch (e) {
      throw ApiError.from(e);
    }
    switch (r['status']) {
      case 'OK':
        break;
      case 'SESSION_REVOKED':
        throw const ApiError(ApiError.sessionRevoked, 'Please sign in again.');
      case 'BAD_REQUEST':
        throw const ApiError('BAD_PHOTO', 'The photo could not be sent. Update the app.');
      default:
        throw const ApiError('SERVER', 'The photo service is not working. Trying again later.', transient: true);
    }
    try {
      await client.storage
          .from(photoBucket)
          .uploadBinaryToSignedUrl('${r['path']}', '${r['upload_token']}', bytes,
              const FileOptions(contentType: 'image/jpeg', upsert: true))
          .timeout(const Duration(seconds: 60));
    } catch (e) {
      throw ApiError.from(e);
    }
    return '${r['public_url']}';
  }

  @override
  Future<dynamic> call(String rpc, Map<String, dynamic> params) => _rpc(rpc, params);
}
