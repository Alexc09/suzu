import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../core/song_file/song_file_menu.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/focus_only_overlay.dart';
import '../../core/widgets/whole_words.dart';
import 'now_playing_menu_seams.dart';
import 'now_playing_host.dart';
import 'now_playing_mode.dart';
import 'sleep_timer/sleep_timer.dart';
import 'sleep_timer/sleep_timer_sheet.dart';
import 'song_info_sheet.dart';
import 'speed_pitch_badge.dart';
import '../../core/speed_pitch/speed_badge.dart';
import '../../data/playback/speed_pitch_controller.dart';
import '../../data/sound/effects_controller.dart';
import '../../platform/models.dart';
import '../../shared/effects/effects_wording.dart';
import 'speed_pitch_sheet.dart';

/// The ⋮ menu in the head (design `#npMenu`): Show lyrics or Show cover, Speed and pitch,
/// Sleep timer, Suzu on your desk, Song info, Edit tags, Trim song and Save as a song file when the app wires them, and
/// last Delete from phone, as in every song's ⋮ (design §2 "Player ⋮").
class NowPlayingMenuButton extends ConsumerWidget {
  const NowPlayingMenuButton({
    super.key,
    required this.songId,
    required this.mode,
    required this.onToggle,
  });

  final int songId;
  final NowPlayingMode mode;

  /// The button of a view was pressed.
  final ValueChanged<NowPlayingMode> onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Watched, so the playback service has said before the first tap whether a timer runs.
    final isTimerOn = ref.watch(sleepTimerProvider.select((timer) => timer.isOn));
    return IconButton(
      tooltip: l10n.nowPlayingMenuLabel,
      icon: const Icon(AppIcons.moreVert),
      onPressed: () {
        final isLyricsMode = mode == NowPlayingMode.lyrics;
        final seams = ref.read(nowPlayingMenuSeamsProvider);
        final openTagEditor = seams.openTagEditor;
        final openTrimSong = seams.openTrimSong;
        final openDesk = seams.openDesk;
        // What only a library song has is left out for a file opened from another app.
        final isLibrarySong = !isOpenedFile(songId);
        showAppMenu(context, [
          if (isLibrarySong)
            AppMenuItem(
              icon: isLyricsMode ? AppIcons.image : AppIcons.lyrics,
              label: isLyricsMode ? l10n.nowPlayingShowCover : l10n.nowPlayingShowLyrics,
              onSelected: () => onToggle(NowPlayingMode.lyrics),
            ),
          AppMenuItem(
            icon: AppIcons.speed,
            label: l10n.speedPitchTitle,
            onSelected: () => showSpeedPitchSheet(context),
          ),
          AppMenuItem(
            icon: AppIcons.bedtime,
            label: isTimerOn ? l10n.sleepTimerMenuOn : l10n.sleepTimerTitle,
            onSelected: () => showSleepTimerSheet(context),
          ),
          if (openDesk != null)
            AppMenuItem(
              icon: AppIcons.desk,
              label: l10n.deskTitle,
              onSelected: () => openDesk(context),
            ),
          if (isLibrarySong)
            AppMenuItem(
              icon: AppIcons.info,
              label: l10n.nowPlayingSongInfo,
              onSelected: () => showSongInfoSheet(context, songId),
            ),
          if (isLibrarySong && openTagEditor != null)
            AppMenuItem(
              icon: AppIcons.edit,
              label: l10n.tagEditorMenuItem,
              onSelected: () => openTagEditor(context, songId),
            ),
          if (isLibrarySong && openTrimSong != null)
            AppMenuItem(
              icon: AppIcons.contentCut,
              label: l10n.trimSongMenu,
              onSelected: () => openTrimSong(context, songId),
            ),
          if (isLibrarySong) ?songFileMenuItem(context, ref.read(songFileMenuProvider), songId),
          if (isLibrarySong)
            AppMenuItem(
              icon: AppIcons.delete,
              label: l10n.deleteFromPhone,
              onSelected: () => ref.read(deleteSongsProvider)(context, [songId]),
            ),
        ]);
      },
    );
  }
}

/// Close, "Playing from", the speed badge and the [menuButton] (null while nothing plays).
class NowPlayingHead extends ConsumerWidget {
  const NowPlayingHead({super.key, this.menuButton});

  final NowPlayingMenuButton? menuButton;

  /// Spec §4.10 item 1: the head is 56 high, its parts 4 apart (`.np-head { gap: 4px }`).
  static const double _height = 56;
  static const double _gap = AppSpacing.xs;

  /// Above this text size the speed badge goes speed over pitch beside FX.
  static const double _largestBesideScale = 1.3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    // Always shown; "Library" when the queue came from no named list (design default).
    final listName =
        ref.watch(nowPlayingSessionProvider.select((s) => s.listName)) ?? l10n.navLibrary;
    final canOpenList = ref.watch(nowPlayingSessionProvider.select((s) => s.canOpenList));
    final shuffleKind = ref.watch(nowPlayingSessionProvider.select((s) => s.shuffleKind));
    final hasEffects = ref.watch(effectsSummaryProvider.select((summary) => summary.isPlaying));
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > _largestBesideScale;
    final hasSpeed = !ref.watch(speedPitchProvider.select((value) => value.isNormal));
    // Both badges need the width (design `.ch-big .has-fx .np-from`).
    final isFromHidden = isLargeText && hasEffects && hasSpeed;
    // At least 56 high; grows at large text so "Playing from" and the list name never clip.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _height),
      child: Row(
        spacing: _gap,
        children: [
          const NowPlayingCloseButton(),
          Expanded(
            child: Visibility.maintain(
              visible: !isFromHidden,
              child: _OpensPlayingList(
                isEnabled: canOpenList && !isFromHidden,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    WholeWords(
                      child: Text(
                        l10n.nowPlayingPlayingFrom,
                        style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
                    Text(
                      listName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: NowPlayingText.listName.copyWith(color: colors.onSurface),
                    ),
                    if (shuffleKind != ShuffleKind.off) _ShuffleLine(kind: shuffleKind),
                  ],
                ),
              ),
            ),
          ),
          NowPlayingSpeedBadge(
            placeholder: const SizedBox.shrink(),
            isStacked: isLargeText && hasEffects,
          ),
          if (hasEffects) const _EffectsBadge(),
          menuButton ?? const SizedBox(width: AppSizes.iconButton),
        ],
      ),
    );
  }
}

/// Makes "Playing from" and the list name a button that opens the list's page (a playlist, album,
/// folder, label or mix). It looks the same either way.
class _OpensPlayingList extends ConsumerWidget {
  const _OpensPlayingList({required this.isEnabled, required this.child});

  final bool isEnabled;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isEnabled) return child;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => ref.read(nowPlayingHostProvider).openPlayingList(context),
          overlayColor: focusOnlyOverlay(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.iconButton),
            child: child,
          ),
        ),
      ),
    );
  }
}

class NowPlayingCloseButton extends StatelessWidget {
  const NowPlayingCloseButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: () => Navigator.of(context).maybePop(),
    tooltip: AppLocalizations.of(context).nowPlayingClose,
    icon: const Icon(AppIcons.keyboardArrowDown),
  );
}

/// "FX" while effects play: opens "EQ & FX". The mini player has no sign.
class _EffectsBadge extends ConsumerWidget {
  const _EffectsBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final summary = ref.watch(effectsSummaryProvider);
    return SpeedBadge(
      text: l10n.effectsBadge,
      hasIcon: false,
      semanticLabel: l10n.effectsBadgeLabel(EffectsWording(l10n).names(summary)),
      onTap: () => ref.read(nowPlayingHostProvider).openEffects(context),
    );
  }
}

/// The third line under "Playing from": "Shuffle on" or "Shuffle by similarity on" (design
/// 2026-12-05, `.np-shuf`).
class _ShuffleLine extends StatelessWidget {
  const _ShuffleLine({required this.kind});

  final ShuffleKind kind;

  static const double _iconSize = 14;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = context.colors.onSurfaceVariant;
    final isSimilarity = kind == ShuffleKind.similarity;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(isSimilarity ? AppIcons.autoAwesome : AppIcons.shuffle, size: _iconSize, color: color),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            isSimilarity ? l10n.shuffleSimilarityOn : l10n.shuffleOn,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
