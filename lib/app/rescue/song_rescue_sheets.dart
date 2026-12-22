import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/sheet_lock.dart';
import '../../platform/song_rescue_service.dart';

/// No limit on the lines of a sheet's text.
const int _allLines = 99;

/// "The app closed while it was saving “Title”": Not now and Put the song back. Closes with the
/// result of [onPutBack], or null after Not now. A no to Android's question leaves it open.
class SongRescueSheet extends StatefulWidget {
  const SongRescueSheet({super.key, required this.title, required this.onPutBack});

  final String title;
  final Future<SongPutBackResult> Function() onPutBack;

  @override
  State<SongRescueSheet> createState() => _SongRescueSheetState();
}

class _SongRescueSheetState extends State<SongRescueSheet> {
  bool _isPuttingBack = false;

  Future<void> _putBack() async {
    setState(() => _isPuttingBack = true);
    final result = await widget.onPutBack();
    if (!mounted) return;
    if (result.outcome == SongPutBackOutcome.accessDenied) {
      setState(() => _isPuttingBack = false);
    } else {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetLock(
      isLocked: _isPuttingBack,
      child: BottomSheetFrame(
        title: l10n.songRescueTitle(widget.title),
        subtitle: l10n.songRescueBody,
        subtitleMaxLines: _allLines,
        footer: SheetActions(
          gap: AppSpacing.md,
          children: [
            PillButton(
              label: l10n.songRescueNotNow,
              style: PillButtonStyle.tonal,
              onPressed: _isPuttingBack ? null : () => Navigator.of(context).pop(),
            ),
            PillButton(
              label: _isPuttingBack ? l10n.songRescuePuttingBack : l10n.songRescuePutBack,
              icon: _isPuttingBack ? null : AppIcons.settingsBackupRestore,
              onPressed: _isPuttingBack ? null : _putBack,
            ),
          ],
        ),
        child: const SizedBox.shrink(),
      ),
    );
  }
}

/// After the old file couldn't be written back: "“Title” is saved in another folder" with the place
/// of the copy, or "Couldn’t put “Title” back" when the app still keeps it. Also says where a file
/// went that was in the song's place.
class SongRescueFailedSheet extends StatelessWidget {
  const SongRescueFailedSheet({super.key, required this.title, required this.result});

  final String title;
  final SongPutBackResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final path = result.rescuedPath;
    final otherFilePath = result.otherFilePath;
    return BottomSheetFrame(
      title: path == null ? l10n.songRescueFailedTitle(title) : l10n.songRescueSavedTitle(title),
      subtitle: [
        path == null ? l10n.songRescueCopyKept : l10n.songRescueCopyAt(path),
        if (otherFilePath != null) l10n.songRescueOtherFileAt(otherFilePath),
      ].join('\n\n'),
      subtitleMaxLines: _allLines,
      footer: SheetActions(
        children: [
          PillButton(label: l10n.songRescueOk, onPressed: () => Navigator.of(context).pop()),
        ],
      ),
      child: const SizedBox.shrink(),
    );
  }
}
