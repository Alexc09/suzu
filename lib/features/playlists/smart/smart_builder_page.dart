import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/settings/ai_enabled.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/page_bar.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/analysis/analysis_running.dart';
import '../../../data/smart_playlist_providers.dart';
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
/// that match, and a bar with Save (and Delete when editing). Pops with a
/// [SmartBuilderOutcome]; the opener shows the message.
class SmartBuilderPage extends ConsumerStatefulWidget {
  const SmartBuilderPage({super.key, this.playlistId, this.focusName = false});

  /// The playlist to edit; null for a new one.
  final int? playlistId;

  /// Rename: the name starts focused and selected.
  final bool focusName;

  @override
  ConsumerState<SmartBuilderPage> createState() => _SmartBuilderPageState();
}

class _SmartBuilderPageState extends ConsumerState<SmartBuilderPage> {
  final TextEditingController _name = TextEditingController();
  final FocusNode _nameFocus = FocusNode();
  String? _nameError;
  bool _isSaving = false;

  /// `.sp-name { margin-top: 12px }` inside `.pl-field`'s 24 sides.
  static const double _nameTop = 12;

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

    return Scaffold(
      appBar: PageBar(title: state.isNew ? l10n.smartNew : l10n.smartBuilderEditTitle),
      bottomNavigationBar: _SaveBar(
        isNew: state.isNew,
        onSave: state.isLoading || _isSaving ? null : () => _save(matches?.length ?? 0),
        onDelete: state.isNew ? null : _delete,
      ),
      body: state.isLoading
          ? const SizedBox.shrink()
          : ListView(
              padding: EdgeInsets.zero,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.xl, _nameTop, AppSpacing.xl, 0),
                  child: TextField(
                    controller: _name,
                    focusNode: _nameFocus,
                    maxLength: maxPlaylistNameLength,
                    textInputAction: TextInputAction.done,
                    onChanged: (value) {
                      ref.read(_provider.notifier).setName(value);
                      if (_nameError != null) setState(() => _nameError = null);
                    },
                    decoration: InputDecoration(
                      labelText: l10n.playlistsNameField,
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(AppRadii.cover)),
                      ),
                      errorText: _nameError,
                      errorMaxLines: 3,
                    ),
                  ),
                ),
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
                  _RulesCard(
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
                if (matches != null && library != null)
                  SmartBuilderPreview(
                    matches: matches,
                    library: library,
                    isSoFar: isSmartCountSoFar(state.rules, isAnalysisRunning: isAnalysisRunning),
                    listName: state.name.trim().isEmpty ? l10n.smartNew : state.name.trim(),
                  ),
              ],
            ),
    );
  }

  Future<void> _addRule(SmartLibrary library) async {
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
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(_provider.notifier);
    final removed = viewModel.removeRule(index);
    showAppSnackBar(
      context,
      message: l10n.smartRuleRemoved(SmartWording(l10n).ruleText(removed)),
      onUndo: () {
        if (mounted) viewModel.insertRule(index, removed);
      },
    );
  }

  Future<void> _save(int songCount) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _isSaving = true);
    final result = await ref.read(_provider.notifier).save(alsoTaken: [l10n.playlistsFavourites]);
    if (!mounted) return;
    setState(() => _isSaving = false);
    switch (result) {
      case SmartSaveNeedsName():
        setState(() => _nameError = l10n.playlistsNameEmpty);
        _nameFocus.requestFocus();
      case SmartSaveNameTaken(:final clashingName):
        setState(() => _nameError = l10n.playlistsNameTaken(clashingName));
        _nameFocus.requestFocus();
      case SmartSaveNeedsRule():
        showAppSnackBar(context, message: l10n.smartNeedRule);
      case SmartSaved(:final id, :final name, :final before):
        Navigator.of(
          context,
        ).pop(SmartBuilderSaved(id: id, name: name, songCount: songCount, before: before));
    }
  }

  Future<void> _delete() async {
    final deleted = await ref.read(_provider.notifier).delete();
    if (!mounted) return;
    Navigator.of(context).pop(deleted == null ? null : SmartBuilderDeleted(deleted));
  }
}

/// The rules, one row each (design `.sgroup.sp-rules`): field icon, the rule with its
/// operator in bold primary, a small line under it, and × to remove.
class _RulesCard extends StatelessWidget {
  const _RulesCard({
    required this.rules,
    required this.isAiOn,
    required this.onTap,
    required this.onRemove,
  });

  final List<SmartRule> rules;
  final bool isAiOn;
  final void Function(int index) onTap;
  final void Function(int index) onRemove;

  static const double _dividerOpacity = 0.55;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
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
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, AppSpacing.lg),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: colors.surfaceContainer, borderRadius: AppRadii.cardRadius),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (final (index, row) in rows.indexed) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: colors.outlineVariant.withValues(alpha: _dividerOpacity),
                ),
              row,
            ],
          ],
        ),
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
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

  /// `.sp-rule { padding: 4px 4px 4px 16px; gap: 8px }`.
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(16, 4, 4, 4);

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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final wording = SmartWording(l10n);
    final ruleText = wording.ruleText(rule);
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    final main = Padding(
      padding: _mainPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text.rich(
            wording.ruleSpan(rule, opColor: colors.primary),
            style: context.appText.rowTitle.copyWith(
              fontSize: _ruleSize,
              height: _ruleLineHeight / _ruleSize,
              fontWeight: FontWeight.w400,
              color: colors.onSurface,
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
      padding: _padding,
      child: Row(
        children: [
          Icon(smartFieldIcon(rule.field), color: colors.primary),
          const SizedBox(width: AppSpacing.sm),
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
          const SizedBox(width: AppSpacing.sm),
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
/// background, a line on top): Save (stretched) and, when editing, Delete at its own width.
class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.isNew, required this.onSave, required this.onDelete});

  final bool isNew;
  final VoidCallback? onSave;
  final VoidCallback? onDelete;

  static const double _lineOpacity = 0.55;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: colors.outlineVariant.withValues(alpha: _lineOpacity)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: PillButton(
                  label: isNew ? l10n.smartSave : l10n.smartSaveChanges,
                  icon: AppIcons.check,
                  onPressed: onSave,
                ),
              ),
              if (onDelete != null) ...[
                const SizedBox(width: AppSpacing.sm),
                PillButton(
                  label: l10n.smartDelete,
                  icon: AppIcons.delete,
                  style: PillButtonStyle.tonal,
                  onPressed: onDelete,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
