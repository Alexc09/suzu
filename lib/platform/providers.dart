import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'library_service.dart';
import 'pigeon_library_service.dart';
import 'pigeon_player_service.dart';
import 'player_service.dart';

/// The music library. Tests override it with a `FakeLibraryService`.
final libraryServiceProvider = Provider<LibraryService>(
  (ref) => PigeonLibraryService(),
);

/// The player. Tests override it with a `FakePlayerService`.
final playerServiceProvider = Provider<PlayerService>((ref) {
  final service = PigeonPlayerService();
  ref.onDispose(service.dispose);
  return service;
});
