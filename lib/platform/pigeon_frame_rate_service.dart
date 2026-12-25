import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
import 'frame_rate_service.dart';

/// [FrameRateService] backed by the Kotlin FrameRateBridge.
class PigeonFrameRateService implements FrameRateService {
  PigeonFrameRateService({pg.FrameRateHostApi? hostApi})
    : _hostApi = hostApi ?? pg.FrameRateHostApi();

  final pg.FrameRateHostApi _hostApi;

  @override
  Future<void> wishHighRate() => _ifAnswered(_hostApi.wishHighRate);

  @override
  Future<void> giveRateBack() => _ifAnswered(_hostApi.giveRateBack);

  Future<void> _ifAnswered(Future<void> Function() call) async {
    try {
      await call();
    } on PlatformException {
      // Only a wish: a page slides without it too. Nothing answers on iOS, or while the screen
      // closes.
    }
  }
}
