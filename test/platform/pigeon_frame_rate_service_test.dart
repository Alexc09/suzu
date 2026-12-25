import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/pigeon_frame_rate_service.dart';

class _RecordingHostApi extends pg.FrameRateHostApi {
  final List<String> calls = [];

  @override
  Future<void> wishHighRate() async => calls.add('wish');

  @override
  Future<void> giveRateBack() async => calls.add('give back');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('passes both on to Android', () async {
    final host = _RecordingHostApi();
    final service = PigeonFrameRateService(hostApi: host);
    await service.wishHighRate();
    await service.giveRateBack();
    expect(host.calls, ['wish', 'give back']);
  });

  test('where nothing answers (iOS) nothing happens', () async {
    await PigeonFrameRateService().wishHighRate();
    await PigeonFrameRateService().giveRateBack();
  });
}
