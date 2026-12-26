import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/settings/ai_enabled.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/double_tap_guard.dart';
import '../../../core/widgets/even_button_row.dart';
import '../../../core/widgets/own_route.dart';
import '../../../core/widgets/page_bar.dart';
import '../../../core/widgets/option_rows.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/save_or_tell.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../core/widgets/whole_words.dart';
import '../../../data/analysis/analysis_running.dart';
import '../../../data/chords/library_progressions_repository.dart'
    show hasProgressionsFailedProvider;
import '../../../data/chords/own_progressions_repository.dart' show allProgressionsProvider;
import '../../../data/smart_playlist_providers.dart';
import '../../../shared/discard_sheet.dart';
import '../playlist_names.dart';
import 'add_rule_sheet.dart';
import 'rule_sheet.dart';
import 'smart_builder_preview.dart';
import 'smart_builder_view_model.dart';
import 'smart_navigation.dart';
import 'smart_widgets.dart';
import 'smart_wording.dart';

/// The rule builder (design `tonal-rules.js` "Rule builder", a full page): the name, the rules
/// (tap one to change it, × to remove it with Undo), Add a rule, a live preview of the songs
/// that match, and a bar with Save (and Delete when editing). Back asks before it drops unsaved
/// changes. Pops with a [SmartBuilderOutcome]; the opener shows the message.
class SmartBuilderPage extends ConsumerStatefulWidget {
  const SmartBuilderPage({super.key, this.playlistId, this.focusName = false});

  /// The playlist to edit; null for a new one.
  final int? playlistId;

  /// Rename: the name starts focused and selected.
  final bool focusName;

  @override
  ConsumerState<SmartBuilderPage> createState() => _SmartBuilderPageState();
}

class _SmartBuilderPageState extends ConsumerState<SmartBuilderPage> with OneActionAtATime {
  final TextEditingController _name = TextEditingController();
  final FocusNode _nameFocus = FocusNode();

  /// Worded when it is shown, so it follows a change of language.
  String Function(AppLocalizations l10n)? _nameError;
  bool _isSaving = false;

  /// `.sp-name { margin-top: 12px }` inside `.pl-field`'s 24 sides.
  static const double _nameTop = 12;

  /// `.pl-field input { height: 56px; padding: 0 16px }` around a line of 20.
  static const EdgeInsets _nameInside = EdgeInsets.symmetric(horizontal: 16, vertical: 18);

  /// Kept free for the name's error (`.pl-err { min-height: 20px; margin: 4px … }`).
  static const double _errorSpace = 24;

  /// `.sp-h { padding: 8px 20px 10px }`.
  static const EdgeInsets _headingPadding = EdgeInsets.fromLTRB(
    AppSpacing.textSide,
    AppSpacing.sm,
    AppSpacing.textSide,
    10,
  );

  /// `.sp-add-wrap { padding: 0 16px 20px }`.
  static const EdgeInsets _addPadding = EdgeInsets.fromLTRB(
    AppSpacing.listSide,
    0,
    AppSpacing.listSide,
    20,
  );

  NotifierProvider<SmartBuilderViewModel, SmartBuilderState> get _provider =>
      smartBuilderViewModelProvider(widget.playlistId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      await ref
          .read(_provider.notifier)
          .start(
            baseName: l10n.smartNew,
            numberedName: l10n.smartNewNumbered,
            alsoTaken: [l10n.playlistsFavourites],
          );
      if (!mounted) return;
      final name = ref.read(_provider).name;
      _name.text = name;
      if (widget.focusName) {
        _name.selection = TextSelection(baseOffset: 0, extentOffset: name.length);
        _nameFocus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final state = ref.watch(_provider);
    final isAiOn = ref.watch(aiEnabledProvider);
    final library = ref.watch(smartLibraryProvider).value;
    final isAnalysisRunning = ref.watch(isAnalysisRunningProvider);
    final matches = library == null ? null : songIdsMatchingSmartRules(state.rules, library);
    final readyRules = [
      for (final rule in state.rules)
        if (rule.isReady) rule,
    ];

    return PopScope(
      canPop: !state.hasChanges && !_isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isSaving) _askToDiscard();
      },
      child: PageScaffold(
        title: state.isNew ? l10n.smartNew : l10n.smartBuilderEditTitle,
        bottomBar: _SaveBar(
          isNew: state.isNew,
          onSave: state.isLoading || _isSaving
              ? null
              : () => runAlone(() => _save(matches?.length ?? 0)),
          onDelete: state.isNew ? null : () => runAlone(_delete),
        ),
        body: state.isLoading
            ? const SizedBox.shrink()
            : PageListView(
                // The bar's fade already leaves room.
                endGap: 0,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.xl, _nameTop, AppSpacing.xl, 0),
                    child: Builder(
                      builder: (context) => TextField(
                        controller: _name,
                        focusNode: _nameFocus,
                        maxLength: maxPlaylistNameLength,
                        textInputAction: TextInputAction.done,
                        scrollPadding: pageFieldScrollPadding(context),
                        onChanged: (value) {
                          ref.read(_provider.notifier).setName(value);
                          if (_nameError != null) setState(() => _nameError = null);
                        },
                        decoration: InputDecoration(
                          labelText: l10n.playlistsNameField,
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(AppRadii.cover)),
                          ),
                          errorText: _nameError?.call(l10n),
                          errorMaxLines: 3,
                          contentPadding: _nameInside,
                          // The design has no counter; the name just stops at its longest.
                          counterText: '',
                        ),
                      ),
                    ),
                  ),
                  if (_nameError == null) const SizedBox(height: _errorSpace),
                  if (!isAiOn) InfoLine(text: l10n.smartAiOffNote),
                  Padding(
                    padding: _headingPadding,
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.smartRulesHeading,
                        style: Theme.of(
                          context,
                        ).textTheme.titleSmall?.copyWith(color: colors.onSurface),
                      ),
                    ),
                  ),
                  if (readyRules.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.textSide,
                        0,
                        AppSpacing.textSide,
                        AppSpacing.md,
                      ),
                      child: Text(
                        l10n.smartNoRules(library?.songs.length ?? 0),
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    )
                  else
                    _RulesList(
                      rules: state.rules,
                      isAiOn: isAiOn,
                      onTap: (index) => _editRule(index, library),
                      onRemove: _removeRule,
                    ),
                  Padding(
                    padding: _addPadding,
                    child: PillButton(
                      label: l10n.smartAddRule,
                      icon: AppIcons.add,
                      style: PillButtonStyle.outline,
                      onPressed: library == null ? null : () => _addRule(library),
                    ),
                  ),
                  // Songs found by AI tags don't show or play while the AI features are off.
                  if (matches != null &&
                      library != null &&
                      (isAiOn || !smartRulesUseAiTags(state.rules)))
                    SmartBuilderPreview(
                      matches: matches,
                      library: library,
                      rules: state.rules,
                      soFar: smartSoFarOf(
                        state.rules,
                        isAnalysisRunning: isAnalysisRunning,
                        isWaitingForProgressions: library.progressions.waitingSongIds.isNotEmpty,
                        hasProgressionsFailed: ref.watch(hasProgressionsFailedProvider),
                      ),
                      listName: state.name.trim().isEmpty ? l10n.smartNew : state.name.trim(),
                      playlistId: widget.playlistId,
                    ),
                ],
              ),
      ),
    );
  }

  Future<void> _askToDiscard() async {
    _nameFocus.unfocus();
    final l10n = AppLocalizations.of(context);
    final isDiscarding = await askToDiscard(
      context,
      text: ref.read(_provider).isNew
          ? l10n.smartDiscardBody
          : l10n.ownProgressionDiscardChangesBody,
    );
    if (isDiscarding && mounted) closeOwnRoute(context);
  }

  Future<void> _addRule(SmartLibrary library) async {
    _nameFocus.unfocus();
    final viewModel = ref.read(_provider.notifier);
    final field = await showAddRuleSheet(
      context,
      usedFields: {for (final rule in ref.read(_provider).rules) rule.field},
    );
    if (field == null || !mounted) return;
    final index = viewModel.ruleIndexOf(field);
    if (index != null) {
      await _editRule(index, library);
      return;
    }
    final rule = await _openRuleSheet(SmartRule.start(field), null);
    if (rule != null) viewModel.putRule(null, rule);
  }

  Future<void> _editRule(int index, SmartLibrary? library) async {
    if (library == null) return;
    final rule = await _openRuleSheet(ref.read(_provider).rules[index], index);
    if (rule != null) ref.read(_provider.notifier).putRule(index, rule);
  }

  Future<SmartRule?> _openRuleSheet(SmartRule rule, int? index) {
    // Or the keyboard comes back with the end of the sheet, over Save.
    _nameFocus.unfocus();
    final rules = ref.read(_provider).rules;
    return showRuleSheet(
      context,
      rule: rule,
      isNew: index == null,
      otherRules: [
        for (var i = 0; i < rules.length; i++)
          if (i != index) rules[i],
      ],
    );
  }

  void _removeRule(int index) {
    DoubleTapGuard.ignoreSecondTap(context);
    final l10n = AppLocalizations.of(context);
    final wording = SmartWording(l10n, ref.read(allProgressionsProvider));
    final viewModel = ref.read(_provider.notifier);
    final removed = viewModel.removeRule(index);
    showAppSnackBar(
      context,
      message: l10n.smartRuleRemoved(wording.ruleText(removed)),
      onUndo: () {
        if (mounted) viewModel.insertRule(index, removed);
      },
    );
  }

  Future<void> _save(int songCount) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _isSaving = true);
    final SmartSaveResult result;
    try {
      result = await ref.read(_provider.notifier).save(alsoTaken: [l10n.playlistsFavourites]);
    } on Exception catch (error) {
      // A full phone: the page stays as it is, so that nothing typed is lost.
      debugPrint('Could not save the smart playlist: $error');
      if (mounted) {
        final name = ref.read(_provider).name.trim();
        showAppSnackBar(context, message: l10n.ownProgressionFailed(name));
      }
      return;
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
    if (!mounted) return;
    switch (result) {
      case SmartSaveNeedsName():
        setState(() => _nameError = (l10n) => l10n.playlistsNameEmpty);
        _nameFocus.requestFocus();
      case SmartSaveNameTaken(:final clashingName):
        setState(() => _nameError = (l10n) => l10n.playlistsNameTaken(clashingName));
        _nameFocus.requestFocus();
      case SmartSaveNeedsRule():
        showAppSnackBar(context, message: l10n.smartNeedRule);
      case SmartSaved(:final id, :final name, :final before):
        // Back at the same moment has opened "Discard your changes?".
        closeOwnRouteAndAbove(
          context,
          SmartBuilderSaved(id: id, name: name, songCount: songCount, before: before),
        );
    }
  }

  Future<void> _delete() async {
    final viewModel = ref.read(_provider.notifier);
    final saved = await saveOrTell(context, () async => (deleted: await viewModel.delete()));
    if (saved == null || !mounted) return;
    final deleted = saved.deleted;
    closeOwnRouteAndAbove(context, deleted == null ? null : SmartBuilderDeleted(deleted));
  }
}

/// The rules, one row each (design `.sgroup.sp-rules`): field icon, the rule with its
/// operator in bold primary, a small line under it, and × to remove.
class _RulesList extends StatelessWidget {
  const _RulesList({
    required this.rules,
    required this.isAiOn,
    required this.onTap,
    required this.onRemove,
  });

  final List<SmartRule> rules;
  final bool isAiOn;
  final void Function(int index) onTap;
  final void Function(int index) onRemove;

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (var i = 0; i < rules.length; i++)
        if (rules[i].isReady)
          _RuleRow(
            rule: rules[i],
            isOff: rules[i].field.ai && !isAiOn,
            onTap: () => onTap(i),
            onRemove: () => onRemove(i),
          ),
    ];
    return OptionList(children: rows);
  }
}

class _RuleRow extends ConsumerWidget {
  const _RuleRow({
    required this.rule,
    required this.isOff,
    required this.onTap,
    required this.onRemove,
  });

  final SmartRule rule;

  /// An AI rule while the AI features are off: shown dimmed, not tappable.
  final bool isOff;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  /// `.sp-rule-main { min-height: 56px; padding: 6px 4px; border-radius: 12px }`.
  static const double _mainMinHeight = 56;
  static const EdgeInsets _mainPadding = EdgeInsets.symmetric(horizontal: 4, vertical: 6);
  static const double _offOpacity = 0.55;

  /// `.sp-rule-t`: 15/21.
  static const double _ruleSize = 15;
  static const double _ruleLineHeight = 21;
  static const double _aiIconSize = 14;
  static const double _removeIconSize = 20;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final wording = SmartWording.of(context, ref);
    final ruleText = wording.spoken.ruleText(rule);
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    final main = Padding(
      padding: _mainPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          WholeWords(
            child: Text.rich(
              wording.ruleSpan(rule, opColor: colors.primary),
              style: context.appText.rowTitle.copyWith(
                fontSize: _ruleSize,
                height: _ruleLineHeight / _ruleSize,
                fontWeight: FontWeight.w400,
                color: colors.onSurface,
              ),
            ),
          ),
          if (isOff)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(l10n.smartRuleOff, style: small),
            )
          else if (rule.field.ai)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                children: [
                  Icon(AppIcons.autoAwesome, size: _aiIconSize, fill: 1, color: colors.primary),
                  const SizedBox(width: 4),
                  Text(l10n.smartAiTag, style: small),
                ],
              ),
            ),
        ],
      ),
    );
    return Padding(
      // Design tonal-cards.css: the same sides and gaps as every row with an icon tile.
      padding: OptionRow.padding,
      child: Row(
        children: [
          OptionIconTile(child: smartFieldIcon(rule.field)),
          const SizedBox(width: OptionRow.gap),
          Expanded(
            child: isOff
                ? Opacity(
                    opacity: _offOpacity,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: _mainMinHeight),
                      child: Align(alignment: AlignmentDirectional.centerStart, child: main),
                    ),
                  )
                : Semantics(
                    button: true,
                    label: l10n.smartChangeRule(ruleText),
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: onTap,
                      borderRadius: BorderRadius.circular(AppRadii.cover),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: _mainMinHeight),
                        child: Align(alignment: AlignmentDirectional.centerStart, child: main),
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: OptionRow.gap),
          IconButton(
            tooltip: l10n.smartRemoveRule(ruleText),
            onPressed: onRemove,
            icon: Icon(AppIcons.close, size: _removeIconSize, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// The sticky bar at the bottom (design `.sp-bar`: padding 12 16 12 + the gesture inset, page
/// background, a line on top): Save (stretched) and, when editing, Delete at its own width. At large
/// text they stand below each other when a label needs it.
class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.isNew, required this.onSave, required this.onDelete});

  final bool isNew;
  final VoidCallback? onSave;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final save = PillButton(
      label: isNew ? l10n.smartSave : l10n.smartSaveChanges,
      icon: AppIcons.check,
      onPressed: onSave,
    );
    final delete = onDelete == null
        ? null
        : PillButton(
            label: l10n.smartDelete,
            icon: AppIcons.delete,
            style: PillButtonStyle.tonal,
            onPressed: onDelete,
          );
    return PageBottomBar(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        child: MediaQuery.textScalerOf(context).scale(1) > 1
            ? EvenButtonRow(gap: AppSpacing.sm, children: [save, ?delete])
            : Row(
                spacing: AppSpacing.sm,
                children: [
                  Expanded(child: save),
                  ?delete,
                ],
              ),
      ),
    );
  }
}
