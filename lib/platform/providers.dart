import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'analysis_service.dart';
import 'library_service.dart';
import 'pigeon_analysis_service.dart';
import 'pigeon_library_service.dart';
import 'pigeon_player_service.dart';
import 'pigeon_system_service.dart';
import 'player_service.dart';
import 'system_service.dart';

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

/// App settings, the export folder and the share sheet. Tests override it
/// with a `FakeSystemService`.
final systemServiceProvider = Provider<SystemService>(
  (ref) => PigeonSystemService(),
);

/// On-phone song analysis. Tests override it with a `FakeAnalysisService`.
final analysisServiceProvider = Provider<AnalysisService>(
  (ref) => PigeonAnalysisService(),
);
