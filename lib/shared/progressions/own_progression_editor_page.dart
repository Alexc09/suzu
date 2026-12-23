import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/own_route.dart';
import '../../core/widgets/page_bar.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/settings_group.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/chords/library_progressions_repository.dart';
import '../../data/chords/own_progression.dart';
import '../song_lists/progression_words.dart' show progressionsWaitMessage;
import 'loop_check_line.dart';
import 'loop_numbers.dart';
import 'loop_steps_box.dart';
import 'own_progression_editor_view_model.dart';
import 'step_number_pad.dart';

/// How the editor closed; the opener shows the message.
enum OwnProgressionOutcome { saved, deleted }

typedef OwnProgressionResult = ({OwnProgressionOutcome outcome, String name});

/// "New progression", or "Edit progression" for [edited] (prototype `tonal-progs-own.js`, "Number pad").
/// Back with unsaved changes asks first.
class OwnProgressionEditorPage extends ConsumerStatefulWidget {
  const OwnProgressionEditorPage({super.key, this.edited});

  final OwnProgression? edited;

  @override
  ConsumerState<OwnProgressionEditorPage> createState() => _OwnProgressionEditorPageState();
}

class _OwnProgressionEditorPageState extends ConsumerState<OwnProgressionEditorPage> {
  late final TextEditingController _name = TextEditingController(text: widget.edited?.name);
  final FocusNode _nameFocus = FocusNode();

  /// `.po { padding-top: 12px }` and `.pl-field { margin: 8px 24px 0 }`.
  static const EdgeInsets _namePadding = EdgeInsets.fromLTRB(24, 20, 24, 0);

  /// `.pl-field input { height: 56px; padding: 0 16px }` around a line of 20.
  static const EdgeInsets _nameInside = EdgeInsets.symmetric(horizontal: 16, vertical: 18);
  static const double _loopTop = 16;
  static const EdgeInsets _tipPadding = EdgeInsets.fromLTRB(24, 10, 24, 0);
  static const EdgeInsets _explainPadding = EdgeInsets.fromLTRB(24, 16, 24, 0);
  static const EdgeInsets _footPadding = EdgeInsets.fromLTRB(16, 20, 16, 8);

  /// `color-mix(in oklch, var(--error) 50%, var(--outline))`.
  static const double _deleteBorderShare = 0.5;

  NotifierProvider<OwnProgressionEditor, OwnProgressionDraft> get _provider =>
      ownProgressionEditorProvider(widget.edited);

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _askToDiscard() async {
    final isDiscarding = await showAppBottomSheet<bool>(
      context: context,
      builder: (_) => _DiscardSheet(isNew: widget.edited == null),
    );
    if ((isDiscarding ?? false) && mounted) closeOwnRoute(context);
  }

  Future<void> _save() async {
    final name = ref.read(_provider).name.trim();
    final isSaved = await ref.read(_provider.notifier).save();
    _close(isSaved, (
      outcome: OwnProgressionOutcome.saved,
      name: name,
    ), failure: (l10n) => l10n.ownProgressionFailed(name));
  }

  Future<void> _delete() async {
    final name = widget.edited!.name;
    final isDeleted = await ref.read(_provider.notifier).delete();
    _close(isDeleted, (
      outcome: OwnProgressionOutcome.deleted,
      name: name,
    ), failure: (l10n) => l10n.ownProgressionDeleteFailed(name));
  }

  void _close(
    bool isDone,
    OwnProgressionResult result, {
    required String Function(AppLocalizations l10n) failure,
  }) {
    if (!mounted) return;
    if (isDone) {
      // Back at the same moment has opened "Discard your changes?".
      closeOwnRouteAndAbove(context, result);
    } else {
      showAppSnackBar(context, message: failure(AppLocalizations.of(context)));
    }
  }

  /// The keys work on the loop: the keyboard of the name would cover them.
  void _onLoop(void Function(OwnProgressionEditor editor) change) {
    _nameFocus.unfocus();
    change(ref.read(_provider.notifier));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(_provider);
    final editor = ref.read(_provider.notifier);
    final waitingSongCount = ref.watch(
      libraryProgressionsProvider.select((library) => library.value?.waitingSongIds.length ?? 0),
    );
    return PopScope(
      canPop: !editor.hasChanges && !draft.isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !draft.isSaving) _askToDiscard();
      },
      child: PageScaffold(
        title: widget.edited == null ? l10n.ownProgressionNew : l10n.ownProgressionEdit,
        body: PageListView(
          children: [
            Padding(
              padding: _namePadding,
              child: Builder(
                builder: (context) => TextField(
                  controller: _name,
                  focusNode: _nameFocus,
                  maxLength: mostOwnNameLetters,
                  textInputAction: TextInputAction.done,
                  scrollPadding: pageFieldScrollPadding(context),
                  onChanged: editor.setName,
                  decoration: InputDecoration(
                    labelText: l10n.ownProgressionName,
                    hintText: l10n.ownProgressionNameHint,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(AppRadii.cover)),
                    ),
                    contentPadding: _nameInside,
                    // The design has no counter; the name just stops at its longest.
                    counterText: '',
                  ),
                ),
              ),
            ),
            const SizedBox(height: _loopTop),
            GroupLabel(l10n.ownProgressionLoop),
            LoopStepsBox(
              steps: draft.steps,
              pickedIndex: draft.pickedIndex,
              onPick: (index) => _onLoop((editor) => editor.pick(index)),
            ),
            LoopCheckLine(
              draft: draft,
              waitMessage: progressionsWaitMessage(
                l10n,
                waitingSongCount,
                hasFailed: ref.watch(hasProgressionsFailedProvider),
              ),
            ),
            StepNumberPad(
              pickedIndex: draft.pickedIndex,
              onNumber: draft.isFull
                  ? null
                  : (number) => _onLoop((editor) => editor.addStep(number)),
              onDelete: draft.steps.isEmpty
                  ? null
                  : () => _onLoop((editor) => editor.removePicked()),
            ),
            if (draft.pickedStep case final step?)
              PickedStepBar(
                step: step,
                position: draft.pickedIndex! + 1,
                onAccidental: (accidental) => _onLoop((editor) => editor.setAccidental(accidental)),
                onQuality: (isMinor) => _onLoop((editor) => editor.setQuality(isMinor: isMinor)),
              )
            else
              _QuietText(l10n.ownProgressionPickStep, padding: _tipPadding),
            if (draft.isFull)
              _QuietText(l10n.ownProgressionFull(mostOwnSteps), padding: _tipPadding),
            _QuietText(l10n.ownProgressionExplain, padding: _explainPadding),
            Padding(
              padding: _footPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  PillButton(
                    label: widget.edited == null
                        ? l10n.ownProgressionSave
                        : l10n.ownProgressionSaveChanges,
                    onPressed: draft.canSave ? _save : null,
                  ),
                  if (widget.edited != null)
                    _deleteButton(l10n, onPressed: draft.isSaving ? null : _delete),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _deleteButton(AppLocalizations l10n, {required VoidCallback? onPressed}) {
    final colors = context.colors;
    return OutlinedButtonTheme(
      data: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.error,
          iconColor: colors.error,
          side: BorderSide(
            color: Color.lerp(colors.outlineVariant, colors.error, _deleteBorderShare)!,
          ),
        ),
      ),
      child: PillButton(
        label: l10n.ownProgressionDelete,
        icon: AppIcons.delete,
        style: PillButtonStyle.outline,
        onPressed: onPressed,
      ),
    );
  }
}

/// `.po-tip` and `.po-say`.
class _QuietText extends StatelessWidget {
  const _QuietText(this.text, {required this.padding});

  final String text;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Text(
      text,
      style: ProgressionText.small.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );
}

/// "Discard your changes?" on Back, as in Edit tags. Closes with true when the user discards.
class _DiscardSheet extends StatelessWidget {
  const _DiscardSheet({required this.isNew});

  /// Not one that is saved already.
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BottomSheetFrame(
      title: l10n.ownProgressionDiscardTitle,
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.ownProgressionKeepEditing,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          PillButton(
            label: l10n.ownProgressionDiscard,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Text(
          isNew ? l10n.ownProgressionDiscardBody : l10n.ownProgressionDiscardChangesBody,
          style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
        ),
      ),
    );
  }
}
