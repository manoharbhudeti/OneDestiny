import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:one_destiny_customer_app/core/repositories/app_repository.dart';
import 'package:one_destiny_customer_app/core/services/auth_storage_service.dart';
import 'package:one_destiny_customer_app/core/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PhotoRepository extends MockAppRepository {
  bool fail = false;

  @override
  Future<String> uploadProfilePhoto(Uint8List png) async {
    if (fail) throw StateError('Upload failed');
    return 'https://example.com/photo.png';
  }
}

void main() {
  test('only confirmed uploads replace the profile picture and cache',
      () async {
    SharedPreferences.setMockInitialValues({'user_name': 'Jane'});
    final repository = _PhotoRepository();
    final state = AppState(repository: repository);
    addTearDown(state.dispose);
    final storage = AuthStorageService.instance;
    final photo = Uint8List.fromList([137, 80, 78, 71]);
    await state.updateProfileAvatar(photo);
    while (state.isLoadingInitial) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(state.profile.avatarUrl, 'https://example.com/photo.png');
    expect(
        (await storage.getSavedProfile())?.avatarUrl, state.profile.avatarUrl);

    repository.fail = true;
    await expectLater(state.updateProfileAvatar(photo), throwsStateError);
    expect(state.profile.avatarUrl, 'https://example.com/photo.png');
    expect(
        (await storage.getSavedProfile())?.avatarUrl, state.profile.avatarUrl);
    await storage.clearAuth();
    expect((await SharedPreferences.getInstance()).containsKey('user_avatar'),
        isFalse);
  });
}
