import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'config/supabase_config.dart';
import 'core/services/background_sync.dart';
import 'core/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  // No x-app-token header (unlike the parent app): the crew token is passed
  // to each tr_crew_* function, and the request gate lets those through.
  await Supabase.initialize(url: SupabaseConfig.url, publishableKey: SupabaseConfig.anonKey);
  try {
    await registerBackgroundSync();
  } catch (_) {}
  // what the office decides shows as a notification (Android 13+ asks once)
  await CrewNotifications.init();
  await CrewNotifications.askPermission();
  runApp(const ProviderScope(child: CrewApp()));
}
