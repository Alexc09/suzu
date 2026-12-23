import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/bridge/bridge_converters.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/pigeon_library_service.dart';
import 'package:music_player/platform/pigeon_sound_service.dart';

/// Host API that answers like Kotlin does when the permission is missing.
class _DeniedLibraryHostApi extends pg.LibraryHostApi {
  @override
  Future<List<pg.MusicFolder>> listMusicFolders() async =>
      throw PlatformException(
        code: AudioPermissionDeniedException.platformCode,
        message: 'The audio permission is not granted',
      );

  @override
  Future<List<pg.SongRecord>> scanSongs(List<String> folderPaths) async =>
      throw PlatformException(code: 'other-error');
}

void main() {
  test('Kotlin permission-denied becomes AudioPermissionDeniedException', () {
    final service = PigeonLibraryService(hostApi: _DeniedLibraryHostApi());
    expect(
      service.listMusicFolders(),
      throwsA(isA<AudioPermissionDeniedException>()),
    );
    expect(service.scanSongs(['x']), throwsA(isA<PlatformException>()));
  });

  test('player state converts every field', () {
    final state = playerStateFromBridge(
      pg.PlayerState(
        isPlaying: true,
        currentIndex: 1,
        currentSongId: 42,
        positionMs: 1500,
        durationMs: 200000,
        bufferedMs: 9000,
        repeatMode: pg.RepeatMode.one,
        queueSongIds: [41, 42],
        errorMessage: 'ERROR_CODE_IO_FILE_NOT_FOUND: gone',
      ),
    );
    expect(
      state,
      const PlayerState(
        isPlaying: true,
        currentIndex: 1,
        currentSongId: 42,
        positionMs: 1500,
        durationMs: 200000,
        bufferedMs: 9000,
        repeatMode: RepeatMode.one,
        queueSongIds: [41, 42],
        errorMessage: 'ERROR_CODE_IO_FILE_NOT_FOUND: gone',
      ),
    );
  });

  test('an output keeps every sound setting on the way to Kotlin and back', () {
    for (final isSofteningOn in [true, false]) {
      final output = FakeSoundService.fixedOutputs().first;
      final changed = output.copyWith(sound: output.sound.copyWith(isSofteningOn: isSofteningOn));
      expect(soundOutputFromBridge(soundOutputToBridge(changed)), changed);
    }
  });

  test('repeat modes convert both ways', () {
    for (final mode in RepeatMode.values) {
      expect(repeatModeFromBridge(repeatModeToBridge(mode)), mode);
    }
  });
}
