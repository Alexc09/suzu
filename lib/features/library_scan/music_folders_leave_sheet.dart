import 'package:flutter/material.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/pill_button.dart';

/// What to do with ticks that were not rescanned yet when the user leaves Music folders.
enum MusicFoldersLeaveChoice { rescan, discard }

/// "Rescan with these folders?" on Back with unsaved ticks: Rescan or Discard. Closing the
/// sheet another way stays on the page.
Future<MusicFoldersLeaveChoice?> showMusicFoldersLeaveSheet(
  BuildContext context, {
  required int songCountAfterRescan,
}) => showAppBottomSheet<MusicFoldersLeaveChoice>(
  context: context,
  builder: (_) => MusicFoldersLeaveSheet(songCountAfterRescan: songCountAfterRescan),
);

class MusicFoldersLeaveSheet extends StatelessWidget {
  const MusicFoldersLeaveSheet({super.key, required this.songCountAfterRescan});

  final int songCountAfterRescan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BottomSheetFrame(
      title: l10n.libraryScanLeaveTitle,
      subtitle: l10n.libraryScanLeaveMessage(songCountAfterRescan),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, 0),
        child: Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PillButton(
              label: l10n.libraryScanLeaveDiscard,
              style: PillButtonStyle.outline,
              onPressed: () => Navigator.of(context).pop(MusicFoldersLeaveChoice.discard),
            ),
            PillButton(
              label: l10n.libraryScanLeaveRescan,
              icon: AppIcons.refresh,
              onPressed: () => Navigator.of(context).pop(MusicFoldersLeaveChoice.rescan),
            ),
          ],
        ),
      ),
    );
  }
}
