import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../core/song_file/song_file_menu.dart';
import '../../core/song_file/song_file_seam.dart';
import '../../data/sound/effects_controller.dart';
import '../../features/sound/effects/effects_sheet.dart';
import '../../platform/providers.dart';

/// "Save as a song file…" in the song menus, there whenever the sheet can be opened.
Override songFileMenuOverride() => songFileMenuProvider.overrideWith((ref) {
  final openSheet = ref.watch(openSongFileProvider);
  if (openSheet == null) return null;
  return (context, songId) => unawaited(_openFromMenu(context, songId, openSheet));
});

/// The sheet when the file would sound different from the song, or while this song is being saved.
/// Else EQ & FX, where a sound can be set first.
Future<void> _openFromMenu(BuildContext context, int songId, OpenSongFile openSheet) async {
  final container = ProviderScope.containerOf(context, listen: false);
  // Just after the start nothing seems set.
  await container.read(effectsProvider.notifier).restored;
  final isSheetNeeded =
      container.read(isSoundChangedProvider) ||
      (await container.read(songFileServiceProvider).status())?.songId == songId;
  if (!context.mounted) return;
  if (isSheetNeeded) {
    openSheet(context, songId);
  } else {
    await showEffectsSheet(context, songFileFor: songId);
  }
}
