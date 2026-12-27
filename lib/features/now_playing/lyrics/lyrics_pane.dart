import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/double_tap_guard.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/save_or_tell.dart';
import '../../../core/widgets/sheet_message.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/lyrics/lyrics_models.dart';
import '../../../data/lyrics/lyrics_settings.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../chords/chords_view_model.dart';
import '../chords/shown_chords.dart';
import 'icon_if_room.dart';
import 'lyrics_edge_fade.dart';
import 'lyrics_view_model.dart';
import 'synced_lyrics_view.dart';

/// The middle of Now playing in lyrics mode (design `#npLyricsPane`, `renderLyrics`): synced
/// lyrics, a still list of lyrics without timing, or "No lyrics for this song" with the online
/// lookup states. A source line "Lyrics from LRCLIB" with "Wrong lyrics" sits under lyrics found
/// online.
class LyricsPane extends ConsumerWidget {
  const LyricsPane({super.key, required this.songId});

  final int songId;

  /// "With chords": as the chords view names them, with pitch and capo. Null: without.
  ShownChords? _chords(WidgetRef ref) {
    final settings = ref.watch(chordsSettingsProvider);
    final timeline = ref.watch(lyricsChordsProvider(songId));
    if (timeline == null || !settings.isWithLyrics) return null;
    return ShownChords(
      timeline: timeline,
      settings: settings,
      // A record pitch (−2.81) is heard as the nearest key.
      pitchSemitones: ref.watch(speedPitchProvider.select((v) => v.pitchHeard.round())),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(lyricsSettingsProvider);
    final view = ref.watch(lyricsViewProvider(songId));
    return Semantics(
      container: true,
      label: l10n.nowPlayingLyrics,
      child: switch (view) {
        AsyncData(value: LyricsShown(:final lyrics, :final isFromLrclib)) => Column(
          children: [
            Expanded(
              child: switch (lyrics) {
                SyncedLyrics() => SyncedLyricsView(
                  key: ValueKey(lyrics),
                  lyrics: lyrics,
                  showsTranslation: settings.showsTranslation,
                  isKaraokeOn: settings.isKaraokeWordByWord,
                  chords: _chords(ref),
                ),
                PlainLyrics() => _PlainLyricsList(lyrics: lyrics),
              },
            ),
            if (isFromLrclib)
              _SourceLine(
                songId: songId,
                text: lyrics.isSynced ? l10n.lyricsFromLrclib : l10n.lyricsFromLrclibUntimed,
              ),
          ],
        ),
        AsyncData(value: LyricsMissing(:final lookup)) => _NoLyrics(
          songId: songId,
          lookup: settings.isOnlineLookupOn ? lookup : null,
        ),
        // A song that can't be read shows as one without lyrics; nothing to retry.
        AsyncError() => const _NoLyrics(songId: null, lookup: null),
        _ => const SizedBox.expand(),
      },
    );
  }
}

/// Lyrics without timing (design `.lyr-list.still`): nothing lights up and nothing scrolls by
/// itself. An empty line is a verse break.
class _PlainLyricsList extends StatelessWidget {
  const _PlainLyricsList({required this.lyrics});

  final PlainLyrics lyrics;

  static const double _verseBreak = 18;
  static const EdgeInsets _listPadding = EdgeInsets.fromLTRB(16, 12, 16, 28);
  static const EdgeInsets _linePadding = EdgeInsets.symmetric(horizontal: 12, vertical: 6);

  @override
  Widget build(BuildContext context) {
    final style = AppLyricsText.plainLine.copyWith(color: context.colors.onSurface);
    return NotificationListener<ScrollNotification>(
      // The lyrics scroll on their own: a drag here never pulls Now playing down.
      onNotification: (_) => true,
      child: LyricsEdgeFade(
        isStill: true,
        child: ListView.builder(
          padding: _listPadding,
          itemCount: lyrics.lines.length,
          itemBuilder: (context, index) {
            final line = lyrics.lines[index];
            return line.isEmpty
                ? const SizedBox(height: _verseBreak)
                : Padding(
                    padding: _linePadding,
                    child: Text(line, style: style),
                  );
          },
        ),
      ),
    );
  }
}

/// "Lyrics from LRCLIB" (design `.lyr-src`) and "Wrong lyrics", below it when there is no room beside.
class _SourceLine extends ConsumerWidget {
  const _SourceLine({required this.songId, required this.text});

  final int songId;
  final String text;

  static const double _iconSize = 15;
  static const double _buttonSidePadding = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = context.colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.cloudDone, size: _iconSize, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(text, style: AppLyricsText.sourceLine.copyWith(color: color)),
              ),
            ],
          ),
          TextButton(
            onPressed: () => _refuse(context, ref),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, AppSizes.minTouchTarget),
              padding: const EdgeInsets.symmetric(horizontal: _buttonSidePadding),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: context.appText.note.copyWith(fontWeight: FontWeight.w600),
            ),
            child: Text(AppLocalizations.of(context).lyricsWrong, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }

  Future<void> _refuse(BuildContext context, WidgetRef ref) async {
    DoubleTapGuard.ignoreSecondTap(context);
    final viewModel = ref.read(lyricsViewProvider(songId).notifier);
    // This line goes with the lyrics, before the message comes.
    final place = messagePlaceOf(context);
    final refused = await saveOrTell(context, () async => (undo: await viewModel.refuseLyrics()));
    final undo = refused?.undo;
    final l10n = place.l10n;
    if (undo == null || l10n == null) return;
    place.show(message: l10n.lyricsRemoved, onUndo: undo);
  }
}

/// "No lyrics for this song" (design `.lyr-none`). [lookup] is null while online lyrics are
/// off ("Turn on online lyrics"); [songId] is null when nothing can be looked up.
class _NoLyrics extends ConsumerWidget {
  const _NoLyrics({required this.songId, required this.lookup});

  final int? songId;
  final OnlineLookup? lookup;

  static const double _iconSize = 40;
  static const double _maxWidth = 340;
  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 32, vertical: AppSpacing.sm);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final note = AppLyricsText.note.copyWith(color: colors.onSurfaceVariant);
    final songId = this.songId;
    final viewModel = songId == null ? null : ref.read(lyricsViewProvider(songId).notifier);
    final List<Widget> parts = switch (lookup) {
      _ when viewModel == null => const [],
      null => [
        Text(l10n.lyricsOnlineNote, style: note, textAlign: TextAlign.center),
        PillButton(
          label: l10n.lyricsTurnOnOnline,
          icon: AppIcons.travelExplore,
          style: PillButtonStyle.tonal,
          onPressed: () => _turnOnOnline(context, ref),
        ),
      ],
      OnlineLookup.notSearched => [
        Text(l10n.lyricsSearchesNote, style: note, textAlign: TextAlign.center),
        PillButton(
          label: l10n.lyricsFindOnline,
          icon: AppIcons.travelExplore,
          onPressed: viewModel.findOnline,
        ),
      ],
      OnlineLookup.searching => [
        _Status(
          icon: const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          text: l10n.lyricsSearching,
        ),
      ],
      OnlineLookup.notFound || OnlineLookup.instrumental => [
        _Status(
          icon: const Icon(AppIcons.searchOff, size: 20),
          text: lookup == OnlineLookup.instrumental
              ? l10n.lyricsInstrumentalOnLrclib
              : l10n.lyricsNotOnLrclib,
        ),
        PillButton(
          label: l10n.lyricsSearchAgain,
          icon: AppIcons.refresh,
          style: PillButtonStyle.outline,
          onPressed: () => viewModel.findOnline(isAgain: true),
        ),
      ],
      OnlineLookup.noInternet || OnlineLookup.unreachable => [
        _Status(
          icon: Icon(
            lookup == OnlineLookup.noInternet ? AppIcons.wifiOff : AppIcons.cloudOff,
            size: 20,
          ),
          text: lookup == OnlineLookup.noInternet ? l10n.lyricsNoInternet : l10n.lyricsUnreachable,
        ),
        PillButton(
          label: l10n.lyricsTryAgain,
          icon: AppIcons.refresh,
          style: PillButtonStyle.outline,
          // The failed lookup may have been a "Search again": repeat it as one.
          onPressed: () => viewModel.findOnline(isAgain: true),
        ),
      ],
    };
    return NotificationListener<ScrollNotification>(
      onNotification: (_) => true,
      child: LayoutBuilder(
        builder: (context, constraints) => Center(
          child: SingleChildScrollView(
            padding: _padding,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: IconIfRoom(
                room: constraints.maxHeight - _padding.vertical,
                gap: 10,
                icon: Icon(AppIcons.lyrics, size: _iconSize, color: colors.primary),
                words: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.lyricsNone,
                      textAlign: TextAlign.center,
                      style: AppLyricsText.noneTitle.copyWith(color: colors.onSurface),
                    ),
                    for (final part in parts) ...[
                      SizedBox(height: part is PillButton ? 16 : 10),
                      part,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// "Turn on online lyrics": turns the setting on, with Undo (spec §4.10).
  void _turnOnOnline(BuildContext context, WidgetRef ref) {
    final settings = ref.read(lyricsSettingsProvider.notifier);
    settings.setOnlineLookup(true);
    showAppSnackBar(
      context,
      message: AppLocalizations.of(context).lyricsOnlineOnSnack,
      onUndo: () => settings.setOnlineLookup(false),
    );
  }
}

/// A status line of the online lookup (design `.lyr-n-status`), announced when it changes.
class _Status extends StatelessWidget {
  const _Status({required this.icon, required this.text});

  final Widget icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;
    return Semantics(
      liveRegion: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
        child: IconTheme.merge(
          data: IconThemeData(color: color),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(width: 10),
              Flexible(
                child: Text(text, style: AppLyricsText.note.copyWith(color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
