import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../utils/formatters.dart';
import 'key_store.dart';

/// The phone as the server registers it at sign-in (tr_app_device): a
/// per-install id kept in secure storage (it survives signing out, so the
/// office sees one phone, not one per sign-in), the platform, model, Android
/// version and app version.
class DeviceIdentity {
  DeviceIdentity._();

  static const _key = 'device_uid';

  static Future<String> uid(KeyStore keys) async {
    final have = await keys.read(_key);
    if (have != null && have.isNotEmpty) return have;
    final made = newClientUuid();
    await keys.write(_key, made);
    return made;
  }

  static Future<Map<String, dynamic>> describe(KeyStore keys) async {
    // The browser preview (flutter run -d edge) registers as a Windows device:
    // the server takes ANDROID, IOS or WINDOWS (tr_app_device).
    final out = <String, dynamic>{
      'device_uid': await uid(keys),
      'platform': kIsWeb ? 'WINDOWS' : (Platform.isIOS ? 'IOS' : (Platform.isWindows ? 'WINDOWS' : 'ANDROID')),
    };
    try {
      final info = DeviceInfoPlugin();
      if (kIsWeb) {
        final b = await info.webBrowserInfo;
        out['model'] = 'Web browser (${b.browserName.name})';
        out['os_version'] = 'Browser';
      } else if (Platform.isAndroid) {
        final a = await info.androidInfo;
        out['model'] = '${a.manufacturer} ${a.model}'.trim();
        out['os_version'] = 'Android ${a.version.release}';
      } else if (Platform.isWindows) {
        final w = await info.windowsInfo;
        out['model'] = w.computerName;
        out['os_version'] = 'Windows';
      }
    } catch (_) {}
    try {
      final p = await PackageInfo.fromPlatform();
      out['app_version'] = p.version;
    } catch (_) {}
    return out;
  }
}
