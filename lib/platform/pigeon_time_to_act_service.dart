import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
import 'time_to_act_service.dart';

/// [TimeToActService] backed by the Kotlin TimeToActBridge.
class PigeonTimeToActService implements TimeToActService {
  PigeonTimeToActService({pg.TimeToActHostApi? hostApi})
    : _hostApi = hostApi ?? pg.TimeToActHostApi();

  final pg.TimeToActHostApi _hostApi;

  @override
  Future<Duration> recommended(Duration normal) async {
    try {
      return Duration(milliseconds: await _hostApi.recommendedMs(normal.inMilliseconds));
    } on PlatformException {
      // iOS has no such setting, so nothing answers there.
      return normal;
    }
  }
}
