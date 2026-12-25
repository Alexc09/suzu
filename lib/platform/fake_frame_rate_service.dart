import 'frame_rate_service.dart';

/// In-memory [FrameRateService].
class FakeFrameRateService implements FrameRateService {
  bool isHighRateWished = false;

  /// How often the high rate was asked for.
  int wishes = 0;

  @override
  Future<void> wishHighRate() async {
    isHighRateWished = true;
    wishes++;
  }

  @override
  Future<void> giveRateBack() async => isHighRateWished = false;
}
