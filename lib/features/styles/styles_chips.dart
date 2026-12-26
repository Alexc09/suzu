import 'package:flutter/foundation.dart' show AsyncCallback;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/widgets/min_touch_target.dart';
import 'package:music_player/core/widgets/save_or_tell.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/core/widgets/whole_words.dart';

import 'label_row.dart';
import 'styles_providers.dart';
import 'styles_state.dart';

/// Sizes and timings from the design (tonal-app.css `.chip`; tonal-styles.css `.sty-chips`,
/// `.sty-chip`, `[data-hold-hide]`, `.sty-holdnote`).
abstract final class _ChipSizes {
  static const EdgeInsets blockPadding = EdgeInsets.fromLTRB(
    20,
    StylesChipBlock.top,
    20,
    AppSpacing.sm,
  );
  static const double sidePadding = 14;
  static const double iconStartPadding = 10;
  static const double gap = 6;
  static const double icon = 18;
  static const double noteIcon = 18;
  static const double noteGap = 10;
  static const EdgeInsets notePadding = EdgeInsets.fromLTRB(20, 4, 20, 8);

  /// How far a held chip shrinks, and the hide's fade-out.
  static const double heldScale = 0.9;
  static const double goneScale = 0.5;
  static const double firedOpacity = 0.6;
  static const Duration holdTime = Duration(milliseconds: 500);
  static const Duration fadeOut = Duration(milliseconds: 200);
}

/// The chips under "Languages sung" (hold one to hide it) and "Moods and instruments", 8 dp
/// apart with 20 dp sides.
class StylesChipBlock extends StatelessWidget {
  const StylesChipBlock({super.key, required this.children});
  final List<Widget> children;

  /// Room above the chips for the first row's touch areas: part of the title's 12 below it.
  static const double top = AppSpacing.sm;

  @override
  Widget build(BuildContext context) => MinTouchTargetArea(
    child: Padding(
      padding: _ChipSizes.blockPadding,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [for (final chip in children) MinTouchTarget(child: chip)],
      ),
    ),
  );
}

/// "Hold a language to hide it." under the language chips.
class HoldToHideNote extends StatelessWidget {
  const HoldToHideNote({super.key});

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;
    return Padding(
      padding: _ChipSizes.notePadding,
      child: Row(
        children: [
          Icon(AppIcons.touchApp, size: _ChipSizes.noteIcon, color: color),
          const SizedBox(width: _ChipSizes.noteGap),
          Expanded(
            child: Text(
              AppLocalizations.of(context).stylesHoldToHide,
              style: context.appText.note.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// The chip's look: outlined, 32 dp high, name then a small muted count.
class _ChipFace extends StatelessWidget {
  const _ChipFace({required this.name, required this.count, this.icon, this.isHeld = false});

  final String name;
  final int count;
  final IconData? icon;

  /// Shown with a fill instead of shrinking when animations are off.
  final bool isHeld;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
      padding: EdgeInsetsDirectional.only(
        start: icon == null ? _ChipSizes.sidePadding : _ChipSizes.iconStartPadding,
        end: _ChipSizes.sidePadding,
      ),
      decoration: BoxDecoration(
        color: isHeld ? colors.surfaceContainerHigh : null,
        border: Border.all(color: colors.outline),
        borderRadius: AppRadii.chipRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: _ChipSizes.icon, color: colors.onSurfaceVariant),
            const SizedBox(width: _ChipSizes.gap),
          ],
          Flexible(
            child: WholeWords(
              child: Text(name, style: textTheme.bodyMedium?.copyWith(color: colors.onSurface)),
            ),
          ),
          const SizedBox(width: _ChipSizes.gap),
          Text(
            '$count',
            style: textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontFeatures: AppFonts.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}

/// A Mood or Instrument chip: icon, name and song count. Screen readers also hear the kind, so
/// the mood Acoustic is told from a style.
class StylesTagChip extends StatelessWidget {
  const StylesTagChip({
    super.key,
    required this.label,
    required this.isAnalysing,
    required this.onTap,
  });

  final LabelWithCount label;
  final bool isAnalysing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final key = label.key;
    final name = labelName(l10n, key);
    return Semantics(
      button: true,
      label: l10n.stylesTagChipLabel(
        name,
        labelKindText(l10n, key.kind),
        labelSongCountText(l10n, label.songCount, isAnalysing: isAnalysing),
      ),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _ChipFace(name: name, count: label.songCount, icon: labelIcon(key.kind)),
      ),
    );
  }
}

/// What a hold-to-hide does once it fires: the Undo may come before or after the hide is saved.
class _HideRun {
  bool isUndone = false;
  AsyncCallback? undoHide;
}

/// A language chip on the Styles tab: a tap opens the language page; holding it 500 ms shrinks
/// it, shows "Hid “Latin”. Its 3 songs stay." with Undo, and on release fades it out and hides
/// the language (design tonal-styles.js "hold a language chip to hide it").
class LanguageHoldChip extends ConsumerStatefulWidget {
  const LanguageHoldChip({super.key, required this.label, required this.onTap});

  final LabelWithCount label;
  final VoidCallback onTap;

  @override
  ConsumerState<LanguageHoldChip> createState() => _LanguageHoldChipState();
}

class _LanguageHoldChipState extends ConsumerState<LanguageHoldChip> {
  bool _isHeld = false;
  _HideRun? _run;
  bool _isGone = false;

  void _fire() {
    final l10n = AppLocalizations.of(context);
    final key = widget.label.key;
    final run = _run = _HideRun();
    setState(() {});
    showAppSnackBar(
      context,
      message: l10n.stylesHidLanguage(labelName(l10n, key), widget.label.songCount),
      onUndo: () {
        run.isUndone = true;
        if (mounted) setState(() => _run = null);
        return run.undoHide?.call();
      },
    );
  }

  Future<void> _finish() async {
    final run = _run;
    if (run == null) return;
    // The page may close during the fade.
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(stylesActionsProvider);
    final key = widget.label.key;
    if (!AppMotion.isReduced(context)) {
      setState(() => _isGone = true);
      await Future<void>.delayed(_ChipSizes.fadeOut);
    }
    if (run.isUndone) {
      if (mounted) setState(() => _isGone = false);
      return;
    }
    final undoHide = await saveOrTellOn(messenger, () => actions.hide(key));
    if (undoHide == null) {
      if (mounted) {
        setState(() {
          _isGone = false;
          _run = null;
        });
      }
      return;
    }
    run.undoHide = undoHide;
    if (run.isUndone) await undoOrTell(PageMessagePlace(messenger), undoHide);
  }

  /// A screen reader's long press: hide at once, with the same message and Undo.
  void _hideNow() {
    _fire();
    _finish();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isReduced = AppMotion.isReduced(context);
    final hasFired = _run != null;
    final scale = _isGone
        ? _ChipSizes.goneScale
        : (_isHeld || hasFired) && !isReduced
        ? _ChipSizes.heldScale
        : 1.0;
    final name = labelName(l10n, widget.label.key);
    return Semantics(
      button: true,
      label: l10n.libraryChipCount(name, widget.label.songCount),
      hint: l10n.stylesHoldToHide,
      excludeSemantics: true,
      onLongPress: _hideNow,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _isHeld = true),
        onTapCancel: () {
          if (!hasFired) setState(() => _isHeld = false);
        },
        onTapUp: (_) => setState(() => _isHeld = false),
        onLongPress: _fire,
        onLongPressEnd: (_) {
          setState(() => _isHeld = false);
          _finish();
        },
        child: AnimatedOpacity(
          opacity: _isGone ? 0 : (hasFired ? _ChipSizes.firedOpacity : 1),
          duration: isReduced ? Duration.zero : _ChipSizes.fadeOut,
          child: AnimatedScale(
            scale: scale,
            duration: isReduced
                ? Duration.zero
                : _isGone
                ? _ChipSizes.fadeOut
                : _isHeld && !hasFired
                ? _ChipSizes.holdTime
                : Duration.zero,
            curve: const Cubic(0.3, 0, 0.2, 1),
            child: _ChipFace(
              name: name,
              count: widget.label.songCount,
              isHeld: isReduced && (_isHeld || hasFired),
            ),
          ),
        ),
      ),
    );
  }
}
