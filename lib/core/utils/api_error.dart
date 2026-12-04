import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Every failure of a server call, in one shape: `{code, message}` as the
/// master prompt's contract has it.
///
/// The crew functions raise `CODE: message` (transport_33, e.g.
/// `SESSION_REVOKED: Please sign in again.`); that becomes [code] and
/// [message]. No connection, a timeout or a server fault is [transient]: the
/// sync engine tries it again later. Anything else is a refusal to show.
class ApiError implements Exception {
  final String code;
  final String message;
  final bool transient;

  const ApiError(this.code, this.message, {this.transient = false});

  static const offline = 'OFFLINE';
  static const sessionRevoked = 'SESSION_REVOKED';

  /// The crew session has ended (signed out elsewhere, phone removed, staff
  /// relieved, expired): sign out and clear what the phone keeps.
  bool get sessionEnded => code == sessionRevoked;

  static final _coded = RegExp(r'^([A-Z][A-Z0-9_]{2,}):\s*(.*)$', dotAll: true);

  factory ApiError.from(Object e) {
    if (e is ApiError) return e;
    if (e is PostgrestException) {
      final m = _coded.firstMatch(e.message.trim());
      if (m != null) return ApiError(m[1]!, m[2]!.trim());
      final c = e.code ?? '';
      // the request gate (app_pre_request) without a session
      if (c == '42501') return ApiError(sessionRevoked, e.message);
      // statement timeout, too many connections, PostgREST / gateway faults
      final serverFault = c == '57014' || c == '53300' || c.startsWith('PGRST0') || RegExp(r'^5\d\d$').hasMatch(c);
      return ApiError(serverFault ? 'SERVER' : 'ERROR', e.message, transient: serverFault);
    }
    if (e is StorageException) {
      // the photo upload: a fault of the storage or the network is tried again later
      final status = int.tryParse(e.statusCode ?? '') ?? 0;
      final transient = status == 0 || status >= 500 || status == 408 || status == 429;
      return ApiError(transient ? 'SERVER' : 'BAD_PHOTO', 'The photo could not be uploaded (${e.message}).', transient: transient);
    }
    if (e is FunctionException) {
      final transient = e.status >= 500 || e.status == 0;
      return ApiError(transient ? 'SERVER' : 'ERROR', 'The server could not be reached (${e.status}).', transient: transient);
    }
    if (e is SocketException || e is http.ClientException || e is TimeoutException || e is HandshakeException) {
      return const ApiError(offline, 'No internet connection.', transient: true);
    }
    return ApiError('ERROR', '$e');
  }

  @override
  String toString() => '$code: $message';
}
