import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/memory_pressure.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/sound_repository.dart';

class _CountingSoundRepository implements SoundRepository {
  int releases = 0;

  @override
  void releaseMemory() => releases++;

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test("Android's memory signal lets the sound data go, until the app's end", () {
    final sound = _CountingSoundRepository();
    final container = ProviderContainer(
      overrides: [soundRepositoryProvider.overrideWithValue(sound)],
    );
    container.read(memoryPressureProvider);
    expect(sound.releases, 0);
    binding.handleMemoryPressure();
    expect(sound.releases, 1);
    container.dispose();
    binding.handleMemoryPressure();
    expect(sound.releases, 1);
  });
}
