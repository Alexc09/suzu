import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/sheet_message.dart';
import '../now_playing_view_model.dart';
import 'chord_progression_content.dart';

/// Opens "Chord progression" for [songId], from the line under the seek bar. Its message (another song
/// starts) shows over the sheet, and moves to the page when it closes.
Future<void> showChordProgressionSheet(BuildContext context, int songId) async {
  final page = ScaffoldMessenger.of(context);
  final message = SheetMessage();
  await showAppBottomSheet<void>(
    context: context,
    builder: (_) => SheetMessageScope(
      message: message,
      child: ChordProgressionSheet(songId: songId),
    ),
  );
  message.moveToPage(page);
}

/// The chords that repeat in one song. It stays on that song when the next one starts.
class ChordProgressionSheet extends ConsumerWidget {
  const ChordProgressionSheet({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => BottomSheetFrame(
    title: AppLocalizations.of(context).chordProgression,
    subtitle: ref.watch(songRowProvider(songId).select((song) => song.value?.title)),
    child: Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ChordProgressionContent(songId: songId, place: ProgressionPlace.sheet),
    ),
  );
}
