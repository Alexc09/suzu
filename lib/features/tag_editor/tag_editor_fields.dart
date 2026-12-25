import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/double_tap_guard.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/lyrics/lyrics_models.dart';
import '../../data/lyrics/lyrics_providers.dart';
import '../../data/lyrics/lyrics_shown_instead.dart';
import 'tag_edit_plan.dart';
import 'tag_editor_style.dart';
import 'tag_editor_view_model.dart';
import 'tag_editor_wording.dart';
import 'tag_field.dart';
import 'tag_field_box.dart';
import 'tag_rules.dart';

/// The Tags fields (design `fieldHTML` and `auxHTML`): each field, its help line and its
/// suggestions.
class TagEditorFields extends ConsumerWidget {
  const TagEditorFields({super.key, required this.request});

  final TagEditorRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tagEditorViewModelProvider(request));
    final viewModel = ref.read(tagEditorViewModelProvider(request).notifier);
    final logic = state.logic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // `.te-fields` padding-top 4.
        const SizedBox(height: AppSpacing.xs),
        for (final field in TagField.tagsGroup)
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.listSide,
              tagFieldLabelRoom(context),
              AppSpacing.listSide,
              14,
            ),
            child: _Field(field: field, logic: logic, viewModel: viewModel),
          ),
      ],
    );
  }
}

class _Field extends StatefulWidget {
  const _Field({required this.field, required this.logic, required this.viewModel});

  final TagField field;
  final TagEditLogic logic;
  final TagEditorViewModel viewModel;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  bool _isFocused = false;

  TagField get field => widget.field;
  TagEditLogic get logic => widget.logic;
  TagEditorViewModel get viewModel => widget.viewModel;

  /// Shows as the user types, but not for "3/" while the second number is still to come.
  bool get _showsTrackNumberError =>
      logic.hasTrackNumberError &&
      !(_isFocused && isHalfTypedTrackNumber(logic.textOf(TagField.trackNumber)));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (field == TagField.trackNumber && logic.isManySongs) return _trackNumbers(l10n);
    final names = logic.shownNames(field);
    if (names != null) return _namesField(context, l10n, names);
    final isKeptDifferent = logic.isKeptDifferent(field);
    final hasError = switch (field) {
      TagField.year => logic.hasYearError,
      TagField.trackNumber => _showsTrackNumberError,
      _ => false,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (isFocused) => setState(() => _isFocused = isFocused),
          child: TagTextField(
            field: field,
            label: tagFieldLabel(l10n, field),
            text: logic.textOf(field),
            hint: isKeptDifferent
                ? l10n.tagEditorKeepDifferent
                : switch (field) {
                    TagField.year => l10n.tagEditorNoYear,
                    TagField.trackNumber => l10n.tagEditorNoTrackNumber,
                    _ => l10n.tagEditorEmpty,
                  },
            isChanged: logic.isChanged(field),
            hasError: hasError,
            onChanged: (text) => viewModel.type(field, text),
            onRevert: () => viewModel.revert(field),
          ),
        ),
        ..._below(context, l10n, isKeptDifferent: isKeptDifferent, hasError: hasError),
      ],
    );
  }

  /// Several songs: the numbers show but can't be typed, because each song has its own.
  Widget _trackNumbers(AppLocalizations l10n) {
    final withoutCount = logic.songs.where((song) => song.textOf(field).isEmpty).length;
    final hasNumbers = withoutCount < logic.songs.length;
    final note = trackNumbersNote(l10n, logic.summaries[field]!.distinctTexts, withoutCount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TagReadOnlyField(
          label: tagFieldLabel(l10n, field),
          text: hasNumbers ? l10n.tagEditorTrackKeepsOwn : l10n.tagEditorNoTrackNumber,
        ),
        TagHelpText(note),
      ],
    );
  }

  List<Widget> _below(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isKeptDifferent,
    required bool hasError,
  }) {
    if (hasError) {
      return [
        TagHelpText(
          field == TagField.year ? l10n.tagEditorYearError : l10n.tagEditorTrackNumberError,
          isError: true,
        ),
      ];
    }
    final count = logic.songs.length;
    final summary = logic.summaries[field]!;
    final typed = logic.draft.texts[field];
    final help = isKeptDifferent
        ? (field == TagField.title
              ? l10n.tagEditorMixedTitle(count)
              : mixedValuesNote(l10n, summary.distinctTexts, count))
        : typed == null
        ? null
        : logic.isManySongs
        ? l10n.tagEditorForAll(count)
        : (summary.sameText ?? '').isNotEmpty
        ? l10n.tagEditorWas(summary.sameText!)
        : null;
    return [
      if (help != null) TagHelpText(help),
      if (field == TagField.title) ?_titleSuggestion(l10n),
      if (field.canHoldSeveral) ...[?_splitSuggestion(l10n), ?_splitEachSuggestion(l10n)],
    ];
  }

  /// For a suggestion's button: the suggestion goes, and what is below it moves up.
  void _swap(VoidCallback change) {
    DoubleTapGuard.ignoreSecondTap(context);
    change();
  }

  Widget? _titleSuggestion(AppLocalizations l10n) {
    final suggestion = logic.titleSuggestion;
    if (suggestion == null) return null;
    return TagSuggestion(
      icon: AppIcons.autoFixHigh,
      text: l10n.tagEditorRemoveJunk(suggestion.junk),
      actionLabel: l10n.tagEditorRemove,
      action: PillButton(
        label: l10n.tagEditorRemove,
        style: PillButtonStyle.tonal,
        isSmall: true,
        height: tagEditorButtonHeight,
        onPressed: () => _swap(viewModel.removeTitleJunk),
      ),
    );
  }

  bool get _isArtist => field == TagField.artist;

  Widget get _note => Builder(
    builder: (context) => Text(
      _isArtist
          ? AppLocalizations.of(context).tagEditorSplitArtistsNote
          : AppLocalizations.of(context).tagEditorSplitGenresNote,
      style: TagEditorText.help.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );

  Widget? _splitSuggestion(AppLocalizations l10n) {
    final parts = logic.splitSuggestion(field);
    if (parts == null) return null;
    final splitLabel = _isArtist
        ? l10n.tagEditorSplitIntoArtists(parts.length)
        : l10n.tagEditorSplit;
    return TagSuggestion(
      icon: AppIcons.callSplit,
      isColumn: true,
      text: _isArtist
          ? l10n.tagEditorSplitArtistsAsk(parts.length)
          : l10n.tagEditorSplitGenresAsk(parts.length),
      extra: [
        TagChips(names: parts),
        _note,
      ],
      actionLabel: splitLabel,
      action: PillButton(
        label: splitLabel,
        icon: AppIcons.callSplit,
        style: PillButtonStyle.tonal,
        isSmall: true,
        height: tagEditorButtonHeight,
        onPressed: () => _swap(() => viewModel.split(field)),
      ),
    );
  }

  Widget? _splitEachSuggestion(AppLocalizations l10n) {
    final candidates = logic.splitEachCandidates(field);
    if (candidates.isEmpty) return null;
    final count = candidates.length;
    if (logic.draft.splitEach.contains(field)) {
      return TagSuggestion(
        icon: AppIcons.checkCircle,
        text: _isArtist
            ? l10n.tagEditorWillSplitArtists(count)
            : l10n.tagEditorWillSplitGenres(count),
        actionLabel: l10n.tagEditorDontSplit,
        action: TextButton(
          onPressed: () => _swap(() => viewModel.setSplitEach(field, isOn: false)),
          child: Text(l10n.tagEditorDontSplit),
        ),
      );
    }
    final example = candidates.first.textOf(field);
    return TagSuggestion(
      icon: AppIcons.callSplit,
      isColumn: true,
      text: _isArtist
          ? l10n.tagEditorSplitEachArtistsAsk(count, example)
          : l10n.tagEditorSplitEachGenresAsk(count, example),
      extra: [_note],
      actionLabel: l10n.tagEditorSplitEach,
      action: PillButton(
        label: l10n.tagEditorSplitEach,
        icon: AppIcons.callSplit,
        style: PillButtonStyle.tonal,
        isSmall: true,
        height: tagEditorButtonHeight,
        onPressed: () => _swap(() => viewModel.setSplitEach(field, isOn: true)),
      ),
    );
  }

  Widget _namesField(BuildContext context, AppLocalizations l10n, List<String> names) {
    final count = names.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TagNamesField(
          label: _isArtist ? l10n.tagEditorArtistsLabel(count) : l10n.tagEditorGenresLabel(count),
          names: names,
          icon: _isArtist ? AppIcons.person : AppIcons.sell,
          isChanged: logic.isChanged(field),
        ),
        TagHelpText(
          _isArtist ? l10n.tagEditorSavedAsArtists(count) : l10n.tagEditorSavedAsGenres(count),
        ),
        Padding(
          // 16 from the field's edge to the text, with the button's own 12 inside.
          padding: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => _swap(() => viewModel.join(field)),
              child: Text(l10n.tagEditorJoin),
            ),
          ),
        ),
      ],
    );
  }
}

/// The Lyrics section (design `lyricsHTML`): a multi-line field, its undo button and help line.
class TagLyricsField extends ConsumerWidget {
  const TagLyricsField({super.key, required this.request});

  final TagEditorRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final logic = ref.watch(tagEditorViewModelProvider(request)).logic;
    final viewModel = ref.read(tagEditorViewModelProvider(request).notifier);
    const field = TagField.lyrics;
    final isKeptDifferent = logic.isKeptDifferent(field);
    final song = logic.songs.singleOrNull;
    final files = song == null
        ? null
        : ref.watch(songLyricsFilesProvider((song.mediaStoreId, song.path))).value;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        tagFieldLabelRoom(context),
        AppSpacing.listSide,
        14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TagTextField(
            field: field,
            label: l10n.tagEditorFieldLyrics,
            text: logic.textOf(field),
            hint: isKeptDifferent ? l10n.tagEditorKeepEachLyrics : l10n.tagEditorNoLyrics,
            isChanged: logic.isChanged(field),
            hasError: false,
            onChanged: (text) => viewModel.type(field, text),
            onRevert: () => viewModel.revert(field),
          ),
          TagHelpText(
            isKeptDifferent
                ? l10n.tagEditorLyricsMixed(logic.lyricsSongCount, logic.songs.length)
                : switch (files == null ? null : lyricsShownInstead(files, logic.textOf(field))) {
                    LyricsSource.lrcFile => l10n.tagEditorLyricsFileWins,
                    LyricsSource.embeddedTag => l10n.tagEditorTimedLyricsWin,
                    _ => l10n.tagEditorLyricsHelp,
                  },
          ),
        ],
      ),
    );
  }
}
