import 'screen_awake_service.dart';

/// [ScreenAwakeService] for tests.
class FakeScreenAwakeService implements ScreenAwakeService {
  bool keepsOn = false;

  @override
  Future<void> setKeepsOn(bool keepsOn) async => this.keepsOn = keepsOn;
}
