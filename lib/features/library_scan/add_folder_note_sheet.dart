import 'package:flutter/material.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/pill_button.dart';

/// What the user picked in [AddFolderNoteSheet]: a removed place to add back, or (null) Android's
/// folder picker.
@immutable
class AddFolderNoteChoice {
  const AddFolderNoteChoice.addBack(String this.place);
  const AddFolderNoteChoice.chooseFolder() : place = null;

  /// The removed place to look in again (`Download/`); null opens the picker.
  final String? place;
}

/// "Add a folder" while Music or Download is off the list (design 2026-12-21 part 3, update 67). It
/// is the only way back for them (user, 2026-12-21: no "Add Download back" row): it offers each
/// removed one back, and "Choose a folder". Closing the sheet another way does nothing.
Future<AddFolderNoteChoice?> showAddFolderNoteSheet(
  BuildContext context, {
  required String line,
  required List<({String place, String name})> removed,
}) => showAppBottomSheet<AddFolderNoteChoice>(
  context: context,
  builder: (_) => AddFolderNoteSheet(line: line, removed: removed),
);

class AddFolderNoteSheet extends StatelessWidget {
  const AddFolderNoteSheet({super.key, required this.line, required this.removed});

  /// Which places are off the list, and why Android's picker can't bring Download back.
  final String line;

  /// The line wraps to 3 lines at 360 wide; it is never cut.
  static const int _lineMaxLines = 4;

  /// Every removed Music or Download, in the order of the list.
  final List<({String place, String name})> removed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final addBacks = [
      for (final entry in removed)
        PillButton(
          label: l10n.musicPlacesAddBack(entry.name),
          style: PillButtonStyle.tonal,
          onPressed: () => navigator.pop(AddFolderNoteChoice.addBack(entry.place)),
        ),
    ];
    final choose = PillButton(
      label: l10n.musicPlacesChooseFolder,
      onPressed: () => navigator.pop(const AddFolderNoteChoice.chooseFolder()),
    );
    return BottomSheetFrame(
      title: l10n.musicPlacesAdd,
      subtitle: line,
      subtitleMaxLines: _lineMaxLines,
      // One place: both buttons side by side. Both: three full-width buttons, one under the other.
      footer: addBacks.length == 1
          ? SheetActions(children: [...addBacks, choose])
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [...addBacks, choose],
            ),
      child: const SizedBox.shrink(),
    );
  }
}
