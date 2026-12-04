import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Where the app's settings are kept: one JSON object, read once at start and written whole on
/// every change. Tests use [InMemorySettingsStore].
abstract interface class SettingsStore {
  /// The saved settings, or an empty map when none are saved or the file is unreadable.
  Future<Map<String, Object?>> read();

  Future<void> write(Map<String, Object?> settings);
}

/// Settings in `settings.json` in the app's documents folder (shared_preferences is not a
/// dependency, and the file is easy to include in a backup later).
class JsonFileSettingsStore implements SettingsStore {
  JsonFileSettingsStore({Future<Directory> Function()? folder})
    : _folder = folder ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _folder;

  static const String fileName = 'settings.json';

  Future<File> _file() async => File(p.join((await _folder()).path, fileName));

  @override
  Future<Map<String, Object?>> read() async {
    final file = await _file();
    if (!await file.exists()) return {};
    try {
      final decoded = jsonDecode(await file.readAsString());
      return decoded is Map<String, Object?> ? decoded : {};
    } on FormatException {
      // A damaged file must never stop the app starting: fall back to the defaults, and the next
      // change writes a good file over it.
      return {};
    }
  }

  @override
  Future<void> write(Map<String, Object?> settings) async {
    final file = await _file();
    // Write a temporary file and rename it, so a crash mid-write never leaves half a file.
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(jsonEncode(settings), flush: true);
    await temporary.rename(file.path);
  }
}

/// Keeps settings in memory only: for tests and screen previews.
class InMemorySettingsStore implements SettingsStore {
  InMemorySettingsStore([Map<String, Object?> initial = const {}])
    : saved = {...initial};

  Map<String, Object?> saved;
  int writeCount = 0;

  @override
  Future<Map<String, Object?>> read() async => {...saved};

  @override
  Future<void> write(Map<String, Object?> settings) async {
    writeCount++;
    saved = {...settings};
  }
}
