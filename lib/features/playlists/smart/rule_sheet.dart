import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/analysis/analysis_running.dart';
import '../../../data/providers.dart' show tuningProvider;
import '../../../data/smart_playlist_providers.dart';
import 'rule_draft.dart';
import 'smart_widgets.dart';
import 'smart_wording.dart';

/// Opens the sheet for one rule (design `tonal-rules.js` "the rule sheet") and returns the
/// finished rule, or null on Cancel. [isNew] says "Add rule", else "Done". [otherRules] are the
/// builder's other rules, for the live count.
Future<SmartRule?> showRuleSheet(
  BuildContext context, {
  required SmartRule rule,
  required bool isNew,
  required List<SmartRule> otherRules,
}) => showAppBottomSheet<SmartRule>(
  context: context,
  builder: (_) => RuleSheet(rule: rule, isNew: isNew, otherRules: otherRules),
);

class RuleSheet extends ConsumerStatefulWidget {
  const RuleSheet({super.key, required this.rule, required this.isNew, required this.otherRules});

  final SmartRule rule;
  final bool isNew;
  final List<SmartRule> otherRules;

  @override
  ConsumerState<RuleSheet> createState() => _RuleSheetState();
}

class _RuleSheetState extends ConsumerState<RuleSheet> {
  late SmartRuleDraft _draft = SmartRuleDraft.of(widget.rule);
  String _query = '';
  late final TextEditingController _first = TextEditingController(
    text: widget.rule.number?.toString() ?? '',
  );
  late final TextEditingController _second = TextEditingController(
    text: widget.rule.secondNumber?.toString() ?? '',
  );

  /// The list values, worked out once per library.
  SmartLibrary? _valuesFrom;
  List<SmartValueCount> _values = const [];

  /// `.sp-ops { padding: 4px 24px 12px }`.
  static const EdgeInsets _opsPadding = EdgeInsets.fromLTRB(
    AppSpacing.xl,
    AppSpacing.xs,
    AppSpacing.xl,
    AppSpacing.md,
  );

  /// `.sp-live { margin: 12px 24px 0 }`.
  static const EdgeInsets _livePadding = EdgeInsets.fromLTRB(
    AppSpacing.xl,
    AppSpacing.md,
    AppSpacing.xl,
    0,
  );

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  SmartField get _field => _draft.field;

  List<SmartValueCount> _valuesOf(SmartLibrary library) {
    if (!identical(library, _valuesFrom)) {
      _valuesFrom = library;
      _values = smartValueCounts(_field, library, picked: widget.rule.values);
    }
    return _values;
  }

  void _setOp(SmartOp op) {
    setState(() => _draft = _draft.withOp(op));
    _second.text = _draft.rule.secondNumber?.toString() ?? '';
    _first.text = _draft.rule.number?.toString() ?? '';
  }

  void _ok() {
    final l10n = AppLocalizations.of(context);
    if (!_draft.rule.isReady) {
      showAppSnackBar(
        context,
        message: _field.kind == SmartValueKind.number ? l10n.smartTypeNumber : l10n.smartPickFirst,
      );
      return;
    }
    Navigator.of(context).pop(_draft.finishedRule);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final wording = SmartWording(l10n);
    final library = ref.watch(smartLibraryProvider).value ?? SmartLibrary.empty;
    final hint = wording.hint(_field, library, tempoWords: ref.watch(tuningProvider).songTags);
    final isRunning = ref.watch(isAnalysisRunningProvider);

    return BottomSheetFrame(
      title: wording.fieldName(_field),
      subtitle: _field.ai ? null : (hint.isEmpty ? l10n.smartFromFiles : hint),
      footer: SheetActions(
        children: [
          PillButton(
            label: l10n.smartCancel,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(),
          ),
          PillButton(
            label: widget.isNew ? l10n.smartAddRuleButton : l10n.smartDone,
            onPressed: _ok,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_field.ai && hint.isNotEmpty) InfoLine(text: hint),
          if (_field.ops.length > 1)
            Padding(
              padding: _opsPadding,
              child: Semantics(
                label: l10n.smartHowItMatches,
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final op in _field.ops)
                      FilterChip(
                        label: Text(wording.opChip(_field, op)),
                        selected: _draft.rule.op == op,
                        onSelected: (_) => _setOp(op),
                      ),
                  ],
                ),
              ),
            ),
          ...switch (_field.kind) {
            SmartValueKind.choice => [
              _choiceCard(wording),
              if (_draft.showsNeedsAll)
                _AnyOrAll(
                  needsAll: _draft.rule.needsAll,
                  onChanged: _draft.canPickNeedsAll
                      ? (needsAll) => setState(() => _draft = _draft.withNeedsAll(needsAll))
                      : null,
                ),
            ],
            SmartValueKind.list => _listValues(wording, library),
            SmartValueKind.number => [_numbers(l10n)],
          },
          Padding(padding: _livePadding, child: _liveLine(l10n, colors, library, isRunning)),
        ],
      ),
    );
  }

  Widget _liveLine(AppLocalizations l10n, ColorScheme colors, SmartLibrary library, bool running) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    final count = liveMatchCount(_draft, widget.otherRules, library);
    if (count == null) {
      return Text(
        _field.kind == SmartValueKind.number
            ? l10n.smartPickNumberToCount
            : l10n.smartPickOneToCount,
        style: style,
      );
    }
    final isSoFar = isSmartCountSoFar([
      ...widget.otherRules,
      _draft.rule,
    ], isAnalysisRunning: running);
    return Semantics(
      liveRegion: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: count == 0 ? l10n.smartNone : '$count',
              style: TextStyle(fontWeight: FontWeight.w700, color: colors.onSurface),
            ),
            TextSpan(
              text: ' ${isSoFar ? l10n.smartLiveMatchSoFar(count) : l10n.smartLiveMatch(count)}',
            ),
          ],
        ),
        style: style,
      ),
    );
  }

  Widget _choiceCard(SmartWording wording) => _ValueCard(
    children: [
      for (final value in _field.choices!)
        _ValueRow(
          label: wording.valueLabel(_field, value),
          isPicked: _draft.isPicked(value),
          isRadio: _field.oneValue,
          onTap: () => setState(() => _draft = _draft.toggled(value)),
        ),
    ],
  );

  List<Widget> _listValues(SmartWording wording, SmartLibrary library) {
    final l10n = wording.l10n;
    final colors = context.colors;
    final listed = smartListRows(
      values: _valuesOf(library),
      picked: _draft.rule.values,
      query: _query,
      labelOf: (value) => wording.valueLabel(_field, value),
    );
    final muted = context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant);
    return [
      _SearchBox(
        hint: l10n.smartSearchValues(_field.name),
        onChanged: (query) => setState(() => _query = query),
      ),
      if (listed.rows.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.textSide,
            vertical: AppSpacing.md,
          ),
          child: Text(
            l10n.smartNothingCalled(_query.trim()),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
        )
      else
        _ValueCard(
          children: [
            for (final value in listed.rows)
              _ValueRow(
                label: wording.valueLabel(_field, value.value),
                sub: switch (_field == SmartField.style
                    ? SmartWording.styleGroup(value.value)
                    : null) {
                  final group? => l10n.smartValueGroupSongs(group, value.songCount),
                  null => l10n.smartValueSongs(value.songCount),
                },
                isPicked: _draft.isPicked(value.value),
                onTap: () => setState(() => _draft = _draft.toggled(value.value)),
              ),
          ],
        ),
      if (listed.hiddenCount > 0)
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 6, AppSpacing.textSide, 4),
          child: Text(l10n.smartMoreValues(listed.hiddenCount), style: muted),
        ),
    ];
  }

  Widget _numbers(AppLocalizations l10n) {
    final isBetween = _draft.rule.op == SmartOp.between;
    Widget field(TextEditingController controller, String label, void Function(int?) onValue) =>
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (text) => setState(() => onValue(parseRuleNumber(text))),
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.cover)),
            ),
          ),
        );
    final first = field(
      _first,
      isBetween ? l10n.smartFrom : l10n.smartNumberLabel(_field.name),
      (n) => _draft = _draft.withNumber(n),
    );
    // `.sp-nums`: fields 8 below the chips, 24 from the sides, "and" 4 from each field.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.sm,
      ),
      child: isBetween
          ? Row(
              children: [
                Expanded(child: first),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  child: Text(
                    l10n.smartAnd,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                ),
                Expanded(
                  child: field(_second, l10n.smartTo, (n) => _draft = _draft.withSecondNumber(n)),
                ),
              ],
            )
          : first,
    );
  }
}

/// "Songs with [Any of these | All of these]" under the moods (design `.sp-join`: padding
/// 14 24 2). Dimmed while [onChanged] is null.
class _AnyOrAll extends StatelessWidget {
  const _AnyOrAll({required this.needsAll, required this.onChanged});

  final bool needsAll;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onChanged = this.onChanged;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 14, AppSpacing.xl, 2),
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            l10n.smartSongsWith,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(l10n.smartAnyOfThese)),
              ButtonSegment(value: true, label: Text(l10n.smartAllOfThese)),
            ],
            selected: {needsAll},
            onSelectionChanged: onChanged == null ? null : (picked) => onChanged(picked.single),
          ),
        ],
      ),
    );
  }
}

/// The values' card (design `.sgroup.sp-vals`: page background, 4 above, 16 from the sides).
class _ValueCard extends StatelessWidget {
  const _ValueCard({required this.children});

  final List<Widget> children;

  static const double _dividerOpacity = 0.55;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.listSide, AppSpacing.xs, AppSpacing.listSide, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: colors.surface, borderRadius: AppRadii.cardRadius),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: colors.outlineVariant.withValues(alpha: _dividerOpacity),
                ),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// One value (design `.sp-vals .srow`: min 56, padding 10 16): its name, an optional line under
/// it ("Electronic · 23 songs"), and a checkbox, or a radio button when only one may be picked.
class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.label,
    required this.isPicked,
    required this.onTap,
    this.sub,
    this.isRadio = false,
  });

  final String label;
  final String? sub;
  final bool isPicked;
  final bool isRadio;
  final VoidCallback onTap;

  static const double _minHeight = 56;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.appText;
    return Semantics(
      checked: isRadio ? null : isPicked,
      selected: isRadio ? isPicked : null,
      inMutuallyExclusiveGroup: isRadio ? true : null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(label, style: text.rowTitle.copyWith(color: colors.onSurface)),
                      if (sub != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            sub!,
                            style: text.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                // A 24 dp icon, not a Checkbox: its own 48 dp tap area made rows 68 dp, not 56
                // (design `.pl-check`; design review B03). The whole row takes the tap.
                ExcludeSemantics(
                  child: Icon(
                    switch ((isRadio, isPicked)) {
                      (true, true) => AppIcons.radioButtonChecked,
                      (true, false) => AppIcons.radioButtonUnchecked,
                      (false, true) => AppIcons.checkBox,
                      (false, false) => AppIcons.checkBoxOutlineBlank,
                    },
                    fill: !isRadio && isPicked ? 1 : 0,
                    color: isPicked ? colors.primary : colors.onSurfaceVariant,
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

/// The search field above a long list (design `.sfield.sp-search`: 48 high, margin 4 16 8,
/// round, search icon).
class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  static const double _height = 48;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      height: _height,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        AppSpacing.xs,
        AppSpacing.listSide,
        AppSpacing.sm,
      ),
      padding: const EdgeInsetsDirectional.only(start: AppSpacing.lg, end: AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: AppRadii.pillRadius,
      ),
      child: Row(
        children: [
          Icon(AppIcons.search, color: colors.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isCollapsed: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
