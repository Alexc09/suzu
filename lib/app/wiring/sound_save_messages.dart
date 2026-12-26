import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_motion.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/sound/sound_saves.dart';
import '../../shared/sound/sound_sheet.dart';
import 'app_navigation.dart';

/// Says that a change of the sound or the playback plays but could not be saved, over the open sheet or
/// on the page. Here and not where the user taps: the answer can come after the sheet has closed. One tap
/// can fail in several places, so there is no second message while the first one shows. Read once by the
/// main shell.
final soundSaveMessagesProvider = Provider<void>((ref) {
  final key = ref.watch(rootNavigatorKeyProvider);
  Timer? showing;
  ref
    ..listen(soundSavesProvider, (_, _) {
      final page = key.currentContext;
      // Not on screen: nobody to tell.
      if (page == null || (showing?.isActive ?? false)) return;
      showing = Timer(AppMotion.snackbarVisible, () {});
      tellSoundNotSaved(
        ref.read(soundSheetsProvider).lastOrNull ?? PageMessagePlace(ScaffoldMessenger.of(page)),
      );
    })
    ..onDispose(() => showing?.cancel());
});
