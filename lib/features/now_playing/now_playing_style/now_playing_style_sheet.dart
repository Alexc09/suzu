import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/now_playing_style_picker.dart';
import '../../../core/widgets/song_cover.dart';
import '../../../data/settings/now_playing_style.dart';

/// Opens "Now playing style" (design `openStyleSheet`): the four styles as small drawings. A pick
/// closes the sheet; the page changes at once.
Future<void> showNowPlayingStyleSheet(BuildContext context, {CoverArt? cover}) =>
    showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext);
        return BottomSheetFrame(
          title: l10n.nowPlayingStylePickerTitle,
          subtitle: l10n.nowPlayingStylePickerSubtitle,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              _sheetSide,
              AppSpacing.xs,
              _sheetSide,
              AppSpacing.sm,
            ),
            child: Consumer(
              builder: (context, ref, _) => NowPlayingStylePicker(
                picked: ref.watch(nowPlayingStyleProvider),
                cover: cover,
                gap: AppSpacing.md,
                onPick: (style) {
                  ref.read(nowPlayingStyleProvider.notifier).choose(style);
                  Navigator.of(sheetContext).pop();
                },
              ),
            ),
          ),
        );
      },
    );

/// `.stp-sheet { padding: 0 20px 8px }`.
const double _sheetSide = 20;
