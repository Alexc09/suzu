import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens "Save as a song file" for one song of the library.
typedef OpenSongFile = void Function(BuildContext context, int songId);

/// Features can't import `lib/app`, so the app fills this in (`lib/app/wiring/song_file_wiring.dart`).
/// Null hides every way in.
final openSongFileProvider = Provider<OpenSongFile?>((ref) => null);

/// The song that "Save as a song file" in EQ & FX is for; null while no song of the library plays.
/// The app fills it in.
final songFileRowSongProvider = Provider.autoDispose<int?>((ref) => null);
