import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/undo_snackbar.dart';
import 'playlists_actions.dart';

/// A row of the Playlists tab: holding it for 450 ms (or a right-click) opens a menu, as it has no
/// ⋮. The menu comes out of the whole row and stands under it, wherever the finger is (design
/// tonal-plmenu.js `openMenu`). [cover] is the button over its cover, [coverStart] from the row's start.
class HoldMenu extends StatelessWidget {
  const HoldMenu({
    super.key,
    required this.entries,
    required this.child,
    this.cover,
    this.coverStart = 0,
  });

  /// Read when the menu opens. An empty list opens nothing.
  final List<AppMenuEntry> Function(BuildContext context) entries;
  final Widget child;
  final CoverPlayButton? cover;
  final double coverStart;

  @override
  Widget build(BuildContext context) {
    void open() {
      final choices = entries(context);
      if (choices.isEmpty) return;
      Feedback.forLongPress(context);
      showAppMenu(context, choices);
    }

    final cover = this.cover;
    return RawGestureDetector(
      excludeFromSemantics: true,
      gestures: {
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(duration: AppMotion.selectionLongPress),
              (recognizer) => recognizer.onLongPress = open,
            ),
        TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
          TapGestureRecognizer.new,
          (recognizer) => recognizer.onSecondaryTap = open,
        ),
      },
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          MergeSemantics(
            child: Semantics(
              onLongPress: open,
              onLongPressHint: AppLocalizations.of(context).playlistsOpenMenu,
              child: child,
            ),
          ),
          if (cover != null) PositionedDirectional(start: coverStart, child: cover),
        ],
      ),
    );
  }
}

/// A tap on a playlist's cover: plays [songIds] from the first and says so.
void playWholePlaylist(
  BuildContext context,
  PlaySongsCallback play,
  List<int> songIds, {
  required String name,
  required ListSource source,
  required int listId,
}) {
  final l10n = AppLocalizations.of(context);
  if (songIds.isEmpty) {
    showAppSnackBar(context, message: l10n.playlistsNoSongsIn(name));
    return;
  }
  play(songIds, listName: name, source: source, listId: listId);
  showAppSnackBar(context, message: l10n.playlistsPlaying(name));
}

/// The invisible button over a playlist's cover (design `.pm-cover`): it plays the playlist, and
/// shows a round play sign while pressed, pointed at or focused.
class CoverPlayButton extends StatefulWidget {
  const CoverPlayButton({super.key, required this.name, required this.size, required this.onPlay});

  final String name;
  final Size size;
  final VoidCallback onPlay;

  @override
  State<CoverPlayButton> createState() => _CoverPlayButtonState();
}

class _CoverPlayButtonState extends State<CoverPlayButton> {
  final WidgetStatesController _states = WidgetStatesController();

  static const Duration _signFade = Duration(milliseconds: 200);
  static const double _radius = 14;
  static const double _signSize = 36;
  static const double _iconSize = 24;
  static const double _signAlpha = 0.82;
  static const double _focusWidth = 3;

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: AppLocalizations.of(context).playlistsPlay(widget.name),
        child: SizedBox.fromSize(
          size: widget.size,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: widget.onPlay,
              statesController: _states,
              borderRadius: BorderRadius.circular(_radius),
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              child: ValueListenableBuilder(
                valueListenable: _states,
                builder: (context, states, sign) => DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(_radius),
                    border: states.contains(WidgetState.focused)
                        ? Border.all(color: colors.primary, width: _focusWidth)
                        : null,
                  ),
                  child: AnimatedOpacity(
                    duration: AppMotion.isReduced(context) ? Duration.zero : _signFade,
                    opacity: states.isEmpty ? 0 : 1,
                    child: sign,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: _signSize,
                    height: _signSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.surface.withValues(alpha: _signAlpha),
                      boxShadow: context.appColors.shadows,
                    ),
                    child: Icon(
                      AppIcons.playArrow,
                      fill: 1,
                      size: _iconSize,
                      color: colors.primary,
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
}
