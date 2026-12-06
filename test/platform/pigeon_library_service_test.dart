import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/pigeon_library_service.dart';

/// Host API that answers `pickMusicPlace` like Kotlin's LibraryBridge.
class _PlacePickerHostApi extends pg.LibraryHostApi {
  String? picked;
  PlatformException? error;

  @override
  Future<String?> pickMusicPlace() async {
    final failure = error;
    if (failure != null) throw failure;
    return picked;
  }
}

void main() {
  late _PlacePickerHostApi host;
  late PigeonLibraryService service;

  setUp(() {
    host = _PlacePickerHostApi();
    service = PigeonLibraryService(hostApi: host);
  });

  test('pickMusicPlace gives the relative path the picker returned, or null on cancel', () async {
    host.picked = 'Podcasts/';
    expect(await service.pickMusicPlace(), 'Podcasts/');
    host.picked = null;
    expect(await service.pickMusicPlace(), isNull);
  });

  test('a folder with no path becomes MusicPlaceNotSupportedException', () async {
    host.error = PlatformException(code: MusicPlaceNotSupportedException.platformCode);
    expect(service.pickMusicPlace(), throwsA(isA<MusicPlaceNotSupportedException>()));
  });

  test('another picker error passes through', () async {
    host.error = PlatformException(code: 'picker-busy');
    expect(service.pickMusicPlace(), throwsA(isA<PlatformException>()));
  });
}
