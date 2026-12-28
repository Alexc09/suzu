import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/screen_awake_holds.dart';
import 'package:music_player/platform/screen_awake_service.dart';

/// The chords view and the desk page hold the screen on together, and one opens over the other.
void main() {
  late _RecordingService service;
  late ScreenAwakeHolds holds;
  const chords = 'chords';
  const desk = 'desk';

  setUp(() {
    service = _RecordingService();
    holds = ScreenAwakeHolds(service);
  });

  test('one holder switches it on and off, once each', () {
    holds
      ..set(chords, keepsOn: true)
      ..set(chords, keepsOn: true)
      ..set(chords, keepsOn: false)
      ..set(chords, keepsOn: false);
    expect(service.calls, [true, false]);
  });

  test('one that never held it switches nothing off', () {
    holds
      ..set(chords, keepsOn: true)
      ..set(desk, keepsOn: false);
    expect(service.calls, [true]);
  });

  test('it stays on while one hands over to the other, in both orders', () {
    holds
      ..set(chords, keepsOn: true)
      ..set(desk, keepsOn: true)
      ..set(chords, keepsOn: false)
      ..set(chords, keepsOn: true)
      ..set(desk, keepsOn: false);
    expect(service.calls, [true]);
    holds.set(chords, keepsOn: false);
    expect(service.calls, [true, false]);
  });

  test('a phone that refuses does not break the page', () async {
    ScreenAwakeHolds(_RefusingService()).set(desk, keepsOn: true);
    await pumpEventQueue();
  });
}

class _RecordingService implements ScreenAwakeService {
  final List<bool> calls = [];

  @override
  Future<void> setKeepsOn(bool keepsOn) async => calls.add(keepsOn);
}

class _RefusingService implements ScreenAwakeService {
  @override
  Future<void> setKeepsOn(bool keepsOn) async => throw StateError('no wakelock');
}
