import 'package:fit_transport_crew/core/services/app_lock.dart';
import 'package:fit_transport_crew/core/services/device_identity.dart';
import 'package:fit_transport_crew/core/services/key_store.dart';
import 'package:fit_transport_crew/core/services/session_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// The session, the phone's id and the app-lock PIN, as the phone keeps them.
void main() {
  test('a session is kept and read back; an expired one is not', () async {
    final keys = MemoryKeyStore();
    final store = SessionStore(keys);
    expect(await store.load(), isNull);
    await store.save(CrewSession.fromLogin(FakeCrewApi.ok(mustSet: true, via: 'OTP')));
    final s = (await store.load())!;
    expect(s.token, 't' * 64);
    expect(s.via, 'OTP');
    expect(s.mustSetPassword, isTrue);
    expect(s.name, 'Murugan');
    expect(s.schoolName, 'ONGC Public School');

    await store.save(CrewSession.fromLogin({...FakeCrewApi.ok(), 'expires_at': '2000-01-01T00:00:00Z'}));
    expect(await store.load(), isNull);
    await store.clear();
    expect(keys.data.containsKey('crew_session'), isFalse);
  });

  test("the phone's id is made once and kept", () async {
    final keys = MemoryKeyStore();
    final a = await DeviceIdentity.uid(keys);
    expect(a, hasLength(36));
    expect(await DeviceIdentity.uid(keys), a);
  });

  test('the PIN is kept as a salted hash only', () async {
    final keys = MemoryKeyStore();
    final lock = AppLock(keys);
    expect(await lock.enabled, isFalse);
    await lock.setPin('2468');
    expect(await lock.enabled, isTrue);
    expect(keys.data.values.any((v) => v.contains('2468')), isFalse);
    expect(await lock.checkPin('2468'), isTrue);
    expect(await lock.checkPin('1234'), isFalse);
    await lock.disable();
    expect(await lock.enabled, isFalse);
  });
}
