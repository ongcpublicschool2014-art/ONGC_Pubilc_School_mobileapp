import 'dart:convert';

import 'package:fit_transport_crew/core/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// The in-app update (as the parent app, phase 5): the hosted note
/// latest-crew-android.json says the newest version; it is offered only when
/// newer than the one installed; a broken or missing note offers nothing.
void main() {
  test('newer: by version, then by build', () {
    expect(UpdateService.isNewer('1.2.0', 5, '1.1.9', 9), isTrue);
    expect(UpdateService.isNewer('1.10.0', 1, '1.9.0', 1), isTrue);
    expect(UpdateService.isNewer('1.2.0', 5, '1.2.0', 4), isTrue);
    expect(UpdateService.isNewer('1.2.0', 4, '1.2.0', 4), isFalse);
    expect(UpdateService.isNewer('1.1.0', 9, '1.2.0', 1), isFalse);
  });

  UpdateService service(String? note, {String version = '1.0.0', int build = 1}) =>
      UpdateService(fetch: (u) async => note, installed: () async => (version: version, build: build));

  test('the note offers a newer version; else nothing', () async {
    final note = jsonEncode({'version': '1.1.0', 'build': 2, 'url': 'https://x.supabase.co/a.apk', 'notes': 'Tamil', 'mandatory': true});
    final u = await service(note).check();
    expect((u?.version, u?.build, u?.url, u?.notes, u?.mandatory), ('1.1.0', 2, 'https://x.supabase.co/a.apk', 'Tamil', true));
    expect(await service(note, version: '1.1.0', build: 2).check(), isNull, reason: 'already installed');
    expect(await service(null).check(), isNull, reason: 'no note (or no signal)');
    expect(await service('not json').check(), isNull);
    expect(await service(jsonEncode({'version': '9.0.0', 'url': 'http://plain/a.apk'})).check(), isNull, reason: 'only https');
  });

  test('the note is the public file of the project the app talks to', () {
    expect(UpdateService.manifestUrl, endsWith('/storage/v1/object/public/app-updates/latest-crew-android.json'));
  });
}
