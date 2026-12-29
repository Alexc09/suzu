import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/language_name.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/double_tap_guard.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/long_sliver_list.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/search_text_field.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/database/enums.dart';
import '../../data/logic/fuzzy_search.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/search.dart';
import '../../data/providers.dart';
import '../../shared/song_lists/no_music.dart';
import 'search_actions.dart';
import 'search_block_words.dart';
import 'search_blocks.dart';
import 'search_blocks_parts.dart';
import 'search_results_top.dart';
import 'search_engine.dart';
import 'search_filter_row.dart';
import 'search_idle_parts.dart';
import 'search_picker_sheet.dart';
import 'search_result_parts.dart';
import 'search_result_rows.dart';
import 'search_view_model.dart';
import 'search_widgets.dart';

/// The Search page, opened from the top bar (spec §4.9): the search field, pinned under the top bar
/// (which holds the title), then recent searches or results.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> with WidgetsBindingObserver {
  final TextEditingController _text = TextEditingController();
  final FocusNode _fieldFocus = FocusNode();

  /// Whether the page has been on screen yet. The tab's page is built at app start, hidden.
  bool _hasBeenShown = false;

  /// False while the page is hidden; passed to the field, which applies it to [_fieldFocus]. A
  /// notifier, so only the field is built again when it changes (on the page's second frame).
  final ValueNotifier<bool> _fieldCanFocus = ValueNotifier(false);

  /// Whether the keyboard covered part of the screen at the last change of the screen's insets.
  bool _isKeyboardOpen = false;

  /// [_header] and what it was built from.
  ((AppLocalizations, SearchViewModel, bool, List<SearchBlock>), Widget)? _cachedHeader;

  NotifierProvider<SearchViewModel, SearchState> get _provider =>
      searchViewModelProvider(AppLocalizations.of(context).playlistsFavourites);

  /// Keyboard rule (R1-D09): the field takes focus only the first time the Search tab is shown,
  /// and only with an empty query. While the page is hidden (another tab, a page opened from a
  /// result, Now playing) the field cannot take focus, so Flutter does not hand focus back to it
  /// on Back and the keyboard stays closed when you return.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Closing the keyboard (Back) ends typing: a focused field blinks its cursor twice a second
  /// with the keyboard closed, so Android lowers the screen to 24 Hz, and Back then left Search
  /// at that rate (phone 2026-12-21). Read from the view, not MediaQuery, so the keyboard's slide
  /// does not build the page again on each frame.
  @override
  void didChangeMetrics() {
    final wasKeyboardOpen = _isKeyboardOpen;
    _isKeyboardOpen = View.of(context).viewInsets.bottom > 0;
    if (wasKeyboardOpen && !_isKeyboardOpen) _fieldFocus.unfocus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) {
      _fieldCanFocus.value = false;
      return;
    }
    if (_fieldCanFocus.value) return;
    // A frame later, so the focus Flutter restores as the page comes back skips the field.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !TickerMode.valuesOf(context).enabled) return;
      _fieldCanFocus.value = true;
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
    WidgetsBinding.instance.removeObserver(this);
    _text.dispose();
    _fieldFocus.dispose();
    _fieldCanFocus.dispose();
    super.dispose();
  }

  void _setText(String query) {
    _text.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    ref.read(_provider.notifier).setQuery(query);
  }

  /// For a tap that puts other content under the finger, such as songs in place of a chip.
  void _swap(VoidCallback change) {
    DoubleTapGuard.ignoreSecondTap(context);
    change();
  }

  /// Recent searches and results are one list to the eye, but not to the user: what comes for another
  /// search starts at its top.
  void _toTop() {
    final scroll = PrimaryScrollController.of(context);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(_provider);
    final viewModel = ref.read(_provider.notifier);
    ref.listen(_provider.select((state) => (state.query.trim(), state.blocks)), (_, _) => _toTop());

    return TabPageScaffold(
      title: l10n.navSearch,
      hasLargeTitle: false,
      hasAppButtons: false,
      // The field and the filter row stay under the top bar while results scroll (design
      // `.search-top`: 12 above the field, 4 below the rows).
      header: _header(l10n, state, viewModel),
      slivers: [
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
                onPick: (query) => _swap(() => _setText(query)),
                onRemove: (query) => _swap(() => viewModel.removeRecent(query)),
                onClearAll: () {
                  final cleared = viewModel.clearRecent();
                  final container = ProviderScope.containerOf(context, listen: false);
                  final provider = _provider;
                  showAppSnackBar(
                    context,
                    message: l10n.searchRecentCleared,
                    // Search may be closed by then, or open again.
                    onUndo: () =>
                        (container.read(provider.exists)
                                ? container.read(provider.notifier)
                                : viewModel)
                            .restoreRecent(cleared),
                  );
                },
              ),
              if (state.browseBy case final browseBy? when !browseBy.isEmpty)
                BrowseBySection(
                  browseBy: browseBy,
                  onAdd: (kind, label) => _swap(
                    () => viewModel.addBlock(
                      SearchBlockKey(
                        kind == LabelKind.style ? SearchBlockKind.style : SearchBlockKind.language,
                        label,
                      ),
                    ),
                  ),
                  onHideLanguage: _hideLanguage,
                ),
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

  /// The field and the rows under it: the same widget while what they show stays, so a new
  /// letter or new results do not build the field and the top bar's contents again.
  Widget _header(AppLocalizations l10n, SearchState state, SearchViewModel viewModel) {
    final key = (l10n, viewModel, state.isAiEnabled, state.blocks);
    final cached = _cachedHeader;
    if (cached != null && cached.$1 == key) return cached.$2;
    final header = Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: _fieldCanFocus,
            builder: (context, canFocus, _) => SearchTextField(
              controller: _text,
              focusNode: _fieldFocus,
              canFocus: canFocus,
              label: l10n.searchFieldLabel,
              hint: l10n.searchFieldHint,
              onChanged: viewModel.setQuery,
              onSubmitted: viewModel.rememberQuery,
            ),
          ),
          if (state.isAiEnabled)
            SearchFilterRow(
              blocks: state.blocks,
              onOpen: (kind) {
                _fieldFocus.unfocus();
                showSearchPickerSheet(context, _provider, kind);
              },
            ),
          if (state.hasBlocks)
            SearchBlocksRow(
              blocks: state.blocks,
              onRemove: (key) => _swap(() => viewModel.removeBlock(key)),
              onFlip: viewModel.flipJoin,
              onClear: () => _swap(viewModel.clearBlocks),
            ),
        ],
      ),
    );
    _cachedHeader = (key, header);
    return header;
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
            otherNamesOf: l10n.searchBlockOtherNames,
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
            onAdd: (key) => _swap(() {
              viewModel.addBlock(key);
              _setText('');
            }),
          ),
        ),
      if (state.hasBlocks && !state.isLoading)
        SliverToBoxAdapter(
          child: SearchBlocksSentence(
            blocks: state.blocks,
            typed: typed,
            songCount: state.songCount,
            onClear: () => _swap(viewModel.clearBlocks),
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
                  onSwitchToOr: (index) => _swap(() => viewModel.flipJoin(index)),
                  onClear: () => _swap(viewModel.clearBlocks),
                )
              // Not "Check the spelling" while there is nothing to find.
              : state.hasNoMusic
              ? const NoMusicState()
              : SearchEmptyState(
                  title: l10n.searchNoResults(typed),
                  message: l10n.searchNoResultsHint,
                  actions: [
                    PillButton(
                      label: l10n.searchClearSearch,
                      style: PillButtonStyle.outline,
                      onPressed: () => _swap(() => _setText('')),
                    ),
                  ],
                ),
        ),
    ];
  }

  /// "Hid “Latin”. Its 12 songs stay." with Undo (design tonal-styles.js hold-to-hide).
  Future<void> _hideLanguage(LabelCount language) async {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(_provider.notifier);
    final undo = await saveOrTell(context, () => viewModel.hideLanguage(language.label));
    if (undo == null || !mounted) return;
    showAppSnackBar(
      context,
      message: l10n.searchHidLanguage(languageName(language.label, l10n), language.songCount),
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
      LongSliverList.builder(
        itemCount: shown.length,
        itemBuilder: (context, index) => SearchResultTile(
          provider: _provider,
          hit: shown[index],
          pageContext: this.context,
          closeKeyboard: _fieldFocus.unfocus,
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
