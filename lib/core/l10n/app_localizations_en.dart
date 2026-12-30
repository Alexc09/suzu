// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Suzu';

  @override
  String get navHome => 'Home';

  @override
  String get navLibrary => 'Library';

  @override
  String get navPlaylists => 'Playlists';

  @override
  String get navSearch => 'Search';

  @override
  String get topBarSettings => 'Settings';

  @override
  String get topBarMenuStats => 'Stats';

  @override
  String get topBarMore => 'More options';

  @override
  String get topBarRescanStarted => 'Checking your music folders…';

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get moreOptions => 'More options';

  @override
  String get pageSettings => 'Settings';

  @override
  String get pageStats => 'Your stats';

  @override
  String get unknownArtist => 'Unknown artist';

  @override
  String get unknownAlbum => 'Unknown album';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
      zero: 'No songs',
    );
    return '$_temp0';
  }

  @override
  String mixMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount songs',
      one: '1 song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount with singing',
      zero: 'no singing',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get mixMoodCalm => 'Calm';

  @override
  String get mixMoodEnergetic => 'Energetic';

  @override
  String get mixOnHome => 'On Home';

  @override
  String aiTagSure(String styles) {
    return 'Sounds like: $styles';
  }

  @override
  String aiTagMaybe(String styles) {
    return 'Maybe $styles';
  }

  @override
  String get aiTagUnsure => 'Style: unsure';

  @override
  String aiTagFixedByYou(String styles) {
    return 'Sounds like: $styles. Fixed by you';
  }

  @override
  String songMoreFor(String title) {
    return 'More for $title';
  }

  @override
  String get songNowPlaying => 'Now playing';

  @override
  String get miniPlayerOpen => 'Open Now playing';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get next => 'Next';

  @override
  String get previous => 'Previous';

  @override
  String get undoFailed => 'Couldn’t undo.';

  @override
  String get undoTryAgain => 'Try again';

  @override
  String get saveFailed => 'Couldn’t save. Nothing was changed.';

  @override
  String get soundSaveFailed => 'Couldn’t save. Suzu may forget this change when it closes.';

  @override
  String get undo => 'Undo';

  @override
  String get loading => 'Loading';

  @override
  String get sheetDragHandle => 'Drag down to close';

  @override
  String get libraryTabSongs => 'Songs';

  @override
  String get libraryTabAlbums => 'Albums';

  @override
  String get libraryTabArtists => 'Artists';

  @override
  String get libraryTabFolders => 'Folders';

  @override
  String get libraryTabStyles => 'Styles';

  @override
  String librarySongsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$shown of $total songs',
      one: '$shown of 1 song',
    );
    return '$_temp0';
  }

  @override
  String librarySortButtonLabel(String choice) {
    return 'Sort: $choice. Change';
  }

  @override
  String librarySortChoice(String key, String direction) {
    return '$key · $direction';
  }

  @override
  String get librarySortSheetTitle => 'Sort songs';

  @override
  String get librarySortTitle => 'Title';

  @override
  String get librarySortTitleHint => 'The song name';

  @override
  String get librarySortArtist => 'Artist';

  @override
  String get librarySortArtistHint => 'Songs with no artist go last';

  @override
  String get librarySortAlbum => 'Album';

  @override
  String get librarySortAlbumHint => 'Songs with no album go last';

  @override
  String get librarySortDateAdded => 'Date added';

  @override
  String get librarySortDateAddedHint => 'When the file came onto the phone';

  @override
  String get librarySortYear => 'Release year';

  @override
  String librarySortYearHint(int withYear, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total songs have',
      one: '1 song has',
    );
    return '$withYear of $_temp0 a year in the tags. The rest go last.';
  }

  @override
  String get librarySortLength => 'Length';

  @override
  String get librarySortLengthHint => 'How long each song is';

  @override
  String get librarySortOrder => 'Order';

  @override
  String get librarySortAToZ => 'A to Z';

  @override
  String get librarySortZToA => 'Z to A';

  @override
  String get librarySortOldestFirst => 'Oldest first';

  @override
  String get librarySortNewestFirst => 'Newest first';

  @override
  String get librarySortShortestFirst => 'Shortest first';

  @override
  String get librarySortLongestFirst => 'Longest first';

  @override
  String get libraryDone => 'Done';

  @override
  String get libraryNoYear => 'No year';

  @override
  String get libraryFilter => 'Filter';

  @override
  String libraryFilterOn(int count) {
    return 'Filter, $count on';
  }

  @override
  String libraryFilterRemove(String name) {
    return 'Remove filter $name';
  }

  @override
  String get libraryFilterClearAll => 'Clear all';

  @override
  String get libraryFiltersCleared => 'Filters cleared';

  @override
  String get libraryFilterEmptyTitle => 'No songs match these filters';

  @override
  String get libraryFilterEmptyText => 'Remove a filter above, or clear them all.';

  @override
  String get libraryFilterClearFilters => 'Clear filters';

  @override
  String get libraryFilterSheetTitle => 'Filter songs';

  @override
  String get libraryFilterSheetSubtitle =>
      'In a group, songs can match any of your picks. Across groups, they must match all of them.';

  @override
  String get libraryFilterAnalysingNote =>
      'Only the songs analysed so far have a style, mood, tempo and other tags. The rest join when analysis finishes.';

  @override
  String get libraryFilterName => 'Name';

  @override
  String get libraryFilterNameHint => 'Title or artist';

  @override
  String get libraryFilterNameLabel => 'Title or artist contains';

  @override
  String libraryFilterNameChip(String name) {
    return '“$name”';
  }

  @override
  String get libraryFilterAnyTime => 'Any time';

  @override
  String get libraryFilterThisYear => 'This year';

  @override
  String get libraryFilterLastYear => 'Last year';

  @override
  String libraryFilterYearAndOlder(String year) {
    return '$year and older';
  }

  @override
  String get libraryFilterAddedThisYear => 'Added this year';

  @override
  String get libraryFilterAddedLastYear => 'Added last year';

  @override
  String libraryFilterAddedYear(String year) {
    return 'Added $year';
  }

  @override
  String libraryFilterAddedYearAndOlder(String year) {
    return 'Added $year and older';
  }

  @override
  String get libraryFilterRating => 'Rating';

  @override
  String get libraryFilterRatingGroup => 'Rating, at least';

  @override
  String get libraryFilterRatingAny => 'Any rating';

  @override
  String libraryFilterStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars stars or more',
      one: '1 star or more',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterFiveStars => '5 stars';

  @override
  String libraryFilterRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
      zero: 'no songs',
    );
    return ' · $_temp0';
  }

  @override
  String get libraryFilterRatingNone => 'No rated songs here yet. Give a song stars in Song info.';

  @override
  String get libraryFilterStyle => 'Style';

  @override
  String get libraryFilterFindStyle => 'Find a style';

  @override
  String libraryFilterStyleNote(int shown, int total) {
    return 'Showing the $shown biggest of $total styles. Type to find the rest.';
  }

  @override
  String get libraryFilterKeepTyping => 'Keep typing to see more.';

  @override
  String libraryFilterNoStyle(String query) {
    return 'No style has “$query” in its name.';
  }

  @override
  String get libraryFilterLanguage => 'Language sung';

  @override
  String get libraryFilterVoice => 'Voice';

  @override
  String get libraryFilterVocals => 'Vocals';

  @override
  String get libraryFilterInstrumental => 'Instrumental';

  @override
  String moodName(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'Relaxed',
      'happy': 'Happy',
      'sad': 'Sad',
      'aggressive': 'Aggressive',
      'party': 'Party',
      'other': 'Acoustic',
    });
    return '$_temp0';
  }

  @override
  String moodNameLower(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'relaxed',
      'happy': 'happy',
      'sad': 'sad',
      'aggressive': 'aggressive',
      'party': 'party',
      'other': 'acoustic',
    });
    return '$_temp0';
  }

  @override
  String get libraryFilterMood => 'Mood';

  @override
  String get libraryFilterTempo => 'Tempo';

  @override
  String get libraryTempoAny => 'Any tempo';

  @override
  String libraryTempoUnder(int bpm) {
    return 'Under $bpm BPM';
  }

  @override
  String libraryTempoAndUp(int bpm) {
    return '$bpm BPM and up';
  }

  @override
  String libraryTempoRange(int low, int high) {
    return '$low–$high BPM';
  }

  @override
  String libraryTempoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String get libraryTempoSlow => 'Slow';

  @override
  String get libraryTempoMedium => 'Medium';

  @override
  String get libraryTempoFast => 'Fast';

  @override
  String libraryTempoPresetUnder(int bpm) {
    return 'under $bpm';
  }

  @override
  String libraryTempoPresetRange(int low, int high) {
    return '$low–$high';
  }

  @override
  String libraryTempoPresetAndUp(int bpm) {
    return '$bpm and up';
  }

  @override
  String libraryFilterShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show all $count songs',
      one: 'Show the song',
    );
    return '$_temp0';
  }

  @override
  String libraryFilterShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count songs',
      one: 'Show 1 song',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterNoMatch => 'No songs match';

  @override
  String libraryFolderSummary(int folders, int songs) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders folders',
      one: '1 folder',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs songs',
      one: '1 song',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get libraryMusicRoot => '(Music root)';

  @override
  String get libraryPlayNext => 'Play next';

  @override
  String get libraryAddToEndOfQueue => 'Add to end of queue';

  @override
  String get libraryAddToPlaylist => 'Add to playlist…';

  @override
  String get libraryGoToAlbum => 'Go to album';

  @override
  String get libraryGoToArtist => 'Go to artist';

  @override
  String get libraryLoadError => 'Couldn’t load your songs.';

  @override
  String get libraryTryAgain => 'Try again';

  @override
  String get stylesAnalysingText =>
      'Counts show the songs analysed so far. They grow as analysis goes on.';

  @override
  String stylesAnalysisPausedText(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$done of $total songs done. Counts show the songs analysed so far.',
      zero: 'Counts show the songs analysed so far.',
    );
    return '$_temp0';
  }

  @override
  String get stylesAnalysisNotRunningText =>
      'Analysis is not running, so counts cover these songs only. Start it in Settings › AI features.';

  @override
  String stylesSongsSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs so far',
      one: '1 song so far',
    );
    return '$_temp0';
  }

  @override
  String get stylesPinned => 'Pinned';

  @override
  String get stylesPickLabels => 'Pick labels';

  @override
  String get stylesNothingPinned =>
      'Nothing pinned. Tap Pick labels to choose the styles you care about.';

  @override
  String stylesLabelMeta(String group, String songs) {
    return '$group · $songs';
  }

  @override
  String get stylesLanguageSung => 'Language sung';

  @override
  String get stylesMoreStyles => 'More styles';

  @override
  String stylesStyleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count styles',
      one: '1 style',
    );
    return '$_temp0';
  }

  @override
  String stylesShowAll(int count) {
    return 'Show all $count styles, by group';
  }

  @override
  String get stylesShowFewer => 'Show fewer';

  @override
  String get stylesLanguagesSung => 'Languages sung';

  @override
  String stylesLanguageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count languages',
      one: '1 language',
    );
    return '$_temp0';
  }

  @override
  String get stylesHiddenByYou => 'Hidden by you';

  @override
  String get stylesShowAgain => 'Show again';

  @override
  String stylesShowsAgain(String label) {
    return '$label shows on Styles again';
  }

  @override
  String get stylesBeforeTitle => 'Styles show up after analysis';

  @override
  String stylesBeforeText(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '0 of $total songs',
      one: '0 of 1 song',
    );
    return 'The app listens to each song once, on your phone, and sorts it into styles like J-pop or Ambient. It has not started yet: $_temp0 so far.';
  }

  @override
  String get stylesBeforeStartedText =>
      'The app listens to each song once, on your phone, and sorts it into styles like J-pop or Ambient. The first ones show here soon.';

  @override
  String get stylesBeforeCheck => 'Songs, albums, artists and folders work as normal.';

  @override
  String get stylesMoveUp => 'Move up';

  @override
  String get stylesMoveDown => 'Move down';

  @override
  String stylesDragHandle(String label) {
    return 'Reorder $label';
  }

  @override
  String get stylesPickerSubtitle =>
      'Pinned labels show first on the Styles tab. Only labels your songs have are listed.';

  @override
  String get stylesPickerSearch => 'Type a style or language, like K-pop';

  @override
  String get stylesPickerFieldLabel => 'Search styles and languages';

  @override
  String get stylesPickerMostSongs => 'Most songs';

  @override
  String stylesPickerLabelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count labels',
      one: '1 label',
    );
    return '$_temp0';
  }

  @override
  String get stylesPickerNoMatchTitle => 'No songs with this label yet';

  @override
  String get stylesPickerNoMatchText =>
      'Only styles and languages that your songs have are listed.';

  @override
  String get stylesPin => 'Pin';

  @override
  String get stylesPinToStyles => 'Pin to Styles';

  @override
  String get stylesUnpinFromStyles => 'Unpin from Styles';

  @override
  String get stylesHideLabel => 'Hide this label';

  @override
  String stylesHidden(String label) {
    return '$label is hidden from Styles';
  }

  @override
  String stylesTip(String label) {
    return 'Wrong song here? Tap ⋮ next to it, then “Not $label”.';
  }

  @override
  String stylesNotLabel(String label) {
    return 'Not $label';
  }

  @override
  String stylesRemovedFrom(String label) {
    return 'Removed from $label';
  }

  @override
  String get stylesRemovedByYou => 'Removed by you';

  @override
  String stylesYouSaidNot(String label) {
    return 'You said: not $label';
  }

  @override
  String get stylesPutBack => 'Put back';

  @override
  String stylesPutBackIn(String label) {
    return 'Put back in $label';
  }

  @override
  String get stylesChangesStay => 'Your changes stay. A new analysis never undoes them.';

  @override
  String get stylesNotStartedTitle => 'Analysing…';

  @override
  String get stylesNotStartedText => 'Songs show here once the app has listened to them.';

  @override
  String get stylesEmptyText => 'You took them all out. Put any back below.';

  @override
  String get stylesSortTitle => 'Sort styles';

  @override
  String get stylesSortSubtitle => 'For More styles on the Styles tab';

  @override
  String get stylesSortMost => 'Most songs';

  @override
  String get stylesSortMostHint => 'Biggest styles first';

  @override
  String get stylesSortFewest => 'Fewest songs';

  @override
  String get stylesSortFewestHint => 'Smallest styles first';

  @override
  String get stylesSortAToZ => 'A to Z';

  @override
  String get stylesSortAToZHint => 'By name';

  @override
  String get stylesSortFamily => 'By style family';

  @override
  String get stylesSortFamilyHint => 'Grouped, like Pop or Classical';

  @override
  String stylesSortButtonLabel(String order) {
    return 'Sort styles: $order. Change';
  }

  @override
  String stylesShowAllPlain(int count) {
    return 'Show all $count styles';
  }

  @override
  String get stylesHoldToHide => 'Hold a language to hide it.';

  @override
  String stylesHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hid “$label”. Its $count songs stay.',
      one: 'Hid “$label”. Its 1 song stays.',
      zero: 'Hid “$label”.',
    );
    return '$_temp0';
  }

  @override
  String get stylesEmptyNow => 'No songs here';

  @override
  String get stylesEmptyYet => 'No songs here yet';

  @override
  String get mixesAllTitle => 'All sound mixes';

  @override
  String mixesInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Your $_temp0, grouped on your phone by how they sound. Each song is in one mix.';
  }

  @override
  String get mixesOnHomeNow => 'On Home now';

  @override
  String get mixesMore => 'More mixes';

  @override
  String get mixesHiddenFromHome => 'Hidden from Home';

  @override
  String get mixesShowOnHome => 'Show on Home again';

  @override
  String mixesShowOnHomeLabel(String title) {
    return 'Show $title on Home again';
  }

  @override
  String mixesShowsOnHomeAgain(String title) {
    return '“$title” can show on Home again';
  }

  @override
  String get mixesFootnote =>
      'Home changes these with what you played last and the time of day. Calmer mixes come first late at night.';

  @override
  String mixesNamesTitle(String names) {
    return '$names & more';
  }

  @override
  String mixesFullTitle(String mood, String names) {
    return '$mood · $names & more';
  }

  @override
  String mixesFullTitleAllNamed(String mood, String names) {
    return '$mood · $names';
  }

  @override
  String mixMoodWithStyle(String mood, String style) {
    return '$mood $style';
  }

  @override
  String mixesGuessStyles(String styles) {
    return 'Sounds like $styles';
  }

  @override
  String mixesGuessLanguage(String language) {
    return 'Mostly $language';
  }

  @override
  String mixesGuessStylesAndLanguage(String styles, String language) {
    return 'Sounds like $styles · mostly $language';
  }

  @override
  String mixesPageMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount songs',
      one: '1 song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount with singing',
      zero: 'no singing',
    );
    return '$_temp0 · $_temp1 · picked by sound';
  }

  @override
  String get mixesSoundsLike => 'Sounds like';

  @override
  String get mixesPlay => 'Play';

  @override
  String get mixesPlayNext => 'Play next';

  @override
  String get mixesAddToEnd => 'Add to end of queue';

  @override
  String get mixesAddedToEnd => 'Added to the end of the queue';

  @override
  String get mixesSongIsPlaying => 'This song is playing now';

  @override
  String get mixesEmptyTitle => 'No sound mixes yet';

  @override
  String get mixesEmptyMessage => 'Sound mixes show here once your songs are analysed.';

  @override
  String get mixesLoadError => 'Couldn\'t load the sound mixes';

  @override
  String get mixesTryAgain => 'Try again';

  @override
  String get mixesOneTitle => 'Sound mix';

  @override
  String get libraryScanFindingSongs => 'Looking for songs…';

  @override
  String get libraryScanSavingChanges => 'Updating your library…';

  @override
  String libraryScanSongsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs found',
      one: '1 song found',
      zero: 'No songs found',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNewSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new songs added',
      one: '1 new song added',
      zero: 'No new songs found',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNoChanges(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'No changes. $_temp0. Checked at $time.';
  }

  @override
  String libraryScanChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Library updated. $_temp0 now.';
  }

  @override
  String get libraryScanFailed => 'Couldn\'t check your music. Try again.';

  @override
  String get libraryScanAccessLostTitle => 'Music access was turned off';

  @override
  String get libraryScanAccessLostMessage =>
      'Android turned it off, usually after a system update. Until it is back, the app can\'t play or find songs.';

  @override
  String get libraryScanTurnBackOn => 'Turn it back on';

  @override
  String get libraryScanTryAgain => 'Try again';

  @override
  String get libraryScanRescan => 'Rescan library';

  @override
  String get libraryScanRescanToApply => 'Rescan with these folders';

  @override
  String libraryScanFolderRoot(String folder) {
    return 'Songs directly in $folder';
  }

  @override
  String get libraryScanFolderSeparator => ' › ';

  @override
  String libraryScanFolderSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String libraryScanFolderSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 · skipped';
  }

  @override
  String libraryScanShowAllFolders(int count) {
    return 'Show all $count folders';
  }

  @override
  String libraryScanFoldersHeader(int count) {
    return 'Folders · $count';
  }

  @override
  String get libraryScanNoFoldersTitle => 'No music found';

  @override
  String get libraryScanNoFoldersMessage =>
      'There are no songs on this phone yet. Copy music into the Music or Download folder, then try again.';

  @override
  String get libraryScanFoldersFailed => 'Couldn\'t list your folders.';

  @override
  String get libraryScanFoldersPageTitle => 'Music folders';

  @override
  String libraryScanSummaryLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'songs in your library',
      one: 'song in your library',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummaryAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'From all $count folders. Untick a folder to leave its songs out.',
      one: 'From 1 folder.',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummarySkipped(int folderCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: '$folderCount folders',
      one: '1 folder',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount songs',
      one: '1 song',
    );
    String _temp2 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: 'Their songs stay',
      one: 'Its songs stay',
    );
    return 'Skipped: $_temp0 with $_temp1. $_temp2 out of the app, but are not deleted.';
  }

  @override
  String get libraryScanTickAll => 'Tick all folders';

  @override
  String get libraryScanNoFolderTicked => 'Tick at least one folder.';

  @override
  String libraryScanSongsAfterRescan(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 after a rescan with these folders.';
  }

  @override
  String get libraryScanLeaveTitle => 'Rescan with these folders?';

  @override
  String libraryScanLeaveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 after the rescan. Discard keeps your library as it is.';
  }

  @override
  String get libraryScanLeaveRescan => 'Rescan';

  @override
  String get libraryScanLeaveDiscard => 'Discard';

  @override
  String get musicPlacesHeader => 'Places to look for music';

  @override
  String musicPlacesInternalSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Internal storage · $_temp0';
  }

  @override
  String get musicPlacesInternalNone => 'Internal storage · no songs found';

  @override
  String get musicPlacesNoneYet => 'No songs found yet';

  @override
  String musicPlacesStop(String name) {
    return 'Stop looking in $name';
  }

  @override
  String get musicPlacesAdd => 'Add a folder';

  @override
  String get musicPlacesAddHint => 'Like a folder on an SD card';

  @override
  String musicPlacesAddBack(String name) {
    return 'Add $name back';
  }

  @override
  String musicPlacesBackSnack(String name) {
    return 'Looking in $name again.';
  }

  @override
  String musicPlacesStoppedAnnounce(String name) {
    return 'Stopped looking in $name. Undo button available.';
  }

  @override
  String musicPlacesUndoLabel(String name) {
    return 'Undo: look in $name again';
  }

  @override
  String get musicPlacesDownloadOff =>
      'Download is off the list, and Android’s folder picker can’t choose it. Add it back here, or choose another folder.';

  @override
  String get musicPlacesMusicOffLine =>
      'Music is off the list. Add it back here, or choose another folder.';

  @override
  String get musicPlacesBothOff =>
      'Music and Download are off the list, and Android’s folder picker can’t choose Download. Add them back here, or choose another folder.';

  @override
  String get musicPlacesChooseFolder => 'Choose a folder';

  @override
  String get musicPlacesMusicOff =>
      'The app doesn’t look in Music now, so its songs are out. They are not deleted.';

  @override
  String get musicPlacesNoSongs =>
      'The app found no songs in the places where it looks. Add the folder where your music is.';

  @override
  String musicPlacesAddedSnack(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs found.',
      one: '1 song found.',
      zero: 'No new songs found.',
    );
    return 'Now also looking in $name. $_temp0';
  }

  @override
  String musicPlacesAddedSnackFirstStart(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs found there.',
      one: '1 song found there.',
      zero: 'No songs found there.',
    );
    return 'Now also looking in $name. $_temp0';
  }

  @override
  String musicPlacesStoppedSnack(String name) {
    return 'Stopped looking in $name';
  }

  @override
  String musicPlacesAlready(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The app already looks in $name and found $count songs there.',
      one: 'The app already looks in $name and found 1 song there.',
      zero: 'The app already looks in $name, but found no songs there.',
    );
    return '$_temp0';
  }

  @override
  String get musicPlacesNotSupported =>
      'That folder can’t be used. Pick a folder on phone storage or an SD card.';

  @override
  String get musicPlacesPickAgain => 'Pick again';

  @override
  String get musicPlacesOtherHeader => 'Other places';

  @override
  String get musicPlacesOtherAdd => 'Add folder';

  @override
  String onboardingStepOf(int step, int count) {
    return 'Step $step of $count';
  }

  @override
  String get onboardingWelcomeTitle => 'Your music, on your phone';

  @override
  String get onboardingGetStarted => 'Get started';

  @override
  String get onboardingPermissionTitle => 'Allow music access';

  @override
  String get onboardingAllowAccess => 'Allow access';

  @override
  String get onboardingDeniedTitle => 'Music access is off';

  @override
  String get onboardingOpenAppSettings => 'Open app settings';

  @override
  String get onboardingTryAgain => 'Try again';

  @override
  String get onboardingFoldersTitle => 'Pick music folders';

  @override
  String get onboardingContinue => 'Continue';

  @override
  String get onboardingAnalysisTitle => 'Song analysis';

  @override
  String get onboardingAnalysisQuestion => 'When should it run?';

  @override
  String get onboardingAnalysisStartNow => 'Start now';

  @override
  String get onboardingAnalysisStartNowHint => 'Runs in the background. Fastest while charging.';

  @override
  String get onboardingAnalysisWhileCharging => 'Only while charging';

  @override
  String get onboardingAnalysisWhileChargingHint => 'Saves battery, but takes longer.';

  @override
  String get onboardingAnalysisNotNow => 'Not now';

  @override
  String get onboardingAnalysisNotNowHint => 'You can start it later in Settings › AI features.';

  @override
  String get onboardingAnalysisNotificationsNote =>
      'After Done, Android asks if the app may send you notifications: analysis shows its progress there.';

  @override
  String get onboardingDone => 'Done';

  @override
  String get settingsGroupLibrary => 'Library';

  @override
  String get settingsMusicFolders => 'Music folders';

  @override
  String get settingsMusicFoldersSubtitle => 'Choose which folders to scan';

  @override
  String get settingsRescan => 'Rescan library';

  @override
  String get settingsRescanRunning => 'Checking your music…';

  @override
  String get settingsRescanAccessLost => 'Music access is off. Tap to turn it back on.';

  @override
  String get settingsRescanFailed => 'Couldn\'t check your music. Tap to try again.';

  @override
  String get settingsDeleteWithoutAsking => 'Delete without asking';

  @override
  String get settingsDeleteWithoutAskingOffSubtitle =>
      'Off. Android asks before each delete and each Undo. Allow this app in Media management (Samsung: Manage media).';

  @override
  String get settingsDeleteWithoutAskingSuzuAsksSubtitle => 'Off. Suzu asks before each delete.';

  @override
  String get settingsDeleteWithoutAskingOnSubtitle =>
      'Songs go to the phone’s trash without a pop-up. Undo still brings them back.';

  @override
  String get settingsDeleteWithoutAskingOpenFailed =>
      'Couldn’t open the settings. Open the Settings app and search for Media management or Manage media.';

  @override
  String get settingsDeleteWithoutAskingTurnedOn =>
      'Delete without asking is on. Deleted songs still go to the phone’s trash.';

  @override
  String get settingsGroupAi => 'AI features';

  @override
  String get settingsAiSwitch => 'Song analysis and suggestions';

  @override
  String get settingsAiOnSubtitle => 'Tags, suggestions and sound mixes are shown.';

  @override
  String get settingsAiOffSubtitle => 'Off. Tags, suggestions and sound mixes are hidden.';

  @override
  String get settingsAiOnPhone => 'Analysis happens on your phone. Nothing is sent out.';

  @override
  String get settingsAiOffSnack => 'AI features off. Tags, suggestions and sound mixes are hidden.';

  @override
  String get settingsAiOnSnack => 'AI features on';

  @override
  String get settingsGroupLook => 'Look';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeSystem => 'Follow system';

  @override
  String get settingsThemeCandy => 'Candy';

  @override
  String get settingsThemeSky => 'Sky';

  @override
  String get settingsThemeCloud => 'Cloud';

  @override
  String get settingsThemeFox => 'Fox';

  @override
  String get settingsColoursFollowSong => 'Colours follow the song';

  @override
  String get settingsColoursFollowSongNote =>
      'The background and buttons take their colours from the cover of the song playing.';

  @override
  String get settingsColoursFollowSongNotePastel =>
      'Buttons and Now playing take their colours from the cover of the song playing.';

  @override
  String get settingsColoursFollowSongNoteOff => 'Off. The colours stay the same for every song.';

  @override
  String get allFeaturesTitle => 'All features';

  @override
  String get allFeaturesRowSubtitle => 'What Suzu can do';

  @override
  String allFeaturesIntro(int count) {
    return 'What Suzu can do, in $count features.';
  }

  @override
  String get featureGroupUnderstands => 'It understands your music';

  @override
  String get featureGroupSound => 'Sound';

  @override
  String get featureGroupPlayAlong => 'Play along';

  @override
  String get featureGroupLibrary => 'Your library';

  @override
  String get featureGroupPhone => 'Around your phone';

  @override
  String get featureSongAnalysisName => 'Song analysis';

  @override
  String get featureSongAnalysisLine =>
      'On-phone AI tags each song’s style, mood, tempo, key and language.';

  @override
  String get featureSearchName => 'Search by feeling';

  @override
  String get featureSearchLine => 'Search by mood, style, language, voice and instrument.';

  @override
  String get featureSmartPlaylistsName => 'Smart playlists';

  @override
  String get featureSmartPlaylistsLine => 'Set rules once; songs that fit join by themselves.';

  @override
  String get featureSoundMixesName => 'Sound mixes';

  @override
  String get featureSoundMixesLine =>
      'Home groups your library into mixes of songs that sound alike.';

  @override
  String get featureMusicMapName => 'Music map';

  @override
  String get featureMusicMapLine =>
      'Your music as a little town, with a neighbourhood for each kind of music.';

  @override
  String get featureMoreLikeThisName => 'More like this';

  @override
  String get featureMoreLikeThisLine =>
      'Songs in your library that sound close to the one playing.';

  @override
  String get featureShuffleSimilarityName => 'Shuffle by similarity';

  @override
  String get featureShuffleSimilarityLine => 'Each next song sounds like the one before.';

  @override
  String get featureEqualizerName => 'Equalizer';

  @override
  String get featureEqualizerLine =>
      'Simple or Advanced, with 8,850 headphone corrections on board.';

  @override
  String get featureLoudnessName => 'Loudness levelling';

  @override
  String get featureLoudnessLine => 'Every song plays at a similar volume: Quiet, Normal or Loud.';

  @override
  String get featureEffectsName => 'EQ & FX';

  @override
  String get featureEffectsLine => 'Eleven effects and ready-made sounds. Save your own sounds.';

  @override
  String get featureSongFileLine =>
      'A new file with your effects, speed and pitch. The original stays.';

  @override
  String get featureSpeedPitchName => 'Speed and pitch';

  @override
  String get featureSpeedPitchLine => 'From half to double speed, and six semitones up or down.';

  @override
  String get featureChordsName => 'Chords';

  @override
  String get featureChordsLine =>
      'The chords as the song plays, for guitar, piano, bass and ukulele.';

  @override
  String get featureProgressionsName => 'Chord progressions';

  @override
  String get featureProgressionsLine =>
      'The chords that repeat, by name. Jump to them, and see which songs share them.';

  @override
  String get featureLyricsName => 'Karaoke lyrics';

  @override
  String get featureLyricsLine => 'Lyrics follow the song line by line, or word by word.';

  @override
  String get featureTrimName => 'Trim song';

  @override
  String get featureTrimLine => 'Cut the quiet or the noise from the start or end of a song.';

  @override
  String get featureEditTagsName => 'Edit tags';

  @override
  String get featureEditTagsLine => 'Title, artist, album, cover, lyrics and more, with Undo.';

  @override
  String get featureStatsName => 'Your stats';

  @override
  String get featureStatsLine => 'How long you listened, when, and to whom. Counted on your phone.';

  @override
  String get featureFavouritesName => 'Favourites and ratings';

  @override
  String get featureFavouritesLine => 'A heart and 1 to 5 stars. Both work as playlist rules.';

  @override
  String get featurePlaylistFilesName => 'Import and export playlists';

  @override
  String get featurePlaylistFilesLine => 'M3U and M3U8 in; out alone or as a zip with the songs.';

  @override
  String get featureBackupName => 'Backup';

  @override
  String get featureBackupLine =>
      'Playlists, settings and song analysis, into a folder you choose.';

  @override
  String get featureDeleteName => 'Delete with Undo';

  @override
  String get featureDeleteLine => 'Deleted songs go to the phone’s trash first.';

  @override
  String get featureCarName => 'Android Auto';

  @override
  String get featureCarLine => 'Your playlists, sound mixes, folders and artists in the car.';

  @override
  String get featureWidgetsName => 'Widgets';

  @override
  String get featureWidgetsLine =>
      'Two home-screen widgets: play and skip, and Like on the large one.';

  @override
  String get featureSleepTimerName => 'Sleep timer';

  @override
  String get featureSleepTimerLine =>
      'Fades out after some minutes, or stops at the end of the song.';

  @override
  String get featureThemesName => 'Themes';

  @override
  String get featureThemesLine => 'Light, Dark, AMOLED black and four pastel themes.';

  @override
  String get featureLanguagesName => 'Eleven languages';

  @override
  String get featureLanguagesLine => 'Pick the app’s language in Settings.';

  @override
  String get featureTourLabel => 'What Suzu can do';

  @override
  String get featureTourSkip => 'Skip';

  @override
  String get featureTourNext => 'Next';

  @override
  String get featureTourDone => 'OK, let’s go';

  @override
  String get featureTourSeeAll => 'See all features';

  @override
  String featureTourDot(int number, int count, String title) {
    return '$number of $count: $title';
  }

  @override
  String get featureTourAnalysisTitle => 'Suzu understands your songs';

  @override
  String get featureTourAnalysisText =>
      'On-phone AI listens to each song once and tags its style, mood, tempo, key and the language sung.';

  @override
  String get featureTourMapTitle => 'Your music as a little town';

  @override
  String get featureTourMapText =>
      'Each neighbourhood is one of your styles. Visit one, or draw a walk and Suzu plays songs along the way.';

  @override
  String get featureTourMapCaption => 'Songs play in the order you walk';

  @override
  String get featureTourSmartTitle => 'Playlists that keep themselves up to date';

  @override
  String get featureTourSmartText =>
      'Set rules once, such as a mood and a tempo. New songs that fit join by themselves.';

  @override
  String get featureTourEffectsTitle => 'Make any song sound your way';

  @override
  String get featureTourEffectsText =>
      'EQ & FX has eleven effects and ready-made sounds. Save your own sounds, or save the song as a new file.';

  @override
  String get featureTourChordsTitle => 'Play along with the chords';

  @override
  String get featureTourChordsText =>
      'See the chords as the song plays, for guitar, piano, bass or ukulele. Suzu names the progression that repeats, and a tap jumps to it.';

  @override
  String get featureTourSimilarTitle => 'More like this';

  @override
  String get featureTourSimilarText =>
      'Play songs that sound close to the one you love, or shuffle so each song leads into the next.';

  @override
  String featureTourSampleSong(String song) {
    String _temp0 = intl.Intl.selectLogic(song, {
      'a': 'Paper Lanterns',
      'b': 'Slow Harbour',
      'c': 'Tin Umbrella',
      'd': 'Morning Tram',
      'e': 'Quiet Orbit',
      'other': 'Glass Garden',
    });
    return '$_temp0';
  }

  @override
  String featureTourSampleArtist(String song) {
    String _temp0 = intl.Intl.selectLogic(song, {'a': 'Mira Vale', 'other': 'The Low Tides'});
    return '$_temp0';
  }

  @override
  String get featureTourSampleStyle => 'Dream pop';

  @override
  String get featureTourSampleSound => 'Late drive';

  @override
  String featureTourRuleMood(String mood) {
    return 'Mood is $mood';
  }

  @override
  String featureTourRuleTempo(String tempo) {
    return 'Tempo under $tempo';
  }

  @override
  String get featureTourJoinCaption => 'New songs that fit join by themselves';

  @override
  String featureTourInstruments(String guitar, String piano, String bass, String ukulele) {
    return '$guitar · $piano · $bass · $ukulele';
  }

  @override
  String featureTourMoreLike(String title) {
    return 'More like $title';
  }

  @override
  String get featureTourShuffleCaption =>
      'Shuffle by similarity: each next song sounds like the one before';

  @override
  String get settingsGroupAbout => 'About';

  @override
  String get settingsAbout => 'About and credits';

  @override
  String get settingsAboutSubtitle => 'What’s new, licences';

  @override
  String get settingsEssentiaCredit =>
      'Music analysis by Essentia (MTG, Universitat Pompeu Fabra), CC BY-NC-SA 4.0';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsOpenSourceTitle => 'Open source (GPL-3.0)';

  @override
  String get settingsCreditsHeader => 'Credits';

  @override
  String get settingsCreditEssentiaModels => 'Essentia models';

  @override
  String get settingsCreditEssentiaModelsText =>
      'Style, singing, mood, danceability, party, acoustic, electronic and instruments. CC BY-NC-SA 4.0';

  @override
  String get settingsCreditEssentiaLibrary => 'Essentia library';

  @override
  String get settingsCreditEssentiaLibraryText => 'Tempo and key. AGPL-3.0';

  @override
  String get settingsCreditWhisper => 'Whisper';

  @override
  String get settingsCreditWhisperText =>
      'The language sung, with OpenAI’s “base” model run by whisper.cpp. MIT';

  @override
  String get settingsCreditChordMini => 'ChordMini';

  @override
  String get settingsCreditChordMiniText =>
      'Chords, with the BTC model by Jonggwon Park and others. MIT';

  @override
  String get settingsCreditTsumugi => 'Tsumugi Chords';

  @override
  String get settingsCreditTsumugiText => 'Detailed chords. CC BY-NC 4.0';

  @override
  String get settingsFontsHeader => 'Fonts and icons';

  @override
  String get settingsFontFigtree => 'Figtree';

  @override
  String get settingsFontRobotoFlex => 'Roboto Flex';

  @override
  String get settingsLicenceOfl => 'SIL Open Font License 1.1';

  @override
  String get settingsIconsMaterialSymbols => 'Material Symbols';

  @override
  String get settingsLicenceApache => 'Apache License 2.0';

  @override
  String get settingsAllLicences => 'All open-source licences';

  @override
  String get settingsOpenSourceRowSubtitle => 'View the code';

  @override
  String get aboutSourceSheetTitle => 'Free and open source';

  @override
  String get aboutSourceSheetSubtitle => 'GNU General Public License 3.0 (GPL-3.0)';

  @override
  String get aboutSourceFactRead => 'Anyone can read the code';

  @override
  String get aboutSourceFactReadText =>
      'So anyone can check what the app does with your music and data.';

  @override
  String get aboutSourceFactShare => 'Anyone can change and share it';

  @override
  String get aboutSourceFactShareText => 'Changed versions must stay open under the same licence.';

  @override
  String get aboutSourceClose => 'Close';

  @override
  String get aboutSourceOpenCode => 'Open the code';

  @override
  String get aboutPrivacyPolicy => 'Privacy policy';

  @override
  String get aboutPrivacyPolicySubtitle => 'What Suzu reads, keeps and sends';

  @override
  String aboutSourceNotOpened(String address) {
    return 'No app could open $address';
  }

  @override
  String aboutWhatsNewHeader(String version) {
    return 'What’s new in $version';
  }

  @override
  String get aboutWhatsNewSeeAll => 'See everything that’s new';

  @override
  String get aboutCreditAutoEq => 'AutoEq';

  @override
  String get aboutCreditAutoEqText =>
      'Headphone correction by Jaakko Pasanen, with headphone measurements by oratory1990 and crinacle. MIT';

  @override
  String get settingsReanalyse => 'Re-analyse library';

  @override
  String get settingsReanalyseSubtitle => 'Listen to every song again';

  @override
  String get settingsReanalyseTitle => 'Re-analyse your library?';

  @override
  String settingsReanalyseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The app listens to all $count songs again and makes new guesses for style, language, mood, instruments, tempo and key.',
      one:
          'The app listens to your 1 song again and makes new guesses for style, language, mood, instruments, tempo and key.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseFactTime => 'This takes a while';

  @override
  String get settingsReanalyseFactTimeText =>
      'It listens to each song, so a big library takes longer';

  @override
  String get settingsReanalyseFactBackground => 'It runs in the background';

  @override
  String get settingsReanalyseFactBackgroundText => 'You can keep listening.';

  @override
  String get settingsReanalyseFactBackgroundCharging =>
      'Only while the phone charges, as you chose. You can keep listening.';

  @override
  String get settingsReanalyseFactFixes => 'Your fixes are kept';

  @override
  String settingsReanalyseFactFixesText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count songs with tags you changed keep your answer. A new analysis never overwrites a fix.',
      one: '1 song with tags you changed keeps your answer. A new analysis never overwrites a fix.',
      zero: 'Tags you change are never overwritten.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseCancel => 'Cancel';

  @override
  String get settingsReanalyseConfirm => 'Re-analyse';

  @override
  String get settingsReanalyseStarted => 'Re-analysis started. It runs in the background.';

  @override
  String get settingsReanalyseStop => 'Cancel';

  @override
  String get settingsReanalyseStopped =>
      'Re-analysis stopped. Songs it did not reach yet keep their tags.';

  @override
  String get settingsThemeAmoled => 'AMOLED black';

  @override
  String get settingsThemeSheetSubtitle => 'Changes the colours of the whole app.';

  @override
  String get settingsThemeDone => 'Done';

  @override
  String get settingsThemeSystemNoteNowDark => 'Light or dark, the same as your phone. Now: dark.';

  @override
  String get settingsThemeSystemNoteNowLight =>
      'Light or dark, the same as your phone. Now: light.';

  @override
  String get settingsThemeSystemNowDark => 'Follow system · now dark';

  @override
  String get settingsThemeSystemNowLight => 'Follow system · now light';

  @override
  String get settingsAppLanguage => 'App language';

  @override
  String settingsAppLanguagePhone(String language) {
    return 'Phone’s language ($language)';
  }

  @override
  String get appLanguageOwnName => 'English';

  @override
  String get appLanguagePhoneTitle => 'Phone’s language';

  @override
  String appLanguagePhoneNote(String language) {
    return '$language, from your phone’s settings';
  }

  @override
  String get appLanguageSearchHint => 'Find a language';

  @override
  String appLanguageNoMatch(String query) {
    return 'No language matches “$query”';
  }

  @override
  String get appLanguageNoMatchHint => 'Try its name in English, like German.';

  @override
  String get settingsCreditInstruments => 'Instruments model';

  @override
  String get settingsCreditInstrumentsText =>
      'Trained on the MTG-Jamendo dataset by Pablo Alonso (MTG). CC BY-NC-SA 4.0';

  @override
  String get settingsLibrariesHeader => 'Libraries';

  @override
  String get settingsLicenceMit => 'MIT License';

  @override
  String get settingsLicenceBsd3 => 'BSD 3-Clause License';

  @override
  String get settingsLicencePublicDomain => 'Public domain';

  @override
  String get settingsLicenceAgpl3 => 'GNU Affero General Public License 3.0';

  @override
  String get settingsLicenceBsd2 => 'BSD 2-Clause License';

  @override
  String get settingsLicenceMpl2 => 'Mozilla Public License 2.0';

  @override
  String get settingsLicenceLgpl20 => 'GNU Library General Public License 2';

  @override
  String get settingsLicenceLgpl21 => 'GNU Lesser General Public License 2.1';

  @override
  String get settingsLicenceIsc => 'ISC License';

  @override
  String sentencesJoined(String first, String second) {
    return '$first $second';
  }

  @override
  String onboardingStepNumber(int number) {
    return '$number.';
  }

  @override
  String playlistsNewNumbered(int number) {
    return 'New playlist $number';
  }

  @override
  String get homeRecentlyPlayed => 'Recently played';

  @override
  String get homeRecentEmpty => 'Songs you play show here.';

  @override
  String get homeFavourites => 'Favourites';

  @override
  String get homeFavouritesEmpty => 'Tap the heart on any song to keep it here.';

  @override
  String get homeMostPlayed => 'Most played this month';

  @override
  String get homeMostPlayedEmpty =>
      'Your most-played songs appear here after a few days of listening.';

  @override
  String get homeMostPlayedNoHistory =>
      'Your most-played songs show here once you start listening.';

  @override
  String homePlayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plays',
      one: '1 play',
    );
    return '$_temp0';
  }

  @override
  String homePlaySong(String title) {
    return 'Play $title';
  }

  @override
  String get homeMoreLikeTitle => 'More like what you played';

  @override
  String homeMoreLikeSubtitle(String title) {
    return 'Sounds close to $title';
  }

  @override
  String homeMixTitle(String mood, String names) {
    return '$mood · $names & more';
  }

  @override
  String homeMixTitleAllNamed(String mood, String names) {
    return '$mood · $names';
  }

  @override
  String homeMixSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 · picked by sound';
  }

  @override
  String get homeMixWhyLibrary => 'Picked by sound from your library.';

  @override
  String homeMixWhyRecent(String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'this morning',
      'afternoon': 'this afternoon',
      'other': 'this evening',
    });
    return 'Sound close to your last songs, for $_temp0.';
  }

  @override
  String get homeMixWhyLateNight => 'Calmer mixes for late at night, after your last songs.';

  @override
  String homeSeeAllMixes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See all $count mixes',
      one: 'See 1 mix',
    );
    return '$_temp0';
  }

  @override
  String get homeHideRow => 'Hide this row';

  @override
  String homeMixHidden(String title) {
    return '“$title” hidden. It won’t come back on Home.';
  }

  @override
  String homeRowHidden(String title) {
    return '“$title” hidden';
  }

  @override
  String homeCollapseRow(String title) {
    return 'Collapse $title';
  }

  @override
  String homeExpandRow(String title) {
    return 'Expand $title';
  }

  @override
  String homeRowMoreFor(String title) {
    return 'More for $title';
  }

  @override
  String get homeAccessLostTitle => 'Music access was turned off';

  @override
  String get homeAccessLostMessage =>
      'Android turned it off, usually after a system update. Until it is back, the app can\'t play or find songs.';

  @override
  String get homeAccessTurnOn => 'Turn it back on';

  @override
  String get homeNoMusicTitle => 'No music found on this phone';

  @override
  String get homeNoMusicMessage =>
      'The app looked in Music and Download. Put songs there, or choose the folder where your music is.';

  @override
  String get homeChooseFolder => 'Choose music folder';

  @override
  String get homeScanAgain => 'Scan again';

  @override
  String get homeLoadError => 'Couldn\'t load Home';

  @override
  String get homeTryAgain => 'Try again';

  @override
  String homeMixWhyRecentStyle(String style, String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'this morning',
      'afternoon': 'this afternoon',
      'other': 'this evening',
    });
    return 'Sound close to your last $style songs, for $_temp0.';
  }

  @override
  String homeMixWhyLateNightStyle(String style) {
    return 'Calmer mixes for late at night, after your $style songs.';
  }

  @override
  String get homeYourLibrary => 'Your library';

  @override
  String get homeTileShuffleAll => 'Shuffle all';

  @override
  String get homeTileFavouritesHint => 'Your hearts';

  @override
  String get homeTileFolders => 'Folders';

  @override
  String homeTileFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders',
      one: '1 folder',
    );
    return '$_temp0';
  }

  @override
  String homeTileProgressionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in your songs',
      zero: 'None yet',
    );
    return '$_temp0';
  }

  @override
  String get playlistsExportAll => 'Export all playlists';

  @override
  String get playlistsNew => 'New playlist';

  @override
  String get playlistsFavourites => 'Favourites';

  @override
  String get playlistsFavouritesHint => 'Liked songs · tap the heart on any song';

  @override
  String get playlistsNone => 'No playlists yet. Tap New playlist to make one.';

  @override
  String playlistsRowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
      zero: 'No songs yet',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsAndLength(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 · $length';
  }

  @override
  String playlistsMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String playlistsHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String playlistsPlay(String name) {
    return 'Play $name';
  }

  @override
  String playlistsPlaying(String name) {
    return 'Playing “$name”';
  }

  @override
  String playlistsNoSongsIn(String name) {
    return 'No songs in “$name” yet';
  }

  @override
  String get playlistsOpenMenu => 'Open menu';

  @override
  String get playlistsAddSongs => 'Add songs';

  @override
  String addSongsTitle(String name) {
    return 'Add songs to “$name”';
  }

  @override
  String addSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 in it now';
  }

  @override
  String get addSongsSearch => 'Search your songs';

  @override
  String addSongsAlreadyIn(String artist) {
    return '$artist · Already in';
  }

  @override
  String addSongsNone(String query) {
    return 'No songs match “$query”.';
  }

  @override
  String addSongsMore(int shown, int count) {
    return 'Showing $shown of $count songs. Type to find more.';
  }

  @override
  String addSongsDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Added $_temp0 to “$name”';
  }

  @override
  String get addSongsPick => 'Pick songs to add';

  @override
  String addSongsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count songs',
      one: 'Add 1 song',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs here',
      one: '1 song here',
    );
    return '$_temp0';
  }

  @override
  String playlistsCountAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 · Already in';
  }

  @override
  String get playlistsRename => 'Rename';

  @override
  String get playlistsReorder => 'Reorder';

  @override
  String get playlistsSelectSongs => 'Select songs';

  @override
  String get playlistsShuffleOptions => 'Shuffle options';

  @override
  String get playlistsSortMyOrder => 'My order';

  @override
  String get playlistsSortMyOrderHint => 'Hold a song and drag it to change this order';

  @override
  String playlistsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total songs',
      one: '1 song',
    );
    return '$shown of $_temp0';
  }

  @override
  String smartShownOfSoFar(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total songs',
      one: '1 song',
    );
    return '$shown of $_temp0 so far';
  }

  @override
  String playlistsCountAndLength(String count, String length) {
    return '$count · $length';
  }

  @override
  String get smartNote => 'Built from rules you set. It updates by itself.';

  @override
  String get smartNoteAiTags =>
      'Built from rules you set. Uses AI tags, with your fixes, and updates by itself when tags change.';

  @override
  String get playlistsExport => 'Export';

  @override
  String get playlistsDelete => 'Delete';

  @override
  String playlistsCreated(String name) {
    return 'Created “$name”';
  }

  @override
  String get playlistsOpen => 'Open';

  @override
  String playlistsDeleted(String name) {
    return 'Deleted playlist “$name”';
  }

  @override
  String playlistsRenamed(String name) {
    return 'Renamed to “$name”';
  }

  @override
  String playlistsUndoNameTaken(String name) {
    return 'Couldn’t undo. Another playlist is called “$name” now.';
  }

  @override
  String playlistsRemoved(String title) {
    return 'Removed “$title”';
  }

  @override
  String get playlistsDone => 'Done';

  @override
  String get playlistsOrderSaved => 'New order saved';

  @override
  String playlistsSortedBy(String sort) {
    return 'Songs are sorted by $sort';
  }

  @override
  String get playlistsFilterIsOn => 'A filter is on';

  @override
  String get playlistsUseMyOrder => 'Use my order';

  @override
  String playlistsDragMode(String songs, String name) {
    return 'Drag mode. $songs in $name. Done is at the top right.';
  }

  @override
  String playlistsSongAt(String title, int place, int total) {
    return '$title, position $place of $total';
  }

  @override
  String playlistsSongPlace(int place, int total) {
    return 'Position $place of $total';
  }

  @override
  String get playlistsMoveSongs => 'Move songs';

  @override
  String get playlistsOrderUp => 'Move up';

  @override
  String get playlistsOrderDown => 'Move down';

  @override
  String get playlistsRemoveFromPlaylist => 'Remove from playlist';

  @override
  String get playlistsEmptyTitle => 'No songs yet';

  @override
  String get playlistsEmptyText => 'Use ⋮ › Add to playlist on any song.';

  @override
  String get playlistsGoToSongs => 'Go to your songs';

  @override
  String get playlistsFavouritesEmptyTitle => 'No favourites yet';

  @override
  String get playlistsFavouritesEmptyText => 'Tap the heart on any song to keep it here.';

  @override
  String get playlistsLoadFailed => 'Couldn\'t load your playlists';

  @override
  String get playlistsTryAgain => 'Try again';

  @override
  String get playlistsNameNewTitle => 'New playlist';

  @override
  String get playlistsNameRenameTitle => 'Rename playlist';

  @override
  String get playlistsNameNewSubtitle =>
      'It starts empty. Add songs with ⋮ › Add to playlist on any song.';

  @override
  String playlistsNameWithSongSubtitle(String title) {
    return '“$title” goes in first.';
  }

  @override
  String get playlistsNameField => 'Name';

  @override
  String get playlistsNameEmpty => 'Type a name first.';

  @override
  String playlistsNameTaken(String name) {
    return 'You already have a playlist called “$name”.';
  }

  @override
  String get playlistsCancel => 'Cancel';

  @override
  String get playlistsCreate => 'Create';

  @override
  String get playlistsAddTitle => 'Add to playlist';

  @override
  String get playlistsAddNewHint => 'Name it, then this song goes in first';

  @override
  String playlistsRemovedSongsFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Removed $_temp0 from “$name”';
  }

  @override
  String get smartSectionTitle => 'Smart playlists';

  @override
  String get smartSectionSubtitle => 'Built from rules you set.';

  @override
  String get smartNew => 'New smart playlist';

  @override
  String get smartNewHint => 'Pick rules, like Language is Japanese';

  @override
  String get smartNewHintAiOff => 'Pick rules, like Rating is 4 stars or more';

  @override
  String get smartNeedsAi => 'Needs AI features. They are off in Settings.';

  @override
  String get smartNeedsAiTitle => 'This playlist needs AI features';

  @override
  String smartNewNumbered(int number) {
    return 'New smart playlist $number';
  }

  @override
  String smartCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
      zero: 'No songs match',
    );
    return '$_temp0';
  }

  @override
  String smartCardCountSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs so far',
      one: '1 song so far',
      zero: 'No songs match so far',
    );
    return '$_temp0';
  }

  @override
  String get smartRulesJoin => ' · ';

  @override
  String get smartValuesAnd => ' and ';

  @override
  String get smartValuesOr => ' or ';

  @override
  String smartFieldName(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Style',
      'mood': 'Mood',
      'energy': 'Energy',
      'instrument': 'Instrument',
      'bpm': 'Tempo (BPM)',
      'key': 'Key',
      'vocals': 'Vocals',
      'language': 'Language',
      'artist': 'Artist',
      'album': 'Album',
      'folder': 'Folder',
      'progression': 'Chord progression',
      'year': 'Release year',
      'length': 'Length',
      'plays': 'Play count',
      'liked': 'Favourite',
      'other': 'Rating',
    });
    return '$_temp0';
  }

  @override
  String smartFieldWord(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Style',
      'mood': 'Mood',
      'energy': 'Energy',
      'instrument': 'Instrument',
      'bpm': 'BPM',
      'key': 'Key',
      'vocals': 'Vocals',
      'language': 'Language',
      'artist': 'Artist',
      'album': 'Album',
      'folder': 'Folder',
      'progression': 'Chord progression',
      'year': 'Year',
      'length': 'Length',
      'plays': 'Played',
      'liked': 'Favourite',
      'other': 'Rating',
    });
    return '$_temp0';
  }

  @override
  String smartOpWord(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'is': 'is',
      'isNot': 'is not',
      'has': 'has',
      'hasNo': 'has no',
      'isIn': 'is in',
      'isNotIn': 'is not in',
      'below': 'below',
      'orMore': 'or more',
      'between': 'between',
      'before': 'before',
      'from': 'from',
      'moreThan': 'more than',
      'longerThan': 'Longer than',
      'shorterThan': 'Shorter than',
      'other': 'fewer than',
    });
    return '$_temp0';
  }

  @override
  String smartOpChip(String field, String op) {
    return '$field $op';
  }

  @override
  String smartRule(String name, String op, String value) {
    return '$name $op $value';
  }

  @override
  String smartRuleWithoutName(String op, String value) {
    return '$op $value';
  }

  @override
  String smartRuleWithoutOp(String name, String value) {
    return '$name $value';
  }

  @override
  String smartFieldSub(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Like K-pop or Baroque',
      'mood': 'Relaxed, happy, sad, aggressive, party, acoustic',
      'energy': 'Calm, steady or energetic',
      'instrument': 'Piano, synth, drums, guitar, violin',
      'bpm': 'Like below 100, or 120 or more',
      'key': 'Like C major',
      'vocals': 'Has singing, or instrumental',
      'language': 'Language sung, like Japanese',
      'artist': 'One or more artists',
      'album': 'One or more albums',
      'folder': 'Where the files are',
      'progression': 'Like 1-5-6-4 · Axis progression',
      'year': 'Like from 2015',
      'length': 'Like shorter than 5:00',
      'plays': 'Like more than 10 times',
      'liked': 'Liked or not',
      'other': 'Like 4 stars or more',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValue(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'Calm',
      'steady': 'Steady',
      'other': 'Energetic',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValueLower(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'calm',
      'steady': 'steady',
      'other': 'energetic',
    });
    return '$_temp0';
  }

  @override
  String get smartVocalsYes => 'Yes, has singing';

  @override
  String get smartVocalsNo => 'No, instrumental';

  @override
  String get smartLikedYes => 'Liked';

  @override
  String get smartLikedNo => 'Not liked';

  @override
  String get smartYes => 'yes';

  @override
  String get smartNo => 'no';

  @override
  String smartRatingValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 stars',
      'fourOrMore': '4 stars or more',
      'threeOrMore': '3 stars or more',
      'twoOrMore': '2 stars or more',
      'rated': 'Rated',
      'other': 'Not rated',
    });
    return '$_temp0';
  }

  @override
  String smartRatingRuleValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 stars',
      'fourOrMore': '4 stars or more',
      'threeOrMore': '3 stars or more',
      'twoOrMore': '2 stars or more',
      'rated': 'any',
      'other': 'none',
    });
    return '$_temp0';
  }

  @override
  String get smartTopFolder => 'Music (top folder)';

  @override
  String smartTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      one: '1 time',
    );
    return '$_temp0';
  }

  @override
  String smartBetweenValue(int from, int to) {
    return '$from and $to';
  }

  @override
  String smartOrMoreValue(int number) {
    return '$number or more';
  }

  @override
  String smartLengthRange(String from, String to) {
    return '$from to $to';
  }

  @override
  String get smartLengthAny => 'Any length';

  @override
  String smartLengthAndMore(String time) {
    return '$time+';
  }

  @override
  String get smartLengthNoShortest => 'No shortest length';

  @override
  String get smartLengthNoLongest => 'No longest length';

  @override
  String smartSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds seconds',
      one: '1 second',
    );
    return '$_temp0';
  }

  @override
  String get smartEditRules => 'Edit rules';

  @override
  String get smartRename => 'Rename';

  @override
  String get smartDelete => 'Delete';

  @override
  String get smartEmptyTitle => 'No songs match right now';

  @override
  String get smartEmptyText => 'Change the rules to let more songs in.';

  @override
  String get smartAnalysisRunning => 'Analysis is still running, so more songs may match later.';

  @override
  String get smartBuilderEditTitle => 'Edit rules';

  @override
  String get smartAiOffNote =>
      'AI features are off, so rules on style, mood, instruments, tempo, key, vocals and language can’t be added or changed.';

  @override
  String get smartRulesHeading => 'Songs that match every rule';

  @override
  String get smartAiTag => 'AI tag';

  @override
  String get smartRuleOff => 'Can’t change while AI features are off';

  @override
  String smartChangeRule(String rule) {
    return 'Change rule: $rule';
  }

  @override
  String smartRemoveRule(String rule) {
    return 'Remove rule: $rule';
  }

  @override
  String smartRuleRemoved(String rule) {
    return 'Removed “$rule”';
  }

  @override
  String smartNoRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No rules yet, so all $count songs match. Add a rule to narrow it down.',
      one: 'No rules yet, so the 1 song matches. Add a rule to narrow it down.',
      zero: 'No rules yet. Add a rule to choose the songs.',
    );
    return '$_temp0';
  }

  @override
  String get smartAddRule => 'Add a rule';

  @override
  String get smartNone => 'No';

  @override
  String smartPreviewMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'songs match',
      one: 'song matches',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'songs match so far',
      one: 'song matches so far',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '…and $count more songs',
      one: '…and 1 more song',
    );
    return '$_temp0';
  }

  @override
  String get smartNoMatchTitle => 'No songs match';

  @override
  String get smartNoMatchText => 'Remove a rule, or pick more values in one.';

  @override
  String get smartNoMusicTitle => 'There is no music in your library yet';

  @override
  String get smartNoMusicText => 'Songs that match your rules show here once the app finds music.';

  @override
  String get smartNoMatchTextSoFar =>
      'Analysis is still running, so more songs may match later. Remove a rule, or pick more values in one.';

  @override
  String get smartSave => 'Save';

  @override
  String get smartSaveChanges => 'Save changes';

  @override
  String get smartNeedRule => 'Add at least one rule first';

  @override
  String smartSavedNew(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Saved “$name” · $_temp0';
  }

  @override
  String smartSaved(String name) {
    return 'Saved “$name”';
  }

  @override
  String get smartOpen => 'Open';

  @override
  String get smartAddRuleSubtitle => 'Songs must match every rule.';

  @override
  String get smartGroupAi => 'AI tags';

  @override
  String get smartGroupChords => 'From chords';

  @override
  String get smartGroupFiles => 'Your files and listening';

  @override
  String get smartAiOffGroupNote =>
      'AI features are off. Turn them on in Settings to use these rules.';

  @override
  String get smartFieldInUse => 'In use · tap to change';

  @override
  String get smartFieldOffAi => 'Off while AI features are off';

  @override
  String get smartFromFiles => 'From your music files.';

  @override
  String smartHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'mood': 'A song can have several moods, like happy and party.',
      'energy': 'From danceability and mood, on a Calm to Energetic scale.',
      'language': 'Language sung. Shown only when the AI is sure.',
      'folder': 'Songs in sub-folders count too.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String smartHintBpm(int mediumFrom, int fastFrom) {
    return 'Beats per minute. Slow is under $mediumFrom, fast is $fastFrom or more.';
  }

  @override
  String smartYearHint(int withYear, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs have a year in their tags. The rest never match.',
      one: '1 song has a year in its tags. The rest never match.',
    );
    return '$withYear of $_temp0';
  }

  @override
  String get smartNoPlays => 'No play history yet. It counts from your first play.';

  @override
  String smartSearchValues(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Search styles',
      'key': 'Search keys',
      'language': 'Search languages',
      'artist': 'Search artists',
      'album': 'Search albums',
      'other': 'Search folders',
    });
    return '$_temp0';
  }

  @override
  String smartMoreValues(int count) {
    return '$count more. Type to find them.';
  }

  @override
  String smartNoValues(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'ai': 'None detected in your songs yet.',
      'other': 'None in your songs yet.',
    });
    return '$_temp0';
  }

  @override
  String smartNothingCalled(String query) {
    return 'Nothing called “$query”.';
  }

  @override
  String smartValueSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String smartValueGroupSongs(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$group · $_temp0';
  }

  @override
  String smartNumberLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'bpm': 'BPM', 'plays': 'Times', 'other': 'Year'});
    return '$_temp0';
  }

  @override
  String get smartFrom => 'From';

  @override
  String get smartTo => 'To';

  @override
  String get smartAnd => 'and';

  @override
  String smartLiveMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'songs match with this rule',
      one: 'song matches with this rule',
    );
    return '$_temp0';
  }

  @override
  String smartLiveMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'songs match with this rule so far',
      one: 'song matches with this rule so far',
    );
    return '$_temp0';
  }

  @override
  String get smartPickOneToCount => 'Pick at least one to see how many songs match';

  @override
  String get smartPickNumberToCount => 'Pick a number to see how many songs match';

  @override
  String get smartPickLengthToCount => 'Move a handle to see how many songs match';

  @override
  String get smartCancel => 'Cancel';

  @override
  String get smartAddRuleButton => 'Add rule';

  @override
  String get smartDone => 'Done';

  @override
  String get smartSongsWith => 'Songs with';

  @override
  String get smartAnyOfThese => 'Any of these';

  @override
  String get smartAllOfThese => 'All of these';

  @override
  String get smartHowItMatches => 'How it matches';

  @override
  String get exportPlaylistTitle => 'Export playlist';

  @override
  String get exportAllTitle => 'Export all playlists';

  @override
  String exportPlaylistSubtitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '“$name” · $_temp0';
  }

  @override
  String exportAllSubtitle(int playlistCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount playlists',
      one: '1 playlist',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount songs',
      one: '1 song',
    );
    return '$_temp0, $_temp1. One file for each playlist.';
  }

  @override
  String get exportWhoOpens => 'Who will open the file?';

  @override
  String get exportForPhone => 'For another app on this phone';

  @override
  String get exportForPhoneHint => 'Lists each song\'s full place on the phone';

  @override
  String get exportForComputer => 'For a computer';

  @override
  String get exportForComputerHint => 'Works when you copy your whole Music folder over';

  @override
  String get exportFileLooks => 'What the file looks like';

  @override
  String get exportFirstFile => 'First file';

  @override
  String exportMoreSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more songs',
      one: '1 more song',
    );
    return '…and $_temp0';
  }

  @override
  String get exportFileNameSeparator => ' · ';

  @override
  String get exportSaveTo => 'Save to';

  @override
  String get exportChange => 'Change';

  @override
  String exportChangeFolder(String folder) {
    return 'Change folder, now $folder';
  }

  @override
  String get exportUtf8Note =>
      'Saved as M3U8 text, so Japanese and Korean song names stay correct.';

  @override
  String get exportShare => 'Share';

  @override
  String get exportSave => 'Save';

  @override
  String exportSaved(String name, int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Exported “$name” ($_temp0) to $folder';
  }

  @override
  String exportSavedAll(int playlistCount, int songCount, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount playlists',
      one: '1 playlist',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount songs',
      one: '1 song',
    );
    return 'Exported $_temp0 ($_temp1) to $folder';
  }

  @override
  String get exportFailed => 'Couldn\'t save the file. Try again.';

  @override
  String get exportLoadFailed => 'Couldn\'t load the songs to export.';

  @override
  String get exportNothing => 'There are no songs to export.';

  @override
  String get exportFallbackFileName => 'Playlist';

  @override
  String exportSnapshotNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Saves the $_temp0 it holds now. The file will not change later.';
  }

  @override
  String get exportSnapshotNoteAll =>
      'Smart playlists save the songs they hold now. The files will not change later.';

  @override
  String exportChoiceTitle(String name) {
    return 'Export “$name”';
  }

  @override
  String exportChoiceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0. What do you want to save?';
  }

  @override
  String get exportChoiceFile => 'Playlist file only';

  @override
  String get exportChoiceFileHint => 'A small .m3u8 file. The songs stay where they are.';

  @override
  String get exportChoiceZip => 'Playlist and its songs';

  @override
  String exportChoiceZipHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count song files',
      one: '1 song file',
    );
    return 'One .zip with the playlist file and the $_temp0';
  }

  @override
  String exportChoiceZipHintSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count song files',
      one: '1 song file',
    );
    return 'One .zip with the playlist file and the $_temp0 · $size';
  }

  @override
  String exportChoiceSnapshot(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Saves the $_temp0 it holds now.';
  }

  @override
  String exportMegabytes(int count) {
    return '$count MB';
  }

  @override
  String exportGigabytes(String amount) {
    return '$amount GB';
  }

  @override
  String exportZipTitle(String file) {
    return 'Save “$file”';
  }

  @override
  String exportZipSubtitle(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0 · $size';
  }

  @override
  String get exportZipInside => 'Inside the .zip';

  @override
  String exportZipMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more song files',
      one: '1 more song file',
    );
    return '…and $_temp0';
  }

  @override
  String get exportZipNote =>
      'The playlist file points to the songs next to it, so it works wherever the .zip is unpacked.';

  @override
  String get exportZipDownload => 'Download';

  @override
  String get exportCancel => 'Cancel';

  @override
  String exportZipSaving(String done, String total) {
    return 'Saving… $done of $total';
  }

  @override
  String exportZipSaved(String file, String folder) {
    return 'Saved “$file” to $folder';
  }

  @override
  String get exportZipStopped => 'Export stopped. Nothing was saved.';

  @override
  String exportZipLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count song files can’t be read, so they are left out.',
      one: '1 song file can’t be read, so it is left out.',
    );
    return '$_temp0';
  }

  @override
  String exportZipNoSpace(String size) {
    return 'Not enough space for $size. Nothing was saved.';
  }

  @override
  String exportZipTooLarge(String size) {
    return 'This storage can’t hold a file of $size. Nothing was saved.';
  }

  @override
  String exportZipSongUnreadable(String file) {
    return 'Couldn’t read “$file”. Nothing was saved.';
  }

  @override
  String get exportZipFolderGone => 'Couldn’t save in this folder. Nothing was saved.';

  @override
  String get exportZipFailed => 'Couldn’t save the .zip. Nothing was saved.';

  @override
  String exportZipInterrupted(String file) {
    return 'The app closed before “$file” was saved. Export it again.';
  }

  @override
  String get searchFieldLabel => 'Search songs, artists, albums, playlists and lyrics';

  @override
  String get searchFieldHint => 'Songs, artists, albums, lyrics';

  @override
  String get searchClearField => 'Clear search';

  @override
  String get searchRecent => 'Recent searches';

  @override
  String get searchClear => 'Clear';

  @override
  String get searchRecentEmpty => 'Searches you run show here. They stay on this phone.';

  @override
  String searchRemoveRecent(String query) {
    return 'Remove $query from recent searches';
  }

  @override
  String get searchRecentCleared => 'Recent searches cleared';

  @override
  String get searchBrowseBy => 'Browse by';

  @override
  String get searchBrowseStyles => 'Styles';

  @override
  String get searchBrowseLanguages => 'Languages sung';

  @override
  String searchChipLabel(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$label, $_temp0';
  }

  @override
  String get searchGroupSongs => 'Songs';

  @override
  String get searchGroupArtists => 'Artists';

  @override
  String get searchGroupAlbums => 'Albums';

  @override
  String get searchGroupPlaylists => 'Playlists';

  @override
  String get searchSeeAll => 'See all';

  @override
  String get searchShowLess => 'Show less';

  @override
  String searchArtistAndAlbum(String artist, String album) {
    return '$artist · $album';
  }

  @override
  String searchNoResults(String query) {
    return 'No results for “$query”';
  }

  @override
  String get searchNoResultsHint =>
      'Check the spelling, or try fewer words, an artist name or one line of the lyrics.';

  @override
  String get searchClearSearch => 'Clear search';

  @override
  String get searchLoadFailed => 'Couldn\'t load your library for search';

  @override
  String searchArtistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Artist · $_temp0';
  }

  @override
  String searchAlbumRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Album · $_temp0';
  }

  @override
  String searchFavouritesRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
      zero: 'Your hearted songs',
    );
    return 'Playlist · $_temp0';
  }

  @override
  String searchPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
      zero: 'No songs yet',
    );
    return 'Playlist · $_temp0';
  }

  @override
  String searchSmartPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Smart playlist · $_temp0';
  }

  @override
  String searchSoundMixRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Sound mix · $_temp0';
  }

  @override
  String get searchBrowseNoteAnalysing => 'Counts cover the songs analysed so far.';

  @override
  String get searchBrowseHoldHint => 'Hold a language to hide it.';

  @override
  String searchHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs stay',
      one: '1 song stays',
    );
    return 'Hid “$label”. Its $_temp0.';
  }

  @override
  String get searchVocals => 'Vocals';

  @override
  String get searchInstrumental => 'Instrumental';

  @override
  String get searchClearBlocks => 'Clear all';

  @override
  String searchJoin(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {'and': 'and', 'other': 'or'});
    return '$_temp0';
  }

  @override
  String searchJoinLabel(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {
      'and': 'Joined with and. Change to or',
      'other': 'Joined with or. Change to and',
    });
    return '$_temp0';
  }

  @override
  String searchBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'style',
      'language': 'language',
      'voice': 'voice',
      'mood': 'mood',
      'other': 'instrument',
    });
    return '$_temp0';
  }

  @override
  String searchRemoveBlock(String label, String kind) {
    return 'Remove $label ($kind) from the search';
  }

  @override
  String searchPhraseLanguage(String language) {
    return 'sung in $language';
  }

  @override
  String get searchPhraseVocals => 'with vocals';

  @override
  String get searchPhraseInstrumental => 'instrumental';

  @override
  String searchPhraseMood(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'relaxed',
      'happy': 'happy',
      'sad': 'sad',
      'aggressive': 'aggressive',
      'party': 'good for a party',
      'other': 'acoustic',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseMoodFeel(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'a relaxed feel',
      'happy': 'a happy feel',
      'sad': 'a sad feel',
      'aggressive': 'an aggressive feel',
      'party': 'a party feel',
      'other': 'an acoustic feel',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseWithFeel(String feel) {
    return 'with $feel';
  }

  @override
  String searchPhraseInstrument(String instrument) {
    return 'with $instrument';
  }

  @override
  String searchWordsOr(String left, String right) {
    return '$left or $right';
  }

  @override
  String searchWordsAnd(String left, String right) {
    return '$left and $right';
  }

  @override
  String searchWordsGroup(String words) {
    return '($words)';
  }

  @override
  String searchWordsEitherThenAll(String either, String rest) {
    return '$either, and $rest';
  }

  @override
  String searchSentenceThatAre(String words) {
    return 'Songs that are $words';
  }

  @override
  String searchSentence(String words) {
    return 'Songs $words';
  }

  @override
  String searchSentenceWithText(String sentence, String text) {
    return '$sentence, and match “$text”';
  }

  @override
  String searchSentenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '· $_temp0';
  }

  @override
  String searchPlayingFromText(String text) {
    return 'Search “$text”';
  }

  @override
  String searchPlayingFromBlocks(String blocks) {
    return 'Search: $blocks';
  }

  @override
  String searchPlayingFromTextAndBlocks(String text, String blocks) {
    return 'Search “$text” · $blocks';
  }

  @override
  String searchOpenLabelPage(String label) {
    return 'Open $label page';
  }

  @override
  String get searchAddToSearch => 'Add to search:';

  @override
  String searchSuggestionMeta(String kind, int count) {
    return '· $kind · $count';
  }

  @override
  String searchSuggestionLabel(String label, String kind, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Add $label, $kind, $_temp0, to the search';
  }

  @override
  String searchBlocksNoMatch(String blocks) {
    return 'No songs match $blocks';
  }

  @override
  String searchBlocksNoMatchWithText(String blocks, String text) {
    return 'No songs match $blocks and “$text”';
  }

  @override
  String get searchBlocksNoMatchHintMany => 'Remove a block above, or join them with “or”.';

  @override
  String get searchBlocksNoMatchHintOne => 'Try another word, or remove the block above.';

  @override
  String get searchSwitchToOr => 'Switch to or';

  @override
  String searchFilterName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'voice': 'Voice',
      'style': 'Style',
      'language': 'Language',
      'mood': 'Mood',
      'other': 'Instruments',
    });
    return '$_temp0';
  }

  @override
  String searchFilterPicked(String name, int count) {
    return '$name, $count picked';
  }

  @override
  String get searchPickerFindStyle => 'Find a style';

  @override
  String get searchPickerFindInstrument => 'Find an instrument';

  @override
  String get searchPickerHint => 'Tap to add. Tap a picked one to take it out.';

  @override
  String get searchPickerFieldLabel => 'Find a label to add';

  @override
  String searchPickerStylesCapped(int shown, int total) {
    return 'Showing the $shown biggest of $total styles. Type to find the rest.';
  }

  @override
  String get searchPickerKeepTyping => 'Keep typing to see more.';

  @override
  String searchPickerNone(String query) {
    return 'No label starts with “$query”';
  }

  @override
  String get searchPickerNoneHint => 'Only labels your songs have are listed.';

  @override
  String get searchPickerNotAnalysed => 'Labels show here once your songs are analysed.';

  @override
  String searchPickerShowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Show $_temp0';
  }

  @override
  String get searchPickerDone => 'Done';

  @override
  String get nowPlayingPlayingFrom => 'Playing from';

  @override
  String get nowPlayingClose => 'Close Now playing';

  @override
  String get nowPlayingNothing => 'Nothing is playing';

  @override
  String get nowPlayingAddFavourite => 'Add to Favourites';

  @override
  String get nowPlayingRemoveFavourite => 'Remove from Favourites';

  @override
  String get nowPlayingAddedToFavourites => 'Added to Favourites';

  @override
  String get nowPlayingRemovedFromFavourites => 'Removed from Favourites';

  @override
  String get nowPlayingRepeatOff => 'Repeat off';

  @override
  String get nowPlayingRepeatAll => 'Repeat all';

  @override
  String get nowPlayingRepeatOne => 'Repeat this song';

  @override
  String get aiTagOpenHint => 'open Song info';

  @override
  String get nowPlayingSeek => 'Position in song';

  @override
  String nowPlayingSeekValue(String position, String duration) {
    return '$position of $duration';
  }

  @override
  String get nowPlayingMoreLikeThis => 'More like this';

  @override
  String get nowPlayingSongInfo => 'Song info';

  @override
  String get nowPlayingQueue => 'Queue';

  @override
  String nowPlayingMoreLikeSubtitle(String title) {
    return 'Songs in your library that sound close to $title.';
  }

  @override
  String get nowPlayingVeryClose => 'Very close match';

  @override
  String get nowPlayingCloseMatch => 'Close match';

  @override
  String get nowPlayingLooselySimilar => 'Loosely similar';

  @override
  String get nowPlayingMoreLikeNone =>
      'No other songs in your library sound close to this one yet.';

  @override
  String get nowPlayingMoreLikeError => 'Couldn\'t find songs like this one. Try again later.';

  @override
  String get nowPlayingPlayTheseNext => 'Play these next';

  @override
  String nowPlayingUpNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Up next: $_temp0 that sound like this';
  }

  @override
  String nowPlayingPlaySong(String title) {
    return 'Play $title';
  }

  @override
  String nowPlayingSongInfoSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get nowPlayingRatingLabel => 'Your rating · optional';

  @override
  String nowPlayingRateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get nowPlayingRatingNote => 'You can use ratings as a filter in playlists.';

  @override
  String get nowPlayingRatingNoteRated =>
      'Tap the same star again to clear. You can use ratings as a filter in playlists.';

  @override
  String get nowPlayingTagsLabel => 'Tags';

  @override
  String get nowPlayingNotAnalysed => 'Not analysed yet';

  @override
  String get nowPlayingCantAnalyse => 'Can’t be analysed';

  @override
  String get nowPlayingStyleLabel => 'Style';

  @override
  String get nowPlayingVoiceLabel => 'Voice';

  @override
  String get nowPlayingLanguageLabel => 'Language';

  @override
  String get nowPlayingTempoLabel => 'Tempo';

  @override
  String get nowPlayingKeyLabel => 'Key';

  @override
  String get nowPlayingMoodLabel => 'Mood';

  @override
  String get nowPlayingEnergyLabel => 'Energy';

  @override
  String get nowPlayingHintSure => 'Fairly sure';

  @override
  String get nowPlayingHintMaybe => 'Not sure, a rough guess';

  @override
  String get nowPlayingHintUnsure => 'Too unsure to name';

  @override
  String get nowPlayingFixedByYou => 'Fixed by you';

  @override
  String get nowPlayingVocals => 'Vocals';

  @override
  String get nowPlayingInstrumental => 'Instrumental';

  @override
  String get nowPlayingLanguageUnsure => 'Unsure';

  @override
  String nowPlayingLanguageMaybe(String language) {
    return 'Maybe $language, too unsure to show';
  }

  @override
  String get nowPlayingNoSinging => 'No singing';

  @override
  String nowPlayingTempo(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'slow',
      'medium': 'medium',
      'other': 'fast',
    });
    return '$bpm BPM ($_temp0)';
  }

  @override
  String get nowPlayingEnergyCalm => 'Calm';

  @override
  String get nowPlayingEnergyEnergetic => 'Energetic';

  @override
  String get nowPlayingFile => 'File';

  @override
  String get nowPlayingLength => 'Length';

  @override
  String get nowPlayingMenuLabel => 'More options';

  @override
  String get nowPlayingAdd => 'Add';

  @override
  String get nowPlayingAddLabel => 'Add to playlist';

  @override
  String get sleepTimerTitle => 'Sleep timer';

  @override
  String get sleepTimerMenuOn => 'Sleep timer · on';

  @override
  String get sleepTimerSubtitle => 'Music fades out and stops.';

  @override
  String sleepTimerMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get sleepTimerOneHour => '1 hour';

  @override
  String get sleepTimerEndOfSong => 'End of this song';

  @override
  String get sleepTimerTurnOff => 'Turn off the timer';

  @override
  String sleepTimerStopsIn(String time) {
    return 'Music stops in $time';
  }

  @override
  String get sleepTimerStopsAfterSong => 'Music stops after this song';

  @override
  String get sleepTimerCancel => 'Cancel';

  @override
  String get sleepTimerOff => 'Sleep timer off';

  @override
  String libraryJoined(String first, String second) {
    return '$first · $second';
  }

  @override
  String libraryChipCount(String label, int count) {
    return '$label  $count';
  }

  @override
  String get queueTitle => 'Queue';

  @override
  String get queueClose => 'Close queue';

  @override
  String get queueNowPlaying => 'NOW PLAYING';

  @override
  String queuePlayingFrom(String listName) {
    return 'Playing from $listName';
  }

  @override
  String get queueAddedByYou => 'Added by you';

  @override
  String queueAddedByYouCount(String songs) {
    return '$songs · play next';
  }

  @override
  String get queueUpNext => 'Up next';

  @override
  String queueThenFrom(String listName) {
    return 'Then from $listName';
  }

  @override
  String queueMoreSongs(int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      hidden,
      locale: localeName,
      other: '$hidden more songs',
      one: '1 more song',
    );
    return '$_temp0';
  }

  @override
  String queueShowMore(int count) {
    return 'Show $count more';
  }

  @override
  String get queuePlayNext => 'Play next';

  @override
  String get queueRemove => 'Remove';

  @override
  String queueRemoved(String title) {
    return 'Removed “$title”';
  }

  @override
  String queuePlaysNext(String title) {
    return '“$title” plays next';
  }

  @override
  String queuePlaysNextCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs play next',
      one: '1 song plays next',
    );
    return '$_temp0';
  }

  @override
  String queueDragHandle(String title) {
    return 'Reorder $title. Long-press and drag to move it.';
  }

  @override
  String get queueEmptyTitle => 'Nothing up next';

  @override
  String get queueEmptyMessage => 'When this song ends, the music stops.';

  @override
  String get queuePlayMoreLikeThis => 'Play more like this';

  @override
  String queueHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs before this one',
      one: '1 song before this one',
    );
    return '$_temp0';
  }

  @override
  String get queueNoHistory => 'No songs before this one';

  @override
  String queueHistoryShowingLast(int shown, int total) {
    return 'Showing the last $shown of $total';
  }

  @override
  String queuePlaySong(String title) {
    return 'Play $title';
  }

  @override
  String get queueClear => 'Clear';

  @override
  String queueCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cleared $count songs you added',
      one: 'Cleared 1 song you added',
    );
    return '$_temp0';
  }

  @override
  String get homeMixNamesSeparator => ', ';

  @override
  String get mixesNamesSeparator => ', ';

  @override
  String get mixesStylesSeparator => ', ';

  @override
  String get nowPlayingStyleSeparator => ' · ';

  @override
  String nowPlayingEnergyLevel(String word) {
    String _temp0 = intl.Intl.selectLogic(word, {
      'calm': 'Calm',
      'steady': 'Steady',
      'other': 'Energetic',
    });
    return '$_temp0';
  }

  @override
  String tagFixTitle(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Wrong style?',
      'language': 'Wrong language?',
      'vocals': 'Singing or instrumental?',
      'bpm': 'Wrong tempo?',
      'longFile': 'Mix or one piece?',
      'other': 'Wrong key?',
    });
    return '$_temp0';
  }

  @override
  String tagFixSongLine(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get tagFixBackToSongInfo => 'Back to song info';

  @override
  String get aiTagMix => 'Mix of many songs';

  @override
  String aiTagMixStyle(String style) {
    return 'Mix · $style';
  }

  @override
  String get songInfoLongFileLabel => 'Long file';

  @override
  String get songInfoLongFileMix => 'Mix of many songs';

  @override
  String get songInfoLongFileMixHint => 'Tempo and key change from song to song';

  @override
  String get songInfoLongFileOnePiece => 'One piece';

  @override
  String get songInfoLongFileOnePieceHint => 'One song, with its own tempo and key';

  @override
  String songInfoAppSaid(String value) {
    return 'The app said: $value';
  }

  @override
  String get songInfoMixValue => 'Mix';

  @override
  String get songInfoMixChanges => 'Changes from song to song';

  @override
  String get songInfoMixBlend => 'A blend of the whole mix';

  @override
  String get songInfoMixBlendRough => 'A blend of the whole mix, a rough guess';

  @override
  String get songInfoMixLanguage => 'From one part of the mix';

  @override
  String get tagFixAppGuessed => 'The app guessed';

  @override
  String tagFixLongMixNote(int minutes, String word) {
    return 'Over $minutes minutes, and “$word” is in its name.';
  }

  @override
  String tagFixLongOnePieceNote(int minutes) {
    return 'Over $minutes minutes, but no word like “mix” in its name.';
  }

  @override
  String get tagFixThisIsMix => 'This is a mix';

  @override
  String get tagFixThisIsMixDetail =>
      'Many songs in one file. Tempo and key show “Mix”, and it stays out of tempo and key filters.';

  @override
  String get tagFixThisIsOnePiece => 'This is one piece';

  @override
  String get tagFixThisIsOnePieceDetail =>
      'One long song or piece. It shows its own tempo and key.';

  @override
  String get tagFixMarkedMix => 'Marked as a mix';

  @override
  String get tagFixMarkedOnePiece => 'Marked as one piece';

  @override
  String get tagFixBackToApp => 'Back to the app’s guess';

  @override
  String get tagFixMixGuess => 'Mix (changes from song to song)';

  @override
  String tagFixMixHeardTempo(int minutes, int bpm) {
    return 'For the middle $minutes minutes it heard $bpm BPM.';
  }

  @override
  String tagFixMixHeardKey(int minutes, String key) {
    return 'For the middle $minutes minutes it heard $key.';
  }

  @override
  String get tagFixAiGuessed => 'The AI guessed';

  @override
  String get tagFixPickRight => 'Pick the right answer';

  @override
  String tagFixStyleGuessNote(int percent) {
    return 'Songs show under each guess of $percent% or more.';
  }

  @override
  String tagFixPercent(int percent) {
    return '$percent%';
  }

  @override
  String tagFixLanguageSure(int percent) {
    return '$percent% sure';
  }

  @override
  String tagFixLanguageTooUnsure(int percent) {
    return '$percent% sure, too unsure to show';
  }

  @override
  String get tagFixNoSinging => 'No singing';

  @override
  String get tagFixUnknown => 'Unknown';

  @override
  String get tagFixHasSinging => 'Has singing';

  @override
  String get tagFixInstrumental => 'Instrumental';

  @override
  String tagFixTempoGuess(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'slow',
      'medium': 'medium',
      'other': 'fast',
    });
    return 'Tempo $bpm BPM ($_temp0)';
  }

  @override
  String tagFixKeyGuess(String key) {
    return 'Key: $key';
  }

  @override
  String tagFixNoteName(String note) {
    String _temp0 = intl.Intl.selectLogic(note, {
      'C': 'C',
      'Cs': 'C#',
      'D': 'D',
      'Eb': 'E♭',
      'E': 'E',
      'F': 'F',
      'Fs': 'F#',
      'G': 'G',
      'Ab': 'A♭',
      'A': 'A',
      'Bb': 'B♭',
      'other': 'B',
    });
    return '$_temp0';
  }

  @override
  String tagFixKeyValue(String note, String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'major', 'other': 'minor'});
    return '$note $_temp0';
  }

  @override
  String tagFixSearchHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Type a style, like K-pop',
      'other': 'Type a language, like Korean',
    });
    return '$_temp0';
  }

  @override
  String tagFixSearchLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Search styles',
      'other': 'Search languages',
    });
    return '$_temp0';
  }

  @override
  String tagFixAiGuessPercent(int percent) {
    return 'AI guess, $percent%';
  }

  @override
  String get tagFixTheAisGuess => 'The AI’s guess';

  @override
  String get tagFixTheAppsGuess => 'The app’s guess';

  @override
  String get tagFixKeepTyping => 'Keep typing to see more.';

  @override
  String tagFixNoMatch(String field, String typed) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Nothing starts with “$typed”. The AI only knows a fixed list of styles.',
      'other': 'Nothing starts with “$typed”. The AI only knows a fixed list of languages.',
    });
    return '$_temp0';
  }

  @override
  String get tagFixNoSingingChoice => 'It has no singing';

  @override
  String get tagFixNoSingingChoiceDetail => 'Marks it Instrumental and removes the language';

  @override
  String tagFixAlsoRemovesLanguage(String language) {
    return 'Also removes the language ($language)';
  }

  @override
  String get tagFixTempoSlower => '1 BPM slower';

  @override
  String get tagFixTempoFaster => '1 BPM faster';

  @override
  String get tagFixTempoField => 'Tempo in BPM';

  @override
  String get tagFixBpm => 'BPM';

  @override
  String get tagFixTempoHelp => 'Tempo guesses are often half or double the real speed.';

  @override
  String tagFixHalfTempo(int bpm) {
    return 'Half: $bpm BPM';
  }

  @override
  String tagFixDoubleTempo(int bpm) {
    return 'Double: $bpm BPM';
  }

  @override
  String get tagFixSaveTempo => 'Save tempo';

  @override
  String get tagFixSaveKey => 'Save key';

  @override
  String get tagFixKeyNote => 'Key note';

  @override
  String tagFixScale(String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'Major', 'other': 'Minor'});
    return '$_temp0';
  }

  @override
  String get tagFixNone => 'None of these / don’t tag';

  @override
  String tagFixNoneDetail(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'The song shows under no style',
      'language': 'No language is shown',
      'vocals': 'Voice is not shown',
      'bpm': 'No tempo is shown',
      'other': 'No key is shown',
    });
    return '$_temp0';
  }

  @override
  String get tagFixStaysInApp =>
      'Your fix stays in this app. It is not written into the music file.';

  @override
  String tagFixStyleSet(String style) {
    return 'Style set to $style';
  }

  @override
  String tagFixLanguageSet(String language) {
    return 'Language set to $language';
  }

  @override
  String tagFixMoodSet(String mood) {
    return 'Mood set to $mood';
  }

  @override
  String tagFixTempoSet(int bpm) {
    return 'Tempo set to $bpm BPM';
  }

  @override
  String tagFixKeySet(String key) {
    return 'Key set to $key';
  }

  @override
  String tagFixTagRemoved(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Style tag removed',
      'language': 'Language removed',
      'vocals': 'Voice tag removed',
      'bpm': 'Tempo tag removed',
      'other': 'Key tag removed',
    });
    return '$_temp0';
  }

  @override
  String get tagFixMarkedInstrumental => 'Marked Instrumental';

  @override
  String get tagFixMarkedInstrumentalLanguageToo => 'Marked Instrumental. Language removed too.';

  @override
  String get tagFixMarkedSinging => 'Marked as having singing';

  @override
  String tagFixAiSaid(String value) {
    return 'AI said: $value';
  }

  @override
  String get tagFixBackToAi => 'Back to the AI’s guess';

  @override
  String get tagFixLoadError => 'Couldn’t load this song’s tags.';

  @override
  String get tagFixSimilarTitle => 'Fix similar songs too?';

  @override
  String tagFixSimilarLanguage(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count songs that sound like this are also tagged $language. $language will be removed from them.',
      one:
          '1 song that sounds like this is also tagged $language. $language will be removed from it.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarVoice(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count songs that sound like this are also tagged $language. They will be marked Instrumental, and $language removed.',
      one:
          '1 song that sounds like this is also tagged $language. It will be marked Instrumental, and $language removed.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarStyle(int count, String style) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count songs that sound like this are also tagged $style and in the same folder. Their style tags will be removed.',
      one:
          '1 song that sounds like this is also tagged $style and in the same folder. Its style tag will be removed.',
    );
    return '$_temp0';
  }

  @override
  String tagFixTaggedLanguage(String language, int percent) {
    return 'Tagged $language, $percent% sure';
  }

  @override
  String tagFixTaggedStyle(String style) {
    return 'Tagged $style';
  }

  @override
  String get tagFixSimilarNote =>
      'Only a suggestion, from how the songs sound. Untick any song that is right.';

  @override
  String get tagFixNotNow => 'Not now';

  @override
  String tagFixFixSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fix $count songs',
      one: 'Fix 1 song',
      zero: 'Fix none',
    );
    return '$_temp0';
  }

  @override
  String tagFixFixedMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixed $count more songs',
      one: 'Fixed 1 more song',
    );
    return '$_temp0';
  }

  @override
  String get queueAddedByYouBadge => 'Added by you';

  @override
  String get languageEn => 'English';

  @override
  String get languageZh => 'Chinese';

  @override
  String get languageDe => 'German';

  @override
  String get languageEs => 'Spanish';

  @override
  String get languageRu => 'Russian';

  @override
  String get languageKo => 'Korean';

  @override
  String get languageFr => 'French';

  @override
  String get languageJa => 'Japanese';

  @override
  String get languagePt => 'Portuguese';

  @override
  String get languageTr => 'Turkish';

  @override
  String get languagePl => 'Polish';

  @override
  String get languageCa => 'Catalan';

  @override
  String get languageNl => 'Dutch';

  @override
  String get languageAr => 'Arabic';

  @override
  String get languageSv => 'Swedish';

  @override
  String get languageIt => 'Italian';

  @override
  String get languageId => 'Indonesian';

  @override
  String get languageHi => 'Hindi';

  @override
  String get languageFi => 'Finnish';

  @override
  String get languageVi => 'Vietnamese';

  @override
  String get languageHe => 'Hebrew';

  @override
  String get languageUk => 'Ukrainian';

  @override
  String get languageEl => 'Greek';

  @override
  String get languageMs => 'Malay';

  @override
  String get languageCs => 'Czech';

  @override
  String get languageRo => 'Romanian';

  @override
  String get languageDa => 'Danish';

  @override
  String get languageHu => 'Hungarian';

  @override
  String get languageTa => 'Tamil';

  @override
  String get languageNo => 'Norwegian';

  @override
  String get languageTh => 'Thai';

  @override
  String get languageUr => 'Urdu';

  @override
  String get languageHr => 'Croatian';

  @override
  String get languageBg => 'Bulgarian';

  @override
  String get languageLt => 'Lithuanian';

  @override
  String get languageLa => 'Latin';

  @override
  String get languageMi => 'Maori';

  @override
  String get languageMl => 'Malayalam';

  @override
  String get languageCy => 'Welsh';

  @override
  String get languageSk => 'Slovak';

  @override
  String get languageTe => 'Telugu';

  @override
  String get languageFa => 'Persian';

  @override
  String get languageLv => 'Latvian';

  @override
  String get languageBn => 'Bengali';

  @override
  String get languageSr => 'Serbian';

  @override
  String get languageAz => 'Azerbaijani';

  @override
  String get languageSl => 'Slovenian';

  @override
  String get languageKn => 'Kannada';

  @override
  String get languageEt => 'Estonian';

  @override
  String get languageMk => 'Macedonian';

  @override
  String get languageBr => 'Breton';

  @override
  String get languageEu => 'Basque';

  @override
  String get languageIs => 'Icelandic';

  @override
  String get languageHy => 'Armenian';

  @override
  String get languageNe => 'Nepali';

  @override
  String get languageMn => 'Mongolian';

  @override
  String get languageBs => 'Bosnian';

  @override
  String get languageKk => 'Kazakh';

  @override
  String get languageSq => 'Albanian';

  @override
  String get languageSw => 'Swahili';

  @override
  String get languageGl => 'Galician';

  @override
  String get languageMr => 'Marathi';

  @override
  String get languagePa => 'Punjabi';

  @override
  String get languageSi => 'Sinhala';

  @override
  String get languageKm => 'Khmer';

  @override
  String get languageSn => 'Shona';

  @override
  String get languageYo => 'Yoruba';

  @override
  String get languageSo => 'Somali';

  @override
  String get languageAf => 'Afrikaans';

  @override
  String get languageOc => 'Occitan';

  @override
  String get languageKa => 'Georgian';

  @override
  String get languageBe => 'Belarusian';

  @override
  String get languageTg => 'Tajik';

  @override
  String get languageSd => 'Sindhi';

  @override
  String get languageGu => 'Gujarati';

  @override
  String get languageAm => 'Amharic';

  @override
  String get languageYi => 'Yiddish';

  @override
  String get languageLo => 'Lao';

  @override
  String get languageUz => 'Uzbek';

  @override
  String get languageFo => 'Faroese';

  @override
  String get languageHt => 'Haitian Creole';

  @override
  String get languagePs => 'Pashto';

  @override
  String get languageTk => 'Turkmen';

  @override
  String get languageNn => 'Nynorsk';

  @override
  String get languageMt => 'Maltese';

  @override
  String get languageSa => 'Sanskrit';

  @override
  String get languageLb => 'Luxembourgish';

  @override
  String get languageMy => 'Myanmar';

  @override
  String get languageBo => 'Tibetan';

  @override
  String get languageTl => 'Tagalog';

  @override
  String get languageMg => 'Malagasy';

  @override
  String get languageAs => 'Assamese';

  @override
  String get languageTt => 'Tatar';

  @override
  String get languageHaw => 'Hawaiian';

  @override
  String get languageLn => 'Lingala';

  @override
  String get languageHa => 'Hausa';

  @override
  String get languageBa => 'Bashkir';

  @override
  String get languageJw => 'Javanese';

  @override
  String get languageSu => 'Sundanese';

  @override
  String get languageYue => 'Cantonese';

  @override
  String languageCodeFallback(String code) {
    return 'Language code $code';
  }

  @override
  String instrumentTagName(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'Piano',
      'synth': 'Synth',
      'drums': 'Drums',
      'guitar': 'Guitar',
      'other': 'Violin',
    });
    return '$_temp0';
  }

  @override
  String instrumentTagNameLower(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'piano',
      'synth': 'synth',
      'drums': 'drums',
      'guitar': 'guitar',
      'other': 'violin',
    });
    return '$_temp0';
  }

  @override
  String instrumentNoTag(String instrument) {
    return 'No $instrument';
  }

  @override
  String tagKindName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'Style',
      'language': 'Language',
      'mood': 'Mood',
      'other': 'Instrument',
    });
    return '$_temp0';
  }

  @override
  String get appSongInfoWrong => 'Wrong?';

  @override
  String get appSongInfoChange => 'Change';

  @override
  String get shuffleTitle => 'Shuffle';

  @override
  String get shuffleScopeWholeLibrary => 'Whole library';

  @override
  String get shuffleKindOff => 'Off';

  @override
  String get shuffleKindOffDetail => 'Songs play in list order';

  @override
  String get shuffleKindRandom => 'Shuffle';

  @override
  String get shuffleKindRandomDetail => 'Random order';

  @override
  String get shuffleKindSimilarity => 'Shuffle by similarity';

  @override
  String get shuffleKindSimilarityDetail =>
      'Each next song sounds like the one before. Same matching as More like this.';

  @override
  String shuffleButtonTooltip(String kind) {
    return 'Shuffle: $kind';
  }

  @override
  String get onboardingWelcomeBody =>
      'A free player for the songs you own. It works offline and understands your music.';

  @override
  String get onboardingAccessBody =>
      'Android will ask for “Music and audio”, so the app can find and play the songs on this phone.';

  @override
  String get onboardingAccessFactOnlyAudio => 'Only music and audio files';

  @override
  String get onboardingAccessFactOnlyAudioHint => 'Not your photos, videos or other files.';

  @override
  String get onboardingAccessFactFilesKept => 'Your files stay as they are';

  @override
  String get onboardingAccessFactFilesKeptHint =>
      'The app only changes or deletes a file when you ask.';

  @override
  String get onboardingAccessFactNothingSent => 'Nothing is sent anywhere';

  @override
  String get onboardingAccessFactNothingSentHint => 'Your music stays on this phone.';

  @override
  String get onboardingDeniedBody =>
      'Without it, the app can\'t find any songs. Tap Try again and choose Allow.';

  @override
  String get onboardingDeniedNote =>
      'Android asks twice at most. After that, music access can only be turned on in the phone\'s settings.';

  @override
  String get onboardingBlockedTitle => 'Turn on music access in settings';

  @override
  String get onboardingBlockedBody =>
      'Android won\'t ask again. You can still turn it on in the phone\'s settings for this app.';

  @override
  String onboardingBlockedStepOpen(String button) {
    return 'Tap $button.';
  }

  @override
  String onboardingBlockedStepPermissions(String permissions, String musicAndAudio) {
    return 'Tap $permissions, then $musicAndAudio.';
  }

  @override
  String onboardingBlockedStepAllow(String allow) {
    return 'Choose $allow, then come back. The app moves on by itself.';
  }

  @override
  String get onboardingAndroidPermissions => 'Permissions';

  @override
  String get onboardingAndroidMusicAndAudio => 'Music and audio';

  @override
  String get onboardingAndroidAllow => 'Allow';

  @override
  String get onboardingFoldersBody =>
      'Untick folders you don\'t want in your library, such as audiobooks or ringtones. This keeps them out of your songs and mixes.';

  @override
  String onboardingFoldersSummary(String songs, String folders) {
    return '$songs in $folders';
  }

  @override
  String onboardingFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders',
      one: '1 folder',
    );
    return '$_temp0';
  }

  @override
  String onboardingFoldersSummarySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders skipped. Their songs stay out of the app, but are not deleted.',
      one: '1 folder skipped. Its songs stay out of the app, but are not deleted.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersSummaryAllTicked => 'All ticked';

  @override
  String onboardingFoldersLookLikeNotMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders looked like audiobooks or ringtones, so they start unticked.',
      one: '1 folder looked like audiobooks or ringtones, so it starts unticked.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersNoneLookLikeNotMusic =>
      'None of your folders look like audiobooks or ringtones.';

  @override
  String onboardingFolderLooksLike(String kind) {
    return 'looks like $kind';
  }

  @override
  String onboardingFolderRowHint(String songs, String looksLike) {
    return '$songs · $looksLike';
  }

  @override
  String get onboardingAnalysisBody =>
      'The app listens to each song once to tag its style, mood and tempo. This powers “More like this” and the mixes on Home.';

  @override
  String get onboardingAnalysisFactOnPhone => 'On this phone';

  @override
  String get onboardingAnalysisFactOnPhoneHint => 'Nothing leaves the phone, and it works offline.';

  @override
  String get onboardingAnalysisFactBackground => 'In the background';

  @override
  String get onboardingAnalysisFactBackgroundHint => 'Keep using the app.';

  @override
  String get onboardingAnalysisFactCharging => 'Fastest while charging';

  @override
  String shuffleSheetStartList(String list) {
    return 'Start $list in a new order.';
  }

  @override
  String get shuffleSheetStartLibrary => 'Shuffle the whole library.';

  @override
  String shuffleSheetPlayingFrom(String list) {
    return 'Playing from $list. Changes what plays next.';
  }

  @override
  String shuffleSimilarityPartial(int analysed, int total) {
    return '$analysed of $total songs are analysed so far. The rest play after them, in random order.';
  }

  @override
  String get shuffleSimilarityAiOff => 'Needs AI features. They are off in Settings.';

  @override
  String get shuffleSimilarityNoSongsAnalysed =>
      'Needs song analysis. No songs are analysed yet. Start it in Settings.';

  @override
  String get shuffleSimilarityAnalysing =>
      'Needs song analysis. Analysis has started; this works once the first batch of songs is ready.';

  @override
  String get shuffleSimilarityNoneInList => 'None of these songs are analysed yet.';

  @override
  String shuffleCoversList(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Shuffles the $count songs in $list',
      one: 'Shuffles the 1 song in $list',
    );
    return '$_temp0';
  }

  @override
  String shuffleCoversLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Shuffles all $count songs',
      one: 'Shuffles the 1 song',
    );
    return '$_temp0';
  }

  @override
  String get shuffleDone => 'Done';

  @override
  String get shuffleOn => 'Shuffle on';

  @override
  String get shuffleSimilarityOn => 'Shuffle by similarity on';

  @override
  String get shuffleOffSnack => 'Shuffle off · back to the list order';

  @override
  String get shuffleOptions => 'Options';

  @override
  String shuffleSnackFromPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 from playlist “$name”';
  }

  @override
  String shuffleSnackFromSmartPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 from smart playlist “$name”';
  }

  @override
  String shuffleSnackFromMix(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 from the mix “$name”';
  }

  @override
  String shuffleSnackFromAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 from album “$name”';
  }

  @override
  String shuffleSnackByArtist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 by $name';
  }

  @override
  String shuffleSnackFromFolder(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 from folder “$name”';
  }

  @override
  String shuffleSnackFromStyle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 in the style “$name”';
  }

  @override
  String shuffleSnackFromLanguage(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 sung in $name';
  }

  @override
  String shuffleSnackFromFavourites(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 from Favourites';
  }

  @override
  String shuffleSnackFromSearch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 from your search results';
  }

  @override
  String shuffleSnackFromRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 from Recently played';
  }

  @override
  String shuffleSnackFromMostPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 from Most played';
  }

  @override
  String shuffleSnackFromOther(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 from “$name”';
  }

  @override
  String shuffleSnackFromMood(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 tagged “$name”';
  }

  @override
  String shuffleSnackFromInstrument(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 with $name';
  }

  @override
  String shuffleSnackFromProgression(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 with the chord progression “$name”';
  }

  @override
  String shuffleSnackFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 from your library';
  }

  @override
  String shuffleSnackWholeLibrary(int count) {
    return 'all $count songs in your library';
  }

  @override
  String shuffleSnackRandom(String what) {
    return 'Shuffling $what';
  }

  @override
  String shuffleSnackSimilarity(String what) {
    return 'Shuffling by similarity · $what';
  }

  @override
  String shuffleSnackTapAgain(String message) {
    return '$message · Tap again for Shuffle by similarity';
  }

  @override
  String get shuffleSnackSimilarityExplained =>
      'Shuffle by similarity · Each next song sounds like the one before.';

  @override
  String shuffleSnackSimilarityExplainedPartial(int analysed, int total) {
    return 'Shuffle by similarity · Each next song sounds like the one before. $analysed of $total are analysed; the rest play after them.';
  }

  @override
  String get shuffleTapHintTurnOn => 'turn on Shuffle';

  @override
  String get shuffleTapHintNext => 'change shuffle';

  @override
  String get shuffleTapHintTurnOff => 'turn shuffle off';

  @override
  String get shuffleMoreWays => 'More ways to shuffle';

  @override
  String get shuffleRowOff => 'Shuffle is off';

  @override
  String get shuffleRowOn => 'Shuffle is on';

  @override
  String get shuffleRowSimilarityOn => 'Shuffle by similarity is on';

  @override
  String get shuffleRowSimilarityDetail => 'Each next song sounds like the one before';

  @override
  String shuffleUpNextShuffled(String songs) {
    return '$songs · shuffled';
  }

  @override
  String shuffleUpNextShuffledBySimilarity(String songs) {
    return '$songs · shuffled by similarity';
  }

  @override
  String get shuffleWholeLibrary => 'Shuffle whole library';

  @override
  String shuffleEmptyQueueHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Shuffle whole library plays all $count songs in random order.',
      one: 'Shuffle whole library plays the 1 song in random order.',
    );
    return '$_temp0';
  }

  @override
  String get shuffleEmptyQueueMoreLikeThisHint =>
      'More like this adds songs that sound like this one.';

  @override
  String get shuffleAiOffFallback =>
      'AI features off, so Shuffle by similarity is now plain Shuffle';

  @override
  String tagFamilyFixTitle(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Wrong mood?',
      'other': 'Wrong instrument?',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyShown => 'Shown';

  @override
  String get tagFamilyNotShown => 'Not shown';

  @override
  String tagFamilyMoodRule(int percent) {
    return 'A mood shows when the AI is at least $percent% sure. The strongest of the first four always shows. A song that is both Sad and Relaxed shows only Sad.';
  }

  @override
  String get tagFamilyTurnOnMoods => 'Turn on every mood that fits';

  @override
  String get tagFixSaveMood => 'Save mood';

  @override
  String tagFamilyInstrumentRule(int rank, int percent) {
    return 'An instrument shows when it is one of the $rank the AI hears most, at $percent% or more.';
  }

  @override
  String tagFamilyRemovesTag(String tag) {
    return 'Removes $tag from this song';
  }

  @override
  String get tagFamilyAddMissing => 'Add a missing one';

  @override
  String tagFamilyAiSure(int percent) {
    return 'The AI: $percent% sure';
  }

  @override
  String tagFamilyNoneDetail(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'No mood is shown',
      'other': 'No instrument is shown',
    });
    return '$_temp0';
  }

  @override
  String tagFamilyRemoved(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Mood tags removed',
      'other': 'Instrument tags removed',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyNone => 'None';

  @override
  String get songInfoInstrumentsLabel => 'Instruments';

  @override
  String songInfoTagChipLabel(String tag) {
    return '$tag. Wrong? Change it';
  }

  @override
  String get songInfoAddInstrument => 'Add an instrument';

  @override
  String get stylesMoodsAndInstruments => 'Moods and instruments';

  @override
  String get songInfoMoodSeparator => ' · ';

  @override
  String get songInfoInstrumentsWrongLabel => 'Instruments are wrong? Change it';

  @override
  String get songInfoNotTagged => 'Not tagged';

  @override
  String get songInfoNoStyle => 'No style';

  @override
  String get songInfoNoLanguage => 'No language';

  @override
  String get songInfoLanguageNotShown => 'Not shown';

  @override
  String songInfoLanguageHiddenHint(String language) {
    return 'You hid $language. Show it again in Library › Styles.';
  }

  @override
  String get songInfoLanguageRemovedHint => 'Removed when you marked it Instrumental';

  @override
  String songInfoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String songInfoRowWrongLabel(String label) {
    return '$label is wrong? Change it';
  }

  @override
  String get songInfoLoudnessLabel => 'Loudness';

  @override
  String songInfoLoudnessValue(String loudness) {
    return '$loudness LUFS';
  }

  @override
  String get songInfoLoudnessNotMeasured => 'Not measured yet';

  @override
  String get songInfoLoudnessCantMeasure => 'Can’t be measured';

  @override
  String get songInfoLoudnessFromTag => 'From the file’s ReplayGain tag';

  @override
  String songInfoLoudnessDbLouder(String db) {
    return '$db dB louder';
  }

  @override
  String songInfoLoudnessDbQuieter(String db) {
    return '$db dB quieter';
  }

  @override
  String songInfoLoudnessTarget(String target, String name) {
    return 'your target of $target LUFS ($name)';
  }

  @override
  String songInfoLoudnessTargetUnnamed(String target) {
    return 'your target of $target LUFS';
  }

  @override
  String songInfoLoudnessReaches(String change, String output, String target) {
    return 'Loudness levelling makes it $change on $output, to reach $target.';
  }

  @override
  String songInfoLoudnessMostAdded(String change, String output, String missing, String target) {
    return 'Loudness levelling makes it $change on $output, the most Suzu adds. It stays $missing than $target.';
  }

  @override
  String songInfoLoudnessMostTaken(String change, String output, String missing, String target) {
    return 'Loudness levelling makes it $change on $output, the most Suzu takes away. It stays $missing than $target.';
  }

  @override
  String songInfoLoudnessOnTarget(String target) {
    return 'Already at $target, so loudness levelling leaves it as it is.';
  }

  @override
  String songInfoLoudnessOff(String output) {
    return 'Loudness levelling is off for $output, so it doesn’t change this song.';
  }

  @override
  String get songInfoLoudnessNextStart => 'This starts the next time you play the song.';

  @override
  String songInfoLoudnessUnknownUnchanged(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'The song may be silent, too short or damaged, so',
      'other': 'Suzu measures it when it analyses the song. Until then',
    });
    return '$_temp0 loudness levelling leaves it as it is.';
  }

  @override
  String songInfoLoudnessUnknownChanged(String why, String change, String loudness) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'The song may be silent, too short or damaged, so',
      'other': 'Suzu measures it when it analyses the song. Until then',
    });
    return '$_temp0 loudness levelling makes it $change, as if it were $loudness LUFS.';
  }

  @override
  String songInfoLoudnessUnknownOff(String why, String output) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'The song may be silent, too short or damaged.',
      'other': 'Suzu measures it when it analyses the song.',
    });
    return '$_temp0 Loudness levelling is off for $output, so it doesn’t change this song.';
  }

  @override
  String get songInfoLoudnessSoftening =>
      '“Soften loud parts” also turns down any loud parts in it.';

  @override
  String get songInfoLoudnessUnit => 'LUFS is the unit for how loud a song sounds on average.';

  @override
  String get songInfoLoudnessScaleQuieter => 'Quieter';

  @override
  String get songInfoLoudnessScaleLouder => 'Louder';

  @override
  String get songInfoLoudnessKeyFile => 'The file';

  @override
  String get songInfoLoudnessKeyAfter => 'After levelling';

  @override
  String get songInfoLoudnessKeyTarget => 'Your target';

  @override
  String get songInfoLoudnessSettings => 'Loudness levelling settings';

  @override
  String tagFixFamilyTagRemoved(String tag) {
    return '$tag removed';
  }

  @override
  String tagFixFamilyTagAdded(String tag) {
    return '$tag added';
  }

  @override
  String tagFixAiGuessAlsoRemovesLanguage(String language) {
    return 'The AI’s guess. Also removes the language ($language)';
  }

  @override
  String stylesTagChipLabel(String label, String kind, String songs) {
    return '$label, $kind, $songs';
  }

  @override
  String get libraryFilterInstruments => 'Instruments';

  @override
  String analysisRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done of $total songs analysed',
      one: '$done of 1 song analysed',
    );
    return '$_temp0';
  }

  @override
  String analysisStarting(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Starting to analyse $total songs',
      one: 'Starting to analyse 1 song',
    );
    return '$_temp0';
  }

  @override
  String get analysisTimeLeftNotKnown => 'Working out the time left';

  @override
  String get analysisTimeLeftUnderAMinute => 'Less than a minute left';

  @override
  String analysisTimeLeftMinutes(int minutes) {
    return 'About $minutes min left';
  }

  @override
  String analysisTimeLeftHours(int hours) {
    return 'About $hours h left';
  }

  @override
  String analysisTimeLeftHoursMinutes(int hours, int minutes) {
    return 'About $hours h $minutes min left';
  }

  @override
  String get analysisWaitingForCharging => 'Paused · waiting for charging';

  @override
  String analysisSongsDone(int done, int total) {
    return '$done of $total songs done';
  }

  @override
  String analysisSongsAnalysed(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done of $total songs analysed',
      one: '$done of 1 song analysed',
    );
    return '$_temp0';
  }

  @override
  String get analysisStartNow => 'Start now';

  @override
  String get analysisStartedNowSnack => 'Analysing now, without waiting for charging';

  @override
  String settingsAiAllAnalysed(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'All $total songs analysed',
      one: '1 song analysed',
    );
    return '$_temp0';
  }

  @override
  String settingsAiNotRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$done of $total songs analysed · not running',
      zero: 'Not started',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStart => 'Start song analysis';

  @override
  String settingsAnalysisStartSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs not analysed yet. You picked “Not now” at setup.',
      one: '1 song not analysed yet. You picked “Not now” at setup.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStartButton => 'Start';

  @override
  String get settingsAnalysisStartsWhenCharging => 'Song analysis starts when the phone charges';

  @override
  String get settingsAnalysisStarted => 'Song analysis started';

  @override
  String get settingsAnalysisChargingOnly => 'Analyse only while charging';

  @override
  String get settingsAnalysisPause => 'Pause song analysis';

  @override
  String get settingsAnalysisPauseButton => 'Pause';

  @override
  String get settingsAnalysisPaused => 'Song analysis is paused';

  @override
  String settingsAnalysisNotAnalysedYet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs not analysed yet.',
      one: '1 song not analysed yet.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisResume => 'Resume';

  @override
  String onboardingDoneAnalysingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All set. Analysing $count songs in the background.',
      one: 'All set. Analysing 1 song in the background.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingDoneAnalysing => 'All set. Analysing your songs in the background.';

  @override
  String get onboardingDoneWhenCharging => 'All set. Analysis starts when the phone charges.';

  @override
  String get onboardingDoneNotNow => 'All set. Start song analysis any time in Settings.';

  @override
  String get speedPitchTitle => 'Speed and pitch';

  @override
  String get speedPitchSubtitle => 'For this song and the ones after it, until you reset.';

  @override
  String speedPitchSetBySound(String what, String sound) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': '“$sound” sets this speed. A change here changes your effects.',
      'pitch': '“$sound” sets this pitch. A change here changes your effects.',
      'other': '“$sound” sets this speed and pitch. A change here changes your effects.',
    });
    return '$_temp0';
  }

  @override
  String speedPitchSetByEffects(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': 'Your effects set this speed. A change here changes them.',
      'pitch': 'Your effects set this pitch. A change here changes them.',
      'other': 'Your effects set this speed and pitch. A change here changes them.',
    });
    return '$_temp0';
  }

  @override
  String get speedPitchSpeed => 'Speed';

  @override
  String get speedPitchPitch => 'Pitch';

  @override
  String get speedPitchReset => 'Reset';

  @override
  String get speedPitchResetSpeed => 'Reset speed';

  @override
  String get speedPitchResetPitch => 'Reset pitch';

  @override
  String get speedPitchFollowsSpeed => 'Pitch follows speed';

  @override
  String get speedPitchFollowsSpeedHint =>
      'Like a record: slower sounds lower, faster sounds higher.';

  @override
  String get speedPitchFooter => 'Pitch moves the key up or down without changing the speed.';

  @override
  String speedPitchSpeedValue(String speed) {
    return '$speed×';
  }

  @override
  String speedPitchPitchValue(String semitones) {
    return '$semitones st';
  }

  @override
  String speedPitchBadgeLabel(String value) {
    return 'Speed and pitch changed: $value. Open speed and pitch';
  }

  @override
  String get settingsGroupPlayback => 'Playback';

  @override
  String get settingsBatteryHelper => 'Music stops in the background?';

  @override
  String get settingsBatteryHelperSubtitle => 'Battery helper: steps for Samsung, Xiaomi, Pixel';

  @override
  String get playbackRowTitle => 'Playback';

  @override
  String get playbackRowSubtitle => 'Gapless, fades, start page';

  @override
  String get playbackPageTitle => 'Playback';

  @override
  String get playbackGroupBetweenSongs => 'Between songs';

  @override
  String get playbackGapless => 'Gapless playback';

  @override
  String get playbackGaplessSubtitle =>
      'No silence between tracks of an album that flows on, like a live record';

  @override
  String get playbackSongFade => 'Fade between songs';

  @override
  String get playbackSongFadeOff => 'Off';

  @override
  String get playbackSongFadeShort => 'Short';

  @override
  String get playbackSongFadeLong => 'Long';

  @override
  String get playbackSongFadeOffSubtitle => 'Songs play one after another.';

  @override
  String get playbackSongFadeShortSubtitle =>
      'The end of each song fades out and the next fades in, over 2 seconds.';

  @override
  String get playbackSongFadeLongSubtitle =>
      'The end of each song fades out and the next fades in, over 6 seconds.';

  @override
  String get playbackFadeOnPause => 'Fade on pause and play';

  @override
  String get playbackFadeOnPauseSubtitle => 'The volume eases out and in, instead of a hard stop';

  @override
  String get playbackGroupStartStop => 'Starting and stopping';

  @override
  String get playbackStartPage => 'Open the app on';

  @override
  String get playbackStartHome => 'Home';

  @override
  String get playbackStartLibrary => 'Library';

  @override
  String get playbackStartLast => 'Last page';

  @override
  String playbackStartSnack(String page) {
    return 'Next time, the app opens on $page';
  }

  @override
  String get playbackStartLastSnack => 'Next time, the app opens on the page you left';

  @override
  String get playbackResumeAfterCall => 'Resume after a call';

  @override
  String get playbackResumeAfterCallSubtitle =>
      'Music pauses for a call and plays again when it ends';

  @override
  String get playbackHeadphones => 'Play when headphones are plugged in';

  @override
  String get playbackHeadphonesSubtitle => 'Wired and USB headphones';

  @override
  String get playbackGroupAdvanced => 'Advanced';

  @override
  String get playbackSkipSilence => 'Skip silence';

  @override
  String get playbackSkipSilenceSubtitle => 'Skips long quiet parts at the start and end of songs';

  @override
  String get batteryHelperTitle => 'Battery helper';

  @override
  String get batteryHelperIntro =>
      'Some phones close apps in the background to save battery, so music stops when the screen is off. These steps let the app keep playing.';

  @override
  String get batteryUseOptimisedTitle => 'Battery use: Optimised';

  @override
  String get batteryUseOptimisedBody => 'Android may stop the music after a while.';

  @override
  String get batteryUseUnrestrictedTitle => 'Battery use: Unrestricted';

  @override
  String get batteryUseUnrestrictedBody => 'Android won’t stop the music.';

  @override
  String get batteryUseRestrictedTitle => 'Battery use: Restricted';

  @override
  String get batteryUseRestrictedBody =>
      'Android stops the music when the app is in the background. Choose “Unrestricted”.';

  @override
  String get batteryUseUnknownTitle => 'The app couldn’t check battery use on this phone';

  @override
  String get batteryUseUnknownBody =>
      'If music stops when the screen is off, follow the steps below.';

  @override
  String get batteryOpenSettings => 'Open battery settings';

  @override
  String get batteryOpenSettingsFailed =>
      'Couldn’t open the battery settings. Open the Settings app, then Apps.';

  @override
  String get batteryStepsHeader => 'Steps for your phone';

  @override
  String get batteryPhoneBrand => 'Phone brand';

  @override
  String get batteryBrandSamsung => 'Samsung';

  @override
  String get batteryBrandXiaomi => 'Xiaomi';

  @override
  String get batteryBrandPixel => 'Pixel';

  @override
  String get batteryBrandOther => 'Other';

  @override
  String batteryStepsSamsung(String app) {
    return 'Open Settings › Apps › $app › Battery.\nChoose “Unrestricted”.\nOpen Settings › Battery › Background usage limits.\nCheck that $app is not under “Sleeping apps” or “Deep sleeping apps”. You can add it to “Never sleeping apps”.';
  }

  @override
  String batteryStepsXiaomi(String app) {
    return 'Open Settings › Apps › Manage apps › $app.\nTurn on “Autostart”.\nTap “Battery saver” and choose “No restrictions”.\nOpen Recent apps, press and hold $app, and tap the lock. Clearing recent apps then leaves it running.';
  }

  @override
  String batteryStepsPixel(String app) {
    return 'Open Settings › Apps › $app › App battery usage.\nChoose “Unrestricted”.';
  }

  @override
  String batteryStepsOther(String app) {
    return 'Open Settings › Apps › $app.\nFind “Battery” and choose “Unrestricted”, “No restrictions” or “Don’t optimise”.';
  }

  @override
  String get batteryNotePixel => 'Pixel phones rarely stop music. Do this only if it happens.';

  @override
  String get batteryNoteOther => 'dontkillmyapp.com has steps for most brands.';

  @override
  String get batteryCheckHeader => 'Check that it works';

  @override
  String get batteryCheckLockTitle => 'Play a song and lock the phone';

  @override
  String get batteryCheckLockBody =>
      'Leave it for 10 minutes. If the music still plays, you are done.';

  @override
  String get batteryCheckSaverTitle => 'Battery saver can still stop it';

  @override
  String get batteryCheckSaverBody =>
      'When Battery saver is on, some phones stop all background apps.';

  @override
  String get batteryCredit =>
      'Steps follow dontkillmyapp.com. Menu names differ between phone models and Android versions.';

  @override
  String get statsListening => 'Listening';

  @override
  String get statsListeningTime => 'Listening time';

  @override
  String statsWeekAgo(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks weeks ago',
      one: 'Last week',
      zero: 'This week',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String statsMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String statsHours(int hours) {
    return '$hours h';
  }

  @override
  String statsChartValue(String name, String time) {
    return '$name: $time';
  }

  @override
  String statsTotalWeeks(int weeks, String biggest) {
    return 'Over the last $weeks weeks. $biggest';
  }

  @override
  String statsBiggestWeek(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'Your biggest week was $weeks weeks ago.',
      one: 'Last week was your biggest.',
      zero: 'This week was your biggest.',
    );
    return '$_temp0';
  }

  @override
  String statsPerDay(String time) {
    return 'That is about $time a day over the last 7 days.';
  }

  @override
  String get statsDaysChart => 'Time played each day';

  @override
  String get statsTimeOfDay => 'Time of day';

  @override
  String statsBusiestHour(String time) {
    return 'your busiest hour, $time';
  }

  @override
  String get statsHoursChart => 'Time played in each hour of the day';

  @override
  String statsUntil(String time, String end) {
    return '$time until $end';
  }

  @override
  String statsHourRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String get statsMornings => 'Mornings are when you listen most.';

  @override
  String get statsAfternoons => 'Afternoons are when you listen most.';

  @override
  String get statsEvenings => 'Evenings are when you listen most.';

  @override
  String get statsLateNights => 'Late nights are when you listen most.';

  @override
  String get statsDayOfWeek => 'Day of the week';

  @override
  String statsInWeeks(String time, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks weeks',
      one: 'the last 7 days',
    );
    return '$time in $_temp0';
  }

  @override
  String get statsWeekdaysChart => 'Time played on each weekday';

  @override
  String statsWeekdayShare(String day, int percent) {
    return '$day alone is $percent% of your listening.';
  }

  @override
  String get statsTopSong => 'Top song';

  @override
  String statsTopSongPlays(int count, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You played it $count times',
      one: 'You played it once',
    );
    return '$_temp0 in $weeks weeks.';
  }

  @override
  String get statsTopArtist => 'Top artist';

  @override
  String statsTopArtistPlays(String plays) {
    return '$plays.';
  }

  @override
  String statsTopArtistLead(String plays, int more, String artist) {
    return '$plays, $more more than $artist.';
  }

  @override
  String statsTopArtistTie(String plays, String artist) {
    return '$plays, as many as $artist.';
  }

  @override
  String get statsChooseCard => 'Choose a card';

  @override
  String statsCardOf(int number, int count) {
    return 'Card $number of $count';
  }

  @override
  String get statsListeningEmptyTitle => 'Most played, top artists, time per week';

  @override
  String get statsListeningEmptyText => 'Starts counting from your first play.';

  @override
  String get statsLoadError => 'Couldn\'t load your listening stats';

  @override
  String get statsYourLibrary => 'Your library';

  @override
  String statsSongsOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'songs on this phone',
      one: 'song on this phone',
    );
    return '$_temp0';
  }

  @override
  String get statsVocalsTitle => 'Vocals and instrumental';

  @override
  String get statsWithVocals => 'with vocals';

  @override
  String get statsInstrumental => 'instrumental';

  @override
  String statsVocalsSplit(int vocals, int instrumental) {
    return '$vocals with vocals, $instrumental instrumental';
  }

  @override
  String get statsSoFar => 'So far';

  @override
  String get statsTopStyles => 'Top styles';

  @override
  String get statsMoods => 'Moods';

  @override
  String get statsTopLanguages => 'Top languages sung';

  @override
  String get statsNoneAnalysed => 'No songs analysed yet.';

  @override
  String get statsNoneDetected => 'None detected in your songs.';

  @override
  String searchShowingResultsFor(String words) {
    return 'Showing results for $words';
  }

  @override
  String get searchGroupLyrics => 'Lyrics';

  @override
  String get searchLyricsSearching => 'Searching lyrics…';

  @override
  String get searchLyricsNone => 'No lyrics on this phone match';

  @override
  String searchLyricLine(String line) {
    return '“$line”';
  }

  @override
  String searchLyricSongAndTime(String title, String time) {
    return '$title · $time';
  }

  @override
  String get nowPlayingShowLyrics => 'Show lyrics';

  @override
  String get nowPlayingShowCover => 'Show cover';

  @override
  String get nowPlayingLyrics => 'Lyrics';

  @override
  String get lyricsKaraoke => 'Karaoke';

  @override
  String get lyricsTranslation => 'Translation';

  @override
  String get lyricsNone => 'No lyrics for this song';

  @override
  String get lyricsOnlineNote =>
      'Looks up lyrics on LRCLIB when a song has none. This is the only feature that uses the internet.';

  @override
  String get lyricsTurnOnOnline => 'Turn on online lyrics';

  @override
  String get lyricsOnlineOnSnack => 'Online lyrics on. Only lyrics lookups use the internet.';

  @override
  String get lyricsSearchesNote => 'Searches LRCLIB by title, artist, album and length.';

  @override
  String get lyricsFindOnline => 'Find lyrics online';

  @override
  String get lyricsSearching => 'Searching LRCLIB…';

  @override
  String get lyricsNotOnLrclib => 'LRCLIB has no lyrics for this song';

  @override
  String get lyricsInstrumentalOnLrclib => 'LRCLIB lists this song as instrumental';

  @override
  String get lyricsSearchAgain => 'Search again';

  @override
  String get lyricsNoInternet => 'No internet connection. Lyrics lookups need it';

  @override
  String get lyricsUnreachable => 'Couldn’t reach LRCLIB. Try again later';

  @override
  String get lyricsTryAgain => 'Try again';

  @override
  String get lyricsFromLrclib => 'Lyrics from LRCLIB';

  @override
  String get lyricsFromLrclibUntimed => 'Lyrics from LRCLIB · without timing';

  @override
  String get lyricsWrong => 'Wrong lyrics';

  @override
  String get lyricsRemoved => 'Lyrics removed';

  @override
  String lyricsInstrumentalGap(String time) {
    return 'Instrumental, $time';
  }

  @override
  String get settingsGroupLyrics => 'Lyrics';

  @override
  String get settingsLyricsOnline => 'Find lyrics online';

  @override
  String get settingsLyricsOnlineOff => 'Off';

  @override
  String get settingsLyricsTranslation => 'Show translation';

  @override
  String get settingsLyricsTranslationSubtitle =>
      'A second line under each lyric line, when the lyrics file has one';

  @override
  String get settingsLyricsKaraoke => 'Karaoke (word by word)';

  @override
  String get settingsLyricsKaraokeSubtitle =>
      'Lights each word as it is sung, when the lyrics file has word timing';

  @override
  String get settingsLyricsFiles => 'Read lyrics files';

  @override
  String get settingsLyricsFilesSubtitle =>
      'Pick your music folder once so the .lrc files next to your songs can be read';

  @override
  String get settingsCreditLrclib => 'Lyrics from LRCLIB';

  @override
  String get settingsCreditLrclibText => 'Only when “Find lyrics online” is on';

  @override
  String get effectsTitle => 'EQ & FX';

  @override
  String get effectsSettingsSubtitle => 'Equalizer, effects and headphones';

  @override
  String effectsEqualizerSummary(String preset, String output) {
    return '$preset · $output';
  }

  @override
  String effectsPresetWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String get effectsBarTitle => 'Effects';

  @override
  String get effectsOff => 'Off';

  @override
  String get effectsAllOff => 'Off. You hear the original.';

  @override
  String effectsCountOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count effects on',
      one: '1 effect on',
    );
    return '$_temp0';
  }

  @override
  String get effectsHint => 'Tap a tile to switch it on. Drag it sideways to set how much.';

  @override
  String get effectsYourSounds => 'Your sounds';

  @override
  String get effectsEditSounds => 'Edit';

  @override
  String get effectsEditSoundsDone => 'Done';

  @override
  String effectsChangedSound(String sound) {
    return '$sound, changed';
  }

  @override
  String get effectsSave => 'Save';

  @override
  String get effectsSaveLabel => 'Save as your own sound';

  @override
  String effectsSavedLabel(String sound) {
    return 'Saved as $sound';
  }

  @override
  String get effectsSaveSound => 'Save sound';

  @override
  String get effectsCopySound => 'Copy sound';

  @override
  String get effectsCopy => 'Copy';

  @override
  String effectsCopyLabel(String sound) {
    return 'Copy $sound as your own sound';
  }

  @override
  String effectsCopyTitle(String sound) {
    return 'Copy “$sound”';
  }

  @override
  String get effectsSaveChangesTitle => 'Save your changes';

  @override
  String get effectsSaveNewTitle => 'Save as your own sound';

  @override
  String effectsCopyNote(String sound) {
    return '“$sound” stays as it is. The copy is yours to change, rename or delete.';
  }

  @override
  String effectsSaveNewNote(String sound) {
    return '“$sound” stays as it is. Your changes become a new sound.';
  }

  @override
  String get effectsAddSound => 'Add your own sound';

  @override
  String get effectsMakeSoundTitle => 'Make your own sound';

  @override
  String get effectsMakeSoundNote =>
      'Set a speed, a pitch or an effect below. What you set shows here, ready to save.';

  @override
  String get effectsNothingYet => 'Nothing yet';

  @override
  String get effectsNothingSet => 'Set a speed, a pitch or an effect first.';

  @override
  String effectsSaveInto(String sound) {
    return 'Save into “$sound”';
  }

  @override
  String effectsSaveIntoHint(String sound) {
    return 'Replaces what “$sound” had.';
  }

  @override
  String get effectsSaveAsNew => 'Save as a new sound';

  @override
  String effectsSaveAsNewHint(String sound) {
    return '“$sound” stays as it was.';
  }

  @override
  String get effectsSoundName => 'Name';

  @override
  String effectsNameCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get effectsNameEmpty => 'Type a name first.';

  @override
  String effectsNameTaken(String sound) {
    return 'You already have a sound called “$sound”.';
  }

  @override
  String effectsNameReadyMade(String sound) {
    return '“$sound” is a ready-made sound. Pick another name.';
  }

  @override
  String effectsNameLongest(int most) {
    return 'Names can be up to $most characters.';
  }

  @override
  String get effectsMySound => 'My sound';

  @override
  String effectsMyCopy(String sound) {
    return 'My $sound';
  }

  @override
  String effectsNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get effectsInThisSound => 'In this sound';

  @override
  String get effectsKnobOn => 'on';

  @override
  String get effectsKnobOff => 'off';

  @override
  String get effectsEqualizerNotSaved => 'The equalizer isn’t saved. Each output keeps its own.';

  @override
  String get effectsCancel => 'Cancel';

  @override
  String get effectsSaveCopy => 'Save copy';

  @override
  String effectsSoundSaved(String sound) {
    return 'Saved “$sound”';
  }

  @override
  String effectsChangesSaved(String sound) {
    return 'Saved your changes to “$sound”';
  }

  @override
  String effectsChangesCleared(String sound) {
    return 'Changes to “$sound” cleared';
  }

  @override
  String get effectsOwnCleared => 'Your effects cleared';

  @override
  String get effectsRename => 'Rename';

  @override
  String effectsRenameLabel(String sound) {
    return 'Rename “$sound”';
  }

  @override
  String effectsDeleteLabel(String sound) {
    return 'Delete “$sound”';
  }

  @override
  String effectsSoundRenamed(String sound) {
    return 'Renamed to “$sound”';
  }

  @override
  String effectsSoundDeleted(String sound) {
    return 'Deleted “$sound”';
  }

  @override
  String effectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count effects',
      one: '1 effect',
    );
    return '$_temp0';
  }

  @override
  String get effectsReadyMade => 'Ready-made';

  @override
  String get effectsSlowedReverb => 'Slowed + reverb';

  @override
  String get effectsSingAlong => 'Sing along';

  @override
  String get effectsNightcore => 'Nightcore';

  @override
  String get effectsVaporwave => 'Vaporwave';

  @override
  String get effectsOldRadio => 'Old radio';

  @override
  String get effectsDreamy => 'Dreamy';

  @override
  String get effectsCathedral => 'Cathedral';

  @override
  String effectsSpeedOn(String speed) {
    return 'Speed $speed';
  }

  @override
  String effectsPitchOn(String pitch) {
    return 'Pitch $pitch';
  }

  @override
  String effectsOwnSpeedPlaying(String speed) {
    return 'Playing at your own speed $speed. Move a slider to make it part of the sound.';
  }

  @override
  String effectsOwnPitchPlaying(String pitch) {
    return 'Playing at your own pitch $pitch. Move a slider to make it part of the sound.';
  }

  @override
  String effectsOwnSpeedPitchPlaying(String speed, String pitch) {
    return 'Playing at your own speed $speed and pitch $pitch. Move a slider to make it part of the sound.';
  }

  @override
  String get effectsSetSpeedFirst => 'Set a speed first.';

  @override
  String get effectsReverb => 'Reverb';

  @override
  String get effectsDelay => 'Delay';

  @override
  String get effectsChorus => 'Chorus';

  @override
  String get effectsFlanger => 'Flanger';

  @override
  String get effectsLofi => 'Lo-fi';

  @override
  String get effectsLowerVocals => 'Lower the vocals';

  @override
  String get effectsStereoWidth => 'Stereo width';

  @override
  String get effectsCompressor => 'Compressor';

  @override
  String get effectsEightD => '8D';

  @override
  String get effectsFilter => 'Filter';

  @override
  String get effectsPhaser => 'Phaser';

  @override
  String get effectsRoomLabel => 'Kind of room';

  @override
  String get effectsSmallRoom => 'Small room';

  @override
  String get effectsStage => 'Stage';

  @override
  String get effectsHall => 'Hall';

  @override
  String effectsPercent(int amount) {
    return '$amount%';
  }

  @override
  String effectsWider(int amount) {
    return '$amount% wider';
  }

  @override
  String effectsNarrower(int amount) {
    return '$amount% narrower';
  }

  @override
  String get effectsOriginalWidth => 'Original';

  @override
  String get effectsTileOnHint => 'switch on';

  @override
  String get effectsTileOffHint => 'switch off';

  @override
  String effectsOwnSettings(String amount) {
    return '$amount, own settings';
  }

  @override
  String get effectsMono =>
      'This song is mono. Stereo width won’t change it, and Lower the vocals works only a little.';

  @override
  String get effectsStay =>
      'Effects stay on for every song and every output until you switch them off.';

  @override
  String get effectsBadge => 'FX';

  @override
  String effectsBadgeLabel(String names) {
    return 'Effects on: $names. Open effects';
  }

  @override
  String effectsSettingsOf(String effect) {
    return '$effect settings';
  }

  @override
  String effectsSettingsChanged(String effect) {
    return '$effect settings, changed';
  }

  @override
  String get effectsStandardSound => 'Standard sound';

  @override
  String get effectsReverbSettingsNote =>
      'Small room, Stage and Hall each start from their own settings.';

  @override
  String effectsSetBy(String sound) {
    return 'Set by $sound.';
  }

  @override
  String get effectsLofiSettingsNote => 'The amount on the tile moves all of these together.';

  @override
  String get effectsDecay => 'Decay';

  @override
  String get effectsDecayHint =>
      'How long the reverb takes to fade, so the space sounds smaller or larger.';

  @override
  String get effectsPreDelay => 'Pre-delay';

  @override
  String get effectsPreDelayHint =>
      'Delays the start of the reverb, so the original stays clearer.';

  @override
  String get effectsHighCut => 'High cut';

  @override
  String get effectsSize => 'Size';

  @override
  String get effectsTime => 'Time';

  @override
  String get effectsTimeHint => 'Time between echoes, in beats, synced to the song’s BPM.';

  @override
  String get effectsFeedback => 'Feedback';

  @override
  String get effectsPingPong => 'Ping-pong';

  @override
  String get effectsPingPongHint => 'Alternates the echoes between left and right.';

  @override
  String get effectsTone => 'Tone';

  @override
  String get effectsRate => 'Rate';

  @override
  String get effectsDepth => 'Depth';

  @override
  String get effectsLowPass => 'Low-pass';

  @override
  String get effectsWowFlutter => 'Wow & flutter';

  @override
  String get effectsDrive => 'Drive';

  @override
  String get effectsCrackle => 'Vinyl crackle';

  @override
  String get effectsCrackleHint => 'Adds random clicks and pops.';

  @override
  String get effectsLowPassHint => 'Cuts higher frequencies, so it sounds darker and more muffled.';

  @override
  String get effectsWowFlutterHint => 'Wavers the pitch, so notes drift slightly out of tune.';

  @override
  String get effectsDriveHint => 'Adds harmonic distortion, so it sounds warmer and grittier.';

  @override
  String get effectsHissHint => 'Adds steady high-frequency noise under the music.';

  @override
  String get effectsHighCutHint => 'Cuts the reverb’s higher frequencies.';

  @override
  String get effectsSizeHint =>
      'Sets the size of the room, so the reflections spread further apart.';

  @override
  String get effectsFeedbackHint => 'Feeds each echo back in, so more repeats follow.';

  @override
  String get effectsToneHint => 'Filters the echoes, from darker to brighter.';

  @override
  String get effectsChorusRateHint => 'Speed of the pitch modulation.';

  @override
  String get effectsChorusDepthHint => 'Amount of pitch modulation, so the copy detunes further.';

  @override
  String get effectsFlangerRateHint => 'Speed of the sweep.';

  @override
  String get effectsFlangerDepthHint => 'Range of the sweep.';

  @override
  String get effectsFlangerFeedbackHint => 'Feeds the sweep back in, so it rings more metallic.';

  @override
  String get effectsCutHint => 'How much the centre is lowered, in dB.';

  @override
  String get effectsHiss => 'Tape hiss';

  @override
  String get effectsBand => 'Band';

  @override
  String get effectsBandHint =>
      'Frequency range cut from the centre. Narrow keeps more instruments; wide removes more voice.';

  @override
  String get effectsBandNarrow => 'Narrow';

  @override
  String get effectsBandNormal => 'Normal';

  @override
  String get effectsBandWide => 'Wide';

  @override
  String get effectsCut => 'Cut';

  @override
  String get effectsMonoBass => 'Mono bass';

  @override
  String get effectsMonoBassHint =>
      'Keeps frequencies below this in mono, so the bass stays tight.';

  @override
  String get effectsThreshold => 'Threshold';

  @override
  String get effectsThresholdHint =>
      'Level above which it turns loud parts down, so a lower threshold evens out more of the song.';

  @override
  String get effectsRatio => 'Ratio';

  @override
  String get effectsRatioHint =>
      'How strongly loud parts are turned down. At 4:1, 4 dB over the threshold comes out as 1 dB.';

  @override
  String effectsRatioValue(String value) {
    return '$value:1';
  }

  @override
  String get effectsAttack => 'Attack';

  @override
  String get effectsAttackHint =>
      'How fast it turns a loud sound down, so a slower attack lets drum hits through.';

  @override
  String get effectsRelease => 'Release';

  @override
  String get effectsReleaseHint => 'How fast it lets go after a loud sound.';

  @override
  String get effectsCompressorSettingsNote =>
      'The amount on the tile mixes it with the original. Make-up gain is automatic, so it stays about as loud.';

  @override
  String get effectsEightDRateHint =>
      'Speed of the turn round your head. At 0.1 Hz, one turn takes 10 s.';

  @override
  String get effectsEightDSync => 'Sync to beat';

  @override
  String get effectsEightDSyncHint =>
      'Rounds the Rate, so each turn lasts a whole number of bars of the song.';

  @override
  String get effectsEightDSettingsNote =>
      'The amount on the tile sets how far round your head the sound moves. Best with headphones.';

  @override
  String get effectsFilterType => 'Type';

  @override
  String get effectsFilterTypeHint =>
      'Low-pass cuts the highs, high-pass cuts the lows, band-pass keeps only the middle.';

  @override
  String get effectsHighPass => 'High-pass';

  @override
  String get effectsBandPass => 'Band-pass';

  @override
  String get effectsResonance => 'Resonance';

  @override
  String get effectsResonanceHint =>
      'Boosts the frequencies at the cutoff, so the filter sounds sharper.';

  @override
  String get effectsFilterSettingsNote =>
      'The amount on the tile moves the cutoff: more cuts more away.';

  @override
  String effectsAbove(String frequency) {
    return 'Above $frequency';
  }

  @override
  String effectsFrequencyRange(String low, String high) {
    return '$low–$high';
  }

  @override
  String get effectsPhaserRateHint => 'Speed of the sweep.';

  @override
  String get effectsPhaserDepthHint => 'Range of the sweep.';

  @override
  String get effectsPhaserFeedbackHint => 'Feeds the sweep back in, so the swirl rings more.';

  @override
  String get effectsStages => 'Stages';

  @override
  String get effectsStagesHint => 'Number of notches in the sweep, so more stages swirl deeper.';

  @override
  String get effectsBeatQuarter => '¼ beat';

  @override
  String get effectsBeatHalf => '½ beat';

  @override
  String get effectsBeatThreeQuarters => '¾ beat';

  @override
  String get effectsBeatOne => '1 beat';

  @override
  String effectsSeconds(String value) {
    return '$value s';
  }

  @override
  String effectsMilliseconds(String value) {
    return '$value ms';
  }

  @override
  String effectsBelow(String frequency) {
    return 'Below $frequency';
  }

  @override
  String get effectsNone => 'None';

  @override
  String get effectsEndDark => 'Dark';

  @override
  String get effectsEndBright => 'Bright';

  @override
  String get effectsEndSmall => 'Small';

  @override
  String get effectsEndBig => 'Big';

  @override
  String get effectsEndOneEcho => 'One echo';

  @override
  String get effectsEndManyEchoes => 'Many echoes';

  @override
  String get effectsEndSlow => 'Slow';

  @override
  String get effectsEndFast => 'Fast';

  @override
  String get effectsEndLight => 'Light';

  @override
  String get effectsEndDeep => 'Deep';

  @override
  String get effectsEndSoft => 'Soft';

  @override
  String get effectsEndMetallic => 'Metallic';

  @override
  String get effectsEndClear => 'Clear';

  @override
  String get effectsEndDull => 'Dull';

  @override
  String get effectsEndSteady => 'Steady';

  @override
  String get effectsEndWobbly => 'Wobbly';

  @override
  String get effectsEndClean => 'Clean';

  @override
  String get effectsEndWarm => 'Warm';

  @override
  String get effectsEndALot => 'A lot';

  @override
  String get effectsEndGentle => 'Gentle';

  @override
  String get effectsEndHard => 'Hard';

  @override
  String get effectsEndSmooth => 'Smooth';

  @override
  String get effectsEndRinging => 'Ringing';

  @override
  String get effectsEndSharp => 'Sharp';

  @override
  String get soundTitle => 'Equalizer';

  @override
  String soundPlayingOn(String output) {
    return 'Playing on: $output';
  }

  @override
  String get soundOutputPhone => 'Phone speaker';

  @override
  String get soundOutputWired => 'Wired';

  @override
  String get soundOutputUsb => 'USB';

  @override
  String get soundOutputsLabel => 'Output to edit';

  @override
  String get soundChipPlayingNow => 'Playing now';

  @override
  String get soundChipNotPlaying => 'Uses its own settings when connected';

  @override
  String get soundChipOptions => 'Show options';

  @override
  String get soundNoteApplies => 'Changes apply right away.';

  @override
  String soundNoteNewDevice(String output) {
    return '$output is new here, so it starts flat. Changes apply right away.';
  }

  @override
  String soundNoteNotConnected(String output) {
    return '$output isn’t connected. It uses its own settings when connected.';
  }

  @override
  String soundNoteNotConnectedBluetooth(String output) {
    return '$output (Bluetooth) isn’t connected. It uses its own settings when connected.';
  }

  @override
  String get soundViewLabel => 'Equalizer view';

  @override
  String get soundViewSimple => 'Simple';

  @override
  String get soundViewAdvanced => 'Advanced';

  @override
  String get soundEqualizer => 'Equalizer';

  @override
  String soundEqOn(String preset) {
    return 'On · $preset';
  }

  @override
  String soundEqOnWithAutoEq(String preset) {
    return 'On · $preset + AutoEq';
  }

  @override
  String get soundEqOff => 'Off · sound plays unchanged';

  @override
  String get soundPresetsLabel => 'Presets';

  @override
  String get soundPresetFlat => 'Flat';

  @override
  String get soundPresetBass => 'Bass boost';

  @override
  String get soundPresetVocal => 'Vocal';

  @override
  String get soundPresetTreble => 'Treble boost';

  @override
  String get soundPresetClassical => 'Classical';

  @override
  String get soundPresetNight => 'Late night';

  @override
  String get soundPresetCustom => 'Custom';

  @override
  String soundPresetReplacedCustom(String preset) {
    return '$preset replaced your Custom points.';
  }

  @override
  String get soundSourceResponse => 'Response';

  @override
  String soundSourceParametric(int count, int max) {
    return 'Parametric · $count of $max points';
  }

  @override
  String soundAutoEqChip(String model, String source) {
    return 'AutoEq · $model ($source)';
  }

  @override
  String get soundAutoEqRemove => 'Remove';

  @override
  String get soundBass => 'Bass';

  @override
  String get soundTreble => 'Treble';

  @override
  String get soundPreamp => 'Preamp';

  @override
  String get soundPreampAuto => 'Auto';

  @override
  String soundDbValue(String value) {
    return '$value dB';
  }

  @override
  String get soundPreampCaption =>
      'Preamp turns the whole sound down so boosts have room. Auto sets it for you.';

  @override
  String soundPointHint(int max) {
    return 'Tap the graph to add a point (up to $max). Drag a point to move it. Pinch it to make it wider or narrower.';
  }

  @override
  String soundPointSummary(String frequency, String gain, String q) {
    return '$frequency · $gain · Q $q';
  }

  @override
  String soundPointLabel(int number, String summary) {
    return 'Point $number: $summary';
  }

  @override
  String soundRemovePoint(int number) {
    return 'Remove point $number';
  }

  @override
  String get soundWidth => 'Width (Q)';

  @override
  String get soundWidthWide => 'Wide';

  @override
  String get soundWidthNarrow => 'Narrow';

  @override
  String soundHertz(String value) {
    return '$value Hz';
  }

  @override
  String soundKilohertz(String value) {
    return '$value kHz';
  }

  @override
  String get soundAxisHertz => 'Hz';

  @override
  String soundAxisKilohertz(String value) {
    return '${value}k';
  }

  @override
  String get soundAxisZero => '0 dB';

  @override
  String get soundDistortsAbove => 'Distorts above here';

  @override
  String get soundHeadroom => 'Headroom';

  @override
  String soundPointTooltip(String frequency, String gain) {
    return '$frequency · $gain';
  }

  @override
  String soundPinchWider(String q) {
    return 'Q $q · wider';
  }

  @override
  String soundPinchNarrower(String q) {
    return 'Q $q · narrower';
  }

  @override
  String get soundReleaseToRemove => 'Release to remove';

  @override
  String soundMaxPoints(int max) {
    return 'Up to $max points. Remove one to add another.';
  }

  @override
  String get soundPointRemoved => 'Point removed';

  @override
  String get soundClipTitle => 'Some songs may distort.';

  @override
  String soundClipBody(String amount) {
    return 'The limiter will catch peaks, or lower the preamp by $amount dB.';
  }

  @override
  String get soundLowerPreamp => 'Lower preamp';

  @override
  String soundPreampLowered(String value) {
    return 'Preamp lowered to $value dB';
  }

  @override
  String get soundFindHeadphones => 'Find your headphones';

  @override
  String get soundFindHeadphonesSubtitle => 'AutoEq corrects your model’s sound. Works offline.';

  @override
  String get soundAutoEqSpeakerNote => 'Only for headphones, not the phone speaker.';

  @override
  String get soundHeadphoneCorrection => 'Headphone correction';

  @override
  String get soundCorrectionRemoved => 'Headphone correction removed';

  @override
  String soundAutoEqOn(String output, String model) {
    return 'AutoEq on for $output: $model';
  }

  @override
  String get soundLevelling => 'Loudness levelling';

  @override
  String get soundLevellingSubtitle => 'Makes quiet and loud songs play at a similar volume';

  @override
  String get soundTarget => 'Target';

  @override
  String get soundTargetLabel => 'Target loudness';

  @override
  String get soundTargetQuiet => 'Quiet';

  @override
  String get soundTargetNormal => 'Normal';

  @override
  String get soundTargetLoud => 'Loud';

  @override
  String get soundTargetCaption => 'LUFS is the unit for how loud a song sounds on average.';

  @override
  String get soundSoftening => 'Soften loud parts';

  @override
  String get soundSofteningSubtitle => 'Also evens out loud parts within a song';

  @override
  String get soundFooter => 'Changes are kept separately for each output.';

  @override
  String get soundResetOutput => 'Reset this output';

  @override
  String soundResetDone(String output) {
    return '$output is back to its default sound';
  }

  @override
  String get soundForgetHint => 'Press and hold a Bluetooth device to forget it.';

  @override
  String get soundForgetDevice => 'Forget this device';

  @override
  String soundForgot(String output) {
    return 'Forgot $output and its sound settings';
  }

  @override
  String soundForgetRefused(String output) {
    return '$output plays now, so it can’t be forgotten.';
  }

  @override
  String soundNewDevice(String output) {
    return '$output connected. It starts flat, with its own settings.';
  }

  @override
  String get soundCopySettings => 'Copy settings';

  @override
  String soundCopyTitle(String output) {
    return 'Copy settings to $output';
  }

  @override
  String get soundCopySubtitle =>
      'Equalizer, headphone correction and loudness levelling. You can change them after.';

  @override
  String get soundCopyEqOff => 'Equalizer off';

  @override
  String soundCopyWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String soundCopyWithLevelling(String sound, String target) {
    return '$sound · Levelling $target';
  }

  @override
  String soundCopied(String from, String to) {
    return 'Copied $from’s settings to $to';
  }

  @override
  String get soundSettingsLevelling => 'Loudness levelling';

  @override
  String get soundSettingsLevellingSubtitle =>
      'Makes quiet and loud songs play at a similar volume';

  @override
  String get soundSettingsGroup => 'Sound';

  @override
  String autoEqSubtitle(String output) {
    return 'Corrects your headphones’ sound for $output. Measurements from the AutoEq project.';
  }

  @override
  String get autoEqSearchHint => 'Headphone model, e.g. HD 600';

  @override
  String get autoEqSearchLabel => 'Search headphone models';

  @override
  String get autoEqPopular => 'Popular models';

  @override
  String get autoEqResults => 'Results';

  @override
  String autoEqRowSubtitle(String fit, String source, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filters',
      one: '1 filter',
    );
    return '$fit · measured by $source · $_temp0';
  }

  @override
  String get autoEqFitOverEar => 'Over-ear';

  @override
  String get autoEqFitInEar => 'In-ear';

  @override
  String get autoEqFitEarbud => 'Earbud';

  @override
  String get autoEqApplied => 'On';

  @override
  String autoEqNoMatch(String query) {
    return 'No headphones match “$query”';
  }

  @override
  String get autoEqNoMatchHint => 'Check the spelling, or search for the brand.';

  @override
  String autoEqShowingFirst(int count) {
    return 'Showing the first $count. Type more to narrow the list.';
  }

  @override
  String get autoEqLoading => 'Loading headphone models';

  @override
  String get autoEqLoadFailed => 'Couldn’t load the headphone list';

  @override
  String get autoEqCredit =>
      'AutoEq by Jaakko Pasanen (MIT licence). Measurements by oratory1990, crinacle and other reviewers.';

  @override
  String get playlistImportMenu => 'Import playlist';

  @override
  String playlistImportedTitle(String name) {
    return 'Imported “$name”';
  }

  @override
  String playlistImportSummaryMissing(int found, int total, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total songs',
      one: '1 song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing songs',
      one: '1 song',
    );
    return '$found of $_temp0 found. $_temp1 not on this phone.';
  }

  @override
  String playlistImportSummaryAllFound(int found, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total songs',
      one: '1 song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'All of them are',
      one: 'It is',
    );
    return '$found of $_temp0 found. $_temp1 on this phone.';
  }

  @override
  String playlistImportNameClash(String baseName, String name) {
    return 'You already have a playlist called “$baseName”, so this one is “$name”.';
  }

  @override
  String get playlistImportRename => 'Rename';

  @override
  String get playlistImportMissingHeader => 'Not on this phone';

  @override
  String playlistImportMissingNoteMade(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: 'They are left out of the playlist. Copy them',
      one: 'It is left out of the playlist. Copy it',
    );
    return '$_temp0 into your Music folder, then import the file again.';
  }

  @override
  String playlistImportMissingNoteNothing(int missing) {
    String _temp0 = intl.Intl.pluralLogic(missing, locale: localeName, other: 'them', one: 'it');
    return 'Copy $_temp0 into your Music folder, then import the file again.';
  }

  @override
  String get playlistImportNothingTitle => 'Nothing imported';

  @override
  String playlistImportNothingSummary(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'None of the $total songs in “$name” are on this phone.',
      one: 'The only song in “$name” is not on this phone.',
    );
    return '$_temp0';
  }

  @override
  String playlistImportUnreadableTitle(String fileName) {
    return 'Couldn’t read “$fileName”';
  }

  @override
  String get playlistImportUnreadableSummary =>
      'The file may be damaged or empty. No playlist was made.';

  @override
  String get playlistImportDone => 'Done';

  @override
  String get playlistImportOpen => 'Open playlist';

  @override
  String get playlistImportOk => 'OK';

  @override
  String playlistImportNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get playlistImportFallbackName => 'Playlist';

  @override
  String get playlistImportFailed => 'Couldn’t import the playlist.';

  @override
  String get playlistImportTryAgain => 'Try again';

  @override
  String get backupSettingsGroup => 'Backup';

  @override
  String get backupSettingsRowTitle => 'Back up playlists and settings';

  @override
  String get backupSettingsRowSubtitle => 'To a folder you can see';

  @override
  String get backupSettingsRowFailed => 'Last backup failed. Tap to fix.';

  @override
  String get backupRestoreRowTitle => 'Restore from backup';

  @override
  String get backupPageTitle => 'Backup';

  @override
  String get backupStatusSafeTitle => 'Your playlists and settings are backed up';

  @override
  String get backupStatusOffTitle => 'Automatic backup is off';

  @override
  String backupStatusLastBody(String when, String folder) {
    return 'Last backup: $when. Files are in $folder, where any file manager can see them.';
  }

  @override
  String get backupStatusNoneTitle => 'No backups yet';

  @override
  String get backupStatusNoneAutoBody =>
      'The app makes the first one by itself once you have a playlist, a favourite or a rating.';

  @override
  String get backupStatusNoneNoFolderBody =>
      'Choose a folder on this phone first. Your backups are saved there.';

  @override
  String get backupStatusNoneOffBody =>
      'Automatic backup is off. Make one now to keep your playlists and settings safe.';

  @override
  String get backupStatusFailedTitle => 'The last backup failed';

  @override
  String backupStatusFailedBody(String folder) {
    return 'Couldn’t back up. The app can’t save to $folder. The folder may have been deleted, or the SD card taken out. Your playlists and settings on this phone are fine.';
  }

  @override
  String get backupChooseFolder => 'Choose folder';

  @override
  String get backupTryAgain => 'Try again';

  @override
  String get backupNow => 'Back up now';

  @override
  String get backupNowBusy => 'Backing up…';

  @override
  String get backupAutoHeader => 'Automatic backup';

  @override
  String get backupAutoSwitch => 'Back up automatically';

  @override
  String backupAutoDailySubtitle(int count) {
    return 'Once a day, also while the app is closed. The last $count backups are kept.';
  }

  @override
  String backupAutoWeeklySubtitle(int count) {
    return 'Once a week, also while the app is closed. The last $count backups are kept.';
  }

  @override
  String get backupAutoOffSubtitle => 'Off. Use “Back up now” to make one.';

  @override
  String get backupAutoNoFolderSubtitle => 'Starts when you choose a folder';

  @override
  String get backupAutoOffNoFolderSubtitle => 'Off';

  @override
  String get backupHowOften => 'How often';

  @override
  String get backupEveryDay => 'Every day';

  @override
  String get backupEveryWeek => 'Every week';

  @override
  String get backupFolderSubtitle => 'Backup folder';

  @override
  String get backupFolderCantSave => 'Can’t save here';

  @override
  String get backupFolderNone => 'No folder chosen yet';

  @override
  String get backupFolderChange => 'Change';

  @override
  String get backupFolderChoose => 'Choose';

  @override
  String get backupHoldsHeader => 'What a backup holds';

  @override
  String get backupHoldsPlaylists => 'Playlists';

  @override
  String get backupHoldsFavourites => 'Favourites';

  @override
  String get backupHoldsRatings => 'Ratings';

  @override
  String get backupHoldsTagFixes => 'Tag fixes';

  @override
  String get backupHoldsAnalysis => 'Song analysis';

  @override
  String backupAnalysisSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String get backupAnalysisNone => 'None yet';

  @override
  String get backupAnalysisAddedNote => 'Added to songs that aren’t analysed on this phone yet';

  @override
  String get backupAnalysisSomeNote =>
      'The others are already analysed, changed or not on this phone';

  @override
  String get backupAnalysisZeroNote =>
      'The songs are already analysed, changed or not on this phone';

  @override
  String get backupHoldsChords => 'Chords';

  @override
  String backupChordsSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String get backupChordsNone => 'None yet';

  @override
  String get backupChordsAddedNote => 'Added to songs that have no chords on this phone yet';

  @override
  String get backupChordsSomeNote =>
      'The others already have chords on this phone, or aren’t on it';

  @override
  String get backupChordsZeroNote =>
      'These songs already have chords on this phone, or aren’t on it';

  @override
  String get backupHoldsSettings => 'Settings';

  @override
  String get backupHoldsAll => 'All';

  @override
  String get backupHoldsSounds => 'Your sounds';

  @override
  String get backupHoldsSoundsNote => 'Your own sounds in EQ & FX';

  @override
  String backupSoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sounds',
      one: '1 sound',
      zero: 'None',
    );
    return '$_temp0';
  }

  @override
  String get backupHoldsProgressions => 'Your chord progressions';

  @override
  String backupProgressionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count progressions',
      one: '1 progression',
      zero: 'None',
    );
    return '$_temp0';
  }

  @override
  String get backupMusicNotCopied => 'Your music files are not copied. They stay where they are.';

  @override
  String backupBeforeRestoreTitle(String when) {
    return '$when · Before restore';
  }

  @override
  String get backupRecentHeader => 'Recent backups';

  @override
  String backupRecentNone(String fileName) {
    return 'Backups show here, named like $fileName.';
  }

  @override
  String backupFileDetails(String fileName, String size) {
    return '$fileName · $size';
  }

  @override
  String backupSizeKb(int kilobytes) {
    return '$kilobytes KB';
  }

  @override
  String backupSizeMb(String megabytes) {
    return '$megabytes MB';
  }

  @override
  String backupWhenToday(String time) {
    return 'Today, $time';
  }

  @override
  String backupWhenYesterday(String time) {
    return 'Yesterday, $time';
  }

  @override
  String backupWhenDay(String date, String time) {
    return '$date, $time';
  }

  @override
  String backupWhenTodayInSentence(String time) {
    return 'today, $time';
  }

  @override
  String backupWhenYesterdayInSentence(String time) {
    return 'yesterday, $time';
  }

  @override
  String get backupOpenRestoreSubtitle => 'Pick a backup and see what it holds first';

  @override
  String backupSavedSnack(String folder, String fileName) {
    return 'Backed up to $folder/$fileName';
  }

  @override
  String get backupNothingToSaveSnack =>
      'Nothing to back up yet. Make a playlist, add a favourite or rate a song first.';

  @override
  String get backupUnchangedSnack =>
      'Nothing changed since the last backup, so no new file was needed.';

  @override
  String backupFailedSnack(String folder) {
    return 'Couldn’t back up. The app can’t save to $folder.';
  }

  @override
  String backupFolderShownSnack(String folder) {
    return 'Showing the backups in $folder';
  }

  @override
  String backupFolderChangedSnack(String folder) {
    return 'New backups go to $folder. Old ones stay where they are.';
  }

  @override
  String backupFolderPickedSnack(String folder) {
    return 'Backups go to $folder';
  }

  @override
  String get backupRestoreIntro => 'Pick a backup. You see what it holds before anything changes.';

  @override
  String backupRestoreInFolder(String folder) {
    return 'In $folder';
  }

  @override
  String get backupChooseFile => 'Choose a backup file…';

  @override
  String get backupChooseFileSubtitle => 'From another folder, or a backup from your old phone';

  @override
  String backupRestoreNoneTitle(String folder) {
    return 'No backups in $folder';
  }

  @override
  String get backupRestoreNoneBody =>
      'A backup from your old phone may be in another folder, such as Download.';

  @override
  String get backupRestoreNoFolderTitle => 'No backup folder chosen yet';

  @override
  String get backupRestoreNoFolderBody =>
      'Choose the folder your backups are in, or one backup file.';

  @override
  String backupRestoreListFailed(String folder) {
    return 'The app can’t open $folder';
  }

  @override
  String get backupChangeFolder => 'Change folder';

  @override
  String get backupRestoreListFailedBody => 'Choose a backup file instead.';

  @override
  String get backupRestoreConfirmTitle => 'Restore this backup?';

  @override
  String backupRestoreFileLine(String when, String fileName) {
    return '$when · $fileName';
  }

  @override
  String get backupRestoreWarningStrong =>
      'This replaces your current playlists, favourites, ratings, tag fixes and settings.';

  @override
  String get backupRestoreWarningStrongWithSounds =>
      'This replaces your current playlists, favourites, ratings, tag fixes, settings and own sounds in EQ & FX.';

  @override
  String get backupRestoreWarningStrongWithProgressions =>
      'This replaces your current playlists, favourites, ratings, tag fixes, settings, own sounds in EQ & FX and own chord progressions.';

  @override
  String get backupRestoreWarningRest =>
      'Your music files are not touched. The app backs up how things are now first, so you can go back.';

  @override
  String get backupCancel => 'Cancel';

  @override
  String get backupRestoreAction => 'Restore';

  @override
  String get backupRestoring => 'Restoring…';

  @override
  String get backupWrongNotBackupTitle => 'This isn’t a backup from this app';

  @override
  String backupWrongNotBackupBody(String fileName) {
    return '“$fileName” has no playlists or settings this app can read.';
  }

  @override
  String get backupWrongDamagedTitle => 'This backup is damaged';

  @override
  String backupWrongDamagedBody(String fileName) {
    return '“$fileName” can’t be opened. It may have been cut short while copying.';
  }

  @override
  String get backupWrongNewerTitle => 'This backup is from a newer version of the app';

  @override
  String backupWrongNewerBody(String fileName) {
    return 'Update the app, then try “$fileName” again.';
  }

  @override
  String get backupNothingChangedTitle => 'Nothing was changed';

  @override
  String get backupNothingChangedBody =>
      'Your playlists, favourites, ratings, notes, tag fixes, settings, own sounds in EQ & FX and own chord progressions are as they were.';

  @override
  String get backupChooseAnother => 'Choose another';

  @override
  String get backupOk => 'OK';

  @override
  String backupOpenFailedSnack(String fileName) {
    return 'Couldn’t open $fileName. Try again.';
  }

  @override
  String get backupRestoreFailedSnack => 'Couldn’t restore. Nothing was changed.';

  @override
  String get backupDoneTitle => 'Backup restored';

  @override
  String backupDoneFrom(String when, String fileName) {
    return 'From $when · $fileName';
  }

  @override
  String get backupDoneWhatCameBack => 'What came back';

  @override
  String get backupDoneMusicNotTouched => 'Your music files were not touched.';

  @override
  String get backupDoneFoldersNotInBackup =>
      'Your choice of music folders isn’t in a backup. You can check it in Settings › Music folders.';

  @override
  String get backupUndoRestore => 'Undo restore';

  @override
  String get backupDone => 'Done';

  @override
  String get backupUndoFailedSnack => 'Couldn’t undo the restore';

  @override
  String get backupUndoneSnack => 'Back to how things were before the restore';

  @override
  String get backupUndoneAnalysisStaysSnack => 'Back to how things were. The song analysis stays.';

  @override
  String get backupUndoneAnalysisAndChordsStaySnack =>
      'Back to how things were. The song analysis and the chords stay.';

  @override
  String get backupUndoneChordsStaySnack => 'Back to how things were. The chords stay.';

  @override
  String get backupMissingHeader => 'Not on this phone';

  @override
  String backupMissingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs in the backup aren’t on this phone. What belongs to them was left out:',
      one: '1 song in the backup isn’t on this phone. What belongs to it was left out:',
    );
    return '$_temp0';
  }

  @override
  String get backupMissingPlaylistSongs => 'Songs in playlists';

  @override
  String get backupMissingPlays => 'Plays';

  @override
  String backupMissingSong(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String backupMissingShowAll(int count) {
    return 'Show all $count';
  }

  @override
  String get tagEditorMenuItem => 'Edit tags';

  @override
  String get tagEditorEditAlbum => 'Edit tags';

  @override
  String tagEditorEditAlbumLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Edit tags for all $count songs',
      one: 'Edit tags for this song',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorTitleOne => 'Edit tags';

  @override
  String tagEditorTitleMany(int count) {
    return 'Edit $count songs';
  }

  @override
  String get tagEditorSave => 'Save';

  @override
  String tagEditorSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorPickedSongs => 'Picked songs';

  @override
  String tagEditorShowAllSongs(int count) {
    return 'Show all $count songs';
  }

  @override
  String get tagEditorShowFewer => 'Show fewer';

  @override
  String get tagEditorBackupNoteTitle => 'A backup is kept';

  @override
  String tagEditorBackupNoteBody(String folder) {
    return 'Before any file changes, the old tags are copied to $folder. You can also undo right after saving.';
  }

  @override
  String get tagEditorBackupNoteNoFolder =>
      'Before any file changes, the old tags are copied to your backup folder. You choose that folder when you save. You can also undo right after saving.';

  @override
  String get tagEditorTagsHeader => 'Tags';

  @override
  String get tagEditorFieldTitle => 'Title';

  @override
  String get tagEditorFieldArtist => 'Artist';

  @override
  String get tagEditorFieldAlbum => 'Album';

  @override
  String get tagEditorFieldAlbumArtist => 'Album artist';

  @override
  String get tagEditorFieldGenre => 'Genre';

  @override
  String get tagEditorFieldYear => 'Year';

  @override
  String get tagEditorFieldTrackNumber => 'Track number';

  @override
  String get tagEditorChanged => 'Changed';

  @override
  String tagEditorRevert(String field) {
    return 'Undo change to $field';
  }

  @override
  String tagEditorWas(String value) {
    return 'Was: “$value”';
  }

  @override
  String tagEditorForAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'For all $count songs',
      two: 'For both songs',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixed(String values, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Different on each song: $values. Type to set one value for all $count.',
      two: 'Different on each song: $values. Type to set one value for both.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixedMore(String shown, int count) {
    return '$shown and $count more';
  }

  @override
  String tagEditorQuoted(String value) {
    return '“$value”';
  }

  @override
  String get tagEditorEmptyValue => '(empty)';

  @override
  String tagEditorMixedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Each song keeps its own title. Type only to give all $count the same one.',
      two: 'Each song keeps its own title. Type only to give both the same one.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepDifferent => 'Keep different values';

  @override
  String get tagEditorNoYear => 'No year';

  @override
  String get tagEditorNoTrackNumber => 'No track number';

  @override
  String get tagEditorTrackKeepsOwn => 'Each song keeps its own';

  @override
  String tagEditorTrackNow(String values) {
    return 'Now: $values.';
  }

  @override
  String tagEditorTrackNowSomeWithout(String values, int count) {
    return 'Now: $values ($count without one).';
  }

  @override
  String get tagEditorTrackAlone => 'To change a track number, edit that song alone.';

  @override
  String get tagEditorEmpty => 'Empty';

  @override
  String get tagEditorYearError => 'Type a year with 4 digits, like 2016';

  @override
  String get tagEditorTrackNumberError => 'Type a track number, like 3 or 3/12';

  @override
  String tagEditorRemoveJunk(String part) {
    return 'Remove “$part” from the title?';
  }

  @override
  String get tagEditorRemove => 'Remove';

  @override
  String tagEditorSplitArtistsAsk(int count) {
    return 'Looks like $count artists. Split them so each one gets their own artist page?';
  }

  @override
  String tagEditorSplitGenresAsk(int count) {
    return 'Looks like $count genres. Split them?';
  }

  @override
  String get tagEditorSplitArtistsNote =>
      'Only a suggestion: some names have a comma, & or / in them, like AC/DC or Earth, Wind & Fire.';

  @override
  String get tagEditorSplitGenresNote =>
      'Only a suggestion: some genres have a / or & in them, like R&B or Drum & Bass.';

  @override
  String tagEditorSplitIntoArtists(int count) {
    return 'Split into $count artists';
  }

  @override
  String get tagEditorSplit => 'Split';

  @override
  String tagEditorSplitEachArtistsAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs have more than one artist in one name, like “$example”.',
      one: '1 song has more than one artist in one name, like “$example”.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorSplitEachGenresAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs have more than one genre in one name, like “$example”.',
      one: '1 song has more than one genre in one name, like “$example”.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorSplitEach => 'Split each one';

  @override
  String tagEditorWillSplitArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs will get their artists split.',
      one: '1 song will get their artists split.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorWillSplitGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs will get their genres split.',
      one: '1 song will get their genres split.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorDontSplit => 'Don’t split';

  @override
  String tagEditorArtistsLabel(int count) {
    return 'Artists · $count';
  }

  @override
  String tagEditorGenresLabel(int count) {
    return 'Genres · $count';
  }

  @override
  String tagEditorSavedAsArtists(int count) {
    return 'Saved as $count separate artists in the file.';
  }

  @override
  String tagEditorSavedAsGenres(int count) {
    return 'Saved as $count separate genres in the file.';
  }

  @override
  String get tagEditorJoin => 'Join into one name';

  @override
  String get tagEditorAiNote =>
      'AI tags (style, mood, instruments, language) are not edited here. Tap one in Now playing › Song info and use “Wrong?”.';

  @override
  String get tagEditorDiscardTitle => 'Discard your changes?';

  @override
  String tagEditorDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The changes to $count songs are not saved. The files stay as they are.',
      one: 'The changes to this song are not saved. The files stay as they are.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepEditing => 'Keep editing';

  @override
  String get tagEditorDiscard => 'Discard';

  @override
  String tagEditorConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Save changes to $count files?',
      one: 'Save changes to this file?',
    );
    return '$_temp0';
  }

  @override
  String tagEditorAlreadyMatch(String what, int count) {
    return '$what · $count already match';
  }

  @override
  String tagEditorPickedSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count picked songs',
      one: '1 picked song',
    );
    return '$_temp0';
  }

  @override
  String tagEditorLineLabel(String field, String songs) {
    return '$field · $songs';
  }

  @override
  String tagEditorSplitInto(int count, String names) {
    return 'Split into $count: $names';
  }

  @override
  String tagEditorJoinedBack(String name) {
    return 'Joined back into one name: $name';
  }

  @override
  String get tagEditorSplitSeparateArtists => 'Split into separate artists';

  @override
  String get tagEditorSplitSeparateGenres => 'Split into separate genres';

  @override
  String get tagEditorRemoved => 'Removed';

  @override
  String get tagEditorBackedUpFirst => 'The old tags are backed up first';

  @override
  String tagEditorBackedUpTo(String path) {
    return 'To $path. Your AI tag fixes don’t change.';
  }

  @override
  String get tagEditorCancel => 'Cancel';

  @override
  String tagEditorSaveFiles(int count) {
    return 'Save $count files';
  }

  @override
  String get tagEditorSaving => 'Saving…';

  @override
  String tagEditorSavingProgress(int done, int total) {
    return 'Saving $done of $total files…';
  }

  @override
  String get tagEditorSavedOne => 'Saved. The old tags are backed up.';

  @override
  String tagEditorSavedMany(int count) {
    return 'Saved $count files. The old tags are backed up.';
  }

  @override
  String get tagEditorUndoneOne => 'Undone. The file has its old tags again.';

  @override
  String tagEditorUndoneMany(int count) {
    return 'Undone. $count files have their old tags again.';
  }

  @override
  String tagEditorUndonePartly(int left, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'Undone on $done of $total files. The others keep their new tags.',
      one: 'Undone on $done of $total files. The other keeps its new tags.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorUndoFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Couldn’t undo. The files keep their new tags.',
      one: 'Couldn’t undo. The file keeps its new tags.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultTitle(int saved, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total songs',
      one: '1 song',
    );
    return 'Saved $saved of $_temp0';
  }

  @override
  String tagEditorResultSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count couldn’t be changed, so they were left as they were.',
      one: '1 couldn’t be changed, so it was left as it was.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorNothingChangedTitle => 'No songs were changed';

  @override
  String tagEditorNothingChangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'None of the $count songs could be changed. They were left as they were.',
      one: 'This song couldn’t be changed. It was left as it was.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCouldntChangeHeader => 'Couldn’t be changed';

  @override
  String tagEditorResultBackupTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count saved songs’ old tags are backed up',
      one: 'The saved song’s old tags are backed up',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultBackupBody(String path) {
    return 'To $path. Undo puts them back.';
  }

  @override
  String get tagEditorOk => 'OK';

  @override
  String get tagEditorNoFolderTitle => 'Choose a backup folder first';

  @override
  String get tagEditorNoFolderBody =>
      'The old tags are copied there before any file changes, so you can put them back.';

  @override
  String get tagEditorFolderFailedTitle => 'Couldn’t back up the old tags';

  @override
  String get tagEditorFolderFailedBody =>
      'Nothing was changed. The backup folder can’t be used. Choose another folder, then save again.';

  @override
  String get tagEditorChooseFolder => 'Choose folder';

  @override
  String tagEditorProblemFileType(String type) {
    return '$type file. The app can’t write tags into this file type.';
  }

  @override
  String get tagEditorProblemStorage => 'On the SD card, which this app may not change.';

  @override
  String get tagEditorProblemAndroidTooOld =>
      'This phone runs Android 10 or older. The app can change files from Android 11 on.';

  @override
  String get tagEditorProblemSpace =>
      'Not enough free space on the phone to change this file safely.';

  @override
  String get tagEditorProblemAccess => 'You didn’t allow the app to change this file.';

  @override
  String get tagEditorProblemNotFound => 'The file is gone. It may have been moved or deleted.';

  @override
  String get tagEditorProblemRead => 'The file’s tags couldn’t be read.';

  @override
  String get tagEditorProblemWrite => 'Writing the new tags failed.';

  @override
  String get tagEditorProblemVerify => 'The new tags didn’t read back as expected.';

  @override
  String tagEditorProblemRestore(String path) {
    return 'Writing failed, and the old file couldn’t be put back. The old song is in $path.';
  }

  @override
  String get tagEditorProblemRestoreKept =>
      'Writing failed, and the old file couldn’t be put back. The app keeps the old song and asks to put it back the next time it opens.';

  @override
  String get tagEditorProblemBrokenEarlier =>
      'The app closed while it was saving this song, and the song isn’t put back yet.';

  @override
  String get tagEditorFieldLyrics => 'Lyrics';

  @override
  String get tagEditorLyricsHeader => 'Lyrics';

  @override
  String get tagEditorNoLyrics => 'No lyrics. Type or paste them here.';

  @override
  String get tagEditorKeepEachLyrics => 'Keep each song’s lyrics';

  @override
  String get tagEditorLyricsHelp => 'Plain text, saved inside the music file.';

  @override
  String get tagEditorLyricsFileWins =>
      'Saved inside the music file. Suzu shows this song’s .lrc file instead of this text.';

  @override
  String get tagEditorTimedLyricsWin =>
      'Saved inside the music file. Suzu shows this song’s timed lyrics instead of this text.';

  @override
  String tagEditorLyricsMixed(int count, int total) {
    return '$count of $total songs have lyrics. Type to replace them on all $total.';
  }

  @override
  String tagEditorNewLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'New lyrics, $count lines',
      one: 'New lyrics, 1 line',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCoverHeader => 'Cover';

  @override
  String get tagEditorFieldCover => 'Cover';

  @override
  String get tagEditorCoverInFile => 'Cover in the file';

  @override
  String get tagEditorCoverInFileBody => 'The picture saved inside the song';

  @override
  String get tagEditorNoCoverInFile => 'No cover in the file';

  @override
  String get tagEditorNoCoverInFileBody => 'The app shows a default cover';

  @override
  String get tagEditorKeepEachCover => 'Keep each song’s cover';

  @override
  String tagEditorCoverCount(int count, int total) {
    return '$count of $total songs have one';
  }

  @override
  String get tagEditorChooseImage => 'Choose an image…';

  @override
  String get tagEditorChooseImageBody => 'From your photos';

  @override
  String get tagEditorImagePicked => 'Picked from your photos';

  @override
  String get tagEditorRemoveCover => 'Remove the cover';

  @override
  String get tagEditorRemoveCoverBody => 'The default cover shows instead';

  @override
  String get tagEditorNewCover => 'New image';

  @override
  String get tagEditorCoverRemoved => 'Removed. The default cover shows.';

  @override
  String get trimSongMenu => 'Trim song';

  @override
  String get trimSongTitle => 'Trim song';

  @override
  String get trimSongSave => 'Save';

  @override
  String trimSongFacts(String artist, String length, String type) {
    return '$artist · $length · $type';
  }

  @override
  String get trimSongHint => 'Drag the two handles to choose the part to keep. Pinch to zoom in.';

  @override
  String get trimSongReading => 'Reading the song…';

  @override
  String get trimSongWaveformFailed => 'Couldn’t read this song’s sound.';

  @override
  String get trimSongWaveformFailedBody =>
      'The file may be damaged. The song still plays as before.';

  @override
  String get trimSongTryAgain => 'Try again';

  @override
  String trimSongUnsupported(String type) {
    return 'Trimming isn’t available for $type files yet.';
  }

  @override
  String trimSongUnsupportedFile(String type) {
    return 'This $type file can’t be trimmed.';
  }

  @override
  String get trimSongUnsupportedBody =>
      'Most MP3, WAV, M4A, FLAC, OGG and Opus songs can be trimmed.';

  @override
  String get trimSongAndroidTooOld => 'Trimming songs needs Android 11 or newer.';

  @override
  String trimSongAndroidTooOldBody(String version) {
    return 'This phone runs Android $version. The song still plays as before.';
  }

  @override
  String get trimSongStartHandle => 'Start of the part to keep';

  @override
  String get trimSongEndHandle => 'End of the part to keep';

  @override
  String trimSongStartValue(String time) {
    return 'Start $time';
  }

  @override
  String trimSongEndValue(String time) {
    return 'End $time';
  }

  @override
  String get trimSongPlayFromView => 'Play from the middle of the part in view';

  @override
  String trimSongKeptEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString seconds',
      one: '1 second',
    );
    return 'Move the kept part $_temp0 earlier';
  }

  @override
  String trimSongKeptLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString seconds',
      one: '1 second',
    );
    return 'Move the kept part $_temp0 later';
  }

  @override
  String get trimSongZoomOut => 'Zoom out';

  @override
  String get trimSongZoomIn => 'Zoom in';

  @override
  String get trimSongInView => 'Part of the song in view';

  @override
  String trimSongRange(String start, String end) {
    return '$start to $end';
  }

  @override
  String get trimSongStart => 'Start';

  @override
  String get trimSongEnd => 'End';

  @override
  String get trimSongNewLength => 'New length';

  @override
  String trimSongOldLength(String length) {
    return 'was $length';
  }

  @override
  String get trimSongPlay => 'Play';

  @override
  String trimSongPlayLast(int seconds) {
    return 'Play the last $seconds s';
  }

  @override
  String get trimSongStop => 'Stop';

  @override
  String get trimSongTapTip => 'Tap inside the kept part to play from there.';

  @override
  String get trimSongFineTune => 'Fine-tune';

  @override
  String trimSongStepBack(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '−$secondsString s';
  }

  @override
  String trimSongStepForward(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '+$secondsString s';
  }

  @override
  String trimSongStartEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString seconds',
      one: '1 second',
    );
    return 'Move the start $_temp0 earlier';
  }

  @override
  String trimSongStartLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString seconds',
      one: '1 second',
    );
    return 'Move the start $_temp0 later';
  }

  @override
  String trimSongEndEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString seconds',
      one: '1 second',
    );
    return 'Move the end $_temp0 earlier';
  }

  @override
  String trimSongEndLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString seconds',
      one: '1 second',
    );
    return 'Move the end $_temp0 later';
  }

  @override
  String trimSongConfirmTitle(String title, String length) {
    return 'Cut “$title” to $length?';
  }

  @override
  String get trimSongConfirmBody => 'The cut parts are removed from the file for good.';

  @override
  String get trimSongKeeps => 'Keeps';

  @override
  String get trimSongLength => 'Length';

  @override
  String trimSongLengthChange(String oldLength, String newLength) {
    return '$oldLength → $newLength';
  }

  @override
  String get trimSongCancel => 'Cancel';

  @override
  String get trimSongConfirmCut => 'Cut and save';

  @override
  String get trimSongTrimming => 'Trimming…';

  @override
  String trimSongDone(String title, String oldLength, String newLength) {
    return 'Trimmed “$title” · $oldLength → $newLength';
  }

  @override
  String trimSongFailed(String title) {
    return 'Couldn’t trim “$title”.';
  }

  @override
  String get trimSongFileUnchanged => 'The file wasn’t changed.';

  @override
  String get trimSongNoSpace => 'Not enough free space on the phone to trim this song safely.';

  @override
  String trimSongRestoreFailed(String path) {
    return 'Writing failed, and the old file couldn’t be put back. The old song is in $path.';
  }

  @override
  String get trimSongRestoreKept =>
      'Writing failed, and the old file couldn’t be put back. The app keeps the old song and asks to put it back the next time it opens.';

  @override
  String get trimSongBrokenEarlier =>
      'The app closed while it was saving this song, and the song isn’t put back yet.';

  @override
  String songRescueTitle(String title) {
    return 'The app closed while it was saving “$title”';
  }

  @override
  String get songRescueBody =>
      'The song’s file is cut off. The app still has the whole song as it was before.';

  @override
  String get songRescuePutBack => 'Put the song back';

  @override
  String get songRescuePuttingBack => 'Putting it back…';

  @override
  String get songRescueNotNow => 'Not now';

  @override
  String songRescueDone(String title) {
    return '“$title” is as it was before';
  }

  @override
  String songRescueDoneOtherFile(String title, String path) {
    return '“$title” is as it was before. The file that was in its place is in $path.';
  }

  @override
  String songRescueFailedTitle(String title) {
    return 'Couldn’t put “$title” back';
  }

  @override
  String songRescueSavedTitle(String title) {
    return '“$title” is saved in another folder';
  }

  @override
  String songRescueCopyAt(String path) {
    return 'It couldn’t go back to its old place. The whole song is in $path.';
  }

  @override
  String get songRescueCopyKept =>
      'The app keeps the old song and asks again the next time it opens.';

  @override
  String songRescueOtherFileAt(String path) {
    return 'The file that was in its place is in $path.';
  }

  @override
  String get songRescueOk => 'OK';

  @override
  String get trimSongOk => 'OK';

  @override
  String get whatsNewTitle => 'What’s new';

  @override
  String whatsNewRowSubtitle(String version) {
    return 'Version $version';
  }

  @override
  String get whatsNewPromiseTitle => 'Our promise: no update removes a feature';

  @override
  String get whatsNewPromiseBody =>
      'Big redesigns are always your choice, and your current layout stays until you switch.';

  @override
  String whatsNewVersion(String version) {
    return 'Version $version';
  }

  @override
  String get whatsNewFooter => 'Every version is listed here, with what changed.';

  @override
  String get settingsGroupCar => 'Car and Bluetooth';

  @override
  String get settingsBluetoothAutoPlay => 'Start playing when Bluetooth connects';

  @override
  String get batteryStillStopsTitle => 'Still stops? See the steps';

  @override
  String get batteryStillStopsSubtitle =>
      'Xiaomi and some other phones have their own battery saver';

  @override
  String get deleteFromPhone => 'Delete from phone';

  @override
  String deleteConfirmTitleOne(String title) {
    return 'Delete “$title”?';
  }

  @override
  String deleteConfirmTitleMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count songs?',
      one: 'Delete this song?',
    );
    return '$_temp0';
  }

  @override
  String deleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'They go to the phone’s trash. You can undo it.',
      one: 'It goes to the phone’s trash. You can undo it.',
    );
    return '$_temp0';
  }

  @override
  String get deleteConfirmCancel => 'Cancel';

  @override
  String get deleteUndoDeleted => 'Deleted';

  @override
  String deleteUndoQuotedTitle(String title) {
    return '“$title”';
  }

  @override
  String deleteUndoSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String get deleteUndoInTrash => 'In the trash for 30 days';

  @override
  String deleteUndoStrip(String title) {
    return 'Deleted “$title”';
  }

  @override
  String deleteUndoButtonLabel(String what) {
    return 'Undo: put back $what';
  }

  @override
  String deleteAnnounceOne(String title) {
    return '“$title” moved to the phone’s trash. Undo button available.';
  }

  @override
  String deleteAnnounceMany(int count) {
    return '$count songs moved to the phone’s trash. Undo button available.';
  }

  @override
  String deleteUndoClosedAnnounce(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Undo closed. The songs stay in the phone’s trash.',
      one: 'Undo closed. The song stays in the phone’s trash.',
    );
    return '$_temp0';
  }

  @override
  String deleteRestoredOne(String title) {
    return 'Restored “$title”';
  }

  @override
  String deleteRestoredMany(int count) {
    return 'Restored $count songs';
  }

  @override
  String get deleteNeedsAndroid11 => 'Deleting songs needs Android 11 or newer.';

  @override
  String selectionCount(int count) {
    return '$count selected';
  }

  @override
  String get selectionNone => 'Select songs';

  @override
  String get selectionClose => 'Close selection';

  @override
  String get selectionSelectAll => 'Select all';

  @override
  String selectionSelectAllLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Select all $count songs in this list',
      one: 'Select all 1 song in this list',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeselectAll => 'Deselect all';

  @override
  String get selectionDeselectAllLabel => 'Deselect all songs';

  @override
  String get selectionTopBarLabel => 'Selected songs';

  @override
  String get selectionActionsLabel => 'Actions for the selected songs';

  @override
  String get selectionAddToPlaylist => 'Add to playlist';

  @override
  String get selectionDelete => 'Delete';

  @override
  String get selectionRemove => 'Remove';

  @override
  String get selectionMore => 'More';

  @override
  String addManyTitle(int count) {
    return 'Add $count songs to…';
  }

  @override
  String addManyNamesTwo(String first, String second) {
    return '$first, $second';
  }

  @override
  String addManyNamesMore(String first, String second, int more) {
    return '$first, $second and $more more';
  }

  @override
  String addManyNewHint(int count) {
    return 'Name it, then these $count songs go in first';
  }

  @override
  String addManyAllIn(int count) {
    return 'All $count already in';
  }

  @override
  String addManySomeIn(int inCount, int count) {
    return '$inCount of $count already in';
  }

  @override
  String addManyAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Added $_temp0 to $name';
  }

  @override
  String addManyAddedSomeIn(int count, String name, int already) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Added $_temp0 to $name · $already already in';
  }

  @override
  String addManyNameSubtitle(int count) {
    return 'The $count songs you picked go in first.';
  }

  @override
  String get addToPlaylistPick => 'Pick a playlist';

  @override
  String addToPlaylistAddTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '1 playlist',
    );
    return 'Add to $_temp0';
  }

  @override
  String addToPlaylistRemoveFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '1 playlist',
    );
    return 'Remove from $_temp0';
  }

  @override
  String get addToPlaylistSaveChanges => 'Save changes';

  @override
  String addToPlaylistAdded(String where) {
    return 'Added to $where';
  }

  @override
  String addToPlaylistRemoved(String where) {
    return 'Removed from $where';
  }

  @override
  String addToPlaylistQuoted(String name) {
    return '“$name”';
  }

  @override
  String addToPlaylistTwo(String first, String second) {
    return '$first and $second';
  }

  @override
  String addToPlaylistCount(int count) {
    return '$count playlists';
  }

  @override
  String playerSongFailedSkipped(String title) {
    return 'Couldn’t play “$title”, so it was skipped.';
  }

  @override
  String playerSongFailed(String title) {
    return 'Couldn’t play “$title”.';
  }

  @override
  String get playerSongFailedNoTitleSkipped => 'Couldn’t play a song, so it was skipped.';

  @override
  String get playerSongFailedNoTitle => 'Couldn’t play this song.';

  @override
  String get openedFileListName => 'Opened file';

  @override
  String openedFileFailed(String name) {
    return 'Couldn’t open “$name”.';
  }

  @override
  String get openedFileFailedNoName => 'Couldn’t open this file.';

  @override
  String get nowPlayingStyleUnsure => 'Unsure';

  @override
  String get lyricsWithChords => 'With chords';

  @override
  String get chordsTitle => 'Chords';

  @override
  String get chordsAnalysingFast => 'Analysing the song with Fast chords…';

  @override
  String get chordsAnalysingDetailed => 'Analysing the song with Detailed chords…';

  @override
  String get chordsAnalysingText =>
      'Fast chords take a few seconds, or some minutes for a very long song. They are saved for this song, so you don’t have to do it again. You can keep listening.';

  @override
  String get chordsAnalysingDetailedText =>
      'Detailed chords take about as long as the song. They are saved for this song, so you don’t have to do it again. You can keep listening.';

  @override
  String chordsPercent(int percent) {
    return '$percent%';
  }

  @override
  String chordsPercentAndTime(int percent, String timeLeft) {
    return '$percent% · $timeLeft';
  }

  @override
  String get chordsStop => 'Stop';

  @override
  String get chordsUseFast => 'Use Fast for this song';

  @override
  String get chordsNotAnalysed => 'This song isn’t analysed yet';

  @override
  String get chordsAnalyse => 'Analyse song';

  @override
  String get chordsNone => 'No chords detected';

  @override
  String get chordsNoneText => 'This can happen with speech, drums or noise.';

  @override
  String get chordsFailed => 'Couldn’t analyse this song';

  @override
  String get chordsAiNote => 'Detected by AI. Some chords can be wrong.';

  @override
  String get chordsAiNoteShort => 'Detected by AI, can be wrong.';

  @override
  String get chordsGetDetailed => 'Get detailed ones';

  @override
  String get chordsDetailedFailed => 'The detailed chords didn’t work.';

  @override
  String get chordsDetailedWaiting => 'Detailed chords are waiting for another song…';

  @override
  String chordsDetailedWorking(String progress) {
    return 'Detailed chords… $progress';
  }

  @override
  String chordsFastWorking(String progress) {
    return 'Fast chords… $progress';
  }

  @override
  String get chordsDetailedReady => 'Detailed chords are ready';

  @override
  String get chordsShowDetailed => 'Show';

  @override
  String get chordsModelFast => 'Fast';

  @override
  String get chordsModelFastText =>
      'Uses a smaller model, ChordMini BTC. Basic chords (M, m, 7, sus, aug, dim).';

  @override
  String get chordsModelDetailed => 'Detailed';

  @override
  String get chordsModelDetailedText =>
      'Uses a larger model, Tsumugi Chords. Knows more chord types, such as C/E, add and alt. Takes a few minutes for each song.';

  @override
  String chordsModelChip(String model) {
    return '$model chords. Change for this song';
  }

  @override
  String get chordsOfThisSong => 'Chords of this song';

  @override
  String get chordProgression => 'Chord progression';

  @override
  String chordProgressionName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'axis': 'Axis progression',
      'fifties': '50s progression',
      'komuro': 'Komuro progression',
      'turnaround': 'Turnaround',
      'circleOfFifths': 'Circle of fifths',
      'twoFiveOne': 'Two-five-one',
      'threeChords': 'Three-chord trick',
      'royalRoad': 'Royal road',
      'justTheTwoOfUs': 'Just the Two of Us progression',
      'andalusian': 'Andalusian cadence',
      'canon': 'Pachelbel’s Canon',
      'mixolydian': 'Mixolydian vamp',
      'twelveBarBlues': '12-bar blues',
      'hopscotch': 'Hopscotch progression',
      'marioCadence': 'Mario cadence',
      'junjo': 'Junjo progression',
      'ragtime': 'Ragtime progression',
      'backdoor': 'Backdoor progression',
      'dameronTurnaround': 'Tadd Dameron turnaround',
      'coltraneChanges': 'Coltrane changes',
      'minorTwoFiveOne': 'Minor two-five-one',
      'aeolianShuttle': 'Aeolian shuttle',
      'lament': 'Lament',
      'extendedPlagal': 'Extended plagal progression',
      'minorBlues': 'Minor blues',
      'eightBarBlues': '8-bar blues',
      'sixteenBarBlues': '16-bar blues',
      'cityPopDescent': 'City pop descent',
      'stepwiseDescent': 'Stepwise descent',
      'plagalSigh': 'Plagal sigh',
      'creep': 'Creep progression',
      'lydianCadence': 'Lydian cadence',
      'chromaticDescent': 'Chromatic descent',
      'risingSun': 'Rising Sun progression',
      'folia': 'La Folia',
      'romanesca': 'Romanesca',
      'passamezzoAntico': 'Passamezzo antico',
      'neapolitanCadence': 'Neapolitan cadence',
      'tritoneTwoFiveOne': 'Tritone substitution',
      'tritoneTurnaround': 'Tritone turnaround',
      'aTrain': 'A Train progression',
      'minorTurnaround': 'Minor turnaround',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordProgressionLine(String numbers, String name) {
    return '$numbers · $name';
  }

  @override
  String chordProgressionSpoken(String numbers) {
    return 'Chord progression: $numbers';
  }

  @override
  String get chordProgressionTwo => 'Two loops repeat in this song.';

  @override
  String chordProgressionDetectedWith(String model) {
    return 'Detected with $model chords only';
  }

  @override
  String get chordProgressionPlaying => 'Playing now';

  @override
  String progressionPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places · tap one to play',
      one: '1 place · tap it to play',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesOfSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places · tap one to play this song',
      one: '1 place · tap it to play this song',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesSpoken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
    );
    return 'Where it plays in the song, $_temp0';
  }

  @override
  String progressionPlayingFrom(String time) {
    return 'Playing from $time';
  }

  @override
  String progressionPlayFrom(String time) {
    return 'Play from $time';
  }

  @override
  String progressionPlaySongFrom(String time) {
    return 'Play this song from $time';
  }

  @override
  String progressionPlayingSong(String title, String time) {
    return 'Playing ‘$title’ from $time';
  }

  @override
  String get chordProgressionNoName => 'No name';

  @override
  String get progressionYours => 'Yours';

  @override
  String get progressionAll => 'All chord progressions';

  @override
  String chordProgressionText(String key, String note) {
    return 'Each number is a step of the $key scale, so 1 is $note.';
  }

  @override
  String chordProgressionInKey(String progression, String key) {
    return '$progression (in $key)';
  }

  @override
  String chordProgressionOtherKey(String key) {
    return 'The chords fit this key better than the song’s own key, $key.';
  }

  @override
  String get chordProgressionNone => 'No repeating chords detected in this song.';

  @override
  String get chordProgressionNotAnalysed =>
      'The chords of this song aren’t analysed yet. Its chord progression shows once they are.';

  @override
  String get chordProgressionOpenChords => 'Open Chords';

  @override
  String progressionSongsWithChords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Only your $count songs with chords can match.',
      one: 'Only your 1 song with chords can match.',
    );
    return '$_temp0';
  }

  @override
  String progressionSongsWithChordsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Only the $count songs here with chords can match.',
      one: 'Only the 1 song here with chords can match.',
    );
    return '$_temp0';
  }

  @override
  String get progressionNoChords =>
      'No songs have chords yet. Play a song and open Chords on Now playing. Once its chords are ready, its progressions show here.';

  @override
  String get progressionNoChordsHere =>
      'No songs in this playlist have chords yet. Play a song and open Chords on Now playing. Once its chords are ready, its progressions show here.';

  @override
  String progressionRuleSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Only your $count songs with chords',
      one: 'Only your 1 song with chords',
    );
    return 'Like 1-5-6-4 · Axis progression. $_temp0';
  }

  @override
  String get progressionNoChordsRule =>
      'No songs have chords yet. Play a song and open Chords on Now playing. Once its chords are ready, you can use this rule.';

  @override
  String progressionRuleHint(String songs) {
    return '$songs Each number is a step of the scale.';
  }

  @override
  String get progressionsAbout => 'About chord progressions';

  @override
  String get progressionCommonLoop => 'Common loop';

  @override
  String get progressionAddOwn => 'Add your own progression';

  @override
  String progressionEditOwn(String name) {
    return 'Edit $name';
  }

  @override
  String get progressionEditOwnAll => 'Add or edit your own progressions';

  @override
  String progressionNoneNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No well-known progression in the $count songs with chords.',
      one: 'No well-known progression in the 1 song with chords.',
    );
    return '$_temp0';
  }

  @override
  String get progressionWorkingOut =>
      'Suzu is still working out the chord progressions of your songs, so more songs may match in a moment.';

  @override
  String progressionFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Suzu couldn’t work out the chord progressions of $_temp0, so songs may be missing here. It tries again the next time you open the app.';
  }

  @override
  String get progressionUnknownRule =>
      'This version of Suzu doesn’t know the chord progression in the rules. Update Suzu, or pick another one.';

  @override
  String get progressionDeletedRule =>
      'Each chord progression in the rule was deleted, so no songs match. Pick another one.';

  @override
  String get progressionDeletedFilter =>
      'Each chord progression you picked was deleted, so no songs match.';

  @override
  String get progressionDeleted => 'Deleted progression';

  @override
  String progressionMajorStep(String step) {
    return 'major $step';
  }

  @override
  String progressionMinorStep(String step) {
    return 'minor $step';
  }

  @override
  String get progressionUnknown => 'Unknown progression';

  @override
  String chordsWorkingOnSong(String progress) {
    return 'Working on this song… $progress';
  }

  @override
  String get chordsWaitingForSong => 'Waiting for another song…';

  @override
  String get chordsModelFailed => 'Didn’t work. Tap to try again.';

  @override
  String get chordsForEverySong => 'For every song';

  @override
  String get chordsDetail => 'Chord detail';

  @override
  String get allChordsTitle => 'Analyse chords for all songs';

  @override
  String allChordsWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs without chords',
      one: '1 song without chords',
    );
    return '$_temp0';
  }

  @override
  String get allChordsNoSongs => 'There are no songs in your library yet';

  @override
  String get allChordsRunning => 'Analysing chords for all songs';

  @override
  String allChordsProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done of $total songs',
      one: '$done of 1 song',
    );
    return '$_temp0';
  }

  @override
  String allChordsTimeLeft(String time) {
    return 'about $time left';
  }

  @override
  String get allChordsTimeLeftUnderAMinute => 'less than a minute left';

  @override
  String get allChordsAfterAnalysis => 'Goes on after the song analysis';

  @override
  String get allChordsStop => 'Stop';

  @override
  String allChordsStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stopped. $count songs got chords.',
      one: 'Stopped. 1 song got chords.',
      zero: 'Stopped. No songs got chords.',
    );
    return '$_temp0';
  }

  @override
  String allChordsReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Chords ready for $count songs',
      one: 'Chords ready for 1 song',
    );
    return '$_temp0';
  }

  @override
  String get allChordsEverySong => 'Every song has chords.';

  @override
  String allChordsEverySongExcept(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every song has chords, except $count songs over $length.',
      one: 'Every song has chords, except 1 song over $length.',
    );
    return '$_temp0';
  }

  @override
  String allChordsFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs could not be analysed.',
      one: '1 song could not be analysed.',
    );
    return '$_temp0';
  }

  @override
  String allChordsMissing(int count, String model) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs don’t have $model chords yet.',
      one: '1 song doesn’t have $model chords yet.',
    );
    return '$_temp0';
  }

  @override
  String allChordsHaveThem(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs already do.',
      one: '1 song already does.',
    );
    return '$_temp0';
  }

  @override
  String allChordsNoneMissing(String model) {
    return 'There is no song left to analyse with $model.';
  }

  @override
  String allChordsFastText(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Basic chords, such as minor, seventh and sus4. About $seconds seconds a song.',
      one: 'Basic chords, such as minor, seventh and sus4. About 1 second a song.',
    );
    return '$_temp0';
  }

  @override
  String get allChordsDetailedText =>
      'More chord types, such as C/E and add9. About as long as each song.';

  @override
  String allChordsAllSongs(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count songs: about $time',
      one: '1 song: about $time',
    );
    return '$_temp0';
  }

  @override
  String allChordsAllSongsUnderAMinute(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count songs: less than a minute',
      one: '1 song: less than a minute',
    );
    return '$_temp0';
  }

  @override
  String allChordsMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String allChordsHours(int hours) {
    return '$hours h';
  }

  @override
  String allChordsHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get allChordsBattery => 'Uses battery and goes on in the background';

  @override
  String get allChordsBatteryText => 'You can keep listening or close the app.';

  @override
  String get allChordsBatteryCharging =>
      'Only while the phone charges, as you chose. You can keep listening or close the app.';

  @override
  String allChordsLeftOut(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs over $length are left out',
      one: '1 song over $length is left out',
    );
    return '$_temp0';
  }

  @override
  String allChordsLeftOutText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'To analyse one, play it and open Chords.',
      one: 'To analyse it, play it and open Chords.',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String allChordsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs can’t be read and are left out',
      one: '1 song can’t be read and is left out',
    );
    return '$_temp0';
  }

  @override
  String get allChordsUnreadableText =>
      'Suzu can’t tell how long they are, or the app closed while analysing them.';

  @override
  String get allChordsCancel => 'Cancel';

  @override
  String allChordsStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Analyse $count songs',
      one: 'Analyse 1 song',
      zero: 'Analyse',
    );
    return '$_temp0';
  }

  @override
  String get chordsNext => 'Next';

  @override
  String chordsInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count beats',
      one: 'in 1 beat',
    );
    return '$_temp0';
  }

  @override
  String chordsInTime(String time) {
    return 'in $time';
  }

  @override
  String chordsNextInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Next in $count beats',
      one: 'Next in 1 beat',
    );
    return '$_temp0';
  }

  @override
  String chordsNextInTime(String time) {
    return 'Next in $time';
  }

  @override
  String chordsBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count beats',
      one: '1 beat',
    );
    return '$_temp0';
  }

  @override
  String get chordsSideBySide => 'Chords side by side';

  @override
  String get chordsAllBeats => 'All chords, beat by beat';

  @override
  String get chordsLast => 'Last chord';

  @override
  String get chordsNoMore => 'No more chords';

  @override
  String get chordsNoChord => 'No chord';

  @override
  String chordsSpokenPart(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'flat': 'flat',
      'sharp': 'sharp',
      'major': 'major',
      'minor': 'minor',
      'dim': 'diminished',
      'aug': 'augmented',
      'sus': 'sus',
      'add': 'add',
      'over': 'over',
      'n2': 'two',
      'n4': 'four',
      'n5': 'five',
      'n6': 'six',
      'n7': 'seven',
      'n9': 'nine',
      'n11': 'eleven',
      'n13': 'thirteen',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordsSpokenNowAndNext(String now, String next) {
    return '$now. Next: $next';
  }

  @override
  String chordsSoundsLike(String chord) {
    return 'sounds like $chord';
  }

  @override
  String chordsBassNote(String note) {
    return 'Bass note: $note';
  }

  @override
  String get chordsNow => 'Now';

  @override
  String chordsJumpTo(String chord, String time) {
    return '$chord, at $time. Jump there';
  }

  @override
  String get chordsComing => 'Coming chords';

  @override
  String get chordsViewTitle => 'Chords view';

  @override
  String chordsViewChip(String view) {
    return 'Chords view: $view. Change';
  }

  @override
  String chordsWithCapo(String instrument, int fret) {
    return '$instrument · capo $fret';
  }

  @override
  String get chordsShapes => 'Shapes';

  @override
  String get chordsOverview => 'Overview';

  @override
  String get chordsGroupsLabel => 'With shapes or only the chords';

  @override
  String get chordsGuitar => 'Guitar';

  @override
  String get chordsPiano => 'Piano';

  @override
  String get chordsBass => 'Bass';

  @override
  String get chordsUkulele => 'Ukulele';

  @override
  String get chordsStyle => 'Style';

  @override
  String get chordsStyleBig => 'Big chord';

  @override
  String get chordsStyleCards => 'Cards';

  @override
  String get chordsStyleTable => 'Table';

  @override
  String get chordsBigLetters => 'Big letters';

  @override
  String get chordsCapo => 'Capo';

  @override
  String get chordsCapoText => 'The chords show the shapes you hold';

  @override
  String get chordsCapoOff => 'Off';

  @override
  String chordsCapoFret(int fret) {
    return 'Fret $fret';
  }

  @override
  String get chordsCapoDown => 'Capo down one fret';

  @override
  String get chordsCapoUp => 'Capo up one fret';

  @override
  String get chordsLeftHanded => 'Left-handed';

  @override
  String get chordsLeftHandedText => 'Turns the shapes around';

  @override
  String get chordsInTable => 'In the table';

  @override
  String get chordsInTableBoth => 'Both';

  @override
  String get chordsInTableNumbers => 'Numbers';

  @override
  String get chordsNotation => 'Notation';

  @override
  String get chordsNotationFull => 'Full';

  @override
  String get chordsNotationJazz => 'Jazz';

  @override
  String chordsSpokenNumber(String number) {
    return 'number $number';
  }

  @override
  String get progressionsPageTitle => 'Chord progressions';

  @override
  String get progressionsPageNoChords =>
      'No songs have chords yet. Play a song and open Chords on Now playing.';

  @override
  String get progressionsPageStep => 'Each number is a step of the scale.';

  @override
  String progressionsPageDetected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count known chord progressions detected.',
      one: '1 known chord progression detected.',
      zero: 'No known chord progressions detected yet.',
    );
    return '$_temp0';
  }

  @override
  String get progressionsPageYours => 'Yours';

  @override
  String get progressionsPageAdd => 'Add your own progression';

  @override
  String progressionsPageEdit(String name) {
    return 'Edit $name';
  }

  @override
  String progressionsPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'pop': 'Pop',
      'japanesePop': 'Japanese pop',
      'kPop': 'K-pop',
      'cityPop': 'City pop',
      'jazz': 'Jazz',
      'gospelSoul': 'Gospel and soul',
      'bluesRock': 'Blues and rock',
      'folkCountry': 'Folk and country',
      'latinFlamenco': 'Latin and flamenco',
      'electronic': 'Electronic',
      'filmGames': 'Film and games',
      'classical': 'Classical and baroque',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get progressionsPageLoops => 'Common loops';

  @override
  String get progressionsPageLoopsNote => 'No usual name, so only the numbers show.';

  @override
  String progressionsPageSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
      zero: 'None of your songs yet',
    );
    return '$_temp0';
  }

  @override
  String progressionsPageInMinor(String numbers) {
    return 'In a minor key $numbers';
  }

  @override
  String get progressionsPageEndsMajor => 'Ends on a major chord.';

  @override
  String get progressionsPageEndsMinor => 'Ends on a minor chord.';

  @override
  String progressionsPageBars(String bars, int last) {
    return 'Chords last $bars and $last bars.';
  }

  @override
  String get progressionsPageMajorThree => 'The 3 is a major chord.';

  @override
  String get progressionsPageMinorThree => 'The 3 is a minor chord.';

  @override
  String progressionSongsLine(String detail, String songs) {
    return '$detail · $songs';
  }

  @override
  String get progressionSongsNone => 'None of your songs has this chord progression';

  @override
  String get progressionSongsDeleted => 'You deleted this progression';

  @override
  String get progressionSongsNotYet => 'No songs yet';

  @override
  String get ownProgressionNew => 'New progression';

  @override
  String get ownProgressionEdit => 'Edit progression';

  @override
  String get ownProgressionName => 'Name';

  @override
  String get ownProgressionNameHint => 'Like Rainy day loop';

  @override
  String get ownProgressionLoop => 'The loop';

  @override
  String get ownProgressionLoopEmpty => 'Your loop shows here';

  @override
  String ownProgressionStart(int fewest, int most) {
    return 'Tap the numbers to build the loop. A loop has $fewest to $most steps.';
  }

  @override
  String ownProgressionMoreSteps(int count, int fewest, int most) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count more steps.',
      one: 'Add 1 more step.',
    );
    return '$_temp0 A loop has $fewest to $most.';
  }

  @override
  String get ownProgressionRepeats => 'Repeated steps count only once.';

  @override
  String ownProgressionKnown(String name) {
    return 'This is the $name. Suzu already knows it, so songs with it show under that name.';
  }

  @override
  String ownProgressionKnownBars(String name) {
    return 'These are the chords of the $name, which Suzu already knows. Songs show under that name when each chord also lasts as long as in the $name.';
  }

  @override
  String ownProgressionYoursAlready(String name) {
    return 'You already have this loop: $name.';
  }

  @override
  String get ownProgressionNeedsName => 'Give it a name to save it.';

  @override
  String get ownProgressionCounting => 'Counting your songs with this loop…';

  @override
  String ownProgressionSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of your songs repeat this loop.',
      one: '1 of your songs repeats this loop.',
      zero:
          'None of your songs repeat this loop yet. Suzu looks for it in every song whose chords are analysed.',
    );
    return '$_temp0';
  }

  @override
  String get ownProgressionReady =>
      'Suzu looks for this loop in every song whose chords are analysed.';

  @override
  String ownProgressionStep(int number) {
    return 'Step $number';
  }

  @override
  String ownProgressionStepSpoken(int number, String step) {
    return 'Step $number, $step';
  }

  @override
  String ownProgressionRemoveStep(int number) {
    return 'Remove step $number';
  }

  @override
  String get ownProgressionRemoveLast => 'Remove the last step';

  @override
  String get ownProgressionSignChoice => 'Flat or sharp';

  @override
  String get ownProgressionFlat => 'Flat';

  @override
  String get ownProgressionNatural => 'Neither flat nor sharp';

  @override
  String get ownProgressionSharp => 'Sharp';

  @override
  String get ownProgressionKindChoice => 'Major or minor';

  @override
  String get ownProgressionMajor => 'Major';

  @override
  String get ownProgressionMinor => 'Minor';

  @override
  String get ownProgressionEither => 'Either';

  @override
  String get ownProgressionPickStep => 'Tap a step above to make it flat, sharp, major or minor.';

  @override
  String ownProgressionFull(int most) {
    return '$most steps is the most.';
  }

  @override
  String get ownProgressionExplain =>
      'Each number is a step of a major scale, as in the list. Suzu also detects the loop in a minor key, and from any starting chord.';

  @override
  String get ownProgressionSave => 'Save';

  @override
  String get ownProgressionSaveChanges => 'Save changes';

  @override
  String get ownProgressionDelete => 'Delete progression';

  @override
  String ownProgressionSaved(String name) {
    return 'Saved “$name”';
  }

  @override
  String ownProgressionChanged(String name) {
    return 'Saved changes to “$name”';
  }

  @override
  String ownProgressionUndoNameTaken(String name) {
    return 'Couldn’t undo. Another progression is called “$name” now.';
  }

  @override
  String ownProgressionUndoLoopTaken(String name) {
    return 'Couldn’t undo. “$name” has the old numbers now.';
  }

  @override
  String ownProgressionDeleted(String name) {
    return 'Deleted “$name”';
  }

  @override
  String ownProgressionFailed(String name) {
    return 'Couldn’t save “$name”. Try again.';
  }

  @override
  String ownProgressionDeleteFailed(String name) {
    return 'Couldn’t delete “$name”. Try again.';
  }

  @override
  String get ownProgressionDiscardTitle => 'Discard your changes?';

  @override
  String get ownProgressionDiscardBody => 'The progression is not saved yet.';

  @override
  String get ownProgressionDiscardChangesBody => 'Your changes are not saved yet.';

  @override
  String get smartDiscardBody => 'The smart playlist is not saved yet.';

  @override
  String get ownProgressionKeepEditing => 'Keep editing';

  @override
  String get ownProgressionDiscard => 'Discard';

  @override
  String get mapKindOther => 'Other music';

  @override
  String get mapKindContemporaryClassical => 'Contemporary classical';

  @override
  String get mapKindModernClassical => 'Modern classical';

  @override
  String get mapKindRomanticClassical => 'Romantic classical';

  @override
  String mapKindStyleOfGenre(String style, String genre) {
    return '$style ($genre)';
  }

  @override
  String get genreBrass => 'Brass and marches';

  @override
  String get genreChildren => 'Children’s music';

  @override
  String get genreFolk => 'Folk, world and country';

  @override
  String get genreFunk => 'Funk and soul';

  @override
  String get genreHipHop => 'Hip hop';

  @override
  String get genreStage => 'Film, games and stage';

  @override
  String get genreBlues => 'Blues';

  @override
  String get genreClassical => 'Classical';

  @override
  String get genreElectronic => 'Electronic';

  @override
  String get genreJazz => 'Jazz';

  @override
  String get genreLatin => 'Latin';

  @override
  String get genreNonMusic => 'Speech and sounds';

  @override
  String get genrePop => 'Pop';

  @override
  String get genreReggae => 'Reggae';

  @override
  String get genreRock => 'Rock';

  @override
  String mapKindLineStyle(String genre) {
    return 'Part of $genre';
  }

  @override
  String get mapKindLineGenre => 'All your songs of this kind';

  @override
  String get mapKindLineGenreRest => 'Your other songs of this kind';

  @override
  String get mapKindLineOther => 'Songs and sounds without a style';

  @override
  String get mapListIntro =>
      'The map in words: each kind of music with its songs, biggest first. Songs in one kind sound alike.';

  @override
  String get mapListIntroNoKinds => 'None of your songs are on the map yet. This is why:';

  @override
  String get mapListWalkLine => 'Pick neighbourhoods in order; their songs play one after another';

  @override
  String mapListKindMeta(String songs, String line) {
    return '$songs · $line';
  }

  @override
  String mapListPlayKind(String kind) {
    return 'Play $kind';
  }

  @override
  String mapListShowAll(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Show all $countString songs';
  }

  @override
  String mapListShowAllLabel(int count, String kind) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Show all $countString songs, $kind';
  }

  @override
  String get mapListShowFewer => 'Show fewer';

  @override
  String mapListShowFewerLabel(String kind) {
    return 'Show fewer, $kind';
  }

  @override
  String get mapListNotYet => 'Not on the map yet';

  @override
  String get mapListNotYetLine => 'They join as soon as they are analysed';

  @override
  String get mapListFailed => 'Couldn’t be analysed';

  @override
  String mapListFailedTitle(String name, int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name · $countString';
  }

  @override
  String get mapListFailedLine =>
      'Suzu couldn’t read how these songs sound, so they can’t go on the map. They still play everywhere else.';

  @override
  String mapListMixes(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Long mixes aren’t on the map ($countString): the songs in one file sound too different to place.';
  }

  @override
  String mapKindPlayingFrom(String kind) {
    return 'Music map · $kind';
  }

  @override
  String get mapWalkPlayingFrom => 'Your walk on the map';

  @override
  String shuffleSnackFromMapWalk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0 from your walk on the map';
  }

  @override
  String get homeMapTitle => 'Map of your music';

  @override
  String get homeMapLine => 'Your music as a little town. Tap a neighbourhood to hear it.';

  @override
  String get homeMapNotYetLine => 'Starts once songs are analysed';

  @override
  String get mapTitle => 'Music map';

  @override
  String mapSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String mapSmallSign(String kind, int count) {
    return '$kind $count';
  }

  @override
  String mapTownLabel(String songs) {
    return 'Map of $songs.';
  }

  @override
  String mapTownLabelWithList(String songs) {
    return 'Map of $songs. For a list of the same songs, use Show as a list.';
  }

  @override
  String mapVisitLabel(String kind, String songs) {
    return '$kind, $songs. Visit it';
  }

  @override
  String mapVisitLabelOnWalk(String kind, String songs, int count, String numbers) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'stops', one: 'stop');
    return '$kind, $songs, $_temp0 $numbers of your walk. Visit it';
  }

  @override
  String mapTownWalkLabel(String town, String songs, int count) {
    return '$town Walk of $songs, $count stops.';
  }

  @override
  String get mapTapHint => 'Tap a neighbourhood to visit it';

  @override
  String get mapWalkButton => 'Walk between neighbourhoods';

  @override
  String get mapDrawHint => 'Draw from one neighbourhood to the next. You can go back to one.';

  @override
  String get mapDrawScrollHint =>
      'Draw from one neighbourhood to the next. Scroll with two fingers.';

  @override
  String get mapDrawChooseFromList => 'Choose from a list';

  @override
  String get mapDrawTooFewStops => 'Go through at least two neighbourhoods';

  @override
  String get mapWalkIntro =>
      'Tap neighbourhoods in the order you want to visit. You can go back to one later.';

  @override
  String get mapWalkNoStops => 'No stops yet. Tap a neighbourhood below.';

  @override
  String mapWalkStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stops.',
      one: '1 stop. Add one more to start.',
      zero: 'Add 2 stops or more.',
    );
    return '$_temp0';
  }

  @override
  String mapWalkMostStops(int count) {
    return '$count stops. That is the most a walk can have.';
  }

  @override
  String get mapWalkStopsLabel => 'Stops in order';

  @override
  String mapWalkRemoveStop(int number, String kind) {
    return 'Remove stop $number, $kind';
  }

  @override
  String get mapWalkPlacesLabel => 'Neighbourhoods: tap to add a stop';

  @override
  String mapWalkAddStop(String kind, String songs) {
    return 'Add $kind, $songs';
  }

  @override
  String mapWalkAddLastStop(String kind) {
    return 'Add $kind (it is the last stop already)';
  }

  @override
  String get mapWalkCancel => 'Cancel';

  @override
  String get mapWalkStart => 'Start the walk';

  @override
  String mapWalkCardTitle(String songs, int count) {
    return '$songs along your walk · $count stops';
  }

  @override
  String mapWalkCardMeta(String time, String route) {
    return '$time · $route';
  }

  @override
  String mapWalkRoute(String from, String to) {
    return '$from → $to';
  }

  @override
  String get mapWalkClear => 'Clear the walk';

  @override
  String get mapWalkSave => 'Save as playlist';

  @override
  String mapWalkSaveSubtitle(String songs) {
    return 'The $songs along your walk go in, in the same order.';
  }

  @override
  String mapWalkName(String from, String to) {
    return 'Walk from $from to $to';
  }

  @override
  String mapWalkNameBack(String from) {
    return 'Walk from $from and back';
  }

  @override
  String mapWalkNameNumbered(String name, int number) {
    return '$name $number';
  }

  @override
  String get mapWalkCleared => 'Walk cleared';

  @override
  String mapNewsTitle(String names) {
    return 'New in your town: $names';
  }

  @override
  String mapNewsTwo(String first, String second) {
    return '$first and $second';
  }

  @override
  String mapNewsThree(String first, String second, String third) {
    return '$first, $second and $third';
  }

  @override
  String mapNewsMore(String first, String second, int count) {
    return '$first, $second and $count more';
  }

  @override
  String mapNewsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have enough songs of these styles for neighbourhoods of their own.',
      one: 'You have enough songs of this style for a neighbourhood of its own.',
    );
    return '$_temp0';
  }

  @override
  String get mapNewsOk => 'OK';

  @override
  String get mapShowAsList => 'Show as a list';

  @override
  String get mapShowAsMap => 'Show as a map';

  @override
  String mapSoFar(int onMap, int total) {
    final intl.NumberFormat onMapNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String onMapString = onMapNumberFormat.format(onMap);
    final intl.NumberFormat totalNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$onMapString of $totalString songs are on the map so far.';
  }

  @override
  String get mapOthersJoin => 'The others join as soon as they are analysed.';

  @override
  String get mapAiOffTitle => 'The map needs song analysis';

  @override
  String get mapAiOffText =>
      'Suzu places each song by how it sounds. That needs Song analysis and suggestions, which is off.';

  @override
  String get mapAiOffButton => 'Turn on song analysis';

  @override
  String get mapNoSongsTitle => 'No songs for the map yet';

  @override
  String get mapNoSongsText =>
      'Long mixes and songs that couldn’t be analysed aren’t on the map. Show as a list says why.';

  @override
  String get mapEmptyTitle => 'Your map starts once songs are analysed';

  @override
  String get mapEmptyText => 'Songs appear on the map as soon as each one is done.';

  @override
  String mapEmptyTextWithStatus(String status) {
    return '$status. Songs appear on the map as soon as each one is done.';
  }

  @override
  String mapPlaySong(String title, String artist) {
    return 'Play $title, $artist';
  }

  @override
  String mapMoreSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'and $countString more';
  }

  @override
  String mapMoreSongsLabel(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'And $countString more: show all songs as a list';
  }

  @override
  String get mapBackToTown => 'Back to the whole town';

  @override
  String get mapBackInTown => 'Back in the whole town';

  @override
  String mapInsideLabel(String kind, String songs) {
    return '$kind: $songs, most played first';
  }

  @override
  String get songFileMenu => 'Save as a song file…';

  @override
  String get songFileTitle => 'Save as a song file';

  @override
  String songFileSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get songFileEditedWord => 'Edited';

  @override
  String get songFileName => 'File name';

  @override
  String get songFileNameEmpty => 'Type a file name.';

  @override
  String songFileNameSign(String sign) {
    return '“$sign”';
  }

  @override
  String songFileNameSignAnd(String signs, String sign) {
    return '$signs and $sign';
  }

  @override
  String songFileNameSigns(String signs) {
    return 'Take out $signs. File names can’t have / \\ : * ? \" < > |';
  }

  @override
  String songFileNameTooLong(int count) {
    return 'File names can be up to $count characters.';
  }

  @override
  String songFileNameTaken(String file, String folder) {
    return 'There’s already a file called “$file” in $folder.';
  }

  @override
  String songFileUseName(String name) {
    return 'Use “$name”';
  }

  @override
  String get songFileInsideNote => 'As you hear it now. The song itself stays as it is.';

  @override
  String songFileInsideChanged(String sound) {
    return '$sound, changed';
  }

  @override
  String songFileInsideEffects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count effects',
      one: '1 effect',
    );
    return '$_temp0';
  }

  @override
  String songFileInsideSpeed(String speed) {
    return 'speed $speed';
  }

  @override
  String songFileInsidePitch(String pitch) {
    return 'pitch $pitch';
  }

  @override
  String get songFileEqualizer => 'Add your equalizer too';

  @override
  String get songFileEqualizerNote =>
      'Bakes your equalizer settings into the sound of the new song file. Your original song stays the same.';

  @override
  String get songFileEqualizerOff => 'Your equalizer is off, so there is nothing to add.';

  @override
  String songFileFolderLabel(String folder) {
    return 'Folder: $folder. Choose another folder';
  }

  @override
  String get songFileFolderInLibrary => 'Shows in your library with your other songs';

  @override
  String get songFileFolderOutside =>
      'Suzu doesn’t look in this folder, so the file won’t show in your library';

  @override
  String songFileSize(String size) {
    return 'About $size';
  }

  @override
  String songFileSizeNote(String kind, String free) {
    return '$kind · $free free';
  }

  @override
  String songFileKind(String type, int kbps) {
    return '$type, $kbps kbps';
  }

  @override
  String songFileKindLossless(String type) {
    return '$type, lossless';
  }

  @override
  String get songFileCancel => 'Cancel';

  @override
  String get songFileSave => 'Save';

  @override
  String get songFileSavingTitle => 'Saving the song file';

  @override
  String songFileSavingName(String file) {
    return '“$file”';
  }

  @override
  String songFilePercent(int percent) {
    return '$percent%';
  }

  @override
  String get songFileSavingNote =>
      'You can close this or leave Suzu. It goes on, and your notifications show how far it is.';

  @override
  String get songFileSavingNoteQuiet => 'You can close this or leave Suzu. It goes on.';

  @override
  String get songFileGoesOn => 'Saving goes on. Your notifications show how far it is.';

  @override
  String get songFileGoesOnQuiet => 'Saving goes on.';

  @override
  String songFileStopped(String file) {
    return 'Stopped saving “$file”. Nothing was left behind.';
  }

  @override
  String get songFileSavedTitle => 'Saved';

  @override
  String songFileSavedName(String file) {
    return '“$file” is saved';
  }

  @override
  String songFileSavedInLibrary(String folder, String size) {
    return 'In $folder · $size. It’s in your library now, with your other songs.';
  }

  @override
  String songFileSavedOutside(String folder, String size) {
    return 'In $folder · $size. Suzu doesn’t look in that folder, so it isn’t in your library. Open it with the Files app.';
  }

  @override
  String get songFileSavedEffectsNote =>
      'Your effects are still on. Play switches them off, so you hear the file as it was saved.';

  @override
  String get songFileSavedEffectsEqualizerNote =>
      'Your effects and equalizer are still on. Play switches them off, so you hear the file as it was saved.';

  @override
  String get songFileSavedEqualizerNote =>
      'Your equalizer is still on. Play switches it off, so you hear the file as it was saved.';

  @override
  String get songFileDone => 'Done';

  @override
  String songFileSavedMessage(String file) {
    return 'Saved “$file”';
  }

  @override
  String songFileSavedOutsideMessage(String file, String folder) {
    return 'Saved “$file” in $folder';
  }

  @override
  String get songFileEffectsOff => 'Effects off, so you hear the file as it was saved';

  @override
  String get songFilePlayEffectsEqualizerOff =>
      'Effects and equalizer off, so you hear the file as it was saved';

  @override
  String get songFilePlayEqualizerOff => 'Equalizer off, so you hear the file as it was saved';

  @override
  String get songFilePlaySpeedPitchNormal =>
      'Normal speed and pitch, so you hear the file as it was saved';

  @override
  String get songFilePlaySpeedPitchEqualizerOff =>
      'Equalizer off, normal speed and pitch, so you hear the file as it was saved';

  @override
  String get songFileNoRoomTitle => 'Not enough room';

  @override
  String songFileNoRoom(String size, String free) {
    return 'The file needs about $size, and your phone has $free free. Free some room, then try again.';
  }

  @override
  String get songFileFailedTitle => 'Couldn’t save the file';

  @override
  String songFileFailed(String file, String title) {
    return 'Something went wrong while saving “$file”. Nothing was left behind, and “$title” is as it was.';
  }

  @override
  String songFileFailedMessage(String file) {
    return 'Couldn’t save “$file”';
  }

  @override
  String get songFileTryAgain => 'Try again';

  @override
  String songFileMegabytes(String amount) {
    return '$amount MB';
  }

  @override
  String get songFileChooseFolder => 'Choose a folder';

  @override
  String get songFileChooseFolderNote => 'On this phone, choose a folder before saving.';

  @override
  String get songFileOtherSave =>
      'Another song is being saved. You can save this one when it’s done.';

  @override
  String songFileKindNotSupported(String type) {
    return '$type songs can’t be saved as a new file.';
  }

  @override
  String get songFileSongNotSupported => 'This song can’t be saved as a new file.';

  @override
  String get songFileNameHidden => 'File names can’t start with a dot.';

  @override
  String get songFileNameTooManyBytes => 'This name is too long for a file. Make it shorter.';

  @override
  String get songFileNoRoomLeft =>
      'There isn’t enough free room for the file. Free some room, then try again.';

  @override
  String songFileFolderGone(String folder) {
    return 'Suzu can’t use that folder any more, so nothing was saved. Tap Try again, then save in $folder or choose another folder.';
  }

  @override
  String songFileSongUnreadable(String title) {
    return '“$title” can’t be read. Check that its file is still on your phone.';
  }

  @override
  String songFileInterrupted(String file) {
    return 'The app closed before “$file” was saved. Save it again.';
  }

  @override
  String get songFileTooLarge =>
      'The new file would be too large for this storage. Choose a folder on another storage.';

  @override
  String get songFileTooLongForM4a => 'This song is too long to save as an M4A.';

  @override
  String songFileSavedFolderUnknown(String size) {
    return 'It’s $size. You can find it in the folder you chose.';
  }

  @override
  String get songFileRowNote => 'A new file with this sound. The song stays as it is.';

  @override
  String get songFileRowNothingSet => 'Set an effect, a speed or a pitch first.';

  @override
  String get songFileRowEffectsOff => 'Effects are off. Switch them on first.';

  @override
  String songFileJobTitle(String file) {
    return 'Saving “$file”';
  }

  @override
  String songFileJobPercent(int percent) {
    return '$percent% · goes on when you close this';
  }

  @override
  String get songFileJobNote => 'Goes on when you close this';

  @override
  String get backupHoldsNotes => 'Notes on songs';

  @override
  String backupNotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '1 note',
      zero: 'None',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreWarningStrongWithNotes =>
      'This replaces your current playlists, favourites, ratings, notes, tag fixes, settings, own sounds in EQ & FX and own chord progressions.';

  @override
  String get backupResultsConfirmTitle => 'Add results from your computer?';

  @override
  String get backupResultsPromiseTitle => 'Nothing else changes';

  @override
  String get backupResultsPromiseBody =>
      'Suzu adds these to songs that don’t have them yet. Your playlists, favourites, ratings, notes, tag fixes, settings and music files stay as they are.';

  @override
  String get backupResultsAddAction => 'Add';

  @override
  String get backupResultsAdding => 'Adding…';

  @override
  String backupResultsAddedBothSnack(int analysisCount, int chordsCount) {
    String _temp0 = intl.Intl.pluralLogic(
      analysisCount,
      locale: localeName,
      other: '$analysisCount songs',
      one: '1 song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      chordsCount,
      locale: localeName,
      other: '$chordsCount songs',
      one: '1 song',
    );
    return 'Added song analysis to $_temp0 and chords to $_temp1';
  }

  @override
  String backupResultsAddedAnalysisSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Added song analysis to $_temp0';
  }

  @override
  String backupResultsAddedChordsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Added chords to $_temp0';
  }

  @override
  String get backupResultsNothingToAddSnack =>
      'Nothing to add. No song on this phone needs these results.';

  @override
  String get memoriesTitle => 'Memories';

  @override
  String get memoriesMonths => 'Months, newest first. Swipe for older ones';

  @override
  String get memoriesWeeks => 'Weeks, newest first. Swipe for older ones';

  @override
  String get memoriesThisWeek => 'This week';

  @override
  String get memoriesLastWeek => 'Last week';

  @override
  String memoriesDates(String first, String last) {
    return '$first – $last';
  }

  @override
  String memoriesHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String memoriesMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String memoriesSoFar(String time) {
    return 'So far · $time';
  }

  @override
  String memoriesDatesAndTime(String dates, String time) {
    return '$dates · $time';
  }

  @override
  String memoriesPlayedMost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Played most · $count times',
      two: 'Played most · twice',
      one: 'Played most · once',
    );
    return '$_temp0';
  }

  @override
  String memoriesPlayedOnDay(int count, String day, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'On $day you played $title $count times.',
      two: 'On $day you played $title twice.',
      one: 'On $day you played $title once.',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstHeard(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs heard for the first time',
      one: '1 song heard for the first time',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your first week with Suzu: $count songs heard for the first time',
      one: 'Your first week with Suzu: 1 song heard for the first time',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Your first month with Suzu: $count songs heard for the first time',
      one: 'Your first month with Suzu: 1 song heard for the first time',
    );
    return '$_temp0';
  }

  @override
  String memoriesMoreCovers(int count) {
    return '+$count';
  }

  @override
  String memoriesNoteSong(String title, String date) {
    return '$title · $date';
  }

  @override
  String get memoriesSongsGone => 'The songs you played then are no longer on this phone.';

  @override
  String get memoriesYearAgo => 'A year ago today';

  @override
  String memoriesYearAgoPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You played it $count times that day.',
      two: 'You played it twice that day.',
      one: 'You played it once that day.',
    );
    return '$_temp0';
  }

  @override
  String get memoriesEmptyTitle => 'Your memories start here';

  @override
  String get memoriesEmptyText =>
      'As you listen, Suzu keeps each month for you: the song you played most, the one you played again and again, and songs you heard for the first time.';

  @override
  String get memoriesWeeksNote => 'Each month gets its own page once it ends.';

  @override
  String get songNoteAdd => 'Add a note';

  @override
  String get songNoteChange => 'Change note';

  @override
  String get songNoteField => 'Your note';

  @override
  String get songNoteHint => 'Where you were, who you were with…';

  @override
  String get songNoteHelp => 'Only you see it. It shows quietly when this song plays again.';

  @override
  String songNoteHelpWritten(String date) {
    return 'Written $date. Changing the words keeps this date.';
  }

  @override
  String songNoteCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get songNoteEmpty => 'Type a few words first.';

  @override
  String get songNoteCancel => 'Cancel';

  @override
  String get songNoteSave => 'Save';

  @override
  String get songNoteDelete => 'Delete';

  @override
  String get songNoteSaved => 'Note saved';

  @override
  String get songNoteChanged => 'Note changed';

  @override
  String get songNoteDeleted => 'Note deleted';

  @override
  String get songNoteAddHint => 'A few words about this song. Only you see it.';

  @override
  String songNoteWithDate(String date) {
    return 'Your note · $date';
  }

  @override
  String songNoteQuoted(String words) {
    return '“$words”';
  }

  @override
  String get songNoteCardChange => 'Change';

  @override
  String get songNoteDeleteLabel => 'Delete note';

  @override
  String get yourNotesTitle => 'Your notes';

  @override
  String yourNotesPlay(String title, String words) {
    return 'Play $title. Your note: $words';
  }

  @override
  String yourNotesChange(String title) {
    return 'Change the note on $title';
  }

  @override
  String get yourNotesAdd => 'Add a note to the song playing';

  @override
  String get yourNotesHint =>
      'A few words about where you were or who you were with. Only you see it.';

  @override
  String songNotePlaying(String words, String date) {
    return 'Your note: $words. Written $date. Change it';
  }

  @override
  String get deskTitle => 'Suzu on your desk';

  @override
  String get deskClose => 'Close Suzu on your desk';

  @override
  String get deskNight => 'Night: dark and dim';

  @override
  String get deskChooseScene => 'Choose a scene';

  @override
  String deskSceneOf(int n, int count) {
    return 'Scene $n of $count';
  }

  @override
  String get deskSwipeHint => 'Swipe sideways for another scene';

  @override
  String get deskScenes => 'Scenes';

  @override
  String get deskDimAtNight => 'Dim at night';

  @override
  String deskDimAtNightHint(String from, String to) {
    return 'From $from to $to the scene turns dark and dim.';
  }

  @override
  String get deskStaysOnNote => 'The screen stays on while this is open, so a charger is best.';

  @override
  String get deskSceneRecord => 'Record player';

  @override
  String get deskSceneCassette => 'Cassette deck';

  @override
  String get deskSceneRadio => 'Old radio';

  @override
  String get deskSceneComputer => 'Computer, 1990s';

  @override
  String get deskSceneNeon => 'Neon night';

  @override
  String get deskSceneCalm => 'Calm';

  @override
  String get deskPlaying => 'Playing';

  @override
  String get deskPaused => 'Paused';

  @override
  String get deskRadioOffOn => 'OFF · ON';

  @override
  String get deskRadioTune => 'TUNE';

  @override
  String get deskStartStop => 'Start · Stop';

  @override
  String backupSizeGb(String gigabytes) {
    return '$gigabytes GB';
  }

  @override
  String get fullBackupSwitch => 'Include your songs';

  @override
  String fullBackupSwitchSubtitle(String size) {
    return '“Back up now” also saves every song in your library, in its folders. About $size. Automatic backups never hold songs.';
  }

  @override
  String get fullBackupMusicCopied =>
      'Your songs and their lyrics files (.lrc) are copied into the backup. The files on your phone stay as they are. When you restore, lyrics files come back only in Music and Download.';

  @override
  String get fullBackupRunningTitle => 'Backing up your songs';

  @override
  String fullBackupRunningBody(int done, int total, int percent) {
    return '$done of $total songs · $percent%. You can close the app.';
  }

  @override
  String fullBackupSavedSnack(int count, String folder, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return 'Backed up with $_temp0 to $folder/$fileName';
  }

  @override
  String fullBackupLeftOutTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs are',
      one: '1 song is',
    );
    return 'Backup saved, but $_temp0 missing from it';
  }

  @override
  String fullBackupLeftOutBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu couldn’t read these songs. Don’t delete them from your phone.',
      one: 'Suzu couldn’t read this song. Don’t delete it from your phone.',
    );
    return '$_temp0';
  }

  @override
  String get fullBackupNoRoomTitle => 'Not enough room';

  @override
  String fullBackupNoRoomBody(String needed, String folder, String free) {
    return 'The backup needs $needed. $folder has $free free. Nothing was saved.';
  }

  @override
  String fullBackupNoRoomUnknownBody(String needed, String folder) {
    return 'The backup needs $needed. $folder has less free. Nothing was saved.';
  }

  @override
  String get fullBackupCardLimitTitle => 'This SD card can’t hold a file this big';

  @override
  String fullBackupCardLimitBody(String needed) {
    return 'Its format allows files up to 4 GB; this backup needs $needed. Choose a folder on your phone.';
  }

  @override
  String get fullBackupFailedTitle => 'The backup with your songs failed';

  @override
  String get fullBackupFailedBody => 'Your earlier backups and your songs are fine.';

  @override
  String fullBackupFolderGoneBody(String folder) {
    return 'Suzu can’t save to $folder. The folder may have been deleted, or the SD card taken out. Your songs are fine.';
  }

  @override
  String get fullBackupNoSongReadableBody =>
      'Suzu couldn’t read any of your songs, so nothing was saved. If they are on an SD card, check that it is in your phone.';

  @override
  String get fullBackupCutOffTitle => 'The backup with your songs was cut off';

  @override
  String get fullBackupCutOffBody => 'Make it again.';

  @override
  String get fullBackupCutOffSnack => 'The backup with your songs was cut off. Make it again.';

  @override
  String get fullBackupStoppedSnack => 'Backup stopped. Nothing was saved.';

  @override
  String get fullBackupNoSongsSnack => 'No songs to back up yet. Your library is empty.';

  @override
  String get fullBackupShow => 'Show';

  @override
  String fullBackupRowTitle(String when) {
    return '$when · With songs';
  }

  @override
  String songRestoreConfirmSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmAdded(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count are added to your phone ($size).',
      one: '1 is added to your phone ($size).',
      zero: 'No song is added to your phone.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count are here already.',
      one: '1 is here already.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmInTheWay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count have another file in their place. That file stays, and the song is left out.',
      one: '1 has another file in its place. That file stays, and the song is left out.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmToMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count go to the Music folder, because Android doesn’t let apps write to their old folder.',
      one: '1 goes to the Music folder, because Android doesn’t let apps write to its old folder.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNotRestorable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count can’t be restored: they are damaged, or not songs.',
      one: '1 can’t be restored: it is damaged, or not a song.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNeverInBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count more songs are missing from the backup: Suzu couldn’t read them when the backup was made.',
      one:
          '1 more song is missing from the backup: Suzu couldn’t read it when the backup was made.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreConfirmDamagedParts =>
      'A part of this backup is damaged, so the song analysis or the chords in it may not come back.';

  @override
  String get songRestoreWarningRest =>
      'None of your music files is changed or deleted. The app backs up how things are now first, so you can go back.';

  @override
  String get songRestoreOldAndroidBody =>
      'This Android version doesn’t let Suzu add songs. Unzip the file into your Music folder first, then restore it here.';

  @override
  String get songRestoreCloudTitle => 'Save this file to your phone first';

  @override
  String get songRestoreCloudBody =>
      'Suzu can’t read a backup with songs straight from a cloud app.';

  @override
  String get songRestoreAccessTitle => 'Suzu needs music access first';

  @override
  String get songRestoreAccessBody =>
      'Then it can see which songs of this backup are on your phone already.';

  @override
  String get songRestoreNoRoomTitle => 'Not enough room for the songs';

  @override
  String songRestoreNoRoomBody(String needed, String free) {
    return 'They need $needed; your phone has $free free.';
  }

  @override
  String songRestoreNoRoomUnknownBody(String needed) {
    return 'They need $needed; your phone has less free.';
  }

  @override
  String get songRestoreWithoutSongs => 'Restore without songs';

  @override
  String get songRestoreBusySnack =>
      'A backup or restore is still running. Try again when it is done.';

  @override
  String get songRestoreRunningTitle => 'Bringing back your songs';

  @override
  String songRestoreRunningBody(int done, int total) {
    return '$done of $total';
  }

  @override
  String get songRestoreCheckingBody => 'Suzu checks which songs are here.';

  @override
  String get songRestoreRunningNote => 'You can close this or leave the app. Suzu goes on.';

  @override
  String get songRestoreFinishingTitle => 'Restoring your playlists…';

  @override
  String get songRestoreFinishingNote => 'This can take a minute. Keep Suzu open.';

  @override
  String get songRestoreStoppedSnack =>
      'Restore stopped. The songs added so far stay on your phone.';

  @override
  String get songRestoreStoppedNothingSnack => 'Restore stopped. Nothing was changed.';

  @override
  String get songRestoreFileGoneTitle => 'Suzu can’t read the backup any more';

  @override
  String get songRestoreFileGoneBody =>
      'It may have been moved or deleted, or the SD card taken out.';

  @override
  String get songRestoreCutOffTitle => 'The restore was cut off';

  @override
  String get songRestoreCutOffBody => 'Android closed Suzu before all songs were back.';

  @override
  String get songRestoreFailedTitle => 'Suzu couldn’t bring back all songs';

  @override
  String get songRestoreFailedBody => 'Something went wrong while the songs were copied.';

  @override
  String get songRestoreFilledUpBody => 'Your phone is full now. Make some room first.';

  @override
  String songRestoreAddedStay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs were added and stay on your phone.',
      one: '1 song was added and stays on your phone.',
    );
    return '$_temp0';
  }

  @override
  String get songRestorePlaylistsSafeTitle => 'Your playlists were not changed';

  @override
  String get songRestoreAgainBody =>
      'Restore this backup again to go on. Songs that are here already are skipped.';

  @override
  String get songRestoreWaitTitle => 'Your songs are back. Restore your playlists too?';

  @override
  String songRestoreWaitFrom(String when) {
    return 'From the backup of $when';
  }

  @override
  String get songRestoreNotNow => 'Not now';

  @override
  String get songRestoreNotNowNote => 'With “Not now” you can still open the backup again later.';

  @override
  String songRestoreMissingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu can’t find $count of the restored songs yet',
      one: 'Suzu can’t find 1 of the restored songs yet',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreMissingBody => 'Your playlists were not changed.';

  @override
  String get songRestoreMissingNote =>
      'Android may need a little longer to list new songs. If you deleted them, tap “Restore anyway”.';

  @override
  String get songRestoreAnyway => 'Restore anyway';

  @override
  String get songRestoreNotFinishedTitle => 'Your songs are back. Your playlists were not changed';

  @override
  String get songRestoreNoAccessReason =>
      'Suzu isn’t allowed to see your music. Allow music access to go on.';

  @override
  String get songRestoreScanReason => 'Suzu couldn’t check the music on your phone.';

  @override
  String get songRestoreUnreadableReason =>
      'Suzu couldn’t read the playlists it kept. If trying again doesn’t help, open the backup again. Songs that are here already are skipped.';

  @override
  String get songRestoreNotSavedReason => 'Suzu couldn’t save them. Your phone may be full.';

  @override
  String get songRestoreStillThereNote =>
      'The playlists stay ready. Suzu asks again when you open Restore from backup.';

  @override
  String get songRestoreLater => 'Later';

  @override
  String songRestoreDoneFrom(String when) {
    return 'From $when';
  }

  @override
  String get songRestoreSongsRow => 'Songs';

  @override
  String songRestoreSongsAdded(int count, int here) {
    return '$count added, $here here already';
  }

  @override
  String get songRestoreFilesNotChanged => 'None of your music files was changed.';

  @override
  String get songRestoreLeftOutHeader => 'Left out';

  @override
  String get songRestoreReasonDamaged => 'It is damaged in the backup';

  @override
  String get songRestoreReasonNeverInBackup => 'Suzu couldn’t read it when the backup was made';

  @override
  String get songRestoreReasonNoSong => 'It isn’t a song';

  @override
  String get songRestoreReasonNotSupported => 'This version of Suzu can’t restore it';

  @override
  String get songRestoreReasonInTheWay => 'Another file is in its place';

  @override
  String get songRestoreReasonWriteFailed => 'Android didn’t save it';

  @override
  String get songRestoreReasonNotFound => 'Suzu couldn’t find it on your phone';

  @override
  String get songRestoreFoldersHeader => 'Folders switched on';

  @override
  String songRestoreFoldersBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Restored songs are in these folders, so Suzu shows their music now.',
      one: 'Restored songs are in this folder, so Suzu shows its music now.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreFolderWasOff => 'You had switched this folder off. It is on again.';

  @override
  String get songRestoreMovedHeader => 'Now in the Music folder';

  @override
  String songRestoreMovedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Android doesn’t let apps write to the old folder of these songs.',
      one: 'Android doesn’t let apps write to the old folder of this song.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreHiddenNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count songs are on your phone, but not in your library: Android doesn’t count their folder as music (for example Ringtones).',
      one:
          '1 song is on your phone, but not in your library: Android doesn’t count its folder as music (for example Ringtones).',
    );
    return '$_temp0';
  }

  @override
  String songRestoreFolderOffNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count songs are in folders that you switched off, so they aren’t in your library. You can change that in Settings › Music folders.',
      one:
          '1 song is in a folder that you switched off, so it isn’t in your library. You can change that in Settings › Music folders.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreUndoneSnack =>
      'Back to how things were. The songs that were added stay on your phone.';

  @override
  String chordProgressionKeyUnsure(String key) {
    return 'The same chords repeat, but not all of them fit the song’s key, $key. The key may be wrong, so the numbers may be off.';
  }

  @override
  String progressionsPageAlso(String numbers) {
    return 'Also $numbers';
  }

  @override
  String get playbackKeepQueue => 'Keep the queue';

  @override
  String get playbackKeepQueueSubtitle =>
      'When you close Suzu or restart your phone, your song and queue are there again next time, paused.';

  @override
  String get speedPitchPitchDown => 'Pitch down';

  @override
  String get speedPitchPitchUp => 'Pitch up';

  @override
  String get chordProgressionOnlyThisSongs =>
      'This song’s own loop. It isn’t in the list of chord progressions.';

  @override
  String get progressionsPageAllGenres => 'All';

  @override
  String get progressionsPageGenres => 'Genres';
}
