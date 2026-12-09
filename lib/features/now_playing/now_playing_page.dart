import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/settings/colours_follow_song.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/song_cover.dart';
import '../../data/chords/chords_settings.dart';
import 'chords/chords_view_model.dart';
import 'now_playing_background.dart';
import 'now_playing_body.dart';
import 'now_playing_gaps.dart';
import 'now_playing_head.dart';
import 'now_playing_mode.dart';
import 'now_playing_view_model.dart';
import 'opening/now_playing_route.dart';
import 'opening/opening_part.dart';
import 'snack_bar_place.dart';

/// Now playing (spec §4.10): the big cover, its lyrics and chords, and the ⋮ menu.
class NowPlayingPage extends ConsumerStatefulWidget {
  const NowPlayingPage({super.key, this.startsInLyrics = false, this.startsInChords = false});

  /// Opens in lyrics mode (a Lyrics result in Search).
  final bool startsInLyrics;

  /// Opens with the chords (a tap on the notification "Analysing chords").
  final bool startsInChords;

  /// The cover flies out of the mini player while the page fades in (see [NowPlayingRoute]).
  static Route<void> route({bool startsInLyrics = false, bool startsInChords = false}) =>
      NowPlayingRoute(
        builder: (_) =>
            NowPlayingPage(startsInLyrics: startsInLyrics, startsInChords: startsInChords),
      );

  @override
  ConsumerState<NowPlayingPage> createState() => _NowPlayingPageState();
}

class _NowPlayingPageState extends ConsumerState<NowPlayingPage> {
  /// What the quick actions Lyrics and Chords picked.
  late NowPlayingMode _pickedMode = widget.startsInLyrics
      ? NowPlayingMode.lyrics
      : widget.startsInChords
      ? NowPlayingMode.chords
      : NowPlayingMode.cover;

  /// The chords can be switched off while the page is open behind Settings.
  NowPlayingMode get _mode =>
      _pickedMode == NowPlayingMode.chords && !ref.read(chordsSettingsProvider).isOn
      ? NowPlayingMode.cover
      : _pickedMode;

  void _onToggle(int songId, NowPlayingMode mode) {
    setState(() => _pickedMode = _mode.toggled(mode));
    if (_pickedMode == NowPlayingMode.chords) {
      ref.read(songChordActionsProvider).open(songId);
    }
  }

  /// Where the cover and the lyrics or chords are on screen; Now playing's snackbars float over
  /// them.
  Rect? _coverRect;
  Rect? _paneRect;

  /// Where the page's Scaffold is on screen; the snackbar margin counts from it.
  Rect? _pageRect;

  /// While the page is pulled down its messages move with it, so nothing needs a new place.
  bool get _isDragged => NowPlayingOpening.maybeOf(context)?.drag.isActive ?? false;

  void _onPageRect(Rect rect) {
    if (mounted && !_isDragged && rect != _pageRect) setState(() => _pageRect = rect);
  }

  void _onCoverRect(Rect rect) {
    if (mounted && !_isDragged && rect != _coverRect) setState(() => _coverRect = rect);
  }

  void _onPaneRect(Rect rect) {
    if (mounted && !_isDragged && rect != _paneRect) setState(() => _paneRect = rect);
  }

  /// Grey words are darker here, because the cover shows through behind them (tonal-liquid.css
  /// `.lq .player { --muted }`).
  static const double _mutedTextShare = 0.88;

  static ThemeData _withDarkerGrey(ThemeData theme) {
    final colors = theme.colorScheme;
    return theme.copyWith(
      colorScheme: colors.copyWith(
        onSurfaceVariant: Color.lerp(colors.surface, colors.onSurface, _mutedTextShare),
      ),
    );
  }

  /// The theme with Now playing's snackbar place (see [nowPlayingSnackBarMargin]).
  ThemeData _themeWithSnackBarPlace(BuildContext context, ThemeData theme) {
    final art = _mode == NowPlayingMode.cover ? _coverRect : _paneRect;
    final page = _pageRect;
    if (art == null || page == null) return theme;
    final base = theme.snackBarTheme.insetPadding ?? EdgeInsets.zero;
    return theme.copyWith(
      snackBarTheme: theme.snackBarTheme.copyWith(
        insetPadding: nowPlayingSnackBarMargin(
          art: art,
          page: page,
          media: MediaQuery.of(context),
          base: base.resolve(Directionality.of(context)),
        ),
      ),
    );
  }

  /// Dragging down at the top of the page pulls it down; far enough or fast enough closes it.
  bool _onScroll(ScrollNotification notification) {
    final drag = NowPlayingOpening.maybeOf(context)?.drag;
    if (drag == null) return false;
    if (notification is OverscrollNotification &&
        notification.dragDetails != null &&
        (notification.overscroll < 0 || drag.isActive)) {
      drag.moveBy(-notification.overscroll);
    } else if (notification is ScrollEndNotification && drag.isActive) {
      final velocity = notification.dragDetails?.primaryVelocity ?? 0;
      if (drag.offset > AppGestures.nowPlayingCloseDistance ||
          velocity > AppGestures.nowPlayingCloseVelocity) {
        // Also with the lyrics or chords, where Back would only go back to the cover.
        Navigator.of(context).pop();
      } else {
        drag.springBack(isReduced: AppMotion.isReduced(context));
      }
    }
    return false;
  }

  /// A drag down moves the page, so the page must not stretch as well.
  bool _onOverscroll(OverscrollIndicatorNotification notification) {
    if (notification.leading) notification.disallowIndicator();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final songId = ref.watch(nowPlayingSongIdProvider);
    ref.watch(chordsSettingsProvider.select((settings) => settings.isOn));
    final hasCoverBehind = songId != null && ref.watch(coloursFollowSongProvider);
    // Back from the lyrics or the chords goes back to the cover first, as Queue and Sound go back to Now playing
    // (review R2-E02).
    return PopScope(
      canPop: _mode == NowPlayingMode.cover,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _pickedMode = NowPlayingMode.cover);
      },
      child: Theme(
        data: _themeWithSnackBarPlace(context, _withDarkerGrey(Theme.of(context))),
        child: RectReporter(
          onRect: _onPageRect,
          // Around the Scaffold, because messages are glass too.
          child: GlassScope(
            child: Scaffold(
              // Inside the Scaffold: messages have the app's colours, like sheets and menus.
              body: Theme(
                data: _withDarkerGrey(NowPlayingTheme.of(context)),
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: NotificationListener<OverscrollIndicatorNotification>(
                    onNotification: _onOverscroll,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        NowPlayingBackground(art: hasCoverBehind ? _art(songId) : null),
                        SafeArea(child: songId == null ? const _NothingPlaying() : _body(songId)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(int songId) => NowPlayingBody(
    songId: songId,
    mode: _mode,
    onToggle: (mode) => _onToggle(songId, mode),
    onCoverRect: _onCoverRect,
    onPaneRect: _onPaneRect,
  );

  CoverArt _art(int songId) {
    final details = ref.watch(nowPlayingSongProvider(songId)).value;
    return CoverArt(
      seedKey: '$songId',
      title: details?.song.title ?? '',
      artworkBytes: details?.artwork,
    );
  }
}

class _NothingPlaying extends StatelessWidget {
  const _NothingPlaying();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: NowPlayingGaps.pageSide),
    child: Column(
      children: [
        const NowPlayingHead(),
        Expanded(
          child: Center(
            child: EmptyState(
              icon: AppIcons.musicNote,
              title: AppLocalizations.of(context).nowPlayingNothing,
            ),
          ),
        ),
      ],
    ),
  );
}
