import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/format/artist_name.dart';
import '../../core/format/duration_format.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/song_menu.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/database/enums.dart';
import '../../data/logic/fuzzy_search.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/search.dart';
import '../../data/providers.dart';
import 'search_actions.dart';
import 'search_engine.dart';
import 'search_idle_parts.dart';
import 'search_result_parts.dart';
import 'search_song_menu.dart';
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
    final actions = ref.watch(searchActionsProvider);

    return TabPageScaffold(
      title: l10n.navSearch,
      slivers: [
        // The field stays under the top bar while results scroll (design
        // `.search-top`: sticky, 8 dp below the field).
        TabPagePinnedHeader(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _SearchField(
              controller: _text,
              focusNode: _fieldFocus,
              canFocus: _fieldCanFocus,
              onChanged: viewModel.setQuery,
              onSubmitted: viewModel.rememberQuery,
              onClear: () => _setText(''),
            ),
          ),
        ),
        if (state.isAiEnabled && state.languageFilterCounts.isNotEmpty)
          SliverToBoxAdapter(
            child: _LanguageFilterChips(
              counts: state.languageFilterCounts,
              selected: state.languageFilters,
              onToggle: viewModel.toggleLanguageFilter,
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
                  onOpenLabel: actions.onOpenLabel == null
                      ? null
                      : (kind, label) => actions.onOpenLabel!(context, kind, label),
                ),
              const SearchTipCard(),
            ],
          )
        else ...[
          if (state.fixedQuery case final words?)
            SliverToBoxAdapter(child: SearchFixedQueryLine(words: words)),
          if (state.hasNoResults)
            SliverToBoxAdapter(
              child: _NoResults(
                query: state.query,
                filterNames: [
                  for (final code in state.languageFilters)
                    labelDisplayName(LabelKind.language, code),
                ],
                onClearFilters: viewModel.clearFilters,
                onClearSearch: () => _setText(''),
              ),
            ),
          for (final MapEntry(key: kind, value: hits) in state.groups.entries)
            ..._group(context, state, kind, hits),
          if (state.showsLyrics) ..._lyricsGroup(context, state),
        ],
      ],
    );
  }

  List<Widget> _group(
    BuildContext context,
    SearchState state,
    SearchKind kind,
    List<FuzzyHit> hits,
  ) {
    final l10n = AppLocalizations.of(context);
    final collapsed = collapsedGroupSize(ref.watch(tuningProvider).search, kind);
    final isExpanded = state.expandedGroups.contains(kind);
    final shown = isExpanded ? hits : hits.take(collapsed).toList();
    final title = switch (kind) {
      SearchKind.song => l10n.searchGroupSongs,
      SearchKind.artist => l10n.searchGroupArtists,
      SearchKind.album => l10n.searchGroupAlbums,
      SearchKind.playlist => l10n.searchGroupPlaylists,
      SearchKind.label => l10n.searchGroupLabels,
      SearchKind.lyric => l10n.searchGroupLyrics,
    };
    return [
      SliverToBoxAdapter(
        child: SearchGroupHeader(
          title: title,
          count: hits.length,
          isExpanded: isExpanded,
          onToggle: hits.length > collapsed
              ? () => ref.read(_provider.notifier).toggleGroup(kind)
              : null,
        ),
      ),
      SliverList.builder(
        itemCount: shown.length,
        itemBuilder: (context, index) => _resultRow(context, state, shown[index]),
      ),
    ];
  }

  /// Lyrics (spec §4.9): "Searching lyrics…" first, then the lines or "No lyrics on this phone
  /// match".
  List<Widget> _lyricsGroup(BuildContext context, SearchState state) {
    if (state.lyricsSearch == LyricsSearch.done && state.lyricHits.isNotEmpty) {
      return _group(context, state, SearchKind.lyric, state.lyricHits);
    }
    return [
      SliverToBoxAdapter(
        child: SearchGroupHeader(
          title: AppLocalizations.of(context).searchGroupLyrics,
          isExpanded: false,
          onToggle: null,
        ),
      ),
      SliverToBoxAdapter(
        child: state.lyricsSearch == LyricsSearch.done
            ? const NoLyricsRow()
            : const LyricsSearchingRow(),
      ),
    ];
  }

  Widget _resultRow(BuildContext context, SearchState state, FuzzyHit hit) {
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(searchActionsProvider);
    final viewModel = ref.read(_provider.notifier);
    final doc = hit.doc;
    final nameRanges = matchRanges(hit, 0);
    VoidCallback? open(void Function()? action) => action == null
        ? null
        : () {
            viewModel.rememberQuery();
            action();
          };

    switch (doc.kind) {
      case SearchKind.song:
        return _songRow(context, state, hit);
      case SearchKind.lyric:
        final song = state.songsById[doc.songId!]!;
        final startMs = doc.startMs;
        final lineAt = placeholderOffset(l10n.searchLyricLine);
        return SearchResultRow(
          leading: SongCover(
            art: CoverArt(seedKey: '${song.id}', title: song.title),
            size: AppSizes.rowCover,
            radius: AppRadii.cover,
          ),
          title: l10n.searchLyricLine(doc.mainText),
          titleRanges: shiftRanges(nameRanges, lineAt),
          isTitleItalic: true,
          subtitle: startMs == null
              ? song.title
              : l10n.searchLyricSongAndTime(
                  song.title,
                  formatSongDuration(Duration(milliseconds: startMs)),
                ),
          trailingIcon: AppIcons.playArrow,
          onTap: () => viewModel.playLyricResult(hit),
        );
      case SearchKind.artist:
        final openArtist = actions.onOpenArtist;
        return SearchResultRow(
          leading: SearchTile(letter: coverInitial(doc.mainText), isRound: true),
          title: doc.mainText,
          titleRanges: nameRanges,
          subtitle: l10n.searchSongCount(doc.count),
          onTap: open(openArtist == null ? null : () => openArtist(context, doc.key)),
        );
      case SearchKind.album:
        final openAlbum = actions.onOpenAlbum;
        final albumId = albumIdOfKey(doc.key);
        return SearchResultRow(
          leading: const SearchTile(icon: AppIcons.album),
          title: doc.mainText,
          titleRanges: nameRanges,
          subtitle: l10n.searchSongCount(doc.count),
          onTap: open(openAlbum == null ? null : () => openAlbum(context, albumId, doc.mainText)),
        );
      case SearchKind.playlist:
        final isFavourites = doc.key == favouritesKey;
        final openPlaylist = actions.onOpenPlaylist;
        final openFavourites = actions.onOpenFavourites;
        final onTap = isFavourites
            ? (openFavourites == null ? null : () => openFavourites(context))
            : (openPlaylist == null ? null : () => openPlaylist(context, int.parse(doc.key)));
        return SearchResultRow(
          leading: SearchTile(
            icon: isFavourites ? AppIcons.favorite : AppIcons.queueMusic,
            isFilled: isFavourites,
          ),
          title: doc.mainText,
          titleRanges: nameRanges,
          // Same wording as the Playlists tab: an empty playlist reads "No songs yet".
          subtitle: l10n.playlistsRowSongs(doc.count),
          onTap: open(onTap),
        );
      case SearchKind.label:
        final (kind, label) = viewModel.labelOf(doc.key);
        final openLabel = actions.onOpenLabel;
        return SearchResultRow(
          leading: SearchTile(
            icon: kind == LabelKind.style ? AppIcons.styleIcon : AppIcons.languageIcon,
          ),
          title: doc.mainText,
          titleRanges: nameRanges,
          subtitle: kind == LabelKind.style
              ? l10n.searchStyleCount(doc.count)
              : l10n.searchLanguageCount(doc.count),
          onTap: open(openLabel == null ? null : () => openLabel(context, kind, label)),
        );
    }
  }

  /// A song: its artist under the title, or "Artist · Album" when the album matched.
  Widget _songRow(BuildContext context, SearchState state, FuzzyHit hit) {
    final l10n = AppLocalizations.of(context);
    final song = state.songsById[int.parse(hit.doc.key)]!;
    final hasArtist = !isUnknownArtist(song.artist);
    final artist = shownArtist(song.artist, l10n.unknownArtist);
    final artistRanges = hasArtist && hit.doc.fields.length > songArtistField
        ? matchRanges(hit, songArtistField)
        : const <(int, int)>[];
    final albumRanges = hit.doc.fields.length > songAlbumField
        ? matchRanges(hit, songAlbumField)
        : const <(int, int)>[];
    final showsAlbum = song.album.trim().isNotEmpty && albumRanges.isNotEmpty;
    final String subtitle;
    final List<(int, int)> subtitleRanges;
    if (showsAlbum) {
      subtitle = l10n.searchArtistAndAlbum(artist, song.album);
      final artistAt = placeholderOffset((value) => l10n.searchArtistAndAlbum(value, song.album));
      final albumAt = placeholderOffset((value) => l10n.searchArtistAndAlbum(artist, value));
      subtitleRanges = [
        ...shiftRanges(artistRanges, artistAt),
        ...shiftRanges(albumRanges, albumAt),
      ]..sort((a, b) => a.$1.compareTo(b.$1));
    } else {
      subtitle = artist;
      subtitleRanges = artistRanges;
    }
    return SearchResultRow(
      leading: SongCover(
        art: CoverArt(seedKey: '${song.id}', title: song.title),
        size: AppSizes.rowCover,
        radius: AppRadii.cover,
      ),
      title: song.title,
      titleRanges: matchRanges(hit, songTitleField),
      subtitle: subtitle,
      subtitleRanges: subtitleRanges,
      trailing: formatSongDuration(Duration(milliseconds: song.durationMs)),
      onTap: () => ref.read(_provider.notifier).playSongResult(hit.doc.key),
      onMore: (rowContext) {
        // The field lets go of focus first (review R2-F02): the field keeps focus while the
        // keyboard is merely hidden, and Flutter hands it back when the menu or a sheet
        // opened from it closes, which brings the keyboard back over the results.
        _fieldFocus.unfocus();
        showSongMenu(
          rowContext,
          searchSongMenuItems(
            pageContext: this.context,
            actions: ref.read(searchActionsProvider),
            deleteSongs: ref.read(deleteSongsProvider),
            song: song,
          ),
        );
      },
    );
  }
}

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
          decoration: InputDecoration(
            hintText: l10n.searchFieldHint,
            filled: true,
            fillColor: colors.surfaceContainerHigh,
            prefixIcon: const Icon(AppIcons.search),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: l10n.searchClearField,
                      onPressed: onClear,
                      icon: const Icon(AppIcons.close),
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

/// The AI filter chips (spec §2 "Filter chip"); a chip with no songs is disabled.
class _LanguageFilterChips extends StatelessWidget {
  const _LanguageFilterChips({
    required this.counts,
    required this.selected,
    required this.onToggle,
  });

  final Map<String, int> counts;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(AppSpacing.listSide, AppSpacing.md, AppSpacing.listSide, 0),
    child: Row(
      children: [
        for (final MapEntry(key: code, value: count) in counts.entries)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
            child: FilterChip(
              label: Text(labelDisplayName(LabelKind.language, code)),
              selected: selected.contains(code),
              onSelected: count == 0 && !selected.contains(code) ? null : (_) => onToggle(code),
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
          ),
      ],
    ),
  );
}

class _NoResults extends StatelessWidget {
  const _NoResults({
    required this.query,
    required this.filterNames,
    required this.onClearFilters,
    required this.onClearSearch,
  });

  final String query;
  final List<String> filterNames;
  final VoidCallback onClearFilters;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final trimmed = query.trim();
    return EmptyState(
      icon: AppIcons.searchOff,
      title: trimmed.isEmpty ? l10n.searchNoResultsFiltered : l10n.searchNoResults(trimmed),
      message: filterNames.isEmpty
          ? l10n.searchNoResultsHint
          : l10n.searchNoResultsWithFilters(filterNames.join(l10n.searchFilterNamesSeparator)),
      actions: [
        if (filterNames.isNotEmpty)
          PillButton(
            label: l10n.searchClearFilters,
            style: PillButtonStyle.tonal,
            onPressed: onClearFilters,
          ),
        if (trimmed.isNotEmpty)
          PillButton(
            label: l10n.searchClearSearch,
            style: PillButtonStyle.outline,
            onPressed: onClearSearch,
          ),
      ],
    );
  }
}
