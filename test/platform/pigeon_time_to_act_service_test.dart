import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/pigeon_time_to_act_service.dart';

/// Host API that answers like Kotlin's TimeToActBridge with "30 seconds" picked.
class _ThirtySecondsHostApi extends pg.TimeToActHostApi {
  final List<int> askedMs = [];

  @override
  Future<int> recommendedMs(int normalMs) async {
    askedMs.add(normalMs);
    return 30000;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('asks with the normal time and gives the phone\'s answer', () async {
    final host = _ThirtySecondsHostApi();
    final service = PigeonTimeToActService(hostApi: host);
    expect(await service.recommended(const Duration(seconds: 5)), const Duration(seconds: 30));
    expect(host.askedMs, [5000]);
  });

  test('where nothing answers (iOS) it is the normal time', () async {
    expect(
      await PigeonTimeToActService().recommended(const Duration(seconds: 5)),
      const Duration(seconds: 5),
    );
  });
}
