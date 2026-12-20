import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/balanced_text.dart';
import '../../../core/widgets/even_button_row.dart';
import '../../../core/widgets/focus_only_overlay.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/sheet_message.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../../../data/providers.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../data/sound/own_sounds.dart';
import '../../../shared/effects/effects_wording.dart';
import 'form_box.dart';
import 'grow_open.dart';
import 'own_sounds_view.dart';
import 'quiet_button.dart';
import 'sound_content_wording.dart';
import 'sound_name_field.dart';

/// Saves what is set as one of Your sounds, in place under the bar: a copy of a ready-made sound, a
/// new sound, or the changes to an own one.
class SaveStep extends ConsumerStatefulWidget {
  const SaveStep({super.key, required this.isLargeText, required this.onClosed});

  final bool isLargeText;

  /// After Save and Cancel.
  final VoidCallback onClosed;

  @override
  ConsumerState<SaveStep> createState() => _SaveStepState();
}

typedef _Source = ({SaveMode mode, String? id});

class _SaveStepState extends ConsumerState<SaveStep> {
  final _name = TextEditingController();
  final _field = GlobalKey<SoundNameFieldState>();

  /// What the field started with, to tell whether the user typed a name.
  String _firstName = '';
  bool _isIntoOwn = true;

  static const EdgeInsets _margin = EdgeInsets.fromLTRB(16, 0, 16, 12);
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(16, 4, 16, 12);

  static _Source _sourceOf(EffectsSummary summary) =>
      (mode: summary.saveMode, id: summary.sourceId);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_firstName.isEmpty) _startName();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _startName() {
    final l10n = AppLocalizations.of(context);
    final summary = ref.read(effectsSummaryProvider);
    final sound = EffectsWording(l10n).sourceName(summary);
    final base = switch (summary.saveMode) {
      _ when sound == null => l10n.effectsMySound,
      SaveMode.saveChanges => sound,
      _ => l10n.effectsMyCopy(sound),
    };
    _firstName = soundNameRules(ref, l10n).firstFree(base, l10n.effectsNumberedName);
    _name.value = TextEditingValue(
      text: _firstName,
      selection: TextSelection(baseOffset: 0, extentOffset: _firstName.length),
    );
  }

  /// A change while the step is open can make it another kind of saving. A typed name stays.
  void _follow(_Source source) {
    if (source.mode == SaveMode.nothingNew) return;
    setState(() {
      _isIntoOwn = true;
      if (_name.text == _firstName) _startName();
    });
  }

  void _save() {
    final l10n = AppLocalizations.of(context);
    final summary = ref.read(effectsSummaryProvider);
    final view = ref.read(ownSoundsViewProvider.notifier);
    // A second tap before the step is gone.
    if (!ref.read(ownSoundsViewProvider).isSaving) return;
    final actions = ref.read(ownSoundActionsProvider);
    final String message;
    final UndoChange undo;
    if (summary.saveMode == SaveMode.saveChanges && _isIntoOwn) {
      final id = summary.sourceId!;
      message = l10n.effectsChangesSaved(summary.ownName!);
      undo = actions.saveInto(id);
      view.finishSaving(id: id);
    } else {
      final name = _field.currentState?.accept();
      if (name == null) return;
      message = l10n.effectsSoundSaved(name);
      undo = actions.saveNew(name);
      view.finishSaving();
    }
    showSnackBarOverSheet(context, message: message, onUndo: undo);
    widget.onClosed();
  }

  void _cancel() {
    ref.read(ownSoundsViewProvider.notifier).close();
    widget.onClosed();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(effectsSummaryProvider.select(_sourceOf), (_, source) => _follow(source));
    final l10n = AppLocalizations.of(context);
    final (mode, sound) = ref.watch(
      effectsSummaryProvider.select(
        (summary) => (summary.saveMode, EffectsWording(l10n).sourceName(summary)),
      ),
    );
    // The step closes.
    if (mode == SaveMode.nothingNew) return const SizedBox.shrink();
    final isCopy = mode == SaveMode.copy;
    final isOfOwn = mode == SaveMode.saveChanges;
    final note = switch (mode) {
      _ when sound == null => null,
      SaveMode.copy => l10n.effectsCopyNote(sound),
      SaveMode.saveNew => l10n.effectsSaveNewNote(sound),
      _ => null,
    };
    final noteStyle = AppEffectsText.settingsNote.copyWith(color: context.colors.onSurfaceVariant);
    final buttons = [
      QuietButton.tonal(label: l10n.effectsCancel, onTap: _cancel),
      QuietButton.filled(label: isCopy ? l10n.effectsSaveCopy : l10n.effectsSave, onTap: _save),
    ];
    return Padding(
      padding: _margin,
      child: GrowOpen(
        child: FormBox(
          child: Padding(
            padding: _padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Title(
                  isCopy
                      ? l10n.effectsCopyTitle(sound!)
                      : isOfOwn
                      ? l10n.effectsSaveChangesTitle
                      : l10n.effectsSaveNewTitle,
                ),
                if (note != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Text(note, style: noteStyle),
                  ),
                if (isOfOwn) ...[
                  _Choice(
                    title: l10n.effectsSaveInto(sound!),
                    hint: l10n.effectsSaveIntoHint(sound),
                    isPicked: _isIntoOwn,
                    onTap: () => setState(() => _isIntoOwn = true),
                  ),
                  _Choice(
                    title: l10n.effectsSaveAsNew,
                    hint: l10n.effectsSaveAsNewHint(sound),
                    isPicked: !_isIntoOwn,
                    onTap: () => setState(() => _isIntoOwn = false),
                  ),
                ],
                if (!isOfOwn || !_isIntoOwn)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: SoundNameField(key: _field, controller: _name, onSubmitted: _save),
                  ),
                const _InThisSound(),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.md),
                  child: Text(l10n.effectsEqualizerNotSaved, style: noteStyle),
                ),
                if (widget.isLargeText)
                  EvenButtonRow(gap: AppSpacing.sm, children: buttons)
                else
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: buttons,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: Semantics(
        header: true,
        child: BalancedText(
          text,
          style: AppEffectsText.saveTitle.copyWith(color: context.colors.onSurface),
        ),
      ),
    ),
  );
}

/// "Save into “Gym”" or "Save as a new sound".
class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.hint,
    required this.isPicked,
    required this.onTap,
  });

  final String title;
  final String hint;
  final bool isPicked;
  final VoidCallback onTap;

  static const double _minHeight = 64;
  static const EdgeInsets _padding = EdgeInsets.symmetric(vertical: 8);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: isPicked,
      label: '$title\n$hint',
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        borderRadius: AppRadii.cardRadius,
        overlay: focusOnlyOverlay(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: _padding,
            child: Row(
              spacing: AppSpacing.md,
              children: [
                Icon(
                  isPicked ? AppIcons.radioButtonChecked : AppIcons.radioButtonUnchecked,
                  fill: isPicked ? 1 : 0,
                  color: isPicked ? colors.primary : colors.onSurface,
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppEffectsText.tileName.copyWith(color: colors.onSurface)),
                      Text(
                        hint,
                        style: AppEffectsText.barLine.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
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

/// What will be saved. It follows the tiles while the step is open.
class _InThisSound extends ConsumerWidget {
  const _InThisSound();

  static const double _linePadding = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ink = context.colors.onSurface;
    ref
      ..watch(effectsProvider)
      ..watch(speedPitchProvider.select((value) => value.ofSound));
    final lines = SoundContentWording(
      l10n,
      ref.watch(tuningProvider).effects,
    ).linesOf(ref.read(effectsProvider.notifier).content);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
          child: Semantics(
            header: true,
            child: Text(
              l10n.effectsInThisSound,
              style: AppEffectsText.tileName.copyWith(color: ink),
            ),
          ),
        ),
        for (final (index, line) in lines.indexed) ...[
          if (index > 0) Divider(height: 1, thickness: 1, color: FormBox.lineOf(context)),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: _linePadding),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: line.name, style: AppEffectsText.contentName),
                  const TextSpan(
                    text: ' ',
                    style: TextStyle(letterSpacing: AppSpacing.xs),
                  ),
                  TextSpan(text: line.detail),
                ],
              ),
              style: AppEffectsText.contentLine.copyWith(color: ink),
            ),
          ),
        ],
      ],
    );
  }
}
