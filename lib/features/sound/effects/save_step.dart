import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/balanced_text.dart';
import '../../../core/widgets/double_tap_guard.dart';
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

/// Saves what is set as one of Your sounds, in place under the bar: a copy of a sound, a new sound, or
/// the changes to an own one. Opened by "Add your own sound" it can start with nothing set, and fills
/// in as the user sets the tiles below.
class SaveStep extends ConsumerStatefulWidget {
  const SaveStep({super.key, required this.isLargeText, required this.onClosed});

  final bool isLargeText;

  /// After Save and Cancel.
  final VoidCallback onClosed;

  @override
  ConsumerState<SaveStep> createState() => SaveStepState();
}

/// What the step saves.
enum _Kind { nothingYet, copy, newSound, changesOfOwn }

typedef _Source = ({_Kind? kind, String? id});

class SaveStepState extends ConsumerState<SaveStep> {
  final _name = TextEditingController();
  final _field = GlobalKey<SoundNameFieldState>();

  /// What the field started with, to tell whether the user typed a name.
  String _firstName = '';
  bool _isIntoOwn = true;

  /// Nothing was set at some time: the title then stays "Make your own sound" while the user sets it.
  bool _wasEmpty = false;

  /// Save was pressed with nothing set.
  bool _isSettingMissed = false;
  final _nothingYet = GlobalKey();

  static const EdgeInsets _margin = EdgeInsets.fromLTRB(16, 0, 16, 12);
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(16, 4, 16, 12);

  _Source _sourceOf(EffectsSummary summary) =>
      (kind: _kindOf(summary, isAdding: _isAdding), id: summary.sourceId);

  bool get _isAdding => ref.read(ownSoundsViewProvider).isAdding;

  /// Null: there is nothing to save, and the step closes.
  static _Kind? _kindOf(EffectsSummary summary, {required bool isAdding}) =>
      switch (summary.saveMode) {
        SaveMode.copy => _Kind.copy,
        SaveMode.saveNew => _Kind.newSound,
        SaveMode.saveChanges => isAdding ? _Kind.newSound : _Kind.changesOfOwn,
        SaveMode.nothingNew when !isAdding => null,
        // One of Your sounds as it is.
        SaveMode.nothingNew => summary.isAnySet ? _Kind.copy : _Kind.nothingYet,
      };

  /// Puts the cursor in the name, whole if the user did not type one.
  void focusName() {
    if (_name.text == _firstName) _selectName();
    _field.currentState?.focus();
  }

  void _selectName() =>
      _name.selection = TextSelection(baseOffset: 0, extentOffset: _name.text.length);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_firstName.isNotEmpty) return;
    _startName();
    _wasEmpty = !ref.read(effectsSummaryProvider).isAnySet;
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
    final base = switch (sound) {
      null => l10n.effectsMySound,
      _ when summary.ownName != null => sound,
      _ => l10n.effectsMyCopy(sound),
    };
    _firstName = soundNameRules(ref, l10n).firstFree(base, l10n.effectsNumberedName);
    if (_firstName == _name.text) return;
    _name.text = _firstName;
    _selectName();
  }

  /// A change while the step is open can make it another kind of saving. A typed name stays.
  void _follow(_Source source) {
    if (source.kind == null) return;
    setState(() {
      _isIntoOwn = true;
      _isSettingMissed = false;
      _wasEmpty = _wasEmpty || source.kind == _Kind.nothingYet;
      if (_name.text == _firstName) _startName();
    });
  }

  void _save() {
    final l10n = AppLocalizations.of(context);
    final summary = ref.read(effectsSummaryProvider);
    final kind = _kindOf(summary, isAdding: _isAdding);
    final view = ref.read(ownSoundsViewProvider.notifier);
    // A second tap before the step is gone.
    if (!ref.read(ownSoundsViewProvider).isSaving) return;
    if (kind == _Kind.nothingYet) {
      _sayNothingIsSet();
      return;
    }
    final actions = ref.read(ownSoundActionsProvider);
    final String message;
    final UndoChange undo;
    if (kind == _Kind.changesOfOwn && _isIntoOwn) {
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
    DoubleTapGuard.ignoreSecondTap(context);
    showSnackBarOverSheet(context, message: message, onUndo: undo);
    widget.onClosed();
  }

  /// The line can be behind the keyboard, as Enter saves too.
  void _sayNothingIsSet() {
    setState(() => _isSettingMissed = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final line = _nothingYet.currentContext;
      if (line == null) return;
      unawaited(
        Scrollable.ensureVisible(
          line,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ),
      );
    });
  }

  void _cancel() {
    DoubleTapGuard.ignoreSecondTap(context);
    ref.read(ownSoundsViewProvider.notifier).close();
    widget.onClosed();
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(effectsSummaryProvider.select(_sourceOf), (_, source) => _follow(source))
      // "Add your own sound" while the step of Save is open.
      ..listen(
        ownSoundsViewProvider.select((view) => view.isAdding),
        (_, _) => _follow(_sourceOf(ref.read(effectsSummaryProvider))),
      );
    final isAdding = ref.watch(ownSoundsViewProvider.select((view) => view.isAdding));
    final l10n = AppLocalizations.of(context);
    final (kind, sound, isOwnSound) = ref.watch(
      effectsSummaryProvider.select(
        (summary) => (
          _kindOf(summary, isAdding: isAdding),
          EffectsWording(l10n).sourceName(summary),
          summary.ownName != null,
        ),
      ),
    );
    // The step closes.
    if (kind == null) return const SizedBox.shrink();
    final isCopy = kind == _Kind.copy;
    final isOfOwn = kind == _Kind.changesOfOwn;
    final title = switch (kind) {
      _Kind.nothingYet => l10n.effectsMakeSoundTitle,
      _Kind.copy => l10n.effectsCopyTitle(sound!),
      _Kind.changesOfOwn => l10n.effectsSaveChangesTitle,
      _Kind.newSound when isOwnSound => l10n.effectsSaveAsNew,
      _Kind.newSound when sound == null && _wasEmpty => l10n.effectsMakeSoundTitle,
      _Kind.newSound => l10n.effectsSaveNewTitle,
    };
    final note = switch (kind) {
      _Kind.nothingYet => l10n.effectsMakeSoundNote,
      _Kind.copy => l10n.effectsCopyNote(sound!),
      _Kind.newSound when sound != null => l10n.effectsSaveNewNote(sound),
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
                _Title(title),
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
                    child: SoundNameField(
                      key: _field,
                      controller: _name,
                      onSubmitted: _save,
                      focusAfter: AppMotion.isReduced(context)
                          ? Duration.zero
                          : AppMotion.effectSettingsOpen,
                    ),
                  ),
                _InThisSound(nothingYetKey: _nothingYet, isSettingMissed: _isSettingMissed),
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
  const _InThisSound({required this.nothingYetKey, required this.isSettingMissed});

  /// Of the line that stands here while nothing is set.
  final Key nothingYetKey;

  /// That line says in red what is missing.
  final bool isSettingMissed;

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
        if (lines.isEmpty)
          Padding(
            key: nothingYetKey,
            padding: const EdgeInsets.symmetric(vertical: _linePadding),
            child: Semantics(
              liveRegion: true,
              child: Text(
                isSettingMissed ? l10n.effectsNothingSet : l10n.effectsNothingYet,
                style: isSettingMissed
                    ? AppEffectsText.settingsNote.copyWith(color: context.colors.error)
                    : AppEffectsText.contentLine.copyWith(color: context.colors.onSurfaceVariant),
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
