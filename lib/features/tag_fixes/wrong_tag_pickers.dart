import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/language_name.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';

import 'choice_rows.dart';
import 'tag_fix.dart';
import 'tag_fix_icons.dart';
import 'tag_fix_wording.dart';
import 'wrong_tag_data.dart';
import 'wrong_tag_options.dart';

/// The answers a "Wrong tag?" sheet offers for [field] (spec §4.12), apart
/// from "None of these", which the sheet adds for every field.
class WrongTagPicker extends StatelessWidget {
  const WrongTagPicker({
    super.key,
    required this.data,
    required this.field,
    required this.onChoose,
  });

  final WrongTagData data;
  final LabelField field;
  final ValueChanged<TagChoice> onChoose;

  @override
  Widget build(BuildContext context) => switch (field) {
    LabelField.style ||
    LabelField.language => _SearchPicker(data: data, field: field, onChoose: onChoose),
    LabelField.vocals => _VoicePicker(data: data, onChoose: onChoose),
    LabelField.mood => _MoodPicker(data: data, onChoose: onChoose),
    LabelField.bpm => _TempoPicker(data: data, onChoose: onChoose),
    LabelField.key => _KeyPicker(data: data, onChoose: onChoose),
  };
}

/// Style and language: a search field over the AI's list, then the matches
/// (spec §4.12). Language also offers "It has no singing" first.
class _SearchPicker extends StatefulWidget {
  const _SearchPicker({required this.data, required this.field, required this.onChoose});

  final WrongTagData data;
  final LabelField field;
  final ValueChanged<TagChoice> onChoose;

  @override
  State<_SearchPicker> createState() => _SearchPickerState();
}

class _SearchPickerState extends State<_SearchPicker> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = widget.data;
    final isStyle = widget.field == LabelField.style;
    final current = data.choiceFor(widget.field);
    final isMarkedInstrumental =
        data.choiceFor(LabelField.vocals) == const VoiceChoice(hasSinging: false) ||
        (!data.aiHasVocals && data.choiceFor(LabelField.vocals) == null);
    final typed = _query.text.trim();
    final rows = isStyle ? _styleRows(l10n, current) : _languageRows(l10n, current);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Design `.sty-search`: padding 0 16 4, a 56 high field, text 16 w400.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            0,
            AppSpacing.listSide,
            AppSpacing.xs,
          ),
          child: Semantics(
            label: l10n.tagFixSearchLabel(widget.field.name),
            textField: true,
            child: SearchBar(
              controller: _query,
              hintText: l10n.tagFixSearchHint(widget.field.name),
              leading: const Icon(AppIcons.search),
              elevation: const WidgetStatePropertyAll(0),
              textStyle: WidgetStatePropertyAll(_searchTextStyle(context)),
              constraints: const BoxConstraints(minHeight: _searchFieldHeight),
              trailing: [
                if (_query.text.isNotEmpty)
                  IconButton(
                    tooltip: l10n.tagFixClearSearch,
                    icon: const Icon(AppIcons.close),
                    onPressed: () => setState(_query.clear),
                  ),
              ],
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
        if (!isStyle && !isMarkedInstrumental) ...[
          ChoiceGroup(
            children: [
              ChoiceRow(
                icon: TagFixIcons.musicOff,
                title: l10n.tagFixNoSingingChoice,
                subtitle: l10n.tagFixNoSingingChoiceDetail,
                isSelected: false,
                onTap: () => widget.onChoose(const VoiceChoice(hasSinging: false)),
              ),
            ],
          ),
        ],
        Semantics(
          liveRegion: true,
          child: rows.shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.sm,
                  ),
                  child: Text(
                    l10n.tagFixNoMatch(widget.field.name, typed),
                    style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ChoiceGroup(children: rows.shown),
                    if (rows.hasMore)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          AppSpacing.sm,
                          AppSpacing.xl,
                          0,
                        ),
                        child: Text(
                          l10n.tagFixKeepTyping,
                          style: context.appText.note.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  Options<Widget> _styleRows(AppLocalizations l10n, TagChoice? current) {
    final options = styleOptions(widget.data, _query.text);
    return (
      shown: [
        for (final option in options.shown)
          ChoiceRow(
            title: shortStyleName(option.label),
            subtitle: [
              ?styleGroupOf(option.label),
              if (option.aiScore != null) l10n.tagFixAiGuessPercent(percentOf(option.aiScore!)),
              if (option.songCount > 0) l10n.songCount(option.songCount),
            ].join(_dot(l10n)),
            isSelected: current == StyleChoice(option.label),
            onTap: () => widget.onChoose(StyleChoice(option.label)),
          ),
      ],
      hasMore: options.hasMore,
    );
  }

  Options<Widget> _languageRows(AppLocalizations l10n, TagChoice? current) {
    final options = languageOptions(widget.data, _query.text, l10n);
    return (
      shown: [
        for (final option in options.shown)
          ChoiceRow(
            title: languageName(option.code, l10n),
            subtitle: [
              if (option.isAiGuess) l10n.tagFixTheAisGuess,
              if (option.songCount > 0) l10n.songCount(option.songCount),
            ].join(_dot(l10n)),
            isSelected: current == LanguageChoice(option.code),
            onTap: () => widget.onChoose(LanguageChoice(option.code)),
          ),
      ],
      hasMore: options.hasMore,
    );
  }
}

/// The search field is 56 high (design `.sfield`).
const double _searchFieldHeight = 56;

/// The search text is 16 w400 (design `.sfield input`).
const double _searchFontSize = 16;

TextStyle? _searchTextStyle(BuildContext context) => Theme.of(
  context,
).textTheme.bodyLarge?.copyWith(fontSize: _searchFontSize, fontWeight: FontWeight.w400);

/// The " · " between parts of a row's muted line.
String _dot(AppLocalizations l10n) => l10n.libraryJoined('', '');

/// "Pop" for "Pop---K-pop"; null for styles without a group.
String? styleGroupOf(String styleLabel) {
  final at = styleLabel.lastIndexOf(_styleGroupSeparator);
  return at <= 0 ? null : styleLabel.substring(0, at);
}

/// Between group and style in the AI's style labels (as in `shortStyleName`).
const String _styleGroupSeparator = '---';

class _VoicePicker extends StatelessWidget {
  const _VoicePicker({required this.data, required this.onChoose});

  final WrongTagData data;
  final ValueChanged<TagChoice> onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = data.choiceFor(LabelField.vocals);
    final language = data.shownLanguageCode ?? data.aiLanguageCode;
    return ChoiceGroup(
      children: [
        ChoiceRow(
          title: l10n.tagFixHasSinging,
          subtitle: data.aiHasVocals ? l10n.tagFixTheAisGuess : null,
          isSelected: current == const VoiceChoice(hasSinging: true),
          onTap: () => onChoose(const VoiceChoice(hasSinging: true)),
        ),
        ChoiceRow(
          title: l10n.tagFixInstrumental,
          // "The AI’s guess. Also removes the language (Japanese)" (design).
          subtitle: language == null
              ? (data.aiHasVocals ? null : l10n.tagFixTheAisGuess)
              : data.aiHasVocals
              ? l10n.tagFixAlsoRemovesLanguage(languageName(language, l10n))
              : l10n.tagFixAiGuessAlsoRemovesLanguage(languageName(language, l10n)),
          isSelected: current == const VoiceChoice(hasSinging: false),
          onTap: () => onChoose(const VoiceChoice(hasSinging: false)),
        ),
      ],
    );
  }
}

class _MoodPicker extends StatelessWidget {
  const _MoodPicker({required this.data, required this.onChoose});

  final WrongTagData data;
  final ValueChanged<TagChoice> onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = data.choiceFor(LabelField.mood);
    // The header names two moods ("Relaxed, also sad"), so both are marked (R1-A09).
    final [strongest, second, ...] = data.moodsByStrength;
    return ChoiceGroup(
      children: [
        for (final mood in Mood.values)
          ChoiceRow(
            title: l10n.tagFixMood(mood.name),
            subtitle: mood == strongest
                ? l10n.tagFixTheAisGuess
                : mood == second
                ? l10n.tagFixTheAisSecondGuess
                : null,
            isSelected: current == MoodChoice(mood.name),
            onTap: () => onChoose(MoodChoice(mood.name)),
          ),
      ],
    );
  }
}

/// Tempo: − / number / +, half and double suggestions, and "Save tempo".
class _TempoPicker extends StatefulWidget {
  const _TempoPicker({required this.data, required this.onChoose});

  final WrongTagData data;
  final ValueChanged<TagChoice> onChoose;

  @override
  State<_TempoPicker> createState() => _TempoPickerState();
}

class _TempoPickerState extends State<_TempoPicker> {
  late final TextEditingController _bpm = TextEditingController(text: '${_startBpm()}');

  int _startBpm() {
    final fixed = widget.data.choiceFor(LabelField.bpm);
    if (fixed is TempoChoice && fixed.bpm != null) return fixed.bpm!;
    return clampTempo(widget.data.aiBpm?.round() ?? _fallbackBpm);
  }

  /// Where the field starts when the AI gave no tempo.
  static const int _fallbackBpm = 120;

  int get _value => clampTempo(int.tryParse(_bpm.text) ?? _startBpm());

  void _set(int bpm) => setState(() => _bpm.text = '${clampTempo(bpm)}');

  @override
  void dispose() {
    _bpm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final aiBpm = widget.data.aiBpm;
    final suggestions = aiBpm == null ? null : tempoSuggestions(aiBpm);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Design `.sty-tempo`: centred, 12 apart, padding 4 16 0.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            AppSpacing.xs,
            AppSpacing.listSide,
            0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: l10n.tagFixTempoSlower,
                icon: const Icon(AppIcons.remove),
                onPressed: () => _set(_value - 1),
              ),
              const SizedBox(width: AppSpacing.md),
              _BpmBox(controller: _bpm),
              const SizedBox(width: AppSpacing.md),
              IconButton(
                tooltip: l10n.tagFixTempoFaster,
                icon: const Icon(AppIcons.add),
                onPressed: () => _set(_value + 1),
              ),
            ],
          ),
        ),
        // Design `.sty-help` after the tempo row: centred, padding 8 24 8.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.sm,
          ),
          child: Text(
            l10n.tagFixTempoHelp,
            textAlign: TextAlign.center,
            style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
        if (suggestions != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.listSide,
              0,
              AppSpacing.listSide,
              AppSpacing.xs,
            ),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (suggestions.half != null)
                  ActionChip(
                    label: Text(l10n.tagFixHalfTempo(suggestions.half!)),
                    onPressed: () => _set(suggestions.half!),
                  ),
                if (suggestions.double != null)
                  ActionChip(
                    label: Text(l10n.tagFixDoubleTempo(suggestions.double!)),
                    onPressed: () => _set(suggestions.double!),
                  ),
              ],
            ),
          ),
        _SaveButton(
          label: l10n.tagFixSaveTempo,
          onPressed: () => widget.onChoose(TempoChoice(_value)),
        ),
      ],
    );
  }
}

/// The tempo number (design `.sty-bpm`): a 64 high `surface` box, radius 16,
/// padding 0 20, the number 32 w700 in the display font, then "BPM" 14 muted.
class _BpmBox extends StatelessWidget {
  const _BpmBox({required this.controller});

  final TextEditingController controller;

  static const double _height = 64;
  static const double _radius = 16;
  static const double _sidePadding = 20;
  static const double _numberFontSize = 32;
  static const double _gap = 6;

  /// Room for three digits (design `width: 3.2ch`).
  static const double _numberWidth = 64;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      height: _height,
      padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(_radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: _numberWidth,
            // No visible label in the design; TalkBack still names the field.
            child: TextField(
              controller: controller,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: textTheme.displaySmall?.copyWith(
                fontSize: _numberFontSize,
                height: 1,
                letterSpacing: 0,
                color: colors.onSurface,
              ),
              decoration: InputDecoration.collapsed(
                hintText: null,
              ).copyWith(semanticCounterText: l10n.tagFixTempoField),
            ),
          ),
          const SizedBox(width: _gap),
          Text(
            l10n.tagFixBpm,
            style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// "Save tempo" / "Save key": full width (design `.sheet-actions`, padding
/// 16 16 4).
class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xs),
    child: PillButton(label: label, onPressed: onPressed),
  );
}

/// Key: 12 note chips, Major / Minor, and "Save key".
class _KeyPicker extends StatefulWidget {
  const _KeyPicker({required this.data, required this.onChoose});

  final WrongTagData data;
  final ValueChanged<TagChoice> onChoose;

  @override
  State<_KeyPicker> createState() => _KeyPickerState();
}

class _KeyPickerState extends State<_KeyPicker> {
  late String? _note;
  late KeyScale _scale;

  @override
  void initState() {
    super.initState();
    final fixed = widget.data.choiceFor(LabelField.key);
    final start =
        parseKey(fixed is KeyChoice ? fixed.musicalKey : null) ??
        parseKey(widget.data.aiMusicalKey);
    _note = start?.note;
    _scale = start?.scale ?? KeyScale.major;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final note = _note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Design `.sty-notes`: 6 columns, 8 apart, padding 0 16, no tick.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
          child: Semantics(
            label: l10n.tagFixKeyNote,
            container: true,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width =
                    (constraints.maxWidth - AppSpacing.sm * (_noteColumns - 1)) / _noteColumns;
                return Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final keyNote in keyNotes)
                      SizedBox(
                        width: width,
                        child: FilterChip(
                          label: SizedBox(
                            width: double.infinity,
                            child: Text(noteText(l10n, keyNote), textAlign: TextAlign.center),
                          ),
                          showCheckmark: false,
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                          labelPadding: EdgeInsets.zero,
                          selected: keyNote == note,
                          onSelected: (_) => setState(() => _note = keyNote),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
        // Design `.sty-scale`: centred, padding 12 16 0.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            AppSpacing.md,
            AppSpacing.listSide,
            0,
          ),
          child: Center(
            child: SegmentedButton<KeyScale>(
              segments: [
                for (final scale in KeyScale.values)
                  ButtonSegment(value: scale, label: Text(l10n.tagFixScale(scale.name))),
              ],
              selected: {_scale},
              onSelectionChanged: (picked) => setState(() => _scale = picked.single),
            ),
          ),
        ),
        _SaveButton(
          label: l10n.tagFixSaveKey,
          onPressed: note == null ? null : () => widget.onChoose(KeyChoice(keyValue(note, _scale))),
        ),
      ],
    );
  }

  static const int _noteColumns = 6;
}
