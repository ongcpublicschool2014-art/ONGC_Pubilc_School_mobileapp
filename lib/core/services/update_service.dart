import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../../config/supabase_config.dart';

/// A newer version of the app, from the hosted note (as the parent app's
/// latest-android.json, docs/DRIVER_APP_DESIGN.md decision 13):
/// {"version": "1.1.0", "build": 2, "url": "https://.../fit-transport-crew-1.1.0.apk",
///  "notes": "...", "mandatory": false}.
class UpdateInfo {
  final String version;
  final int build;
  final String url, notes;
  final bool mandatory;
  const UpdateInfo({required this.version, this.build = 0, required this.url, this.notes = '', this.mandatory = false});
}

/// Reads the hosted note; never throws (no signal, no note: no update).
class UpdateService {
  /// Public file in the bucket app-updates of the project the app talks to
  /// (tool/publish_release.ps1 writes it with the APK).
  static String get manifestUrl => '${SupabaseConfig.url}/storage/v1/object/public/app-updates/latest-crew-android.json';

  final Future<String?> Function(Uri) fetch;
  final Future<({String version, int build})> Function() installed;

  UpdateService({Future<String?> Function(Uri)? fetch, Future<({String version, int build})> Function()? installed})
      : fetch = fetch ?? _get,
        installed = installed ?? _installed;

  static Future<String?> _get(Uri u) async {
    final r = await http.get(u).timeout(const Duration(seconds: 8));
    return r.statusCode == 200 ? r.body : null;
  }

  static Future<({String version, int build})> _installed() async {
    final p = await PackageInfo.fromPlatform();
    return (version: p.version, build: int.tryParse(p.buildNumber) ?? 0);
  }

  Future<UpdateInfo?> check() async {
    try {
      final body = await fetch(Uri.parse('$manifestUrl?t=${DateTime.now().millisecondsSinceEpoch}'));
      if (body == null) return null;
      final j = jsonDecode(body) as Map<String, dynamic>;
      final v = '${j['version'] ?? ''}'.trim();
      final url = '${j['url'] ?? ''}'.trim();
      if (v.isEmpty || !url.startsWith('https://')) return null;
      final b = (j['build'] as num?)?.toInt() ?? 0;
      final mine = await installed();
      if (!isNewer(v, b, mine.version, mine.build)) return null;
      return UpdateInfo(version: v, build: b, url: url, notes: '${j['notes'] ?? ''}', mandatory: j['mandatory'] == true);
    } catch (_) {
      return null;
    }
  }

  /// "1.2.0" build 5 is newer than "1.1.9" build 9, and than "1.2.0" build 4.
  static bool isNewer(String a, int aBuild, String b, int bBuild) {
    List<int> parts(String v) => v.split(RegExp(r'[.+-]')).map((x) => int.tryParse(x) ?? 0).toList();
    final pa = parts(a), pb = parts(b);
    for (var i = 0; i < 3; i++) {
      final x = i < pa.length ? pa[i] : 0, y = i < pb.length ? pb[i] : 0;
      if (x != y) return x > y;
    }
    return aBuild > bBuild;
  }
}

/// Downloads the APK and opens Android's installer. Null when the installer
/// opened; otherwise what went wrong. [onProgress] 0..1, at most once per percent.
Future<String?> downloadAndInstallApk(UpdateInfo info, void Function(double) onProgress) async {
  if (kIsWeb || !Platform.isAndroid) return 'Updates are installed on the phone.';
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/fit-transport-crew-${info.version}.apk');
  final client = http.Client();
  try {
    final resp = await client.send(http.Request('GET', Uri.parse(info.url))).timeout(const Duration(seconds: 60));
    if (resp.statusCode != 200) return 'The download failed (${resp.statusCode}).';
    final total = resp.contentLength ?? 0;
    final sink = file.openWrite();
    var got = 0, shown = -1;
    await for (final chunk in resp.stream) {
      sink.add(chunk);
      got += chunk.length;
      if (total > 0 && got * 100 ~/ total != shown) {
        shown = got * 100 ~/ total;
        onProgress(got / total);
      }
    }
    await sink.close();
    final r = await OpenFilex.open(file.path, type: 'application/vnd.android.package-archive');
    return r.type == ResultType.done ? null : r.message;
  } catch (e) {
    return '$e';
  } finally {
    client.close();
  }
}
