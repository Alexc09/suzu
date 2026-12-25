import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/balanced_text.dart';
import '../../core/widgets/page_bar.dart';
import 'trim_controls.dart';
import 'trim_flow.dart';
import 'trim_parts.dart';
import 'trim_reading.dart';
import 'trim_view_model.dart';
import 'trim_waveform.dart';

/// "Trim song" (design tonal-trim.js): the song, the waveform with its two handles, the times,
/// the two play buttons and the fine-tune buttons; in landscape the buttons are on the right.
/// Save asks first, then cuts the file in place. Back leaves without asking.
class TrimSongPage extends ConsumerWidget {
  const TrimSongPage({super.key, required this.songId});

  final int songId;

  static const double _saveHeight = 44;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final provider = trimSongViewModelProvider(songId);
    final canSave = ref.watch(provider.select((state) => state.canSave));
    final isSaving = ref.watch(provider.select((state) => state.isSaving));
    return PopScope(
      // While the file is cut the page stays, to say how it went.
      canPop: !isSaving,
      child: PageScaffold(
        title: l10n.trimSongTitle,
        actions: [
          Padding(
            // PageBar adds the design's 4 (`.opage-bar`); this is `.tr-save`'s 8.
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
            child: TrimButton(
              label: l10n.trimSongSave,
              color: colors.primary,
              textColor: colors.onPrimary,
              minHeight: _saveHeight,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              onPressed: canSave ? () => confirmAndTrim(context, songId) : null,
            ),
          ),
        ],
        body: _Body(songId: songId),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.songId});

  final int songId;

  /// `.tr` adds 4 above and 8 below; the page's end has 24 more above the gesture bar.
  static const double _top = 4;
  static const double _bottom = 8 + 24;

  /// Landscape: 12 at the sides, the columns 1.35 : 1 and 8 apart.
  static const double _landscapeSide = 12;
  static const int _leftShare = 135;
  static const int _rightShare = 100;

  /// The types that trimSongUnsupportedBody names, by every file ending they have.
  static const Set<String> _trimmedTypes = {
    'mp3',
    'wav',
    'm4a',
    'mp4',
    'flac',
    'ogg',
    'oga',
    'opus',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = trimSongViewModelProvider(songId);
    final view = ref.watch(provider.select((state) => state.view));
    final song = ref.watch(provider.select((state) => state.song));
    final fileType = ref.watch(provider.select((state) => state.info?.fileType));
    if (song == null) return const SizedBox.shrink();
    final screen = MediaQuery.sizeOf(context);
    final isLandscape = screen.width > screen.height;
    final measures = isLandscape ? TrimWaveMeasures.landscape : TrimWaveMeasures.portrait;
    final head = TrimSongHead(song: song, fileType: fileType, isLandscape: isLandscape);
    final hint = _Hint(isLandscape: isLandscape);
    final padding = MediaQuery.paddingOf(context);

    Widget column(List<Widget> children) =>
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);

    final Widget content;
    if (view != TrimPageView.ready) {
      content = column([
        head,
        if (view == TrimPageView.reading) ...[
          hint,
          TrimReading(measures: measures),
        ] else
          _message(context, ref, view, isLandscape: isLandscape),
      ]);
    } else {
      final left = [
        head,
        hint,
        TrimWaveform(songId: songId, measures: measures),
        TrimTimes(songId: songId, isLandscape: isLandscape),
      ];
      final right = [
        TrimPlayButtons(songId: songId, isLandscape: isLandscape),
        TrimFineTune(songId: songId, isLandscape: isLandscape),
      ];
      content = isLandscape
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: _landscapeSide),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: _leftShare, child: column(left)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(flex: _rightShare, child: column(right)),
                ],
              ),
            )
          : column([...left, ...right]);
    }
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        padding.left,
        // The page scrolls behind the floating bar.
        padding.top + (isLandscape ? 0 : _top),
        padding.right,
        padding.bottom + (isLandscape ? 0 : _bottom),
      ),
      child: content,
    );
  }

  Widget _message(
    BuildContext context,
    WidgetRef ref,
    TrimPageView view, {
    required bool isLandscape,
  }) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final provider = trimSongViewModelProvider(songId);
    final info = ref.read(provider).info;
    return switch (view) {
      TrimPageView.unsupported => TrimMessage(
        icon: AppIcons.contentCut,
        title: _trimmedTypes.contains(info!.fileType)
            ? l10n.trimSongUnsupportedFile(info.fileType.toUpperCase())
            : l10n.trimSongUnsupported(info.fileType.toUpperCase()),
        body: l10n.trimSongUnsupportedBody,
        isProblem: false,
        isLandscape: isLandscape,
      ),
      TrimPageView.androidTooOld => TrimMessage(
        icon: AppIcons.systemUpdate,
        title: l10n.trimSongAndroidTooOld,
        body: l10n.trimSongAndroidTooOldBody(info!.androidVersion),
        isProblem: true,
        isLandscape: isLandscape,
      ),
      TrimPageView.unreadable => TrimMessage(
        icon: AppIcons.errorIcon,
        title: l10n.trimSongWaveformFailed,
        body: l10n.trimSongWaveformFailedBody,
        isProblem: true,
        isLandscape: isLandscape,
        action: TrimButton(
          label: l10n.trimSongTryAgain,
          leading: const Icon(AppIcons.refresh, size: TrimButton.iconSize),
          color: colors.secondaryContainer,
          textColor: colors.onSecondaryContainer,
          onPressed: ref.read(provider.notifier).retry,
        ),
      ),
      TrimPageView.reading || TrimPageView.ready => throw StateError('$view has no message'),
    };
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.isLandscape});

  final bool isLandscape;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(AppSpacing.textSide, isLandscape ? 6 : 14, AppSpacing.textSide, 0),
    child: BalancedText(
      AppLocalizations.of(context).trimSongHint,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium!.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );
}
