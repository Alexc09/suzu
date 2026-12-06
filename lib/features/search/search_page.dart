import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/database/enums.dart';
import '../../data/logic/fuzzy_search.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/search.dart';
import '../../data/providers.dart';
import 'search_actions.dart';
import 'search_block_words.dart';
import 'search_blocks.dart';
import 'search_blocks_parts.dart';
import 'search_results_top.dart';
import 'search_engine.dart';
import 'search_idle_parts.dart';
import 'search_picker_sheet.dart';
import 'search_result_parts.dart';
import 'search_result_rows.dart';
import 'search_view_model.dart';
import 'search_widgets.dart';

/// The Search tab (spec §4.9): the search field, pinned under the top bar
/// (which holds the title), then recent searches or results.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _fieldFocus = FocusNode();

  /// Whether the page has been on screen yet. The tab's page is built at app start, hidden.
  bool _hasBeenShown = false;

  /// False while the page is hidden; passed to the field, which applies it to [_fieldFocus].
  bool _fieldCanFocus = false;

  NotifierProvider<SearchViewModel, SearchState> get _provider =>
      searchViewModelProvider(AppLocalizations.of(context).playlistsFavourites);

  /// Keyboard rule (R1-D09): the field takes focus only the first time the Search tab is shown,
  /// and only with an empty query. While the page is hidden (another tab, a page opened from a
  /// result, Now playing) the field cannot take focus, so Flutter does not hand focus back to it
  /// on Back and the keyboard stays closed when you return.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) {
      _fieldCanFocus = false;
      return;
    }
    if (_fieldCanFocus) return;
    // A frame later, so the focus Flutter restores as the page comes back skips the field.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !TickerMode.valuesOf(context).enabled) return;
      setState(() => _fieldCanFocus = true);
      final isFirstShow = !_hasBeenShown;
      _hasBeenShown = true;
      if (isFirstShow && _text.text.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _fieldFocus.requestFocus();
        });
      }
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _fieldFocus.dispose();
    super.dispose();
  }

  void _setText(String query) {
    _text.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    ref.read(_provider.notifier).setQuery(query);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(_provider);
    final viewModel = ref.read(_provider.notifier);
    final labelSets = state.labelSets;

    return TabPageScaffold(
      title: l10n.navSearch,
      slivers: [
        // The field and the building-blocks row stay under the top bar while results scroll
        // (design `.search-top`: sticky, 12 above the field, 4 below the row).
        TabPagePinnedHeader(
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SearchField(
                  controller: _text,
                  focusNode: _fieldFocus,
                  canFocus: _fieldCanFocus,
                  onChanged: viewModel.setQuery,
                  onSubmitted: viewModel.rememberQuery,
                  onClear: () => _setText(''),
                ),
                if (state.isAiEnabled && labelSets != null)
                  SearchBlocksRow(
                    blocks: state.blocks,
                    quickKeys: [
                      for (final key in searchQuickBlocks)
                        if (!labelSets.isHidden(key)) key,
                    ],
                    onAdd: viewModel.addBlock,
                    onRemove: viewModel.removeBlock,
                    onFlip: viewModel.flipJoin,
                    onClear: viewModel.clearBlocks,
                    onOpenPicker: () {
                      _fieldFocus.unfocus();
                      showSearchPickerSheet(context, _provider);
                    },
                  ),
              ],
            ),
          ),
        ),
        if (state.isLoading)
          const SliverToBoxAdapter(child: ListSkeleton(rowCount: 4))
        else if (state.loadError != null)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: AppIcons.errorIcon,
              title: l10n.searchLoadFailed,
              actions: [
                PillButton(
                  label: l10n.playlistsTryAgain,
                  style: PillButtonStyle.tonal,
                  onPressed: () => ref.invalidate(_provider),
                ),
              ],
            ),
          )
        else if (!state.showsResults)
          SliverList.list(
            children: [
              RecentSearchesSection(
                recent: state.recent,
                onPick: _setText,
                onRemove: viewModel.removeRecent,
                onClearAll: () {
                  final cleared = viewModel.clearRecent();
                  showAppSnackBar(
                    context,
                    message: l10n.searchRecentCleared,
                    onUndo: () => viewModel.restoreRecent(cleared),
                  );
                },
              ),
              if (state.browseBy case final browseBy? when !browseBy.isEmpty)
                BrowseBySection(
                  browseBy: browseBy,
                  onAdd: (kind, label) => viewModel.addBlock(
                    SearchBlockKey(
                      kind == LabelKind.style ? SearchBlockKind.style : SearchBlockKind.language,
                      label,
                    ),
                  ),
                  onHideLanguage: _hideLanguage,
                ),
              const SearchTipCard(),
            ],
          )
        else ...[
          ..._aboveResults(context, state),
          for (final (index, MapEntry(key: kind, value: hits)) in state.groups.entries.indexed)
            ..._group(context, state, kind, hits, isFirst: index == 0),
          if (state.showsLyrics) ..._lyricsGroup(context, state, isFirst: state.groups.isEmpty),
        ],
      ],
    );
  }

  /// "Add to search:", the blocks' sentence, "Showing results for …" and no results.
  List<Widget> _aboveResults(BuildContext context, SearchState state) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(_provider.notifier);
    final actions = ref.read(searchActionsProvider);
    final typed = state.query.trim();
    final labelSets = state.labelSets;
    final suggestions = state.isAiEnabled && labelSets != null && state.hasQuery
        ? searchLabelSuggestions(
            offers: labelSets.offers,
            blocks: state.blocks,
            query: state.query,
            nameOf: l10n.searchBlockName,
          )
        : const <SearchLabelOffer>[];
    final single = state.blocks.length == 1 ? state.blocks.single.key : null;
    final openLabel = actions.onOpenLabel;
    final pageKind = single?.labelKind;
    return [
      if (suggestions.isNotEmpty)
        SliverToBoxAdapter(
          child: SearchSuggestions(
            offers: suggestions,
            onAdd: (key) {
              viewModel.addBlock(key);
              _setText('');
            },
          ),
        ),
      if (state.hasBlocks && !state.isLoading)
        SliverToBoxAdapter(
          child: SearchBlocksSentence(
            blocks: state.blocks,
            typed: typed,
            songCount: state.songCount,
            onOpenPage: openLabel == null || pageKind == null
                ? null
                : () => openLabel(context, pageKind, single!.value),
          ),
        ),
      if (state.fixedQuery case final words?)
        SliverToBoxAdapter(child: SearchFixedQueryLine(words: words)),
      if (state.hasNoResults)
        SliverToBoxAdapter(
          child: state.hasBlocks
              ? SearchBlocksNoResults(
                  blocks: state.blocks,
                  typed: typed,
                  onSwitchToOr: viewModel.flipJoin,
                  onClear: viewModel.clearBlocks,
                )
              : SearchEmptyState(
                  title: l10n.searchNoResults(typed),
                  message: l10n.searchNoResultsHint,
                  actions: [
                    PillButton(
                      label: l10n.searchClearSearch,
                      style: PillButtonStyle.outline,
                      onPressed: () => _setText(''),
                    ),
                  ],
                ),
        ),
    ];
  }

  /// "Hid “Latin”. Its 12 songs stay." with Undo (design tonal-styles.js hold-to-hide).
  Future<void> _hideLanguage(LabelCount language) async {
    final l10n = AppLocalizations.of(context);
    final undo = await ref.read(_provider.notifier).hideLanguage(language.label);
    if (!mounted) return;
    showAppSnackBar(
      context,
      message: l10n.searchHidLanguage(
        labelDisplayName(LabelKind.language, language.label),
        language.songCount,
      ),
      onUndo: undo,
    );
  }

  List<Widget> _group(
    BuildContext context,
    SearchState state,
    SearchKind kind,
    List<FuzzyHit> hits, {
    required bool isFirst,
  }) {
    final l10n = AppLocalizations.of(context);
    final collapsed = kind == SearchKind.song && state.hasBlocks && !state.hasQuery
        ? blockSongsShown
        : collapsedGroupSize(ref.watch(tuningProvider).search, kind);
    final isExpanded = state.expandedGroups.contains(kind);
    final shown = isExpanded ? hits : hits.take(collapsed).toList();
    final title = switch (kind) {
      SearchKind.song => l10n.searchGroupSongs,
      SearchKind.artist => l10n.searchGroupArtists,
      SearchKind.album => l10n.searchGroupAlbums,
      SearchKind.playlist => l10n.searchGroupPlaylists,
      SearchKind.label => '',
      SearchKind.lyric => l10n.searchGroupLyrics,
    };
    return [
      SliverToBoxAdapter(
        child: Padding(
          // 4 between groups (design `.ss-g + .ss-g`).
          padding: EdgeInsets.only(top: isFirst ? 0 : AppSpacing.xs),
          child: SearchGroupHeader(
            title: title,
            count: hits.length,
            isExpanded: isExpanded,
            onToggle: hits.length > collapsed
                ? () => ref.read(_provider.notifier).toggleGroup(kind)
                : null,
          ),
        ),
      ),
      SliverList.builder(
        itemCount: shown.length,
        itemBuilder: (context, index) => SearchResultTile(
          provider: _provider,
          hit: shown[index],
          pageContext: this.context,
          onMenuOpening: _fieldFocus.unfocus,
        ),
      ),
    ];
  }

  /// Lyrics (spec §4.9): "Searching lyrics…" first, then the lines or "No lyrics on this phone
  /// match".
  List<Widget> _lyricsGroup(BuildContext context, SearchState state, {required bool isFirst}) {
    if (state.lyricsSearch == LyricsSearch.done && state.lyricHits.isNotEmpty) {
      return _group(context, state, SearchKind.lyric, state.lyricHits, isFirst: isFirst);
    }
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: isFirst ? 0 : AppSpacing.xs),
          child: SearchGroupHeader(
            title: AppLocalizations.of(context).searchGroupLyrics,
            isExpanded: false,
            onToggle: null,
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: state.lyricsSearch == LyricsSearch.done
            ? const NoLyricsRow()
            : const LyricsSearchingRow(),
      ),
    ];
  }
}

/// The field's sizes (design `.sfield`): 56 high, the icon 16 from the start and 8 before the
/// text, the × button 4 from the end; text 400 16.
const double _fieldHeight = 56;
const double _fieldFontSize = 16;
const double _fieldLineHeight = 20;
const double _fieldClearIconSize = 20;

/// The 56 high pill search field (spec §2 "Search field") with a clear × once text is typed.
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.canFocus,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool canFocus;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    const pill = OutlineInputBorder(borderRadius: AppRadii.pillRadius, borderSide: BorderSide.none);
    final textStyle = Theme.of(context).textTheme.bodyLarge!.copyWith(
      fontSize: _fieldFontSize,
      height: _fieldLineHeight / _fieldFontSize,
      fontWeight: FontWeight.w400,
      color: colors.onSurface,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      child: Semantics(
        label: l10n.searchFieldLabel,
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          canRequestFocus: canFocus,
          onChanged: onChanged,
          onSubmitted: (_) => onSubmitted(),
          textInputAction: TextInputAction.search,
          style: textStyle,
          decoration: InputDecoration(
            hintText: l10n.searchFieldHint,
            hintStyle: textStyle.copyWith(color: colors.onSurfaceVariant),
            filled: true,
            fillColor: colors.surfaceContainerHigh,
            contentPadding: const EdgeInsets.symmetric(
              vertical: (_fieldHeight - _fieldLineHeight) / 2,
            ),
            prefixIcon: Padding(
              padding: const EdgeInsetsDirectional.only(start: AppSpacing.lg, end: AppSpacing.sm),
              child: Icon(AppIcons.search, color: colors.onSurfaceVariant),
            ),
            prefixIconConstraints: const BoxConstraints(),
            suffixIconConstraints: const BoxConstraints(),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                      child: IconButton(
                        tooltip: l10n.searchClearField,
                        onPressed: onClear,
                        icon: Icon(
                          AppIcons.close,
                          size: _fieldClearIconSize,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
            ),
            border: pill,
            enabledBorder: pill,
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadii.pillRadius,
              borderSide: BorderSide(color: colors.primary, width: 2),
            ),
          ),
        ),
      ),
    );
  }
}
