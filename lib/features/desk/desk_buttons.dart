import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/oklch.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/whole_words.dart';

/// The same on every scene and in every theme of the app: the design's own colours.
final Color _content = oklch(0.96, 0, 0);
final Color _playFill = oklch(0.96, 0, 0);
final Color _playIcon = oklch(0.17, 0, 0);
final Color _nightOnFill = oklch(0.8, 0.08, 75);
final Color _nightOnIcon = oklch(0.2, 0.03, 60);

const double _pillRadius = 999;

/// CSS `brightness(.62)`.
const double _nightBrightness = 0.62;

/// [color] as it shows at night. The colours themselves get darker: a filter over all buttons is a
/// layer of its own, and some phones draw that with jagged edges.
Color _dimmed(Color color, {required bool isNight}) => isNight
    ? color.withValues(
        red: color.r * _nightBrightness,
        green: color.g * _nightBrightness,
        blue: color.b * _nightBrightness,
      )
    : color;

/// What the buttons over a scene do.
@immutable
class DeskCommands {
  const DeskCommands({
    required this.close,
    required this.toggleNight,
    required this.openScenes,
    required this.playPause,
    required this.next,
    required this.previous,
    required this.stay,
  });

  final VoidCallback close;
  final VoidCallback toggleNight;
  final VoidCallback openScenes;
  final VoidCallback playPause;
  final VoidCallback next;
  final VoidCallback previous;

  /// A tap between the buttons: they stay, as after any press.
  final VoidCallback stay;
}

/// Everything that lies over a scene: the top row, the hint and the controls. Hidden, nothing of it
/// can be touched, focused or read.
class DeskButtons extends StatelessWidget {
  const DeskButtons({
    super.key,
    required this.isShown,
    required this.isUnderSheet,
    required this.fade,
    required this.sceneName,
    required this.sceneIndex,
    required this.sceneCount,
    required this.isNight,
    required this.isPlaying,
    required this.isUpright,
    required this.hasHint,
    this.hasControls = true,
    required this.commands,
  });

  final bool isShown;

  /// Then only the top row is left, which shows above the sheet.
  final bool isUnderSheet;
  final Duration fade;
  final String sceneName;
  final int sceneIndex;
  final int sceneCount;
  final bool isNight;
  final bool isPlaying;
  final bool isUpright;
  final bool hasHint;

  /// False when the scene has Previous, Play and Next itself.
  final bool hasControls;
  final DeskCommands commands;

  /// Between a camera hole or a rounded corner and the buttons.
  static const double _gapToCutout = 4;

  @override
  Widget build(BuildContext context) {
    final cutouts = MediaQuery.paddingOf(context);
    double clear(double design, double cutout) =>
        cutout == 0 ? design : math.max(design, cutout + _gapToCutout);
    final side = isUpright ? 14.0 : 18.0;
    return IgnorePointer(
      ignoring: !isShown,
      child: ExcludeFocus(
        excluding: !isShown,
        child: ExcludeSemantics(
          excluding: !isShown,
          child: AnimatedOpacity(
            opacity: isShown ? 1 : 0,
            duration: fade,
            child: Stack(
              children: [
                Positioned(
                  left: clear(side, cutouts.left),
                  right: clear(side, cutouts.right),
                  top: clear(isUpright ? 22 : 14, cutouts.top),
                  child: _TopRow(
                    sceneName: sceneName,
                    sceneIndex: sceneIndex,
                    sceneCount: sceneCount,
                    isNight: isNight,
                    commands: commands,
                  ),
                ),
                if (hasHint && !isUnderSheet)
                  Positioned(
                    left: side,
                    right: side,
                    bottom: isUpright ? 148 : 120,
                    // A part of the scene under it can still be touched.
                    child: IgnorePointer(
                      child: Center(child: _Hint(isNight: isNight)),
                    ),
                  ),
                if (hasControls && !isUnderSheet)
                  Positioned(
                    left: side,
                    right: side,
                    bottom: clear(isUpright ? 38 : 18, cutouts.bottom),
                    child: Center(
                      child: _Controls(isPlaying: isPlaying, isNight: isNight, commands: commands),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Close, the scene's name, Night and Scenes.
class _TopRow extends StatelessWidget {
  const _TopRow({
    required this.sceneName,
    required this.sceneIndex,
    required this.sceneCount,
    required this.isNight,
    required this.commands,
  });

  final String sceneName;
  final int sceneIndex;
  final int sceneCount;
  final bool isNight;
  final DeskCommands commands;

  static const double _nameMaxWidth = 220;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      spacing: 8,
      children: [
        _RoundButton(
          icon: AppIcons.close,
          label: l10n.deskClose,
          isNight: isNight,
          onPressed: commands.close,
        ),
        Expanded(
          child: Center(
            // As wide for every scene, so that it stays still while swiping.
            child: SizedBox(
              width: _nameMaxWidth,
              child: _SceneName(
                name: sceneName,
                index: sceneIndex,
                count: sceneCount,
                isNight: isNight,
              ),
            ),
          ),
        ),
        _RoundButton(
          icon: AppIcons.bedtime,
          label: l10n.deskNight,
          isNight: isNight,
          isOn: isNight,
          onPressed: commands.toggleNight,
        ),
        _RoundButton(
          icon: AppIcons.gridView,
          label: l10n.deskChooseScene,
          isNight: isNight,
          onPressed: commands.openScenes,
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.isNight,
    required this.onPressed,
    this.isOn,
  });

  final IconData icon;
  final String label;
  final bool isNight;
  final VoidCallback onPressed;

  /// Null for a button that turns nothing on or off.
  final bool? isOn;

  static const double _size = 48;
  static const double _iconSize = 24;

  @override
  Widget build(BuildContext context) {
    final isLit = isOn ?? false;
    return MergeSemantics(
      child: Semantics(
        enabled: isOn == null ? null : true,
        toggled: isOn,
        child: SizedBox.square(
          dimension: _size,
          child: GlassPane(
            kind: GlassKind.playerControls,
            radius: _size / 2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isLit ? _dimmed(_nightOnFill, isNight: isNight) : null,
              ),
              child: IconButton(
                onPressed: onPressed,
                tooltip: label,
                padding: EdgeInsets.zero,
                icon: Icon(
                  icon,
                  size: _iconSize,
                  fill: isLit ? 1 : 0,
                  color: _dimmed(isLit ? _nightOnIcon : _content, isNight: isNight),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The name of the scene, with a dot for each scene under it.
class _SceneName extends StatelessWidget {
  const _SceneName({
    required this.name,
    required this.index,
    required this.count,
    required this.isNight,
  });

  final String name;
  final int index;
  final int count;
  final bool isNight;

  static const double _dot = 6;
  static const double _currentDotWidth = 16;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$name, ${AppLocalizations.of(context).deskSceneOf(index + 1, count)}',
    excludeSemantics: true,
    child: GlassPane(
      kind: GlassKind.playerControls,
      radius: _pillRadius,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            WholeWords.oneLine(
              child: Text(
                name,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: AppFonts.display,
                  fontFamilyFallback: AppFonts.displayFallback,
                  fontSize: 15,
                  height: 1.2,
                  fontWeight: AppFontWeights.semiBoldPlus,
                  color: _dimmed(_content, isNight: isNight),
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 5,
              children: [
                for (var i = 0; i < count; i++)
                  Container(
                    width: i == index ? _currentDotWidth : _dot,
                    height: _dot,
                    decoration: BoxDecoration(
                      color: _dimmed(
                        Colors.white,
                        isNight: isNight,
                      ).withValues(alpha: i == index ? 0.95 : 0.35),
                      borderRadius: BorderRadius.circular(_dot / 2),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _Hint extends StatelessWidget {
  const _Hint({required this.isNight});

  final bool isNight;

  @override
  Widget build(BuildContext context) => GlassPane(
    kind: GlassKind.playerControls,
    radius: _pillRadius,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 16),
      // One line, also with large text.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          AppLocalizations.of(context).deskSwipeHint,
          maxLines: 1,
          style: TextStyle(
            fontFamily: AppFonts.body,
            fontSize: 14,
            height: 1.2,
            fontWeight: FontWeight.w500,
            color: _dimmed(_content, isNight: isNight),
          ),
        ),
      ),
    ),
  );
}

/// Previous, Play or Pause, Next.
class _Controls extends StatelessWidget {
  const _Controls({required this.isPlaying, required this.isNight, required this.commands});

  final bool isPlaying;
  final bool isNight;
  final DeskCommands commands;

  static const double _skipSize = 60;
  static const double _skipIconSize = 34;
  static const double _playSize = 76;
  static const double _playIconSize = 44;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget skip(IconData icon, String label, VoidCallback onPressed) => SizedBox.square(
      dimension: _skipSize,
      child: IconButton(
        onPressed: onPressed,
        tooltip: label,
        padding: EdgeInsets.zero,
        icon: Icon(
          icon,
          size: _skipIconSize,
          fill: 1,
          color: _dimmed(_content, isNight: isNight),
        ),
      ),
    );
    return GestureDetector(
      onTap: commands.stay,
      excludeFromSemantics: true,
      child: GlassPane(
        kind: GlassKind.playerControls,
        radius: _pillRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              skip(AppIcons.skipPrevious, l10n.previous, commands.previous),
              Semantics(
                button: true,
                label: isPlaying ? l10n.pause : l10n.play,
                excludeSemantics: true,
                onTap: commands.playPause,
                child: Pressable(
                  onTap: commands.playPause,
                  borderRadius: BorderRadius.circular(_playSize / 2),
                  child: Container(
                    width: _playSize,
                    height: _playSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _dimmed(_playFill, isNight: isNight),
                    ),
                    child: Icon(
                      isPlaying ? AppIcons.pause : AppIcons.playArrow,
                      size: _playIconSize,
                      fill: 1,
                      color: _dimmed(_playIcon, isNight: isNight),
                    ),
                  ),
                ),
              ),
              skip(AppIcons.skipNext, l10n.next, commands.next),
            ],
          ),
        ),
      ),
    );
  }
}
