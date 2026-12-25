import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/glass.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/song_file/song_file_seam.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/whole_words.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../shared/effects/effects_wording.dart';
import 'own_sounds_view.dart';
import 'quiet_button.dart';

/// "Effects", what is on, the switch and Save (no Clear: the switch pauses effects, picking a
/// sound replaces them; user, 2026-12-21). Until something is set the hint stands in its
/// place, so nothing moves under the finger.
class EffectsBar extends ConsumerStatefulWidget {
  const EffectsBar({
    super.key,
    required this.isLargeText,
    required this.saveFocus,
    required this.onSave,
  });

  /// Save goes under the words.
  final bool isLargeText;

  /// The Save button's.
  final FocusNode saveFocus;
  final VoidCallback onSave;

  @override
  ConsumerState<EffectsBar> createState() => _EffectsBarState();
}

class _EffectsBarState extends ConsumerState<EffectsBar> {
  static const EdgeInsets _margin = EdgeInsets.fromLTRB(16, 0, 16, 8);
  static const EdgeInsets _hintPadding = EdgeInsets.fromLTRB(24, 0, 24, 8);

  /// The bar keeps its words while it goes.
  String _line = '';
  SaveMode _saveMode = SaveMode.nothingNew;
  String? _soundName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final summary = ref.watch(effectsSummaryProvider);
    final isSet = summary.isAnySet;
    if (isSet) {
      final wording = EffectsWording(l10n);
      _line = wording.line(summary);
      _saveMode = summary.saveMode;
      _soundName = wording.sourceName(summary);
    }
    final duration = AppMotion.isReduced(context) ? Duration.zero : AppMotion.effectChange;
    Widget shown({required bool isShown, required Widget child}) => IgnorePointer(
      ignoring: !isShown,
      child: ExcludeSemantics(
        excluding: !isShown,
        child: ExcludeFocus(
          excluding: !isShown,
          child: AnimatedOpacity(opacity: isShown ? 1 : 0, duration: duration, child: child),
        ),
      ),
    );
    return Stack(
      alignment: AlignmentDirectional.centerStart,
      children: [
        shown(
          isShown: isSet,
          child: Padding(
            padding: _margin,
            child: _Bar(
              line: _line,
              isOn: summary.isOn || !isSet,
              isLargeText: widget.isLargeText,
              onChanged: (isOn) {
                HapticFeedback.selectionClick();
                ref.read(effectsProvider.notifier).setOn(isOn: isOn);
              },
              save: _SaveButton(
                mode: _saveMode,
                soundName: _soundName,
                focus: widget.saveFocus,
                onTap: widget.onSave,
              ),
            ),
          ),
        ),
        shown(
          isShown: !isSet,
          child: Padding(
            padding: _hintPadding,
            child: Text(
              l10n.effectsHint,
              style: AppEffectsText.hint.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.line,
    required this.isOn,
    required this.isLargeText,
    required this.save,
    required this.onChanged,
  });

  final String line;
  final bool isOn;
  final bool isLargeText;
  final Widget save;
  final ValueChanged<bool> onChanged;

  static const double _minHeight = 72;
  static const double _elevation = 1;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(24, 6, 8, 6);
  static const EdgeInsetsDirectional _largePadding = EdgeInsetsDirectional.fromSTEB(24, 6, 20, 6);
  static const EdgeInsetsDirectional _buttonsMargin = EdgeInsetsDirectional.only(end: 8);
  static const EdgeInsetsDirectional _largeButtonsMargin = EdgeInsetsDirectional.fromSTEB(
    12,
    0,
    12,
    4,
  );
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(AppRadii.large));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final ink = colors.onSecondaryContainer;
    final main = MergeSemantics(
      child: InkWell(
        borderRadius: _radius,
        onTap: () => onChanged(!isOn),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: isLargeText ? _largePadding : _padding,
            child: Row(
              // On a screen 360 wide "Slowed + reverb, changed" then just fits on two lines, so that the
              // bar stays as high as it is.
              spacing: AppSpacing.xs,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WholeWords(
                        child: Text(
                          l10n.effectsBarTitle,
                          style: AppEffectsText.barTitle.copyWith(color: ink),
                        ),
                      ),
                      WholeWords(
                        child: Text(line, style: AppEffectsText.barLine.copyWith(color: ink)),
                      ),
                    ],
                  ),
                ),
                GlassSwitch(value: isOn, onChanged: onChanged, surface: colors.secondaryContainer),
              ],
            ),
          ),
        ),
      ),
    );
    return Material(
      color: colors.secondaryContainer,
      elevation: _elevation,
      borderRadius: _radius,
      child: isLargeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                main,
                Padding(padding: _largeButtonsMargin, child: save),
              ],
            )
          : Row(
              children: [
                Expanded(child: main),
                Padding(padding: _buttonsMargin, child: save),
              ],
            ),
    );
  }
}

/// "Save", or "Copy" for a ready-made sound as it is. "Save sound" and "Copy sound" where "Save as a
/// song file" is there too. It opens the save step and closes it again.
class _SaveButton extends ConsumerWidget {
  const _SaveButton({
    required this.mode,
    required this.soundName,
    required this.focus,
    required this.onTap,
  });

  final SaveMode mode;

  /// The sound that is picked or was changed; null when it was set by hand.
  final String? soundName;
  final FocusNode focus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isCopy = mode == SaveMode.copy;
    final hasSongFiles = ref.watch(openSongFileProvider) != null;
    return QuietButton.inBar(
      label: switch ((isCopy, hasSongFiles)) {
        (true, true) => l10n.effectsCopySound,
        (true, false) => l10n.effectsCopy,
        (false, true) => l10n.effectsSaveSound,
        (false, false) => l10n.effectsSave,
      },
      semanticLabel: switch ((mode, soundName)) {
        (SaveMode.copy, final name?) => l10n.effectsCopyLabel(name),
        (SaveMode.nothingNew, final name?) => l10n.effectsSavedLabel(name),
        _ => l10n.effectsSaveLabel,
      },
      isEnabled: mode != SaveMode.nothingNew,
      isOpen: ref.watch(ownSoundsViewProvider.select((view) => view.isSaving)),
      focusNode: focus,
      onTap: onTap,
    );
  }
}
