import 'dart:io';

import 'package:fit_transport_crew/core/utils/api_error.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Server and network failures become {code, message} (the contract).
void main() {
  test('a crew function refusal: CODE: message', () {
    final e = ApiError.from(const PostgrestException(message: 'ODOMETER_BELOW_LAST: Start 1200 is below 1500.', code: 'P0001'));
    expect(e.code, 'ODOMETER_BELOW_LAST');
    expect(e.message, 'Start 1200 is below 1500.');
    expect(e.transient, isFalse);
  });

  test('an ended session', () {
    expect(ApiError.from(const PostgrestException(message: 'SESSION_REVOKED: Please sign in again.', code: 'P0001')).sessionEnded, isTrue);
    expect(ApiError.from(const PostgrestException(message: 'Please sign in again.', code: '42501')).sessionEnded, isTrue,
        reason: 'the request gate without a session');
  });

  test('no signal, a timeout and a server fault are tried again later', () {
    expect(ApiError.from(const SocketException('Failed host lookup')).transient, isTrue);
    expect(ApiError.from(const SocketException('x')).code, ApiError.offline);
    expect(ApiError.from(const PostgrestException(message: 'canceling statement due to statement timeout', code: '57014')).transient, isTrue);
    expect(ApiError.from(const PostgrestException(message: 'An unexpected error', code: '503')).transient, isTrue);
  });

  test('a plain error message without a code', () {
    final e = ApiError.from(const PostgrestException(message: 'No academic year with transport covers 01-01-2030.', code: 'P0001'));
    expect(e.code, 'ERROR');
    expect(e.message, startsWith('No academic year'));
    expect(e.transient, isFalse);
  });
}
