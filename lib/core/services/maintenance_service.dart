import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/supabase_config.dart';

/// The maintenance switch shared by the desktop, the parent app and this
/// app: the public Storage file `app-updates/maintenance.json`, e.g.
/// `{"maintenance": true, "message": "Back at 6 PM"}`. Missing or unreadable
/// means "not in maintenance" (the parent app's rule).
class MaintenanceService {
  MaintenanceService._();

  static String get url => '${SupabaseConfig.url}/storage/v1/object/public/app-updates/maintenance.json';

  /// null when the app may be used, else the message to show (may be empty).
  static Future<String?> check([http.Client? client]) async {
    try {
      final c = client ?? http.Client();
      final res = await c.get(Uri.parse('$url?t=${DateTime.now().millisecondsSinceEpoch}')).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final j = jsonDecode(res.body);
      if (j is Map && j['maintenance'] == true) return '${j['message'] ?? ''}';
      return null;
    } catch (_) {
      return null;
    }
  }
}
