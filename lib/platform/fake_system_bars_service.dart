import 'system_bars_service.dart';

/// [SystemBarsService] for tests.
class FakeSystemBarsService implements SystemBarsService {
  bool areHidden = false;

  @override
  Future<void> hide() async => areHidden = true;

  @override
  Future<void> show() async => areHidden = false;
}
