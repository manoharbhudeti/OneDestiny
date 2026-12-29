import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one_destiny_customer_app/core/services/auth_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<AuthSession> restart() async {
    final fresh = AuthSession.forTest();
    await fresh.restore();
    return fresh;
  }

  test('restore only after onboarding and retain rotated tokens', () async {
    final session = await restart();
    expect(session.token, isNull);
    await session.start(userId: 7, token: 'first', refreshToken: 'r1');
    expect((await restart()).token, isNull);
    await session.rememberAfterOnboarding();
    final restored = await restart();
    expect(restored.userId, 7);
    expect(restored.token, 'first');
    expect(restored.refreshToken, 'r1');
    final expired = DateTime.utc(2020);
    await restored.renew(token: 'second', refreshToken: 'r2', expiresAt: expired);
    final rotated = await restart();
    expect(rotated.token, 'second');
    expect(rotated.refreshToken, 'r2');
    expect(rotated.expiresAt, expired);
  });

  test('logout wins over an outstanding write', () async {
    final session = await restart();
    await session.start(userId: 7, token: 'first', refreshToken: 'r1');
    await session.rememberAfterOnboarding();
    await Future.wait([session.renew(token: 'new'), session.clear()]);
    expect((await restart()).token, isNull);
  });

  test('bad storage cannot sign a user in', () async {
    FlutterSecureStorage.setMockInitialValues({'customer_session_v1': '{'});
    expect((await restart()).token, isNull);
  });
}
