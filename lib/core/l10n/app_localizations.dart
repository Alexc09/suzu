import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_id.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('de'),
    Locale('es'),
    Locale('fr'),
    Locale('hi'),
    Locale('id'),
    Locale('ja'),
    Locale('ko'),
    Locale('pt'),
    Locale('ru'),
    Locale('zh'),
  ];

  /// The app name: in the Android task switcher, and the wordmark at the top of Home, on Welcome and on About. Not translated.
  ///
  /// In en, this message translates to:
  /// **'Suzu'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// No description provided for @navPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get navPlaylists;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @topBarSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get topBarSettings;

  /// Item of the top bar's ⋮ menu on Home, Library and Playlists: opens the Stats page.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get topBarMenuStats;

  /// Screen reader name of the ⋮ button in the top bar.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get topBarMore;

  /// Message after a tap on ⋮ › Rescan library.
  ///
  /// In en, this message translates to:
  /// **'Checking your music folders…'**
  String get topBarRescanStarted;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @pageSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get pageSettings;

  /// No description provided for @pageStats.
  ///
  /// In en, this message translates to:
  /// **'Your stats'**
  String get pageStats;

  /// No description provided for @unknownArtist.
  ///
  /// In en, this message translates to:
  /// **'Unknown artist'**
  String get unknownArtist;

  /// No description provided for @unknownAlbum.
  ///
  /// In en, this message translates to:
  /// **'Unknown album'**
  String get unknownAlbum;

  /// No description provided for @songCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No songs} =1{1 song} other{{count} songs}}'**
  String songCount(int count);

  /// Sound mix card: how many songs, and how many of them have singing.
  ///
  /// In en, this message translates to:
  /// **'{songCount, plural, =1{1 song} other{{songCount} songs}} · {singingCount, plural, =0{no singing} other{{singingCount} with singing}}'**
  String mixMeta(int songCount, int singingCount);

  /// No description provided for @mixMoodCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get mixMoodCalm;

  /// No description provided for @mixMoodEnergetic.
  ///
  /// In en, this message translates to:
  /// **'Energetic'**
  String get mixMoodEnergetic;

  /// Badge on a sound mix card when the mix is shown on Home.
  ///
  /// In en, this message translates to:
  /// **'On Home'**
  String get mixOnHome;

  /// No description provided for @aiTagSure.
  ///
  /// In en, this message translates to:
  /// **'Sounds like: {styles}'**
  String aiTagSure(String styles);

  /// No description provided for @aiTagMaybe.
  ///
  /// In en, this message translates to:
  /// **'Maybe {styles}'**
  String aiTagMaybe(String styles);

  /// No description provided for @aiTagUnsure.
  ///
  /// In en, this message translates to:
  /// **'Style: unsure'**
  String get aiTagUnsure;

  /// Screen-reader label of a style chip the user corrected. The visible text is aiTagSure.
  ///
  /// In en, this message translates to:
  /// **'Sounds like: {styles}. Fixed by you'**
  String aiTagFixedByYou(String styles);

  /// No description provided for @songMoreFor.
  ///
  /// In en, this message translates to:
  /// **'More for {title}'**
  String songMoreFor(String title);

  /// Screen-reader word for the song row of the song that plays.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get songNowPlaying;

  /// No description provided for @miniPlayerOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Now playing'**
  String get miniPlayerOpen;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// Message when Undo did not work, with the button undoTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t undo.'**
  String get undoFailed;

  /// Button on undoFailed.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get undoTryAgain;

  /// Message when a change could not be saved, for example on a full phone.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save. Nothing was changed.'**
  String get saveFailed;

  /// Message when a change of the sound, the speed or a playback setting is heard but could not be saved, for example on a full phone.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save. Suzu may forget this change when it closes.'**
  String get soundSaveFailed;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @sheetDragHandle.
  ///
  /// In en, this message translates to:
  /// **'Drag down to close'**
  String get sheetDragHandle;

  /// No description provided for @libraryTabSongs.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get libraryTabSongs;

  /// No description provided for @libraryTabAlbums.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get libraryTabAlbums;

  /// No description provided for @libraryTabArtists.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get libraryTabArtists;

  /// No description provided for @libraryTabFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get libraryTabFolders;

  /// No description provided for @libraryTabStyles.
  ///
  /// In en, this message translates to:
  /// **'Styles'**
  String get libraryTabStyles;

  /// No description provided for @librarySongsShownOf.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{shown} of 1 song} other{{shown} of {total} songs}}'**
  String librarySongsShownOf(int shown, int total);

  /// Screen-reader label of the sort button.
  ///
  /// In en, this message translates to:
  /// **'Sort: {choice}. Change'**
  String librarySortButtonLabel(String choice);

  /// No description provided for @librarySortChoice.
  ///
  /// In en, this message translates to:
  /// **'{key} · {direction}'**
  String librarySortChoice(String key, String direction);

  /// No description provided for @librarySortSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort songs'**
  String get librarySortSheetTitle;

  /// No description provided for @librarySortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get librarySortTitle;

  /// No description provided for @librarySortTitleHint.
  ///
  /// In en, this message translates to:
  /// **'The song name'**
  String get librarySortTitleHint;

  /// No description provided for @librarySortArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get librarySortArtist;

  /// No description provided for @librarySortArtistHint.
  ///
  /// In en, this message translates to:
  /// **'Songs with no artist go last'**
  String get librarySortArtistHint;

  /// No description provided for @librarySortAlbum.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get librarySortAlbum;

  /// No description provided for @librarySortAlbumHint.
  ///
  /// In en, this message translates to:
  /// **'Songs with no album go last'**
  String get librarySortAlbumHint;

  /// No description provided for @librarySortDateAdded.
  ///
  /// In en, this message translates to:
  /// **'Date added'**
  String get librarySortDateAdded;

  /// No description provided for @librarySortDateAddedHint.
  ///
  /// In en, this message translates to:
  /// **'When the file came onto the phone'**
  String get librarySortDateAddedHint;

  /// No description provided for @librarySortYear.
  ///
  /// In en, this message translates to:
  /// **'Release year'**
  String get librarySortYear;

  /// No description provided for @librarySortYearHint.
  ///
  /// In en, this message translates to:
  /// **'{withYear} of {total, plural, =1{1 song has} other{{total} songs have}} a year in the tags. The rest go last.'**
  String librarySortYearHint(int withYear, int total);

  /// No description provided for @librarySortLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get librarySortLength;

  /// No description provided for @librarySortLengthHint.
  ///
  /// In en, this message translates to:
  /// **'How long each song is'**
  String get librarySortLengthHint;

  /// No description provided for @librarySortOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get librarySortOrder;

  /// No description provided for @librarySortAToZ.
  ///
  /// In en, this message translates to:
  /// **'A to Z'**
  String get librarySortAToZ;

  /// No description provided for @librarySortZToA.
  ///
  /// In en, this message translates to:
  /// **'Z to A'**
  String get librarySortZToA;

  /// No description provided for @librarySortOldestFirst.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get librarySortOldestFirst;

  /// No description provided for @librarySortNewestFirst.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get librarySortNewestFirst;

  /// No description provided for @librarySortShortestFirst.
  ///
  /// In en, this message translates to:
  /// **'Shortest first'**
  String get librarySortShortestFirst;

  /// No description provided for @librarySortLongestFirst.
  ///
  /// In en, this message translates to:
  /// **'Longest first'**
  String get librarySortLongestFirst;

  /// No description provided for @libraryDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get libraryDone;

  /// No description provided for @libraryNoYear.
  ///
  /// In en, this message translates to:
  /// **'No year'**
  String get libraryNoYear;

  /// No description provided for @libraryFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get libraryFilter;

  /// No description provided for @libraryFilterOn.
  ///
  /// In en, this message translates to:
  /// **'Filter, {count} on'**
  String libraryFilterOn(int count);

  /// No description provided for @libraryFilterRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove filter {name}'**
  String libraryFilterRemove(String name);

  /// No description provided for @libraryFilterClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get libraryFilterClearAll;

  /// No description provided for @libraryFiltersCleared.
  ///
  /// In en, this message translates to:
  /// **'Filters cleared'**
  String get libraryFiltersCleared;

  /// No description provided for @libraryFilterEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No songs match these filters'**
  String get libraryFilterEmptyTitle;

  /// No description provided for @libraryFilterEmptyText.
  ///
  /// In en, this message translates to:
  /// **'Remove a filter above, or clear them all.'**
  String get libraryFilterEmptyText;

  /// No description provided for @libraryFilterClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get libraryFilterClearFilters;

  /// No description provided for @libraryFilterSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter songs'**
  String get libraryFilterSheetTitle;

  /// No description provided for @libraryFilterSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'In a group, songs can match any of your picks. Across groups, they must match all of them.'**
  String get libraryFilterSheetSubtitle;

  /// No description provided for @libraryFilterAnalysingNote.
  ///
  /// In en, this message translates to:
  /// **'Only the songs analysed so far have a style, mood, tempo and other tags. The rest join when analysis finishes.'**
  String get libraryFilterAnalysingNote;

  /// No description provided for @libraryFilterName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get libraryFilterName;

  /// No description provided for @libraryFilterNameHint.
  ///
  /// In en, this message translates to:
  /// **'Title or artist'**
  String get libraryFilterNameHint;

  /// What a screen reader calls the Name box in Filter songs.
  ///
  /// In en, this message translates to:
  /// **'Title or artist contains'**
  String get libraryFilterNameLabel;

  /// The typed name as a filter chip above the songs.
  ///
  /// In en, this message translates to:
  /// **'“{name}”'**
  String libraryFilterNameChip(String name);

  /// No description provided for @libraryFilterAnyTime.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get libraryFilterAnyTime;

  /// No description provided for @libraryFilterThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get libraryFilterThisYear;

  /// No description provided for @libraryFilterLastYear.
  ///
  /// In en, this message translates to:
  /// **'Last year'**
  String get libraryFilterLastYear;

  /// No description provided for @libraryFilterYearAndOlder.
  ///
  /// In en, this message translates to:
  /// **'{year} and older'**
  String libraryFilterYearAndOlder(String year);

  /// No description provided for @libraryFilterAddedThisYear.
  ///
  /// In en, this message translates to:
  /// **'Added this year'**
  String get libraryFilterAddedThisYear;

  /// No description provided for @libraryFilterAddedLastYear.
  ///
  /// In en, this message translates to:
  /// **'Added last year'**
  String get libraryFilterAddedLastYear;

  /// No description provided for @libraryFilterAddedYear.
  ///
  /// In en, this message translates to:
  /// **'Added {year}'**
  String libraryFilterAddedYear(String year);

  /// No description provided for @libraryFilterAddedYearAndOlder.
  ///
  /// In en, this message translates to:
  /// **'Added {year} and older'**
  String libraryFilterAddedYearAndOlder(String year);

  /// No description provided for @libraryFilterRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get libraryFilterRating;

  /// Screen reader label of the five stars in Filter songs.
  ///
  /// In en, this message translates to:
  /// **'Rating, at least'**
  String get libraryFilterRatingGroup;

  /// Under the stars in Filter songs: no stars picked, and the button that clears them.
  ///
  /// In en, this message translates to:
  /// **'Any rating'**
  String get libraryFilterRatingAny;

  /// Filter songs: at least this many stars (1 to 4). Also the chip of the active filter.
  ///
  /// In en, this message translates to:
  /// **'{stars, plural, =1{1 star or more} other{{stars} stars or more}}'**
  String libraryFilterStars(int stars);

  /// Filter songs: five stars picked. There is no more than five, so no 'or more'.
  ///
  /// In en, this message translates to:
  /// **'5 stars'**
  String get libraryFilterFiveStars;

  /// After the bold '4 stars or more' under the stars in Filter songs.
  ///
  /// In en, this message translates to:
  /// **' · {count, plural, =0{no songs} =1{1 song} other{{count} songs}}'**
  String libraryFilterRatingCount(int count);

  /// Filter songs: shown instead of the stars when no song in the list has a rating.
  ///
  /// In en, this message translates to:
  /// **'No rated songs here yet. Give a song stars in Song info.'**
  String get libraryFilterRatingNone;

  /// No description provided for @libraryFilterStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get libraryFilterStyle;

  /// No description provided for @libraryFilterFindStyle.
  ///
  /// In en, this message translates to:
  /// **'Find a style'**
  String get libraryFilterFindStyle;

  /// No description provided for @libraryFilterStyleNote.
  ///
  /// In en, this message translates to:
  /// **'Showing the {shown} biggest of {total} styles. Type to find the rest.'**
  String libraryFilterStyleNote(int shown, int total);

  /// No description provided for @libraryFilterKeepTyping.
  ///
  /// In en, this message translates to:
  /// **'Keep typing to see more.'**
  String get libraryFilterKeepTyping;

  /// No description provided for @libraryFilterNoStyle.
  ///
  /// In en, this message translates to:
  /// **'No style has “{query}” in its name.'**
  String libraryFilterNoStyle(String query);

  /// No description provided for @libraryFilterLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language sung'**
  String get libraryFilterLanguage;

  /// No description provided for @libraryFilterVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get libraryFilterVoice;

  /// No description provided for @libraryFilterVocals.
  ///
  /// In en, this message translates to:
  /// **'Vocals'**
  String get libraryFilterVocals;

  /// No description provided for @libraryFilterInstrumental.
  ///
  /// In en, this message translates to:
  /// **'Instrumental'**
  String get libraryFilterInstrumental;

  /// One of the six moods. A song can have several.
  ///
  /// In en, this message translates to:
  /// **'{mood, select, relaxed{Relaxed} happy{Happy} sad{Sad} aggressive{Aggressive} party{Party} other{Acoustic}}'**
  String moodName(String mood);

  /// A mood inside a smart playlist rule: Mood is relaxed or party.
  ///
  /// In en, this message translates to:
  /// **'{mood, select, relaxed{relaxed} happy{happy} sad{sad} aggressive{aggressive} party{party} other{acoustic}}'**
  String moodNameLower(String mood);

  /// No description provided for @libraryFilterMood.
  ///
  /// In en, this message translates to:
  /// **'Mood'**
  String get libraryFilterMood;

  /// No description provided for @libraryFilterTempo.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get libraryFilterTempo;

  /// No description provided for @libraryTempoAny.
  ///
  /// In en, this message translates to:
  /// **'Any tempo'**
  String get libraryTempoAny;

  /// No description provided for @libraryTempoUnder.
  ///
  /// In en, this message translates to:
  /// **'Under {bpm} BPM'**
  String libraryTempoUnder(int bpm);

  /// No description provided for @libraryTempoAndUp.
  ///
  /// In en, this message translates to:
  /// **'{bpm} BPM and up'**
  String libraryTempoAndUp(int bpm);

  /// No description provided for @libraryTempoRange.
  ///
  /// In en, this message translates to:
  /// **'{low}–{high} BPM'**
  String libraryTempoRange(int low, int high);

  /// No description provided for @libraryTempoBpm.
  ///
  /// In en, this message translates to:
  /// **'{bpm} BPM'**
  String libraryTempoBpm(int bpm);

  /// No description provided for @libraryTempoSlow.
  ///
  /// In en, this message translates to:
  /// **'Slow'**
  String get libraryTempoSlow;

  /// No description provided for @libraryTempoMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get libraryTempoMedium;

  /// No description provided for @libraryTempoFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get libraryTempoFast;

  /// No description provided for @libraryTempoPresetUnder.
  ///
  /// In en, this message translates to:
  /// **'under {bpm}'**
  String libraryTempoPresetUnder(int bpm);

  /// No description provided for @libraryTempoPresetRange.
  ///
  /// In en, this message translates to:
  /// **'{low}–{high}'**
  String libraryTempoPresetRange(int low, int high);

  /// No description provided for @libraryTempoPresetAndUp.
  ///
  /// In en, this message translates to:
  /// **'{bpm} and up'**
  String libraryTempoPresetAndUp(int bpm);

  /// No description provided for @libraryFilterShowAll.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show the song} other{Show all {count} songs}}'**
  String libraryFilterShowAll(int count);

  /// No description provided for @libraryFilterShow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 song} other{Show {count} songs}}'**
  String libraryFilterShow(int count);

  /// No description provided for @libraryFilterNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No songs match'**
  String get libraryFilterNoMatch;

  /// No description provided for @libraryFolderSummary.
  ///
  /// In en, this message translates to:
  /// **'{folders, plural, =1{1 folder} other{{folders} folders}} · {songs, plural, =1{1 song} other{{songs} songs}}'**
  String libraryFolderSummary(int folders, int songs);

  /// No description provided for @libraryMusicRoot.
  ///
  /// In en, this message translates to:
  /// **'(Music root)'**
  String get libraryMusicRoot;

  /// No description provided for @libraryPlayNext.
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get libraryPlayNext;

  /// No description provided for @libraryAddToEndOfQueue.
  ///
  /// In en, this message translates to:
  /// **'Add to end of queue'**
  String get libraryAddToEndOfQueue;

  /// No description provided for @libraryAddToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist…'**
  String get libraryAddToPlaylist;

  /// No description provided for @libraryGoToAlbum.
  ///
  /// In en, this message translates to:
  /// **'Go to album'**
  String get libraryGoToAlbum;

  /// No description provided for @libraryGoToArtist.
  ///
  /// In en, this message translates to:
  /// **'Go to artist'**
  String get libraryGoToArtist;

  /// No description provided for @libraryLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your songs.'**
  String get libraryLoadError;

  /// No description provided for @libraryTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get libraryTryAgain;

  /// No description provided for @stylesAnalysingText.
  ///
  /// In en, this message translates to:
  /// **'Counts show the songs analysed so far. They grow as analysis goes on.'**
  String get stylesAnalysingText;

  /// Styles card while analysis waits for charging.
  ///
  /// In en, this message translates to:
  /// **'{done, plural, =0{Counts show the songs analysed so far.} other{{done} of {total} songs done. Counts show the songs analysed so far.}}'**
  String stylesAnalysisPausedText(int done, int total);

  /// No description provided for @stylesAnalysisNotRunningText.
  ///
  /// In en, this message translates to:
  /// **'Analysis is not running, so counts cover these songs only. Start it in Settings › AI features.'**
  String get stylesAnalysisNotRunningText;

  /// No description provided for @stylesSongsSoFar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song so far} other{{count} songs so far}}'**
  String stylesSongsSoFar(int count);

  /// No description provided for @stylesPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get stylesPinned;

  /// No description provided for @stylesPickLabels.
  ///
  /// In en, this message translates to:
  /// **'Pick labels'**
  String get stylesPickLabels;

  /// No description provided for @stylesNothingPinned.
  ///
  /// In en, this message translates to:
  /// **'Nothing pinned. Tap Pick labels to choose the styles you care about.'**
  String get stylesNothingPinned;

  /// Under a label name: its group (or 'Language sung') and its song count.
  ///
  /// In en, this message translates to:
  /// **'{group} · {songs}'**
  String stylesLabelMeta(String group, String songs);

  /// No description provided for @stylesLanguageSung.
  ///
  /// In en, this message translates to:
  /// **'Language sung'**
  String get stylesLanguageSung;

  /// No description provided for @stylesMoreStyles.
  ///
  /// In en, this message translates to:
  /// **'More styles'**
  String get stylesMoreStyles;

  /// No description provided for @stylesStyleCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 style} other{{count} styles}}'**
  String stylesStyleCount(int count);

  /// No description provided for @stylesShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} styles, by group'**
  String stylesShowAll(int count);

  /// No description provided for @stylesShowFewer.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get stylesShowFewer;

  /// No description provided for @stylesLanguagesSung.
  ///
  /// In en, this message translates to:
  /// **'Languages sung'**
  String get stylesLanguagesSung;

  /// No description provided for @stylesLanguageCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 language} other{{count} languages}}'**
  String stylesLanguageCount(int count);

  /// No description provided for @stylesHiddenByYou.
  ///
  /// In en, this message translates to:
  /// **'Hidden by you'**
  String get stylesHiddenByYou;

  /// No description provided for @stylesShowAgain.
  ///
  /// In en, this message translates to:
  /// **'Show again'**
  String get stylesShowAgain;

  /// No description provided for @stylesShowsAgain.
  ///
  /// In en, this message translates to:
  /// **'{label} shows on Styles again'**
  String stylesShowsAgain(String label);

  /// No description provided for @stylesBeforeTitle.
  ///
  /// In en, this message translates to:
  /// **'Styles show up after analysis'**
  String get stylesBeforeTitle;

  /// No description provided for @stylesBeforeText.
  ///
  /// In en, this message translates to:
  /// **'The app listens to each song once, on your phone, and sorts it into styles like J-pop or Ambient. It has not started yet: {total, plural, =1{0 of 1 song} other{0 of {total} songs}} so far.'**
  String stylesBeforeText(int total);

  /// In place of stylesBeforeText while the first songs are being analysed or wait for charging; the card above counts them.
  ///
  /// In en, this message translates to:
  /// **'The app listens to each song once, on your phone, and sorts it into styles like J-pop or Ambient. The first ones show here soon.'**
  String get stylesBeforeStartedText;

  /// No description provided for @stylesBeforeCheck.
  ///
  /// In en, this message translates to:
  /// **'Songs, albums, artists and folders work as normal.'**
  String get stylesBeforeCheck;

  /// No description provided for @stylesMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get stylesMoveUp;

  /// No description provided for @stylesMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get stylesMoveDown;

  /// No description provided for @stylesDragHandle.
  ///
  /// In en, this message translates to:
  /// **'Reorder {label}'**
  String stylesDragHandle(String label);

  /// No description provided for @stylesPickerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pinned labels show first on the Styles tab. Only labels your songs have are listed.'**
  String get stylesPickerSubtitle;

  /// No description provided for @stylesPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Type a style or language, like K-pop'**
  String get stylesPickerSearch;

  /// No description provided for @stylesPickerFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Search styles and languages'**
  String get stylesPickerFieldLabel;

  /// No description provided for @stylesPickerMostSongs.
  ///
  /// In en, this message translates to:
  /// **'Most songs'**
  String get stylesPickerMostSongs;

  /// No description provided for @stylesPickerLabelCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 label} other{{count} labels}}'**
  String stylesPickerLabelCount(int count);

  /// No description provided for @stylesPickerNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No songs with this label yet'**
  String get stylesPickerNoMatchTitle;

  /// No description provided for @stylesPickerNoMatchText.
  ///
  /// In en, this message translates to:
  /// **'Only styles and languages that your songs have are listed.'**
  String get stylesPickerNoMatchText;

  /// No description provided for @stylesPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get stylesPin;

  /// No description provided for @stylesPinToStyles.
  ///
  /// In en, this message translates to:
  /// **'Pin to Styles'**
  String get stylesPinToStyles;

  /// No description provided for @stylesUnpinFromStyles.
  ///
  /// In en, this message translates to:
  /// **'Unpin from Styles'**
  String get stylesUnpinFromStyles;

  /// No description provided for @stylesHideLabel.
  ///
  /// In en, this message translates to:
  /// **'Hide this label'**
  String get stylesHideLabel;

  /// No description provided for @stylesHidden.
  ///
  /// In en, this message translates to:
  /// **'{label} is hidden from Styles'**
  String stylesHidden(String label);

  /// No description provided for @stylesTip.
  ///
  /// In en, this message translates to:
  /// **'Wrong song here? Tap ⋮ next to it, then “Not {label}”.'**
  String stylesTip(String label);

  /// No description provided for @stylesNotLabel.
  ///
  /// In en, this message translates to:
  /// **'Not {label}'**
  String stylesNotLabel(String label);

  /// No description provided for @stylesRemovedFrom.
  ///
  /// In en, this message translates to:
  /// **'Removed from {label}'**
  String stylesRemovedFrom(String label);

  /// No description provided for @stylesRemovedByYou.
  ///
  /// In en, this message translates to:
  /// **'Removed by you'**
  String get stylesRemovedByYou;

  /// No description provided for @stylesYouSaidNot.
  ///
  /// In en, this message translates to:
  /// **'You said: not {label}'**
  String stylesYouSaidNot(String label);

  /// No description provided for @stylesPutBack.
  ///
  /// In en, this message translates to:
  /// **'Put back'**
  String get stylesPutBack;

  /// No description provided for @stylesPutBackIn.
  ///
  /// In en, this message translates to:
  /// **'Put back in {label}'**
  String stylesPutBackIn(String label);

  /// No description provided for @stylesChangesStay.
  ///
  /// In en, this message translates to:
  /// **'Your changes stay. A new analysis never undoes them.'**
  String get stylesChangesStay;

  /// No description provided for @stylesNotStartedTitle.
  ///
  /// In en, this message translates to:
  /// **'Analysing…'**
  String get stylesNotStartedTitle;

  /// No description provided for @stylesNotStartedText.
  ///
  /// In en, this message translates to:
  /// **'Songs show here once the app has listened to them.'**
  String get stylesNotStartedText;

  /// No description provided for @stylesEmptyText.
  ///
  /// In en, this message translates to:
  /// **'You took them all out. Put any back below.'**
  String get stylesEmptyText;

  /// No description provided for @stylesSortTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort styles'**
  String get stylesSortTitle;

  /// No description provided for @stylesSortSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For More styles on the Styles tab'**
  String get stylesSortSubtitle;

  /// No description provided for @stylesSortMost.
  ///
  /// In en, this message translates to:
  /// **'Most songs'**
  String get stylesSortMost;

  /// No description provided for @stylesSortMostHint.
  ///
  /// In en, this message translates to:
  /// **'Biggest styles first'**
  String get stylesSortMostHint;

  /// No description provided for @stylesSortFewest.
  ///
  /// In en, this message translates to:
  /// **'Fewest songs'**
  String get stylesSortFewest;

  /// No description provided for @stylesSortFewestHint.
  ///
  /// In en, this message translates to:
  /// **'Smallest styles first'**
  String get stylesSortFewestHint;

  /// No description provided for @stylesSortAToZ.
  ///
  /// In en, this message translates to:
  /// **'A to Z'**
  String get stylesSortAToZ;

  /// No description provided for @stylesSortAToZHint.
  ///
  /// In en, this message translates to:
  /// **'By name'**
  String get stylesSortAToZHint;

  /// No description provided for @stylesSortFamily.
  ///
  /// In en, this message translates to:
  /// **'By style family'**
  String get stylesSortFamily;

  /// No description provided for @stylesSortFamilyHint.
  ///
  /// In en, this message translates to:
  /// **'Grouped, like Pop or Classical'**
  String get stylesSortFamilyHint;

  /// No description provided for @stylesSortButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort styles: {order}. Change'**
  String stylesSortButtonLabel(String order);

  /// No description provided for @stylesShowAllPlain.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} styles'**
  String stylesShowAllPlain(int count);

  /// No description provided for @stylesHoldToHide.
  ///
  /// In en, this message translates to:
  /// **'Hold a language to hide it.'**
  String get stylesHoldToHide;

  /// No description provided for @stylesHidLanguage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Hid “{label}”.} =1{Hid “{label}”. Its 1 song stays.} other{Hid “{label}”. Its {count} songs stay.}}'**
  String stylesHidLanguage(String label, int count);

  /// No description provided for @stylesEmptyNow.
  ///
  /// In en, this message translates to:
  /// **'No songs here'**
  String get stylesEmptyNow;

  /// No description provided for @stylesEmptyYet.
  ///
  /// In en, this message translates to:
  /// **'No songs here yet'**
  String get stylesEmptyYet;

  /// No description provided for @mixesAllTitle.
  ///
  /// In en, this message translates to:
  /// **'All sound mixes'**
  String get mixesAllTitle;

  /// No description provided for @mixesInfo.
  ///
  /// In en, this message translates to:
  /// **'Your {count, plural, =1{1 song} other{{count} songs}}, grouped on your phone by how they sound. Each song is in one mix.'**
  String mixesInfo(int count);

  /// No description provided for @mixesOnHomeNow.
  ///
  /// In en, this message translates to:
  /// **'On Home now'**
  String get mixesOnHomeNow;

  /// No description provided for @mixesMore.
  ///
  /// In en, this message translates to:
  /// **'More mixes'**
  String get mixesMore;

  /// No description provided for @mixesHiddenFromHome.
  ///
  /// In en, this message translates to:
  /// **'Hidden from Home'**
  String get mixesHiddenFromHome;

  /// No description provided for @mixesShowOnHome.
  ///
  /// In en, this message translates to:
  /// **'Show on Home again'**
  String get mixesShowOnHome;

  /// No description provided for @mixesShowOnHomeLabel.
  ///
  /// In en, this message translates to:
  /// **'Show {title} on Home again'**
  String mixesShowOnHomeLabel(String title);

  /// No description provided for @mixesShowsOnHomeAgain.
  ///
  /// In en, this message translates to:
  /// **'“{title}” can show on Home again'**
  String mixesShowsOnHomeAgain(String title);

  /// No description provided for @mixesFootnote.
  ///
  /// In en, this message translates to:
  /// **'Home changes these with what you played last and the time of day. Calmer mixes come first late at night.'**
  String get mixesFootnote;

  /// No description provided for @mixesNamesTitle.
  ///
  /// In en, this message translates to:
  /// **'{names} & more'**
  String mixesNamesTitle(String names);

  /// No description provided for @mixesFullTitle.
  ///
  /// In en, this message translates to:
  /// **'{mood} · {names} & more'**
  String mixesFullTitle(String mood, String names);

  /// Title of a sound mix whose songs are all named in it (no '& more').
  ///
  /// In en, this message translates to:
  /// **'{mood} · {names}'**
  String mixesFullTitleAllNamed(String mood, String names);

  /// Start of a sound mix title when another mix has the same mood: the mood and the mix's most common style, e.g. 'Energetic K-pop'.
  ///
  /// In en, this message translates to:
  /// **'{mood} {style}'**
  String mixMoodWithStyle(String mood, String style);

  /// No description provided for @mixesGuessStyles.
  ///
  /// In en, this message translates to:
  /// **'Sounds like {styles}'**
  String mixesGuessStyles(String styles);

  /// No description provided for @mixesGuessLanguage.
  ///
  /// In en, this message translates to:
  /// **'Mostly {language}'**
  String mixesGuessLanguage(String language);

  /// No description provided for @mixesGuessStylesAndLanguage.
  ///
  /// In en, this message translates to:
  /// **'Sounds like {styles} · mostly {language}'**
  String mixesGuessStylesAndLanguage(String styles, String language);

  /// Under a sound mix page's title.
  ///
  /// In en, this message translates to:
  /// **'{songCount, plural, =1{1 song} other{{songCount} songs}} · {singingCount, plural, =0{no singing} other{{singingCount} with singing}} · picked by sound'**
  String mixesPageMeta(int songCount, int singingCount);

  /// No description provided for @mixesSoundsLike.
  ///
  /// In en, this message translates to:
  /// **'Sounds like'**
  String get mixesSoundsLike;

  /// No description provided for @mixesPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get mixesPlay;

  /// No description provided for @mixesPlayNext.
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get mixesPlayNext;

  /// No description provided for @mixesAddToEnd.
  ///
  /// In en, this message translates to:
  /// **'Add to end of queue'**
  String get mixesAddToEnd;

  /// No description provided for @mixesAddedToEnd.
  ///
  /// In en, this message translates to:
  /// **'Added to the end of the queue'**
  String get mixesAddedToEnd;

  /// No description provided for @mixesSongIsPlaying.
  ///
  /// In en, this message translates to:
  /// **'This song is playing now'**
  String get mixesSongIsPlaying;

  /// No description provided for @mixesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No sound mixes yet'**
  String get mixesEmptyTitle;

  /// No description provided for @mixesEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Sound mixes show here once your songs are analysed.'**
  String get mixesEmptyMessage;

  /// No description provided for @mixesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the sound mixes'**
  String get mixesLoadError;

  /// No description provided for @mixesTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get mixesTryAgain;

  /// Bar title of one sound mix's page while it loads or fails to load.
  ///
  /// In en, this message translates to:
  /// **'Sound mix'**
  String get mixesOneTitle;

  /// No description provided for @libraryScanFindingSongs.
  ///
  /// In en, this message translates to:
  /// **'Looking for songs…'**
  String get libraryScanFindingSongs;

  /// No description provided for @libraryScanSavingChanges.
  ///
  /// In en, this message translates to:
  /// **'Updating your library…'**
  String get libraryScanSavingChanges;

  /// No description provided for @libraryScanSongsFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No songs found} =1{1 song found} other{{count} songs found}}'**
  String libraryScanSongsFound(int count);

  /// Message at the end of a rescan.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new songs found} =1{1 new song added} other{{count} new songs added}}'**
  String libraryScanNewSongs(int count);

  /// After a rescan found nothing new; time is when it finished, in the phone's clock format.
  ///
  /// In en, this message translates to:
  /// **'No changes. {count, plural, =1{1 song} other{{count} songs}}. Checked at {time}.'**
  String libraryScanNoChanges(int count, String time);

  /// No description provided for @libraryScanChanged.
  ///
  /// In en, this message translates to:
  /// **'Library updated. {count, plural, =1{1 song} other{{count} songs}} now.'**
  String libraryScanChanged(int count);

  /// No description provided for @libraryScanFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check your music. Try again.'**
  String get libraryScanFailed;

  /// No description provided for @libraryScanAccessLostTitle.
  ///
  /// In en, this message translates to:
  /// **'Music access was turned off'**
  String get libraryScanAccessLostTitle;

  /// No description provided for @libraryScanAccessLostMessage.
  ///
  /// In en, this message translates to:
  /// **'Android turned it off, usually after a system update. Until it is back, the app can\'t play or find songs.'**
  String get libraryScanAccessLostMessage;

  /// No description provided for @libraryScanTurnBackOn.
  ///
  /// In en, this message translates to:
  /// **'Turn it back on'**
  String get libraryScanTurnBackOn;

  /// No description provided for @libraryScanTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get libraryScanTryAgain;

  /// No description provided for @libraryScanRescan.
  ///
  /// In en, this message translates to:
  /// **'Rescan library'**
  String get libraryScanRescan;

  /// No description provided for @libraryScanRescanToApply.
  ///
  /// In en, this message translates to:
  /// **'Rescan with these folders'**
  String get libraryScanRescanToApply;

  /// A folder checklist row for the songs in a top folder itself, not in its subfolders.
  ///
  /// In en, this message translates to:
  /// **'Songs directly in {folder}'**
  String libraryScanFolderRoot(String folder);

  /// Between folder names in a folder path, e.g. Anime › Openings.
  ///
  /// In en, this message translates to:
  /// **' › '**
  String get libraryScanFolderSeparator;

  /// No description provided for @libraryScanFolderSongs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String libraryScanFolderSongs(int count);

  /// No description provided for @libraryScanFolderSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} · skipped'**
  String libraryScanFolderSkipped(int count);

  /// No description provided for @libraryScanShowAllFolders.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} folders'**
  String libraryScanShowAllFolders(int count);

  /// No description provided for @libraryScanFoldersHeader.
  ///
  /// In en, this message translates to:
  /// **'Folders · {count}'**
  String libraryScanFoldersHeader(int count);

  /// No description provided for @libraryScanNoFoldersTitle.
  ///
  /// In en, this message translates to:
  /// **'No music found'**
  String get libraryScanNoFoldersTitle;

  /// No description provided for @libraryScanNoFoldersMessage.
  ///
  /// In en, this message translates to:
  /// **'There are no songs on this phone yet. Copy music into the Music or Download folder, then try again.'**
  String get libraryScanNoFoldersMessage;

  /// No description provided for @libraryScanFoldersFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t list your folders.'**
  String get libraryScanFoldersFailed;

  /// No description provided for @libraryScanFoldersPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Music folders'**
  String get libraryScanFoldersPageTitle;

  /// Under the big number on the Music folders page.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{song in your library} other{songs in your library}}'**
  String libraryScanSummaryLabel(int count);

  /// No description provided for @libraryScanSummaryAll.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{From 1 folder.} other{From all {count} folders. Untick a folder to leave its songs out.}}'**
  String libraryScanSummaryAll(int count);

  /// No description provided for @libraryScanSummarySkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped: {folderCount, plural, =1{1 folder} other{{folderCount} folders}} with {songCount, plural, =1{1 song} other{{songCount} songs}}. {folderCount, plural, =1{Its songs stay} other{Their songs stay}} out of the app, but are not deleted.'**
  String libraryScanSummarySkipped(int folderCount, int songCount);

  /// No description provided for @libraryScanTickAll.
  ///
  /// In en, this message translates to:
  /// **'Tick all folders'**
  String get libraryScanTickAll;

  /// No description provided for @libraryScanNoFolderTicked.
  ///
  /// In en, this message translates to:
  /// **'Tick at least one folder.'**
  String get libraryScanNoFolderTicked;

  /// Music folders: bar at the bottom while ticked folders are not rescanned yet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} after a rescan with these folders.'**
  String libraryScanSongsAfterRescan(int count);

  /// Sheet on Back from Music folders when the ticks were not rescanned yet.
  ///
  /// In en, this message translates to:
  /// **'Rescan with these folders?'**
  String get libraryScanLeaveTitle;

  /// Subtitle of the Rescan with these folders? sheet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} after the rescan. Discard keeps your library as it is.'**
  String libraryScanLeaveMessage(int count);

  /// Button: save the ticked folders, rescan and leave Music folders.
  ///
  /// In en, this message translates to:
  /// **'Rescan'**
  String get libraryScanLeaveRescan;

  /// Button: forget the ticks and leave Music folders.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get libraryScanLeaveDiscard;

  /// Settings › Music folders: group label above Music, Download and the folders the user added.
  ///
  /// In en, this message translates to:
  /// **'Places to look for music'**
  String get musicPlacesHeader;

  /// Subtitle of the Music and Download rows.
  ///
  /// In en, this message translates to:
  /// **'Internal storage · {count, plural, =1{1 song} other{{count} songs}}'**
  String musicPlacesInternalSongs(int count);

  /// Subtitle of the Music or Download row when it holds no songs.
  ///
  /// In en, this message translates to:
  /// **'Internal storage · no songs found'**
  String get musicPlacesInternalNone;

  /// Subtitle of an added folder that holds no songs.
  ///
  /// In en, this message translates to:
  /// **'No songs found yet'**
  String get musicPlacesNoneYet;

  /// Screen-reader label of the × on a folder.
  ///
  /// In en, this message translates to:
  /// **'Stop looking in {name}'**
  String musicPlacesStop(String name);

  /// Row that opens Android's folder picker (Settings › Music folders).
  ///
  /// In en, this message translates to:
  /// **'Add a folder'**
  String get musicPlacesAdd;

  /// Small line under the dashed Add a folder action (Settings › Music folders and the first start).
  ///
  /// In en, this message translates to:
  /// **'Like a folder on an SD card'**
  String get musicPlacesAddHint;

  /// Button of the sheet that Add a folder shows while Music or Download is off the list: adds the removed Music or Download folder again (Settings › Music folders).
  ///
  /// In en, this message translates to:
  /// **'Add {name} back'**
  String musicPlacesAddBack(String name);

  /// Message after Add Music back or Add Download back in the Add a folder sheet, or after Music was picked in the folder picker while it was off the list.
  ///
  /// In en, this message translates to:
  /// **'Looking in {name} again.'**
  String musicPlacesBackSnack(String name);

  /// Screen reader, when the Undo card after the × on a place shows.
  ///
  /// In en, this message translates to:
  /// **'Stopped looking in {name}. Undo button available.'**
  String musicPlacesStoppedAnnounce(String name);

  /// Screen-reader label of Undo on the card after the × on a place.
  ///
  /// In en, this message translates to:
  /// **'Undo: look in {name} again'**
  String musicPlacesUndoLabel(String name);

  /// The small sheet that Add a folder shows first while Download is off the list of places.
  ///
  /// In en, this message translates to:
  /// **'Download is off the list, and Android’s folder picker can’t choose it. Add it back here, or choose another folder.'**
  String get musicPlacesDownloadOff;

  /// The small sheet that Add a folder shows first while Music is off the list of places.
  ///
  /// In en, this message translates to:
  /// **'Music is off the list. Add it back here, or choose another folder.'**
  String get musicPlacesMusicOffLine;

  /// The small sheet that Add a folder shows first while Music and Download are both off the list.
  ///
  /// In en, this message translates to:
  /// **'Music and Download are off the list, and Android’s folder picker can’t choose Download. Add them back here, or choose another folder.'**
  String get musicPlacesBothOff;

  /// Button of that sheet: closes it and opens Android's folder picker.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder'**
  String get musicPlacesChooseFolder;

  /// Line of the summary card in Settings › Music folders while Music is off the list of places.
  ///
  /// In en, this message translates to:
  /// **'The app doesn’t look in Music now, so its songs are out. They are not deleted.'**
  String get musicPlacesMusicOff;

  /// Home and Settings › Music folders with no songs, after a folder was added to the places, or Music or Download removed.
  ///
  /// In en, this message translates to:
  /// **'The app found no songs in the places where it looks. Add the folder where your music is.'**
  String get musicPlacesNoSongs;

  /// Snackbar after a folder was added in Settings.
  ///
  /// In en, this message translates to:
  /// **'Now also looking in {name}. {count, plural, =0{No new songs found.} =1{1 song found.} other{{count} songs found.}}'**
  String musicPlacesAddedSnack(String name, int count);

  /// Snackbar after a folder was added on the first-start folders step.
  ///
  /// In en, this message translates to:
  /// **'Now also looking in {name}. {count, plural, =0{No songs found there.} =1{1 song found there.} other{{count} songs found there.}}'**
  String musicPlacesAddedSnackFirstStart(String name, int count);

  /// Snackbar after the × on a folder; has Undo.
  ///
  /// In en, this message translates to:
  /// **'Stopped looking in {name}'**
  String musicPlacesStoppedSnack(String name);

  /// Snackbar when the picked folder is already a place or inside one. Its button is Pick again.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{The app already looks in {name}, but found no songs there.} =1{The app already looks in {name} and found 1 song there.} other{The app already looks in {name} and found {count} songs there.}}'**
  String musicPlacesAlready(String name, int count);

  /// Snackbar when the picked folder has no path (a cloud drive or a whole storage volume).
  ///
  /// In en, this message translates to:
  /// **'That folder can’t be used. Pick a folder on phone storage or an SD card.'**
  String get musicPlacesNotSupported;

  /// Button of the message after a folder that can’t be added: opens the folder picker again.
  ///
  /// In en, this message translates to:
  /// **'Pick again'**
  String get musicPlacesPickAgain;

  /// First-start folders step: group label above the folders the user added.
  ///
  /// In en, this message translates to:
  /// **'Other places'**
  String get musicPlacesOtherHeader;

  /// First-start folders step: row that opens Android's folder picker.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get musicPlacesOtherAdd;

  /// No description provided for @onboardingStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {count}'**
  String onboardingStepOf(int step, int count);

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your music, on your phone'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow music access'**
  String get onboardingPermissionTitle;

  /// No description provided for @onboardingAllowAccess.
  ///
  /// In en, this message translates to:
  /// **'Allow access'**
  String get onboardingAllowAccess;

  /// No description provided for @onboardingDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Music access is off'**
  String get onboardingDeniedTitle;

  /// No description provided for @onboardingOpenAppSettings.
  ///
  /// In en, this message translates to:
  /// **'Open app settings'**
  String get onboardingOpenAppSettings;

  /// No description provided for @onboardingTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get onboardingTryAgain;

  /// No description provided for @onboardingFoldersTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick music folders'**
  String get onboardingFoldersTitle;

  /// No description provided for @onboardingContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingContinue;

  /// No description provided for @onboardingAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'Song analysis'**
  String get onboardingAnalysisTitle;

  /// No description provided for @onboardingAnalysisQuestion.
  ///
  /// In en, this message translates to:
  /// **'When should it run?'**
  String get onboardingAnalysisQuestion;

  /// No description provided for @onboardingAnalysisStartNow.
  ///
  /// In en, this message translates to:
  /// **'Start now'**
  String get onboardingAnalysisStartNow;

  /// No description provided for @onboardingAnalysisStartNowHint.
  ///
  /// In en, this message translates to:
  /// **'Runs in the background. Fastest while charging.'**
  String get onboardingAnalysisStartNowHint;

  /// No description provided for @onboardingAnalysisWhileCharging.
  ///
  /// In en, this message translates to:
  /// **'Only while charging'**
  String get onboardingAnalysisWhileCharging;

  /// No description provided for @onboardingAnalysisWhileChargingHint.
  ///
  /// In en, this message translates to:
  /// **'Saves battery, but takes longer.'**
  String get onboardingAnalysisWhileChargingHint;

  /// No description provided for @onboardingAnalysisNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get onboardingAnalysisNotNow;

  /// No description provided for @onboardingAnalysisNotNowHint.
  ///
  /// In en, this message translates to:
  /// **'You can start it later in Settings › AI features.'**
  String get onboardingAnalysisNotNowHint;

  /// Under the analysis choices when analysis is on (Start now / Only while charging): why the notification prompt comes next.
  ///
  /// In en, this message translates to:
  /// **'After Done, Android asks if the app may send you notifications: analysis shows its progress there.'**
  String get onboardingAnalysisNotificationsNote;

  /// No description provided for @onboardingDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get onboardingDone;

  /// No description provided for @settingsGroupLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get settingsGroupLibrary;

  /// No description provided for @settingsMusicFolders.
  ///
  /// In en, this message translates to:
  /// **'Music folders'**
  String get settingsMusicFolders;

  /// No description provided for @settingsMusicFoldersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose which folders to scan'**
  String get settingsMusicFoldersSubtitle;

  /// No description provided for @settingsRescan.
  ///
  /// In en, this message translates to:
  /// **'Rescan library'**
  String get settingsRescan;

  /// No description provided for @settingsRescanRunning.
  ///
  /// In en, this message translates to:
  /// **'Checking your music…'**
  String get settingsRescanRunning;

  /// No description provided for @settingsRescanAccessLost.
  ///
  /// In en, this message translates to:
  /// **'Music access is off. Tap to turn it back on.'**
  String get settingsRescanAccessLost;

  /// No description provided for @settingsRescanFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check your music. Tap to try again.'**
  String get settingsRescanFailed;

  /// Settings › Library switch row (Android 12+). On needs Android's Media management special access; switching it on without that opens Android's page.
  ///
  /// In en, this message translates to:
  /// **'Delete without asking'**
  String get settingsDeleteWithoutAsking;

  /// Subtitle while Media management is off. Android names the page 'Media management apps' (Pixel); Samsung calls it 'Manage media'.
  ///
  /// In en, this message translates to:
  /// **'Off. Android asks before each delete and each Undo. Allow this app in Media management (Samsung: Manage media).'**
  String get settingsDeleteWithoutAskingOffSubtitle;

  /// Subtitle while Media management is on but the user switched Delete without asking off in Suzu.
  ///
  /// In en, this message translates to:
  /// **'Off. Suzu asks before each delete.'**
  String get settingsDeleteWithoutAskingSuzuAsksSubtitle;

  /// Subtitle while it is on (Media management is on too).
  ///
  /// In en, this message translates to:
  /// **'Songs go to the phone’s trash without a pop-up. Undo still brings them back.'**
  String get settingsDeleteWithoutAskingOnSubtitle;

  /// Snackbar when the phone has no settings page to open.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the settings. Open the Settings app and search for Media management or Manage media.'**
  String get settingsDeleteWithoutAskingOpenFailed;

  /// Snackbar after the user comes back from Android's Media management page having turned the access on.
  ///
  /// In en, this message translates to:
  /// **'Delete without asking is on. Deleted songs still go to the phone’s trash.'**
  String get settingsDeleteWithoutAskingTurnedOn;

  /// No description provided for @settingsGroupAi.
  ///
  /// In en, this message translates to:
  /// **'AI features'**
  String get settingsGroupAi;

  /// No description provided for @settingsAiSwitch.
  ///
  /// In en, this message translates to:
  /// **'Song analysis and suggestions'**
  String get settingsAiSwitch;

  /// No description provided for @settingsAiOnSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tags, suggestions and sound mixes are shown.'**
  String get settingsAiOnSubtitle;

  /// No description provided for @settingsAiOffSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Off. Tags, suggestions and sound mixes are hidden.'**
  String get settingsAiOffSubtitle;

  /// Last line under the AI switch in Settings, on and off, while songs are left to analyse.
  ///
  /// In en, this message translates to:
  /// **'Analysis happens on your phone. Nothing is sent out.'**
  String get settingsAiOnPhone;

  /// No description provided for @settingsAiOffSnack.
  ///
  /// In en, this message translates to:
  /// **'AI features off. Tags, suggestions and sound mixes are hidden.'**
  String get settingsAiOffSnack;

  /// No description provided for @settingsAiOnSnack.
  ///
  /// In en, this message translates to:
  /// **'AI features on'**
  String get settingsAiOnSnack;

  /// No description provided for @settingsGroupLook.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get settingsGroupLook;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeCandy.
  ///
  /// In en, this message translates to:
  /// **'Candy'**
  String get settingsThemeCandy;

  /// No description provided for @settingsThemeSky.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get settingsThemeSky;

  /// No description provided for @settingsThemeCloud.
  ///
  /// In en, this message translates to:
  /// **'Cloud'**
  String get settingsThemeCloud;

  /// No description provided for @settingsThemeFox.
  ///
  /// In en, this message translates to:
  /// **'Fox'**
  String get settingsThemeFox;

  /// No description provided for @settingsColoursFollowSong.
  ///
  /// In en, this message translates to:
  /// **'Colours follow the song'**
  String get settingsColoursFollowSong;

  /// No description provided for @settingsColoursFollowSongNote.
  ///
  /// In en, this message translates to:
  /// **'The background and buttons take their colours from the cover of the song playing.'**
  String get settingsColoursFollowSongNote;

  /// No description provided for @settingsColoursFollowSongNotePastel.
  ///
  /// In en, this message translates to:
  /// **'Buttons and Now playing take their colours from the cover of the song playing.'**
  String get settingsColoursFollowSongNotePastel;

  /// No description provided for @settingsColoursFollowSongNoteOff.
  ///
  /// In en, this message translates to:
  /// **'Off. The colours stay the same for every song.'**
  String get settingsColoursFollowSongNoteOff;

  /// A page with one card for each feature, and its row in Settings, About.
  ///
  /// In en, this message translates to:
  /// **'All features'**
  String get allFeaturesTitle;

  /// No description provided for @allFeaturesRowSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What Suzu can do'**
  String get allFeaturesRowSubtitle;

  /// No description provided for @allFeaturesIntro.
  ///
  /// In en, this message translates to:
  /// **'What Suzu can do, in {count} features.'**
  String allFeaturesIntro(int count);

  /// No description provided for @featureGroupUnderstands.
  ///
  /// In en, this message translates to:
  /// **'It understands your music'**
  String get featureGroupUnderstands;

  /// No description provided for @featureGroupSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get featureGroupSound;

  /// No description provided for @featureGroupPlayAlong.
  ///
  /// In en, this message translates to:
  /// **'Play along'**
  String get featureGroupPlayAlong;

  /// No description provided for @featureGroupLibrary.
  ///
  /// In en, this message translates to:
  /// **'Your library'**
  String get featureGroupLibrary;

  /// No description provided for @featureGroupPhone.
  ///
  /// In en, this message translates to:
  /// **'Around your phone'**
  String get featureGroupPhone;

  /// No description provided for @featureSongAnalysisName.
  ///
  /// In en, this message translates to:
  /// **'Song analysis'**
  String get featureSongAnalysisName;

  /// No description provided for @featureSongAnalysisLine.
  ///
  /// In en, this message translates to:
  /// **'On-phone AI tags each song’s style, mood, tempo, key and language.'**
  String get featureSongAnalysisLine;

  /// No description provided for @featureSearchName.
  ///
  /// In en, this message translates to:
  /// **'Search by feeling'**
  String get featureSearchName;

  /// No description provided for @featureSearchLine.
  ///
  /// In en, this message translates to:
  /// **'Search by mood, style, language, voice and instrument.'**
  String get featureSearchLine;

  /// No description provided for @featureSmartPlaylistsName.
  ///
  /// In en, this message translates to:
  /// **'Smart playlists'**
  String get featureSmartPlaylistsName;

  /// No description provided for @featureSmartPlaylistsLine.
  ///
  /// In en, this message translates to:
  /// **'Set rules once; songs that fit join by themselves.'**
  String get featureSmartPlaylistsLine;

  /// No description provided for @featureSoundMixesName.
  ///
  /// In en, this message translates to:
  /// **'Sound mixes'**
  String get featureSoundMixesName;

  /// No description provided for @featureSoundMixesLine.
  ///
  /// In en, this message translates to:
  /// **'Home groups your library into mixes of songs that sound alike.'**
  String get featureSoundMixesLine;

  /// No description provided for @featureMusicMapName.
  ///
  /// In en, this message translates to:
  /// **'Music map'**
  String get featureMusicMapName;

  /// No description provided for @featureMusicMapLine.
  ///
  /// In en, this message translates to:
  /// **'Your music as a little town, with a neighbourhood for each kind of music.'**
  String get featureMusicMapLine;

  /// No description provided for @featureMoreLikeThisName.
  ///
  /// In en, this message translates to:
  /// **'More like this'**
  String get featureMoreLikeThisName;

  /// No description provided for @featureMoreLikeThisLine.
  ///
  /// In en, this message translates to:
  /// **'Songs in your library that sound close to the one playing.'**
  String get featureMoreLikeThisLine;

  /// No description provided for @featureShuffleSimilarityName.
  ///
  /// In en, this message translates to:
  /// **'Shuffle by similarity'**
  String get featureShuffleSimilarityName;

  /// No description provided for @featureShuffleSimilarityLine.
  ///
  /// In en, this message translates to:
  /// **'Each next song sounds like the one before.'**
  String get featureShuffleSimilarityLine;

  /// No description provided for @featureEqualizerName.
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get featureEqualizerName;

  /// No description provided for @featureEqualizerLine.
  ///
  /// In en, this message translates to:
  /// **'Simple or Advanced, with 8,850 headphone corrections on board.'**
  String get featureEqualizerLine;

  /// No description provided for @featureLoudnessName.
  ///
  /// In en, this message translates to:
  /// **'Loudness levelling'**
  String get featureLoudnessName;

  /// No description provided for @featureLoudnessLine.
  ///
  /// In en, this message translates to:
  /// **'Every song plays at a similar volume: Quiet, Normal or Loud.'**
  String get featureLoudnessLine;

  /// No description provided for @featureEffectsName.
  ///
  /// In en, this message translates to:
  /// **'EQ & FX'**
  String get featureEffectsName;

  /// No description provided for @featureEffectsLine.
  ///
  /// In en, this message translates to:
  /// **'Eleven effects and ready-made sounds. Save your own sounds.'**
  String get featureEffectsLine;

  /// Page All features: the line of 'Save as a song file' (songFileTitle).
  ///
  /// In en, this message translates to:
  /// **'A new file with your effects, speed and pitch. The original stays.'**
  String get featureSongFileLine;

  /// No description provided for @featureSpeedPitchName.
  ///
  /// In en, this message translates to:
  /// **'Speed and pitch'**
  String get featureSpeedPitchName;

  /// No description provided for @featureSpeedPitchLine.
  ///
  /// In en, this message translates to:
  /// **'From half to double speed, and six semitones up or down.'**
  String get featureSpeedPitchLine;

  /// No description provided for @featureChordsName.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get featureChordsName;

  /// No description provided for @featureChordsLine.
  ///
  /// In en, this message translates to:
  /// **'The chords as the song plays, for guitar, piano, bass and ukulele.'**
  String get featureChordsLine;

  /// No description provided for @featureProgressionsName.
  ///
  /// In en, this message translates to:
  /// **'Chord progressions'**
  String get featureProgressionsName;

  /// Page All features: the line of featureProgressionsName. A tap plays the song from where the progression is.
  ///
  /// In en, this message translates to:
  /// **'The chords that repeat, by name. Jump to them, and see which songs share them.'**
  String get featureProgressionsLine;

  /// No description provided for @featureLyricsName.
  ///
  /// In en, this message translates to:
  /// **'Karaoke lyrics'**
  String get featureLyricsName;

  /// No description provided for @featureLyricsLine.
  ///
  /// In en, this message translates to:
  /// **'Lyrics follow the song line by line, or word by word.'**
  String get featureLyricsLine;

  /// No description provided for @featureTrimName.
  ///
  /// In en, this message translates to:
  /// **'Trim song'**
  String get featureTrimName;

  /// No description provided for @featureTrimLine.
  ///
  /// In en, this message translates to:
  /// **'Cut the quiet or the noise from the start or end of a song.'**
  String get featureTrimLine;

  /// No description provided for @featureEditTagsName.
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get featureEditTagsName;

  /// No description provided for @featureEditTagsLine.
  ///
  /// In en, this message translates to:
  /// **'Title, artist, album, cover, lyrics and more, with Undo.'**
  String get featureEditTagsLine;

  /// No description provided for @featureStatsName.
  ///
  /// In en, this message translates to:
  /// **'Your stats'**
  String get featureStatsName;

  /// No description provided for @featureStatsLine.
  ///
  /// In en, this message translates to:
  /// **'How long you listened, when, and to whom. Counted on your phone.'**
  String get featureStatsLine;

  /// No description provided for @featureFavouritesName.
  ///
  /// In en, this message translates to:
  /// **'Favourites and ratings'**
  String get featureFavouritesName;

  /// No description provided for @featureFavouritesLine.
  ///
  /// In en, this message translates to:
  /// **'A heart and 1 to 5 stars. Both work as playlist rules.'**
  String get featureFavouritesLine;

  /// No description provided for @featurePlaylistFilesName.
  ///
  /// In en, this message translates to:
  /// **'Import and export playlists'**
  String get featurePlaylistFilesName;

  /// No description provided for @featurePlaylistFilesLine.
  ///
  /// In en, this message translates to:
  /// **'M3U and M3U8 in; out alone or as a zip with the songs.'**
  String get featurePlaylistFilesLine;

  /// No description provided for @featureBackupName.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get featureBackupName;

  /// No description provided for @featureBackupLine.
  ///
  /// In en, this message translates to:
  /// **'Playlists, settings and song analysis, into a folder you choose.'**
  String get featureBackupLine;

  /// No description provided for @featureDeleteName.
  ///
  /// In en, this message translates to:
  /// **'Delete with Undo'**
  String get featureDeleteName;

  /// No description provided for @featureDeleteLine.
  ///
  /// In en, this message translates to:
  /// **'Deleted songs go to the phone’s trash first.'**
  String get featureDeleteLine;

  /// No description provided for @featureCarName.
  ///
  /// In en, this message translates to:
  /// **'Android Auto'**
  String get featureCarName;

  /// No description provided for @featureCarLine.
  ///
  /// In en, this message translates to:
  /// **'Your playlists, sound mixes, folders and artists in the car.'**
  String get featureCarLine;

  /// No description provided for @featureWidgetsName.
  ///
  /// In en, this message translates to:
  /// **'Widgets'**
  String get featureWidgetsName;

  /// No description provided for @featureWidgetsLine.
  ///
  /// In en, this message translates to:
  /// **'Two home-screen widgets: play and skip, and Like on the large one.'**
  String get featureWidgetsLine;

  /// No description provided for @featureSleepTimerName.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get featureSleepTimerName;

  /// No description provided for @featureSleepTimerLine.
  ///
  /// In en, this message translates to:
  /// **'Fades out after some minutes, or stops at the end of the song.'**
  String get featureSleepTimerLine;

  /// No description provided for @featureThemesName.
  ///
  /// In en, this message translates to:
  /// **'Themes'**
  String get featureThemesName;

  /// No description provided for @featureThemesLine.
  ///
  /// In en, this message translates to:
  /// **'Light, Dark, AMOLED black and four pastel themes.'**
  String get featureThemesLine;

  /// Page All features: the number of languages that the app itself has.
  ///
  /// In en, this message translates to:
  /// **'Eleven languages'**
  String get featureLanguagesName;

  /// Page All features: the line of featureLanguagesName.
  ///
  /// In en, this message translates to:
  /// **'Pick the app’s language in Settings.'**
  String get featureLanguagesLine;

  /// Screen reader: the name of the feature tour, which opens once after the first-start setup.
  ///
  /// In en, this message translates to:
  /// **'What Suzu can do'**
  String get featureTourLabel;

  /// No description provided for @featureTourSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get featureTourSkip;

  /// No description provided for @featureTourNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get featureTourNext;

  /// No description provided for @featureTourDone.
  ///
  /// In en, this message translates to:
  /// **'OK, let’s go'**
  String get featureTourDone;

  /// No description provided for @featureTourSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all features'**
  String get featureTourSeeAll;

  /// Screen reader: a dot at the top of the feature tour, a button to that page.
  ///
  /// In en, this message translates to:
  /// **'{number} of {count}: {title}'**
  String featureTourDot(int number, int count, String title);

  /// No description provided for @featureTourAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'Suzu understands your songs'**
  String get featureTourAnalysisTitle;

  /// No description provided for @featureTourAnalysisText.
  ///
  /// In en, this message translates to:
  /// **'On-phone AI listens to each song once and tags its style, mood, tempo, key and the language sung.'**
  String get featureTourAnalysisText;

  /// Feature tour: title of the page of the music map (featureMusicMapName).
  ///
  /// In en, this message translates to:
  /// **'Your music as a little town'**
  String get featureTourMapTitle;

  /// Feature tour: text of the page of the music map. Neighbourhood and walk are the words of the map itself.
  ///
  /// In en, this message translates to:
  /// **'Each neighbourhood is one of your styles. Visit one, or draw a walk and Suzu plays songs along the way.'**
  String get featureTourMapText;

  /// Feature tour: one short line under the picture of the music map, which shows a walk with the stops 1, 2 and 3.
  ///
  /// In en, this message translates to:
  /// **'Songs play in the order you walk'**
  String get featureTourMapCaption;

  /// No description provided for @featureTourSmartTitle.
  ///
  /// In en, this message translates to:
  /// **'Playlists that keep themselves up to date'**
  String get featureTourSmartTitle;

  /// No description provided for @featureTourSmartText.
  ///
  /// In en, this message translates to:
  /// **'Set rules once, such as a mood and a tempo. New songs that fit join by themselves.'**
  String get featureTourSmartText;

  /// No description provided for @featureTourEffectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Make any song sound your way'**
  String get featureTourEffectsTitle;

  /// Feature tour, the page of EQ & FX. The last part is the feature 'Save as a song file' (songFileTitle).
  ///
  /// In en, this message translates to:
  /// **'EQ & FX has eleven effects and ready-made sounds. Save your own sounds, or save the song as a new file.'**
  String get featureTourEffectsText;

  /// No description provided for @featureTourChordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Play along with the chords'**
  String get featureTourChordsTitle;

  /// Feature tour, the page of the chords. 'Progression' is a chord progression, as in featureProgressionsName.
  ///
  /// In en, this message translates to:
  /// **'See the chords as the song plays, for guitar, piano, bass or ukulele. Suzu names the progression that repeats, and a tap jumps to it.'**
  String get featureTourChordsText;

  /// No description provided for @featureTourSimilarTitle.
  ///
  /// In en, this message translates to:
  /// **'More like this'**
  String get featureTourSimilarTitle;

  /// No description provided for @featureTourSimilarText.
  ///
  /// In en, this message translates to:
  /// **'Play songs that sound close to the one you love, or shuffle so each song leads into the next.'**
  String get featureTourSimilarText;

  /// Made-up songs in the pictures of the feature tour.
  ///
  /// In en, this message translates to:
  /// **'{song, select, a{Paper Lanterns} b{Slow Harbour} c{Tin Umbrella} d{Morning Tram} e{Quiet Orbit} other{Glass Garden}}'**
  String featureTourSampleSong(String song);

  /// Made-up artists in the pictures of the feature tour.
  ///
  /// In en, this message translates to:
  /// **'{song, select, a{Mira Vale} other{The Low Tides}}'**
  String featureTourSampleArtist(String song);

  /// A style tag in a picture of the feature tour.
  ///
  /// In en, this message translates to:
  /// **'Dream pop'**
  String get featureTourSampleStyle;

  /// The name of an own sound in a picture of the feature tour.
  ///
  /// In en, this message translates to:
  /// **'Late drive'**
  String get featureTourSampleSound;

  /// Picture of the feature tour: a smart playlist rule. The mood is bold.
  ///
  /// In en, this message translates to:
  /// **'Mood is {mood}'**
  String featureTourRuleMood(String mood);

  /// Picture of the feature tour: a smart playlist rule. The tempo, such as 110 BPM, is bold.
  ///
  /// In en, this message translates to:
  /// **'Tempo under {tempo}'**
  String featureTourRuleTempo(String tempo);

  /// No description provided for @featureTourJoinCaption.
  ///
  /// In en, this message translates to:
  /// **'New songs that fit join by themselves'**
  String get featureTourJoinCaption;

  /// Picture of the feature tour: the instruments that chords show for.
  ///
  /// In en, this message translates to:
  /// **'{guitar} · {piano} · {bass} · {ukulele}'**
  String featureTourInstruments(String guitar, String piano, String bass, String ukulele);

  /// Picture of the feature tour.
  ///
  /// In en, this message translates to:
  /// **'More like {title}'**
  String featureTourMoreLike(String title);

  /// No description provided for @featureTourShuffleCaption.
  ///
  /// In en, this message translates to:
  /// **'Shuffle by similarity: each next song sounds like the one before'**
  String get featureTourShuffleCaption;

  /// No description provided for @settingsGroupAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsGroupAbout;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About and credits'**
  String get settingsAbout;

  /// No description provided for @settingsAboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What’s new, licences'**
  String get settingsAboutSubtitle;

  /// No description provided for @settingsEssentiaCredit.
  ///
  /// In en, this message translates to:
  /// **'Music analysis by Essentia (MTG, Universitat Pompeu Fabra), CC BY-NC-SA 4.0'**
  String get settingsEssentiaCredit;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// No description provided for @settingsOpenSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Open source (GPL-3.0)'**
  String get settingsOpenSourceTitle;

  /// No description provided for @settingsCreditsHeader.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get settingsCreditsHeader;

  /// No description provided for @settingsCreditEssentiaModels.
  ///
  /// In en, this message translates to:
  /// **'Essentia models'**
  String get settingsCreditEssentiaModels;

  /// No description provided for @settingsCreditEssentiaModelsText.
  ///
  /// In en, this message translates to:
  /// **'Style, singing, mood, danceability, party, acoustic, electronic and instruments. CC BY-NC-SA 4.0'**
  String get settingsCreditEssentiaModelsText;

  /// No description provided for @settingsCreditEssentiaLibrary.
  ///
  /// In en, this message translates to:
  /// **'Essentia library'**
  String get settingsCreditEssentiaLibrary;

  /// No description provided for @settingsCreditEssentiaLibraryText.
  ///
  /// In en, this message translates to:
  /// **'Tempo and key. AGPL-3.0'**
  String get settingsCreditEssentiaLibraryText;

  /// No description provided for @settingsCreditWhisper.
  ///
  /// In en, this message translates to:
  /// **'Whisper'**
  String get settingsCreditWhisper;

  /// No description provided for @settingsCreditWhisperText.
  ///
  /// In en, this message translates to:
  /// **'The language sung, with OpenAI’s “base” model run by whisper.cpp. MIT'**
  String get settingsCreditWhisperText;

  /// No description provided for @settingsCreditChordMini.
  ///
  /// In en, this message translates to:
  /// **'ChordMini'**
  String get settingsCreditChordMini;

  /// No description provided for @settingsCreditChordMiniText.
  ///
  /// In en, this message translates to:
  /// **'Chords, with the BTC model by Jonggwon Park and others. MIT'**
  String get settingsCreditChordMiniText;

  /// No description provided for @settingsCreditTsumugi.
  ///
  /// In en, this message translates to:
  /// **'Tsumugi Chords'**
  String get settingsCreditTsumugi;

  /// No description provided for @settingsCreditTsumugiText.
  ///
  /// In en, this message translates to:
  /// **'Detailed chords. CC BY-NC 4.0'**
  String get settingsCreditTsumugiText;

  /// No description provided for @settingsFontsHeader.
  ///
  /// In en, this message translates to:
  /// **'Fonts and icons'**
  String get settingsFontsHeader;

  /// No description provided for @settingsFontFigtree.
  ///
  /// In en, this message translates to:
  /// **'Figtree'**
  String get settingsFontFigtree;

  /// No description provided for @settingsFontRobotoFlex.
  ///
  /// In en, this message translates to:
  /// **'Roboto Flex'**
  String get settingsFontRobotoFlex;

  /// No description provided for @settingsLicenceOfl.
  ///
  /// In en, this message translates to:
  /// **'SIL Open Font License 1.1'**
  String get settingsLicenceOfl;

  /// No description provided for @settingsIconsMaterialSymbols.
  ///
  /// In en, this message translates to:
  /// **'Material Symbols'**
  String get settingsIconsMaterialSymbols;

  /// No description provided for @settingsLicenceApache.
  ///
  /// In en, this message translates to:
  /// **'Apache License 2.0'**
  String get settingsLicenceApache;

  /// No description provided for @settingsAllLicences.
  ///
  /// In en, this message translates to:
  /// **'All open-source licences'**
  String get settingsAllLicences;

  /// No description provided for @settingsOpenSourceRowSubtitle.
  ///
  /// In en, this message translates to:
  /// **'View the code'**
  String get settingsOpenSourceRowSubtitle;

  /// No description provided for @aboutSourceSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Free and open source'**
  String get aboutSourceSheetTitle;

  /// No description provided for @aboutSourceSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'GNU General Public License 3.0 (GPL-3.0)'**
  String get aboutSourceSheetSubtitle;

  /// No description provided for @aboutSourceFactRead.
  ///
  /// In en, this message translates to:
  /// **'Anyone can read the code'**
  String get aboutSourceFactRead;

  /// No description provided for @aboutSourceFactReadText.
  ///
  /// In en, this message translates to:
  /// **'So anyone can check what the app does with your music and data.'**
  String get aboutSourceFactReadText;

  /// No description provided for @aboutSourceFactShare.
  ///
  /// In en, this message translates to:
  /// **'Anyone can change and share it'**
  String get aboutSourceFactShare;

  /// No description provided for @aboutSourceFactShareText.
  ///
  /// In en, this message translates to:
  /// **'Changed versions must stay open under the same licence.'**
  String get aboutSourceFactShareText;

  /// No description provided for @aboutSourceClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get aboutSourceClose;

  /// No description provided for @aboutSourceOpenCode.
  ///
  /// In en, this message translates to:
  /// **'Open the code'**
  String get aboutSourceOpenCode;

  /// No description provided for @aboutPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get aboutPrivacyPolicy;

  /// No description provided for @aboutPrivacyPolicySubtitle.
  ///
  /// In en, this message translates to:
  /// **'What Suzu reads, keeps and sends'**
  String get aboutPrivacyPolicySubtitle;

  /// Message after Open the code when the phone has no browser.
  ///
  /// In en, this message translates to:
  /// **'No app could open {address}'**
  String aboutSourceNotOpened(String address);

  /// No description provided for @aboutWhatsNewHeader.
  ///
  /// In en, this message translates to:
  /// **'What’s new in {version}'**
  String aboutWhatsNewHeader(String version);

  /// No description provided for @aboutWhatsNewSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See everything that’s new'**
  String get aboutWhatsNewSeeAll;

  /// No description provided for @aboutCreditAutoEq.
  ///
  /// In en, this message translates to:
  /// **'AutoEq'**
  String get aboutCreditAutoEq;

  /// No description provided for @aboutCreditAutoEqText.
  ///
  /// In en, this message translates to:
  /// **'Headphone correction by Jaakko Pasanen, with headphone measurements by oratory1990 and crinacle. MIT'**
  String get aboutCreditAutoEqText;

  /// No description provided for @settingsReanalyse.
  ///
  /// In en, this message translates to:
  /// **'Re-analyse library'**
  String get settingsReanalyse;

  /// No description provided for @settingsReanalyseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Listen to every song again'**
  String get settingsReanalyseSubtitle;

  /// No description provided for @settingsReanalyseTitle.
  ///
  /// In en, this message translates to:
  /// **'Re-analyse your library?'**
  String get settingsReanalyseTitle;

  /// No description provided for @settingsReanalyseBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The app listens to your 1 song again and makes new guesses for style, language, mood, instruments, tempo and key.} other{The app listens to all {count} songs again and makes new guesses for style, language, mood, instruments, tempo and key.}}'**
  String settingsReanalyseBody(int count);

  /// No description provided for @settingsReanalyseFactTime.
  ///
  /// In en, this message translates to:
  /// **'This takes a while'**
  String get settingsReanalyseFactTime;

  /// No description provided for @settingsReanalyseFactTimeText.
  ///
  /// In en, this message translates to:
  /// **'It listens to each song, so a big library takes longer'**
  String get settingsReanalyseFactTimeText;

  /// No description provided for @settingsReanalyseFactBackground.
  ///
  /// In en, this message translates to:
  /// **'It runs in the background'**
  String get settingsReanalyseFactBackground;

  /// No description provided for @settingsReanalyseFactBackgroundText.
  ///
  /// In en, this message translates to:
  /// **'You can keep listening.'**
  String get settingsReanalyseFactBackgroundText;

  /// No description provided for @settingsReanalyseFactBackgroundCharging.
  ///
  /// In en, this message translates to:
  /// **'Only while the phone charges, as you chose. You can keep listening.'**
  String get settingsReanalyseFactBackgroundCharging;

  /// No description provided for @settingsReanalyseFactFixes.
  ///
  /// In en, this message translates to:
  /// **'Your fixes are kept'**
  String get settingsReanalyseFactFixes;

  /// No description provided for @settingsReanalyseFactFixesText.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Tags you change are never overwritten.} =1{1 song with tags you changed keeps your answer. A new analysis never overwrites a fix.} other{{count} songs with tags you changed keep your answer. A new analysis never overwrites a fix.}}'**
  String settingsReanalyseFactFixesText(int count);

  /// No description provided for @settingsReanalyseCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsReanalyseCancel;

  /// No description provided for @settingsReanalyseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Re-analyse'**
  String get settingsReanalyseConfirm;

  /// No description provided for @settingsReanalyseStarted.
  ///
  /// In en, this message translates to:
  /// **'Re-analysis started. It runs in the background.'**
  String get settingsReanalyseStarted;

  /// No description provided for @settingsReanalyseStop.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsReanalyseStop;

  /// No description provided for @settingsReanalyseStopped.
  ///
  /// In en, this message translates to:
  /// **'Re-analysis stopped. Songs it did not reach yet keep their tags.'**
  String get settingsReanalyseStopped;

  /// No description provided for @settingsThemeAmoled.
  ///
  /// In en, this message translates to:
  /// **'AMOLED black'**
  String get settingsThemeAmoled;

  /// No description provided for @settingsThemeSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Changes the colours of the whole app.'**
  String get settingsThemeSheetSubtitle;

  /// No description provided for @settingsThemeDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get settingsThemeDone;

  /// No description provided for @settingsThemeSystemNoteNowDark.
  ///
  /// In en, this message translates to:
  /// **'Light or dark, the same as your phone. Now: dark.'**
  String get settingsThemeSystemNoteNowDark;

  /// No description provided for @settingsThemeSystemNoteNowLight.
  ///
  /// In en, this message translates to:
  /// **'Light or dark, the same as your phone. Now: light.'**
  String get settingsThemeSystemNoteNowLight;

  /// No description provided for @settingsThemeSystemNowDark.
  ///
  /// In en, this message translates to:
  /// **'Follow system · now dark'**
  String get settingsThemeSystemNowDark;

  /// No description provided for @settingsThemeSystemNowLight.
  ///
  /// In en, this message translates to:
  /// **'Follow system · now light'**
  String get settingsThemeSystemNowLight;

  /// No description provided for @settingsAppLanguage.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get settingsAppLanguage;

  /// No description provided for @settingsAppLanguagePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone’s language ({language})'**
  String settingsAppLanguagePhone(String language);

  /// This language's name in itself, such as Deutsch or 日本語. Each translation sets its own.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get appLanguageOwnName;

  /// No description provided for @appLanguagePhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone’s language'**
  String get appLanguagePhoneTitle;

  /// No description provided for @appLanguagePhoneNote.
  ///
  /// In en, this message translates to:
  /// **'{language}, from your phone’s settings'**
  String appLanguagePhoneNote(String language);

  /// No description provided for @appLanguageSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Find a language'**
  String get appLanguageSearchHint;

  /// No description provided for @appLanguageNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No language matches “{query}”'**
  String appLanguageNoMatch(String query);

  /// No description provided for @appLanguageNoMatchHint.
  ///
  /// In en, this message translates to:
  /// **'Try its name in English, like German.'**
  String get appLanguageNoMatchHint;

  /// No description provided for @settingsCreditInstruments.
  ///
  /// In en, this message translates to:
  /// **'Instruments model'**
  String get settingsCreditInstruments;

  /// No description provided for @settingsCreditInstrumentsText.
  ///
  /// In en, this message translates to:
  /// **'Trained on the MTG-Jamendo dataset by Pablo Alonso (MTG). CC BY-NC-SA 4.0'**
  String get settingsCreditInstrumentsText;

  /// No description provided for @settingsLibrariesHeader.
  ///
  /// In en, this message translates to:
  /// **'Libraries'**
  String get settingsLibrariesHeader;

  /// No description provided for @settingsLicenceMit.
  ///
  /// In en, this message translates to:
  /// **'MIT License'**
  String get settingsLicenceMit;

  /// No description provided for @settingsLicenceBsd3.
  ///
  /// In en, this message translates to:
  /// **'BSD 3-Clause License'**
  String get settingsLicenceBsd3;

  /// No description provided for @settingsLicencePublicDomain.
  ///
  /// In en, this message translates to:
  /// **'Public domain'**
  String get settingsLicencePublicDomain;

  /// No description provided for @settingsLicenceAgpl3.
  ///
  /// In en, this message translates to:
  /// **'GNU Affero General Public License 3.0'**
  String get settingsLicenceAgpl3;

  /// No description provided for @settingsLicenceBsd2.
  ///
  /// In en, this message translates to:
  /// **'BSD 2-Clause License'**
  String get settingsLicenceBsd2;

  /// No description provided for @settingsLicenceMpl2.
  ///
  /// In en, this message translates to:
  /// **'Mozilla Public License 2.0'**
  String get settingsLicenceMpl2;

  /// No description provided for @settingsLicenceLgpl20.
  ///
  /// In en, this message translates to:
  /// **'GNU Library General Public License 2'**
  String get settingsLicenceLgpl20;

  /// No description provided for @settingsLicenceLgpl21.
  ///
  /// In en, this message translates to:
  /// **'GNU Lesser General Public License 2.1'**
  String get settingsLicenceLgpl21;

  /// No description provided for @settingsLicenceIsc.
  ///
  /// In en, this message translates to:
  /// **'ISC License'**
  String get settingsLicenceIsc;

  /// Two sentences shown as one paragraph, such as an info line and the note added to it. Languages written without spaces can drop the space.
  ///
  /// In en, this message translates to:
  /// **'{first} {second}'**
  String sentencesJoined(String first, String second);

  /// The number before each step on the music access page: '1.'
  ///
  /// In en, this message translates to:
  /// **'{number}.'**
  String onboardingStepNumber(int number);

  /// Default name of a new playlist when "New playlist" is taken: 'New playlist 2'.
  ///
  /// In en, this message translates to:
  /// **'New playlist {number}'**
  String playlistsNewNumbered(int number);

  /// No description provided for @homeRecentlyPlayed.
  ///
  /// In en, this message translates to:
  /// **'Recently played'**
  String get homeRecentlyPlayed;

  /// No description provided for @homeRecentEmpty.
  ///
  /// In en, this message translates to:
  /// **'Songs you play show here.'**
  String get homeRecentEmpty;

  /// No description provided for @homeFavourites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get homeFavourites;

  /// No description provided for @homeFavouritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on any song to keep it here.'**
  String get homeFavouritesEmpty;

  /// No description provided for @homeMostPlayed.
  ///
  /// In en, this message translates to:
  /// **'Most played this month'**
  String get homeMostPlayed;

  /// No description provided for @homeMostPlayedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your most-played songs appear here after a few days of listening.'**
  String get homeMostPlayedEmpty;

  /// No description provided for @homeMostPlayedNoHistory.
  ///
  /// In en, this message translates to:
  /// **'Your most-played songs show here once you start listening.'**
  String get homeMostPlayedNoHistory;

  /// No description provided for @homePlayCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 play} other{{count} plays}}'**
  String homePlayCount(int count);

  /// No description provided for @homePlaySong.
  ///
  /// In en, this message translates to:
  /// **'Play {title}'**
  String homePlaySong(String title);

  /// No description provided for @homeMoreLikeTitle.
  ///
  /// In en, this message translates to:
  /// **'More like what you played'**
  String get homeMoreLikeTitle;

  /// No description provided for @homeMoreLikeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sounds close to {title}'**
  String homeMoreLikeSubtitle(String title);

  /// No description provided for @homeMixTitle.
  ///
  /// In en, this message translates to:
  /// **'{mood} · {names} & more'**
  String homeMixTitle(String mood, String names);

  /// Home mix title when its songs are all named in it (no '& more').
  ///
  /// In en, this message translates to:
  /// **'{mood} · {names}'**
  String homeMixTitleAllNamed(String mood, String names);

  /// No description provided for @homeMixSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} · picked by sound'**
  String homeMixSubtitle(int count);

  /// No description provided for @homeMixWhyLibrary.
  ///
  /// In en, this message translates to:
  /// **'Picked by sound from your library.'**
  String get homeMixWhyLibrary;

  /// Line under Home's sound mixes when they were picked from the last played songs and no style is shared by most of them.
  ///
  /// In en, this message translates to:
  /// **'Sound close to your last songs, for {partOfDay, select, morning{this morning} afternoon{this afternoon} other{this evening}}.'**
  String homeMixWhyRecent(String partOfDay);

  /// No description provided for @homeMixWhyLateNight.
  ///
  /// In en, this message translates to:
  /// **'Calmer mixes for late at night, after your last songs.'**
  String get homeMixWhyLateNight;

  /// No description provided for @homeSeeAllMixes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{See 1 mix} other{See all {count} mixes}}'**
  String homeSeeAllMixes(int count);

  /// No description provided for @homeHideRow.
  ///
  /// In en, this message translates to:
  /// **'Hide this row'**
  String get homeHideRow;

  /// No description provided for @homeMixHidden.
  ///
  /// In en, this message translates to:
  /// **'“{title}” hidden. It won’t come back on Home.'**
  String homeMixHidden(String title);

  /// No description provided for @homeRowHidden.
  ///
  /// In en, this message translates to:
  /// **'“{title}” hidden'**
  String homeRowHidden(String title);

  /// No description provided for @homeCollapseRow.
  ///
  /// In en, this message translates to:
  /// **'Collapse {title}'**
  String homeCollapseRow(String title);

  /// No description provided for @homeExpandRow.
  ///
  /// In en, this message translates to:
  /// **'Expand {title}'**
  String homeExpandRow(String title);

  /// No description provided for @homeRowMoreFor.
  ///
  /// In en, this message translates to:
  /// **'More for {title}'**
  String homeRowMoreFor(String title);

  /// No description provided for @homeAccessLostTitle.
  ///
  /// In en, this message translates to:
  /// **'Music access was turned off'**
  String get homeAccessLostTitle;

  /// No description provided for @homeAccessLostMessage.
  ///
  /// In en, this message translates to:
  /// **'Android turned it off, usually after a system update. Until it is back, the app can\'t play or find songs.'**
  String get homeAccessLostMessage;

  /// No description provided for @homeAccessTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn it back on'**
  String get homeAccessTurnOn;

  /// No description provided for @homeNoMusicTitle.
  ///
  /// In en, this message translates to:
  /// **'No music found on this phone'**
  String get homeNoMusicTitle;

  /// No description provided for @homeNoMusicMessage.
  ///
  /// In en, this message translates to:
  /// **'The app looked in Music and Download. Put songs there, or choose the folder where your music is.'**
  String get homeNoMusicMessage;

  /// No description provided for @homeChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose music folder'**
  String get homeChooseFolder;

  /// No description provided for @homeScanAgain.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get homeScanAgain;

  /// No description provided for @homeLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load Home'**
  String get homeLoadError;

  /// No description provided for @homeTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get homeTryAgain;

  /// Line under Home's sound mixes: picked from the last played songs, most of which share one style.
  ///
  /// In en, this message translates to:
  /// **'Sound close to your last {style} songs, for {partOfDay, select, morning{this morning} afternoon{this afternoon} other{this evening}}.'**
  String homeMixWhyRecentStyle(String style, String partOfDay);

  /// No description provided for @homeMixWhyLateNightStyle.
  ///
  /// In en, this message translates to:
  /// **'Calmer mixes for late at night, after your {style} songs.'**
  String homeMixWhyLateNightStyle(String style);

  /// No description provided for @homeYourLibrary.
  ///
  /// In en, this message translates to:
  /// **'Your library'**
  String get homeYourLibrary;

  /// No description provided for @homeTileShuffleAll.
  ///
  /// In en, this message translates to:
  /// **'Shuffle all'**
  String get homeTileShuffleAll;

  /// Small text on Home's Favourites tile.
  ///
  /// In en, this message translates to:
  /// **'Your hearts'**
  String get homeTileFavouritesHint;

  /// No description provided for @homeTileFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get homeTileFolders;

  /// No description provided for @homeTileFolderCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 folder} other{{count} folders}}'**
  String homeTileFolderCount(int count);

  /// Small text on Home's tile progressionsPageTitle: how many of the known chord progressions the user's songs have.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None yet} other{{count} in your songs}}'**
  String homeTileProgressionCount(int count);

  /// No description provided for @playlistsExportAll.
  ///
  /// In en, this message translates to:
  /// **'Export all playlists'**
  String get playlistsExportAll;

  /// The New playlist row, and the default name of a new playlist ("New playlist 2" when taken).
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get playlistsNew;

  /// No description provided for @playlistsFavourites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get playlistsFavourites;

  /// No description provided for @playlistsFavouritesHint.
  ///
  /// In en, this message translates to:
  /// **'Liked songs · tap the heart on any song'**
  String get playlistsFavouritesHint;

  /// No description provided for @playlistsNone.
  ///
  /// In en, this message translates to:
  /// **'No playlists yet. Tap New playlist to make one.'**
  String get playlistsNone;

  /// No description provided for @playlistsRowSongs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No songs yet} =1{1 song} other{{count} songs}}'**
  String playlistsRowSongs(int count);

  /// length is playlistsMinutes or playlistsHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} · {length}'**
  String playlistsSongsAndLength(int count, String length);

  /// No description provided for @playlistsMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String playlistsMinutes(int minutes);

  /// No description provided for @playlistsHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String playlistsHoursMinutes(int hours, int minutes);

  /// Screen reader: the cover of a playlist on the Playlists tab, which plays it.
  ///
  /// In en, this message translates to:
  /// **'Play {name}'**
  String playlistsPlay(String name);

  /// No description provided for @playlistsPlaying.
  ///
  /// In en, this message translates to:
  /// **'Playing “{name}”'**
  String playlistsPlaying(String name);

  /// No description provided for @playlistsNoSongsIn.
  ///
  /// In en, this message translates to:
  /// **'No songs in “{name}” yet'**
  String playlistsNoSongsIn(String name);

  /// Screen reader: what holding a playlist does.
  ///
  /// In en, this message translates to:
  /// **'Open menu'**
  String get playlistsOpenMenu;

  /// No description provided for @playlistsAddSongs.
  ///
  /// In en, this message translates to:
  /// **'Add songs'**
  String get playlistsAddSongs;

  /// No description provided for @addSongsTitle.
  ///
  /// In en, this message translates to:
  /// **'Add songs to “{name}”'**
  String addSongsTitle(String name);

  /// No description provided for @addSongsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} in it now'**
  String addSongsCount(int count);

  /// No description provided for @addSongsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search your songs'**
  String get addSongsSearch;

  /// No description provided for @addSongsAlreadyIn.
  ///
  /// In en, this message translates to:
  /// **'{artist} · Already in'**
  String addSongsAlreadyIn(String artist);

  /// No description provided for @addSongsNone.
  ///
  /// In en, this message translates to:
  /// **'No songs match “{query}”.'**
  String addSongsNone(String query);

  /// No description provided for @addSongsMore.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {count} songs. Type to find more.'**
  String addSongsMore(int shown, int count);

  /// No description provided for @addSongsDone.
  ///
  /// In en, this message translates to:
  /// **'Added {count, plural, =1{1 song} other{{count} songs}} to “{name}”'**
  String addSongsDone(int count, String name);

  /// No description provided for @addSongsPick.
  ///
  /// In en, this message translates to:
  /// **'Pick songs to add'**
  String get addSongsPick;

  /// No description provided for @addSongsAdd.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 song} other{Add {count} songs}}'**
  String addSongsAdd(int count);

  /// No description provided for @playlistsSongsHere.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song here} other{{count} songs here}}'**
  String playlistsSongsHere(int count);

  /// No description provided for @playlistsCountAlreadyIn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} · Already in'**
  String playlistsCountAlreadyIn(int count);

  /// No description provided for @playlistsRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get playlistsRename;

  /// No description provided for @playlistsReorder.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get playlistsReorder;

  /// No description provided for @playlistsSelectSongs.
  ///
  /// In en, this message translates to:
  /// **'Select songs'**
  String get playlistsSelectSongs;

  /// No description provided for @playlistsShuffleOptions.
  ///
  /// In en, this message translates to:
  /// **'Shuffle options'**
  String get playlistsShuffleOptions;

  /// No description provided for @playlistsSortMyOrder.
  ///
  /// In en, this message translates to:
  /// **'My order'**
  String get playlistsSortMyOrder;

  /// No description provided for @playlistsSortMyOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Hold a song and drag it to change this order'**
  String get playlistsSortMyOrderHint;

  /// Under a playlist's name while a filter hides some of its songs.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total, plural, =1{1 song} other{{total} songs}}'**
  String playlistsShownOf(int shown, int total);

  /// playlistsShownOf while analysis runs and a rule uses AI tags.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total, plural, =1{1 song} other{{total} songs}} so far'**
  String smartShownOfSoFar(int shown, int total);

  /// count is smartCardCount or smartCardCountSoFar.
  ///
  /// In en, this message translates to:
  /// **'{count} · {length}'**
  String playlistsCountAndLength(String count, String length);

  /// No description provided for @smartNote.
  ///
  /// In en, this message translates to:
  /// **'Built from rules you set. It updates by itself.'**
  String get smartNote;

  /// No description provided for @smartNoteAiTags.
  ///
  /// In en, this message translates to:
  /// **'Built from rules you set. Uses AI tags, with your fixes, and updates by itself when tags change.'**
  String get smartNoteAiTags;

  /// No description provided for @playlistsExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get playlistsExport;

  /// No description provided for @playlistsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get playlistsDelete;

  /// No description provided for @playlistsCreated.
  ///
  /// In en, this message translates to:
  /// **'Created “{name}”'**
  String playlistsCreated(String name);

  /// No description provided for @playlistsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get playlistsOpen;

  /// No description provided for @playlistsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted playlist “{name}”'**
  String playlistsDeleted(String name);

  /// Message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Renamed to “{name}”'**
  String playlistsRenamed(String name);

  /// Message when Undo can't give a playlist its old name back.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t undo. Another playlist is called “{name}” now.'**
  String playlistsUndoNameTaken(String name);

  /// No description provided for @playlistsRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed “{title}”'**
  String playlistsRemoved(String title);

  /// No description provided for @playlistsDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get playlistsDone;

  /// No description provided for @playlistsOrderSaved.
  ///
  /// In en, this message translates to:
  /// **'New order saved'**
  String get playlistsOrderSaved;

  /// Why a song can't be dragged now; with “Use my order”. {sort} is a sort's name in small letters, such as “title”.
  ///
  /// In en, this message translates to:
  /// **'Songs are sorted by {sort}'**
  String playlistsSortedBy(String sort);

  /// Why a song can't be dragged now; with “Use my order”.
  ///
  /// In en, this message translates to:
  /// **'A filter is on'**
  String get playlistsFilterIsOn;

  /// No description provided for @playlistsUseMyOrder.
  ///
  /// In en, this message translates to:
  /// **'Use my order'**
  String get playlistsUseMyOrder;

  /// Read out when songs can be moved. {songs} is “22 songs”.
  ///
  /// In en, this message translates to:
  /// **'Drag mode. {songs} in {name}. Done is at the top right.'**
  String playlistsDragMode(String songs, String name);

  /// Read out after a song was moved.
  ///
  /// In en, this message translates to:
  /// **'{title}, position {place} of {total}'**
  String playlistsSongAt(String title, int place, int total);

  /// For a screen reader, on a song that can be moved.
  ///
  /// In en, this message translates to:
  /// **'Position {place} of {total}'**
  String playlistsSongPlace(int place, int total);

  /// What holding a song does, for a screen reader.
  ///
  /// In en, this message translates to:
  /// **'Move songs'**
  String get playlistsMoveSongs;

  /// No description provided for @playlistsOrderUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get playlistsOrderUp;

  /// No description provided for @playlistsOrderDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get playlistsOrderDown;

  /// Song ⋮ menu item and selection bar button on a playlist page: takes the song out of the playlist (the file stays), with Undo.
  ///
  /// In en, this message translates to:
  /// **'Remove from playlist'**
  String get playlistsRemoveFromPlaylist;

  /// No description provided for @playlistsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No songs yet'**
  String get playlistsEmptyTitle;

  /// No description provided for @playlistsEmptyText.
  ///
  /// In en, this message translates to:
  /// **'Use ⋮ › Add to playlist on any song.'**
  String get playlistsEmptyText;

  /// No description provided for @playlistsGoToSongs.
  ///
  /// In en, this message translates to:
  /// **'Go to your songs'**
  String get playlistsGoToSongs;

  /// No description provided for @playlistsFavouritesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No favourites yet'**
  String get playlistsFavouritesEmptyTitle;

  /// No description provided for @playlistsFavouritesEmptyText.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on any song to keep it here.'**
  String get playlistsFavouritesEmptyText;

  /// No description provided for @playlistsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your playlists'**
  String get playlistsLoadFailed;

  /// No description provided for @playlistsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get playlistsTryAgain;

  /// No description provided for @playlistsNameNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get playlistsNameNewTitle;

  /// No description provided for @playlistsNameRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename playlist'**
  String get playlistsNameRenameTitle;

  /// No description provided for @playlistsNameNewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'It starts empty. Add songs with ⋮ › Add to playlist on any song.'**
  String get playlistsNameNewSubtitle;

  /// No description provided for @playlistsNameWithSongSubtitle.
  ///
  /// In en, this message translates to:
  /// **'“{title}” goes in first.'**
  String playlistsNameWithSongSubtitle(String title);

  /// No description provided for @playlistsNameField.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get playlistsNameField;

  /// No description provided for @playlistsNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Type a name first.'**
  String get playlistsNameEmpty;

  /// Under the New or Rename playlist name field when another playlist has this name (case and outer spaces ignored); the Create or Rename button is off.
  ///
  /// In en, this message translates to:
  /// **'You already have a playlist called “{name}”.'**
  String playlistsNameTaken(String name);

  /// No description provided for @playlistsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get playlistsCancel;

  /// No description provided for @playlistsCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get playlistsCreate;

  /// No description provided for @playlistsAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get playlistsAddTitle;

  /// No description provided for @playlistsAddNewHint.
  ///
  /// In en, this message translates to:
  /// **'Name it, then this song goes in first'**
  String get playlistsAddNewHint;

  /// Snackbar after removing the ticked songs from a playlist in selection mode (the files stay on the phone).
  ///
  /// In en, this message translates to:
  /// **'Removed {count, plural, =1{1 song} other{{count} songs}} from “{name}”'**
  String playlistsRemovedSongsFrom(int count, String name);

  /// No description provided for @smartSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart playlists'**
  String get smartSectionTitle;

  /// No description provided for @smartSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Built from rules you set.'**
  String get smartSectionSubtitle;

  /// No description provided for @smartNew.
  ///
  /// In en, this message translates to:
  /// **'New smart playlist'**
  String get smartNew;

  /// No description provided for @smartNewHint.
  ///
  /// In en, this message translates to:
  /// **'Pick rules, like Language is Japanese'**
  String get smartNewHint;

  /// As smartNewHint, while the AI features are off: a rule that needs no AI.
  ///
  /// In en, this message translates to:
  /// **'Pick rules, like Rating is 4 stars or more'**
  String get smartNewHintAiOff;

  /// On the greyed-out card of a smart playlist with an AI rule, in place of its song count, while the AI features are off.
  ///
  /// In en, this message translates to:
  /// **'Needs AI features. They are off in Settings.'**
  String get smartNeedsAi;

  /// On the page of a smart playlist with an AI rule while the AI features are off, over smartAiOffGroupNote and Edit rules.
  ///
  /// In en, this message translates to:
  /// **'This playlist needs AI features'**
  String get smartNeedsAiTitle;

  /// No description provided for @smartNewNumbered.
  ///
  /// In en, this message translates to:
  /// **'New smart playlist {number}'**
  String smartNewNumbered(int number);

  /// On a smart playlist's card on the Playlists tab.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No songs match} =1{1 song} other{{count} songs}}'**
  String smartCardCount(int count);

  /// smartCardCount while analysis runs and a rule uses AI tags, or while the chord progressions of some songs are not worked out yet and a rule uses them.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No songs match so far} =1{1 song so far} other{{count} songs so far}}'**
  String smartCardCountSoFar(int count);

  /// Between two rules in plain words: Mood is relaxed · BPM below 110.
  ///
  /// In en, this message translates to:
  /// **' · '**
  String get smartRulesJoin;

  /// Between the moods of a rule that asks for all of them: Mood is happy and party.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get smartValuesAnd;

  /// Between two values of one rule: Language is Japanese or Korean.
  ///
  /// In en, this message translates to:
  /// **' or '**
  String get smartValuesOr;

  /// A smart playlist rule's field, as the Add a rule sheet and the rule sheet's title name it.
  ///
  /// In en, this message translates to:
  /// **'{field, select, style{Style} mood{Mood} energy{Energy} instrument{Instrument} bpm{Tempo (BPM)} key{Key} vocals{Vocals} language{Language} artist{Artist} album{Album} folder{Folder} progression{Chord progression} year{Release year} length{Length} plays{Play count} liked{Favourite} other{Rating}}'**
  String smartFieldName(String field);

  /// A rule's field at the start of the rule in plain words (BPM below 100, Played more than 10 times) and on the operator chips.
  ///
  /// In en, this message translates to:
  /// **'{field, select, style{Style} mood{Mood} energy{Energy} instrument{Instrument} bpm{BPM} key{Key} vocals{Vocals} language{Language} artist{Artist} album{Album} folder{Folder} progression{Chord progression} year{Year} length{Length} plays{Played} liked{Favourite} other{Rating}}'**
  String smartFieldWord(String field);

  /// How a rule matches, shown in bold inside the rule (Mood is not sad). 'Longer than' and 'Shorter than' start a rule on the song length: Longer than 3:00.
  ///
  /// In en, this message translates to:
  /// **'{op, select, is{is} isNot{is not} has{has} hasNo{has no} isIn{is in} isNotIn{is not in} below{below} orMore{or more} between{between} before{before} from{from} moreThan{more than} longerThan{Longer than} shorterThan{Shorter than} other{fewer than}}'**
  String smartOpWord(String op);

  /// An operator chip on the rule sheet: Mood is not, BPM between.
  ///
  /// In en, this message translates to:
  /// **'{field} {op}'**
  String smartOpChip(String field, String op);

  /// A whole rule: Mood is not sad. The three parts may stand in any order; op is drawn in bold.
  ///
  /// In en, this message translates to:
  /// **'{name} {op} {value}'**
  String smartRule(String name, String op, String value);

  /// A rule on the song length, whose operator says what it is about: Longer than 3:00. op is drawn in bold.
  ///
  /// In en, this message translates to:
  /// **'{op} {value}'**
  String smartRuleWithoutName(String op, String value);

  /// A rule whose value says how it matches: BPM 120 or more, Length 3:00 to 5:00.
  ///
  /// In en, this message translates to:
  /// **'{name} {value}'**
  String smartRuleWithoutOp(String name, String value);

  /// The line under each field on the Add a rule sheet.
  ///
  /// In en, this message translates to:
  /// **'{field, select, style{Like K-pop or Baroque} mood{Relaxed, happy, sad, aggressive, party, acoustic} energy{Calm, steady or energetic} instrument{Piano, synth, drums, guitar, violin} bpm{Like below 100, or 120 or more} key{Like C major} vocals{Has singing, or instrumental} language{Language sung, like Japanese} artist{One or more artists} album{One or more albums} folder{Where the files are} progression{Like 1-5-6-4 · Axis progression} year{Like from 2015} length{Like shorter than 5:00} plays{Like more than 10 times} liked{Liked or not} other{Like 4 stars or more}}'**
  String smartFieldSub(String field);

  /// No description provided for @smartEnergyValue.
  ///
  /// In en, this message translates to:
  /// **'{energy, select, calm{Calm} steady{Steady} other{Energetic}}'**
  String smartEnergyValue(String energy);

  /// An energy word inside a rule: Energy is calm.
  ///
  /// In en, this message translates to:
  /// **'{energy, select, calm{calm} steady{steady} other{energetic}}'**
  String smartEnergyValueLower(String energy);

  /// No description provided for @smartVocalsYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, has singing'**
  String get smartVocalsYes;

  /// No description provided for @smartVocalsNo.
  ///
  /// In en, this message translates to:
  /// **'No, instrumental'**
  String get smartVocalsNo;

  /// No description provided for @smartLikedYes.
  ///
  /// In en, this message translates to:
  /// **'Liked'**
  String get smartLikedYes;

  /// No description provided for @smartLikedNo.
  ///
  /// In en, this message translates to:
  /// **'Not liked'**
  String get smartLikedNo;

  /// Value inside a rule: Vocals is yes, Favourite is yes.
  ///
  /// In en, this message translates to:
  /// **'yes'**
  String get smartYes;

  /// Value inside a rule: Vocals is no, Favourite is no.
  ///
  /// In en, this message translates to:
  /// **'no'**
  String get smartNo;

  /// A Rating rule's choices on the rule sheet.
  ///
  /// In en, this message translates to:
  /// **'{rating, select, fiveStars{5 stars} fourOrMore{4 stars or more} threeOrMore{3 stars or more} twoOrMore{2 stars or more} rated{Rated} other{Not rated}}'**
  String smartRatingValue(String rating);

  /// A Rating rule in plain words: Rating is any, Rating is none.
  ///
  /// In en, this message translates to:
  /// **'{rating, select, fiveStars{5 stars} fourOrMore{4 stars or more} threeOrMore{3 stars or more} twoOrMore{2 stars or more} rated{any} other{none}}'**
  String smartRatingRuleValue(String rating);

  /// No description provided for @smartTopFolder.
  ///
  /// In en, this message translates to:
  /// **'Music (top folder)'**
  String get smartTopFolder;

  /// A Play count rule's number: Played more than 10 times.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 time} other{{count} times}}'**
  String smartTimes(int count);

  /// BPM between 100 and 130.
  ///
  /// In en, this message translates to:
  /// **'{from} and {to}'**
  String smartBetweenValue(int from, int to);

  /// BPM 120 or more.
  ///
  /// In en, this message translates to:
  /// **'{number} or more'**
  String smartOrMoreValue(int number);

  /// A Length rule with both limits: Length 3:00 to 5:00.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String smartLengthRange(String from, String to);

  /// Above the Length rule's slider while both handles are at the ends.
  ///
  /// In en, this message translates to:
  /// **'Any length'**
  String get smartLengthAny;

  /// Under the right end of the Length rule's slider: 1:00:00 and more.
  ///
  /// In en, this message translates to:
  /// **'{time}+'**
  String smartLengthAndMore(String time);

  /// Screen reader value of the Length slider's left handle at its end.
  ///
  /// In en, this message translates to:
  /// **'No shortest length'**
  String get smartLengthNoShortest;

  /// Screen reader value of the Length slider's right handle at its end.
  ///
  /// In en, this message translates to:
  /// **'No longest length'**
  String get smartLengthNoLongest;

  /// Part of a length for the screen reader: 1 hour 5 minutes.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour} other{{hours} hours}}'**
  String smartSpokenHours(int hours);

  /// Part of a length for the screen reader: 3 minutes 30 seconds.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String smartSpokenMinutes(int minutes);

  /// Part of a length for the screen reader: 3 minutes 30 seconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =1{1 second} other{{seconds} seconds}}'**
  String smartSpokenSeconds(int seconds);

  /// No description provided for @smartEditRules.
  ///
  /// In en, this message translates to:
  /// **'Edit rules'**
  String get smartEditRules;

  /// No description provided for @smartRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get smartRename;

  /// No description provided for @smartDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get smartDelete;

  /// No description provided for @smartEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No songs match right now'**
  String get smartEmptyTitle;

  /// No description provided for @smartEmptyText.
  ///
  /// In en, this message translates to:
  /// **'Change the rules to let more songs in.'**
  String get smartEmptyText;

  /// No description provided for @smartAnalysisRunning.
  ///
  /// In en, this message translates to:
  /// **'Analysis is still running, so more songs may match later.'**
  String get smartAnalysisRunning;

  /// No description provided for @smartBuilderEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit rules'**
  String get smartBuilderEditTitle;

  /// No description provided for @smartAiOffNote.
  ///
  /// In en, this message translates to:
  /// **'AI features are off, so rules on style, mood, instruments, tempo, key, vocals and language can’t be added or changed.'**
  String get smartAiOffNote;

  /// No description provided for @smartRulesHeading.
  ///
  /// In en, this message translates to:
  /// **'Songs that match every rule'**
  String get smartRulesHeading;

  /// No description provided for @smartAiTag.
  ///
  /// In en, this message translates to:
  /// **'AI tag'**
  String get smartAiTag;

  /// No description provided for @smartRuleOff.
  ///
  /// In en, this message translates to:
  /// **'Can’t change while AI features are off'**
  String get smartRuleOff;

  /// Screen reader label of a rule on the rule builder.
  ///
  /// In en, this message translates to:
  /// **'Change rule: {rule}'**
  String smartChangeRule(String rule);

  /// No description provided for @smartRemoveRule.
  ///
  /// In en, this message translates to:
  /// **'Remove rule: {rule}'**
  String smartRemoveRule(String rule);

  /// No description provided for @smartRuleRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed “{rule}”'**
  String smartRuleRemoved(String rule);

  /// No description provided for @smartNoRules.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No rules yet. Add a rule to choose the songs.} =1{No rules yet, so the 1 song matches. Add a rule to narrow it down.} other{No rules yet, so all {count} songs match. Add a rule to narrow it down.}}'**
  String smartNoRules(int count);

  /// No description provided for @smartAddRule.
  ///
  /// In en, this message translates to:
  /// **'Add a rule'**
  String get smartAddRule;

  /// The big number on the rule builder when no song matches: No songs match.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get smartNone;

  /// After the big number on the rule builder: 37 songs match.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{song matches} other{songs match}}'**
  String smartPreviewMatch(int count);

  /// No description provided for @smartPreviewMatchSoFar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{song matches so far} other{songs match so far}}'**
  String smartPreviewMatchSoFar(int count);

  /// No description provided for @smartPreviewMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{…and 1 more song} other{…and {count} more songs}}'**
  String smartPreviewMore(int count);

  /// No description provided for @smartNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No songs match'**
  String get smartNoMatchTitle;

  /// No description provided for @smartNoMatchText.
  ///
  /// In en, this message translates to:
  /// **'Remove a rule, or pick more values in one.'**
  String get smartNoMatchText;

  /// Rule builder, in place of the matching songs, while the library has no songs at all.
  ///
  /// In en, this message translates to:
  /// **'There is no music in your library yet'**
  String get smartNoMusicTitle;

  /// No description provided for @smartNoMusicText.
  ///
  /// In en, this message translates to:
  /// **'Songs that match your rules show here once the app finds music.'**
  String get smartNoMusicText;

  /// No description provided for @smartNoMatchTextSoFar.
  ///
  /// In en, this message translates to:
  /// **'Analysis is still running, so more songs may match later. Remove a rule, or pick more values in one.'**
  String get smartNoMatchTextSoFar;

  /// No description provided for @smartSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get smartSave;

  /// No description provided for @smartSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get smartSaveChanges;

  /// No description provided for @smartNeedRule.
  ///
  /// In en, this message translates to:
  /// **'Add at least one rule first'**
  String get smartNeedRule;

  /// No description provided for @smartSavedNew.
  ///
  /// In en, this message translates to:
  /// **'Saved “{name}” · {count, plural, =1{1 song} other{{count} songs}}'**
  String smartSavedNew(String name, int count);

  /// No description provided for @smartSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved “{name}”'**
  String smartSaved(String name);

  /// No description provided for @smartOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get smartOpen;

  /// No description provided for @smartAddRuleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Songs must match every rule.'**
  String get smartAddRuleSubtitle;

  /// No description provided for @smartGroupAi.
  ///
  /// In en, this message translates to:
  /// **'AI tags'**
  String get smartGroupAi;

  /// No description provided for @smartGroupChords.
  ///
  /// In en, this message translates to:
  /// **'From chords'**
  String get smartGroupChords;

  /// No description provided for @smartGroupFiles.
  ///
  /// In en, this message translates to:
  /// **'Your files and listening'**
  String get smartGroupFiles;

  /// No description provided for @smartAiOffGroupNote.
  ///
  /// In en, this message translates to:
  /// **'AI features are off. Turn them on in Settings to use these rules.'**
  String get smartAiOffGroupNote;

  /// No description provided for @smartFieldInUse.
  ///
  /// In en, this message translates to:
  /// **'In use · tap to change'**
  String get smartFieldInUse;

  /// No description provided for @smartFieldOffAi.
  ///
  /// In en, this message translates to:
  /// **'Off while AI features are off'**
  String get smartFieldOffAi;

  /// No description provided for @smartFromFiles.
  ///
  /// In en, this message translates to:
  /// **'From your music files.'**
  String get smartFromFiles;

  /// The rule sheet's hint for a field; empty for fields without one.
  ///
  /// In en, this message translates to:
  /// **'{field, select, mood{A song can have several moods, like happy and party.} energy{From danceability and mood, on a Calm to Energetic scale.} language{Language sung. Shown only when the AI is sure.} folder{Songs in sub-folders count too.} other{}}'**
  String smartHint(String field);

  /// The Tempo (BPM) rule sheet's hint. The numbers are the song info tempo words' cut-offs (tuning.json songTags), 90 and 130 by default.
  ///
  /// In en, this message translates to:
  /// **'Beats per minute. Slow is under {mediumFrom}, fast is {fastFrom} or more.'**
  String smartHintBpm(int mediumFrom, int fastFrom);

  /// No description provided for @smartYearHint.
  ///
  /// In en, this message translates to:
  /// **'{withYear} of {count, plural, =1{1 song has a year in its tags. The rest never match.} other{{count} songs have a year in their tags. The rest never match.}}'**
  String smartYearHint(int withYear, int count);

  /// No description provided for @smartNoPlays.
  ///
  /// In en, this message translates to:
  /// **'No play history yet. It counts from your first play.'**
  String get smartNoPlays;

  /// No description provided for @smartSearchValues.
  ///
  /// In en, this message translates to:
  /// **'{field, select, style{Search styles} key{Search keys} language{Search languages} artist{Search artists} album{Search albums} other{Search folders}}'**
  String smartSearchValues(String field);

  /// No description provided for @smartMoreValues.
  ///
  /// In en, this message translates to:
  /// **'{count} more. Type to find them.'**
  String smartMoreValues(int count);

  /// NEW wording, not in the design. The rule sheet of Style, Key or Language (ai), or Artist, Album or Folder (other), when no song has a value to list.
  ///
  /// In en, this message translates to:
  /// **'{source, select, ai{None detected in your songs yet.} other{None in your songs yet.}}'**
  String smartNoValues(String source);

  /// No description provided for @smartNothingCalled.
  ///
  /// In en, this message translates to:
  /// **'Nothing called “{query}”.'**
  String smartNothingCalled(String query);

  /// No description provided for @smartValueSongs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String smartValueSongs(int count);

  /// No description provided for @smartValueGroupSongs.
  ///
  /// In en, this message translates to:
  /// **'{group} · {count, plural, =1{1 song} other{{count} songs}}'**
  String smartValueGroupSongs(String group, int count);

  /// No description provided for @smartNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'{field, select, bpm{BPM} plays{Times} other{Year}}'**
  String smartNumberLabel(String field);

  /// No description provided for @smartFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get smartFrom;

  /// No description provided for @smartTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get smartTo;

  /// No description provided for @smartAnd.
  ///
  /// In en, this message translates to:
  /// **'and'**
  String get smartAnd;

  /// After the bold count on the rule sheet: 37 songs match with this rule.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{song matches with this rule} other{songs match with this rule}}'**
  String smartLiveMatch(int count);

  /// No description provided for @smartLiveMatchSoFar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{song matches with this rule so far} other{songs match with this rule so far}}'**
  String smartLiveMatchSoFar(int count);

  /// No description provided for @smartPickOneToCount.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one to see how many songs match'**
  String get smartPickOneToCount;

  /// No description provided for @smartPickNumberToCount.
  ///
  /// In en, this message translates to:
  /// **'Pick a number to see how many songs match'**
  String get smartPickNumberToCount;

  /// No description provided for @smartPickLengthToCount.
  ///
  /// In en, this message translates to:
  /// **'Move a handle to see how many songs match'**
  String get smartPickLengthToCount;

  /// No description provided for @smartCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get smartCancel;

  /// No description provided for @smartAddRuleButton.
  ///
  /// In en, this message translates to:
  /// **'Add rule'**
  String get smartAddRuleButton;

  /// No description provided for @smartDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get smartDone;

  /// Mood rule sheet, before the choice 'Any of these' or 'All of these'.
  ///
  /// In en, this message translates to:
  /// **'Songs with'**
  String get smartSongsWith;

  /// No description provided for @smartAnyOfThese.
  ///
  /// In en, this message translates to:
  /// **'Any of these'**
  String get smartAnyOfThese;

  /// No description provided for @smartAllOfThese.
  ///
  /// In en, this message translates to:
  /// **'All of these'**
  String get smartAllOfThese;

  /// No description provided for @smartHowItMatches.
  ///
  /// In en, this message translates to:
  /// **'How it matches'**
  String get smartHowItMatches;

  /// No description provided for @exportPlaylistTitle.
  ///
  /// In en, this message translates to:
  /// **'Export playlist'**
  String get exportPlaylistTitle;

  /// No description provided for @exportAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Export all playlists'**
  String get exportAllTitle;

  /// No description provided for @exportPlaylistSubtitle.
  ///
  /// In en, this message translates to:
  /// **'“{name}” · {count, plural, =1{1 song} other{{count} songs}}'**
  String exportPlaylistSubtitle(String name, int count);

  /// No description provided for @exportAllSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{playlistCount, plural, =1{1 playlist} other{{playlistCount} playlists}}, {songCount, plural, =1{1 song} other{{songCount} songs}}. One file for each playlist.'**
  String exportAllSubtitle(int playlistCount, int songCount);

  /// No description provided for @exportWhoOpens.
  ///
  /// In en, this message translates to:
  /// **'Who will open the file?'**
  String get exportWhoOpens;

  /// No description provided for @exportForPhone.
  ///
  /// In en, this message translates to:
  /// **'For another app on this phone'**
  String get exportForPhone;

  /// No description provided for @exportForPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Lists each song\'s full place on the phone'**
  String get exportForPhoneHint;

  /// No description provided for @exportForComputer.
  ///
  /// In en, this message translates to:
  /// **'For a computer'**
  String get exportForComputer;

  /// No description provided for @exportForComputerHint.
  ///
  /// In en, this message translates to:
  /// **'Works when you copy your whole Music folder over'**
  String get exportForComputerHint;

  /// No description provided for @exportFileLooks.
  ///
  /// In en, this message translates to:
  /// **'What the file looks like'**
  String get exportFileLooks;

  /// Heading over the first file's preview in Export all playlists; all file names follow under the preview.
  ///
  /// In en, this message translates to:
  /// **'First file'**
  String get exportFirstFile;

  /// No description provided for @exportMoreSongs.
  ///
  /// In en, this message translates to:
  /// **'…and {count, plural, =1{1 more song} other{{count} more songs}}'**
  String exportMoreSongs(int count);

  /// Between file names in the list under Export all's preview.
  ///
  /// In en, this message translates to:
  /// **' · '**
  String get exportFileNameSeparator;

  /// No description provided for @exportSaveTo.
  ///
  /// In en, this message translates to:
  /// **'Save to'**
  String get exportSaveTo;

  /// No description provided for @exportChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get exportChange;

  /// No description provided for @exportChangeFolder.
  ///
  /// In en, this message translates to:
  /// **'Change folder, now {folder}'**
  String exportChangeFolder(String folder);

  /// No description provided for @exportUtf8Note.
  ///
  /// In en, this message translates to:
  /// **'Saved as M3U8 text, so Japanese and Korean song names stay correct.'**
  String get exportUtf8Note;

  /// No description provided for @exportShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get exportShare;

  /// No description provided for @exportSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get exportSave;

  /// No description provided for @exportSaved.
  ///
  /// In en, this message translates to:
  /// **'Exported “{name}” ({count, plural, =1{1 song} other{{count} songs}}) to {folder}'**
  String exportSaved(String name, int count, String folder);

  /// No description provided for @exportSavedAll.
  ///
  /// In en, this message translates to:
  /// **'Exported {playlistCount, plural, =1{1 playlist} other{{playlistCount} playlists}} ({songCount, plural, =1{1 song} other{{songCount} songs}}) to {folder}'**
  String exportSavedAll(int playlistCount, int songCount, String folder);

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the file. Try again.'**
  String get exportFailed;

  /// No description provided for @exportLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the songs to export.'**
  String get exportLoadFailed;

  /// No description provided for @exportNothing.
  ///
  /// In en, this message translates to:
  /// **'There are no songs to export.'**
  String get exportNothing;

  /// File name used when a playlist's name has only characters that file names can't hold.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get exportFallbackFileName;

  /// Note on Export playlist for a smart playlist: the file is a fixed copy of its songs.
  ///
  /// In en, this message translates to:
  /// **'Saves the {count, plural, =1{1 song} other{{count} songs}} it holds now. The file will not change later.'**
  String exportSnapshotNote(int count);

  /// Note on Export all playlists when smart playlists are in it.
  ///
  /// In en, this message translates to:
  /// **'Smart playlists save the songs they hold now. The files will not change later.'**
  String get exportSnapshotNoteAll;

  /// The first Export sheet: the playlist file, or a .zip with the songs too.
  ///
  /// In en, this message translates to:
  /// **'Export “{name}”'**
  String exportChoiceTitle(String name);

  /// Under exportChoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}. What do you want to save?'**
  String exportChoiceSubtitle(int count);

  /// First choice: an .m3u8 file.
  ///
  /// In en, this message translates to:
  /// **'Playlist file only'**
  String get exportChoiceFile;

  /// Under exportChoiceFile.
  ///
  /// In en, this message translates to:
  /// **'A small .m3u8 file. The songs stay where they are.'**
  String get exportChoiceFileHint;

  /// Second choice: a .zip.
  ///
  /// In en, this message translates to:
  /// **'Playlist and its songs'**
  String get exportChoiceZip;

  /// Under exportChoiceZip, until the files are measured.
  ///
  /// In en, this message translates to:
  /// **'One .zip with the playlist file and the {count, plural, =1{1 song file} other{{count} song files}}'**
  String exportChoiceZipHint(int count);

  /// Under exportChoiceZip; size is exportMegabytes or exportGigabytes.
  ///
  /// In en, this message translates to:
  /// **'One .zip with the playlist file and the {count, plural, =1{1 song file} other{{count} song files}} · {size}'**
  String exportChoiceZipHintSize(int count, String size);

  /// For a smart playlist or a sound mix.
  ///
  /// In en, this message translates to:
  /// **'Saves the {count, plural, =1{1 song} other{{count} songs}} it holds now.'**
  String exportChoiceSnapshot(int count);

  /// A file size.
  ///
  /// In en, this message translates to:
  /// **'{count} MB'**
  String exportMegabytes(int count);

  /// A file size with one decimal.
  ///
  /// In en, this message translates to:
  /// **'{amount} GB'**
  String exportGigabytes(String amount);

  /// The .zip sheet's title.
  ///
  /// In en, this message translates to:
  /// **'Save “{file}”'**
  String exportZipTitle(String file);

  /// Files in the .zip and their size.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}} · {size}'**
  String exportZipSubtitle(int count, String size);

  /// Heading over the first file names.
  ///
  /// In en, this message translates to:
  /// **'Inside the .zip'**
  String get exportZipInside;

  /// Under the first file names.
  ///
  /// In en, this message translates to:
  /// **'…and {count, plural, =1{1 more song file} other{{count} more song files}}'**
  String exportZipMore(int count);

  /// Under the file names.
  ///
  /// In en, this message translates to:
  /// **'The playlist file points to the songs next to it, so it works wherever the .zip is unpacked.'**
  String get exportZipNote;

  /// The phone's Download folder, as Android calls it.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get exportZipDownload;

  /// Closes the .zip sheet, or stops the saving.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get exportCancel;

  /// Over the progress bar; both are sizes.
  ///
  /// In en, this message translates to:
  /// **'Saving… {done} of {total}'**
  String exportZipSaving(String done, String total);

  /// Message after the .zip is whole.
  ///
  /// In en, this message translates to:
  /// **'Saved “{file}” to {folder}'**
  String exportZipSaved(String file, String folder);

  /// Message after Cancel while the .zip was being written.
  ///
  /// In en, this message translates to:
  /// **'Export stopped. Nothing was saved.'**
  String get exportZipStopped;

  /// On the .zip sheet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song file can’t be read, so it is left out.} other{{count} song files can’t be read, so they are left out.}}'**
  String exportZipLeftOut(int count);

  /// On the .zip sheet.
  ///
  /// In en, this message translates to:
  /// **'Not enough space for {size}. Nothing was saved.'**
  String exportZipNoSpace(String size);

  /// On the .zip sheet: an SD card with a 4 GB limit per file.
  ///
  /// In en, this message translates to:
  /// **'This storage can’t hold a file of {size}. Nothing was saved.'**
  String exportZipTooLarge(String size);

  /// On the .zip sheet: a song file went away while saving.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read “{file}”. Nothing was saved.'**
  String exportZipSongUnreadable(String file);

  /// On the .zip sheet.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save in this folder. Nothing was saved.'**
  String get exportZipFolderGone;

  /// On the .zip sheet, for any other reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the .zip. Nothing was saved.'**
  String get exportZipFailed;

  /// Message at the next start; the half file was deleted.
  ///
  /// In en, this message translates to:
  /// **'The app closed before “{file}” was saved. Export it again.'**
  String exportZipInterrupted(String file);

  /// No description provided for @searchFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Search songs, artists, albums, playlists and lyrics'**
  String get searchFieldLabel;

  /// No description provided for @searchFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Songs, artists, albums, lyrics'**
  String get searchFieldHint;

  /// No description provided for @searchClearField.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchClearField;

  /// No description provided for @searchRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get searchRecent;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClear;

  /// No description provided for @searchRecentEmpty.
  ///
  /// In en, this message translates to:
  /// **'Searches you run show here. They stay on this phone.'**
  String get searchRecentEmpty;

  /// No description provided for @searchRemoveRecent.
  ///
  /// In en, this message translates to:
  /// **'Remove {query} from recent searches'**
  String searchRemoveRecent(String query);

  /// No description provided for @searchRecentCleared.
  ///
  /// In en, this message translates to:
  /// **'Recent searches cleared'**
  String get searchRecentCleared;

  /// No description provided for @searchBrowseBy.
  ///
  /// In en, this message translates to:
  /// **'Browse by'**
  String get searchBrowseBy;

  /// No description provided for @searchBrowseStyles.
  ///
  /// In en, this message translates to:
  /// **'Styles'**
  String get searchBrowseStyles;

  /// No description provided for @searchBrowseLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages sung'**
  String get searchBrowseLanguages;

  /// No description provided for @searchChipLabel.
  ///
  /// In en, this message translates to:
  /// **'{label}, {count, plural, =1{1 song} other{{count} songs}}'**
  String searchChipLabel(String label, int count);

  /// No description provided for @searchGroupSongs.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get searchGroupSongs;

  /// No description provided for @searchGroupArtists.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get searchGroupArtists;

  /// No description provided for @searchGroupAlbums.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get searchGroupAlbums;

  /// No description provided for @searchGroupPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get searchGroupPlaylists;

  /// No description provided for @searchSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get searchSeeAll;

  /// No description provided for @searchShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get searchShowLess;

  /// No description provided for @searchArtistAndAlbum.
  ///
  /// In en, this message translates to:
  /// **'{artist} · {album}'**
  String searchArtistAndAlbum(String artist, String album);

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results for “{query}”'**
  String searchNoResults(String query);

  /// No description provided for @searchNoResultsHint.
  ///
  /// In en, this message translates to:
  /// **'Check the spelling, or try fewer words, an artist name or one line of the lyrics.'**
  String get searchNoResultsHint;

  /// No description provided for @searchClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchClearSearch;

  /// No description provided for @searchLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your library for search'**
  String get searchLoadFailed;

  /// No description provided for @searchArtistRow.
  ///
  /// In en, this message translates to:
  /// **'Artist · {count, plural, =1{1 song} other{{count} songs}}'**
  String searchArtistRow(int count);

  /// No description provided for @searchAlbumRow.
  ///
  /// In en, this message translates to:
  /// **'Album · {count, plural, =1{1 song} other{{count} songs}}'**
  String searchAlbumRow(int count);

  /// No description provided for @searchFavouritesRow.
  ///
  /// In en, this message translates to:
  /// **'Playlist · {count, plural, =0{Your hearted songs} =1{1 song} other{{count} songs}}'**
  String searchFavouritesRow(int count);

  /// No description provided for @searchPlaylistRow.
  ///
  /// In en, this message translates to:
  /// **'Playlist · {count, plural, =0{No songs yet} =1{1 song} other{{count} songs}}'**
  String searchPlaylistRow(int count);

  /// No description provided for @searchSmartPlaylistRow.
  ///
  /// In en, this message translates to:
  /// **'Smart playlist · {count, plural, =1{1 song} other{{count} songs}}'**
  String searchSmartPlaylistRow(int count);

  /// No description provided for @searchSoundMixRow.
  ///
  /// In en, this message translates to:
  /// **'Sound mix · {count, plural, =1{1 song} other{{count} songs}}'**
  String searchSoundMixRow(int count);

  /// No description provided for @searchBrowseNoteAnalysing.
  ///
  /// In en, this message translates to:
  /// **'Counts cover the songs analysed so far.'**
  String get searchBrowseNoteAnalysing;

  /// No description provided for @searchBrowseHoldHint.
  ///
  /// In en, this message translates to:
  /// **'Hold a language to hide it.'**
  String get searchBrowseHoldHint;

  /// No description provided for @searchHidLanguage.
  ///
  /// In en, this message translates to:
  /// **'Hid “{label}”. Its {count, plural, =1{1 song stays} other{{count} songs stay}}.'**
  String searchHidLanguage(String label, int count);

  /// No description provided for @searchVocals.
  ///
  /// In en, this message translates to:
  /// **'Vocals'**
  String get searchVocals;

  /// No description provided for @searchInstrumental.
  ///
  /// In en, this message translates to:
  /// **'Instrumental'**
  String get searchInstrumental;

  /// No description provided for @searchClearBlocks.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get searchClearBlocks;

  /// No description provided for @searchJoin.
  ///
  /// In en, this message translates to:
  /// **'{join, select, and{and} other{or}}'**
  String searchJoin(String join);

  /// No description provided for @searchJoinLabel.
  ///
  /// In en, this message translates to:
  /// **'{join, select, and{Joined with and. Change to or} other{Joined with or. Change to and}}'**
  String searchJoinLabel(String join);

  /// No description provided for @searchBlockKind.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, style{style} language{language} voice{voice} mood{mood} other{instrument}}'**
  String searchBlockKind(String kind);

  /// No description provided for @searchRemoveBlock.
  ///
  /// In en, this message translates to:
  /// **'Remove {label} ({kind}) from the search'**
  String searchRemoveBlock(String label, String kind);

  /// No description provided for @searchPhraseLanguage.
  ///
  /// In en, this message translates to:
  /// **'sung in {language}'**
  String searchPhraseLanguage(String language);

  /// No description provided for @searchPhraseVocals.
  ///
  /// In en, this message translates to:
  /// **'with vocals'**
  String get searchPhraseVocals;

  /// No description provided for @searchPhraseInstrumental.
  ///
  /// In en, this message translates to:
  /// **'instrumental'**
  String get searchPhraseInstrumental;

  /// A mood inside 'Songs that are J-pop and good for a party'.
  ///
  /// In en, this message translates to:
  /// **'{mood, select, relaxed{relaxed} happy{happy} sad{sad} aggressive{aggressive} party{good for a party} other{acoustic}}'**
  String searchPhraseMood(String mood);

  /// A mood after 'with': 'Songs with piano and a sad feel'.
  ///
  /// In en, this message translates to:
  /// **'{mood, select, relaxed{a relaxed feel} happy{a happy feel} sad{a sad feel} aggressive{an aggressive feel} party{a party feel} other{an acoustic feel}}'**
  String searchPhraseMoodFeel(String mood);

  /// 'Songs with piano and J-pop and with a sad feel'.
  ///
  /// In en, this message translates to:
  /// **'with {feel}'**
  String searchPhraseWithFeel(String feel);

  /// No description provided for @searchPhraseInstrument.
  ///
  /// In en, this message translates to:
  /// **'with {instrument}'**
  String searchPhraseInstrument(String instrument);

  /// No description provided for @searchWordsOr.
  ///
  /// In en, this message translates to:
  /// **'{left} or {right}'**
  String searchWordsOr(String left, String right);

  /// No description provided for @searchWordsAnd.
  ///
  /// In en, this message translates to:
  /// **'{left} and {right}'**
  String searchWordsAnd(String left, String right);

  /// No description provided for @searchWordsGroup.
  ///
  /// In en, this message translates to:
  /// **'({words})'**
  String searchWordsGroup(String words);

  /// No description provided for @searchWordsEitherThenAll.
  ///
  /// In en, this message translates to:
  /// **'{either}, and {rest}'**
  String searchWordsEitherThenAll(String either, String rest);

  /// No description provided for @searchSentenceThatAre.
  ///
  /// In en, this message translates to:
  /// **'Songs that are {words}'**
  String searchSentenceThatAre(String words);

  /// No description provided for @searchSentence.
  ///
  /// In en, this message translates to:
  /// **'Songs {words}'**
  String searchSentence(String words);

  /// No description provided for @searchSentenceWithText.
  ///
  /// In en, this message translates to:
  /// **'{sentence}, and match “{text}”'**
  String searchSentenceWithText(String sentence, String text);

  /// No description provided for @searchSentenceCount.
  ///
  /// In en, this message translates to:
  /// **'· {count, plural, =1{1 song} other{{count} songs}}'**
  String searchSentenceCount(int count);

  /// Now playing's "Playing from" after playing a Search result with text typed (design tonal-search.js).
  ///
  /// In en, this message translates to:
  /// **'Search “{text}”'**
  String searchPlayingFromText(String text);

  /// "Playing from" after playing a Search result with building blocks on and no text: 'Search: J-pop or K-pop'.
  ///
  /// In en, this message translates to:
  /// **'Search: {blocks}'**
  String searchPlayingFromBlocks(String blocks);

  /// "Playing from" with text typed and building blocks on: 'Search “blue” · J-pop or K-pop'.
  ///
  /// In en, this message translates to:
  /// **'Search “{text}” · {blocks}'**
  String searchPlayingFromTextAndBlocks(String text, String blocks);

  /// No description provided for @searchOpenLabelPage.
  ///
  /// In en, this message translates to:
  /// **'Open {label} page'**
  String searchOpenLabelPage(String label);

  /// No description provided for @searchAddToSearch.
  ///
  /// In en, this message translates to:
  /// **'Add to search:'**
  String get searchAddToSearch;

  /// No description provided for @searchSuggestionMeta.
  ///
  /// In en, this message translates to:
  /// **'· {kind} · {count}'**
  String searchSuggestionMeta(String kind, int count);

  /// No description provided for @searchSuggestionLabel.
  ///
  /// In en, this message translates to:
  /// **'Add {label}, {kind}, {count, plural, =1{1 song} other{{count} songs}}, to the search'**
  String searchSuggestionLabel(String label, String kind, int count);

  /// No description provided for @searchBlocksNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No songs match {blocks}'**
  String searchBlocksNoMatch(String blocks);

  /// No description provided for @searchBlocksNoMatchWithText.
  ///
  /// In en, this message translates to:
  /// **'No songs match {blocks} and “{text}”'**
  String searchBlocksNoMatchWithText(String blocks, String text);

  /// No description provided for @searchBlocksNoMatchHintMany.
  ///
  /// In en, this message translates to:
  /// **'Remove a block above, or join them with “or”.'**
  String get searchBlocksNoMatchHintMany;

  /// No description provided for @searchBlocksNoMatchHintOne.
  ///
  /// In en, this message translates to:
  /// **'Try another word, or remove the block above.'**
  String get searchBlocksNoMatchHintOne;

  /// No description provided for @searchSwitchToOr.
  ///
  /// In en, this message translates to:
  /// **'Switch to or'**
  String get searchSwitchToOr;

  /// No description provided for @searchFilterName.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, voice{Voice} style{Style} language{Language} mood{Mood} other{Instruments}}'**
  String searchFilterName(String kind);

  /// No description provided for @searchFilterPicked.
  ///
  /// In en, this message translates to:
  /// **'{name}, {count} picked'**
  String searchFilterPicked(String name, int count);

  /// No description provided for @searchPickerFindStyle.
  ///
  /// In en, this message translates to:
  /// **'Find a style'**
  String get searchPickerFindStyle;

  /// No description provided for @searchPickerFindInstrument.
  ///
  /// In en, this message translates to:
  /// **'Find an instrument'**
  String get searchPickerFindInstrument;

  /// No description provided for @searchPickerHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to add. Tap a picked one to take it out.'**
  String get searchPickerHint;

  /// No description provided for @searchPickerFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Find a label to add'**
  String get searchPickerFieldLabel;

  /// No description provided for @searchPickerStylesCapped.
  ///
  /// In en, this message translates to:
  /// **'Showing the {shown} biggest of {total} styles. Type to find the rest.'**
  String searchPickerStylesCapped(int shown, int total);

  /// No description provided for @searchPickerKeepTyping.
  ///
  /// In en, this message translates to:
  /// **'Keep typing to see more.'**
  String get searchPickerKeepTyping;

  /// No description provided for @searchPickerNone.
  ///
  /// In en, this message translates to:
  /// **'No label starts with “{query}”'**
  String searchPickerNone(String query);

  /// No description provided for @searchPickerNoneHint.
  ///
  /// In en, this message translates to:
  /// **'Only labels your songs have are listed.'**
  String get searchPickerNoneHint;

  /// Search, a filter's list (Voice, Style, Language, Mood, Instruments) while no song has labels.
  ///
  /// In en, this message translates to:
  /// **'Labels show here once your songs are analysed.'**
  String get searchPickerNotAnalysed;

  /// No description provided for @searchPickerShowSongs.
  ///
  /// In en, this message translates to:
  /// **'Show {count, plural, =1{1 song} other{{count} songs}}'**
  String searchPickerShowSongs(int count);

  /// No description provided for @searchPickerDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get searchPickerDone;

  /// No description provided for @nowPlayingPlayingFrom.
  ///
  /// In en, this message translates to:
  /// **'Playing from'**
  String get nowPlayingPlayingFrom;

  /// No description provided for @nowPlayingClose.
  ///
  /// In en, this message translates to:
  /// **'Close Now playing'**
  String get nowPlayingClose;

  /// No description provided for @nowPlayingNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing is playing'**
  String get nowPlayingNothing;

  /// No description provided for @nowPlayingAddFavourite.
  ///
  /// In en, this message translates to:
  /// **'Add to Favourites'**
  String get nowPlayingAddFavourite;

  /// No description provided for @nowPlayingRemoveFavourite.
  ///
  /// In en, this message translates to:
  /// **'Remove from Favourites'**
  String get nowPlayingRemoveFavourite;

  /// No description provided for @nowPlayingAddedToFavourites.
  ///
  /// In en, this message translates to:
  /// **'Added to Favourites'**
  String get nowPlayingAddedToFavourites;

  /// No description provided for @nowPlayingRemovedFromFavourites.
  ///
  /// In en, this message translates to:
  /// **'Removed from Favourites'**
  String get nowPlayingRemovedFromFavourites;

  /// No description provided for @nowPlayingRepeatOff.
  ///
  /// In en, this message translates to:
  /// **'Repeat off'**
  String get nowPlayingRepeatOff;

  /// No description provided for @nowPlayingRepeatAll.
  ///
  /// In en, this message translates to:
  /// **'Repeat all'**
  String get nowPlayingRepeatAll;

  /// No description provided for @nowPlayingRepeatOne.
  ///
  /// In en, this message translates to:
  /// **'Repeat this song'**
  String get nowPlayingRepeatOne;

  /// Screen reader, on the tag chip of Now playing: "Double-tap to open Song info".
  ///
  /// In en, this message translates to:
  /// **'open Song info'**
  String get aiTagOpenHint;

  /// No description provided for @nowPlayingSeek.
  ///
  /// In en, this message translates to:
  /// **'Position in song'**
  String get nowPlayingSeek;

  /// No description provided for @nowPlayingSeekValue.
  ///
  /// In en, this message translates to:
  /// **'{position} of {duration}'**
  String nowPlayingSeekValue(String position, String duration);

  /// No description provided for @nowPlayingMoreLikeThis.
  ///
  /// In en, this message translates to:
  /// **'More like this'**
  String get nowPlayingMoreLikeThis;

  /// No description provided for @nowPlayingSongInfo.
  ///
  /// In en, this message translates to:
  /// **'Song info'**
  String get nowPlayingSongInfo;

  /// No description provided for @nowPlayingQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get nowPlayingQueue;

  /// No description provided for @nowPlayingMoreLikeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Songs in your library that sound close to {title}.'**
  String nowPlayingMoreLikeSubtitle(String title);

  /// No description provided for @nowPlayingVeryClose.
  ///
  /// In en, this message translates to:
  /// **'Very close match'**
  String get nowPlayingVeryClose;

  /// No description provided for @nowPlayingCloseMatch.
  ///
  /// In en, this message translates to:
  /// **'Close match'**
  String get nowPlayingCloseMatch;

  /// No description provided for @nowPlayingLooselySimilar.
  ///
  /// In en, this message translates to:
  /// **'Loosely similar'**
  String get nowPlayingLooselySimilar;

  /// No description provided for @nowPlayingMoreLikeNone.
  ///
  /// In en, this message translates to:
  /// **'No other songs in your library sound close to this one yet.'**
  String get nowPlayingMoreLikeNone;

  /// No description provided for @nowPlayingMoreLikeError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find songs like this one. Try again later.'**
  String get nowPlayingMoreLikeError;

  /// No description provided for @nowPlayingPlayTheseNext.
  ///
  /// In en, this message translates to:
  /// **'Play these next'**
  String get nowPlayingPlayTheseNext;

  /// No description provided for @nowPlayingUpNext.
  ///
  /// In en, this message translates to:
  /// **'Up next: {count, plural, =1{1 song} other{{count} songs}} that sound like this'**
  String nowPlayingUpNext(int count);

  /// No description provided for @nowPlayingPlaySong.
  ///
  /// In en, this message translates to:
  /// **'Play {title}'**
  String nowPlayingPlaySong(String title);

  /// No description provided for @nowPlayingSongInfoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{title} · {artist}'**
  String nowPlayingSongInfoSubtitle(String title, String artist);

  /// No description provided for @nowPlayingRatingLabel.
  ///
  /// In en, this message translates to:
  /// **'Your rating · optional'**
  String get nowPlayingRatingLabel;

  /// No description provided for @nowPlayingRateStars.
  ///
  /// In en, this message translates to:
  /// **'{stars, plural, =1{1 star} other{{stars} stars}}'**
  String nowPlayingRateStars(int stars);

  /// No description provided for @nowPlayingRatingNote.
  ///
  /// In en, this message translates to:
  /// **'You can use ratings as a filter in playlists.'**
  String get nowPlayingRatingNote;

  /// No description provided for @nowPlayingRatingNoteRated.
  ///
  /// In en, this message translates to:
  /// **'Tap the same star again to clear. You can use ratings as a filter in playlists.'**
  String get nowPlayingRatingNoteRated;

  /// No description provided for @nowPlayingTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get nowPlayingTagsLabel;

  /// No description provided for @nowPlayingNotAnalysed.
  ///
  /// In en, this message translates to:
  /// **'Not analysed yet'**
  String get nowPlayingNotAnalysed;

  /// Song info, instead of the tags, for a song that Suzu tried to analyse and could not. The Loudness card below says why.
  ///
  /// In en, this message translates to:
  /// **'Can’t be analysed'**
  String get nowPlayingCantAnalyse;

  /// No description provided for @nowPlayingStyleLabel.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get nowPlayingStyleLabel;

  /// No description provided for @nowPlayingVoiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get nowPlayingVoiceLabel;

  /// No description provided for @nowPlayingLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get nowPlayingLanguageLabel;

  /// No description provided for @nowPlayingTempoLabel.
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get nowPlayingTempoLabel;

  /// No description provided for @nowPlayingKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get nowPlayingKeyLabel;

  /// No description provided for @nowPlayingMoodLabel.
  ///
  /// In en, this message translates to:
  /// **'Mood'**
  String get nowPlayingMoodLabel;

  /// No description provided for @nowPlayingEnergyLabel.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get nowPlayingEnergyLabel;

  /// No description provided for @nowPlayingHintSure.
  ///
  /// In en, this message translates to:
  /// **'Fairly sure'**
  String get nowPlayingHintSure;

  /// No description provided for @nowPlayingHintMaybe.
  ///
  /// In en, this message translates to:
  /// **'Not sure, a rough guess'**
  String get nowPlayingHintMaybe;

  /// No description provided for @nowPlayingHintUnsure.
  ///
  /// In en, this message translates to:
  /// **'Too unsure to name'**
  String get nowPlayingHintUnsure;

  /// No description provided for @nowPlayingFixedByYou.
  ///
  /// In en, this message translates to:
  /// **'Fixed by you'**
  String get nowPlayingFixedByYou;

  /// No description provided for @nowPlayingVocals.
  ///
  /// In en, this message translates to:
  /// **'Vocals'**
  String get nowPlayingVocals;

  /// No description provided for @nowPlayingInstrumental.
  ///
  /// In en, this message translates to:
  /// **'Instrumental'**
  String get nowPlayingInstrumental;

  /// No description provided for @nowPlayingLanguageUnsure.
  ///
  /// In en, this message translates to:
  /// **'Unsure'**
  String get nowPlayingLanguageUnsure;

  /// No description provided for @nowPlayingLanguageMaybe.
  ///
  /// In en, this message translates to:
  /// **'Maybe {language}, too unsure to show'**
  String nowPlayingLanguageMaybe(String language);

  /// No description provided for @nowPlayingNoSinging.
  ///
  /// In en, this message translates to:
  /// **'No singing'**
  String get nowPlayingNoSinging;

  /// No description provided for @nowPlayingTempo.
  ///
  /// In en, this message translates to:
  /// **'{bpm} BPM ({speed, select, slow{slow} medium{medium} other{fast}})'**
  String nowPlayingTempo(int bpm, String speed);

  /// No description provided for @nowPlayingEnergyCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get nowPlayingEnergyCalm;

  /// No description provided for @nowPlayingEnergyEnergetic.
  ///
  /// In en, this message translates to:
  /// **'Energetic'**
  String get nowPlayingEnergyEnergetic;

  /// No description provided for @nowPlayingFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get nowPlayingFile;

  /// No description provided for @nowPlayingLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get nowPlayingLength;

  /// No description provided for @nowPlayingMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get nowPlayingMenuLabel;

  /// Quick action under the player: opens Add to playlist.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get nowPlayingAdd;

  /// No description provided for @nowPlayingAddLabel.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get nowPlayingAddLabel;

  /// No description provided for @sleepTimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get sleepTimerTitle;

  /// No description provided for @sleepTimerMenuOn.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer · on'**
  String get sleepTimerMenuOn;

  /// No description provided for @sleepTimerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Music fades out and stops.'**
  String get sleepTimerSubtitle;

  /// No description provided for @sleepTimerMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String sleepTimerMinutes(int minutes);

  /// No description provided for @sleepTimerOneHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get sleepTimerOneHour;

  /// No description provided for @sleepTimerEndOfSong.
  ///
  /// In en, this message translates to:
  /// **'End of this song'**
  String get sleepTimerEndOfSong;

  /// No description provided for @sleepTimerTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off the timer'**
  String get sleepTimerTurnOff;

  /// Pop-up after setting the timer; time is a choice such as '30 minutes' or '1 hour'.
  ///
  /// In en, this message translates to:
  /// **'Music stops in {time}'**
  String sleepTimerStopsIn(String time);

  /// No description provided for @sleepTimerStopsAfterSong.
  ///
  /// In en, this message translates to:
  /// **'Music stops after this song'**
  String get sleepTimerStopsAfterSong;

  /// No description provided for @sleepTimerCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get sleepTimerCancel;

  /// No description provided for @sleepTimerOff.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer off'**
  String get sleepTimerOff;

  /// Two short texts shown on one line, e.g. a label and its group, or a tempo name and its range.
  ///
  /// In en, this message translates to:
  /// **'{first} · {second}'**
  String libraryJoined(String first, String second);

  /// A filter or label chip with its song count.
  ///
  /// In en, this message translates to:
  /// **'{label}  {count}'**
  String libraryChipCount(String label, int count);

  /// No description provided for @queueTitle.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queueTitle;

  /// No description provided for @queueClose.
  ///
  /// In en, this message translates to:
  /// **'Close queue'**
  String get queueClose;

  /// No description provided for @queueNowPlaying.
  ///
  /// In en, this message translates to:
  /// **'NOW PLAYING'**
  String get queueNowPlaying;

  /// No description provided for @queuePlayingFrom.
  ///
  /// In en, this message translates to:
  /// **'Playing from {listName}'**
  String queuePlayingFrom(String listName);

  /// Queue heading over the songs the user added with Play next; the count line under it is queueAddedByYouCount.
  ///
  /// In en, this message translates to:
  /// **'Added by you'**
  String get queueAddedByYou;

  /// Line under the Added by you heading: '3 songs · play next'.
  ///
  /// In en, this message translates to:
  /// **'{songs} · play next'**
  String queueAddedByYouCount(String songs);

  /// No description provided for @queueUpNext.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get queueUpNext;

  /// No description provided for @queueThenFrom.
  ///
  /// In en, this message translates to:
  /// **'Then from {listName}'**
  String queueThenFrom(String listName);

  /// Left side of the Show more card under Up next: how many songs are not shown yet.
  ///
  /// In en, this message translates to:
  /// **'{hidden, plural, =1{1 more song} other{{hidden} more songs}}'**
  String queueMoreSongs(int hidden);

  /// Right side of the Show more card: how many songs a tap adds (the page size, or fewer when fewer are left).
  ///
  /// In en, this message translates to:
  /// **'Show {count} more'**
  String queueShowMore(int count);

  /// No description provided for @queuePlayNext.
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get queuePlayNext;

  /// No description provided for @queueRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get queueRemove;

  /// No description provided for @queueRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed “{title}”'**
  String queueRemoved(String title);

  /// Pop-up after Play next on one song (Queue ⋮, any song ⋮, selection of one), naming the song like Removed “{title}” does.
  ///
  /// In en, this message translates to:
  /// **'“{title}” plays next'**
  String queuePlaysNext(String title);

  /// Pop-up after Play next on several songs at once (selection mode, a list menu): '3 songs play next'.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song plays next} other{{count} songs play next}}'**
  String queuePlaysNextCount(int count);

  /// No description provided for @queueDragHandle.
  ///
  /// In en, this message translates to:
  /// **'Reorder {title}. Long-press and drag to move it.'**
  String queueDragHandle(String title);

  /// No description provided for @queueEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing up next'**
  String get queueEmptyTitle;

  /// No description provided for @queueEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'When this song ends, the music stops.'**
  String get queueEmptyMessage;

  /// No description provided for @queuePlayMoreLikeThis.
  ///
  /// In en, this message translates to:
  /// **'Play more like this'**
  String get queuePlayMoreLikeThis;

  /// Button above Now playing on the Queue page that shows or hides the songs before this one in the queue. They may never have played: the user can start in the middle of a list.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song before this one} other{{count} songs before this one}}'**
  String queueHistory(int count);

  /// The same button, greyed out, when the first song of the queue plays.
  ///
  /// In en, this message translates to:
  /// **'No songs before this one'**
  String get queueNoHistory;

  /// Under the list of songs before this one when there are more than it shows.
  ///
  /// In en, this message translates to:
  /// **'Showing the last {shown} of {total}'**
  String queueHistoryShowingLast(int shown, int total);

  /// Screen reader label of a History row: a tap plays that song again.
  ///
  /// In en, this message translates to:
  /// **'Play {title}'**
  String queuePlaySong(String title);

  /// Link at the right of the Added by you heading: takes every song the user added with Play next out of the queue.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get queueClear;

  /// Pop-up after Clear on the Added by you heading, with Undo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Cleared 1 song you added} other{Cleared {count} songs you added}}'**
  String queueCleared(int count);

  /// Between the example song names in a Home mix title: 'Paper Lanterns, Ember Road'.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get homeMixNamesSeparator;

  /// Between the example song names in a mix title.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get mixesNamesSeparator;

  /// Between style names in a mix guess line: 'Sounds like J-pop, Trance'.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get mixesStylesSeparator;

  /// Between style names in the style tag: 'Pop · K-pop'.
  ///
  /// In en, this message translates to:
  /// **' · '**
  String get nowPlayingStyleSeparator;

  /// No description provided for @nowPlayingEnergyLevel.
  ///
  /// In en, this message translates to:
  /// **'{word, select, calm{Calm} steady{Steady} other{Energetic}}'**
  String nowPlayingEnergyLevel(String word);

  /// No description provided for @tagFixTitle.
  ///
  /// In en, this message translates to:
  /// **'{field, select, style{Wrong style?} language{Wrong language?} vocals{Singing or instrumental?} bpm{Wrong tempo?} longFile{Mix or one piece?} other{Wrong key?}}'**
  String tagFixTitle(String field);

  /// No description provided for @tagFixSongLine.
  ///
  /// In en, this message translates to:
  /// **'{title} · {artist}'**
  String tagFixSongLine(String title, String artist);

  /// No description provided for @tagFixBackToSongInfo.
  ///
  /// In en, this message translates to:
  /// **'Back to song info'**
  String get tagFixBackToSongInfo;

  /// No description provided for @aiTagMix.
  ///
  /// In en, this message translates to:
  /// **'Mix of many songs'**
  String get aiTagMix;

  /// No description provided for @aiTagMixStyle.
  ///
  /// In en, this message translates to:
  /// **'Mix · {style}'**
  String aiTagMixStyle(String style);

  /// No description provided for @songInfoLongFileLabel.
  ///
  /// In en, this message translates to:
  /// **'Long file'**
  String get songInfoLongFileLabel;

  /// No description provided for @songInfoLongFileMix.
  ///
  /// In en, this message translates to:
  /// **'Mix of many songs'**
  String get songInfoLongFileMix;

  /// No description provided for @songInfoLongFileMixHint.
  ///
  /// In en, this message translates to:
  /// **'Tempo and key change from song to song'**
  String get songInfoLongFileMixHint;

  /// No description provided for @songInfoLongFileOnePiece.
  ///
  /// In en, this message translates to:
  /// **'One piece'**
  String get songInfoLongFileOnePiece;

  /// No description provided for @songInfoLongFileOnePieceHint.
  ///
  /// In en, this message translates to:
  /// **'One song, with its own tempo and key'**
  String get songInfoLongFileOnePieceHint;

  /// No description provided for @songInfoAppSaid.
  ///
  /// In en, this message translates to:
  /// **'The app said: {value}'**
  String songInfoAppSaid(String value);

  /// No description provided for @songInfoMixValue.
  ///
  /// In en, this message translates to:
  /// **'Mix'**
  String get songInfoMixValue;

  /// No description provided for @songInfoMixChanges.
  ///
  /// In en, this message translates to:
  /// **'Changes from song to song'**
  String get songInfoMixChanges;

  /// No description provided for @songInfoMixBlend.
  ///
  /// In en, this message translates to:
  /// **'A blend of the whole mix'**
  String get songInfoMixBlend;

  /// No description provided for @songInfoMixBlendRough.
  ///
  /// In en, this message translates to:
  /// **'A blend of the whole mix, a rough guess'**
  String get songInfoMixBlendRough;

  /// No description provided for @songInfoMixLanguage.
  ///
  /// In en, this message translates to:
  /// **'From one part of the mix'**
  String get songInfoMixLanguage;

  /// No description provided for @tagFixAppGuessed.
  ///
  /// In en, this message translates to:
  /// **'The app guessed'**
  String get tagFixAppGuessed;

  /// No description provided for @tagFixLongMixNote.
  ///
  /// In en, this message translates to:
  /// **'Over {minutes} minutes, and “{word}” is in its name.'**
  String tagFixLongMixNote(int minutes, String word);

  /// No description provided for @tagFixLongOnePieceNote.
  ///
  /// In en, this message translates to:
  /// **'Over {minutes} minutes, but no word like “mix” in its name.'**
  String tagFixLongOnePieceNote(int minutes);

  /// No description provided for @tagFixThisIsMix.
  ///
  /// In en, this message translates to:
  /// **'This is a mix'**
  String get tagFixThisIsMix;

  /// No description provided for @tagFixThisIsMixDetail.
  ///
  /// In en, this message translates to:
  /// **'Many songs in one file. Tempo and key show “Mix”, and it stays out of tempo and key filters.'**
  String get tagFixThisIsMixDetail;

  /// No description provided for @tagFixThisIsOnePiece.
  ///
  /// In en, this message translates to:
  /// **'This is one piece'**
  String get tagFixThisIsOnePiece;

  /// No description provided for @tagFixThisIsOnePieceDetail.
  ///
  /// In en, this message translates to:
  /// **'One long song or piece. It shows its own tempo and key.'**
  String get tagFixThisIsOnePieceDetail;

  /// No description provided for @tagFixMarkedMix.
  ///
  /// In en, this message translates to:
  /// **'Marked as a mix'**
  String get tagFixMarkedMix;

  /// No description provided for @tagFixMarkedOnePiece.
  ///
  /// In en, this message translates to:
  /// **'Marked as one piece'**
  String get tagFixMarkedOnePiece;

  /// No description provided for @tagFixBackToApp.
  ///
  /// In en, this message translates to:
  /// **'Back to the app’s guess'**
  String get tagFixBackToApp;

  /// No description provided for @tagFixMixGuess.
  ///
  /// In en, this message translates to:
  /// **'Mix (changes from song to song)'**
  String get tagFixMixGuess;

  /// No description provided for @tagFixMixHeardTempo.
  ///
  /// In en, this message translates to:
  /// **'For the middle {minutes} minutes it heard {bpm} BPM.'**
  String tagFixMixHeardTempo(int minutes, int bpm);

  /// No description provided for @tagFixMixHeardKey.
  ///
  /// In en, this message translates to:
  /// **'For the middle {minutes} minutes it heard {key}.'**
  String tagFixMixHeardKey(int minutes, String key);

  /// No description provided for @tagFixAiGuessed.
  ///
  /// In en, this message translates to:
  /// **'The AI guessed'**
  String get tagFixAiGuessed;

  /// No description provided for @tagFixPickRight.
  ///
  /// In en, this message translates to:
  /// **'Pick the right answer'**
  String get tagFixPickRight;

  /// No description provided for @tagFixStyleGuessNote.
  ///
  /// In en, this message translates to:
  /// **'Songs show under each guess of {percent}% or more.'**
  String tagFixStyleGuessNote(int percent);

  /// No description provided for @tagFixPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String tagFixPercent(int percent);

  /// No description provided for @tagFixLanguageSure.
  ///
  /// In en, this message translates to:
  /// **'{percent}% sure'**
  String tagFixLanguageSure(int percent);

  /// No description provided for @tagFixLanguageTooUnsure.
  ///
  /// In en, this message translates to:
  /// **'{percent}% sure, too unsure to show'**
  String tagFixLanguageTooUnsure(int percent);

  /// No description provided for @tagFixNoSinging.
  ///
  /// In en, this message translates to:
  /// **'No singing'**
  String get tagFixNoSinging;

  /// No description provided for @tagFixUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get tagFixUnknown;

  /// No description provided for @tagFixHasSinging.
  ///
  /// In en, this message translates to:
  /// **'Has singing'**
  String get tagFixHasSinging;

  /// No description provided for @tagFixInstrumental.
  ///
  /// In en, this message translates to:
  /// **'Instrumental'**
  String get tagFixInstrumental;

  /// No description provided for @tagFixTempoGuess.
  ///
  /// In en, this message translates to:
  /// **'Tempo {bpm} BPM ({speed, select, slow{slow} medium{medium} other{fast}})'**
  String tagFixTempoGuess(int bpm, String speed);

  /// No description provided for @tagFixKeyGuess.
  ///
  /// In en, this message translates to:
  /// **'Key: {key}'**
  String tagFixKeyGuess(String key);

  /// Key note names. The select values spell sharps with s (Cs is C sharp).
  ///
  /// In en, this message translates to:
  /// **'{note, select, C{C} Cs{C#} D{D} Eb{E♭} E{E} F{F} Fs{F#} G{G} Ab{A♭} A{A} Bb{B♭} other{B}}'**
  String tagFixNoteName(String note);

  /// No description provided for @tagFixKeyValue.
  ///
  /// In en, this message translates to:
  /// **'{note} {scale, select, major{major} other{minor}}'**
  String tagFixKeyValue(String note, String scale);

  /// No description provided for @tagFixSearchHint.
  ///
  /// In en, this message translates to:
  /// **'{field, select, style{Type a style, like K-pop} other{Type a language, like Korean}}'**
  String tagFixSearchHint(String field);

  /// No description provided for @tagFixSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'{field, select, style{Search styles} other{Search languages}}'**
  String tagFixSearchLabel(String field);

  /// No description provided for @tagFixAiGuessPercent.
  ///
  /// In en, this message translates to:
  /// **'AI guess, {percent}%'**
  String tagFixAiGuessPercent(int percent);

  /// No description provided for @tagFixTheAisGuess.
  ///
  /// In en, this message translates to:
  /// **'The AI’s guess'**
  String get tagFixTheAisGuess;

  /// No description provided for @tagFixTheAppsGuess.
  ///
  /// In en, this message translates to:
  /// **'The app’s guess'**
  String get tagFixTheAppsGuess;

  /// No description provided for @tagFixKeepTyping.
  ///
  /// In en, this message translates to:
  /// **'Keep typing to see more.'**
  String get tagFixKeepTyping;

  /// No description provided for @tagFixNoMatch.
  ///
  /// In en, this message translates to:
  /// **'{field, select, style{Nothing starts with “{typed}”. The AI only knows a fixed list of styles.} other{Nothing starts with “{typed}”. The AI only knows a fixed list of languages.}}'**
  String tagFixNoMatch(String field, String typed);

  /// No description provided for @tagFixNoSingingChoice.
  ///
  /// In en, this message translates to:
  /// **'It has no singing'**
  String get tagFixNoSingingChoice;

  /// No description provided for @tagFixNoSingingChoiceDetail.
  ///
  /// In en, this message translates to:
  /// **'Marks it Instrumental and removes the language'**
  String get tagFixNoSingingChoiceDetail;

  /// No description provided for @tagFixAlsoRemovesLanguage.
  ///
  /// In en, this message translates to:
  /// **'Also removes the language ({language})'**
  String tagFixAlsoRemovesLanguage(String language);

  /// No description provided for @tagFixTempoSlower.
  ///
  /// In en, this message translates to:
  /// **'1 BPM slower'**
  String get tagFixTempoSlower;

  /// No description provided for @tagFixTempoFaster.
  ///
  /// In en, this message translates to:
  /// **'1 BPM faster'**
  String get tagFixTempoFaster;

  /// No description provided for @tagFixTempoField.
  ///
  /// In en, this message translates to:
  /// **'Tempo in BPM'**
  String get tagFixTempoField;

  /// No description provided for @tagFixBpm.
  ///
  /// In en, this message translates to:
  /// **'BPM'**
  String get tagFixBpm;

  /// No description provided for @tagFixTempoHelp.
  ///
  /// In en, this message translates to:
  /// **'Tempo guesses are often half or double the real speed.'**
  String get tagFixTempoHelp;

  /// No description provided for @tagFixHalfTempo.
  ///
  /// In en, this message translates to:
  /// **'Half: {bpm} BPM'**
  String tagFixHalfTempo(int bpm);

  /// No description provided for @tagFixDoubleTempo.
  ///
  /// In en, this message translates to:
  /// **'Double: {bpm} BPM'**
  String tagFixDoubleTempo(int bpm);

  /// No description provided for @tagFixSaveTempo.
  ///
  /// In en, this message translates to:
  /// **'Save tempo'**
  String get tagFixSaveTempo;

  /// No description provided for @tagFixSaveKey.
  ///
  /// In en, this message translates to:
  /// **'Save key'**
  String get tagFixSaveKey;

  /// No description provided for @tagFixKeyNote.
  ///
  /// In en, this message translates to:
  /// **'Key note'**
  String get tagFixKeyNote;

  /// No description provided for @tagFixScale.
  ///
  /// In en, this message translates to:
  /// **'{scale, select, major{Major} other{Minor}}'**
  String tagFixScale(String scale);

  /// No description provided for @tagFixNone.
  ///
  /// In en, this message translates to:
  /// **'None of these / don’t tag'**
  String get tagFixNone;

  /// No description provided for @tagFixNoneDetail.
  ///
  /// In en, this message translates to:
  /// **'{field, select, style{The song shows under no style} language{No language is shown} vocals{Voice is not shown} bpm{No tempo is shown} other{No key is shown}}'**
  String tagFixNoneDetail(String field);

  /// No description provided for @tagFixStaysInApp.
  ///
  /// In en, this message translates to:
  /// **'Your fix stays in this app. It is not written into the music file.'**
  String get tagFixStaysInApp;

  /// No description provided for @tagFixStyleSet.
  ///
  /// In en, this message translates to:
  /// **'Style set to {style}'**
  String tagFixStyleSet(String style);

  /// No description provided for @tagFixLanguageSet.
  ///
  /// In en, this message translates to:
  /// **'Language set to {language}'**
  String tagFixLanguageSet(String language);

  /// No description provided for @tagFixMoodSet.
  ///
  /// In en, this message translates to:
  /// **'Mood set to {mood}'**
  String tagFixMoodSet(String mood);

  /// No description provided for @tagFixTempoSet.
  ///
  /// In en, this message translates to:
  /// **'Tempo set to {bpm} BPM'**
  String tagFixTempoSet(int bpm);

  /// No description provided for @tagFixKeySet.
  ///
  /// In en, this message translates to:
  /// **'Key set to {key}'**
  String tagFixKeySet(String key);

  /// No description provided for @tagFixTagRemoved.
  ///
  /// In en, this message translates to:
  /// **'{field, select, style{Style tag removed} language{Language removed} vocals{Voice tag removed} bpm{Tempo tag removed} other{Key tag removed}}'**
  String tagFixTagRemoved(String field);

  /// No description provided for @tagFixMarkedInstrumental.
  ///
  /// In en, this message translates to:
  /// **'Marked Instrumental'**
  String get tagFixMarkedInstrumental;

  /// No description provided for @tagFixMarkedInstrumentalLanguageToo.
  ///
  /// In en, this message translates to:
  /// **'Marked Instrumental. Language removed too.'**
  String get tagFixMarkedInstrumentalLanguageToo;

  /// No description provided for @tagFixMarkedSinging.
  ///
  /// In en, this message translates to:
  /// **'Marked as having singing'**
  String get tagFixMarkedSinging;

  /// No description provided for @tagFixAiSaid.
  ///
  /// In en, this message translates to:
  /// **'AI said: {value}'**
  String tagFixAiSaid(String value);

  /// No description provided for @tagFixBackToAi.
  ///
  /// In en, this message translates to:
  /// **'Back to the AI’s guess'**
  String get tagFixBackToAi;

  /// No description provided for @tagFixLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this song’s tags.'**
  String get tagFixLoadError;

  /// No description provided for @tagFixSimilarTitle.
  ///
  /// In en, this message translates to:
  /// **'Fix similar songs too?'**
  String get tagFixSimilarTitle;

  /// No description provided for @tagFixSimilarLanguage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song that sounds like this is also tagged {language}. {language} will be removed from it.} other{{count} songs that sound like this are also tagged {language}. {language} will be removed from them.}}'**
  String tagFixSimilarLanguage(int count, String language);

  /// No description provided for @tagFixSimilarVoice.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song that sounds like this is also tagged {language}. It will be marked Instrumental, and {language} removed.} other{{count} songs that sound like this are also tagged {language}. They will be marked Instrumental, and {language} removed.}}'**
  String tagFixSimilarVoice(int count, String language);

  /// No description provided for @tagFixSimilarStyle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song that sounds like this is also tagged {style} and in the same folder. Its style tag will be removed.} other{{count} songs that sound like this are also tagged {style} and in the same folder. Their style tags will be removed.}}'**
  String tagFixSimilarStyle(int count, String style);

  /// No description provided for @tagFixTaggedLanguage.
  ///
  /// In en, this message translates to:
  /// **'Tagged {language}, {percent}% sure'**
  String tagFixTaggedLanguage(String language, int percent);

  /// No description provided for @tagFixTaggedStyle.
  ///
  /// In en, this message translates to:
  /// **'Tagged {style}'**
  String tagFixTaggedStyle(String style);

  /// No description provided for @tagFixSimilarNote.
  ///
  /// In en, this message translates to:
  /// **'Only a suggestion, from how the songs sound. Untick any song that is right.'**
  String get tagFixSimilarNote;

  /// No description provided for @tagFixNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get tagFixNotNow;

  /// No description provided for @tagFixFixSongs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Fix none} =1{Fix 1 song} other{Fix {count} songs}}'**
  String tagFixFixSongs(int count);

  /// No description provided for @tagFixFixedMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Fixed 1 more song} other{Fixed {count} more songs}}'**
  String tagFixFixedMore(int count);

  /// Small tag before the artist on a queue row the user added (spec §2 'Queue row').
  ///
  /// In en, this message translates to:
  /// **'Added by you'**
  String get queueAddedByYouBadge;

  /// A sung language's name, from the AI's language code (Whisper). One key per code: language + code (languageJa, languageYue).
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @languageZh.
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get languageZh;

  /// No description provided for @languageDe.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get languageDe;

  /// No description provided for @languageEs.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get languageEs;

  /// No description provided for @languageRu.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get languageRu;

  /// No description provided for @languageKo.
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get languageKo;

  /// No description provided for @languageFr.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get languageFr;

  /// No description provided for @languageJa.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get languageJa;

  /// No description provided for @languagePt.
  ///
  /// In en, this message translates to:
  /// **'Portuguese'**
  String get languagePt;

  /// No description provided for @languageTr.
  ///
  /// In en, this message translates to:
  /// **'Turkish'**
  String get languageTr;

  /// No description provided for @languagePl.
  ///
  /// In en, this message translates to:
  /// **'Polish'**
  String get languagePl;

  /// No description provided for @languageCa.
  ///
  /// In en, this message translates to:
  /// **'Catalan'**
  String get languageCa;

  /// No description provided for @languageNl.
  ///
  /// In en, this message translates to:
  /// **'Dutch'**
  String get languageNl;

  /// No description provided for @languageAr.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get languageAr;

  /// No description provided for @languageSv.
  ///
  /// In en, this message translates to:
  /// **'Swedish'**
  String get languageSv;

  /// No description provided for @languageIt.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get languageIt;

  /// No description provided for @languageId.
  ///
  /// In en, this message translates to:
  /// **'Indonesian'**
  String get languageId;

  /// No description provided for @languageHi.
  ///
  /// In en, this message translates to:
  /// **'Hindi'**
  String get languageHi;

  /// No description provided for @languageFi.
  ///
  /// In en, this message translates to:
  /// **'Finnish'**
  String get languageFi;

  /// No description provided for @languageVi.
  ///
  /// In en, this message translates to:
  /// **'Vietnamese'**
  String get languageVi;

  /// No description provided for @languageHe.
  ///
  /// In en, this message translates to:
  /// **'Hebrew'**
  String get languageHe;

  /// No description provided for @languageUk.
  ///
  /// In en, this message translates to:
  /// **'Ukrainian'**
  String get languageUk;

  /// No description provided for @languageEl.
  ///
  /// In en, this message translates to:
  /// **'Greek'**
  String get languageEl;

  /// No description provided for @languageMs.
  ///
  /// In en, this message translates to:
  /// **'Malay'**
  String get languageMs;

  /// No description provided for @languageCs.
  ///
  /// In en, this message translates to:
  /// **'Czech'**
  String get languageCs;

  /// No description provided for @languageRo.
  ///
  /// In en, this message translates to:
  /// **'Romanian'**
  String get languageRo;

  /// No description provided for @languageDa.
  ///
  /// In en, this message translates to:
  /// **'Danish'**
  String get languageDa;

  /// No description provided for @languageHu.
  ///
  /// In en, this message translates to:
  /// **'Hungarian'**
  String get languageHu;

  /// No description provided for @languageTa.
  ///
  /// In en, this message translates to:
  /// **'Tamil'**
  String get languageTa;

  /// No description provided for @languageNo.
  ///
  /// In en, this message translates to:
  /// **'Norwegian'**
  String get languageNo;

  /// No description provided for @languageTh.
  ///
  /// In en, this message translates to:
  /// **'Thai'**
  String get languageTh;

  /// No description provided for @languageUr.
  ///
  /// In en, this message translates to:
  /// **'Urdu'**
  String get languageUr;

  /// No description provided for @languageHr.
  ///
  /// In en, this message translates to:
  /// **'Croatian'**
  String get languageHr;

  /// No description provided for @languageBg.
  ///
  /// In en, this message translates to:
  /// **'Bulgarian'**
  String get languageBg;

  /// No description provided for @languageLt.
  ///
  /// In en, this message translates to:
  /// **'Lithuanian'**
  String get languageLt;

  /// No description provided for @languageLa.
  ///
  /// In en, this message translates to:
  /// **'Latin'**
  String get languageLa;

  /// No description provided for @languageMi.
  ///
  /// In en, this message translates to:
  /// **'Maori'**
  String get languageMi;

  /// No description provided for @languageMl.
  ///
  /// In en, this message translates to:
  /// **'Malayalam'**
  String get languageMl;

  /// No description provided for @languageCy.
  ///
  /// In en, this message translates to:
  /// **'Welsh'**
  String get languageCy;

  /// No description provided for @languageSk.
  ///
  /// In en, this message translates to:
  /// **'Slovak'**
  String get languageSk;

  /// No description provided for @languageTe.
  ///
  /// In en, this message translates to:
  /// **'Telugu'**
  String get languageTe;

  /// No description provided for @languageFa.
  ///
  /// In en, this message translates to:
  /// **'Persian'**
  String get languageFa;

  /// No description provided for @languageLv.
  ///
  /// In en, this message translates to:
  /// **'Latvian'**
  String get languageLv;

  /// No description provided for @languageBn.
  ///
  /// In en, this message translates to:
  /// **'Bengali'**
  String get languageBn;

  /// No description provided for @languageSr.
  ///
  /// In en, this message translates to:
  /// **'Serbian'**
  String get languageSr;

  /// No description provided for @languageAz.
  ///
  /// In en, this message translates to:
  /// **'Azerbaijani'**
  String get languageAz;

  /// No description provided for @languageSl.
  ///
  /// In en, this message translates to:
  /// **'Slovenian'**
  String get languageSl;

  /// No description provided for @languageKn.
  ///
  /// In en, this message translates to:
  /// **'Kannada'**
  String get languageKn;

  /// No description provided for @languageEt.
  ///
  /// In en, this message translates to:
  /// **'Estonian'**
  String get languageEt;

  /// No description provided for @languageMk.
  ///
  /// In en, this message translates to:
  /// **'Macedonian'**
  String get languageMk;

  /// No description provided for @languageBr.
  ///
  /// In en, this message translates to:
  /// **'Breton'**
  String get languageBr;

  /// No description provided for @languageEu.
  ///
  /// In en, this message translates to:
  /// **'Basque'**
  String get languageEu;

  /// No description provided for @languageIs.
  ///
  /// In en, this message translates to:
  /// **'Icelandic'**
  String get languageIs;

  /// No description provided for @languageHy.
  ///
  /// In en, this message translates to:
  /// **'Armenian'**
  String get languageHy;

  /// No description provided for @languageNe.
  ///
  /// In en, this message translates to:
  /// **'Nepali'**
  String get languageNe;

  /// No description provided for @languageMn.
  ///
  /// In en, this message translates to:
  /// **'Mongolian'**
  String get languageMn;

  /// No description provided for @languageBs.
  ///
  /// In en, this message translates to:
  /// **'Bosnian'**
  String get languageBs;

  /// No description provided for @languageKk.
  ///
  /// In en, this message translates to:
  /// **'Kazakh'**
  String get languageKk;

  /// No description provided for @languageSq.
  ///
  /// In en, this message translates to:
  /// **'Albanian'**
  String get languageSq;

  /// No description provided for @languageSw.
  ///
  /// In en, this message translates to:
  /// **'Swahili'**
  String get languageSw;

  /// No description provided for @languageGl.
  ///
  /// In en, this message translates to:
  /// **'Galician'**
  String get languageGl;

  /// No description provided for @languageMr.
  ///
  /// In en, this message translates to:
  /// **'Marathi'**
  String get languageMr;

  /// No description provided for @languagePa.
  ///
  /// In en, this message translates to:
  /// **'Punjabi'**
  String get languagePa;

  /// No description provided for @languageSi.
  ///
  /// In en, this message translates to:
  /// **'Sinhala'**
  String get languageSi;

  /// No description provided for @languageKm.
  ///
  /// In en, this message translates to:
  /// **'Khmer'**
  String get languageKm;

  /// No description provided for @languageSn.
  ///
  /// In en, this message translates to:
  /// **'Shona'**
  String get languageSn;

  /// No description provided for @languageYo.
  ///
  /// In en, this message translates to:
  /// **'Yoruba'**
  String get languageYo;

  /// No description provided for @languageSo.
  ///
  /// In en, this message translates to:
  /// **'Somali'**
  String get languageSo;

  /// No description provided for @languageAf.
  ///
  /// In en, this message translates to:
  /// **'Afrikaans'**
  String get languageAf;

  /// No description provided for @languageOc.
  ///
  /// In en, this message translates to:
  /// **'Occitan'**
  String get languageOc;

  /// No description provided for @languageKa.
  ///
  /// In en, this message translates to:
  /// **'Georgian'**
  String get languageKa;

  /// No description provided for @languageBe.
  ///
  /// In en, this message translates to:
  /// **'Belarusian'**
  String get languageBe;

  /// No description provided for @languageTg.
  ///
  /// In en, this message translates to:
  /// **'Tajik'**
  String get languageTg;

  /// No description provided for @languageSd.
  ///
  /// In en, this message translates to:
  /// **'Sindhi'**
  String get languageSd;

  /// No description provided for @languageGu.
  ///
  /// In en, this message translates to:
  /// **'Gujarati'**
  String get languageGu;

  /// No description provided for @languageAm.
  ///
  /// In en, this message translates to:
  /// **'Amharic'**
  String get languageAm;

  /// No description provided for @languageYi.
  ///
  /// In en, this message translates to:
  /// **'Yiddish'**
  String get languageYi;

  /// No description provided for @languageLo.
  ///
  /// In en, this message translates to:
  /// **'Lao'**
  String get languageLo;

  /// No description provided for @languageUz.
  ///
  /// In en, this message translates to:
  /// **'Uzbek'**
  String get languageUz;

  /// No description provided for @languageFo.
  ///
  /// In en, this message translates to:
  /// **'Faroese'**
  String get languageFo;

  /// No description provided for @languageHt.
  ///
  /// In en, this message translates to:
  /// **'Haitian Creole'**
  String get languageHt;

  /// No description provided for @languagePs.
  ///
  /// In en, this message translates to:
  /// **'Pashto'**
  String get languagePs;

  /// No description provided for @languageTk.
  ///
  /// In en, this message translates to:
  /// **'Turkmen'**
  String get languageTk;

  /// No description provided for @languageNn.
  ///
  /// In en, this message translates to:
  /// **'Nynorsk'**
  String get languageNn;

  /// No description provided for @languageMt.
  ///
  /// In en, this message translates to:
  /// **'Maltese'**
  String get languageMt;

  /// No description provided for @languageSa.
  ///
  /// In en, this message translates to:
  /// **'Sanskrit'**
  String get languageSa;

  /// No description provided for @languageLb.
  ///
  /// In en, this message translates to:
  /// **'Luxembourgish'**
  String get languageLb;

  /// No description provided for @languageMy.
  ///
  /// In en, this message translates to:
  /// **'Myanmar'**
  String get languageMy;

  /// No description provided for @languageBo.
  ///
  /// In en, this message translates to:
  /// **'Tibetan'**
  String get languageBo;

  /// No description provided for @languageTl.
  ///
  /// In en, this message translates to:
  /// **'Tagalog'**
  String get languageTl;

  /// No description provided for @languageMg.
  ///
  /// In en, this message translates to:
  /// **'Malagasy'**
  String get languageMg;

  /// No description provided for @languageAs.
  ///
  /// In en, this message translates to:
  /// **'Assamese'**
  String get languageAs;

  /// No description provided for @languageTt.
  ///
  /// In en, this message translates to:
  /// **'Tatar'**
  String get languageTt;

  /// No description provided for @languageHaw.
  ///
  /// In en, this message translates to:
  /// **'Hawaiian'**
  String get languageHaw;

  /// No description provided for @languageLn.
  ///
  /// In en, this message translates to:
  /// **'Lingala'**
  String get languageLn;

  /// No description provided for @languageHa.
  ///
  /// In en, this message translates to:
  /// **'Hausa'**
  String get languageHa;

  /// No description provided for @languageBa.
  ///
  /// In en, this message translates to:
  /// **'Bashkir'**
  String get languageBa;

  /// No description provided for @languageJw.
  ///
  /// In en, this message translates to:
  /// **'Javanese'**
  String get languageJw;

  /// No description provided for @languageSu.
  ///
  /// In en, this message translates to:
  /// **'Sundanese'**
  String get languageSu;

  /// No description provided for @languageYue.
  ///
  /// In en, this message translates to:
  /// **'Cantonese'**
  String get languageYue;

  /// Shown for a language code the app has no name for.
  ///
  /// In en, this message translates to:
  /// **'Language code {code}'**
  String languageCodeFallback(String code);

  /// An Instrument tag. Guitar covers every kind of guitar.
  ///
  /// In en, this message translates to:
  /// **'{tag, select, piano{Piano} synth{Synth} drums{Drums} guitar{Guitar} other{Violin}}'**
  String instrumentTagName(String tag);

  /// An Instrument tag inside a sentence, like 'No violin'.
  ///
  /// In en, this message translates to:
  /// **'{tag, select, piano{piano} synth{synth} drums{drums} guitar{guitar} other{violin}}'**
  String instrumentTagNameLower(String tag);

  /// User fix that takes an Instrument tag off a song, like 'No violin'.
  ///
  /// In en, this message translates to:
  /// **'No {instrument}'**
  String instrumentNoTag(String instrument);

  /// What kind of label a search result is, so the mood 'Acoustic' is told apart from a style with the same name.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, style{Style} language{Language} mood{Mood} other{Instrument}}'**
  String tagKindName(String kind);

  /// Button on a Song info tag row: opens the sheet to fix that tag.
  ///
  /// In en, this message translates to:
  /// **'Wrong?'**
  String get appSongInfoWrong;

  /// The same button on a tag row the user already fixed.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get appSongInfoChange;

  /// Title of the Shuffle sheet, the Queue's shuffle row, and the Shuffle button on song list pages.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shuffleTitle;

  /// 'Playing from' name after a whole-library shuffle (Library › Songs with no filter, the empty Queue's Shuffle whole library).
  ///
  /// In en, this message translates to:
  /// **'Whole library'**
  String get shuffleScopeWholeLibrary;

  /// Shuffle sheet row (Queue and Now playing only): songs go back to the list's order.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get shuffleKindOff;

  /// No description provided for @shuffleKindOffDetail.
  ///
  /// In en, this message translates to:
  /// **'Songs play in list order'**
  String get shuffleKindOffDetail;

  /// Shuffle sheet row: plain random order.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shuffleKindRandom;

  /// No description provided for @shuffleKindRandomDetail.
  ///
  /// In en, this message translates to:
  /// **'Random order'**
  String get shuffleKindRandomDetail;

  /// Shuffle sheet row: each next song is similar to the one before (needs AI tags).
  ///
  /// In en, this message translates to:
  /// **'Shuffle by similarity'**
  String get shuffleKindSimilarity;

  /// No description provided for @shuffleKindSimilarityDetail.
  ///
  /// In en, this message translates to:
  /// **'Each next song sounds like the one before. Same matching as More like this.'**
  String get shuffleKindSimilarityDetail;

  /// Now playing's shuffle button: a tap goes Off → Shuffle → Shuffle by similarity → Off, a long-press opens the Shuffle sheet.
  ///
  /// In en, this message translates to:
  /// **'Shuffle: {kind}'**
  String shuffleButtonTooltip(String kind);

  /// No description provided for @onboardingWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'A free player for the songs you own. It works offline and understands your music.'**
  String get onboardingWelcomeBody;

  /// No description provided for @onboardingAccessBody.
  ///
  /// In en, this message translates to:
  /// **'Android will ask for “Music and audio”, so the app can find and play the songs on this phone.'**
  String get onboardingAccessBody;

  /// No description provided for @onboardingAccessFactOnlyAudio.
  ///
  /// In en, this message translates to:
  /// **'Only music and audio files'**
  String get onboardingAccessFactOnlyAudio;

  /// No description provided for @onboardingAccessFactOnlyAudioHint.
  ///
  /// In en, this message translates to:
  /// **'Not your photos, videos or other files.'**
  String get onboardingAccessFactOnlyAudioHint;

  /// No description provided for @onboardingAccessFactFilesKept.
  ///
  /// In en, this message translates to:
  /// **'Your files stay as they are'**
  String get onboardingAccessFactFilesKept;

  /// No description provided for @onboardingAccessFactFilesKeptHint.
  ///
  /// In en, this message translates to:
  /// **'The app only changes or deletes a file when you ask.'**
  String get onboardingAccessFactFilesKeptHint;

  /// No description provided for @onboardingAccessFactNothingSent.
  ///
  /// In en, this message translates to:
  /// **'Nothing is sent anywhere'**
  String get onboardingAccessFactNothingSent;

  /// No description provided for @onboardingAccessFactNothingSentHint.
  ///
  /// In en, this message translates to:
  /// **'Your music stays on this phone.'**
  String get onboardingAccessFactNothingSentHint;

  /// After the first 'Don't allow' in Android's permission dialog. 'Try again' is the button below, 'Allow' Android's own button.
  ///
  /// In en, this message translates to:
  /// **'Without it, the app can\'t find any songs. Tap Try again and choose Allow.'**
  String get onboardingDeniedBody;

  /// No description provided for @onboardingDeniedNote.
  ///
  /// In en, this message translates to:
  /// **'Android asks twice at most. After that, music access can only be turned on in the phone\'s settings.'**
  String get onboardingDeniedNote;

  /// After the second 'Don't allow': Android won't show its permission dialog again.
  ///
  /// In en, this message translates to:
  /// **'Turn on music access in settings'**
  String get onboardingBlockedTitle;

  /// No description provided for @onboardingBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'Android won\'t ask again. You can still turn it on in the phone\'s settings for this app.'**
  String get onboardingBlockedBody;

  /// Step 1 of turning on music access; the button name is shown in bold.
  ///
  /// In en, this message translates to:
  /// **'Tap {button}.'**
  String onboardingBlockedStepOpen(String button);

  /// Step 2; the names are Android's own labels, shown in bold.
  ///
  /// In en, this message translates to:
  /// **'Tap {permissions}, then {musicAndAudio}.'**
  String onboardingBlockedStepPermissions(String permissions, String musicAndAudio);

  /// Step 3; the name is Android's own label, shown in bold.
  ///
  /// In en, this message translates to:
  /// **'Choose {allow}, then come back. The app moves on by itself.'**
  String onboardingBlockedStepAllow(String allow);

  /// Android's label in the app info page. Use the phone's own wording for the language.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get onboardingAndroidPermissions;

  /// Android's name for the audio permission. Use the phone's own wording for the language.
  ///
  /// In en, this message translates to:
  /// **'Music and audio'**
  String get onboardingAndroidMusicAndAudio;

  /// Android's option on the permission page. Use the phone's own wording for the language.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get onboardingAndroidAllow;

  /// No description provided for @onboardingFoldersBody.
  ///
  /// In en, this message translates to:
  /// **'Untick folders you don\'t want in your library, such as audiobooks or ringtones. This keeps them out of your songs and mixes.'**
  String get onboardingFoldersBody;

  /// Summary card on Pick music folders; the song count is shown in bold.
  ///
  /// In en, this message translates to:
  /// **'{songs} in {folders}'**
  String onboardingFoldersSummary(String songs, String folders);

  /// No description provided for @onboardingFolderCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 folder} other{{count} folders}}'**
  String onboardingFolderCount(int count);

  /// Under the summary when some folders are unticked; count is the number of unticked folders.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 folder skipped. Its songs stay out of the app, but are not deleted.} other{{count} folders skipped. Their songs stay out of the app, but are not deleted.}}'**
  String onboardingFoldersSummarySkipped(int count);

  /// No description provided for @onboardingFoldersSummaryAllTicked.
  ///
  /// In en, this message translates to:
  /// **'All ticked'**
  String get onboardingFoldersSummaryAllTicked;

  /// No description provided for @onboardingFoldersLookLikeNotMusic.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 folder looked like audiobooks or ringtones, so it starts unticked.} other{{count} folders looked like audiobooks or ringtones, so they start unticked.}}'**
  String onboardingFoldersLookLikeNotMusic(int count);

  /// No description provided for @onboardingFoldersNoneLookLikeNotMusic.
  ///
  /// In en, this message translates to:
  /// **'None of your folders look like audiobooks or ringtones.'**
  String get onboardingFoldersNoneLookLikeNotMusic;

  /// After a folder's song count; kind is the matching part of the folder's own name, lower-cased.
  ///
  /// In en, this message translates to:
  /// **'looks like {kind}'**
  String onboardingFolderLooksLike(String kind);

  /// A folder row's second line when the folder looks like audiobooks or ringtones.
  ///
  /// In en, this message translates to:
  /// **'{songs} · {looksLike}'**
  String onboardingFolderRowHint(String songs, String looksLike);

  /// No description provided for @onboardingAnalysisBody.
  ///
  /// In en, this message translates to:
  /// **'The app listens to each song once to tag its style, mood and tempo. This powers “More like this” and the mixes on Home.'**
  String get onboardingAnalysisBody;

  /// No description provided for @onboardingAnalysisFactOnPhone.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get onboardingAnalysisFactOnPhone;

  /// No description provided for @onboardingAnalysisFactOnPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Nothing leaves the phone, and it works offline.'**
  String get onboardingAnalysisFactOnPhoneHint;

  /// No description provided for @onboardingAnalysisFactBackground.
  ///
  /// In en, this message translates to:
  /// **'In the background'**
  String get onboardingAnalysisFactBackground;

  /// No description provided for @onboardingAnalysisFactBackgroundHint.
  ///
  /// In en, this message translates to:
  /// **'Keep using the app.'**
  String get onboardingAnalysisFactBackgroundHint;

  /// No description provided for @onboardingAnalysisFactCharging.
  ///
  /// In en, this message translates to:
  /// **'Fastest while charging'**
  String get onboardingAnalysisFactCharging;

  /// Shuffle sheet subtitle when opened from a list page's Shuffle ▾.
  ///
  /// In en, this message translates to:
  /// **'Start {list} in a new order.'**
  String shuffleSheetStartList(String list);

  /// Shuffle sheet subtitle when opened from the Library songs tab's Shuffle ▾ (it shuffles every song).
  ///
  /// In en, this message translates to:
  /// **'Shuffle the whole library.'**
  String get shuffleSheetStartLibrary;

  /// Shuffle sheet subtitle when opened from Now playing, the Queue or a snackbar's Options.
  ///
  /// In en, this message translates to:
  /// **'Playing from {list}. Changes what plays next.'**
  String shuffleSheetPlayingFrom(String list);

  /// Added to the Shuffle by similarity row when only some of the songs are analysed.
  ///
  /// In en, this message translates to:
  /// **'{analysed} of {total} songs are analysed so far. The rest play after them, in random order.'**
  String shuffleSimilarityPartial(int analysed, int total);

  /// Why Shuffle by similarity can't be picked: the AI features switch is off.
  ///
  /// In en, this message translates to:
  /// **'Needs AI features. They are off in Settings.'**
  String get shuffleSimilarityAiOff;

  /// Why Shuffle by similarity can't be picked: no song in the library has AI tags and song analysis is not running.
  ///
  /// In en, this message translates to:
  /// **'Needs song analysis. No songs are analysed yet. Start it in Settings.'**
  String get shuffleSimilarityNoSongsAnalysed;

  /// Why Shuffle by similarity can't be picked yet: no song has AI tags, but on-phone analysis is running (or waiting for charging).
  ///
  /// In en, this message translates to:
  /// **'Needs song analysis. Analysis has started; this works once the first batch of songs is ready.'**
  String get shuffleSimilarityAnalysing;

  /// Why Shuffle by similarity can't be picked: no song of this list has AI tags.
  ///
  /// In en, this message translates to:
  /// **'None of these songs are analysed yet.'**
  String get shuffleSimilarityNoneInList;

  /// Muted line under the Shuffle sheet's rows: which songs a shuffle covers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Shuffles the 1 song in {list}} other{Shuffles the {count} songs in {list}}}'**
  String shuffleCoversList(int count, String list);

  /// Muted line under the Shuffle sheet's rows for a whole-library shuffle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Shuffles the 1 song} other{Shuffles all {count} songs}}'**
  String shuffleCoversLibrary(int count);

  /// Shuffle sheet button when opened from Now playing or the Queue: applies the pick.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get shuffleDone;

  /// Snackbar after a plain shuffle starts, and the line under Now playing's 'Playing from'.
  ///
  /// In en, this message translates to:
  /// **'Shuffle on'**
  String get shuffleOn;

  /// Snackbar after Shuffle by similarity starts, and the line under Now playing's 'Playing from'.
  ///
  /// In en, this message translates to:
  /// **'Shuffle by similarity on'**
  String get shuffleSimilarityOn;

  /// Snackbar after shuffle is turned off.
  ///
  /// In en, this message translates to:
  /// **'Shuffle off · back to the list order'**
  String get shuffleOffSnack;

  /// Snackbar action after a shuffle starts: opens the Shuffle sheet.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get shuffleOptions;

  /// Shuffle snackbar: what a shuffle covers, a playlist.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from playlist “{name}”'**
  String shuffleSnackFromPlaylist(int count, String name);

  /// Shuffle snackbar: what a shuffle covers, a smart playlist.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from smart playlist “{name}”'**
  String shuffleSnackFromSmartPlaylist(int count, String name);

  /// Shuffle snackbar: what a shuffle covers, a mix.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from the mix “{name}”'**
  String shuffleSnackFromMix(int count, String name);

  /// Shuffle snackbar: what a shuffle covers, an album.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from album “{name}”'**
  String shuffleSnackFromAlbum(int count, String name);

  /// Shuffle snackbar: what a shuffle covers, an artist.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} by {name}'**
  String shuffleSnackByArtist(int count, String name);

  /// Shuffle snackbar: what a shuffle covers, a folder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from folder “{name}”'**
  String shuffleSnackFromFolder(int count, String name);

  /// Shuffle snackbar: what a shuffle covers, a style.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} in the style “{name}”'**
  String shuffleSnackFromStyle(int count, String name);

  /// Shuffle snackbar: what a shuffle covers, a language page.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} sung in {name}'**
  String shuffleSnackFromLanguage(int count, String name);

  /// Shuffle snackbar: what a shuffle covers, the Favourites list.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from Favourites'**
  String shuffleSnackFromFavourites(int count);

  /// Shuffle snackbar: what a shuffle covers, search results.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from your search results'**
  String shuffleSnackFromSearch(int count);

  /// Shuffle snackbar: what a shuffle covers, the Recently played list.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from Recently played'**
  String shuffleSnackFromRecent(int count);

  /// Shuffle snackbar: what a shuffle covers, the Most played list.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from Most played'**
  String shuffleSnackFromMostPlayed(int count);

  /// Shuffle snackbar: what a shuffle covers, any other list.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from “{name}”'**
  String shuffleSnackFromOther(int count, String name);

  /// No description provided for @shuffleSnackFromMood.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} tagged “{name}”'**
  String shuffleSnackFromMood(int count, String name);

  /// No description provided for @shuffleSnackFromInstrument.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} with {name}'**
  String shuffleSnackFromInstrument(int count, String name);

  /// Shuffle snackbar: what a shuffle covers, the songs with a chord progression.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} with the chord progression “{name}”'**
  String shuffleSnackFromProgression(int count, String name);

  /// No description provided for @shuffleSnackFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from your library'**
  String shuffleSnackFromLibrary(int count);

  /// Shuffle snackbar: what a shuffle covers, the whole library.
  ///
  /// In en, this message translates to:
  /// **'all {count} songs in your library'**
  String shuffleSnackWholeLibrary(int count);

  /// Snackbar when a plain shuffle starts or is turned on. {what} says which songs, e.g. '6 songs from playlist “Late night”'.
  ///
  /// In en, this message translates to:
  /// **'Shuffling {what}'**
  String shuffleSnackRandom(String what);

  /// Snackbar when Shuffle by similarity starts or is turned on. {what} says which songs.
  ///
  /// In en, this message translates to:
  /// **'Shuffling by similarity · {what}'**
  String shuffleSnackSimilarity(String what);

  /// Snackbar after a tap of Now playing's shuffle button turns plain Shuffle on, when Shuffle by similarity comes next in the round. {message} is the usual shuffle message, e.g. 'Shuffling all 646 songs in your library'.
  ///
  /// In en, this message translates to:
  /// **'{message} · Tap again for Shuffle by similarity'**
  String shuffleSnackTapAgain(String message);

  /// Snackbar after a tap of Now playing's shuffle button turns Shuffle by similarity on.
  ///
  /// In en, this message translates to:
  /// **'Shuffle by similarity · Each next song sounds like the one before.'**
  String get shuffleSnackSimilarityExplained;

  /// The same when only some of the songs the shuffle covers are analysed.
  ///
  /// In en, this message translates to:
  /// **'Shuffle by similarity · Each next song sounds like the one before. {analysed} of {total} are analysed; the rest play after them.'**
  String shuffleSnackSimilarityExplainedPartial(int analysed, int total);

  /// Screen reader, Now playing's shuffle button while shuffle is off: 'Double tap to turn on Shuffle'.
  ///
  /// In en, this message translates to:
  /// **'turn on Shuffle'**
  String get shuffleTapHintTurnOn;

  /// Screen reader, Now playing's shuffle button during plain Shuffle: a tap goes on to Shuffle by similarity, or to off when no songs are analysed. 'Double tap to change shuffle'.
  ///
  /// In en, this message translates to:
  /// **'change shuffle'**
  String get shuffleTapHintNext;

  /// Screen reader, Now playing's shuffle button during Shuffle by similarity: 'Double tap to turn shuffle off'.
  ///
  /// In en, this message translates to:
  /// **'turn shuffle off'**
  String get shuffleTapHintTurnOff;

  /// Screen-reader label of the ▾ part of a Shuffle button, and the long-press hint of Shuffle buttons.
  ///
  /// In en, this message translates to:
  /// **'More ways to shuffle'**
  String get shuffleMoreWays;

  /// Queue page's Shuffle row title.
  ///
  /// In en, this message translates to:
  /// **'Shuffle is off'**
  String get shuffleRowOff;

  /// Queue page's Shuffle row title.
  ///
  /// In en, this message translates to:
  /// **'Shuffle is on'**
  String get shuffleRowOn;

  /// Queue page's Shuffle row title.
  ///
  /// In en, this message translates to:
  /// **'Shuffle by similarity is on'**
  String get shuffleRowSimilarityOn;

  /// Queue page's Shuffle row subtitle while Shuffle by similarity is on.
  ///
  /// In en, this message translates to:
  /// **'Each next song sounds like the one before'**
  String get shuffleRowSimilarityDetail;

  /// Queue's 'Up next' count while Shuffle is on.
  ///
  /// In en, this message translates to:
  /// **'{songs} · shuffled'**
  String shuffleUpNextShuffled(String songs);

  /// Queue's 'Up next' count while Shuffle by similarity is on.
  ///
  /// In en, this message translates to:
  /// **'{songs} · shuffled by similarity'**
  String shuffleUpNextShuffledBySimilarity(String songs);

  /// Button on the empty Queue page: plays every song in random order after the current one.
  ///
  /// In en, this message translates to:
  /// **'Shuffle whole library'**
  String get shuffleWholeLibrary;

  /// Hint under the empty Queue page's buttons.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Shuffle whole library plays the 1 song in random order.} other{Shuffle whole library plays all {count} songs in random order.}}'**
  String shuffleEmptyQueueHint(int count);

  /// Second sentence of the empty Queue hint, shown with the 'Play more like this' button.
  ///
  /// In en, this message translates to:
  /// **'More like this adds songs that sound like this one.'**
  String get shuffleEmptyQueueMoreLikeThisHint;

  /// Snackbar when the AI features are turned off while Shuffle by similarity is on.
  ///
  /// In en, this message translates to:
  /// **'AI features off, so Shuffle by similarity is now plain Shuffle'**
  String get shuffleAiOffFallback;

  /// Title of the sheet that fixes a song's Mood tags or Instrument tags.
  ///
  /// In en, this message translates to:
  /// **'{family, select, mood{Wrong mood?} other{Wrong instrument?}}'**
  String tagFamilyFixTitle(String family);

  /// In 'The AI guessed': this Mood or Instrument tag shows on the song.
  ///
  /// In en, this message translates to:
  /// **'Shown'**
  String get tagFamilyShown;

  /// In 'The AI guessed': the AI's score is too low, so this tag does not show.
  ///
  /// In en, this message translates to:
  /// **'Not shown'**
  String get tagFamilyNotShown;

  /// No description provided for @tagFamilyMoodRule.
  ///
  /// In en, this message translates to:
  /// **'A mood shows when the AI is at least {percent}% sure. The strongest of the first four always shows. A song that is both Sad and Relaxed shows only Sad.'**
  String tagFamilyMoodRule(int percent);

  /// Wrong mood? sheet: heading above the six switches.
  ///
  /// In en, this message translates to:
  /// **'Turn on every mood that fits'**
  String get tagFamilyTurnOnMoods;

  /// No description provided for @tagFixSaveMood.
  ///
  /// In en, this message translates to:
  /// **'Save mood'**
  String get tagFixSaveMood;

  /// No description provided for @tagFamilyInstrumentRule.
  ///
  /// In en, this message translates to:
  /// **'An instrument shows when it is one of the {rank} the AI hears most, at {percent}% or more.'**
  String tagFamilyInstrumentRule(int rank, int percent);

  /// Under 'Not Party' / 'No violin' in the Wrong tag sheet.
  ///
  /// In en, this message translates to:
  /// **'Removes {tag} from this song'**
  String tagFamilyRemovesTag(String tag);

  /// Heading above the Mood or Instrument tags the song does not show yet.
  ///
  /// In en, this message translates to:
  /// **'Add a missing one'**
  String get tagFamilyAddMissing;

  /// Under a tag the user can add: how sure the AI was.
  ///
  /// In en, this message translates to:
  /// **'The AI: {percent}% sure'**
  String tagFamilyAiSure(int percent);

  /// No description provided for @tagFamilyNoneDetail.
  ///
  /// In en, this message translates to:
  /// **'{family, select, mood{No mood is shown} other{No instrument is shown}}'**
  String tagFamilyNoneDetail(String family);

  /// Snackbar after a fix left the song with no tag of this kind.
  ///
  /// In en, this message translates to:
  /// **'{family, select, mood{Mood tags removed} other{Instrument tags removed}}'**
  String tagFamilyRemoved(String family);

  /// Song info's Mood or Instruments row after the user removed every tag; also 'AI said: None'.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get tagFamilyNone;

  /// Song info row with the song's Instrument tags.
  ///
  /// In en, this message translates to:
  /// **'Instruments'**
  String get songInfoInstrumentsLabel;

  /// Screen reader label of a Mood or Instrument tag button on Song info.
  ///
  /// In en, this message translates to:
  /// **'{tag}. Wrong? Change it'**
  String songInfoTagChipLabel(String tag);

  /// Quiet link on Song info when the song shows no instrument.
  ///
  /// In en, this message translates to:
  /// **'Add an instrument'**
  String get songInfoAddInstrument;

  /// Styles tab section with the Mood and Instrument labels.
  ///
  /// In en, this message translates to:
  /// **'Moods and instruments'**
  String get stylesMoodsAndInstruments;

  /// Between the moods in Song info. The space before the dot does not break, so no line starts with a dot.
  ///
  /// In en, this message translates to:
  /// **' · '**
  String get songInfoMoodSeparator;

  /// Screen reader label of the Instruments row's Wrong? button.
  ///
  /// In en, this message translates to:
  /// **'Instruments are wrong? Change it'**
  String get songInfoInstrumentsWrongLabel;

  /// Song info value after the user picked 'None of these / don't tag' for Voice, Tempo, Key or Mood.
  ///
  /// In en, this message translates to:
  /// **'Not tagged'**
  String get songInfoNotTagged;

  /// Song info Style value after the user picked 'None of these / don't tag'.
  ///
  /// In en, this message translates to:
  /// **'No style'**
  String get songInfoNoStyle;

  /// Song info Language value after the user picked 'None of these / don't tag'.
  ///
  /// In en, this message translates to:
  /// **'No language'**
  String get songInfoNoLanguage;

  /// Song info Language value when the user hid the song's language from Styles.
  ///
  /// In en, this message translates to:
  /// **'Not shown'**
  String get songInfoLanguageNotShown;

  /// No description provided for @songInfoLanguageHiddenHint.
  ///
  /// In en, this message translates to:
  /// **'You hid {language}. Show it again in Library › Styles.'**
  String songInfoLanguageHiddenHint(String language);

  /// Hint under 'No singing' when the user's Instrumental fix took the language away.
  ///
  /// In en, this message translates to:
  /// **'Removed when you marked it Instrumental'**
  String get songInfoLanguageRemovedHint;

  /// The AI's tempo in 'AI said: 120 BPM'.
  ///
  /// In en, this message translates to:
  /// **'{bpm} BPM'**
  String songInfoBpm(int bpm);

  /// Screen reader label of a Song info tag row's Wrong? button.
  ///
  /// In en, this message translates to:
  /// **'{label} is wrong? Change it'**
  String songInfoRowWrongLabel(String label);

  /// Song info card: how loud the song is and what loudness levelling does to it.
  ///
  /// In en, this message translates to:
  /// **'Loudness'**
  String get songInfoLoudnessLabel;

  /// The song's loudness, the big line of the card.
  ///
  /// In en, this message translates to:
  /// **'{loudness} LUFS'**
  String songInfoLoudnessValue(String loudness);

  /// Instead of the song's loudness.
  ///
  /// In en, this message translates to:
  /// **'Not measured yet'**
  String get songInfoLoudnessNotMeasured;

  /// Instead of the loudness, for a silent or very short song or one that could not be analysed.
  ///
  /// In en, this message translates to:
  /// **'Can’t be measured'**
  String get songInfoLoudnessCantMeasure;

  /// Chip under the loudness when Suzu did not measure it itself. ReplayGain is a loudness value saved inside the file.
  ///
  /// In en, this message translates to:
  /// **'From the file’s ReplayGain tag'**
  String get songInfoLoudnessFromTag;

  /// Goes into the sentences below as {change} or {missing}, shown bold.
  ///
  /// In en, this message translates to:
  /// **'{db} dB louder'**
  String songInfoLoudnessDbLouder(String db);

  /// Goes into the sentences below as {change} or {missing}, shown bold.
  ///
  /// In en, this message translates to:
  /// **'{db} dB quieter'**
  String songInfoLoudnessDbQuieter(String db);

  /// Goes into the sentences below as {target}.
  ///
  /// In en, this message translates to:
  /// **'your target of {target} LUFS ({name})'**
  String songInfoLoudnessTarget(String target, String name);

  /// The same for a target that is not Quiet, Normal or Loud.
  ///
  /// In en, this message translates to:
  /// **'your target of {target} LUFS'**
  String songInfoLoudnessTargetUnnamed(String target);

  /// No description provided for @songInfoLoudnessReaches.
  ///
  /// In en, this message translates to:
  /// **'Loudness levelling makes it {change} on {output}, to reach {target}.'**
  String songInfoLoudnessReaches(String change, String output, String target);

  /// A very quiet song: levelling adds 10 dB at most.
  ///
  /// In en, this message translates to:
  /// **'Loudness levelling makes it {change} on {output}, the most Suzu adds. It stays {missing} than {target}.'**
  String songInfoLoudnessMostAdded(String change, String output, String missing, String target);

  /// An extremely loud song: levelling takes away 20 dB at most.
  ///
  /// In en, this message translates to:
  /// **'Loudness levelling makes it {change} on {output}, the most Suzu takes away. It stays {missing} than {target}.'**
  String songInfoLoudnessMostTaken(String change, String output, String missing, String target);

  /// Levelling is on and changes nothing.
  ///
  /// In en, this message translates to:
  /// **'Already at {target}, so loudness levelling leaves it as it is.'**
  String songInfoLoudnessOnTarget(String target);

  /// The output music plays on now.
  ///
  /// In en, this message translates to:
  /// **'Loudness levelling is off for {output}, so it doesn’t change this song.'**
  String songInfoLoudnessOff(String output);

  /// Under the sentence when the loudness became known while the song is in the player.
  ///
  /// In en, this message translates to:
  /// **'This starts the next time you play the song.'**
  String get songInfoLoudnessNextStart;

  /// Under Not measured yet and Can’t be measured, levelling on.
  ///
  /// In en, this message translates to:
  /// **'{why, select, failed{The song may be silent, too short or damaged, so} other{Suzu measures it when it analyses the song. Until then}} loudness levelling leaves it as it is.'**
  String songInfoLoudnessUnknownUnchanged(String why);

  /// Under Not measured yet and Can’t be measured, levelling on with the target Loud or Quiet.
  ///
  /// In en, this message translates to:
  /// **'{why, select, failed{The song may be silent, too short or damaged, so} other{Suzu measures it when it analyses the song. Until then}} loudness levelling makes it {change}, as if it were {loudness} LUFS.'**
  String songInfoLoudnessUnknownChanged(String why, String change, String loudness);

  /// Under Not measured yet and Can’t be measured, levelling off.
  ///
  /// In en, this message translates to:
  /// **'{why, select, failed{The song may be silent, too short or damaged.} other{Suzu measures it when it analyses the song.}} Loudness levelling is off for {output}, so it doesn’t change this song.'**
  String songInfoLoudnessUnknownOff(String why, String output);

  /// Small note under the sentence while the switch Soften loud parts (soundSoftening) is on: the sentence only says what levelling does to the whole song.
  ///
  /// In en, this message translates to:
  /// **'“Soften loud parts” also turns down any loud parts in it.'**
  String get songInfoLoudnessSoftening;

  /// Small note in the Loudness card, like the caption of the loudness target on the equalizer page.
  ///
  /// In en, this message translates to:
  /// **'LUFS is the unit for how loud a song sounds on average.'**
  String get songInfoLoudnessUnit;

  /// Start of the loudness scale.
  ///
  /// In en, this message translates to:
  /// **'Quieter'**
  String get songInfoLoudnessScaleQuieter;

  /// End of the loudness scale.
  ///
  /// In en, this message translates to:
  /// **'Louder'**
  String get songInfoLoudnessScaleLouder;

  /// Key of the scale: the song as it is in the file.
  ///
  /// In en, this message translates to:
  /// **'The file'**
  String get songInfoLoudnessKeyFile;

  /// Key of the scale: the song after loudness levelling.
  ///
  /// In en, this message translates to:
  /// **'After levelling'**
  String get songInfoLoudnessKeyAfter;

  /// Key of the scale: the loudness target.
  ///
  /// In en, this message translates to:
  /// **'Your target'**
  String get songInfoLoudnessKeyTarget;

  /// Link that opens the equalizer page at Loudness levelling.
  ///
  /// In en, this message translates to:
  /// **'Loudness levelling settings'**
  String get songInfoLoudnessSettings;

  /// Snackbar after removing one Mood or Instrument tag, like 'Party removed'.
  ///
  /// In en, this message translates to:
  /// **'{tag} removed'**
  String tagFixFamilyTagRemoved(String tag);

  /// Snackbar after adding one Mood or Instrument tag, like 'Violin added'.
  ///
  /// In en, this message translates to:
  /// **'{tag} added'**
  String tagFixFamilyTagAdded(String tag);

  /// Subtitle of 'Instrumental' in 'Singing or instrumental?' when the AI called the song instrumental.
  ///
  /// In en, this message translates to:
  /// **'The AI’s guess. Also removes the language ({language})'**
  String tagFixAiGuessAlsoRemovesLanguage(String language);

  /// Screen reader label of a Mood or Instrument chip on the Styles tab.
  ///
  /// In en, this message translates to:
  /// **'{label}, {kind}, {songs}'**
  String stylesTagChipLabel(String label, String kind, String songs);

  /// Filter songs group: Piano, Synth, Drums, Guitar, Violin.
  ///
  /// In en, this message translates to:
  /// **'Instruments'**
  String get libraryFilterInstruments;

  /// No description provided for @analysisRunning.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{done} of 1 song analysed} other{{done} of {total} songs analysed}}'**
  String analysisRunning(int done, int total);

  /// Shown while analysis runs and no song is done yet.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{Starting to analyse 1 song} other{Starting to analyse {total} songs}}'**
  String analysisStarting(int total);

  /// In place of the time left while the first songs are analysed and the phone's speed is not known yet.
  ///
  /// In en, this message translates to:
  /// **'Working out the time left'**
  String get analysisTimeLeftNotKnown;

  /// No description provided for @analysisTimeLeftUnderAMinute.
  ///
  /// In en, this message translates to:
  /// **'Less than a minute left'**
  String get analysisTimeLeftUnderAMinute;

  /// No description provided for @analysisTimeLeftMinutes.
  ///
  /// In en, this message translates to:
  /// **'About {minutes} min left'**
  String analysisTimeLeftMinutes(int minutes);

  /// No description provided for @analysisTimeLeftHours.
  ///
  /// In en, this message translates to:
  /// **'About {hours} h left'**
  String analysisTimeLeftHours(int hours);

  /// No description provided for @analysisTimeLeftHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'About {hours} h {minutes} min left'**
  String analysisTimeLeftHoursMinutes(int hours, int minutes);

  /// No description provided for @analysisWaitingForCharging.
  ///
  /// In en, this message translates to:
  /// **'Paused · waiting for charging'**
  String get analysisWaitingForCharging;

  /// No description provided for @analysisSongsDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} songs done'**
  String analysisSongsDone(int done, int total);

  /// Progress bar's screen-reader value, and the Styles card when analysis is not running.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{done} of 1 song analysed} other{{done} of {total} songs analysed}}'**
  String analysisSongsAnalysed(int done, int total);

  /// Button on the analysis indicator while it waits for charging: analyse now without waiting.
  ///
  /// In en, this message translates to:
  /// **'Start now'**
  String get analysisStartNow;

  /// No description provided for @analysisStartedNowSnack.
  ///
  /// In en, this message translates to:
  /// **'Analysing now, without waiting for charging'**
  String get analysisStartedNowSnack;

  /// No description provided for @settingsAiAllAnalysed.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{1 song analysed} other{All {total} songs analysed}}'**
  String settingsAiAllAnalysed(int total);

  /// No description provided for @settingsAiNotRunning.
  ///
  /// In en, this message translates to:
  /// **'{done, plural, =0{Not started} other{{done} of {total} songs analysed · not running}}'**
  String settingsAiNotRunning(int done, int total);

  /// No description provided for @settingsAnalysisStart.
  ///
  /// In en, this message translates to:
  /// **'Start song analysis'**
  String get settingsAnalysisStart;

  /// No description provided for @settingsAnalysisStartSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song not analysed yet. You picked “Not now” at setup.} other{{count} songs not analysed yet. You picked “Not now” at setup.}}'**
  String settingsAnalysisStartSubtitle(int count);

  /// No description provided for @settingsAnalysisStartButton.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get settingsAnalysisStartButton;

  /// No description provided for @settingsAnalysisStartsWhenCharging.
  ///
  /// In en, this message translates to:
  /// **'Song analysis starts when the phone charges'**
  String get settingsAnalysisStartsWhenCharging;

  /// No description provided for @settingsAnalysisStarted.
  ///
  /// In en, this message translates to:
  /// **'Song analysis started'**
  String get settingsAnalysisStarted;

  /// No description provided for @settingsAnalysisChargingOnly.
  ///
  /// In en, this message translates to:
  /// **'Analyse only while charging'**
  String get settingsAnalysisChargingOnly;

  /// No description provided for @settingsAnalysisPause.
  ///
  /// In en, this message translates to:
  /// **'Pause song analysis'**
  String get settingsAnalysisPause;

  /// No description provided for @settingsAnalysisPauseButton.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get settingsAnalysisPauseButton;

  /// No description provided for @settingsAnalysisPaused.
  ///
  /// In en, this message translates to:
  /// **'Song analysis is paused'**
  String get settingsAnalysisPaused;

  /// No description provided for @settingsAnalysisNotAnalysedYet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song not analysed yet.} other{{count} songs not analysed yet.}}'**
  String settingsAnalysisNotAnalysedYet(int count);

  /// No description provided for @settingsAnalysisResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get settingsAnalysisResume;

  /// No description provided for @onboardingDoneAnalysingNow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{All set. Analysing 1 song in the background.} other{All set. Analysing {count} songs in the background.}}'**
  String onboardingDoneAnalysingNow(int count);

  /// As onboardingDoneAnalysingNow, while the first scan has not counted the songs yet, or found none.
  ///
  /// In en, this message translates to:
  /// **'All set. Analysing your songs in the background.'**
  String get onboardingDoneAnalysing;

  /// No description provided for @onboardingDoneWhenCharging.
  ///
  /// In en, this message translates to:
  /// **'All set. Analysis starts when the phone charges.'**
  String get onboardingDoneWhenCharging;

  /// No description provided for @onboardingDoneNotNow.
  ///
  /// In en, this message translates to:
  /// **'All set. Start song analysis any time in Settings.'**
  String get onboardingDoneNotNow;

  /// No description provided for @speedPitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Speed and pitch'**
  String get speedPitchTitle;

  /// No description provided for @speedPitchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For this song and the ones after it, until you reset.'**
  String get speedPitchSubtitle;

  /// Under the title Speed and pitch, while a picked sound of EQ & FX sets what is heard.
  ///
  /// In en, this message translates to:
  /// **'{what, select, speed{“{sound}” sets this speed. A change here changes your effects.} pitch{“{sound}” sets this pitch. A change here changes your effects.} other{“{sound}” sets this speed and pitch. A change here changes your effects.}}'**
  String speedPitchSetBySound(String what, String sound);

  /// As speedPitchSetBySound, when no sound is picked.
  ///
  /// In en, this message translates to:
  /// **'{what, select, speed{Your effects set this speed. A change here changes them.} pitch{Your effects set this pitch. A change here changes them.} other{Your effects set this speed and pitch. A change here changes them.}}'**
  String speedPitchSetByEffects(String what);

  /// Speed slider's name in the Speed and pitch sheet.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speedPitchSpeed;

  /// Pitch slider's name in the Speed and pitch sheet.
  ///
  /// In en, this message translates to:
  /// **'Pitch'**
  String get speedPitchPitch;

  /// No description provided for @speedPitchReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get speedPitchReset;

  /// Screen-reader label of the speed slider's Reset button.
  ///
  /// In en, this message translates to:
  /// **'Reset speed'**
  String get speedPitchResetSpeed;

  /// Screen-reader label of the pitch slider's Reset button.
  ///
  /// In en, this message translates to:
  /// **'Reset pitch'**
  String get speedPitchResetPitch;

  /// Speed and pitch: the switch between the Speed and Pitch sliders. On, the pitch moves with the speed, as when a record plays slower or faster.
  ///
  /// In en, this message translates to:
  /// **'Pitch follows speed'**
  String get speedPitchFollowsSpeed;

  /// Speed and pitch: the small line under the switch "Pitch follows speed".
  ///
  /// In en, this message translates to:
  /// **'Like a record: slower sounds lower, faster sounds higher.'**
  String get speedPitchFollowsSpeedHint;

  /// No description provided for @speedPitchFooter.
  ///
  /// In en, this message translates to:
  /// **'Pitch moves the key up or down without changing the speed.'**
  String get speedPitchFooter;

  /// A speed, e.g. 1.25×. The number is already formatted.
  ///
  /// In en, this message translates to:
  /// **'{speed}×'**
  String speedPitchSpeedValue(String speed);

  /// A pitch in semitones (st), e.g. +2 st, −3 st, 0 st. The signed number is already formatted.
  ///
  /// In en, this message translates to:
  /// **'{semitones} st'**
  String speedPitchPitchValue(String semitones);

  /// Screen-reader label of the speed badge on the mini player and Now playing.
  ///
  /// In en, this message translates to:
  /// **'Speed and pitch changed: {value}. Open speed and pitch'**
  String speedPitchBadgeLabel(String value);

  /// No description provided for @settingsGroupPlayback.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get settingsGroupPlayback;

  /// No description provided for @settingsBatteryHelper.
  ///
  /// In en, this message translates to:
  /// **'Music stops in the background?'**
  String get settingsBatteryHelper;

  /// No description provided for @settingsBatteryHelperSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Battery helper: steps for Samsung, Xiaomi, Pixel'**
  String get settingsBatteryHelperSubtitle;

  /// Settings › Playback group: the row that opens the Playback page.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get playbackRowTitle;

  /// Subtitle of the Settings › Playback row.
  ///
  /// In en, this message translates to:
  /// **'Gapless, fades, start page'**
  String get playbackRowSubtitle;

  /// Title of the Settings › Playback page.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get playbackPageTitle;

  /// Settings › Playback group label.
  ///
  /// In en, this message translates to:
  /// **'Between songs'**
  String get playbackGroupBetweenSongs;

  /// Settings › Playback switch, on by default: no gap between songs (the files' encoder silence is cut).
  ///
  /// In en, this message translates to:
  /// **'Gapless playback'**
  String get playbackGapless;

  /// No description provided for @playbackGaplessSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No silence between tracks of an album that flows on, like a live record'**
  String get playbackGaplessSubtitle;

  /// Settings › Playback choice: Off, Short or Long.
  ///
  /// In en, this message translates to:
  /// **'Fade between songs'**
  String get playbackSongFade;

  /// No description provided for @playbackSongFadeOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get playbackSongFadeOff;

  /// No description provided for @playbackSongFadeShort.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get playbackSongFadeShort;

  /// No description provided for @playbackSongFadeLong.
  ///
  /// In en, this message translates to:
  /// **'Long'**
  String get playbackSongFadeLong;

  /// No description provided for @playbackSongFadeOffSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Songs play one after another.'**
  String get playbackSongFadeOffSubtitle;

  /// The songs do not overlap: the end of a song fades out for 1 second, then the next song fades in for 1 second.
  ///
  /// In en, this message translates to:
  /// **'The end of each song fades out and the next fades in, over 2 seconds.'**
  String get playbackSongFadeShortSubtitle;

  /// The songs do not overlap: the end of a song fades out for 3 seconds, then the next song fades in for 3 seconds.
  ///
  /// In en, this message translates to:
  /// **'The end of each song fades out and the next fades in, over 6 seconds.'**
  String get playbackSongFadeLongSubtitle;

  /// Settings › Playback switch, off by default.
  ///
  /// In en, this message translates to:
  /// **'Fade on pause and play'**
  String get playbackFadeOnPause;

  /// No description provided for @playbackFadeOnPauseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The volume eases out and in, instead of a hard stop'**
  String get playbackFadeOnPauseSubtitle;

  /// Settings › Playback group label.
  ///
  /// In en, this message translates to:
  /// **'Starting and stopping'**
  String get playbackGroupStartStop;

  /// Settings › Playback choice: which page shows when the app opens.
  ///
  /// In en, this message translates to:
  /// **'Open the app on'**
  String get playbackStartPage;

  /// No description provided for @playbackStartHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get playbackStartHome;

  /// No description provided for @playbackStartLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get playbackStartLibrary;

  /// The page the user was on when they last left the app.
  ///
  /// In en, this message translates to:
  /// **'Last page'**
  String get playbackStartLast;

  /// Snackbar after picking Home or Library under Open the app on.
  ///
  /// In en, this message translates to:
  /// **'Next time, the app opens on {page}'**
  String playbackStartSnack(String page);

  /// Snackbar after picking Last page under Open the app on.
  ///
  /// In en, this message translates to:
  /// **'Next time, the app opens on the page you left'**
  String get playbackStartLastSnack;

  /// Settings › Playback switch, on by default.
  ///
  /// In en, this message translates to:
  /// **'Resume after a call'**
  String get playbackResumeAfterCall;

  /// No description provided for @playbackResumeAfterCallSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Music pauses for a call and plays again when it ends'**
  String get playbackResumeAfterCallSubtitle;

  /// Settings › Playback switch, off by default.
  ///
  /// In en, this message translates to:
  /// **'Play when headphones are plugged in'**
  String get playbackHeadphones;

  /// No description provided for @playbackHeadphonesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Wired and USB headphones'**
  String get playbackHeadphonesSubtitle;

  /// Settings › Playback group label.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get playbackGroupAdvanced;

  /// Settings › Playback switch, off by default.
  ///
  /// In en, this message translates to:
  /// **'Skip silence'**
  String get playbackSkipSilence;

  /// No description provided for @playbackSkipSilenceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Skips long quiet parts at the start and end of songs'**
  String get playbackSkipSilenceSubtitle;

  /// No description provided for @batteryHelperTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery helper'**
  String get batteryHelperTitle;

  /// No description provided for @batteryHelperIntro.
  ///
  /// In en, this message translates to:
  /// **'Some phones close apps in the background to save battery, so music stops when the screen is off. These steps let the app keep playing.'**
  String get batteryHelperIntro;

  /// No description provided for @batteryUseOptimisedTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery use: Optimised'**
  String get batteryUseOptimisedTitle;

  /// No description provided for @batteryUseOptimisedBody.
  ///
  /// In en, this message translates to:
  /// **'Android may stop the music after a while.'**
  String get batteryUseOptimisedBody;

  /// No description provided for @batteryUseUnrestrictedTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery use: Unrestricted'**
  String get batteryUseUnrestrictedTitle;

  /// No description provided for @batteryUseUnrestrictedBody.
  ///
  /// In en, this message translates to:
  /// **'Android won’t stop the music.'**
  String get batteryUseUnrestrictedBody;

  /// No description provided for @batteryUseRestrictedTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery use: Restricted'**
  String get batteryUseRestrictedTitle;

  /// No description provided for @batteryUseRestrictedBody.
  ///
  /// In en, this message translates to:
  /// **'Android stops the music when the app is in the background. Choose “Unrestricted”.'**
  String get batteryUseRestrictedBody;

  /// No description provided for @batteryUseUnknownTitle.
  ///
  /// In en, this message translates to:
  /// **'The app couldn’t check battery use on this phone'**
  String get batteryUseUnknownTitle;

  /// No description provided for @batteryUseUnknownBody.
  ///
  /// In en, this message translates to:
  /// **'If music stops when the screen is off, follow the steps below.'**
  String get batteryUseUnknownBody;

  /// No description provided for @batteryOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open battery settings'**
  String get batteryOpenSettings;

  /// No description provided for @batteryOpenSettingsFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the battery settings. Open the Settings app, then Apps.'**
  String get batteryOpenSettingsFailed;

  /// No description provided for @batteryStepsHeader.
  ///
  /// In en, this message translates to:
  /// **'Steps for your phone'**
  String get batteryStepsHeader;

  /// Screen-reader name of the brand buttons.
  ///
  /// In en, this message translates to:
  /// **'Phone brand'**
  String get batteryPhoneBrand;

  /// No description provided for @batteryBrandSamsung.
  ///
  /// In en, this message translates to:
  /// **'Samsung'**
  String get batteryBrandSamsung;

  /// No description provided for @batteryBrandXiaomi.
  ///
  /// In en, this message translates to:
  /// **'Xiaomi'**
  String get batteryBrandXiaomi;

  /// No description provided for @batteryBrandPixel.
  ///
  /// In en, this message translates to:
  /// **'Pixel'**
  String get batteryBrandPixel;

  /// No description provided for @batteryBrandOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get batteryBrandOther;

  /// Samsung steps, one per line.
  ///
  /// In en, this message translates to:
  /// **'Open Settings › Apps › {app} › Battery.\nChoose “Unrestricted”.\nOpen Settings › Battery › Background usage limits.\nCheck that {app} is not under “Sleeping apps” or “Deep sleeping apps”. You can add it to “Never sleeping apps”.'**
  String batteryStepsSamsung(String app);

  /// Xiaomi steps, one per line.
  ///
  /// In en, this message translates to:
  /// **'Open Settings › Apps › Manage apps › {app}.\nTurn on “Autostart”.\nTap “Battery saver” and choose “No restrictions”.\nOpen Recent apps, press and hold {app}, and tap the lock. Clearing recent apps then leaves it running.'**
  String batteryStepsXiaomi(String app);

  /// Pixel steps, one per line.
  ///
  /// In en, this message translates to:
  /// **'Open Settings › Apps › {app} › App battery usage.\nChoose “Unrestricted”.'**
  String batteryStepsPixel(String app);

  /// Steps for other brands, one per line.
  ///
  /// In en, this message translates to:
  /// **'Open Settings › Apps › {app}.\nFind “Battery” and choose “Unrestricted”, “No restrictions” or “Don’t optimise”.'**
  String batteryStepsOther(String app);

  /// No description provided for @batteryNotePixel.
  ///
  /// In en, this message translates to:
  /// **'Pixel phones rarely stop music. Do this only if it happens.'**
  String get batteryNotePixel;

  /// No description provided for @batteryNoteOther.
  ///
  /// In en, this message translates to:
  /// **'dontkillmyapp.com has steps for most brands.'**
  String get batteryNoteOther;

  /// No description provided for @batteryCheckHeader.
  ///
  /// In en, this message translates to:
  /// **'Check that it works'**
  String get batteryCheckHeader;

  /// No description provided for @batteryCheckLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Play a song and lock the phone'**
  String get batteryCheckLockTitle;

  /// No description provided for @batteryCheckLockBody.
  ///
  /// In en, this message translates to:
  /// **'Leave it for 10 minutes. If the music still plays, you are done.'**
  String get batteryCheckLockBody;

  /// No description provided for @batteryCheckSaverTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery saver can still stop it'**
  String get batteryCheckSaverTitle;

  /// No description provided for @batteryCheckSaverBody.
  ///
  /// In en, this message translates to:
  /// **'When Battery saver is on, some phones stop all background apps.'**
  String get batteryCheckSaverBody;

  /// No description provided for @batteryCredit.
  ///
  /// In en, this message translates to:
  /// **'Steps follow dontkillmyapp.com. Menu names differ between phone models and Android versions.'**
  String get batteryCredit;

  /// Section heading on the Your stats page.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get statsListening;

  /// No description provided for @statsListeningTime.
  ///
  /// In en, this message translates to:
  /// **'Listening time'**
  String get statsListeningTime;

  /// Label under one column of the Listening time chart; each column is 7 days, the last one ends today. The last word goes on a second line.
  ///
  /// In en, this message translates to:
  /// **'{weeks, plural, =0{This week} =1{Last week} other{{weeks} weeks ago}}'**
  String statsWeekAgo(int weeks);

  /// Listening time of an hour or more, e.g. 4 h 12 min.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String statsHoursMinutes(int hours, int minutes);

  /// Listening time under an hour, e.g. 45 min.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String statsMinutes(int minutes);

  /// Listening time of whole hours, e.g. 2 h.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String statsHours(int hours);

  /// Screen-reader text for one column of a Listening chart.
  ///
  /// In en, this message translates to:
  /// **'{name}: {time}'**
  String statsChartValue(String name, String time);

  /// Under the weekly chart; biggest is one of the statsBiggestWeek sentences.
  ///
  /// In en, this message translates to:
  /// **'Over the last {weeks} weeks. {biggest}'**
  String statsTotalWeeks(int weeks, String biggest);

  /// Which week had the most listening.
  ///
  /// In en, this message translates to:
  /// **'{weeks, plural, =0{This week was your biggest.} =1{Last week was your biggest.} other{Your biggest week was {weeks} weeks ago.}}'**
  String statsBiggestWeek(int weeks);

  /// Under the daily chart, shown while all listening is from the last 7 days.
  ///
  /// In en, this message translates to:
  /// **'That is about {time} a day over the last 7 days.'**
  String statsPerDay(String time);

  /// Screen-reader name of the daily chart.
  ///
  /// In en, this message translates to:
  /// **'Time played each day'**
  String get statsDaysChart;

  /// Name of the card with listening per hour of the day.
  ///
  /// In en, this message translates to:
  /// **'Time of day'**
  String get statsTimeOfDay;

  /// Small text under the hour with the most listening.
  ///
  /// In en, this message translates to:
  /// **'your busiest hour, {time}'**
  String statsBusiestHour(String time);

  /// Screen-reader name of the chart per hour.
  ///
  /// In en, this message translates to:
  /// **'Time played in each hour of the day'**
  String get statsHoursChart;

  /// Under a picked hour: how long the user listened in it and when it ends, e.g. 12 min until 22:00.
  ///
  /// In en, this message translates to:
  /// **'{time} until {end}'**
  String statsUntil(String time, String end);

  /// Screen-reader name of one hour, e.g. 21:00 to 22:00.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String statsHourRange(String start, String end);

  /// Under the chart per hour (5:00 to 12:00).
  ///
  /// In en, this message translates to:
  /// **'Mornings are when you listen most.'**
  String get statsMornings;

  /// Under the chart per hour (12:00 to 17:00).
  ///
  /// In en, this message translates to:
  /// **'Afternoons are when you listen most.'**
  String get statsAfternoons;

  /// Under the chart per hour (17:00 to 22:00).
  ///
  /// In en, this message translates to:
  /// **'Evenings are when you listen most.'**
  String get statsEvenings;

  /// Under the chart per hour (22:00 to 5:00).
  ///
  /// In en, this message translates to:
  /// **'Late nights are when you listen most.'**
  String get statsLateNights;

  /// Name of the card with listening per weekday.
  ///
  /// In en, this message translates to:
  /// **'Day of the week'**
  String get statsDayOfWeek;

  /// Small text under the weekday with the most listening.
  ///
  /// In en, this message translates to:
  /// **'{time} in {weeks, plural, =1{the last 7 days} other{{weeks} weeks}}'**
  String statsInWeeks(String time, int weeks);

  /// Screen-reader name of the chart per weekday.
  ///
  /// In en, this message translates to:
  /// **'Time played on each weekday'**
  String get statsWeekdaysChart;

  /// Under the chart per weekday.
  ///
  /// In en, this message translates to:
  /// **'{day} alone is {percent}% of your listening.'**
  String statsWeekdayShare(String day, int percent);

  /// Name of the card with the most played song.
  ///
  /// In en, this message translates to:
  /// **'Top song'**
  String get statsTopSong;

  /// Under the top song's cover.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You played it once} other{You played it {count} times}} in {weeks} weeks.'**
  String statsTopSongPlays(int count, int weeks);

  /// Name of the card with the most played artists.
  ///
  /// In en, this message translates to:
  /// **'Top artist'**
  String get statsTopArtist;

  /// Under the only artist played; plays is e.g. 12 plays.
  ///
  /// In en, this message translates to:
  /// **'{plays}.'**
  String statsTopArtistPlays(String plays);

  /// Under the top artists: how far the first is ahead of the second. plays is e.g. 12 plays.
  ///
  /// In en, this message translates to:
  /// **'{plays}, {more} more than {artist}.'**
  String statsTopArtistLead(String plays, int more, String artist);

  /// Under the top artists when the first two have equally many plays.
  ///
  /// In en, this message translates to:
  /// **'{plays}, as many as {artist}.'**
  String statsTopArtistTie(String plays, String artist);

  /// Screen-reader name of the row of dots under the Listening cards.
  ///
  /// In en, this message translates to:
  /// **'Choose a card'**
  String get statsChooseCard;

  /// Screen-reader text of one dot.
  ///
  /// In en, this message translates to:
  /// **'Card {number} of {count}'**
  String statsCardOf(int number, int count);

  /// No description provided for @statsListeningEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Most played, top artists, time per week'**
  String get statsListeningEmptyTitle;

  /// No description provided for @statsListeningEmptyText.
  ///
  /// In en, this message translates to:
  /// **'Starts counting from your first play.'**
  String get statsListeningEmptyText;

  /// No description provided for @statsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your listening stats'**
  String get statsLoadError;

  /// Section heading on the Your stats page, above the library cards.
  ///
  /// In en, this message translates to:
  /// **'Your library'**
  String get statsYourLibrary;

  /// Under the big song total on Your stats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{song on this phone} other{songs on this phone}}'**
  String statsSongsOnPhone(int count);

  /// No description provided for @statsVocalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Vocals and instrumental'**
  String get statsVocalsTitle;

  /// After a bold count: '412 with vocals'.
  ///
  /// In en, this message translates to:
  /// **'with vocals'**
  String get statsWithVocals;

  /// After a bold count: '234 instrumental'.
  ///
  /// In en, this message translates to:
  /// **'instrumental'**
  String get statsInstrumental;

  /// Screen-reader text for the vocals and instrumental bar.
  ///
  /// In en, this message translates to:
  /// **'{vocals} with vocals, {instrumental} instrumental'**
  String statsVocalsSplit(int vocals, int instrumental);

  /// Tag on an AI card while not every song is analysed yet.
  ///
  /// In en, this message translates to:
  /// **'So far'**
  String get statsSoFar;

  /// No description provided for @statsTopStyles.
  ///
  /// In en, this message translates to:
  /// **'Top styles'**
  String get statsTopStyles;

  /// Card with every mood and how many songs show it. A song can have several moods.
  ///
  /// In en, this message translates to:
  /// **'Moods'**
  String get statsMoods;

  /// No description provided for @statsTopLanguages.
  ///
  /// In en, this message translates to:
  /// **'Top languages sung'**
  String get statsTopLanguages;

  /// No description provided for @statsNoneAnalysed.
  ///
  /// In en, this message translates to:
  /// **'No songs analysed yet.'**
  String get statsNoneAnalysed;

  /// NEW wording, not in the design. Your stats, a card (Top styles, Moods, Top languages sung) with nothing to list although songs are analysed, e.g. only instrumental songs.
  ///
  /// In en, this message translates to:
  /// **'None detected in your songs.'**
  String get statsNoneDetected;

  /// Shown when the best result needed a typo fix. {words} is the typed text with the fixes, shown in bold.
  ///
  /// In en, this message translates to:
  /// **'Showing results for {words}'**
  String searchShowingResultsFor(String words);

  /// No description provided for @searchGroupLyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get searchGroupLyrics;

  /// No description provided for @searchLyricsSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching lyrics…'**
  String get searchLyricsSearching;

  /// No description provided for @searchLyricsNone.
  ///
  /// In en, this message translates to:
  /// **'No lyrics on this phone match'**
  String get searchLyricsNone;

  /// A lyric line found by Search, in quotes.
  ///
  /// In en, this message translates to:
  /// **'“{line}”'**
  String searchLyricLine(String line);

  /// Under a lyric line: its song and where the line starts.
  ///
  /// In en, this message translates to:
  /// **'{title} · {time}'**
  String searchLyricSongAndTime(String title, String time);

  /// Now playing ⋮ menu item while the cover shows.
  ///
  /// In en, this message translates to:
  /// **'Show lyrics'**
  String get nowPlayingShowLyrics;

  /// Now playing ⋮ menu item while the lyrics show.
  ///
  /// In en, this message translates to:
  /// **'Show cover'**
  String get nowPlayingShowCover;

  /// Now playing quick action that shows or hides the lyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get nowPlayingLyrics;

  /// Toggle chip above the lyrics: words fill as they are sung.
  ///
  /// In en, this message translates to:
  /// **'Karaoke'**
  String get lyricsKaraoke;

  /// Toggle chip above the lyrics: shows the translation line under each line.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get lyricsTranslation;

  /// No description provided for @lyricsNone.
  ///
  /// In en, this message translates to:
  /// **'No lyrics for this song'**
  String get lyricsNone;

  /// Explains online lyrics, under the no-lyrics title while they are off, and under the Settings switch while it is on.
  ///
  /// In en, this message translates to:
  /// **'Looks up lyrics on LRCLIB when a song has none. This is the only feature that uses the internet.'**
  String get lyricsOnlineNote;

  /// No description provided for @lyricsTurnOnOnline.
  ///
  /// In en, this message translates to:
  /// **'Turn on online lyrics'**
  String get lyricsTurnOnOnline;

  /// No description provided for @lyricsOnlineOnSnack.
  ///
  /// In en, this message translates to:
  /// **'Online lyrics on. Only lyrics lookups use the internet.'**
  String get lyricsOnlineOnSnack;

  /// No description provided for @lyricsSearchesNote.
  ///
  /// In en, this message translates to:
  /// **'Searches LRCLIB by title, artist, album and length.'**
  String get lyricsSearchesNote;

  /// No description provided for @lyricsFindOnline.
  ///
  /// In en, this message translates to:
  /// **'Find lyrics online'**
  String get lyricsFindOnline;

  /// No description provided for @lyricsSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching LRCLIB…'**
  String get lyricsSearching;

  /// No description provided for @lyricsNotOnLrclib.
  ///
  /// In en, this message translates to:
  /// **'LRCLIB has no lyrics for this song'**
  String get lyricsNotOnLrclib;

  /// Placeholder (waiting on design): LRCLIB answered that the song has no singing.
  ///
  /// In en, this message translates to:
  /// **'LRCLIB lists this song as instrumental'**
  String get lyricsInstrumentalOnLrclib;

  /// No description provided for @lyricsSearchAgain.
  ///
  /// In en, this message translates to:
  /// **'Search again'**
  String get lyricsSearchAgain;

  /// No description provided for @lyricsNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Lyrics lookups need it'**
  String get lyricsNoInternet;

  /// No description provided for @lyricsUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach LRCLIB. Try again later'**
  String get lyricsUnreachable;

  /// No description provided for @lyricsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get lyricsTryAgain;

  /// No description provided for @lyricsFromLrclib.
  ///
  /// In en, this message translates to:
  /// **'Lyrics from LRCLIB'**
  String get lyricsFromLrclib;

  /// Source line under lyrics found online as plain text with no times.
  ///
  /// In en, this message translates to:
  /// **'Lyrics from LRCLIB · without timing'**
  String get lyricsFromLrclibUntimed;

  /// Button beside the source line: these lyrics belong to another song, take them away.
  ///
  /// In en, this message translates to:
  /// **'Wrong lyrics'**
  String get lyricsWrong;

  /// Snackbar after the button lyricsWrong (with Undo).
  ///
  /// In en, this message translates to:
  /// **'Lyrics removed'**
  String get lyricsRemoved;

  /// Screen reader label of an instrumental gap in the lyrics (three dots). {time} is where it starts.
  ///
  /// In en, this message translates to:
  /// **'Instrumental, {time}'**
  String lyricsInstrumentalGap(String time);

  /// No description provided for @settingsGroupLyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get settingsGroupLyrics;

  /// No description provided for @settingsLyricsOnline.
  ///
  /// In en, this message translates to:
  /// **'Find lyrics online'**
  String get settingsLyricsOnline;

  /// No description provided for @settingsLyricsOnlineOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsLyricsOnlineOff;

  /// No description provided for @settingsLyricsTranslation.
  ///
  /// In en, this message translates to:
  /// **'Show translation'**
  String get settingsLyricsTranslation;

  /// No description provided for @settingsLyricsTranslationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A second line under each lyric line, when the lyrics file has one'**
  String get settingsLyricsTranslationSubtitle;

  /// No description provided for @settingsLyricsKaraoke.
  ///
  /// In en, this message translates to:
  /// **'Karaoke (word by word)'**
  String get settingsLyricsKaraoke;

  /// No description provided for @settingsLyricsKaraokeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Lights each word as it is sung, when the lyrics file has word timing'**
  String get settingsLyricsKaraokeSubtitle;

  /// Placeholder row (waiting on design), Android 10 only: pick the music folder so .lrc files can be read.
  ///
  /// In en, this message translates to:
  /// **'Read lyrics files'**
  String get settingsLyricsFiles;

  /// No description provided for @settingsLyricsFilesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick your music folder once so the .lrc files next to your songs can be read'**
  String get settingsLyricsFilesSubtitle;

  /// No description provided for @settingsCreditLrclib.
  ///
  /// In en, this message translates to:
  /// **'Lyrics from LRCLIB'**
  String get settingsCreditLrclib;

  /// No description provided for @settingsCreditLrclibText.
  ///
  /// In en, this message translates to:
  /// **'Only when “Find lyrics online” is on'**
  String get settingsCreditLrclibText;

  /// Design wording (tonal-fx-view.js). The player's button, the sheet it opens and the row in Settings › Sound.
  ///
  /// In en, this message translates to:
  /// **'EQ & FX'**
  String get effectsTitle;

  /// Under "EQ & FX" in Settings › Sound.
  ///
  /// In en, this message translates to:
  /// **'Equalizer, effects and headphones'**
  String get effectsSettingsSubtitle;

  /// Under "Equalizer" in the sheet EQ & FX: the preset (or Off) and the output that plays.
  ///
  /// In en, this message translates to:
  /// **'{preset} · {output}'**
  String effectsEqualizerSummary(String preset, String output);

  /// The preset in effectsEqualizerSummary while a headphone correction is on.
  ///
  /// In en, this message translates to:
  /// **'{preset} + AutoEq'**
  String effectsPresetWithAutoEq(String preset);

  /// The bar with the switch for all effects.
  ///
  /// In en, this message translates to:
  /// **'Effects'**
  String get effectsBarTitle;

  /// An effect's tile while it is off; also the equalizer in effectsEqualizerSummary.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get effectsOff;

  /// Under "Effects" while all are switched off.
  ///
  /// In en, this message translates to:
  /// **'Off. You hear the original.'**
  String get effectsAllOff;

  /// Under "Effects" when their names are too long.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 effect on} other{{count} effects on}}'**
  String effectsCountOn(int count);

  /// In place of the bar until an effect is set.
  ///
  /// In en, this message translates to:
  /// **'Tap a tile to switch it on. Drag it sideways to set how much.'**
  String get effectsHint;

  /// Heading over the chips of the sounds the user saved in “EQ & FX”.
  ///
  /// In en, this message translates to:
  /// **'Your sounds'**
  String get effectsYourSounds;

  /// Button beside “Your sounds”: opens the list to rename and delete them.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get effectsEditSounds;

  /// The same button while that list is open: back to the chips.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get effectsEditSoundsDone;

  /// The sound the user started from, after a change that is not saved: in the bar, on the player's badge and the spoken name of its chip.
  ///
  /// In en, this message translates to:
  /// **'{sound}, changed'**
  String effectsChangedSound(String sound);

  /// Button in the bar and in the save step: saves what is set as a sound of the user's own.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get effectsSave;

  /// Spoken name of the Save button in the bar.
  ///
  /// In en, this message translates to:
  /// **'Save as your own sound'**
  String get effectsSaveLabel;

  /// Spoken name of the greyed Save button: nothing new to save.
  ///
  /// In en, this message translates to:
  /// **'Saved as {sound}'**
  String effectsSavedLabel(String sound);

  /// As effectsSave, in the bar when the row songFileTitle is there too.
  ///
  /// In en, this message translates to:
  /// **'Save sound'**
  String get effectsSaveSound;

  /// As effectsCopy, in the bar when the row songFileTitle is there too.
  ///
  /// In en, this message translates to:
  /// **'Copy sound'**
  String get effectsCopySound;

  /// Button in the bar while a ready-made sound is picked and not changed.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get effectsCopy;

  /// Spoken name of the Copy button.
  ///
  /// In en, this message translates to:
  /// **'Copy {sound} as your own sound'**
  String effectsCopyLabel(String sound);

  /// Title of the save step for a ready-made sound, or one of Your sounds, as it is.
  ///
  /// In en, this message translates to:
  /// **'Copy “{sound}”'**
  String effectsCopyTitle(String sound);

  /// Title of the save step after a change to one of Your sounds.
  ///
  /// In en, this message translates to:
  /// **'Save your changes'**
  String get effectsSaveChangesTitle;

  /// Title of the save step otherwise.
  ///
  /// In en, this message translates to:
  /// **'Save as your own sound'**
  String get effectsSaveNewTitle;

  /// Under “Copy “Nightcore””.
  ///
  /// In en, this message translates to:
  /// **'“{sound}” stays as it is. The copy is yours to change, rename or delete.'**
  String effectsCopyNote(String sound);

  /// In the save step, after a change to a ready-made sound.
  ///
  /// In en, this message translates to:
  /// **'“{sound}” stays as it is. Your changes become a new sound.'**
  String effectsSaveNewNote(String sound);

  /// Last chip of the row “Ready-made”, or of “Your sounds” once there is one. It opens the save step for a new sound.
  ///
  /// In en, this message translates to:
  /// **'Add your own sound'**
  String get effectsAddSound;

  /// Title of the save step opened by “Add your own sound” with nothing set.
  ///
  /// In en, this message translates to:
  /// **'Make your own sound'**
  String get effectsMakeSoundTitle;

  /// Under effectsMakeSoundTitle, until something is set.
  ///
  /// In en, this message translates to:
  /// **'Set a speed, a pitch or an effect below. What you set shows here, ready to save.'**
  String get effectsMakeSoundNote;

  /// Under “In this sound” while nothing is set.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get effectsNothingYet;

  /// In place of effectsNothingYet, in red, after Save was pressed with nothing set.
  ///
  /// In en, this message translates to:
  /// **'Set a speed, a pitch or an effect first.'**
  String get effectsNothingSet;

  /// First choice of “Save your changes”.
  ///
  /// In en, this message translates to:
  /// **'Save into “{sound}”'**
  String effectsSaveInto(String sound);

  /// Under “Save into “Gym””.
  ///
  /// In en, this message translates to:
  /// **'Replaces what “{sound}” had.'**
  String effectsSaveIntoHint(String sound);

  /// Second choice of “Save your changes”, and the title when “Add your own sound” opens it on a changed sound of the user's.
  ///
  /// In en, this message translates to:
  /// **'Save as a new sound'**
  String get effectsSaveAsNew;

  /// Under “Save as a new sound”.
  ///
  /// In en, this message translates to:
  /// **'“{sound}” stays as it was.'**
  String effectsSaveAsNewHint(String sound);

  /// Label of the name field of a sound.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get effectsSoundName;

  /// How long the name is, and how long it may be.
  ///
  /// In en, this message translates to:
  /// **'{count} / {most}'**
  String effectsNameCount(int count, int most);

  /// Under the name field, after Save without a name.
  ///
  /// In en, this message translates to:
  /// **'Type a name first.'**
  String get effectsNameEmpty;

  /// Under the name field while typing.
  ///
  /// In en, this message translates to:
  /// **'You already have a sound called “{sound}”.'**
  String effectsNameTaken(String sound);

  /// Under the name field while typing.
  ///
  /// In en, this message translates to:
  /// **'“{sound}” is a ready-made sound. Pick another name.'**
  String effectsNameReadyMade(String sound);

  /// Under the name field once the name is that long. No error.
  ///
  /// In en, this message translates to:
  /// **'Names can be up to {most} characters.'**
  String effectsNameLongest(int most);

  /// First name of a sound the user set by hand.
  ///
  /// In en, this message translates to:
  /// **'My sound'**
  String get effectsMySound;

  /// First name of a sound made from a ready-made one.
  ///
  /// In en, this message translates to:
  /// **'My {sound}'**
  String effectsMyCopy(String sound);

  /// A first name that is taken gets the next free number.
  ///
  /// In en, this message translates to:
  /// **'{name} {number}'**
  String effectsNumberedName(String name, int number);

  /// In the save step, over what will be saved: the speed, the pitch and each effect.
  ///
  /// In en, this message translates to:
  /// **'In this sound'**
  String get effectsInThisSound;

  /// In “In this sound”, after the name of a switch such as Ping-pong.
  ///
  /// In en, this message translates to:
  /// **'on'**
  String get effectsKnobOn;

  /// As effectsKnobOn.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get effectsKnobOff;

  /// Note in the save step.
  ///
  /// In en, this message translates to:
  /// **'The equalizer isn’t saved. Each output keeps its own.'**
  String get effectsEqualizerNotSaved;

  /// Closes the save step or the name field.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get effectsCancel;

  /// Button in the save step for a ready-made sound.
  ///
  /// In en, this message translates to:
  /// **'Save copy'**
  String get effectsSaveCopy;

  /// Message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Saved “{sound}”'**
  String effectsSoundSaved(String sound);

  /// Message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Saved your changes to “{sound}”'**
  String effectsChangesSaved(String sound);

  /// Message with Undo: another sound was picked over changes that were not saved.
  ///
  /// In en, this message translates to:
  /// **'Changes to “{sound}” cleared'**
  String effectsChangesCleared(String sound);

  /// As effectsChangesCleared, for effects set by hand.
  ///
  /// In en, this message translates to:
  /// **'Your effects cleared'**
  String get effectsOwnCleared;

  /// Button that gives a sound its new name.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get effectsRename;

  /// Icon button in the list of Your sounds.
  ///
  /// In en, this message translates to:
  /// **'Rename “{sound}”'**
  String effectsRenameLabel(String sound);

  /// Icon button in the list of Your sounds.
  ///
  /// In en, this message translates to:
  /// **'Delete “{sound}”'**
  String effectsDeleteLabel(String sound);

  /// Message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Renamed to “{sound}”'**
  String effectsSoundRenamed(String sound);

  /// Message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Deleted “{sound}”'**
  String effectsSoundDeleted(String sound);

  /// In the list of Your sounds, in place of more than 3 names.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 effect} other{{count} effects}}'**
  String effectsCount(int count);

  /// Heading over the ready-made sounds.
  ///
  /// In en, this message translates to:
  /// **'Ready-made'**
  String get effectsReadyMade;

  /// A ready-made sound.
  ///
  /// In en, this message translates to:
  /// **'Slowed + reverb'**
  String get effectsSlowedReverb;

  /// A ready-made sound.
  ///
  /// In en, this message translates to:
  /// **'Sing along'**
  String get effectsSingAlong;

  /// A ready-made sound: sped up and higher.
  ///
  /// In en, this message translates to:
  /// **'Nightcore'**
  String get effectsNightcore;

  /// A ready-made sound: slowed, lower, with a warped tape sound.
  ///
  /// In en, this message translates to:
  /// **'Vaporwave'**
  String get effectsVaporwave;

  /// A ready-made sound: muffled, warm and mono.
  ///
  /// In en, this message translates to:
  /// **'Old radio'**
  String get effectsOldRadio;

  /// A ready-made sound: wide reverb, chorus and echoes.
  ///
  /// In en, this message translates to:
  /// **'Dreamy'**
  String get effectsDreamy;

  /// A ready-made sound: a very long reverb.
  ///
  /// In en, this message translates to:
  /// **'Cathedral'**
  String get effectsCathedral;

  /// In the list of what is on in EQ & FX: the sound's speed, e.g. Speed 0.85×.
  ///
  /// In en, this message translates to:
  /// **'Speed {speed}'**
  String effectsSpeedOn(String speed);

  /// In the list of what is on in EQ & FX: the sound's own pitch, e.g. Pitch +2 st.
  ///
  /// In en, this message translates to:
  /// **'Pitch {pitch}'**
  String effectsPitchOn(String pitch);

  /// EQ & FX, above the Speed and pitch sliders, while the user's own speed (set in the player) plays and the sound sets none.
  ///
  /// In en, this message translates to:
  /// **'Playing at your own speed {speed}. Move a slider to make it part of the sound.'**
  String effectsOwnSpeedPlaying(String speed);

  /// As effectsOwnSpeedPlaying, for the user's own pitch.
  ///
  /// In en, this message translates to:
  /// **'Playing at your own pitch {pitch}. Move a slider to make it part of the sound.'**
  String effectsOwnPitchPlaying(String pitch);

  /// As effectsOwnSpeedPlaying, for both.
  ///
  /// In en, this message translates to:
  /// **'Playing at your own speed {speed} and pitch {pitch}. Move a slider to make it part of the sound.'**
  String effectsOwnSpeedPitchPlaying(String speed, String pitch);

  /// Under the switch Pitch follows speed in EQ & FX while the sound sets no speed, so the switch does nothing.
  ///
  /// In en, this message translates to:
  /// **'Set a speed first.'**
  String get effectsSetSpeedFirst;

  /// No description provided for @effectsReverb.
  ///
  /// In en, this message translates to:
  /// **'Reverb'**
  String get effectsReverb;

  /// No description provided for @effectsDelay.
  ///
  /// In en, this message translates to:
  /// **'Delay'**
  String get effectsDelay;

  /// No description provided for @effectsChorus.
  ///
  /// In en, this message translates to:
  /// **'Chorus'**
  String get effectsChorus;

  /// No description provided for @effectsFlanger.
  ///
  /// In en, this message translates to:
  /// **'Flanger'**
  String get effectsFlanger;

  /// An effect, and a ready-made sound.
  ///
  /// In en, this message translates to:
  /// **'Lo-fi'**
  String get effectsLofi;

  /// No description provided for @effectsLowerVocals.
  ///
  /// In en, this message translates to:
  /// **'Lower the vocals'**
  String get effectsLowerVocals;

  /// No description provided for @effectsStereoWidth.
  ///
  /// In en, this message translates to:
  /// **'Stereo width'**
  String get effectsStereoWidth;

  /// An effect: evens out loud and quiet parts (audio term).
  ///
  /// In en, this message translates to:
  /// **'Compressor'**
  String get effectsCompressor;

  /// An effect: the sound circles around the head (the name listeners use).
  ///
  /// In en, this message translates to:
  /// **'8D'**
  String get effectsEightD;

  /// An effect: keeps only the lows, the highs or a band in between (audio term).
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get effectsFilter;

  /// An effect: a sweeping, swirling sound (audio term).
  ///
  /// In en, this message translates to:
  /// **'Phaser'**
  String get effectsPhaser;

  /// Screen reader: the three buttons in Reverb's tile.
  ///
  /// In en, this message translates to:
  /// **'Kind of room'**
  String get effectsRoomLabel;

  /// No description provided for @effectsSmallRoom.
  ///
  /// In en, this message translates to:
  /// **'Small room'**
  String get effectsSmallRoom;

  /// No description provided for @effectsStage.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get effectsStage;

  /// No description provided for @effectsHall.
  ///
  /// In en, this message translates to:
  /// **'Hall'**
  String get effectsHall;

  /// An effect's amount.
  ///
  /// In en, this message translates to:
  /// **'{amount}%'**
  String effectsPercent(int amount);

  /// Stereo width above the original.
  ///
  /// In en, this message translates to:
  /// **'{amount}% wider'**
  String effectsWider(int amount);

  /// Stereo width below the original.
  ///
  /// In en, this message translates to:
  /// **'{amount}% narrower'**
  String effectsNarrower(int amount);

  /// Stereo width while it changes nothing.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get effectsOriginalWidth;

  /// Screen reader: "Double tap to switch on".
  ///
  /// In en, this message translates to:
  /// **'switch on'**
  String get effectsTileOnHint;

  /// Screen reader: "Double tap to switch off".
  ///
  /// In en, this message translates to:
  /// **'switch off'**
  String get effectsTileOffHint;

  /// Screen reader: a tile's value when its effect's settings differ from the standard, e.g. "50%, own settings" (design §1j part 8).
  ///
  /// In en, this message translates to:
  /// **'{amount}, own settings'**
  String effectsOwnSettings(String amount);

  /// One line below the tiles of EQ & FX while it shows a mono song, whether those two effects are on or off.
  ///
  /// In en, this message translates to:
  /// **'This song is mono. Stereo width won’t change it, and Lower the vocals works only a little.'**
  String get effectsMono;

  /// Last line of the sheet.
  ///
  /// In en, this message translates to:
  /// **'Effects stay on for every song and every output until you switch them off.'**
  String get effectsStay;

  /// Badge in the player while effects are on.
  ///
  /// In en, this message translates to:
  /// **'FX'**
  String get effectsBadge;

  /// Screen reader: the FX badge.
  ///
  /// In en, this message translates to:
  /// **'Effects on: {names}. Open effects'**
  String effectsBadgeLabel(String names);

  /// Heading of an effect's own settings, opened in place in EQ & FX (design §1j part 8); also the screen reader's name of the button on the tile that opens them.
  ///
  /// In en, this message translates to:
  /// **'{effect} settings'**
  String effectsSettingsOf(String effect);

  /// Screen reader: the button on a tile that opens its settings, while they differ from the standard.
  ///
  /// In en, this message translates to:
  /// **'{effect} settings, changed'**
  String effectsSettingsChanged(String effect);

  /// Button in an effect's settings: sets its settings back to the standard. The amount on the tile stays.
  ///
  /// In en, this message translates to:
  /// **'Standard sound'**
  String get effectsStandardSound;

  /// Note at the top of Reverb's settings.
  ///
  /// In en, this message translates to:
  /// **'Small room, Stage and Hall each start from their own settings.'**
  String get effectsReverbSettingsNote;

  /// First line of an effect's settings while the ready-made sound that set them is picked, e.g. "Set by Cathedral.".
  ///
  /// In en, this message translates to:
  /// **'Set by {sound}.'**
  String effectsSetBy(String sound);

  /// Note at the top of Lo-fi's settings.
  ///
  /// In en, this message translates to:
  /// **'The amount on the tile moves all of these together.'**
  String get effectsLofiSettingsNote;

  /// Reverb setting: how long the reverb rings on (audio term).
  ///
  /// In en, this message translates to:
  /// **'Decay'**
  String get effectsDecay;

  /// Under Decay.
  ///
  /// In en, this message translates to:
  /// **'How long the reverb takes to fade, so the space sounds smaller or larger.'**
  String get effectsDecayHint;

  /// Reverb setting: a gap before the reverb starts (audio term).
  ///
  /// In en, this message translates to:
  /// **'Pre-delay'**
  String get effectsPreDelay;

  /// Under Pre-delay.
  ///
  /// In en, this message translates to:
  /// **'Delays the start of the reverb, so the original stays clearer.'**
  String get effectsPreDelayHint;

  /// Reverb setting: where its highs fall away (audio term).
  ///
  /// In en, this message translates to:
  /// **'High cut'**
  String get effectsHighCut;

  /// Reverb setting: the size of the room.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get effectsSize;

  /// Delay setting: the time between echoes.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get effectsTime;

  /// Under Time.
  ///
  /// In en, this message translates to:
  /// **'Time between echoes, in beats, synced to the song’s BPM.'**
  String get effectsTimeHint;

  /// Delay and Flanger setting: how much comes back (audio term).
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get effectsFeedback;

  /// Delay setting, a switch (audio term).
  ///
  /// In en, this message translates to:
  /// **'Ping-pong'**
  String get effectsPingPong;

  /// Under Ping-pong.
  ///
  /// In en, this message translates to:
  /// **'Alternates the echoes between left and right.'**
  String get effectsPingPongHint;

  /// Delay setting: dark to bright.
  ///
  /// In en, this message translates to:
  /// **'Tone'**
  String get effectsTone;

  /// Chorus and Flanger setting: how fast it sweeps (audio term).
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get effectsRate;

  /// Chorus and Flanger setting: how deep it sweeps (audio term).
  ///
  /// In en, this message translates to:
  /// **'Depth'**
  String get effectsDepth;

  /// Lo-fi setting: how much it muffles the highs (audio term).
  ///
  /// In en, this message translates to:
  /// **'Low-pass'**
  String get effectsLowPass;

  /// Lo-fi setting: the tape's wobble (audio term).
  ///
  /// In en, this message translates to:
  /// **'Wow & flutter'**
  String get effectsWowFlutter;

  /// Lo-fi setting: warm distortion (audio term).
  ///
  /// In en, this message translates to:
  /// **'Drive'**
  String get effectsDrive;

  /// Lo-fi setting.
  ///
  /// In en, this message translates to:
  /// **'Vinyl crackle'**
  String get effectsCrackle;

  /// Under Vinyl crackle.
  ///
  /// In en, this message translates to:
  /// **'Adds random clicks and pops.'**
  String get effectsCrackleHint;

  /// Under Low-pass (Lo-fi).
  ///
  /// In en, this message translates to:
  /// **'Cuts higher frequencies, so it sounds darker and more muffled.'**
  String get effectsLowPassHint;

  /// Under Wow & flutter (Lo-fi).
  ///
  /// In en, this message translates to:
  /// **'Wavers the pitch, so notes drift slightly out of tune.'**
  String get effectsWowFlutterHint;

  /// Under Drive (Lo-fi).
  ///
  /// In en, this message translates to:
  /// **'Adds harmonic distortion, so it sounds warmer and grittier.'**
  String get effectsDriveHint;

  /// Under Tape hiss (Lo-fi).
  ///
  /// In en, this message translates to:
  /// **'Adds steady high-frequency noise under the music.'**
  String get effectsHissHint;

  /// Under High cut (Reverb).
  ///
  /// In en, this message translates to:
  /// **'Cuts the reverb’s higher frequencies.'**
  String get effectsHighCutHint;

  /// Under Size (Reverb).
  ///
  /// In en, this message translates to:
  /// **'Sets the size of the room, so the reflections spread further apart.'**
  String get effectsSizeHint;

  /// Under Feedback (Delay).
  ///
  /// In en, this message translates to:
  /// **'Feeds each echo back in, so more repeats follow.'**
  String get effectsFeedbackHint;

  /// Under Tone (Delay).
  ///
  /// In en, this message translates to:
  /// **'Filters the echoes, from darker to brighter.'**
  String get effectsToneHint;

  /// Under Rate (Chorus).
  ///
  /// In en, this message translates to:
  /// **'Speed of the pitch modulation.'**
  String get effectsChorusRateHint;

  /// Under Depth (Chorus).
  ///
  /// In en, this message translates to:
  /// **'Amount of pitch modulation, so the copy detunes further.'**
  String get effectsChorusDepthHint;

  /// Under Rate (Flanger).
  ///
  /// In en, this message translates to:
  /// **'Speed of the sweep.'**
  String get effectsFlangerRateHint;

  /// Under Depth (Flanger).
  ///
  /// In en, this message translates to:
  /// **'Range of the sweep.'**
  String get effectsFlangerDepthHint;

  /// Under Feedback (Flanger).
  ///
  /// In en, this message translates to:
  /// **'Feeds the sweep back in, so it rings more metallic.'**
  String get effectsFlangerFeedbackHint;

  /// Under Cut (Lower the vocals).
  ///
  /// In en, this message translates to:
  /// **'How much the centre is lowered, in dB.'**
  String get effectsCutHint;

  /// Lo-fi setting.
  ///
  /// In en, this message translates to:
  /// **'Tape hiss'**
  String get effectsHiss;

  /// Lower the vocals setting: which part of the sound is lowered.
  ///
  /// In en, this message translates to:
  /// **'Band'**
  String get effectsBand;

  /// Under Band.
  ///
  /// In en, this message translates to:
  /// **'Frequency range cut from the centre. Narrow keeps more instruments; wide removes more voice.'**
  String get effectsBandHint;

  /// A choice of Band.
  ///
  /// In en, this message translates to:
  /// **'Narrow'**
  String get effectsBandNarrow;

  /// A choice of Band.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get effectsBandNormal;

  /// A choice of Band.
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get effectsBandWide;

  /// Lower the vocals setting: how much lower, in dB.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get effectsCut;

  /// Stereo width setting (audio term).
  ///
  /// In en, this message translates to:
  /// **'Mono bass'**
  String get effectsMonoBass;

  /// Under Mono bass.
  ///
  /// In en, this message translates to:
  /// **'Keeps frequencies below this in mono, so the bass stays tight.'**
  String get effectsMonoBassHint;

  /// Compressor setting (audio term).
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get effectsThreshold;

  /// Under Threshold.
  ///
  /// In en, this message translates to:
  /// **'Level above which it turns loud parts down, so a lower threshold evens out more of the song.'**
  String get effectsThresholdHint;

  /// Compressor setting (audio term).
  ///
  /// In en, this message translates to:
  /// **'Ratio'**
  String get effectsRatio;

  /// Under Ratio.
  ///
  /// In en, this message translates to:
  /// **'How strongly loud parts are turned down. At 4:1, 4 dB over the threshold comes out as 1 dB.'**
  String get effectsRatioHint;

  /// The compressor's ratio, e.g. 4:1.
  ///
  /// In en, this message translates to:
  /// **'{value}:1'**
  String effectsRatioValue(String value);

  /// Compressor setting (audio term).
  ///
  /// In en, this message translates to:
  /// **'Attack'**
  String get effectsAttack;

  /// Under Attack.
  ///
  /// In en, this message translates to:
  /// **'How fast it turns a loud sound down, so a slower attack lets drum hits through.'**
  String get effectsAttackHint;

  /// Compressor setting (audio term).
  ///
  /// In en, this message translates to:
  /// **'Release'**
  String get effectsRelease;

  /// Under Release.
  ///
  /// In en, this message translates to:
  /// **'How fast it lets go after a loud sound.'**
  String get effectsReleaseHint;

  /// At the top of the compressor's settings.
  ///
  /// In en, this message translates to:
  /// **'The amount on the tile mixes it with the original. Make-up gain is automatic, so it stays about as loud.'**
  String get effectsCompressorSettingsNote;

  /// Under 8D's Rate.
  ///
  /// In en, this message translates to:
  /// **'Speed of the turn round your head. At 0.1 Hz, one turn takes 10 s.'**
  String get effectsEightDRateHint;

  /// 8D setting, a switch: each turn lasts whole bars of the song.
  ///
  /// In en, this message translates to:
  /// **'Sync to beat'**
  String get effectsEightDSync;

  /// Under Sync to beat.
  ///
  /// In en, this message translates to:
  /// **'Rounds the Rate, so each turn lasts a whole number of bars of the song.'**
  String get effectsEightDSyncHint;

  /// At the top of 8D's settings.
  ///
  /// In en, this message translates to:
  /// **'The amount on the tile sets how far round your head the sound moves. Best with headphones.'**
  String get effectsEightDSettingsNote;

  /// Filter setting.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get effectsFilterType;

  /// Under the filter's Type.
  ///
  /// In en, this message translates to:
  /// **'Low-pass cuts the highs, high-pass cuts the lows, band-pass keeps only the middle.'**
  String get effectsFilterTypeHint;

  /// A choice of the filter's Type (audio term).
  ///
  /// In en, this message translates to:
  /// **'High-pass'**
  String get effectsHighPass;

  /// A choice of the filter's Type (audio term).
  ///
  /// In en, this message translates to:
  /// **'Band-pass'**
  String get effectsBandPass;

  /// Filter setting (audio term).
  ///
  /// In en, this message translates to:
  /// **'Resonance'**
  String get effectsResonance;

  /// Under Resonance.
  ///
  /// In en, this message translates to:
  /// **'Boosts the frequencies at the cutoff, so the filter sounds sharper.'**
  String get effectsResonanceHint;

  /// At the top of the filter's settings.
  ///
  /// In en, this message translates to:
  /// **'The amount on the tile moves the cutoff: more cuts more away.'**
  String get effectsFilterSettingsNote;

  /// The Filter tile's value with High-pass.
  ///
  /// In en, this message translates to:
  /// **'Above {frequency}'**
  String effectsAbove(String frequency);

  /// The Filter tile's value with Band-pass.
  ///
  /// In en, this message translates to:
  /// **'{low}–{high}'**
  String effectsFrequencyRange(String low, String high);

  /// Under the phaser's Rate.
  ///
  /// In en, this message translates to:
  /// **'Speed of the sweep.'**
  String get effectsPhaserRateHint;

  /// Under the phaser's Depth.
  ///
  /// In en, this message translates to:
  /// **'Range of the sweep.'**
  String get effectsPhaserDepthHint;

  /// Under the phaser's Feedback.
  ///
  /// In en, this message translates to:
  /// **'Feeds the sweep back in, so the swirl rings more.'**
  String get effectsPhaserFeedbackHint;

  /// Phaser setting (audio term).
  ///
  /// In en, this message translates to:
  /// **'Stages'**
  String get effectsStages;

  /// Under Stages.
  ///
  /// In en, this message translates to:
  /// **'Number of notches in the sweep, so more stages swirl deeper.'**
  String get effectsStagesHint;

  /// A choice of Delay's Time.
  ///
  /// In en, this message translates to:
  /// **'¼ beat'**
  String get effectsBeatQuarter;

  /// A choice of Delay's Time.
  ///
  /// In en, this message translates to:
  /// **'½ beat'**
  String get effectsBeatHalf;

  /// A choice of Delay's Time.
  ///
  /// In en, this message translates to:
  /// **'¾ beat'**
  String get effectsBeatThreeQuarters;

  /// A choice of Delay's Time.
  ///
  /// In en, this message translates to:
  /// **'1 beat'**
  String get effectsBeatOne;

  /// A time in seconds.
  ///
  /// In en, this message translates to:
  /// **'{value} s'**
  String effectsSeconds(String value);

  /// A time in milliseconds.
  ///
  /// In en, this message translates to:
  /// **'{value} ms'**
  String effectsMilliseconds(String value);

  /// Mono bass's value.
  ///
  /// In en, this message translates to:
  /// **'Below {frequency}'**
  String effectsBelow(String frequency);

  /// A setting at 0: Pre-delay, Vinyl crackle, Tape hiss.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get effectsNone;

  /// Left end of a slider.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get effectsEndDark;

  /// Right end of a slider.
  ///
  /// In en, this message translates to:
  /// **'Bright'**
  String get effectsEndBright;

  /// Left end of Size.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get effectsEndSmall;

  /// Right end of Size.
  ///
  /// In en, this message translates to:
  /// **'Big'**
  String get effectsEndBig;

  /// Left end of Delay's Feedback.
  ///
  /// In en, this message translates to:
  /// **'One echo'**
  String get effectsEndOneEcho;

  /// Right end of Delay's Feedback.
  ///
  /// In en, this message translates to:
  /// **'Many echoes'**
  String get effectsEndManyEchoes;

  /// Left end of Rate.
  ///
  /// In en, this message translates to:
  /// **'Slow'**
  String get effectsEndSlow;

  /// Right end of Rate.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get effectsEndFast;

  /// Left end of Depth.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get effectsEndLight;

  /// Right end of Depth.
  ///
  /// In en, this message translates to:
  /// **'Deep'**
  String get effectsEndDeep;

  /// Left end of Flanger's Feedback.
  ///
  /// In en, this message translates to:
  /// **'Soft'**
  String get effectsEndSoft;

  /// Right end of Flanger's Feedback.
  ///
  /// In en, this message translates to:
  /// **'Metallic'**
  String get effectsEndMetallic;

  /// Left end of Low-pass (no muffling).
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get effectsEndClear;

  /// Right end of Low-pass (the most muffling).
  ///
  /// In en, this message translates to:
  /// **'Dull'**
  String get effectsEndDull;

  /// Left end of Wow & flutter.
  ///
  /// In en, this message translates to:
  /// **'Steady'**
  String get effectsEndSteady;

  /// Right end of Wow & flutter.
  ///
  /// In en, this message translates to:
  /// **'Wobbly'**
  String get effectsEndWobbly;

  /// Left end of Drive.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get effectsEndClean;

  /// Right end of Drive.
  ///
  /// In en, this message translates to:
  /// **'Warm'**
  String get effectsEndWarm;

  /// Right end of Vinyl crackle and Tape hiss.
  ///
  /// In en, this message translates to:
  /// **'A lot'**
  String get effectsEndALot;

  /// Low end of the compressor's Ratio.
  ///
  /// In en, this message translates to:
  /// **'Gentle'**
  String get effectsEndGentle;

  /// High end of the compressor's Ratio.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get effectsEndHard;

  /// Low end of the filter's Resonance.
  ///
  /// In en, this message translates to:
  /// **'Smooth'**
  String get effectsEndSmooth;

  /// High end of the filter's Resonance.
  ///
  /// In en, this message translates to:
  /// **'Ringing'**
  String get effectsEndRinging;

  /// High end of the phaser's Feedback.
  ///
  /// In en, this message translates to:
  /// **'Sharp'**
  String get effectsEndSharp;

  /// Title of the equalizer page (equalizer, headphone correction, loudness levelling).
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get soundTitle;

  /// Top line of the Sound page; the output name is shown in bold.
  ///
  /// In en, this message translates to:
  /// **'Playing on: {output}'**
  String soundPlayingOn(String output);

  /// Name of the phone's own speaker as a sound output.
  ///
  /// In en, this message translates to:
  /// **'Phone speaker'**
  String get soundOutputPhone;

  /// Name of headphones or speakers on the headphone jack or an adapter.
  ///
  /// In en, this message translates to:
  /// **'Wired'**
  String get soundOutputWired;

  /// Name of a USB audio device as a sound output.
  ///
  /// In en, this message translates to:
  /// **'USB'**
  String get soundOutputUsb;

  /// Screen-reader name of the row of output chips.
  ///
  /// In en, this message translates to:
  /// **'Output to edit'**
  String get soundOutputsLabel;

  /// Screen-reader hint on the output chip that plays now.
  ///
  /// In en, this message translates to:
  /// **'Playing now'**
  String get soundChipPlayingNow;

  /// Screen-reader hint on an output chip that does not play now.
  ///
  /// In en, this message translates to:
  /// **'Uses its own settings when connected'**
  String get soundChipNotPlaying;

  /// Screen-reader name of the long-press action on a Bluetooth or other device chip.
  ///
  /// In en, this message translates to:
  /// **'Show options'**
  String get soundChipOptions;

  /// Note under the output chips when the chosen output plays now.
  ///
  /// In en, this message translates to:
  /// **'Changes apply right away.'**
  String get soundNoteApplies;

  /// Note when the chosen output just connected for the first time; the name is bold.
  ///
  /// In en, this message translates to:
  /// **'{output} is new here, so it starts flat. Changes apply right away.'**
  String soundNoteNewDevice(String output);

  /// Note when the chosen output does not play now; the name is bold.
  ///
  /// In en, this message translates to:
  /// **'{output} isn’t connected. It uses its own settings when connected.'**
  String soundNoteNotConnected(String output);

  /// The same note for a Bluetooth device; the name is bold.
  ///
  /// In en, this message translates to:
  /// **'{output} (Bluetooth) isn’t connected. It uses its own settings when connected.'**
  String soundNoteNotConnectedBluetooth(String output);

  /// Screen-reader name of the Simple / Advanced switch.
  ///
  /// In en, this message translates to:
  /// **'Equalizer view'**
  String get soundViewLabel;

  /// Equalizer view with presets, bass and treble.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get soundViewSimple;

  /// Equalizer view with points on the graph and the preamp.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get soundViewAdvanced;

  /// Title of the equalizer on/off card.
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get soundEqualizer;

  /// Equalizer card subtitle when on.
  ///
  /// In en, this message translates to:
  /// **'On · {preset}'**
  String soundEqOn(String preset);

  /// Equalizer card subtitle when on with a headphone correction.
  ///
  /// In en, this message translates to:
  /// **'On · {preset} + AutoEq'**
  String soundEqOnWithAutoEq(String preset);

  /// Equalizer card subtitle when off.
  ///
  /// In en, this message translates to:
  /// **'Off · sound plays unchanged'**
  String get soundEqOff;

  /// Screen-reader name of the preset chips.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get soundPresetsLabel;

  /// Equalizer preset with no change.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get soundPresetFlat;

  /// Equalizer preset.
  ///
  /// In en, this message translates to:
  /// **'Bass boost'**
  String get soundPresetBass;

  /// Equalizer preset.
  ///
  /// In en, this message translates to:
  /// **'Vocal'**
  String get soundPresetVocal;

  /// Equalizer preset.
  ///
  /// In en, this message translates to:
  /// **'Treble boost'**
  String get soundPresetTreble;

  /// Equalizer preset.
  ///
  /// In en, this message translates to:
  /// **'Classical'**
  String get soundPresetClassical;

  /// Equalizer preset.
  ///
  /// In en, this message translates to:
  /// **'Late night'**
  String get soundPresetNight;

  /// Shown once the user changed a preset by hand.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get soundPresetCustom;

  /// Message with Undo. Custom is the name of the equalizer's chip for the user's own settings.
  ///
  /// In en, this message translates to:
  /// **'{preset} replaced your Custom points.'**
  String soundPresetReplacedCustom(String preset);

  /// Small label above the equalizer graph in the Simple view.
  ///
  /// In en, this message translates to:
  /// **'Response'**
  String get soundSourceResponse;

  /// Small label above the graph in the Advanced view.
  ///
  /// In en, this message translates to:
  /// **'Parametric · {count} of {max} points'**
  String soundSourceParametric(int count, int max);

  /// The applied headphone correction: model and who measured it.
  ///
  /// In en, this message translates to:
  /// **'AutoEq · {model} ({source})'**
  String soundAutoEqChip(String model, String source);

  /// Button that removes the headphone correction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get soundAutoEqRemove;

  /// Slider name.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get soundBass;

  /// Slider name.
  ///
  /// In en, this message translates to:
  /// **'Treble'**
  String get soundTreble;

  /// Slider name: the gain before the equalizer.
  ///
  /// In en, this message translates to:
  /// **'Preamp'**
  String get soundPreamp;

  /// Toggle that lets the app set the preamp.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get soundPreampAuto;

  /// A level in decibels, e.g. +2.5 dB.
  ///
  /// In en, this message translates to:
  /// **'{value} dB'**
  String soundDbValue(String value);

  /// Caption under the preamp slider.
  ///
  /// In en, this message translates to:
  /// **'Preamp turns the whole sound down so boosts have room. Auto sets it for you.'**
  String get soundPreampCaption;

  /// Hint in the Advanced view when no point is chosen.
  ///
  /// In en, this message translates to:
  /// **'Tap the graph to add a point (up to {max}). Drag a point to move it. Pinch it to make it wider or narrower.'**
  String soundPointHint(int max);

  /// A point's frequency, gain and width, e.g. 1.8 kHz · +2.5 dB · Q 1.0.
  ///
  /// In en, this message translates to:
  /// **'{frequency} · {gain} · Q {q}'**
  String soundPointSummary(String frequency, String gain, String q);

  /// Screen-reader name of a point on the graph.
  ///
  /// In en, this message translates to:
  /// **'Point {number}: {summary}'**
  String soundPointLabel(int number, String summary);

  /// Screen-reader name of the delete button on the point card.
  ///
  /// In en, this message translates to:
  /// **'Remove point {number}'**
  String soundRemovePoint(int number);

  /// Slider name: how wide a point's change is.
  ///
  /// In en, this message translates to:
  /// **'Width (Q)'**
  String get soundWidth;

  /// Left end of the width slider.
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get soundWidthWide;

  /// Right end of the width slider.
  ///
  /// In en, this message translates to:
  /// **'Narrow'**
  String get soundWidthNarrow;

  /// A frequency under 1000 Hz.
  ///
  /// In en, this message translates to:
  /// **'{value} Hz'**
  String soundHertz(String value);

  /// A frequency from 1000 Hz.
  ///
  /// In en, this message translates to:
  /// **'{value} kHz'**
  String soundKilohertz(String value);

  /// Unit before the frequencies on the graph's axis.
  ///
  /// In en, this message translates to:
  /// **'Hz'**
  String get soundAxisHertz;

  /// Short frequency label on the graph's axis, e.g. 2k.
  ///
  /// In en, this message translates to:
  /// **'{value}k'**
  String soundAxisKilohertz(String value);

  /// Label of the graph's middle line.
  ///
  /// In en, this message translates to:
  /// **'0 dB'**
  String get soundAxisZero;

  /// Label of the red line on the graph above which the sound clips.
  ///
  /// In en, this message translates to:
  /// **'Distorts above here'**
  String get soundDistortsAbove;

  /// Label of the dashed line on the graph showing where the preamp leaves room.
  ///
  /// In en, this message translates to:
  /// **'Headroom'**
  String get soundHeadroom;

  /// Tooltip while dragging a point.
  ///
  /// In en, this message translates to:
  /// **'{frequency} · {gain}'**
  String soundPointTooltip(String frequency, String gain);

  /// Tooltip while pinching a point wider.
  ///
  /// In en, this message translates to:
  /// **'Q {q} · wider'**
  String soundPinchWider(String q);

  /// Tooltip while pinching a point narrower.
  ///
  /// In en, this message translates to:
  /// **'Q {q} · narrower'**
  String soundPinchNarrower(String q);

  /// Tooltip while a point is dragged off the graph.
  ///
  /// In en, this message translates to:
  /// **'Release to remove'**
  String get soundReleaseToRemove;

  /// Snackbar when the graph already has the most points.
  ///
  /// In en, this message translates to:
  /// **'Up to {max} points. Remove one to add another.'**
  String soundMaxPoints(int max);

  /// Snackbar after removing a point (with Undo).
  ///
  /// In en, this message translates to:
  /// **'Point removed'**
  String get soundPointRemoved;

  /// Title of the warning card when the curve goes above full scale.
  ///
  /// In en, this message translates to:
  /// **'Some songs may distort.'**
  String get soundClipTitle;

  /// Warning card text.
  ///
  /// In en, this message translates to:
  /// **'The limiter will catch peaks, or lower the preamp by {amount} dB.'**
  String soundClipBody(String amount);

  /// Button on the distortion warning.
  ///
  /// In en, this message translates to:
  /// **'Lower preamp'**
  String get soundLowerPreamp;

  /// Snackbar after Lower preamp (with Undo).
  ///
  /// In en, this message translates to:
  /// **'Preamp lowered to {value} dB'**
  String soundPreampLowered(String value);

  /// AutoEq row title and sheet title.
  ///
  /// In en, this message translates to:
  /// **'Find your headphones'**
  String get soundFindHeadphones;

  /// AutoEq row subtitle when no correction is applied.
  ///
  /// In en, this message translates to:
  /// **'AutoEq corrects your model’s sound. Works offline.'**
  String get soundFindHeadphonesSubtitle;

  /// AutoEq row subtitle on the Phone speaker output, where the row is greyed out and cannot be tapped.
  ///
  /// In en, this message translates to:
  /// **'Only for headphones, not the phone speaker.'**
  String get soundAutoEqSpeakerNote;

  /// AutoEq row title when a correction is applied.
  ///
  /// In en, this message translates to:
  /// **'Headphone correction'**
  String get soundHeadphoneCorrection;

  /// Snackbar after removing the AutoEq correction (with Undo).
  ///
  /// In en, this message translates to:
  /// **'Headphone correction removed'**
  String get soundCorrectionRemoved;

  /// Snackbar after picking a headphone model (with Undo).
  ///
  /// In en, this message translates to:
  /// **'AutoEq on for {output}: {model}'**
  String soundAutoEqOn(String output, String model);

  /// Switch row title.
  ///
  /// In en, this message translates to:
  /// **'Loudness levelling'**
  String get soundLevelling;

  /// Switch row subtitle.
  ///
  /// In en, this message translates to:
  /// **'Makes quiet and loud songs play at a similar volume'**
  String get soundLevellingSubtitle;

  /// Label above the loudness target choice.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get soundTarget;

  /// Screen-reader name of the loudness target choice.
  ///
  /// In en, this message translates to:
  /// **'Target loudness'**
  String get soundTargetLabel;

  /// Loudness target, about −18 LUFS.
  ///
  /// In en, this message translates to:
  /// **'Quiet'**
  String get soundTargetQuiet;

  /// Loudness target, about −14 LUFS.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get soundTargetNormal;

  /// Loudness target, about −11 LUFS.
  ///
  /// In en, this message translates to:
  /// **'Loud'**
  String get soundTargetLoud;

  /// Caption under the loudness target choice.
  ///
  /// In en, this message translates to:
  /// **'LUFS is the unit for how loud a song sounds on average.'**
  String get soundTargetCaption;

  /// Switch below the loudness target, only while levelling is on.
  ///
  /// In en, this message translates to:
  /// **'Soften loud parts'**
  String get soundSoftening;

  /// Subtitle of that switch.
  ///
  /// In en, this message translates to:
  /// **'Also evens out loud parts within a song'**
  String get soundSofteningSubtitle;

  /// Footer of the Sound page.
  ///
  /// In en, this message translates to:
  /// **'Changes are kept separately for each output.'**
  String get soundFooter;

  /// Menu item that puts an output back to its starting sound.
  ///
  /// In en, this message translates to:
  /// **'Reset this output'**
  String get soundResetOutput;

  /// Snackbar after Reset this output (with Undo).
  ///
  /// In en, this message translates to:
  /// **'{output} is back to its default sound'**
  String soundResetDone(String output);

  /// Under the output chips, when there is a Bluetooth device.
  ///
  /// In en, this message translates to:
  /// **'Press and hold a Bluetooth device to forget it.'**
  String get soundForgetHint;

  /// Menu item for a Bluetooth or other device that does not play now.
  ///
  /// In en, this message translates to:
  /// **'Forget this device'**
  String get soundForgetDevice;

  /// Snackbar after forgetting a device (with Undo).
  ///
  /// In en, this message translates to:
  /// **'Forgot {output} and its sound settings'**
  String soundForgot(String output);

  /// Snackbar when the device started playing before it could be forgotten.
  ///
  /// In en, this message translates to:
  /// **'{output} plays now, so it can’t be forgotten.'**
  String soundForgetRefused(String output);

  /// Snackbar when a device connects for the first time while the Sound page is open.
  ///
  /// In en, this message translates to:
  /// **'{output} connected. It starts flat, with its own settings.'**
  String soundNewDevice(String output);

  /// Snackbar action that opens Copy settings.
  ///
  /// In en, this message translates to:
  /// **'Copy settings'**
  String get soundCopySettings;

  /// Title of the Copy settings sheet.
  ///
  /// In en, this message translates to:
  /// **'Copy settings to {output}'**
  String soundCopyTitle(String output);

  /// Subtitle of the Copy settings sheet.
  ///
  /// In en, this message translates to:
  /// **'Equalizer, headphone correction and loudness levelling. You can change them after.'**
  String get soundCopySubtitle;

  /// Copy settings row summary when that output's equalizer is off.
  ///
  /// In en, this message translates to:
  /// **'Equalizer off'**
  String get soundCopyEqOff;

  /// Copy settings row summary with a headphone correction.
  ///
  /// In en, this message translates to:
  /// **'{preset} + AutoEq'**
  String soundCopyWithAutoEq(String preset);

  /// Copy settings row summary when levelling is on.
  ///
  /// In en, this message translates to:
  /// **'{sound} · Levelling {target}'**
  String soundCopyWithLevelling(String sound, String target);

  /// Snackbar after copying settings (with Undo).
  ///
  /// In en, this message translates to:
  /// **'Copied {from}’s settings to {to}'**
  String soundCopied(String from, String to);

  /// Settings › Sound row that opens the Sound page at loudness levelling.
  ///
  /// In en, this message translates to:
  /// **'Loudness levelling'**
  String get soundSettingsLevelling;

  /// Subtitle of that row.
  ///
  /// In en, this message translates to:
  /// **'Makes quiet and loud songs play at a similar volume'**
  String get soundSettingsLevellingSubtitle;

  /// Settings group heading.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get soundSettingsGroup;

  /// Subtitle of the Find your headphones sheet.
  ///
  /// In en, this message translates to:
  /// **'Corrects your headphones’ sound for {output}. Measurements from the AutoEq project.'**
  String autoEqSubtitle(String output);

  /// Search field hint.
  ///
  /// In en, this message translates to:
  /// **'Headphone model, e.g. HD 600'**
  String get autoEqSearchHint;

  /// Screen-reader name of the search field.
  ///
  /// In en, this message translates to:
  /// **'Search headphone models'**
  String get autoEqSearchLabel;

  /// Heading over the models shown before typing.
  ///
  /// In en, this message translates to:
  /// **'Popular models'**
  String get autoEqPopular;

  /// Heading over the search results.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get autoEqResults;

  /// Under a headphone model: how it is worn, who measured it, and its number of filters.
  ///
  /// In en, this message translates to:
  /// **'{fit} · measured by {source} · {count, plural, =1{1 filter} other{{count} filters}}'**
  String autoEqRowSubtitle(String fit, String source, int count);

  /// How a headphone model is worn.
  ///
  /// In en, this message translates to:
  /// **'Over-ear'**
  String get autoEqFitOverEar;

  /// How a headphone model is worn.
  ///
  /// In en, this message translates to:
  /// **'In-ear'**
  String get autoEqFitInEar;

  /// How a headphone model is worn.
  ///
  /// In en, this message translates to:
  /// **'Earbud'**
  String get autoEqFitEarbud;

  /// Badge on the model that is applied now.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get autoEqApplied;

  /// Shown when the search finds nothing.
  ///
  /// In en, this message translates to:
  /// **'No headphones match “{query}”'**
  String autoEqNoMatch(String query);

  /// Under autoEqNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Check the spelling, or search for the brand.'**
  String get autoEqNoMatchHint;

  /// Shown under the results when there are more than fit.
  ///
  /// In en, this message translates to:
  /// **'Showing the first {count}. Type more to narrow the list.'**
  String autoEqShowingFirst(int count);

  /// Screen-reader text while the model list loads.
  ///
  /// In en, this message translates to:
  /// **'Loading headphone models'**
  String get autoEqLoading;

  /// Shown if the bundled headphone list can't be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the headphone list'**
  String get autoEqLoadFailed;

  /// Credit line at the bottom of the Find your headphones sheet.
  ///
  /// In en, this message translates to:
  /// **'AutoEq by Jaakko Pasanen (MIT licence). Measurements by oratory1990, crinacle and other reviewers.'**
  String get autoEqCredit;

  /// Playlists ⋮ menu item: pick an .m3u or .m3u8 file with Android's file picker.
  ///
  /// In en, this message translates to:
  /// **'Import playlist'**
  String get playlistImportMenu;

  /// Import result sheet title when a playlist was made.
  ///
  /// In en, this message translates to:
  /// **'Imported “{name}”'**
  String playlistImportedTitle(String name);

  /// Under the title: some songs of the file were found. A song listed twice counts twice.
  ///
  /// In en, this message translates to:
  /// **'{found} of {total, plural, =1{1 song} other{{total} songs}} found. {missing, plural, =1{1 song} other{{missing} songs}} not on this phone.'**
  String playlistImportSummaryMissing(int found, int total, int missing);

  /// No description provided for @playlistImportSummaryAllFound.
  ///
  /// In en, this message translates to:
  /// **'{found} of {total, plural, =1{1 song} other{{total} songs}} found. {total, plural, =1{It is} other{All of them are}} on this phone.'**
  String playlistImportSummaryAllFound(int found, int total);

  /// Note when the file's name was taken and the new playlist got a number.
  ///
  /// In en, this message translates to:
  /// **'You already have a playlist called “{baseName}”, so this one is “{name}”.'**
  String playlistImportNameClash(String baseName, String name);

  /// No description provided for @playlistImportRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get playlistImportRename;

  /// No description provided for @playlistImportMissingHeader.
  ///
  /// In en, this message translates to:
  /// **'Not on this phone'**
  String get playlistImportMissingHeader;

  /// Under the list of songs not on this phone, when a playlist was made.
  ///
  /// In en, this message translates to:
  /// **'{missing, plural, =1{It is left out of the playlist. Copy it} other{They are left out of the playlist. Copy them}} into your Music folder, then import the file again.'**
  String playlistImportMissingNoteMade(int missing);

  /// The same when no playlist was made.
  ///
  /// In en, this message translates to:
  /// **'Copy {missing, plural, =1{it} other{them}} into your Music folder, then import the file again.'**
  String playlistImportMissingNoteNothing(int missing);

  /// No description provided for @playlistImportNothingTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing imported'**
  String get playlistImportNothingTitle;

  /// No description provided for @playlistImportNothingSummary.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{The only song in “{name}” is not on this phone.} other{None of the {total} songs in “{name}” are on this phone.}}'**
  String playlistImportNothingSummary(int total, String name);

  /// The picked file has no song lines (damaged, empty or not a playlist) or could not be opened.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read “{fileName}”'**
  String playlistImportUnreadableTitle(String fileName);

  /// No description provided for @playlistImportUnreadableSummary.
  ///
  /// In en, this message translates to:
  /// **'The file may be damaged or empty. No playlist was made.'**
  String get playlistImportUnreadableSummary;

  /// No description provided for @playlistImportDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get playlistImportDone;

  /// No description provided for @playlistImportOpen.
  ///
  /// In en, this message translates to:
  /// **'Open playlist'**
  String get playlistImportOpen;

  /// No description provided for @playlistImportOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get playlistImportOk;

  /// Name of an imported playlist when its file's name is taken already.
  ///
  /// In en, this message translates to:
  /// **'{name} {number}'**
  String playlistImportNumberedName(String name, int number);

  /// Name of an imported playlist whose file name is only “.m3u” or “.m3u8”.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get playlistImportFallbackName;

  /// Message when saving the new playlist failed, with playlistImportTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t import the playlist.'**
  String get playlistImportFailed;

  /// Button on playlistImportFailed: imports the same file again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get playlistImportTryAgain;

  /// Settings group header (design `set-backup`).
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupSettingsGroup;

  /// Settings row to the Backup page.
  ///
  /// In en, this message translates to:
  /// **'Back up playlists and settings'**
  String get backupSettingsRowTitle;

  /// Subtitle of the Backup row.
  ///
  /// In en, this message translates to:
  /// **'To a folder you can see'**
  String get backupSettingsRowSubtitle;

  /// Subtitle of the Backup row after a backup could not be saved.
  ///
  /// In en, this message translates to:
  /// **'Last backup failed. Tap to fix.'**
  String get backupSettingsRowFailed;

  /// Settings row and Backup page row to the Restore page; also that page's title.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get backupRestoreRowTitle;

  /// Title of Settings › Backup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupPageTitle;

  /// Status card title: automatic backup on and a backup exists.
  ///
  /// In en, this message translates to:
  /// **'Your playlists and settings are backed up'**
  String get backupStatusSafeTitle;

  /// Status card title: a backup exists but automatic backup is off.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup is off'**
  String get backupStatusOffTitle;

  /// Status card body.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {when}. Files are in {folder}, where any file manager can see them.'**
  String backupStatusLastBody(String when, String folder);

  /// Status card title: no backup in the folder.
  ///
  /// In en, this message translates to:
  /// **'No backups yet'**
  String get backupStatusNoneTitle;

  /// Status card body: no backup yet, automatic backup on.
  ///
  /// In en, this message translates to:
  /// **'The app makes the first one by itself once you have a playlist, a favourite or a rating.'**
  String get backupStatusNoneAutoBody;

  /// Status card body: no backup and no folder chosen yet.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder on this phone first. Your backups are saved there.'**
  String get backupStatusNoneNoFolderBody;

  /// Status card body: no backup, automatic backup off.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup is off. Make one now to keep your playlists and settings safe.'**
  String get backupStatusNoneOffBody;

  /// Failed card title.
  ///
  /// In en, this message translates to:
  /// **'The last backup failed'**
  String get backupStatusFailedTitle;

  /// Failed card body.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t back up. The app can’t save to {folder}. The folder may have been deleted, or the SD card taken out. Your playlists and settings on this phone are fine.'**
  String backupStatusFailedBody(String folder);

  /// Button in the failed card: pick the backup folder again.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get backupChooseFolder;

  /// Button in the failed card: back up again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get backupTryAgain;

  /// Button that makes a backup at once.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupNow;

  /// The Back up now button while it runs.
  ///
  /// In en, this message translates to:
  /// **'Backing up…'**
  String get backupNowBusy;

  /// Group header.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup'**
  String get backupAutoHeader;

  /// Switch title.
  ///
  /// In en, this message translates to:
  /// **'Back up automatically'**
  String get backupAutoSwitch;

  /// NEW wording, not in the design. Replaces the design's “At night, while the phone charges.”
  ///
  /// In en, this message translates to:
  /// **'Once a day, also while the app is closed. The last {count} backups are kept.'**
  String backupAutoDailySubtitle(int count);

  /// NEW wording, not in the design. Weekly variant.
  ///
  /// In en, this message translates to:
  /// **'Once a week, also while the app is closed. The last {count} backups are kept.'**
  String backupAutoWeeklySubtitle(int count);

  /// Switch subtitle when off.
  ///
  /// In en, this message translates to:
  /// **'Off. Use “Back up now” to make one.'**
  String get backupAutoOffSubtitle;

  /// Under “Back up automatically” when it is on and no folder is chosen.
  ///
  /// In en, this message translates to:
  /// **'Starts when you choose a folder'**
  String get backupAutoNoFolderSubtitle;

  /// Under “Back up automatically” when it is off and no folder is chosen.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get backupAutoOffNoFolderSubtitle;

  /// Row with the Every day / Every week choice.
  ///
  /// In en, this message translates to:
  /// **'How often'**
  String get backupHowOften;

  /// Choice.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get backupEveryDay;

  /// Choice.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get backupEveryWeek;

  /// Under the folder's name.
  ///
  /// In en, this message translates to:
  /// **'Backup folder'**
  String get backupFolderSubtitle;

  /// Under the folder's name when it can't be used.
  ///
  /// In en, this message translates to:
  /// **'Can’t save here'**
  String get backupFolderCantSave;

  /// NEW wording, not in the design. The folder row before a folder is picked.
  ///
  /// In en, this message translates to:
  /// **'No folder chosen yet'**
  String get backupFolderNone;

  /// Button to pick another backup folder.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get backupFolderChange;

  /// NEW wording, not in the design. Button to pick the first backup folder.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get backupFolderChoose;

  /// Group header with counts.
  ///
  /// In en, this message translates to:
  /// **'What a backup holds'**
  String get backupHoldsHeader;

  /// Count row.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get backupHoldsPlaylists;

  /// Count row.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get backupHoldsFavourites;

  /// Count row.
  ///
  /// In en, this message translates to:
  /// **'Ratings'**
  String get backupHoldsRatings;

  /// Count row: the user's fixes of AI tags.
  ///
  /// In en, this message translates to:
  /// **'Tag fixes'**
  String get backupHoldsTagFixes;

  /// Count row: songs with AI results (styles, moods, BPM and so on). The value is backupAnalysisSongs or backupAnalysisNone.
  ///
  /// In en, this message translates to:
  /// **'Song analysis'**
  String get backupHoldsAnalysis;

  /// Value of the Song analysis row; also “0 songs”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String backupAnalysisSongs(int count);

  /// Value of the Song analysis row on the Backup page while no song is analysed.
  ///
  /// In en, this message translates to:
  /// **'None yet'**
  String get backupAnalysisNone;

  /// Under Song analysis in “Restore this backup?”.
  ///
  /// In en, this message translates to:
  /// **'Added to songs that aren’t analysed on this phone yet'**
  String get backupAnalysisAddedNote;

  /// Under Song analysis in “What came back”, when only some songs got theirs.
  ///
  /// In en, this message translates to:
  /// **'The others are already analysed, changed or not on this phone'**
  String get backupAnalysisSomeNote;

  /// Under Song analysis in “What came back”, when no song got one.
  ///
  /// In en, this message translates to:
  /// **'The songs are already analysed, changed or not on this phone'**
  String get backupAnalysisZeroNote;

  /// Count row after Song analysis: songs with chords saved, of either model. The value is backupChordsSongs or backupChordsNone.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get backupHoldsChords;

  /// Value of the Chords row; also “0 songs”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String backupChordsSongs(int count);

  /// Value of the Chords row on the Backup page while no song has chords saved.
  ///
  /// In en, this message translates to:
  /// **'None yet'**
  String get backupChordsNone;

  /// Under Chords in “Restore this backup?”.
  ///
  /// In en, this message translates to:
  /// **'Added to songs that have no chords on this phone yet'**
  String get backupChordsAddedNote;

  /// Under Chords in “What came back”, when only some songs got theirs.
  ///
  /// In en, this message translates to:
  /// **'The others already have chords on this phone, or aren’t on it'**
  String get backupChordsSomeNote;

  /// Under Chords in “What came back”, when no song got any.
  ///
  /// In en, this message translates to:
  /// **'These songs already have chords on this phone, or aren’t on it'**
  String get backupChordsZeroNote;

  /// Row; its value is “All”.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get backupHoldsSettings;

  /// Value of the Settings row.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get backupHoldsAll;

  /// Count row after Settings: the sounds the user saved in “EQ & FX”. The value is backupSoundsCount.
  ///
  /// In en, this message translates to:
  /// **'Your sounds'**
  String get backupHoldsSounds;

  /// Small line under “Your sounds”.
  ///
  /// In en, this message translates to:
  /// **'Your own sounds in EQ & FX'**
  String get backupHoldsSoundsNote;

  /// Value of the Your sounds row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None} =1{1 sound} other{{count} sounds}}'**
  String backupSoundsCount(int count);

  /// Count row after Your sounds: the chord progressions the user made. The value is backupProgressionsCount.
  ///
  /// In en, this message translates to:
  /// **'Your chord progressions'**
  String get backupHoldsProgressions;

  /// Value of the Your chord progressions row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None} =1{1 progression} other{{count} progressions}}'**
  String backupProgressionsCount(int count);

  /// Note under the counts.
  ///
  /// In en, this message translates to:
  /// **'Your music files are not copied. They stay where they are.'**
  String get backupMusicNotCopied;

  /// Title of the backup row for the copy the app saved just before a restore.
  ///
  /// In en, this message translates to:
  /// **'{when} · Before restore'**
  String backupBeforeRestoreTitle(String when);

  /// Group header.
  ///
  /// In en, this message translates to:
  /// **'Recent backups'**
  String get backupRecentHeader;

  /// Before the first backup.
  ///
  /// In en, this message translates to:
  /// **'Backups show here, named like {fileName}.'**
  String backupRecentNone(String fileName);

  /// Subtitle of a backup row.
  ///
  /// In en, this message translates to:
  /// **'{fileName} · {size}'**
  String backupFileDetails(String fileName, String size);

  /// File size, rounded, at least 1.
  ///
  /// In en, this message translates to:
  /// **'{kilobytes} KB'**
  String backupSizeKb(int kilobytes);

  /// File size from 1 MB on, with one decimal (3.9).
  ///
  /// In en, this message translates to:
  /// **'{megabytes} MB'**
  String backupSizeMb(String megabytes);

  /// When a backup was made.
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String backupWhenToday(String time);

  /// When a backup was made.
  ///
  /// In en, this message translates to:
  /// **'Yesterday, {time}'**
  String backupWhenYesterday(String time);

  /// When a backup was made, before yesterday; date like “28 Nov”.
  ///
  /// In en, this message translates to:
  /// **'{date}, {time}'**
  String backupWhenDay(String date, String time);

  /// Inside a sentence (“From today, 09:30 · …”).
  ///
  /// In en, this message translates to:
  /// **'today, {time}'**
  String backupWhenTodayInSentence(String time);

  /// Inside a sentence.
  ///
  /// In en, this message translates to:
  /// **'yesterday, {time}'**
  String backupWhenYesterdayInSentence(String time);

  /// Subtitle of the Restore row on the Backup page.
  ///
  /// In en, this message translates to:
  /// **'Pick a backup and see what it holds first'**
  String get backupOpenRestoreSubtitle;

  /// Snackbar after Back up now.
  ///
  /// In en, this message translates to:
  /// **'Backed up to {folder}/{fileName}'**
  String backupSavedSnack(String folder, String fileName);

  /// Snackbar after Back up now when the app holds nothing of the user's yet (no playlists, favourites, ratings, plays, own sounds, own chord progressions, song analysis or chords), so no file was written.
  ///
  /// In en, this message translates to:
  /// **'Nothing to back up yet. Make a playlist, add a favourite or rate a song first.'**
  String get backupNothingToSaveSnack;

  /// Snackbar after Back up now when the newest backup the app saved already holds everything, so no file was written.
  ///
  /// In en, this message translates to:
  /// **'Nothing changed since the last backup, so no new file was needed.'**
  String get backupUnchangedSnack;

  /// NEW wording, not in the design. Snackbar when Back up now fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t back up. The app can’t save to {folder}.'**
  String backupFailedSnack(String folder);

  /// Message on Restore from backup after a folder is chosen.
  ///
  /// In en, this message translates to:
  /// **'Showing the backups in {folder}'**
  String backupFolderShownSnack(String folder);

  /// Message after another backup folder is chosen.
  ///
  /// In en, this message translates to:
  /// **'New backups go to {folder}. Old ones stay where they are.'**
  String backupFolderChangedSnack(String folder);

  /// Message after the first backup folder is chosen.
  ///
  /// In en, this message translates to:
  /// **'Backups go to {folder}'**
  String backupFolderPickedSnack(String folder);

  /// Restore page intro.
  ///
  /// In en, this message translates to:
  /// **'Pick a backup. You see what it holds before anything changes.'**
  String get backupRestoreIntro;

  /// Header over the backups in the folder.
  ///
  /// In en, this message translates to:
  /// **'In {folder}'**
  String backupRestoreInFolder(String folder);

  /// Opens Android's file picker.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup file…'**
  String get backupChooseFile;

  /// Small line under the dashed Choose a backup file… action.
  ///
  /// In en, this message translates to:
  /// **'From another folder, or a backup from your old phone'**
  String get backupChooseFileSubtitle;

  /// Restore page empty state.
  ///
  /// In en, this message translates to:
  /// **'No backups in {folder}'**
  String backupRestoreNoneTitle(String folder);

  /// Restore page empty state.
  ///
  /// In en, this message translates to:
  /// **'A backup from your old phone may be in another folder, such as Download.'**
  String get backupRestoreNoneBody;

  /// NEW wording, not in the design. Restore page empty state before a folder is picked.
  ///
  /// In en, this message translates to:
  /// **'No backup folder chosen yet'**
  String get backupRestoreNoFolderTitle;

  /// Restore from backup, no folder chosen yet.
  ///
  /// In en, this message translates to:
  /// **'Choose the folder your backups are in, or one backup file.'**
  String get backupRestoreNoFolderBody;

  /// NEW wording, not in the design. Restore page when the folder can't be listed.
  ///
  /// In en, this message translates to:
  /// **'The app can’t open {folder}'**
  String backupRestoreListFailed(String folder);

  /// Button of the same card.
  ///
  /// In en, this message translates to:
  /// **'Change folder'**
  String get backupChangeFolder;

  /// Red card on Restore from backup when the folder can’t be opened.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup file instead.'**
  String get backupRestoreListFailedBody;

  /// Confirm sheet title.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get backupRestoreConfirmTitle;

  /// Under the confirm sheet title.
  ///
  /// In en, this message translates to:
  /// **'{when} · {fileName}'**
  String backupRestoreFileLine(String when, String fileName);

  /// Bold start of the warning, for a backup from before Your sounds.
  ///
  /// In en, this message translates to:
  /// **'This replaces your current playlists, favourites, ratings, tag fixes and settings.'**
  String get backupRestoreWarningStrong;

  /// Bold start of the warning, for a backup that holds “Your sounds” (also when it holds none of them).
  ///
  /// In en, this message translates to:
  /// **'This replaces your current playlists, favourites, ratings, tag fixes, settings and own sounds in EQ & FX.'**
  String get backupRestoreWarningStrongWithSounds;

  /// Bold start of the warning, for a backup that also holds the user's own chord progressions (also when it holds none of them).
  ///
  /// In en, this message translates to:
  /// **'This replaces your current playlists, favourites, ratings, tag fixes, settings, own sounds in EQ & FX and own chord progressions.'**
  String get backupRestoreWarningStrongWithProgressions;

  /// Rest of the warning.
  ///
  /// In en, this message translates to:
  /// **'Your music files are not touched. The app backs up how things are now first, so you can go back.'**
  String get backupRestoreWarningRest;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get backupCancel;

  /// Confirm button.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupRestoreAction;

  /// Confirm button while restoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring…'**
  String get backupRestoring;

  /// Wrong file sheet title.
  ///
  /// In en, this message translates to:
  /// **'This isn’t a backup from this app'**
  String get backupWrongNotBackupTitle;

  /// Wrong file sheet body.
  ///
  /// In en, this message translates to:
  /// **'“{fileName}” has no playlists or settings this app can read.'**
  String backupWrongNotBackupBody(String fileName);

  /// Damaged file sheet title.
  ///
  /// In en, this message translates to:
  /// **'This backup is damaged'**
  String get backupWrongDamagedTitle;

  /// Damaged file sheet body.
  ///
  /// In en, this message translates to:
  /// **'“{fileName}” can’t be opened. It may have been cut short while copying.'**
  String backupWrongDamagedBody(String fileName);

  /// NEW wording, not in the design. The backup's format version is newer than this app.
  ///
  /// In en, this message translates to:
  /// **'This backup is from a newer version of the app'**
  String get backupWrongNewerTitle;

  /// NEW wording, not in the design. Body of that sheet.
  ///
  /// In en, this message translates to:
  /// **'Update the app, then try “{fileName}” again.'**
  String backupWrongNewerBody(String fileName);

  /// Card in the wrong file sheet.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed'**
  String get backupNothingChangedTitle;

  /// Card body.
  ///
  /// In en, this message translates to:
  /// **'Your playlists, favourites, ratings, notes, tag fixes, settings, own sounds in EQ & FX and own chord progressions are as they were.'**
  String get backupNothingChangedBody;

  /// Button: pick another file.
  ///
  /// In en, this message translates to:
  /// **'Choose another'**
  String get backupChooseAnother;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get backupOk;

  /// NEW wording, not in the design. Snackbar when a backup in the folder can't be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open {fileName}. Try again.'**
  String backupOpenFailedSnack(String fileName);

  /// NEW wording, not in the design. Snackbar when saving the restore failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t restore. Nothing was changed.'**
  String get backupRestoreFailedSnack;

  /// Done sheet title.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get backupDoneTitle;

  /// Under the done sheet title; when is “today, 09:30” style.
  ///
  /// In en, this message translates to:
  /// **'From {when} · {fileName}'**
  String backupDoneFrom(String when, String fileName);

  /// Header over the counts.
  ///
  /// In en, this message translates to:
  /// **'What came back'**
  String get backupDoneWhatCameBack;

  /// Note.
  ///
  /// In en, this message translates to:
  /// **'Your music files were not touched.'**
  String get backupDoneMusicNotTouched;

  /// Note under backupDoneMusicNotTouched, when the settings came back: the folders ticked and unticked under Settings › Music folders stay as they are on this phone. Use the words of settingsMusicFolders.
  ///
  /// In en, this message translates to:
  /// **'Your choice of music folders isn’t in a backup. You can check it in Settings › Music folders.'**
  String get backupDoneFoldersNotInBackup;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Undo restore'**
  String get backupUndoRestore;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get backupDone;

  /// Snackbar when Undo restore failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t undo the restore'**
  String get backupUndoFailedSnack;

  /// Snackbar after Undo restore.
  ///
  /// In en, this message translates to:
  /// **'Back to how things were before the restore'**
  String get backupUndoneSnack;

  /// Snackbar after Undo restore, when songs had got their analysis from the backup.
  ///
  /// In en, this message translates to:
  /// **'Back to how things were. The song analysis stays.'**
  String get backupUndoneAnalysisStaysSnack;

  /// Snackbar after Undo restore, when songs had got both their analysis and their chords from the backup.
  ///
  /// In en, this message translates to:
  /// **'Back to how things were. The song analysis and the chords stay.'**
  String get backupUndoneAnalysisAndChordsStaySnack;

  /// Snackbar after Undo restore, when songs had got only their chords from the backup.
  ///
  /// In en, this message translates to:
  /// **'Back to how things were. The chords stay.'**
  String get backupUndoneChordsStaySnack;

  /// NEW wording, not in the design. Done sheet section: songs of the backup that were not found.
  ///
  /// In en, this message translates to:
  /// **'Not on this phone'**
  String get backupMissingHeader;

  /// NEW wording, not in the design. Above the left-out counts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song in the backup isn’t on this phone. What belongs to it was left out:} other{{count} songs in the backup aren’t on this phone. What belongs to them was left out:}}'**
  String backupMissingSummary(int count);

  /// NEW wording, not in the design. Left-out count row.
  ///
  /// In en, this message translates to:
  /// **'Songs in playlists'**
  String get backupMissingPlaylistSongs;

  /// NEW wording, not in the design. Left-out count row: listening history.
  ///
  /// In en, this message translates to:
  /// **'Plays'**
  String get backupMissingPlays;

  /// NEW wording, not in the design. A song that was not found.
  ///
  /// In en, this message translates to:
  /// **'{title} · {artist}'**
  String backupMissingSong(String title, String artist);

  /// NEW wording, not in the design. Shows the rest of the songs that were not found.
  ///
  /// In en, this message translates to:
  /// **'Show all {count}'**
  String backupMissingShowAll(int count);

  /// Design wording (tonal-tageditor.js). Song ⋮ menu item: opens the tag editor for that song.
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get tagEditorMenuItem;

  /// Design wording (tonal-tageditor.js). Small outline pill on an album page: edits the tags of every song of the album.
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get tagEditorEditAlbum;

  /// Design wording (tonal-tageditor.js). Screen-reader label of that pill.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Edit tags for this song} other{Edit tags for all {count} songs}}'**
  String tagEditorEditAlbumLabel(int count);

  /// Design wording (tonal-tageditor.js). Page title, one song.
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get tagEditorTitleOne;

  /// Design wording (tonal-tageditor.js). Page title, several songs.
  ///
  /// In en, this message translates to:
  /// **'Edit {count} songs'**
  String tagEditorTitleMany(int count);

  /// Design wording (tonal-tageditor.js). Top bar button; off until something changed.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get tagEditorSave;

  /// Design wording (tonal-tageditor.js). Head of the page, several songs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String tagEditorSongCount(int count);

  /// Design wording (tonal-tageditor.js). Under the song count when the songs are not one album.
  ///
  /// In en, this message translates to:
  /// **'Picked songs'**
  String get tagEditorPickedSongs;

  /// Design wording (tonal-tageditor.js). Shows the whole list of songs in the head.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} songs'**
  String tagEditorShowAllSongs(int count);

  /// Design wording (tonal-tageditor.js).
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get tagEditorShowFewer;

  /// Design wording (tonal-tageditor.js). Note at the top of the page.
  ///
  /// In en, this message translates to:
  /// **'A backup is kept'**
  String get tagEditorBackupNoteTitle;

  /// Design wording (tonal-tageditor.js). folder is the backup folder's name.
  ///
  /// In en, this message translates to:
  /// **'Before any file changes, the old tags are copied to {folder}. You can also undo right after saving.'**
  String tagEditorBackupNoteBody(String folder);

  /// The note at the top of the page when no backup folder is chosen yet.
  ///
  /// In en, this message translates to:
  /// **'Before any file changes, the old tags are copied to your backup folder. You choose that folder when you save. You can also undo right after saving.'**
  String get tagEditorBackupNoteNoFolder;

  /// Design wording (tonal-tageditor.js). Header over the fields.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagEditorTagsHeader;

  /// Design wording (tonal-tageditor.js). Field label.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get tagEditorFieldTitle;

  /// Design wording (tonal-tageditor.js). Field label.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get tagEditorFieldArtist;

  /// Design wording (tonal-tageditor.js). Field label.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get tagEditorFieldAlbum;

  /// Design wording (tonal-tageditor.js). Field label.
  ///
  /// In en, this message translates to:
  /// **'Album artist'**
  String get tagEditorFieldAlbumArtist;

  /// Design wording (tonal-tageditor.js). Field label.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get tagEditorFieldGenre;

  /// Design wording (tonal-tageditor.js). Field label.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get tagEditorFieldYear;

  /// NEW wording, not in the design. Field label; the owner asked for this field.
  ///
  /// In en, this message translates to:
  /// **'Track number'**
  String get tagEditorFieldTrackNumber;

  /// Design wording (tonal-tageditor.js). Small mark in a field's label after an edit.
  ///
  /// In en, this message translates to:
  /// **'Changed'**
  String get tagEditorChanged;

  /// Design wording (tonal-tageditor.js). Screen-reader label of a field's undo button.
  ///
  /// In en, this message translates to:
  /// **'Undo change to {field}'**
  String tagEditorRevert(String field);

  /// Design wording (tonal-tageditor.js). Under a changed field (one song).
  ///
  /// In en, this message translates to:
  /// **'Was: “{value}”'**
  String tagEditorWas(String value);

  /// Design wording (tonal-tageditor.js). Under a changed field (several songs).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =2{For both songs} other{For all {count} songs}}'**
  String tagEditorForAll(int count);

  /// Design wording (tonal-tageditor.js). Under a field whose value differs between the songs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =2{Different on each song: {values}. Type to set one value for both.} other{Different on each song: {values}. Type to set one value for all {count}.}}'**
  String tagEditorMixed(String values, int count);

  /// Design wording (tonal-tageditor.js). The list of values when there are more than 3.
  ///
  /// In en, this message translates to:
  /// **'{shown} and {count} more'**
  String tagEditorMixedMore(String shown, int count);

  /// Design wording (tonal-tageditor.js). One value in a list of values.
  ///
  /// In en, this message translates to:
  /// **'“{value}”'**
  String tagEditorQuoted(String value);

  /// Design wording (tonal-tageditor.js). A song with no value, in the list of values.
  ///
  /// In en, this message translates to:
  /// **'(empty)'**
  String get tagEditorEmptyValue;

  /// Design wording (tonal-tageditor.js). Under the Title field for several songs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =2{Each song keeps its own title. Type only to give both the same one.} other{Each song keeps its own title. Type only to give all {count} the same one.}}'**
  String tagEditorMixedTitle(int count);

  /// Design wording (tonal-tageditor.js). Hint in a field whose value differs between the songs.
  ///
  /// In en, this message translates to:
  /// **'Keep different values'**
  String get tagEditorKeepDifferent;

  /// Design wording (tonal-tageditor.js). Hint in an empty Year field.
  ///
  /// In en, this message translates to:
  /// **'No year'**
  String get tagEditorNoYear;

  /// NEW wording, not in the design. Hint in an empty Track number field.
  ///
  /// In en, this message translates to:
  /// **'No track number'**
  String get tagEditorNoTrackNumber;

  /// In the Track number box with several songs, which can’t be typed in.
  ///
  /// In en, this message translates to:
  /// **'Each song keeps its own'**
  String get tagEditorTrackKeepsOwn;

  /// Under the Track number box with several songs: the numbers they have.
  ///
  /// In en, this message translates to:
  /// **'Now: {values}.'**
  String tagEditorTrackNow(String values);

  /// Under the Track number box with several songs, when some have no track number.
  ///
  /// In en, this message translates to:
  /// **'Now: {values} ({count} without one).'**
  String tagEditorTrackNowSomeWithout(String values, int count);

  /// Under the Track number box with several songs.
  ///
  /// In en, this message translates to:
  /// **'To change a track number, edit that song alone.'**
  String get tagEditorTrackAlone;

  /// Design wording (tonal-tageditor.js). Hint in an empty field.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get tagEditorEmpty;

  /// Design wording (tonal-tageditor.js). Error under the Year field.
  ///
  /// In en, this message translates to:
  /// **'Type a year with 4 digits, like 2016'**
  String get tagEditorYearError;

  /// NEW wording, not in the design. Error under the Track number field.
  ///
  /// In en, this message translates to:
  /// **'Type a track number, like 3 or 3/12'**
  String get tagEditorTrackNumberError;

  /// Design wording (tonal-tageditor.js). Suggestion under the title, for example (Official Video).
  ///
  /// In en, this message translates to:
  /// **'Remove “{part}” from the title?'**
  String tagEditorRemoveJunk(String part);

  /// Design wording (tonal-tageditor.js). Button of that suggestion.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get tagEditorRemove;

  /// Design wording (tonal-tageditor.js). Suggestion under Artist.
  ///
  /// In en, this message translates to:
  /// **'Looks like {count} artists. Split them so each one gets their own artist page?'**
  String tagEditorSplitArtistsAsk(int count);

  /// Design wording (tonal-tageditor.js). Suggestion under Genre.
  ///
  /// In en, this message translates to:
  /// **'Looks like {count} genres. Split them?'**
  String tagEditorSplitGenresAsk(int count);

  /// Design wording (tonal-tageditor.js). Note under the split-artists suggestion.
  ///
  /// In en, this message translates to:
  /// **'Only a suggestion: some names have a comma, & or / in them, like AC/DC or Earth, Wind & Fire.'**
  String get tagEditorSplitArtistsNote;

  /// Design wording (tonal-tageditor.js). Note under the split-genres suggestion.
  ///
  /// In en, this message translates to:
  /// **'Only a suggestion: some genres have a / or & in them, like R&B or Drum & Bass.'**
  String get tagEditorSplitGenresNote;

  /// Design wording (tonal-tageditor.js). Button of the artist suggestion.
  ///
  /// In en, this message translates to:
  /// **'Split into {count} artists'**
  String tagEditorSplitIntoArtists(int count);

  /// Design wording (tonal-tageditor.js). Button of the genre suggestion.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get tagEditorSplit;

  /// Design wording (tonal-tageditor.js). Several songs with different artists.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song has more than one artist in one name, like “{example}”.} other{{count} songs have more than one artist in one name, like “{example}”.}}'**
  String tagEditorSplitEachArtistsAsk(int count, String example);

  /// Design wording (tonal-tageditor.js). Several songs with different genres.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song has more than one genre in one name, like “{example}”.} other{{count} songs have more than one genre in one name, like “{example}”.}}'**
  String tagEditorSplitEachGenresAsk(int count, String example);

  /// Design wording (tonal-tageditor.js). Button: split each song's own value.
  ///
  /// In en, this message translates to:
  /// **'Split each one'**
  String get tagEditorSplitEach;

  /// Design wording (tonal-tageditor.js). After Split each one.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song will get their artists split.} other{{count} songs will get their artists split.}}'**
  String tagEditorWillSplitArtists(int count);

  /// Design wording (tonal-tageditor.js). After Split each one.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song will get their genres split.} other{{count} songs will get their genres split.}}'**
  String tagEditorWillSplitGenres(int count);

  /// Design wording (tonal-tageditor.js). Turns Split each one off.
  ///
  /// In en, this message translates to:
  /// **'Don’t split'**
  String get tagEditorDontSplit;

  /// Design wording (tonal-tageditor.js). Label of the artist field when it holds several names (chips).
  ///
  /// In en, this message translates to:
  /// **'Artists · {count}'**
  String tagEditorArtistsLabel(int count);

  /// Design wording (tonal-tageditor.js). Label of the genre field when it holds several names (chips).
  ///
  /// In en, this message translates to:
  /// **'Genres · {count}'**
  String tagEditorGenresLabel(int count);

  /// Design wording (tonal-tageditor.js). Under the artist chips.
  ///
  /// In en, this message translates to:
  /// **'Saved as {count} separate artists in the file.'**
  String tagEditorSavedAsArtists(int count);

  /// Design wording (tonal-tageditor.js). Under the genre chips.
  ///
  /// In en, this message translates to:
  /// **'Saved as {count} separate genres in the file.'**
  String tagEditorSavedAsGenres(int count);

  /// Design wording (tonal-tageditor.js). Turns the chips back into one value.
  ///
  /// In en, this message translates to:
  /// **'Join into one name'**
  String get tagEditorJoin;

  /// Design wording (tonal-tageditor.js), except “Wrong?”, the app's real button label (the design says “Wrong tag?”). Note at the end of the page.
  ///
  /// In en, this message translates to:
  /// **'AI tags (style, mood, instruments, language) are not edited here. Tap one in Now playing › Song info and use “Wrong?”.'**
  String get tagEditorAiNote;

  /// Design wording (tonal-tageditor.js). Sheet on Back with unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get tagEditorDiscardTitle;

  /// Design wording (tonal-tageditor.js).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The changes to this song are not saved. The files stay as they are.} other{The changes to {count} songs are not saved. The files stay as they are.}}'**
  String tagEditorDiscardBody(int count);

  /// Design wording (tonal-tageditor.js). Button.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get tagEditorKeepEditing;

  /// Design wording (tonal-tageditor.js). Button.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get tagEditorDiscard;

  /// Design wording (tonal-tageditor.js). Confirm sheet title.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Save changes to this file?} other{Save changes to {count} files?}}'**
  String tagEditorConfirmTitle(int count);

  /// Design wording (tonal-tageditor.js). Confirm sheet subtitle when some songs already have the new values.
  ///
  /// In en, this message translates to:
  /// **'{what} · {count} already match'**
  String tagEditorAlreadyMatch(String what, int count);

  /// Design wording (tonal-tageditor.js). Confirm sheet subtitle when the songs are not one album.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 picked song} other{{count} picked songs}}'**
  String tagEditorPickedSongCount(int count);

  /// Design wording (tonal-tageditor.js). Confirm sheet line label for several songs, for example Album · 12 songs.
  ///
  /// In en, this message translates to:
  /// **'{field} · {songs}'**
  String tagEditorLineLabel(String field, String songs);

  /// Design wording (tonal-tageditor.js). Confirm sheet line.
  ///
  /// In en, this message translates to:
  /// **'Split into {count}: {names}'**
  String tagEditorSplitInto(int count, String names);

  /// Design wording (tonal-tageditor.js). Confirm sheet line.
  ///
  /// In en, this message translates to:
  /// **'Joined back into one name: {name}'**
  String tagEditorJoinedBack(String name);

  /// Design wording (tonal-tageditor.js). Confirm sheet line after Split each one.
  ///
  /// In en, this message translates to:
  /// **'Split into separate artists'**
  String get tagEditorSplitSeparateArtists;

  /// Design wording (tonal-tageditor.js). Confirm sheet line after Split each one.
  ///
  /// In en, this message translates to:
  /// **'Split into separate genres'**
  String get tagEditorSplitSeparateGenres;

  /// Design wording (tonal-tageditor.js). Confirm sheet line: the tag is removed.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get tagEditorRemoved;

  /// Design wording (tonal-tageditor.js). Confirm sheet note title.
  ///
  /// In en, this message translates to:
  /// **'The old tags are backed up first'**
  String get tagEditorBackedUpFirst;

  /// Design wording (tonal-tageditor.js). path is folder/tags-YYYY-MM-DD-HHMM.zip.
  ///
  /// In en, this message translates to:
  /// **'To {path}. Your AI tag fixes don’t change.'**
  String tagEditorBackedUpTo(String path);

  /// Design wording (tonal-tageditor.js). Button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get tagEditorCancel;

  /// Design wording (tonal-tageditor.js). Confirm button for several files.
  ///
  /// In en, this message translates to:
  /// **'Save {count} files'**
  String tagEditorSaveFiles(int count);

  /// Design wording (tonal-tageditor.js). Progress, one file.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get tagEditorSaving;

  /// Design wording (tonal-tageditor.js). Progress, several files.
  ///
  /// In en, this message translates to:
  /// **'Saving {done} of {total} files…'**
  String tagEditorSavingProgress(int done, int total);

  /// Design wording (tonal-tageditor.js). Snackbar with Undo.
  ///
  /// In en, this message translates to:
  /// **'Saved. The old tags are backed up.'**
  String get tagEditorSavedOne;

  /// Design wording (tonal-tageditor.js). Snackbar with Undo.
  ///
  /// In en, this message translates to:
  /// **'Saved {count} files. The old tags are backed up.'**
  String tagEditorSavedMany(int count);

  /// Design wording (tonal-tageditor.js). Snackbar after Undo.
  ///
  /// In en, this message translates to:
  /// **'Undone. The file has its old tags again.'**
  String get tagEditorUndoneOne;

  /// Design wording (tonal-tageditor.js). Snackbar after Undo.
  ///
  /// In en, this message translates to:
  /// **'Undone. {count} files have their old tags again.'**
  String tagEditorUndoneMany(int count);

  /// Message when Undo could not change every file back.
  ///
  /// In en, this message translates to:
  /// **'{left, plural, =1{Undone on {done} of {total} files. The other keeps its new tags.} other{Undone on {done} of {total} files. The others keep their new tags.}}'**
  String tagEditorUndonePartly(int left, int done, int total);

  /// Message when Undo changed no file (for example the backup folder is gone).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Couldn’t undo. The file keeps its new tags.} other{Couldn’t undo. The files keep their new tags.}}'**
  String tagEditorUndoFailed(int count);

  /// Design wording (tonal-tageditor.js). Result sheet when some files couldn't be changed.
  ///
  /// In en, this message translates to:
  /// **'Saved {saved} of {total, plural, =1{1 song} other{{total} songs}}'**
  String tagEditorResultTitle(int saved, int total);

  /// Design wording (tonal-tageditor.js).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 couldn’t be changed, so it was left as it was.} other{{count} couldn’t be changed, so they were left as they were.}}'**
  String tagEditorResultSummary(int count);

  /// Design wording (tonal-tageditor.js). Result sheet when no file could be changed.
  ///
  /// In en, this message translates to:
  /// **'No songs were changed'**
  String get tagEditorNothingChangedTitle;

  /// Design wording (tonal-tageditor.js).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This song couldn’t be changed. It was left as it was.} other{None of the {count} songs could be changed. They were left as they were.}}'**
  String tagEditorNothingChangedBody(int count);

  /// Design wording (tonal-tageditor.js). Header over the list of songs that failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t be changed'**
  String get tagEditorCouldntChangeHeader;

  /// Design wording (tonal-tageditor.js).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The saved song’s old tags are backed up} other{The {count} saved songs’ old tags are backed up}}'**
  String tagEditorResultBackupTitle(int count);

  /// Design wording (tonal-tageditor.js).
  ///
  /// In en, this message translates to:
  /// **'To {path}. Undo puts them back.'**
  String tagEditorResultBackupBody(String path);

  /// Design wording (tonal-tageditor.js). Button.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get tagEditorOk;

  /// NEW wording, not in the design. Sheet on Save when no backup folder is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup folder first'**
  String get tagEditorNoFolderTitle;

  /// Text of the sheet that asks for a backup folder before saving.
  ///
  /// In en, this message translates to:
  /// **'The old tags are copied there before any file changes, so you can put them back.'**
  String get tagEditorNoFolderBody;

  /// NEW wording, not in the design. Sheet on Save when the backup folder can't be written.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t back up the old tags'**
  String get tagEditorFolderFailedTitle;

  /// NEW wording, not in the design.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed. The backup folder can’t be used. Choose another folder, then save again.'**
  String get tagEditorFolderFailedBody;

  /// NEW wording, not in the design. Button: opens the folder picker of Settings › Backup.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get tagEditorChooseFolder;

  /// Design wording (tonal-tageditor.js). Why a file couldn't be changed; type is the file's extension in capitals, like WAV.
  ///
  /// In en, this message translates to:
  /// **'{type} file. The app can’t write tags into this file type.'**
  String tagEditorProblemFileType(String type);

  /// Design wording (tonal-tageditor.js). Why a file couldn't be changed: its storage can't be written.
  ///
  /// In en, this message translates to:
  /// **'On the SD card, which this app may not change.'**
  String get tagEditorProblemStorage;

  /// NEW wording, not in the design. Why a file couldn't be changed.
  ///
  /// In en, this message translates to:
  /// **'This phone runs Android 10 or older. The app can change files from Android 11 on.'**
  String get tagEditorProblemAndroidTooOld;

  /// NEW wording, not in the design. Why a file couldn't be changed.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space on the phone to change this file safely.'**
  String get tagEditorProblemSpace;

  /// NEW wording, not in the design. Why a file couldn't be changed.
  ///
  /// In en, this message translates to:
  /// **'You didn’t allow the app to change this file.'**
  String get tagEditorProblemAccess;

  /// NEW wording, not in the design. Why a file couldn't be changed.
  ///
  /// In en, this message translates to:
  /// **'The file is gone. It may have been moved or deleted.'**
  String get tagEditorProblemNotFound;

  /// NEW wording, not in the design. Why a file couldn't be changed.
  ///
  /// In en, this message translates to:
  /// **'The file’s tags couldn’t be read.'**
  String get tagEditorProblemRead;

  /// NEW wording, not in the design. Why a file couldn't be changed.
  ///
  /// In en, this message translates to:
  /// **'Writing the new tags failed.'**
  String get tagEditorProblemWrite;

  /// NEW wording, not in the design. Why a file couldn't be changed.
  ///
  /// In en, this message translates to:
  /// **'The new tags didn’t read back as expected.'**
  String get tagEditorProblemVerify;

  /// NEW wording, not in the design. Why a song's file couldn't be changed; path is the copy the app saved.
  ///
  /// In en, this message translates to:
  /// **'Writing failed, and the old file couldn’t be put back. The old song is in {path}.'**
  String tagEditorProblemRestore(String path);

  /// NEW wording, not in the design. Why a song's file couldn't be changed, when the copy couldn't be saved in Music either.
  ///
  /// In en, this message translates to:
  /// **'Writing failed, and the old file couldn’t be put back. The app keeps the old song and asks to put it back the next time it opens.'**
  String get tagEditorProblemRestoreKept;

  /// NEW wording, not in the design. Why a song's file couldn't be changed: an earlier save was cut off.
  ///
  /// In en, this message translates to:
  /// **'The app closed while it was saving this song, and the song isn’t put back yet.'**
  String get tagEditorProblemBrokenEarlier;

  /// Design wording (tonal-tageditor.js). The lyrics field's label, and the confirm sheet line's label.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get tagEditorFieldLyrics;

  /// Design wording (tonal-tageditor.js). Group heading above the lyrics field.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get tagEditorLyricsHeader;

  /// Design wording (tonal-tageditor.js). Hint in the empty lyrics field.
  ///
  /// In en, this message translates to:
  /// **'No lyrics. Type or paste them here.'**
  String get tagEditorNoLyrics;

  /// Design wording (tonal-tageditor.js). Hint in the lyrics field when the songs have different lyrics.
  ///
  /// In en, this message translates to:
  /// **'Keep each song’s lyrics'**
  String get tagEditorKeepEachLyrics;

  /// Design wording (tonal-tageditor.js). Help line under the lyrics field.
  ///
  /// In en, this message translates to:
  /// **'Plain text, saved inside the music file.'**
  String get tagEditorLyricsHelp;

  /// NEW wording, not in the design. Help line under the lyrics field when an .lrc file lies next to the song: the lyrics page shows that one.
  ///
  /// In en, this message translates to:
  /// **'Saved inside the music file. Suzu shows this song’s .lrc file instead of this text.'**
  String get tagEditorLyricsFileWins;

  /// NEW wording, not in the design. Help line under the lyrics field when the file also holds lyrics with times: the lyrics page shows those.
  ///
  /// In en, this message translates to:
  /// **'Saved inside the music file. Suzu shows this song’s timed lyrics instead of this text.'**
  String get tagEditorTimedLyricsWin;

  /// Design wording (tonal-tageditor.js). Help line under the lyrics field when the songs have different lyrics.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} songs have lyrics. Type to replace them on all {total}.'**
  String tagEditorLyricsMixed(int count, int total);

  /// Design wording (tonal-tageditor.js). Confirm sheet line: the lyrics are replaced.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{New lyrics, 1 line} other{New lyrics, {count} lines}}'**
  String tagEditorNewLyrics(int count);

  /// Design wording (tonal-tageditor.js). Group heading of the cover choice, and its radio group's name.
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get tagEditorCoverHeader;

  /// Design wording (tonal-tageditor.js). Confirm sheet line's label for the cover.
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get tagEditorFieldCover;

  /// Design wording (tonal-tageditor.js). Cover choice (one song with a cover): keep it.
  ///
  /// In en, this message translates to:
  /// **'Cover in the file'**
  String get tagEditorCoverInFile;

  /// Design wording (tonal-tageditor.js). Under “Cover in the file”.
  ///
  /// In en, this message translates to:
  /// **'The picture saved inside the song'**
  String get tagEditorCoverInFileBody;

  /// Design wording (tonal-tageditor.js). Cover choice (one song without a cover): leave it so.
  ///
  /// In en, this message translates to:
  /// **'No cover in the file'**
  String get tagEditorNoCoverInFile;

  /// Design wording (tonal-tageditor.js). Under “No cover in the file”.
  ///
  /// In en, this message translates to:
  /// **'The app shows a default cover'**
  String get tagEditorNoCoverInFileBody;

  /// Design wording (tonal-tageditor.js). Cover choice (several songs): keep each one's cover.
  ///
  /// In en, this message translates to:
  /// **'Keep each song’s cover'**
  String get tagEditorKeepEachCover;

  /// Design wording (tonal-tageditor.js). Under “Keep each song’s cover”.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} songs have one'**
  String tagEditorCoverCount(int count, int total);

  /// Design wording (tonal-tageditor.js). Cover choice: opens Android's photo picker.
  ///
  /// In en, this message translates to:
  /// **'Choose an image…'**
  String get tagEditorChooseImage;

  /// Design wording (tonal-tageditor.js). Under “Choose an image…” before an image is picked.
  ///
  /// In en, this message translates to:
  /// **'From your photos'**
  String get tagEditorChooseImageBody;

  /// NEW wording, not in the design (the design names its sample image here). Under “Choose an image…” after an image is picked.
  ///
  /// In en, this message translates to:
  /// **'Picked from your photos'**
  String get tagEditorImagePicked;

  /// Design wording (tonal-tageditor.js). Cover choice, shown when a song has a cover.
  ///
  /// In en, this message translates to:
  /// **'Remove the cover'**
  String get tagEditorRemoveCover;

  /// Design wording (tonal-tageditor.js). Under “Remove the cover”.
  ///
  /// In en, this message translates to:
  /// **'The default cover shows instead'**
  String get tagEditorRemoveCoverBody;

  /// Design wording (tonal-tageditor.js, without its “(sample)”). Confirm sheet line: the cover becomes the picked image.
  ///
  /// In en, this message translates to:
  /// **'New image'**
  String get tagEditorNewCover;

  /// Design wording (tonal-tageditor.js). Confirm sheet line: the cover is removed.
  ///
  /// In en, this message translates to:
  /// **'Removed. The default cover shows.'**
  String get tagEditorCoverRemoved;

  /// Design wording (tonal-trim.js). Song ⋮ menu item, next to Edit tags: opens the Trim song page.
  ///
  /// In en, this message translates to:
  /// **'Trim song'**
  String get trimSongMenu;

  /// Design wording (tonal-trim.js). Page title.
  ///
  /// In en, this message translates to:
  /// **'Trim song'**
  String get trimSongTitle;

  /// Design wording (tonal-trim.js). Top bar button; enabled only when a handle moved.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get trimSongSave;

  /// Design wording (tonal-trim.js). Under the song's title; type is the file's extension in capitals.
  ///
  /// In en, this message translates to:
  /// **'{artist} · {length} · {type}'**
  String trimSongFacts(String artist, String length, String type);

  /// Design wording (tonal-trim.js). Under the song's name, above the waveform.
  ///
  /// In en, this message translates to:
  /// **'Drag the two handles to choose the part to keep. Pinch to zoom in.'**
  String get trimSongHint;

  /// Design wording (tonal-trim.js). While the waveform is worked out.
  ///
  /// In en, this message translates to:
  /// **'Reading the song…'**
  String get trimSongReading;

  /// Design wording (tonal-trim.js). Instead of the waveform, when it could not be worked out.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read this song’s sound.'**
  String get trimSongWaveformFailed;

  /// Design wording (tonal-trim.js). Under “Couldn’t read this song’s sound.”
  ///
  /// In en, this message translates to:
  /// **'The file may be damaged. The song still plays as before.'**
  String get trimSongWaveformFailedBody;

  /// Design wording (tonal-trim.js). Button: reads the song again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get trimSongTryAgain;

  /// Design wording (tonal-trim.js). Instead of the waveform; type is the file's extension in capitals.
  ///
  /// In en, this message translates to:
  /// **'Trimming isn’t available for {type} files yet.'**
  String trimSongUnsupported(String type);

  /// Instead of trimSongUnsupported for a type that trimSongUnsupportedBody names.
  ///
  /// In en, this message translates to:
  /// **'This {type} file can’t be trimmed.'**
  String trimSongUnsupportedFile(String type);

  /// Under “Trimming isn’t available for WMA files yet.” Most, as a few files of these types can’t be cut safely (several songs in one OGG file, for example).
  ///
  /// In en, this message translates to:
  /// **'Most MP3, WAV, M4A, FLAC, OGG and Opus songs can be trimmed.'**
  String get trimSongUnsupportedBody;

  /// Design wording (tonal-trim.js). Instead of the waveform on Android 10 and older.
  ///
  /// In en, this message translates to:
  /// **'Trimming songs needs Android 11 or newer.'**
  String get trimSongAndroidTooOld;

  /// Design wording (tonal-trim.js). Under “Trimming songs needs Android 11 or newer.”
  ///
  /// In en, this message translates to:
  /// **'This phone runs Android {version}. The song still plays as before.'**
  String trimSongAndroidTooOldBody(String version);

  /// Design wording (tonal-trim.js). Screen-reader label of the waveform's start handle.
  ///
  /// In en, this message translates to:
  /// **'Start of the part to keep'**
  String get trimSongStartHandle;

  /// Design wording (tonal-trim.js). Screen-reader label of the waveform's end handle.
  ///
  /// In en, this message translates to:
  /// **'End of the part to keep'**
  String get trimSongEndHandle;

  /// Design wording (tonal-trim.js). Screen-reader value of the start handle.
  ///
  /// In en, this message translates to:
  /// **'Start {time}'**
  String trimSongStartValue(String time);

  /// Design wording (tonal-trim.js). Screen-reader value of the end handle.
  ///
  /// In en, this message translates to:
  /// **'End {time}'**
  String trimSongEndValue(String time);

  /// NEW wording, not in the design. Screen-reader only: what a double tap on the waveform does, as a screen reader can't tap a chosen place.
  ///
  /// In en, this message translates to:
  /// **'Play from the middle of the part in view'**
  String get trimSongPlayFromView;

  /// NEW wording, not in the design. Screen-reader action on the waveform, for dragging the middle of the kept part.
  ///
  /// In en, this message translates to:
  /// **'Move the kept part {seconds, plural, =1{1 second} other{{seconds} seconds}} earlier'**
  String trimSongKeptEarlier(num seconds);

  /// NEW wording, not in the design. Screen-reader action on the waveform, for dragging the middle of the kept part.
  ///
  /// In en, this message translates to:
  /// **'Move the kept part {seconds, plural, =1{1 second} other{{seconds} seconds}} later'**
  String trimSongKeptLater(num seconds);

  /// Design wording (tonal-trim.js). Screen-reader label of the button left of the strip.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get trimSongZoomOut;

  /// Design wording (tonal-trim.js). Screen-reader label of the button right of the strip.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get trimSongZoomIn;

  /// Design wording (tonal-trim.js). Screen-reader label of the strip with the whole song.
  ///
  /// In en, this message translates to:
  /// **'Part of the song in view'**
  String get trimSongInView;

  /// Design wording (tonal-trim.js). Two times: the part in view (screen reader) and the part kept (confirm sheet).
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String trimSongRange(String start, String end);

  /// Design wording (tonal-trim.js). Where the kept part begins: label of the time and of its fine-tune buttons.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get trimSongStart;

  /// Design wording (tonal-trim.js). Where the kept part ends: label of the time and of its fine-tune buttons.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get trimSongEnd;

  /// Design wording (tonal-trim.js). Label of the kept part's length.
  ///
  /// In en, this message translates to:
  /// **'New length'**
  String get trimSongNewLength;

  /// Design wording (tonal-trim.js). Under the new length.
  ///
  /// In en, this message translates to:
  /// **'was {length}'**
  String trimSongOldLength(String length);

  /// Design wording (tonal-trim.js). Button: plays the kept part from its start.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get trimSongPlay;

  /// Design wording (tonal-trim.js). Button: plays the seconds just before the end handle.
  ///
  /// In en, this message translates to:
  /// **'Play the last {seconds} s'**
  String trimSongPlayLast(int seconds);

  /// Design wording (tonal-trim.js). A play button while it plays.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get trimSongStop;

  /// Design wording (tonal-trim.js). Under the play buttons.
  ///
  /// In en, this message translates to:
  /// **'Tap inside the kept part to play from there.'**
  String get trimSongTapTip;

  /// Design wording (tonal-trim.js). Heading above the step buttons.
  ///
  /// In en, this message translates to:
  /// **'Fine-tune'**
  String get trimSongFineTune;

  /// Design wording (tonal-trim.js). Button: moves the time this many seconds earlier (the steps are in assets/config/tuning.json).
  ///
  /// In en, this message translates to:
  /// **'−{seconds} s'**
  String trimSongStepBack(num seconds);

  /// Design wording (tonal-trim.js). Button: moves the time this many seconds later.
  ///
  /// In en, this message translates to:
  /// **'+{seconds} s'**
  String trimSongStepForward(num seconds);

  /// Design wording (tonal-trim.js). Screen-reader label of a fine-tune button.
  ///
  /// In en, this message translates to:
  /// **'Move the start {seconds, plural, =1{1 second} other{{seconds} seconds}} earlier'**
  String trimSongStartEarlier(num seconds);

  /// Design wording (tonal-trim.js). Screen-reader label of a fine-tune button.
  ///
  /// In en, this message translates to:
  /// **'Move the start {seconds, plural, =1{1 second} other{{seconds} seconds}} later'**
  String trimSongStartLater(num seconds);

  /// Design wording (tonal-trim.js). Screen-reader label of a fine-tune button.
  ///
  /// In en, this message translates to:
  /// **'Move the end {seconds, plural, =1{1 second} other{{seconds} seconds}} earlier'**
  String trimSongEndEarlier(num seconds);

  /// Design wording (tonal-trim.js). Screen-reader label of a fine-tune button.
  ///
  /// In en, this message translates to:
  /// **'Move the end {seconds, plural, =1{1 second} other{{seconds} seconds}} later'**
  String trimSongEndLater(num seconds);

  /// Design wording (tonal-trim.js). Confirm sheet title.
  ///
  /// In en, this message translates to:
  /// **'Cut “{title}” to {length}?'**
  String trimSongConfirmTitle(String title, String length);

  /// Design wording (tonal-trim.js). No copy is kept.
  ///
  /// In en, this message translates to:
  /// **'The cut parts are removed from the file for good.'**
  String get trimSongConfirmBody;

  /// Design wording (tonal-trim.js). Confirm sheet row: the part that stays.
  ///
  /// In en, this message translates to:
  /// **'Keeps'**
  String get trimSongKeeps;

  /// Design wording (tonal-trim.js). Confirm sheet row: the old and the new length.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get trimSongLength;

  /// Design wording (tonal-trim.js). Confirm sheet, under “Length”.
  ///
  /// In en, this message translates to:
  /// **'{oldLength} → {newLength}'**
  String trimSongLengthChange(String oldLength, String newLength);

  /// Design wording (tonal-trim.js). Confirm sheet button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get trimSongCancel;

  /// Design wording (tonal-trim.js). Confirm sheet button.
  ///
  /// In en, this message translates to:
  /// **'Cut and save'**
  String get trimSongConfirmCut;

  /// Design wording (tonal-trim.js). The “Cut and save” button while the file is cut.
  ///
  /// In en, this message translates to:
  /// **'Trimming…'**
  String get trimSongTrimming;

  /// Design wording (tonal-trim.js). Message after saving.
  ///
  /// In en, this message translates to:
  /// **'Trimmed “{title}” · {oldLength} → {newLength}'**
  String trimSongDone(String title, String oldLength, String newLength);

  /// Design wording (tonal-trim.js). Title of the sheet after a failed cut.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t trim “{title}”.'**
  String trimSongFailed(String title);

  /// Design wording (tonal-trim.js). Failure sheet: cutting or checking failed; the old file stays.
  ///
  /// In en, this message translates to:
  /// **'The file wasn’t changed.'**
  String get trimSongFileUnchanged;

  /// Design wording (tonal-trim.js). Failure sheet.
  ///
  /// In en, this message translates to:
  /// **'Not enough free space on the phone to trim this song safely.'**
  String get trimSongNoSpace;

  /// NEW wording, not in the design. Under “Couldn’t trim …”; path is the copy the app saved.
  ///
  /// In en, this message translates to:
  /// **'Writing failed, and the old file couldn’t be put back. The old song is in {path}.'**
  String trimSongRestoreFailed(String path);

  /// NEW wording, not in the design. Under “Couldn’t trim …”, when the copy couldn't be saved in Music either.
  ///
  /// In en, this message translates to:
  /// **'Writing failed, and the old file couldn’t be put back. The app keeps the old song and asks to put it back the next time it opens.'**
  String get trimSongRestoreKept;

  /// NEW wording, not in the design. Under “Couldn’t trim …”: an earlier save was cut off.
  ///
  /// In en, this message translates to:
  /// **'The app closed while it was saving this song, and the song isn’t put back yet.'**
  String get trimSongBrokenEarlier;

  /// NEW wording, not in the design. Sheet at the app's start, or before the song is trimmed or edited, when the app ended while it wrote the song's file.
  ///
  /// In en, this message translates to:
  /// **'The app closed while it was saving “{title}”'**
  String songRescueTitle(String title);

  /// NEW wording, not in the design. Under “The app closed while it was saving …”.
  ///
  /// In en, this message translates to:
  /// **'The song’s file is cut off. The app still has the whole song as it was before.'**
  String get songRescueBody;

  /// NEW wording, not in the design. Button: writes the old file back.
  ///
  /// In en, this message translates to:
  /// **'Put the song back'**
  String get songRescuePutBack;

  /// NEW wording, not in the design. The button while the old file is written back.
  ///
  /// In en, this message translates to:
  /// **'Putting it back…'**
  String get songRescuePuttingBack;

  /// NEW wording, not in the design. Button: leaves the song as it is; the app asks again at its next start.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get songRescueNotNow;

  /// NEW wording, not in the design. Message after the old file was written back.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is as it was before'**
  String songRescueDone(String title);

  /// NEW wording, not in the design. Instead of songRescueDone, when another file (one the user copied there) was in the song's place; path is where the app saved that file.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is as it was before. The file that was in its place is in {path}.'**
  String songRescueDoneOtherFile(String title, String path);

  /// NEW wording, not in the design. Sheet when the old file couldn't be written back.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t put “{title}” back'**
  String songRescueFailedTitle(String title);

  /// NEW wording, not in the design. Sheet when the old file couldn't be written back but is safe as a copy; the text under it (songRescueCopyAt) names the place.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is saved in another folder'**
  String songRescueSavedTitle(String title);

  /// NEW wording, not in the design. Under “… is saved in another folder”; path is the copy the app saved.
  ///
  /// In en, this message translates to:
  /// **'It couldn’t go back to its old place. The whole song is in {path}.'**
  String songRescueCopyAt(String path);

  /// NEW wording, not in the design. Under “Couldn’t put … back”, when the copy couldn't be saved in Music either.
  ///
  /// In en, this message translates to:
  /// **'The app keeps the old song and asks again the next time it opens.'**
  String get songRescueCopyKept;

  /// NEW wording, not in the design. A paragraph under songRescueCopyAt or songRescueCopyKept, when another file (one the user copied there) was in the song's place; path is where the app saved that file.
  ///
  /// In en, this message translates to:
  /// **'The file that was in its place is in {path}.'**
  String songRescueOtherFileAt(String path);

  /// NEW wording, not in the design. Button: closes the sheet.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get songRescueOk;

  /// Design wording (tonal-trim.js). Failure sheet button.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get trimSongOk;

  /// Settings › What's new: the row and the page title (design set-whatsnew).
  ///
  /// In en, this message translates to:
  /// **'What’s new'**
  String get whatsNewTitle;

  /// Settings › What's new row subtitle: the newest version in whats_new.json. The design added '· new layouts are your choice', left out while there is no other layout.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String whatsNewRowSubtitle(String version);

  /// What's new: the promise card's title (design whatsnew-promise).
  ///
  /// In en, this message translates to:
  /// **'Our promise: no update removes a feature'**
  String get whatsNewPromiseTitle;

  /// What's new: the promise card's text (design whatsnew-promise).
  ///
  /// In en, this message translates to:
  /// **'Big redesigns are always your choice, and your current layout stays until you switch.'**
  String get whatsNewPromiseBody;

  /// What's new: the header above one version's changes.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String whatsNewVersion(String version);

  /// What's new: the note under the list (design credit line).
  ///
  /// In en, this message translates to:
  /// **'Every version is listed here, with what changed.'**
  String get whatsNewFooter;

  /// Settings group label for car and Bluetooth settings.
  ///
  /// In en, this message translates to:
  /// **'Car and Bluetooth'**
  String get settingsGroupCar;

  /// Settings › Car and Bluetooth switch, off by default: when a Bluetooth speaker, headphones or car connects, the music that is loaded starts playing.
  ///
  /// In en, this message translates to:
  /// **'Start playing when Bluetooth connects'**
  String get settingsBluetoothAutoPlay;

  /// Battery helper, battery use Unrestricted: the row that opens the folded button and brand steps.
  ///
  /// In en, this message translates to:
  /// **'Still stops? See the steps'**
  String get batteryStillStopsTitle;

  /// Second line of the 'Still stops?' row.
  ///
  /// In en, this message translates to:
  /// **'Xiaomi and some other phones have their own battery saver'**
  String get batteryStillStopsSubtitle;

  /// Song ⋮ menu item: moves the song's file to Android's trash at once, with Undo.
  ///
  /// In en, this message translates to:
  /// **'Delete from phone'**
  String get deleteFromPhone;

  /// Title of Suzu's own question before one song is deleted (Delete without asking is off and Android does not ask).
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String deleteConfirmTitleOne(String title);

  /// The same question for several songs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete this song?} other{Delete {count} songs?}}'**
  String deleteConfirmTitleMany(int count);

  /// Text of Suzu's own question before a delete. The question only comes on Android 12 or newer (Media management is on), so there is always a trash, and the Undo card follows.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It goes to the phone’s trash. You can undo it.} other{They go to the phone’s trash. You can undo it.}}'**
  String deleteConfirmBody(int count);

  /// Closes the question; nothing is deleted. The other button is selectionDelete.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get deleteConfirmCancel;

  /// Undo card (one-line and timer styles): the bold first word.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleteUndoDeleted;

  /// A deleted song's title in quotes, after 'Deleted' on the Undo card.
  ///
  /// In en, this message translates to:
  /// **'“{title}”'**
  String deleteUndoQuotedTitle(String title);

  /// Undo card when several songs were deleted together.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String deleteUndoSongCount(int count);

  /// Undo card after deleting several songs: the small third line. Android keeps deleted files in its trash for 30 days.
  ///
  /// In en, this message translates to:
  /// **'In the trash for 30 days'**
  String get deleteUndoInTrash;

  /// The strip left in the list where the deleted song's row was.
  ///
  /// In en, this message translates to:
  /// **'Deleted “{title}”'**
  String deleteUndoStrip(String title);

  /// Screen reader label of the Undo button. {what} is the song title or '3 songs'.
  ///
  /// In en, this message translates to:
  /// **'Undo: put back {what}'**
  String deleteUndoButtonLabel(String what);

  /// Screen reader announcement after deleting one song.
  ///
  /// In en, this message translates to:
  /// **'“{title}” moved to the phone’s trash. Undo button available.'**
  String deleteAnnounceOne(String title);

  /// Screen reader announcement after deleting several songs.
  ///
  /// In en, this message translates to:
  /// **'{count} songs moved to the phone’s trash. Undo button available.'**
  String deleteAnnounceMany(int count);

  /// Screen reader announcement after the Undo card is swiped away.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Undo closed. The song stays in the phone’s trash.} other{Undo closed. The songs stay in the phone’s trash.}}'**
  String deleteUndoClosedAnnounce(int count);

  /// Message after Undo brought one song back.
  ///
  /// In en, this message translates to:
  /// **'Restored “{title}”'**
  String deleteRestoredOne(String title);

  /// Message after Undo brought several songs back.
  ///
  /// In en, this message translates to:
  /// **'Restored {count} songs'**
  String deleteRestoredMany(int count);

  /// Message when the phone runs Android 10 or older (no trash there), so nothing was deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleting songs needs Android 11 or newer.'**
  String get deleteNeedsAndroid11;

  /// Selection mode top bar: how many songs are ticked.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectionCount(int count);

  /// Selection mode top bar while no song is ticked.
  ///
  /// In en, this message translates to:
  /// **'Select songs'**
  String get selectionNone;

  /// Selection mode top bar: tooltip of the ✕ button.
  ///
  /// In en, this message translates to:
  /// **'Close selection'**
  String get selectionClose;

  /// Selection mode top bar: ticks every song in the list.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectionSelectAll;

  /// Screen reader label of Select all.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Select all 1 song in this list} other{Select all {count} songs in this list}}'**
  String selectionSelectAllLabel(int count);

  /// Selection mode top bar, when every song is ticked: unticks all and leaves selection mode.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get selectionDeselectAll;

  /// Screen reader label of Deselect all.
  ///
  /// In en, this message translates to:
  /// **'Deselect all songs'**
  String get selectionDeselectAllLabel;

  /// Screen reader name of the selection mode top bar.
  ///
  /// In en, this message translates to:
  /// **'Selected songs'**
  String get selectionTopBarLabel;

  /// Screen reader name of the selection mode action bar.
  ///
  /// In en, this message translates to:
  /// **'Actions for the selected songs'**
  String get selectionActionsLabel;

  /// Selection mode action bar button.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get selectionAddToPlaylist;

  /// Selection mode action bar button: deletes the ticked songs from the phone at once, with Undo.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get selectionDelete;

  /// Selection mode action bar button on a playlist page: takes the ticked songs out of the playlist (the files stay), with Undo. Delete from phone then moves into More.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get selectionRemove;

  /// Selection mode action bar button: opens Play next, Add to end of queue, Edit tags.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get selectionMore;

  /// Add to playlist sheet for several songs: title.
  ///
  /// In en, this message translates to:
  /// **'Add {count} songs to…'**
  String addManyTitle(int count);

  /// Add to playlist sheet for two songs: the subtitle names both.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second}'**
  String addManyNamesTwo(String first, String second);

  /// Add to playlist sheet for three or more songs: the subtitle.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second} and {more} more'**
  String addManyNamesMore(String first, String second, int more);

  /// Add to playlist sheet for several songs: the small line under the dashed New playlist action.
  ///
  /// In en, this message translates to:
  /// **'Name it, then these {count} songs go in first'**
  String addManyNewHint(int count);

  /// Add to playlist sheet for several songs: after a playlist's song count when every picked song is in it.
  ///
  /// In en, this message translates to:
  /// **'All {count} already in'**
  String addManyAllIn(int count);

  /// Add to playlist sheet for several songs: after a playlist's song count when some picked songs are in it.
  ///
  /// In en, this message translates to:
  /// **'{inCount} of {count} already in'**
  String addManySomeIn(int inCount, int count);

  /// Message after adding several songs to a playlist (Undo button next to it).
  ///
  /// In en, this message translates to:
  /// **'Added {count, plural, =1{1 song} other{{count} songs}} to {name}'**
  String addManyAdded(int count, String name);

  /// Message after adding several songs when some were already in the playlist.
  ///
  /// In en, this message translates to:
  /// **'Added {count, plural, =1{1 song} other{{count} songs}} to {name} · {already} already in'**
  String addManyAddedSomeIn(int count, String name, int already);

  /// New playlist sheet opened for several songs: the subtitle.
  ///
  /// In en, this message translates to:
  /// **'The {count} songs you picked go in first.'**
  String addManyNameSubtitle(int count);

  /// Add to playlist sheet: the button while nothing was changed (off).
  ///
  /// In en, this message translates to:
  /// **'Pick a playlist'**
  String get addToPlaylistPick;

  /// Add to playlist sheet: the button when lists were ticked.
  ///
  /// In en, this message translates to:
  /// **'Add to {count, plural, =1{1 playlist} other{{count} playlists}}'**
  String addToPlaylistAddTo(int count);

  /// Add to playlist sheet: the button when lists were unticked.
  ///
  /// In en, this message translates to:
  /// **'Remove from {count, plural, =1{1 playlist} other{{count} playlists}}'**
  String addToPlaylistRemoveFrom(int count);

  /// Add to playlist sheet: the button when lists were ticked and others unticked.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get addToPlaylistSaveChanges;

  /// Message after adding one song, or several songs to several playlists that had some of them already; where is addToPlaylistQuoted, Favourites, addToPlaylistTwo or addToPlaylistCount.
  ///
  /// In en, this message translates to:
  /// **'Added to {where}'**
  String addToPlaylistAdded(String where);

  /// Message after taking one song out; where is as in addToPlaylistAdded.
  ///
  /// In en, this message translates to:
  /// **'Removed from {where}'**
  String addToPlaylistRemoved(String where);

  /// A playlist's name inside a message.
  ///
  /// In en, this message translates to:
  /// **'“{name}”'**
  String addToPlaylistQuoted(String name);

  /// Two lists inside a message: “Road trip” and Favourites.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String addToPlaylistTwo(String first, String second);

  /// Three or more lists inside a message.
  ///
  /// In en, this message translates to:
  /// **'{count} playlists'**
  String addToPlaylistCount(int count);

  /// Snackbar when a song can't be played (broken or unreadable file) and the player moved on to the next song.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t play “{title}”, so it was skipped.'**
  String playerSongFailedSkipped(String title);

  /// Snackbar when a song can't be played and there is no next song, so the player stopped.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t play “{title}”.'**
  String playerSongFailed(String title);

  /// No description provided for @playerSongFailedNoTitleSkipped.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t play a song, so it was skipped.'**
  String get playerSongFailedNoTitleSkipped;

  /// No description provided for @playerSongFailedNoTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t play this song.'**
  String get playerSongFailedNoTitle;

  /// Under "Playing from" in Now playing and the queue, while a file plays that another app (a file manager, a chat app) opened with Suzu.
  ///
  /// In en, this message translates to:
  /// **'Opened file'**
  String get openedFileListName;

  /// Snackbar when a file that another app opened with Suzu is gone or can't be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open “{name}”.'**
  String openedFileFailed(String name);

  /// The same when the file has no known name.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open this file.'**
  String get openedFileFailedNoName;

  /// Song info › Style row when the AI is too unsure to name a style (the row label already says Style).
  ///
  /// In en, this message translates to:
  /// **'Unsure'**
  String get nowPlayingStyleUnsure;

  /// Chip above the lyrics, beside Karaoke and Translation: shows the chords' names above the words.
  ///
  /// In en, this message translates to:
  /// **'With chords'**
  String get lyricsWithChords;

  /// The group in Settings, Now playing's button, and the name of the chords view.
  ///
  /// In en, this message translates to:
  /// **'Chords'**
  String get chordsTitle;

  /// Chords view while the song is analysed with the model Fast.
  ///
  /// In en, this message translates to:
  /// **'Analysing the song with Fast chords…'**
  String get chordsAnalysingFast;

  /// Chords view while the song is analysed with the model Detailed.
  ///
  /// In en, this message translates to:
  /// **'Analysing the song with Detailed chords…'**
  String get chordsAnalysingDetailed;

  /// Chords view, under the progress bar.
  ///
  /// In en, this message translates to:
  /// **'Fast chords take a few seconds, or some minutes for a very long song. They are saved for this song, so you don’t have to do it again. You can keep listening.'**
  String get chordsAnalysingText;

  /// As chordsAnalysingText, while the detailed chords are worked out.
  ///
  /// In en, this message translates to:
  /// **'Detailed chords take about as long as the song. They are saved for this song, so you don’t have to do it again. You can keep listening.'**
  String get chordsAnalysingDetailedText;

  /// No description provided for @chordsPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String chordsPercent(int percent);

  /// No description provided for @chordsPercentAndTime.
  ///
  /// In en, this message translates to:
  /// **'{percent}% · {timeLeft}'**
  String chordsPercentAndTime(int percent, String timeLeft);

  /// Button while a song's chords are worked out: ends the work.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get chordsStop;

  /// Button while a song waits for its detailed chords, or after they failed. Fast is the name of the other model.
  ///
  /// In en, this message translates to:
  /// **'Use Fast for this song'**
  String get chordsUseFast;

  /// Chords view when another song starts while it is open.
  ///
  /// In en, this message translates to:
  /// **'This song isn’t analysed yet'**
  String get chordsNotAnalysed;

  /// Chords view: the button that starts the analysis.
  ///
  /// In en, this message translates to:
  /// **'Analyse song'**
  String get chordsAnalyse;

  /// Chords view after an analysis without any chord. Never 'found': it sounds like a search.
  ///
  /// In en, this message translates to:
  /// **'No chords detected'**
  String get chordsNone;

  /// Chords view, under 'No chords detected'.
  ///
  /// In en, this message translates to:
  /// **'This can happen with speech, drums or noise.'**
  String get chordsNoneText;

  /// Chords view after a failed analysis, above the button 'Try again'.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t analyse this song'**
  String get chordsFailed;

  /// The line under the chords.
  ///
  /// In en, this message translates to:
  /// **'Detected by AI. Some chords can be wrong.'**
  String get chordsAiNote;

  /// The line under the chords while the song has only the fast ones, before the button 'Get detailed ones'.
  ///
  /// In en, this message translates to:
  /// **'Detected by AI, can be wrong.'**
  String get chordsAiNoteShort;

  /// Button in the line under the chords: works out the detailed chords of this song.
  ///
  /// In en, this message translates to:
  /// **'Get detailed ones'**
  String get chordsGetDetailed;

  /// The line under the chords, before the button 'Try again'. The fast chords stay.
  ///
  /// In en, this message translates to:
  /// **'The detailed chords didn’t work.'**
  String get chordsDetailedFailed;

  /// The line under the chords.
  ///
  /// In en, this message translates to:
  /// **'Detailed chords are waiting for another song…'**
  String get chordsDetailedWaiting;

  /// The line under the chords, beside Stop.
  ///
  /// In en, this message translates to:
  /// **'Detailed chords… {progress}'**
  String chordsDetailedWorking(String progress);

  /// The line under the chords, beside Stop.
  ///
  /// In en, this message translates to:
  /// **'Fast chords… {progress}'**
  String chordsFastWorking(String progress);

  /// Message when the detailed chords are done while the fast ones are on screen.
  ///
  /// In en, this message translates to:
  /// **'Detailed chords are ready'**
  String get chordsDetailedReady;

  /// Button in the message 'Detailed chords are ready' while Fast is picked: shows the detailed chords.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get chordsShowDetailed;

  /// The smaller of the two models that work out chords.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get chordsModelFast;

  /// Under Fast, in Settings and in the sheet 'Chords of this song'.
  ///
  /// In en, this message translates to:
  /// **'Uses a smaller model, ChordMini BTC. Basic chords (M, m, 7, sus, aug, dim).'**
  String get chordsModelFastText;

  /// The larger of the two models that work out chords.
  ///
  /// In en, this message translates to:
  /// **'Detailed'**
  String get chordsModelDetailed;

  /// Under Detailed, in Settings and in the sheet 'Chords of this song'.
  ///
  /// In en, this message translates to:
  /// **'Uses a larger model, Tsumugi Chords. Knows more chord types, such as C/E, add and alt. Takes a few minutes for each song.'**
  String get chordsModelDetailedText;

  /// Screen reader: the chip that says which chords are on screen.
  ///
  /// In en, this message translates to:
  /// **'{model} chords. Change for this song'**
  String chordsModelChip(String model);

  /// The sheet that picks Fast or Detailed for one song.
  ///
  /// In en, this message translates to:
  /// **'Chords of this song'**
  String get chordsOfThisSong;

  /// The chords that repeat in a song: the title of their sheet, which the line under the seek bar opens, and the label of their card in Song info.
  ///
  /// In en, this message translates to:
  /// **'Chord progression'**
  String get chordProgression;

  /// Usual names of well-known chord progressions; the ids are in assets/config/chord_progressions.json.
  ///
  /// In en, this message translates to:
  /// **'{id, select, axis{Axis progression} fifties{50s progression} komuro{Komuro progression} turnaround{Turnaround} circleOfFifths{Circle of fifths} twoFiveOne{Two-five-one} threeChords{Three-chord trick} royalRoad{Royal road} justTheTwoOfUs{Just the Two of Us progression} andalusian{Andalusian cadence} canon{Pachelbel’s Canon} mixolydian{Mixolydian vamp} twelveBarBlues{12-bar blues} hopscotch{Hopscotch progression} marioCadence{Mario cadence} junjo{Junjo progression} ragtime{Ragtime progression} backdoor{Backdoor progression} dameronTurnaround{Tadd Dameron turnaround} coltraneChanges{Coltrane changes} minorTwoFiveOne{Minor two-five-one} aeolianShuttle{Aeolian shuttle} lament{Lament} extendedPlagal{Extended plagal progression} minorBlues{Minor blues} eightBarBlues{8-bar blues} sixteenBarBlues{16-bar blues} cityPopDescent{City pop descent} stepwiseDescent{Stepwise descent} plagalSigh{Plagal sigh} creep{Creep progression} lydianCadence{Lydian cadence} chromaticDescent{Chromatic descent} risingSun{Rising Sun progression} folia{La Folia} romanesca{Romanesca} passamezzoAntico{Passamezzo antico} neapolitanCadence{Neapolitan cadence} tritoneTwoFiveOne{Tritone substitution} tritoneTurnaround{Tritone turnaround} aTrain{A Train progression} minorTurnaround{Minor turnaround} other{}}'**
  String chordProgressionName(String id);

  /// Under the chords, between the song's times, in Filter songs and in smart playlist rules.
  ///
  /// In en, this message translates to:
  /// **'{numbers} · {name}'**
  String chordProgressionLine(String numbers, String name);

  /// Screen reader: the progression's numbers, and its name when it has one.
  ///
  /// In en, this message translates to:
  /// **'Chord progression: {numbers}'**
  String chordProgressionSpoken(String numbers);

  /// Sheet 'Chord progression' and its card in Song info: above two progressions.
  ///
  /// In en, this message translates to:
  /// **'Two loops repeat in this song.'**
  String get chordProgressionTwo;

  /// The same place, for a song with both Fast and Detailed chords: under the name of a progression that only one of the two has. {model}: chordsModelFast or chordsModelDetailed.
  ///
  /// In en, this message translates to:
  /// **'Detected with {model} chords only'**
  String chordProgressionDetectedWith(String model);

  /// The same place: on the progression that the song plays at this moment.
  ///
  /// In en, this message translates to:
  /// **'Playing now'**
  String get chordProgressionPlaying;

  /// The same place: under a line of the whole song with a mark for each place where the progression plays. A tap on a mark plays the song from there.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 place · tap it to play} other{{count} places · tap one to play}}'**
  String progressionPlaces(int count);

  /// As progressionPlaces, for a song that is not the one playing: the tap starts this song.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 place · tap it to play this song} other{{count} places · tap one to play this song}}'**
  String progressionPlacesOfSong(int count);

  /// Screen reader: the line with the marks. Each mark in it is a button (progressionPlayFrom).
  ///
  /// In en, this message translates to:
  /// **'Where it plays in the song, {count, plural, =1{1 place} other{{count} places}}'**
  String progressionPlacesSpoken(int count);

  /// In place of progressionPlaces while the song plays one of the places. {time}: where that place starts in the song.
  ///
  /// In en, this message translates to:
  /// **'Playing from {time}'**
  String progressionPlayingFrom(String time);

  /// Screen reader: a mark on the line.
  ///
  /// In en, this message translates to:
  /// **'Play from {time}'**
  String progressionPlayFrom(String time);

  /// Screen reader: a mark on the line, for a song that is not the one playing.
  ///
  /// In en, this message translates to:
  /// **'Play this song from {time}'**
  String progressionPlaySongFrom(String time);

  /// Message after a tap on a mark of a song that was not the one playing.
  ///
  /// In en, this message translates to:
  /// **'Playing ‘{title}’ from {time}'**
  String progressionPlayingSong(String title, String time);

  /// The same place: under the numbers of a progression that has no usual name.
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get chordProgressionNoName;

  /// The same place: a small label beside the name of a chord progression that the user made.
  ///
  /// In en, this message translates to:
  /// **'Yours'**
  String get progressionYours;

  /// Link at the end of the sheet 'Chord progression'. It opens the page with every chord progression that Suzu knows and the user's own.
  ///
  /// In en, this message translates to:
  /// **'All chord progressions'**
  String get progressionAll;

  /// The same place: under the progressions. {key} is the key that the numbers count from, moved with Pitch and the capo.
  ///
  /// In en, this message translates to:
  /// **'Each number is a step of the {key} scale, so 1 is {note}.'**
  String chordProgressionText(String key, String note);

  /// A progression whose numbers count from another key than the one shown for the song, because its chords fit that key better: under the seek bar, in the sheet 'Chord progression' and in Song info. {progression}: '1-6-2-5 · Turnaround', only the numbers, or only the name. {key} follows Pitch and the capo.
  ///
  /// In en, this message translates to:
  /// **'{progression} (in {key})'**
  String chordProgressionInKey(String progression, String key);

  /// The same sheet and card, after chordProgressionText ('this key' is the one that sentence names). {key}: the key shown for the song.
  ///
  /// In en, this message translates to:
  /// **'The chords fit this key better than the song’s own key, {key}.'**
  String chordProgressionOtherKey(String key);

  /// The same place: no chord progression covers enough of the song. Never 'found': it sounds like a search.
  ///
  /// In en, this message translates to:
  /// **'No repeating chords detected in this song.'**
  String get chordProgressionNone;

  /// Song info, card 'Chord progression', for a song without chords. The button chordProgressionOpenChords is under it.
  ///
  /// In en, this message translates to:
  /// **'The chords of this song aren’t analysed yet. Its chord progression shows once they are.'**
  String get chordProgressionNotAnalysed;

  /// Closes Song info and shows the chords on Now playing. It starts no analysis.
  ///
  /// In en, this message translates to:
  /// **'Open Chords'**
  String get chordProgressionOpenChords;

  /// Filter songs in the Library, above the progressions, and the smart playlist rule 'Chord progression' (in progressionRuleHint): only songs whose chords were worked out can match.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Only your 1 song with chords can match.} other{Only your {count} songs with chords can match.}}'**
  String progressionSongsWithChords(int count);

  /// The same in Filter songs of a playlist.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Only the 1 song here with chords can match.} other{Only the {count} songs here with chords can match.}}'**
  String progressionSongsWithChordsHere(int count);

  /// Filter songs in the Library, in place of the progressions.
  ///
  /// In en, this message translates to:
  /// **'No songs have chords yet. Play a song and open Chords on Now playing. Once its chords are ready, its progressions show here.'**
  String get progressionNoChords;

  /// The same in Filter songs of a playlist.
  ///
  /// In en, this message translates to:
  /// **'No songs in this playlist have chords yet. Play a song and open Chords on Now playing. Once its chords are ready, its progressions show here.'**
  String get progressionNoChordsHere;

  /// Sheet 'Add a rule': under 'Chord progression'. An example, then how many songs the rule can match.
  ///
  /// In en, this message translates to:
  /// **'Like 1-5-6-4 · Axis progression. {count, plural, =1{Only your 1 song with chords} other{Only your {count} songs with chords}}'**
  String progressionRuleSub(int count);

  /// Under 'Chord progression' in the sheet 'Add a rule', where it is greyed, and in the rule's own sheet in place of the progressions.
  ///
  /// In en, this message translates to:
  /// **'No songs have chords yet. Play a song and open Chords on Now playing. Once its chords are ready, you can use this rule.'**
  String get progressionNoChordsRule;

  /// The smart playlist rule 'Chord progression', under its title.
  ///
  /// In en, this message translates to:
  /// **'{songs} Each number is a step of the scale.'**
  String progressionRuleHint(String songs);

  /// Screen reader and tooltip: the info button beside the title of that rule. It opens the page with every chord progression.
  ///
  /// In en, this message translates to:
  /// **'About chord progressions'**
  String get progressionsAbout;

  /// The same rule: in the line under a progression that shows only its numbers, because it has no usual name: 'Common loop · 7 songs'.
  ///
  /// In en, this message translates to:
  /// **'Common loop'**
  String get progressionCommonLoop;

  /// The same rule: button under the progressions. It opens the page 'New progression'.
  ///
  /// In en, this message translates to:
  /// **'Add your own progression'**
  String get progressionAddOwn;

  /// Screen reader and tooltip: the pencil beside a chord progression that the user made.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String progressionEditOwn(String name);

  /// Filter songs: link under the progressions. It opens the page with every chord progression, where the user's own are added and edited.
  ///
  /// In en, this message translates to:
  /// **'Add or edit your own progressions'**
  String get progressionEditOwnAll;

  /// In place of the progressions: there are songs with chords, but none repeats a progression that has a name.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{No well-known progression in the 1 song with chords.} other{No well-known progression in the {count} songs with chords.}}'**
  String progressionNoneNamed(int count);

  /// While the app still works out the chord progressions of some songs with chords (after an update of the app, a restored backup or new chords): in Filter songs, in the rule 'Chord progression', and in place of the songs of a list or smart playlist that no song matches so far.
  ///
  /// In en, this message translates to:
  /// **'Suzu is still working out the chord progressions of your songs, so more songs may match in a moment.'**
  String get progressionWorkingOut;

  /// In place of progressionWorkingOut, when that went wrong.
  ///
  /// In en, this message translates to:
  /// **'Suzu couldn’t work out the chord progressions of {count, plural, =1{1 song} other{{count} songs}}, so songs may be missing here. It tries again the next time you open the app.'**
  String progressionFailed(int count);

  /// In place of the songs of a smart playlist whose rule 'Chord progression is' only names progressions of another version of the app, so that no song can match.
  ///
  /// In en, this message translates to:
  /// **'This version of Suzu doesn’t know the chord progression in the rules. Update Suzu, or pick another one.'**
  String get progressionUnknownRule;

  /// In place of the songs of a smart playlist whose rule 'Chord progression' ('is' or 'is not') only names the user's own progressions that they deleted since.
  ///
  /// In en, this message translates to:
  /// **'Each chord progression in the rule was deleted, so no songs match. Pick another one.'**
  String get progressionDeletedRule;

  /// In place of the songs of a list, when Filter songs asks only for the user's own chord progressions that they deleted since.
  ///
  /// In en, this message translates to:
  /// **'Each chord progression you picked was deleted, so no songs match.'**
  String get progressionDeletedFilter;

  /// In place of the name of one of the user's own chord progressions that they deleted, while a rule or filter still has it.
  ///
  /// In en, this message translates to:
  /// **'Deleted progression'**
  String get progressionDeleted;

  /// After the numbers, in place of a name, for one of two common loops whose numbers are the same: '1-3-6-4 · major 3'. The chord on step 3 is a major chord.
  ///
  /// In en, this message translates to:
  /// **'major {step}'**
  String progressionMajorStep(String step);

  /// The other one: '1-3-6-4 · minor 3'.
  ///
  /// In en, this message translates to:
  /// **'minor {step}'**
  String progressionMinorStep(String step);

  /// A chord progression picked in a smart playlist by another version of the app, which this one does not know.
  ///
  /// In en, this message translates to:
  /// **'Unknown progression'**
  String get progressionUnknown;

  /// Sheet 'Chords of this song': under the model that is at work.
  ///
  /// In en, this message translates to:
  /// **'Working on this song… {progress}'**
  String chordsWorkingOnSong(String progress);

  /// Sheet 'Chords of this song': under the model that waits.
  ///
  /// In en, this message translates to:
  /// **'Waiting for another song…'**
  String get chordsWaitingForSong;

  /// Sheet 'Chords of this song': under the model that failed.
  ///
  /// In en, this message translates to:
  /// **'Didn’t work. Tap to try again.'**
  String get chordsModelFailed;

  /// Sheet 'Chords of this song': the row that opens Settings › Chords.
  ///
  /// In en, this message translates to:
  /// **'For every song'**
  String get chordsForEverySong;

  /// Settings › Chords: the row with the switch Fast | Detailed.
  ///
  /// In en, this message translates to:
  /// **'Chord detail'**
  String get chordsDetail;

  /// Settings › AI features: the row, and the title of its sheet.
  ///
  /// In en, this message translates to:
  /// **'Analyse chords for all songs'**
  String get allChordsTitle;

  /// Under the row while nothing runs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song without chords} other{{count} songs without chords}}'**
  String allChordsWithout(int count);

  /// No description provided for @allChordsNoSongs.
  ///
  /// In en, this message translates to:
  /// **'There are no songs in your library yet'**
  String get allChordsNoSongs;

  /// The row while it runs.
  ///
  /// In en, this message translates to:
  /// **'Analysing chords for all songs'**
  String get allChordsRunning;

  /// Under the row while it runs.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{done} of 1 song} other{{done} of {total} songs}}'**
  String allChordsProgress(int done, int total);

  /// After allChordsProgress and the kind of chords.
  ///
  /// In en, this message translates to:
  /// **'about {time} left'**
  String allChordsTimeLeft(String time);

  /// No description provided for @allChordsTimeLeftUnderAMinute.
  ///
  /// In en, this message translates to:
  /// **'less than a minute left'**
  String get allChordsTimeLeftUnderAMinute;

  /// Second line under the row while the song analysis goes first.
  ///
  /// In en, this message translates to:
  /// **'Goes on after the song analysis'**
  String get allChordsAfterAnalysis;

  /// No description provided for @allChordsStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get allChordsStop;

  /// No description provided for @allChordsStopped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Stopped. No songs got chords.} =1{Stopped. 1 song got chords.} other{Stopped. {count} songs got chords.}}'**
  String allChordsStopped(int count);

  /// Message after the last song.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Chords ready for 1 song} other{Chords ready for {count} songs}}'**
  String allChordsReady(int count);

  /// Under the row when no song is left.
  ///
  /// In en, this message translates to:
  /// **'Every song has chords.'**
  String get allChordsEverySong;

  /// Under the row when only long songs are left.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every song has chords, except 1 song over {length}.} other{Every song has chords, except {count} songs over {length}.}}'**
  String allChordsEverySongExcept(int count, String length);

  /// Second line under the row, after allChordsEverySong.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song could not be analysed.} other{{count} songs could not be analysed.}}'**
  String allChordsFailed(int count);

  /// Under the sheet’s title.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song doesn’t have {model} chords yet.} other{{count} songs don’t have {model} chords yet.}}'**
  String allChordsMissing(int count, String model);

  /// After allChordsMissing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song already does.} other{{count} songs already do.}}'**
  String allChordsHaveThem(int count);

  /// Under the sheet’s title; the button is off.
  ///
  /// In en, this message translates to:
  /// **'There is no song left to analyse with {model}.'**
  String allChordsNoneMissing(String model);

  /// No description provided for @allChordsFastText.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =1{Basic chords, such as minor, seventh and sus4. About 1 second a song.} other{Basic chords, such as minor, seventh and sus4. About {seconds} seconds a song.}}'**
  String allChordsFastText(int seconds);

  /// No description provided for @allChordsDetailedText.
  ///
  /// In en, this message translates to:
  /// **'More chord types, such as C/E and add9. About as long as each song.'**
  String get allChordsDetailedText;

  /// Last line of the choice Fast or Detailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song: about {time}} other{All {count} songs: about {time}}}'**
  String allChordsAllSongs(int count, String time);

  /// No description provided for @allChordsAllSongsUnderAMinute.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song: less than a minute} other{All {count} songs: less than a minute}}'**
  String allChordsAllSongsUnderAMinute(int count);

  /// No description provided for @allChordsMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String allChordsMinutes(int minutes);

  /// No description provided for @allChordsHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String allChordsHours(int hours);

  /// No description provided for @allChordsHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String allChordsHoursMinutes(int hours, int minutes);

  /// No description provided for @allChordsBattery.
  ///
  /// In en, this message translates to:
  /// **'Uses battery and goes on in the background'**
  String get allChordsBattery;

  /// No description provided for @allChordsBatteryText.
  ///
  /// In en, this message translates to:
  /// **'You can keep listening or close the app.'**
  String get allChordsBatteryText;

  /// No description provided for @allChordsBatteryCharging.
  ///
  /// In en, this message translates to:
  /// **'Only while the phone charges, as you chose. You can keep listening or close the app.'**
  String get allChordsBatteryCharging;

  /// No description provided for @allChordsLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song over {length} is left out} other{{count} songs over {length} are left out}}'**
  String allChordsLeftOut(int count, String length);

  /// No description provided for @allChordsLeftOutText.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{To analyse it, play it and open Chords.} other{To analyse one, play it and open Chords.}}'**
  String allChordsLeftOutText(int count);

  /// The longest length, in allChordsLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour} other{{hours} hours}}'**
  String allChordsLengthHours(int hours);

  /// As allChordsLengthHours.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String allChordsLengthMinutes(int minutes);

  /// No description provided for @allChordsUnreadable.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song can’t be read and is left out} other{{count} songs can’t be read and are left out}}'**
  String allChordsUnreadable(int count);

  /// No description provided for @allChordsUnreadableText.
  ///
  /// In en, this message translates to:
  /// **'Suzu can’t tell how long they are, or the app closed while analysing them.'**
  String get allChordsUnreadableText;

  /// No description provided for @allChordsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get allChordsCancel;

  /// The sheet’s button.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Analyse} =1{Analyse 1 song} other{Analyse {count} songs}}'**
  String allChordsStart(int count);

  /// Above the next chord.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get chordsNext;

  /// When the next chord comes, 8 beats or fewer.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 beat} other{in {count} beats}}'**
  String chordsInBeats(int count);

  /// When the next chord comes, more than 8 beats away.
  ///
  /// In en, this message translates to:
  /// **'in {time}'**
  String chordsInTime(String time);

  /// On the card of the chord playing now: when the next chord comes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Next in 1 beat} other{Next in {count} beats}}'**
  String chordsNextInBeats(int count);

  /// As chordsNextInBeats, more than 8 beats away.
  ///
  /// In en, this message translates to:
  /// **'Next in {time}'**
  String chordsNextInTime(String time);

  /// How long a chord lasts, to the nearest whole beat.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 beat} other{{count} beats}}'**
  String chordsBeats(int count);

  /// Screen reader: the row of cards, one for each chord.
  ///
  /// In en, this message translates to:
  /// **'Chords side by side'**
  String get chordsSideBySide;

  /// Screen reader: the table with a box for each beat.
  ///
  /// In en, this message translates to:
  /// **'All chords, beat by beat'**
  String get chordsAllBeats;

  /// In place of Next while the last chord plays.
  ///
  /// In en, this message translates to:
  /// **'Last chord'**
  String get chordsLast;

  /// In place of Next after the last chord.
  ///
  /// In en, this message translates to:
  /// **'No more chords'**
  String get chordsNoMore;

  /// A part of the song without a chord.
  ///
  /// In en, this message translates to:
  /// **'No chord'**
  String get chordsNoChord;

  /// Screen reader: one word of a chord's name, such as 'B flat major seven over D'. n7 is the number 7.
  ///
  /// In en, this message translates to:
  /// **'{part, select, flat{flat} sharp{sharp} major{major} minor{minor} dim{diminished} aug{augmented} sus{sus} add{add} over{over} n2{two} n4{four} n5{five} n6{six} n7{seven} n9{nine} n11{eleven} n13{thirteen} other{}}'**
  String chordsSpokenPart(String part);

  /// Screen reader, while the song is paused: the chord now and the next one.
  ///
  /// In en, this message translates to:
  /// **'{now}. Next: {next}'**
  String chordsSpokenNowAndNext(String now, String next);

  /// With a capo: the chord one hears. The big name is the shape the hand holds.
  ///
  /// In en, this message translates to:
  /// **'sounds like {chord}'**
  String chordsSoundsLike(String chord);

  /// At a shape that leaves out the bass note of a chord such as C/E.
  ///
  /// In en, this message translates to:
  /// **'Bass note: {note}'**
  String chordsBassNote(String note);

  /// Button that goes back to the chord playing now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get chordsNow;

  /// Screen reader: a chord of the strip or the next chord.
  ///
  /// In en, this message translates to:
  /// **'{chord}, at {time}. Jump there'**
  String chordsJumpTo(String chord, String time);

  /// Screen reader: the strip of chords.
  ///
  /// In en, this message translates to:
  /// **'Coming chords'**
  String get chordsComing;

  /// The sheet that picks instrument and style.
  ///
  /// In en, this message translates to:
  /// **'Chords view'**
  String get chordsViewTitle;

  /// Screen reader: the chip above the chords.
  ///
  /// In en, this message translates to:
  /// **'Chords view: {view}. Change'**
  String chordsViewChip(String view);

  /// The chip above the chords when a capo is set.
  ///
  /// In en, this message translates to:
  /// **'{instrument} · capo {fret}'**
  String chordsWithCapo(String instrument, int fret);

  /// Chords view sheet: chords with their fingerings.
  ///
  /// In en, this message translates to:
  /// **'Shapes'**
  String get chordsShapes;

  /// Chords view sheet: only the chords, no fingerings.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get chordsOverview;

  /// Screen reader: the switch Shapes | Overview.
  ///
  /// In en, this message translates to:
  /// **'With shapes or only the chords'**
  String get chordsGroupsLabel;

  /// Instrument.
  ///
  /// In en, this message translates to:
  /// **'Guitar'**
  String get chordsGuitar;

  /// Instrument.
  ///
  /// In en, this message translates to:
  /// **'Piano'**
  String get chordsPiano;

  /// Instrument.
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get chordsBass;

  /// Instrument.
  ///
  /// In en, this message translates to:
  /// **'Ukulele'**
  String get chordsUkulele;

  /// Chords view sheet: heading above Big chord, Cards and Table.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get chordsStyle;

  /// Style of the chords view.
  ///
  /// In en, this message translates to:
  /// **'Big chord'**
  String get chordsStyleBig;

  /// Style of the chords view.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get chordsStyleCards;

  /// Style of the chords view and of Overview.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get chordsStyleTable;

  /// Overview: only large chord names.
  ///
  /// In en, this message translates to:
  /// **'Big letters'**
  String get chordsBigLetters;

  /// Chords view sheet.
  ///
  /// In en, this message translates to:
  /// **'Capo'**
  String get chordsCapo;

  /// Chords view sheet, under Capo.
  ///
  /// In en, this message translates to:
  /// **'The chords show the shapes you hold'**
  String get chordsCapoText;

  /// Chords view sheet: no capo.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get chordsCapoOff;

  /// Chords view sheet: where the capo is.
  ///
  /// In en, this message translates to:
  /// **'Fret {fret}'**
  String chordsCapoFret(int fret);

  /// Screen reader.
  ///
  /// In en, this message translates to:
  /// **'Capo down one fret'**
  String get chordsCapoDown;

  /// Screen reader.
  ///
  /// In en, this message translates to:
  /// **'Capo up one fret'**
  String get chordsCapoUp;

  /// Chords view sheet.
  ///
  /// In en, this message translates to:
  /// **'Left-handed'**
  String get chordsLeftHanded;

  /// Chords view sheet, under Left-handed.
  ///
  /// In en, this message translates to:
  /// **'Turns the shapes around'**
  String get chordsLeftHandedText;

  /// Chords view sheet, Overview > Table: the heading over Chords, Both and Numbers, which say what stands in the table's boxes.
  ///
  /// In en, this message translates to:
  /// **'In the table'**
  String get chordsInTable;

  /// Chords view sheet, In the table: each chord's name and, under it, its Roman numeral in the key.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get chordsInTableBoth;

  /// Chords view sheet, In the table: only each chord's Roman numeral in the key, such as I, IV or ii7.
  ///
  /// In en, this message translates to:
  /// **'Numbers'**
  String get chordsInTableNumbers;

  /// Chords view sheet: the heading over the two ways to write chord names, shown as 'Cmaj7, Cdim' and 'CM7, C°'.
  ///
  /// In en, this message translates to:
  /// **'Notation'**
  String get chordsNotation;

  /// Chords view sheet, Notation, for the screen reader: chord names with words, such as Cmaj7 and Cdim.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get chordsNotationFull;

  /// Chords view sheet, Notation, for the screen reader: chord names with the short signs of jazz, such as CM7 and C°.
  ///
  /// In en, this message translates to:
  /// **'Jazz'**
  String get chordsNotationJazz;

  /// Screen reader, after a chord's name: its number in the key.
  ///
  /// In en, this message translates to:
  /// **'number {number}'**
  String chordsSpokenNumber(String number);

  /// Title of the page with all chord progressions that the app knows and the user's own.
  ///
  /// In en, this message translates to:
  /// **'Chord progressions'**
  String get progressionsPageTitle;

  /// Page Chord progressions, at the top.
  ///
  /// In en, this message translates to:
  /// **'No songs have chords yet. Play a song and open Chords on Now playing.'**
  String get progressionsPageNoChords;

  /// Page Chord progressions, at the top.
  ///
  /// In en, this message translates to:
  /// **'Each number is a step of the scale.'**
  String get progressionsPageStep;

  /// Page Chord progressions, at the top: how many with a usual name the user's songs have.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No known chord progressions detected yet.} =1{1 known chord progression detected.} other{{count} known chord progressions detected.}}'**
  String progressionsPageDetected(int count);

  /// Page Chord progressions: heading above the user's own.
  ///
  /// In en, this message translates to:
  /// **'Yours'**
  String get progressionsPageYours;

  /// Page Chord progressions: button.
  ///
  /// In en, this message translates to:
  /// **'Add your own progression'**
  String get progressionsPageAdd;

  /// Screen reader: the pencil beside one of the user's own progressions.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String progressionsPageEdit(String name);

  /// Page Chord progressions: headings.
  ///
  /// In en, this message translates to:
  /// **'{group, select, pop{Pop} japanesePop{Japanese pop} kPop{K-pop} cityPop{City pop} jazz{Jazz} gospelSoul{Gospel and soul} bluesRock{Blues and rock} folkCountry{Folk and country} latinFlamenco{Latin and flamenco} electronic{Electronic} filmGames{Film and games} classical{Classical and baroque} other{}}'**
  String progressionsPageGroup(String group);

  /// Page Chord progressions: heading above loops that have no usual name.
  ///
  /// In en, this message translates to:
  /// **'Common loops'**
  String get progressionsPageLoops;

  /// Page Chord progressions, under Common loops.
  ///
  /// In en, this message translates to:
  /// **'No usual name, so only the numbers show.'**
  String get progressionsPageLoopsNote;

  /// Page Chord progressions: how many of the user's songs have it.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None of your songs yet} =1{1 song} other{{count} songs}}'**
  String progressionsPageSongs(int count);

  /// Page Chord progressions: how the same loop is counted in a minor key.
  ///
  /// In en, this message translates to:
  /// **'In a minor key {numbers}'**
  String progressionsPageInMinor(String numbers);

  /// Page Chord progressions: tells Andalusian cadence from Lament, which has the same numbers.
  ///
  /// In en, this message translates to:
  /// **'Ends on a major chord.'**
  String get progressionsPageEndsMajor;

  /// Page Chord progressions: tells Lament from Andalusian cadence, which has the same numbers.
  ///
  /// In en, this message translates to:
  /// **'Ends on a minor chord.'**
  String get progressionsPageEndsMinor;

  /// Page Chord progressions: tells 12-bar blues from 16-bar blues, which has the same numbers.
  ///
  /// In en, this message translates to:
  /// **'Chords last {bars} and {last} bars.'**
  String progressionsPageBars(String bars, int last);

  /// Page Chord progressions: tells two loops with the numbers 1-3-6-4 apart.
  ///
  /// In en, this message translates to:
  /// **'The 3 is a major chord.'**
  String get progressionsPageMajorThree;

  /// Page Chord progressions: tells two loops with the numbers 1-3-6-4 apart.
  ///
  /// In en, this message translates to:
  /// **'The 3 is a minor chord.'**
  String get progressionsPageMinorThree;

  /// Page with the songs of a chord progression, under its name: the numbers, or what tells it from another one, and how many songs.
  ///
  /// In en, this message translates to:
  /// **'{detail} · {songs}'**
  String progressionSongsLine(String detail, String songs);

  /// Page with the songs of a chord progression, when no song has it any more.
  ///
  /// In en, this message translates to:
  /// **'None of your songs has this chord progression'**
  String get progressionSongsNone;

  /// Page with the songs of one of the user's own chord progressions, when they deleted it while the page is open.
  ///
  /// In en, this message translates to:
  /// **'You deleted this progression'**
  String get progressionSongsDeleted;

  /// Page with the songs of a chord progression, while the app has not worked it out for all songs. progressionWorkingOut or progressionFailed is under it.
  ///
  /// In en, this message translates to:
  /// **'No songs yet'**
  String get progressionSongsNotYet;

  /// Title of the page where the user makes a chord progression.
  ///
  /// In en, this message translates to:
  /// **'New progression'**
  String get ownProgressionNew;

  /// Title of the page where the user changes their own chord progression.
  ///
  /// In en, this message translates to:
  /// **'Edit progression'**
  String get ownProgressionEdit;

  /// Page New progression: label of the text field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get ownProgressionName;

  /// Page New progression: in the empty name field.
  ///
  /// In en, this message translates to:
  /// **'Like Rainy day loop'**
  String get ownProgressionNameHint;

  /// Page New progression: heading above the steps.
  ///
  /// In en, this message translates to:
  /// **'The loop'**
  String get ownProgressionLoop;

  /// Page New progression: in the box, before the first step.
  ///
  /// In en, this message translates to:
  /// **'Your loop shows here'**
  String get ownProgressionLoopEmpty;

  /// Page New progression.
  ///
  /// In en, this message translates to:
  /// **'Tap the numbers to build the loop. A loop has {fewest} to {most} steps.'**
  String ownProgressionStart(int fewest, int most);

  /// Page New progression.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 more step.} other{Add {count} more steps.}} A loop has {fewest} to {most}.'**
  String ownProgressionMoreSteps(int count, int fewest, int most);

  /// Page New progression: after 'Add 1 more step', when steps repeat, such as 1-1-5 or 1-5-1-5.
  ///
  /// In en, this message translates to:
  /// **'Repeated steps count only once.'**
  String get ownProgressionRepeats;

  /// Page New progression: the typed loop has a usual name.
  ///
  /// In en, this message translates to:
  /// **'This is the {name}. Suzu already knows it, so songs with it show under that name.'**
  String ownProgressionKnown(String name);

  /// Page New progression: the typed loop has a usual name that also needs the right chord lengths.
  ///
  /// In en, this message translates to:
  /// **'These are the chords of the {name}, which Suzu already knows. Songs show under that name when each chord also lasts as long as in the {name}.'**
  String ownProgressionKnownBars(String name);

  /// Page New progression.
  ///
  /// In en, this message translates to:
  /// **'You already have this loop: {name}.'**
  String ownProgressionYoursAlready(String name);

  /// Page New progression.
  ///
  /// In en, this message translates to:
  /// **'Give it a name to save it.'**
  String get ownProgressionNeedsName;

  /// Page New progression: while the app looks how many songs have it.
  ///
  /// In en, this message translates to:
  /// **'Counting your songs with this loop…'**
  String get ownProgressionCounting;

  /// Page New progression: the loop can be saved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None of your songs repeat this loop yet. Suzu looks for it in every song whose chords are analysed.} =1{1 of your songs repeats this loop.} other{{count} of your songs repeat this loop.}}'**
  String ownProgressionSongs(int count);

  /// Page New progression: the loop can be saved, but the songs could not be counted.
  ///
  /// In en, this message translates to:
  /// **'Suzu looks for this loop in every song whose chords are analysed.'**
  String get ownProgressionReady;

  /// Page New progression: beside the buttons for the picked step.
  ///
  /// In en, this message translates to:
  /// **'Step {number}'**
  String ownProgressionStep(int number);

  /// Screen reader: one step of the loop. step is its number and kind, such as 'flat 6 minor'.
  ///
  /// In en, this message translates to:
  /// **'Step {number}, {step}'**
  String ownProgressionStepSpoken(int number, String step);

  /// Screen reader: key of the number pad.
  ///
  /// In en, this message translates to:
  /// **'Remove step {number}'**
  String ownProgressionRemoveStep(int number);

  /// Screen reader: key of the number pad, while there is no step.
  ///
  /// In en, this message translates to:
  /// **'Remove the last step'**
  String get ownProgressionRemoveLast;

  /// Screen reader: the choice of ♭, ♮ and ♯.
  ///
  /// In en, this message translates to:
  /// **'Flat or sharp'**
  String get ownProgressionSignChoice;

  /// Screen reader: ♭.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get ownProgressionFlat;

  /// Screen reader: ♮.
  ///
  /// In en, this message translates to:
  /// **'Neither flat nor sharp'**
  String get ownProgressionNatural;

  /// Screen reader: ♯.
  ///
  /// In en, this message translates to:
  /// **'Sharp'**
  String get ownProgressionSharp;

  /// Screen reader: the choice of Major, Minor and Either.
  ///
  /// In en, this message translates to:
  /// **'Major or minor'**
  String get ownProgressionKindChoice;

  /// Page New progression: the chord of the picked step.
  ///
  /// In en, this message translates to:
  /// **'Major'**
  String get ownProgressionMajor;

  /// Page New progression: the chord of the picked step.
  ///
  /// In en, this message translates to:
  /// **'Minor'**
  String get ownProgressionMinor;

  /// Page New progression: the chord of the picked step can be major or minor.
  ///
  /// In en, this message translates to:
  /// **'Either'**
  String get ownProgressionEither;

  /// Page New progression.
  ///
  /// In en, this message translates to:
  /// **'Tap a step above to make it flat, sharp, major or minor.'**
  String get ownProgressionPickStep;

  /// Page New progression.
  ///
  /// In en, this message translates to:
  /// **'{most} steps is the most.'**
  String ownProgressionFull(int most);

  /// Page New progression, under the number pad.
  ///
  /// In en, this message translates to:
  /// **'Each number is a step of a major scale, as in the list. Suzu also detects the loop in a minor key, and from any starting chord.'**
  String get ownProgressionExplain;

  /// Page New progression: button.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get ownProgressionSave;

  /// Page Edit progression: button.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get ownProgressionSaveChanges;

  /// Page Edit progression: button.
  ///
  /// In en, this message translates to:
  /// **'Delete progression'**
  String get ownProgressionDelete;

  /// Message after a new progression was saved.
  ///
  /// In en, this message translates to:
  /// **'Saved “{name}”'**
  String ownProgressionSaved(String name);

  /// Message after a progression was changed.
  ///
  /// In en, this message translates to:
  /// **'Saved changes to “{name}”'**
  String ownProgressionChanged(String name);

  /// Message when Undo can't give a progression its old name back.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t undo. Another progression is called “{name}” now.'**
  String ownProgressionUndoNameTaken(String name);

  /// Message when Undo can't give a progression its old numbers back, because another one has the same loop.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t undo. “{name}” has the old numbers now.'**
  String ownProgressionUndoLoopTaken(String name);

  /// Message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Deleted “{name}”'**
  String ownProgressionDeleted(String name);

  /// Message when saving did not work.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save “{name}”. Try again.'**
  String ownProgressionFailed(String name);

  /// Message when deleting did not work.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t delete “{name}”. Try again.'**
  String ownProgressionDeleteFailed(String name);

  /// Sheet on Back with unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get ownProgressionDiscardTitle;

  /// Sheet on Back with unsaved changes, for a new progression.
  ///
  /// In en, this message translates to:
  /// **'The progression is not saved yet.'**
  String get ownProgressionDiscardBody;

  /// Sheet on Back with unsaved changes to a progression that was saved before.
  ///
  /// In en, this message translates to:
  /// **'Your changes are not saved yet.'**
  String get ownProgressionDiscardChangesBody;

  /// Sheet on Back with unsaved changes, for a new smart playlist.
  ///
  /// In en, this message translates to:
  /// **'The smart playlist is not saved yet.'**
  String get smartDiscardBody;

  /// Button of the sheet on Back.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get ownProgressionKeepEditing;

  /// Button of the sheet on Back.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get ownProgressionDiscard;

  /// Music map: name of the neighbourhood with the songs that have no style.
  ///
  /// In en, this message translates to:
  /// **'Other music'**
  String get mapKindOther;

  /// Music map: name of the neighbourhood of the style Contemporary of the genre Classical.
  ///
  /// In en, this message translates to:
  /// **'Contemporary classical'**
  String get mapKindContemporaryClassical;

  /// Music map: name of the neighbourhood of the style Modern of the genre Classical.
  ///
  /// In en, this message translates to:
  /// **'Modern classical'**
  String get mapKindModernClassical;

  /// Music map: name of the neighbourhood of the style Romantic of the genre Classical.
  ///
  /// In en, this message translates to:
  /// **'Romantic classical'**
  String get mapKindRomanticClassical;

  /// Music map: name of a neighbourhood whose style alone does not say what music it is.
  ///
  /// In en, this message translates to:
  /// **'{style} ({genre})'**
  String mapKindStyleOfGenre(String style, String genre);

  /// The genre Brass & Military of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Brass and marches'**
  String get genreBrass;

  /// The genre Children's of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Children’s music'**
  String get genreChildren;

  /// The genre Folk, World, & Country of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Folk, world and country'**
  String get genreFolk;

  /// The genre Funk / Soul of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Funk and soul'**
  String get genreFunk;

  /// The genre Hip Hop of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Hip hop'**
  String get genreHipHop;

  /// The genre Stage & Screen of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Film, games and stage'**
  String get genreStage;

  /// The genre Blues of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Blues'**
  String get genreBlues;

  /// The genre Classical of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Classical'**
  String get genreClassical;

  /// The genre Electronic of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Electronic'**
  String get genreElectronic;

  /// The genre Jazz of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Jazz'**
  String get genreJazz;

  /// The genre Latin of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Latin'**
  String get genreLatin;

  /// The genre Non-Music of the song analysis (spoken word, field recordings, comedy, poems), everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Speech and sounds'**
  String get genreNonMusic;

  /// The genre Pop of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Pop'**
  String get genrePop;

  /// The genre Reggae of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Reggae'**
  String get genreReggae;

  /// The genre Rock of the song analysis, everywhere in the app. No other genre may have the same name.
  ///
  /// In en, this message translates to:
  /// **'Rock'**
  String get genreRock;

  /// Music map: under the name of a style's neighbourhood, after its number of songs: the genre of the style.
  ///
  /// In en, this message translates to:
  /// **'Part of {genre}'**
  String mapKindLineStyle(String genre);

  /// Music map: what the neighbourhood of a genre holds, after its number of songs.
  ///
  /// In en, this message translates to:
  /// **'All your songs of this kind'**
  String get mapKindLineGenre;

  /// Like mapKindLineGenre, when some styles of the genre have a neighbourhood of their own.
  ///
  /// In en, this message translates to:
  /// **'Your other songs of this kind'**
  String get mapKindLineGenreRest;

  /// Music map: what mapKindOther holds, after its number of songs.
  ///
  /// In en, this message translates to:
  /// **'Songs and sounds without a style'**
  String get mapKindLineOther;

  /// Music map as a list: the text above the kinds.
  ///
  /// In en, this message translates to:
  /// **'The map in words: each kind of music with its songs, biggest first. Songs in one kind sound alike.'**
  String get mapListIntro;

  /// Music map as a list, in place of mapListIntro while no song is on the map: the headings mapListNotYet and mapListFailedTitle and the line mapListMixes follow, each with its reason.
  ///
  /// In en, this message translates to:
  /// **'None of your songs are on the map yet. This is why:'**
  String get mapListIntroNoKinds;

  /// Music map as a list: under the row mapWalkButton, which opens the sheet for the stops of a walk.
  ///
  /// In en, this message translates to:
  /// **'Pick neighbourhoods in order; their songs play one after another'**
  String get mapListWalkLine;

  /// Under a heading of the list: mapSongs, then what is in it.
  ///
  /// In en, this message translates to:
  /// **'{songs} · {line}'**
  String mapListKindMeta(String songs, String line);

  /// Screen reader name and tooltip of the round Play button of one kind.
  ///
  /// In en, this message translates to:
  /// **'Play {kind}'**
  String mapListPlayKind(String kind);

  /// Button under the first songs of a kind. There are always more than one.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} songs'**
  String mapListShowAll(int count);

  /// Screen reader name of mapListShowAll. It must begin with the same words.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} songs, {kind}'**
  String mapListShowAllLabel(int count, String kind);

  /// Button under all the songs of a kind.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get mapListShowFewer;

  /// Screen reader name of mapListShowFewer. It must begin with the same words.
  ///
  /// In en, this message translates to:
  /// **'Show fewer, {kind}'**
  String mapListShowFewerLabel(String kind);

  /// Heading of the songs that are still to analyse.
  ///
  /// In en, this message translates to:
  /// **'Not on the map yet'**
  String get mapListNotYet;

  /// Under mapListNotYet, after the number of songs.
  ///
  /// In en, this message translates to:
  /// **'They join as soon as they are analysed'**
  String get mapListNotYetLine;

  /// Music map as a list: the songs whose analysis failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t be analysed'**
  String get mapListFailed;

  /// Heading of these songs. {name} is mapListFailed.
  ///
  /// In en, this message translates to:
  /// **'{name} · {count}'**
  String mapListFailedTitle(String name, int count);

  /// Under mapListFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Suzu couldn’t read how these songs sound, so they can’t go on the map. They still play everywhere else.'**
  String get mapListFailedLine;

  /// The last line of the list.
  ///
  /// In en, this message translates to:
  /// **'Long mixes aren’t on the map ({count}): the songs in one file sound too different to place.'**
  String mapListMixes(int count);

  /// Now playing, Playing from: a neighbourhood of the music map.
  ///
  /// In en, this message translates to:
  /// **'Music map · {kind}'**
  String mapKindPlayingFrom(String kind);

  /// Now playing, Playing from: a walk the user made over the music map.
  ///
  /// In en, this message translates to:
  /// **'Your walk on the map'**
  String get mapWalkPlayingFrom;

  /// Shuffle snackbar: what a shuffle covers, a walk over the music map.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}} from your walk on the map'**
  String shuffleSnackFromMapWalk(int count);

  /// Home, under the tiles of Your library: the card that opens the music map.
  ///
  /// In en, this message translates to:
  /// **'Map of your music'**
  String get homeMapTitle;

  /// Home: under homeMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Your music as a little town. Tap a neighbourhood to hear it.'**
  String get homeMapLine;

  /// Home: under homeMapTitle while no song is analysed yet.
  ///
  /// In en, this message translates to:
  /// **'Starts once songs are analysed'**
  String get homeMapNotYetLine;

  /// Title of the page with the library drawn as a little town: each neighbourhood is one kind of music.
  ///
  /// In en, this message translates to:
  /// **'Music map'**
  String get mapTitle;

  /// On the sign of a neighbourhood of the music map, under its name.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String mapSongs(int count);

  /// The whole sign of a neighbourhood of the music map with only 1 or 2 songs, on one line: its name and the number of songs.
  ///
  /// In en, this message translates to:
  /// **'{kind} {count}'**
  String mapSmallSign(String kind, int count);

  /// Screen reader: the drawn town. {songs} is mapSongs.
  ///
  /// In en, this message translates to:
  /// **'Map of {songs}.'**
  String mapTownLabel(String songs);

  /// Screen reader: the same when the button mapShowAsList is there.
  ///
  /// In en, this message translates to:
  /// **'Map of {songs}. For a list of the same songs, use Show as a list.'**
  String mapTownLabelWithList(String songs);

  /// Screen reader: the button of one neighbourhood.
  ///
  /// In en, this message translates to:
  /// **'{kind}, {songs}. Visit it'**
  String mapVisitLabel(String kind, String songs);

  /// Screen reader: the button of a neighbourhood that the walk goes to {count} times. {numbers} are its places in the walk, with commas.
  ///
  /// In en, this message translates to:
  /// **'{kind}, {songs}, {count, plural, =1{stop} other{stops}} {numbers} of your walk. Visit it'**
  String mapVisitLabelOnWalk(String kind, String songs, int count, String numbers);

  /// Screen reader: the drawn town while a walk shows. {town} is mapTownLabel or mapTownLabelWithList; {songs} is mapSongs; there are always 2 stops or more.
  ///
  /// In en, this message translates to:
  /// **'{town} Walk of {songs}, {count} stops.'**
  String mapTownWalkLabel(String town, String songs, int count);

  /// No description provided for @mapTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a neighbourhood to visit it'**
  String get mapTapHint;

  /// Button at the top of the map: draw a line over the town and hear songs along the way.
  ///
  /// In en, this message translates to:
  /// **'Walk between neighbourhoods'**
  String get mapWalkButton;

  /// Under the town after mapWalkButton, while the finger draws a walk over the town.
  ///
  /// In en, this message translates to:
  /// **'Draw from one neighbourhood to the next. You can go back to one.'**
  String get mapDrawHint;

  /// In place of mapDrawHint when the town is higher than the page.
  ///
  /// In en, this message translates to:
  /// **'Draw from one neighbourhood to the next. Scroll with two fingers.'**
  String get mapDrawScrollHint;

  /// Button under mapDrawHint: opens the sheet of mapWalkIntro, for a walk without drawing.
  ///
  /// In en, this message translates to:
  /// **'Choose from a list'**
  String get mapDrawChooseFromList;

  /// In place of mapDrawHint, after a line that went through none or one.
  ///
  /// In en, this message translates to:
  /// **'Go through at least two neighbourhoods'**
  String get mapDrawTooFewStops;

  /// Sheet of mapWalkButton, under its title.
  ///
  /// In en, this message translates to:
  /// **'Tap neighbourhoods in the order you want to visit. You can go back to one later.'**
  String get mapWalkIntro;

  /// No description provided for @mapWalkNoStops.
  ///
  /// In en, this message translates to:
  /// **'No stops yet. Tap a neighbourhood below.'**
  String get mapWalkNoStops;

  /// The same sheet: under the stops chosen so far.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Add 2 stops or more.} =1{1 stop. Add one more to start.} other{{count} stops.}}'**
  String mapWalkStopCount(int count);

  /// In place of mapWalkStopCount when no more stops fit.
  ///
  /// In en, this message translates to:
  /// **'{count} stops. That is the most a walk can have.'**
  String mapWalkMostStops(int count);

  /// Screen reader: the stops chosen so far.
  ///
  /// In en, this message translates to:
  /// **'Stops in order'**
  String get mapWalkStopsLabel;

  /// Screen reader: the × on a stop.
  ///
  /// In en, this message translates to:
  /// **'Remove stop {number}, {kind}'**
  String mapWalkRemoveStop(int number, String kind);

  /// Screen reader: the neighbourhoods to choose from.
  ///
  /// In en, this message translates to:
  /// **'Neighbourhoods: tap to add a stop'**
  String get mapWalkPlacesLabel;

  /// Screen reader: a neighbourhood to choose. {songs} is mapSongs.
  ///
  /// In en, this message translates to:
  /// **'Add {kind}, {songs}'**
  String mapWalkAddStop(String kind, String songs);

  /// Screen reader: a neighbourhood that can't be chosen twice in a row.
  ///
  /// In en, this message translates to:
  /// **'Add {kind} (it is the last stop already)'**
  String mapWalkAddLastStop(String kind);

  /// No description provided for @mapWalkCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get mapWalkCancel;

  /// Button of the sheet: makes the walk over the chosen stops.
  ///
  /// In en, this message translates to:
  /// **'Start the walk'**
  String get mapWalkStart;

  /// Card under the town while a walk shows. {songs} is mapSongs; there are always 2 stops or more.
  ///
  /// In en, this message translates to:
  /// **'{songs} along your walk · {count} stops'**
  String mapWalkCardTitle(String songs, int count);

  /// The same card, second line. {time} is playlistsMinutes or playlistsHoursMinutes; {route} is made with mapWalkRoute.
  ///
  /// In en, this message translates to:
  /// **'{time} · {route}'**
  String mapWalkCardMeta(String time, String route);

  /// Two stops of a walk. Longer walks put it into itself; “…” stands for stops left out.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String mapWalkRoute(String from, String to);

  /// Screen reader and tooltip: the × of the walk's card.
  ///
  /// In en, this message translates to:
  /// **'Clear the walk'**
  String get mapWalkClear;

  /// No description provided for @mapWalkSave.
  ///
  /// In en, this message translates to:
  /// **'Save as playlist'**
  String get mapWalkSave;

  /// New playlist sheet opened by mapWalkSave. {songs} is mapSongs; there are always 2 songs or more.
  ///
  /// In en, this message translates to:
  /// **'The {songs} along your walk go in, in the same order.'**
  String mapWalkSaveSubtitle(String songs);

  /// Suggested name of the playlist made by mapWalkSave.
  ///
  /// In en, this message translates to:
  /// **'Walk from {from} to {to}'**
  String mapWalkName(String from, String to);

  /// The same for a walk that ends where it began.
  ///
  /// In en, this message translates to:
  /// **'Walk from {from} and back'**
  String mapWalkNameBack(String from);

  /// mapWalkName or mapWalkNameBack when a playlist has that name already.
  ///
  /// In en, this message translates to:
  /// **'{name} {number}'**
  String mapWalkNameNumbered(String name, int number);

  /// Message with Undo after mapWalkClear.
  ///
  /// In en, this message translates to:
  /// **'Walk cleared'**
  String get mapWalkCleared;

  /// Card under the town, once, when styles first get a neighbourhood of their own. {names} is one name, mapNewsTwo, mapNewsThree or mapNewsMore.
  ///
  /// In en, this message translates to:
  /// **'New in your town: {names}'**
  String mapNewsTitle(String names);

  /// Names in mapNewsTitle.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String mapNewsTwo(String first, String second);

  /// Names in mapNewsTitle.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second} and {third}'**
  String mapNewsThree(String first, String second, String third);

  /// Names in mapNewsTitle when there are more than three; {count} is 2 or more.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second} and {count} more'**
  String mapNewsMore(String first, String second, int count);

  /// The same card, second line. {count} is how many styles are new.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You have enough songs of this style for a neighbourhood of its own.} other{You have enough songs of these styles for neighbourhoods of their own.}}'**
  String mapNewsLine(int count);

  /// The same card: closes it.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get mapNewsOk;

  /// No description provided for @mapShowAsList.
  ///
  /// In en, this message translates to:
  /// **'Show as a list'**
  String get mapShowAsList;

  /// Tooltip of the button from the music map's list back to the map.
  ///
  /// In en, this message translates to:
  /// **'Show as a map'**
  String get mapShowAsMap;

  /// Note over the town while some songs are not analysed. mapOthersJoin follows it.
  ///
  /// In en, this message translates to:
  /// **'{onMap} of {total} songs are on the map so far.'**
  String mapSoFar(int onMap, int total);

  /// No description provided for @mapOthersJoin.
  ///
  /// In en, this message translates to:
  /// **'The others join as soon as they are analysed.'**
  String get mapOthersJoin;

  /// No description provided for @mapAiOffTitle.
  ///
  /// In en, this message translates to:
  /// **'The map needs song analysis'**
  String get mapAiOffTitle;

  /// 'Song analysis and suggestions' is the switch settingsAiSwitch.
  ///
  /// In en, this message translates to:
  /// **'Suzu places each song by how it sounds. That needs Song analysis and suggestions, which is off.'**
  String get mapAiOffText;

  /// No description provided for @mapAiOffButton.
  ///
  /// In en, this message translates to:
  /// **'Turn on song analysis'**
  String get mapAiOffButton;

  /// No description provided for @mapNoSongsTitle.
  ///
  /// In en, this message translates to:
  /// **'No songs for the map yet'**
  String get mapNoSongsTitle;

  /// The map when it has no song and none is still to analyse. "Show as a list" is mapShowAsList, the button under it.
  ///
  /// In en, this message translates to:
  /// **'Long mixes and songs that couldn’t be analysed aren’t on the map. Show as a list says why.'**
  String get mapNoSongsText;

  /// No description provided for @mapEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your map starts once songs are analysed'**
  String get mapEmptyTitle;

  /// No description provided for @mapEmptyText.
  ///
  /// In en, this message translates to:
  /// **'Songs appear on the map as soon as each one is done.'**
  String get mapEmptyText;

  /// mapEmptyText while analysis runs or waits. {status} is analysisStarting, analysisRunning or analysisWaitingForCharging.
  ///
  /// In en, this message translates to:
  /// **'{status}. Songs appear on the map as soon as each one is done.'**
  String mapEmptyTextWithStatus(String status);

  /// Music map, inside a neighbourhood: screen reader name of a round song button.
  ///
  /// In en, this message translates to:
  /// **'Play {title}, {artist}'**
  String mapPlaySong(String title, String artist);

  /// Music map, inside a neighbourhood: under the last round button, how many songs have no button of their own.
  ///
  /// In en, this message translates to:
  /// **'and {count} more'**
  String mapMoreSongs(int count);

  /// Screen reader name of the button “and N more”.
  ///
  /// In en, this message translates to:
  /// **'And {count} more: show all songs as a list'**
  String mapMoreSongsLabel(int count);

  /// Music map, inside a neighbourhood: the arrow beside its name.
  ///
  /// In en, this message translates to:
  /// **'Back to the whole town'**
  String get mapBackToTown;

  /// Screen reader: said when a neighbourhood has closed.
  ///
  /// In en, this message translates to:
  /// **'Back in the whole town'**
  String get mapBackInTown;

  /// Screen reader: the sign of the open neighbourhood. {songs} is mapSongs.
  ///
  /// In en, this message translates to:
  /// **'{kind}: {songs}, most played first'**
  String mapInsideLabel(String kind, String songs);

  /// Song ⋮ menu item, after Trim song: opens the sheet songFileTitle, or EQ & FX when no effect, speed or pitch is set.
  ///
  /// In en, this message translates to:
  /// **'Save as a song file…'**
  String get songFileMenu;

  /// Sheet Save as a song file: title. It makes a new audio file with the effects, speed and pitch as heard now.
  ///
  /// In en, this message translates to:
  /// **'Save as a song file'**
  String get songFileTitle;

  /// Sheet Save as a song file: under the title, the song it is made from.
  ///
  /// In en, this message translates to:
  /// **'{title} · {artist}'**
  String songFileSubtitle(String title, String artist);

  /// The word in brackets behind the title in the name of the new file: “Paper Lanterns (Edited).mp3”. Without brackets, and without signs that file names can’t have.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get songFileEditedWord;

  /// Sheet Save as a song file: label of the name box.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get songFileName;

  /// Sheet Save as a song file: under the name box after Save with an empty name.
  ///
  /// In en, this message translates to:
  /// **'Type a file name.'**
  String get songFileNameEmpty;

  /// One sign in songFileNameSigns.
  ///
  /// In en, this message translates to:
  /// **'“{sign}”'**
  String songFileNameSign(String sign);

  /// Joins the signs in songFileNameSigns, one more each time. Both are quoted already.
  ///
  /// In en, this message translates to:
  /// **'{signs} and {sign}'**
  String songFileNameSignAnd(String signs, String sign);

  /// Sheet Save as a song file: under the name box. The signs in the name are quoted and joined already.
  ///
  /// In en, this message translates to:
  /// **'Take out {signs}. File names can’t have / \\ : * ? \" < > |'**
  String songFileNameSigns(String signs);

  /// Sheet Save as a song file: under the name box.
  ///
  /// In en, this message translates to:
  /// **'File names can be up to {count} characters.'**
  String songFileNameTooLong(int count);

  /// Sheet Save as a song file: under the name box.
  ///
  /// In en, this message translates to:
  /// **'There’s already a file called “{file}” in {folder}.'**
  String songFileNameTaken(String file, String folder);

  /// Sheet Save as a song file: button under songFileNameTaken with the next free name, without the ending.
  ///
  /// In en, this message translates to:
  /// **'Use “{name}”'**
  String songFileUseName(String name);

  /// Sheet Save as a song file: under the effects, speed and pitch that go into the file.
  ///
  /// In en, this message translates to:
  /// **'As you hear it now. The song itself stays as it is.'**
  String get songFileInsideNote;

  /// Sheet Save as a song file: a sound that the user changed since.
  ///
  /// In en, this message translates to:
  /// **'{sound}, changed'**
  String songFileInsideChanged(String sound);

  /// Sheet Save as a song file: in place of the effects’ names when there are more than three.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 effect} other{{count} effects}}'**
  String songFileInsideEffects(int count);

  /// Sheet Save as a song file: in the line of what goes into the file.
  ///
  /// In en, this message translates to:
  /// **'speed {speed}'**
  String songFileInsideSpeed(String speed);

  /// Sheet Save as a song file: in the line of what goes into the file.
  ///
  /// In en, this message translates to:
  /// **'pitch {pitch}'**
  String songFileInsidePitch(String pitch);

  /// Sheet Save as a song file: switch, off at first.
  ///
  /// In en, this message translates to:
  /// **'Add your equalizer too'**
  String get songFileEqualizer;

  /// Sheet Save as a song file: under the switch, the same when it is on or off. The user’s own words.
  ///
  /// In en, this message translates to:
  /// **'Bakes your equalizer settings into the sound of the new song file. Your original song stays the same.'**
  String get songFileEqualizerNote;

  /// Sheet Save as a song file: under the switch when it can’t be used.
  ///
  /// In en, this message translates to:
  /// **'Your equalizer is off, so there is nothing to add.'**
  String get songFileEqualizerOff;

  /// Sheet Save as a song file: the folder button for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Folder: {folder}. Choose another folder'**
  String songFileFolderLabel(String folder);

  /// Sheet Save as a song file: under the folder.
  ///
  /// In en, this message translates to:
  /// **'Shows in your library with your other songs'**
  String get songFileFolderInLibrary;

  /// Sheet Save as a song file: under the folder.
  ///
  /// In en, this message translates to:
  /// **'Suzu doesn’t look in this folder, so the file won’t show in your library'**
  String get songFileFolderOutside;

  /// Sheet Save as a song file: the size of the new file.
  ///
  /// In en, this message translates to:
  /// **'About {size}'**
  String songFileSize(String size);

  /// Sheet Save as a song file: under the size: songFileKind or songFileKindLossless, and the free room.
  ///
  /// In en, this message translates to:
  /// **'{kind} · {free} free'**
  String songFileSizeNote(String kind, String free);

  /// Sheet Save as a song file: the kind of the new file.
  ///
  /// In en, this message translates to:
  /// **'{type}, {kbps} kbps'**
  String songFileKind(String type, int kbps);

  /// Sheet Save as a song file: the kind of the new file.
  ///
  /// In en, this message translates to:
  /// **'{type}, lossless'**
  String songFileKindLossless(String type);

  /// Sheet Save as a song file: closes the form, or stops the save.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get songFileCancel;

  /// Sheet Save as a song file: button.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get songFileSave;

  /// Sheet Save as a song file: title while saving, and the progress bar for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Saving the song file'**
  String get songFileSavingTitle;

  /// Sheet Save as a song file: under songFileSavingTitle.
  ///
  /// In en, this message translates to:
  /// **'“{file}”'**
  String songFileSavingName(String file);

  /// Sheet Save as a song file: over the progress bar.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String songFilePercent(int percent);

  /// Sheet Save as a song file: while saving.
  ///
  /// In en, this message translates to:
  /// **'You can close this or leave Suzu. It goes on, and your notifications show how far it is.'**
  String get songFileSavingNote;

  /// songFileSavingNote when Suzu may not show notifications.
  ///
  /// In en, this message translates to:
  /// **'You can close this or leave Suzu. It goes on.'**
  String get songFileSavingNoteQuiet;

  /// Message after the sheet was closed while saving.
  ///
  /// In en, this message translates to:
  /// **'Saving goes on. Your notifications show how far it is.'**
  String get songFileGoesOn;

  /// songFileGoesOn when Suzu may not show notifications.
  ///
  /// In en, this message translates to:
  /// **'Saving goes on.'**
  String get songFileGoesOnQuiet;

  /// Message after Cancel while saving.
  ///
  /// In en, this message translates to:
  /// **'Stopped saving “{file}”. Nothing was left behind.'**
  String songFileStopped(String file);

  /// Sheet Save as a song file: title when the file is whole.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get songFileSavedTitle;

  /// Sheet Save as a song file: when the file is whole.
  ///
  /// In en, this message translates to:
  /// **'“{file}” is saved'**
  String songFileSavedName(String file);

  /// Sheet Save as a song file: under songFileSavedName.
  ///
  /// In en, this message translates to:
  /// **'In {folder} · {size}. It’s in your library now, with your other songs.'**
  String songFileSavedInLibrary(String folder, String size);

  /// Sheet Save as a song file: under songFileSavedName.
  ///
  /// In en, this message translates to:
  /// **'In {folder} · {size}. Suzu doesn’t look in that folder, so it isn’t in your library. Open it with the Files app.'**
  String songFileSavedOutside(String folder, String size);

  /// Sheet Save as a song file: when the file is whole and effects are on.
  ///
  /// In en, this message translates to:
  /// **'Your effects are still on. Play switches them off, so you hear the file as it was saved.'**
  String get songFileSavedEffectsNote;

  /// As songFileSavedEffectsNote, when the equalizer is in the file too.
  ///
  /// In en, this message translates to:
  /// **'Your effects and equalizer are still on. Play switches them off, so you hear the file as it was saved.'**
  String get songFileSavedEffectsEqualizerNote;

  /// As songFileSavedEffectsNote, when the equalizer is in the file and no effects are on.
  ///
  /// In en, this message translates to:
  /// **'Your equalizer is still on. Play switches it off, so you hear the file as it was saved.'**
  String get songFileSavedEqualizerNote;

  /// Sheet Save as a song file: closes it when the file is whole.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get songFileDone;

  /// Message when a save ends after the sheet was closed, with Play.
  ///
  /// In en, this message translates to:
  /// **'Saved “{file}”'**
  String songFileSavedMessage(String file);

  /// The same for a folder Suzu does not look in, without Play.
  ///
  /// In en, this message translates to:
  /// **'Saved “{file}” in {folder}'**
  String songFileSavedOutsideMessage(String file, String folder);

  /// Message with Undo after Play.
  ///
  /// In en, this message translates to:
  /// **'Effects off, so you hear the file as it was saved'**
  String get songFileEffectsOff;

  /// As songFileEffectsOff, when the equalizer is in the file too.
  ///
  /// In en, this message translates to:
  /// **'Effects and equalizer off, so you hear the file as it was saved'**
  String get songFilePlayEffectsEqualizerOff;

  /// As songFileEffectsOff, when only the equalizer was still on.
  ///
  /// In en, this message translates to:
  /// **'Equalizer off, so you hear the file as it was saved'**
  String get songFilePlayEqualizerOff;

  /// As songFileEffectsOff, when only a speed or pitch was set and no effect.
  ///
  /// In en, this message translates to:
  /// **'Normal speed and pitch, so you hear the file as it was saved'**
  String get songFilePlaySpeedPitchNormal;

  /// As songFilePlaySpeedPitchNormal, when the equalizer is in the file too.
  ///
  /// In en, this message translates to:
  /// **'Equalizer off, normal speed and pitch, so you hear the file as it was saved'**
  String get songFilePlaySpeedPitchEqualizerOff;

  /// Sheet Save as a song file: title.
  ///
  /// In en, this message translates to:
  /// **'Not enough room'**
  String get songFileNoRoomTitle;

  /// Sheet Save as a song file: under songFileNoRoomTitle.
  ///
  /// In en, this message translates to:
  /// **'The file needs about {size}, and your phone has {free} free. Free some room, then try again.'**
  String songFileNoRoom(String size, String free);

  /// Sheet Save as a song file: title.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save the file'**
  String get songFileFailedTitle;

  /// Sheet Save as a song file: under songFileFailedTitle. The title is the song it was made from.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while saving “{file}”. Nothing was left behind, and “{title}” is as it was.'**
  String songFileFailed(String file, String title);

  /// Message when a save fails after the sheet was closed, with Try again.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save “{file}”'**
  String songFileFailedMessage(String file);

  /// Sheet Save as a song file: button when it could not save.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get songFileTryAgain;

  /// A file size below 10 MB, with one decimal: “3.1 MB”.
  ///
  /// In en, this message translates to:
  /// **'{amount} MB'**
  String songFileMegabytes(String amount);

  /// Sheet Save as a song file: the folder button on Android 9 and older, before a folder is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder'**
  String get songFileChooseFolder;

  /// Under songFileChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'On this phone, choose a folder before saving.'**
  String get songFileChooseFolderNote;

  /// Sheet Save as a song file: why Save can’t be tapped.
  ///
  /// In en, this message translates to:
  /// **'Another song is being saved. You can save this one when it’s done.'**
  String get songFileOtherSave;

  /// Sheet Save as a song file: why Save can’t be tapped. type is the file’s ending in capitals.
  ///
  /// In en, this message translates to:
  /// **'{type} songs can’t be saved as a new file.'**
  String songFileKindNotSupported(String type);

  /// Sheet Save as a song file: why Save can’t be tapped, for a song whose type can be saved but whose sound can’t.
  ///
  /// In en, this message translates to:
  /// **'This song can’t be saved as a new file.'**
  String get songFileSongNotSupported;

  /// Sheet Save as a song file: under the name.
  ///
  /// In en, this message translates to:
  /// **'File names can’t start with a dot.'**
  String get songFileNameHidden;

  /// Sheet Save as a song file: under a name with few enough characters that take too much space.
  ///
  /// In en, this message translates to:
  /// **'This name is too long for a file. Make it shorter.'**
  String get songFileNameTooManyBytes;

  /// Under songFileNoRoomTitle, when the phone doesn’t say how much is free.
  ///
  /// In en, this message translates to:
  /// **'There isn’t enough free room for the file. Free some room, then try again.'**
  String get songFileNoRoomLeft;

  /// Under songFileFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Suzu can’t use that folder any more, so nothing was saved. Tap Try again, then save in {folder} or choose another folder.'**
  String songFileFolderGone(String folder);

  /// Under songFileFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'“{title}” can’t be read. Check that its file is still on your phone.'**
  String songFileSongUnreadable(String title);

  /// Save as a song file: message at the next start; the half file was deleted.
  ///
  /// In en, this message translates to:
  /// **'The app closed before “{file}” was saved. Save it again.'**
  String songFileInterrupted(String file);

  /// Under songFileFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The new file would be too large for this storage. Choose a folder on another storage.'**
  String get songFileTooLarge;

  /// Sheet Save as a song file: why Save can’t be tapped, for a new file of more than 3 hours. Also under songFileFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'This song is too long to save as an M4A.'**
  String get songFileTooLongForM4a;

  /// Under songFileSavedName, when Suzu was closed while saving.
  ///
  /// In en, this message translates to:
  /// **'It’s {size}. You can find it in the folder you chose.'**
  String songFileSavedFolderUnknown(String size);

  /// EQ & FX: under songFileTitle on the dashed row.
  ///
  /// In en, this message translates to:
  /// **'A new file with this sound. The song stays as it is.'**
  String get songFileRowNote;

  /// EQ & FX: under songFileTitle while nothing is set; the row is faded.
  ///
  /// In en, this message translates to:
  /// **'Set an effect, a speed or a pitch first.'**
  String get songFileRowNothingSet;

  /// EQ & FX: under songFileTitle while the effects are switched off; the row is faded.
  ///
  /// In en, this message translates to:
  /// **'Effects are off. Switch them on first.'**
  String get songFileRowEffectsOff;

  /// EQ & FX: in place of songFileTitle while a new song file is made.
  ///
  /// In en, this message translates to:
  /// **'Saving “{file}”'**
  String songFileJobTitle(String file);

  /// EQ & FX: under songFileJobTitle.
  ///
  /// In en, this message translates to:
  /// **'{percent}% · goes on when you close this'**
  String songFileJobPercent(int percent);

  /// EQ & FX: under songFileJobTitle while it is not known how far the save is.
  ///
  /// In en, this message translates to:
  /// **'Goes on when you close this'**
  String get songFileJobNote;

  /// Count row after Your chord progressions: the notes the user wrote on songs. The value is backupNotesCount. Also in the list of what was left out of a restore.
  ///
  /// In en, this message translates to:
  /// **'Notes on songs'**
  String get backupHoldsNotes;

  /// Value of the Notes on songs row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None} =1{1 note} other{{count} notes}}'**
  String backupNotesCount(int count);

  /// Bold start of the warning in “Restore this backup?”, for a backup that also holds notes on songs (also when it holds none of them).
  ///
  /// In en, this message translates to:
  /// **'This replaces your current playlists, favourites, ratings, notes, tag fixes, settings, own sounds in EQ & FX and own chord progressions.'**
  String get backupRestoreWarningStrongWithNotes;

  /// In place of “Restore this backup?”, for a file that Suzu’s computer program made: it holds only song analysis and chords.
  ///
  /// In en, this message translates to:
  /// **'Add results from your computer?'**
  String get backupResultsConfirmTitle;

  /// Card in “Add results from your computer?”, over backupResultsPromiseBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing else changes'**
  String get backupResultsPromiseTitle;

  /// Under backupResultsPromiseTitle. “These” are the song analysis and chords listed above.
  ///
  /// In en, this message translates to:
  /// **'Suzu adds these to songs that don’t have them yet. Your playlists, favourites, ratings, notes, tag fixes, settings and music files stay as they are.'**
  String get backupResultsPromiseBody;

  /// Button of “Add results from your computer?”.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get backupResultsAddAction;

  /// The Add button while it works.
  ///
  /// In en, this message translates to:
  /// **'Adding…'**
  String get backupResultsAdding;

  /// Message after Add. Only songs that got something new count.
  ///
  /// In en, this message translates to:
  /// **'Added song analysis to {analysisCount, plural, =1{1 song} other{{analysisCount} songs}} and chords to {chordsCount, plural, =1{1 song} other{{chordsCount} songs}}'**
  String backupResultsAddedBothSnack(int analysisCount, int chordsCount);

  /// Message after Add, when no song got chords.
  ///
  /// In en, this message translates to:
  /// **'Added song analysis to {count, plural, =1{1 song} other{{count} songs}}'**
  String backupResultsAddedAnalysisSnack(int count);

  /// Message after Add, when no song got song analysis.
  ///
  /// In en, this message translates to:
  /// **'Added chords to {count, plural, =1{1 song} other{{count} songs}}'**
  String backupResultsAddedChordsSnack(int count);

  /// Message after Add, when no song got anything: the songs have results already, or they are not on this phone.
  ///
  /// In en, this message translates to:
  /// **'Nothing to add. No song on this phone needs these results.'**
  String get backupResultsNothingToAddSnack;

  /// Your stats: heading of the part that looks back at the plays, above Your library.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get memoriesTitle;

  /// Screen reader: the row of pages in Memories, one per month.
  ///
  /// In en, this message translates to:
  /// **'Months, newest first. Swipe for older ones'**
  String get memoriesMonths;

  /// Screen reader: the row of pages in Memories, one per week.
  ///
  /// In en, this message translates to:
  /// **'Weeks, newest first. Swipe for older ones'**
  String get memoriesWeeks;

  /// Memories: title of the page of the current week.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get memoriesThisWeek;

  /// Memories: title of the page of the week before this one.
  ///
  /// In en, this message translates to:
  /// **'Last week'**
  String get memoriesLastWeek;

  /// Memories: the first and the last day of a week, already written as dates.
  ///
  /// In en, this message translates to:
  /// **'{first} – {last}'**
  String memoriesDates(String first, String last);

  /// Memories: the listening time of a month or week, from one hour.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour} other{{hours} hours}}'**
  String memoriesHours(int hours);

  /// Memories: the listening time of a month or week under one hour.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String memoriesMinutes(int minutes);

  /// Memories: beside the current month, which is not over yet. {time} is memoriesHours or memoriesMinutes.
  ///
  /// In en, this message translates to:
  /// **'So far · {time}'**
  String memoriesSoFar(String time);

  /// Memories: beside This week or Last week. {dates} is memoriesDates, {time} is memoriesHours or memoriesMinutes.
  ///
  /// In en, this message translates to:
  /// **'{dates} · {time}'**
  String memoriesDatesAndTime(String dates, String time);

  /// Memories: under the title of the song played most in a month or week.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Played most · once} =2{Played most · twice} other{Played most · {count} times}}'**
  String memoriesPlayedMost(int count);

  /// Memories: the song played most often on one day. The title is shown in bold.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{On {day} you played {title} once.} =2{On {day} you played {title} twice.} other{On {day} you played {title} {count} times.}}'**
  String memoriesPlayedOnDay(int count, String day, String title);

  /// Memories: beside small covers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song heard for the first time} other{{count} songs heard for the first time}}'**
  String memoriesFirstHeard(int count);

  /// Memories: in place of memoriesFirstHeard on the page of the first week with plays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Your first week with Suzu: 1 song heard for the first time} other{Your first week with Suzu: {count} songs heard for the first time}}'**
  String memoriesFirstWeek(int count);

  /// Memories: in place of memoriesFirstHeard on the page of the first month with plays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Your first month with Suzu: 1 song heard for the first time} other{Your first month with Suzu: {count} songs heard for the first time}}'**
  String memoriesFirstMonth(int count);

  /// Memories: after three small covers, how many more songs there are.
  ///
  /// In en, this message translates to:
  /// **'+{count}'**
  String memoriesMoreCovers(int count);

  /// Memories: under a note, its song and the day it was written.
  ///
  /// In en, this message translates to:
  /// **'{title} · {date}'**
  String memoriesNoteSong(String title, String date);

  /// Memories: on the page of a month or week whose songs were all deleted.
  ///
  /// In en, this message translates to:
  /// **'The songs you played then are no longer on this phone.'**
  String get memoriesSongsGone;

  /// Memories: title of the card about the same day last year.
  ///
  /// In en, this message translates to:
  /// **'A year ago today'**
  String get memoriesYearAgo;

  /// Memories: under the song of memoriesYearAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You played it once that day.} =2{You played it twice that day.} other{You played it {count} times that day.}}'**
  String memoriesYearAgoPlays(int count);

  /// Memories: before the first play.
  ///
  /// In en, this message translates to:
  /// **'Your memories start here'**
  String get memoriesEmptyTitle;

  /// Memories: under memoriesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'As you listen, Suzu keeps each month for you: the song you played most, the one you played again and again, and songs you heard for the first time.'**
  String get memoriesEmptyText;

  /// Memories: under the pages while they are weeks.
  ///
  /// In en, this message translates to:
  /// **'Each month gets its own page once it ends.'**
  String get memoriesWeeksNote;

  /// Song info: row under Your rating that opens the sheet with the same title, where the user writes a few words about a song.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get songNoteAdd;

  /// Title of the sheet songNoteAdd for a song that has a note.
  ///
  /// In en, this message translates to:
  /// **'Change note'**
  String get songNoteChange;

  /// Label of the text box in the sheets songNoteAdd and songNoteChange.
  ///
  /// In en, this message translates to:
  /// **'Your note'**
  String get songNoteField;

  /// In the empty text box songNoteField.
  ///
  /// In en, this message translates to:
  /// **'Where you were, who you were with…'**
  String get songNoteHint;

  /// Under the text box in the sheet songNoteAdd.
  ///
  /// In en, this message translates to:
  /// **'Only you see it. It shows quietly when this song plays again.'**
  String get songNoteHelp;

  /// Under the text box in the sheet songNoteChange.
  ///
  /// In en, this message translates to:
  /// **'Written {date}. Changing the words keeps this date.'**
  String songNoteHelpWritten(String date);

  /// Under the text box songNoteField: the characters typed and the most there can be.
  ///
  /// In en, this message translates to:
  /// **'{count} / {most}'**
  String songNoteCount(int count, int most);

  /// In red under the text box songNoteField after Save with nothing in it.
  ///
  /// In en, this message translates to:
  /// **'Type a few words first.'**
  String get songNoteEmpty;

  /// Button of the sheets songNoteAdd and songNoteChange.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get songNoteCancel;

  /// Button of the sheets songNoteAdd and songNoteChange.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get songNoteSave;

  /// Button of the sheet songNoteChange and of the note on Song info: deletes the note, not the song.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get songNoteDelete;

  /// Message after a new note.
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get songNoteSaved;

  /// Message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Note changed'**
  String get songNoteChanged;

  /// Message with Undo.
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get songNoteDeleted;

  /// Song info: under songNoteAdd on the dashed row.
  ///
  /// In en, this message translates to:
  /// **'A few words about this song. Only you see it.'**
  String get songNoteAddHint;

  /// Song info: small line over the note, with the day it was written.
  ///
  /// In en, this message translates to:
  /// **'Your note · {date}'**
  String songNoteWithDate(String date);

  /// The user's own note, in the quotation marks of the language.
  ///
  /// In en, this message translates to:
  /// **'“{words}”'**
  String songNoteQuoted(String words);

  /// Link under the note on Song info. A screen reader says songNoteChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get songNoteCardChange;

  /// Screen reader: the link songNoteDelete on Song info.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get songNoteDeleteLabel;

  /// Your stats, under the pages of memoriesTitle: heading of the list of all notes on songs. Also the name of the list that plays after a tap on one (Playing from).
  ///
  /// In en, this message translates to:
  /// **'Your notes'**
  String get yourNotesTitle;

  /// Screen reader: a row of yourNotesTitle; a tap plays the song.
  ///
  /// In en, this message translates to:
  /// **'Play {title}. Your note: {words}'**
  String yourNotesPlay(String title, String words);

  /// Screen reader: the pencil on a row of yourNotesTitle, opens songNoteChange.
  ///
  /// In en, this message translates to:
  /// **'Change the note on {title}'**
  String yourNotesChange(String title);

  /// Button under yourNotesTitle while there are no notes, with the title of the song that plays under it. Opens songNoteAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a note to the song playing'**
  String get yourNotesAdd;

  /// Under the button yourNotesAdd.
  ///
  /// In en, this message translates to:
  /// **'A few words about where you were or who you were with. Only you see it.'**
  String get yourNotesHint;

  /// Screen reader: the user's own note on the song playing, a button on Now playing that opens the sheet songNoteChange.
  ///
  /// In en, this message translates to:
  /// **'Your note: {words}. Written {date}. Change it'**
  String songNotePlaying(String words, String date);

  /// Full-screen view for a phone on a stand: menu entry and page name.
  ///
  /// In en, this message translates to:
  /// **'Suzu on your desk'**
  String get deskTitle;

  /// Screen reader name of the close button on the desk page.
  ///
  /// In en, this message translates to:
  /// **'Close Suzu on your desk'**
  String get deskClose;

  /// Screen reader name of the button that makes the desk page dark and dim.
  ///
  /// In en, this message translates to:
  /// **'Night: dark and dim'**
  String get deskNight;

  /// Screen reader name of the button that opens the list of scenes.
  ///
  /// In en, this message translates to:
  /// **'Choose a scene'**
  String get deskChooseScene;

  /// Read by the screen reader after the name of the scene.
  ///
  /// In en, this message translates to:
  /// **'Scene {n} of {count}'**
  String deskSceneOf(int n, int count);

  /// Shown once, the first time the desk page opens.
  ///
  /// In en, this message translates to:
  /// **'Swipe sideways for another scene'**
  String get deskSwipeHint;

  /// Title of the sheet with the scenes (looks) of the desk page.
  ///
  /// In en, this message translates to:
  /// **'Scenes'**
  String get deskScenes;

  /// Switch in the sheet Scenes.
  ///
  /// In en, this message translates to:
  /// **'Dim at night'**
  String get deskDimAtNight;

  /// Under the switch Dim at night; from and to are clock times.
  ///
  /// In en, this message translates to:
  /// **'From {from} to {to} the scene turns dark and dim.'**
  String deskDimAtNightHint(String from, String to);

  /// Last line of the sheet Scenes.
  ///
  /// In en, this message translates to:
  /// **'The screen stays on while this is open, so a charger is best.'**
  String get deskStaysOnNote;

  /// Name of a scene of the desk page.
  ///
  /// In en, this message translates to:
  /// **'Record player'**
  String get deskSceneRecord;

  /// Name of a scene of the desk page.
  ///
  /// In en, this message translates to:
  /// **'Cassette deck'**
  String get deskSceneCassette;

  /// Name of a scene of the desk page.
  ///
  /// In en, this message translates to:
  /// **'Old radio'**
  String get deskSceneRadio;

  /// Name of a scene of the desk page: a computer of the 1990s.
  ///
  /// In en, this message translates to:
  /// **'Computer, 1990s'**
  String get deskSceneComputer;

  /// Name of a scene of the desk page.
  ///
  /// In en, this message translates to:
  /// **'Neon night'**
  String get deskSceneNeon;

  /// Name of a scene of the desk page.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get deskSceneCalm;

  /// On the little screen of the scene Computer, 1990s while the song plays. Short.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get deskPlaying;

  /// On the little screen of the scene Computer, 1990s while the song is paused. Short.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get deskPaused;

  /// Under the left knob of the scene Old radio, as printed on an old radio: the knob points left for off and right for on. Very short.
  ///
  /// In en, this message translates to:
  /// **'OFF · ON'**
  String get deskRadioOffOn;

  /// Under the right knob of the scene Old radio, as printed on an old radio: turning it moves through the song. Very short.
  ///
  /// In en, this message translates to:
  /// **'TUNE'**
  String get deskRadioTune;

  /// On a key of the record player in the scene Record player: it starts and stops the record. Shown in capitals. Short.
  ///
  /// In en, this message translates to:
  /// **'Start · Stop'**
  String get deskStartStop;

  /// File size from 1 GB on, with one decimal: “4.2 GB”.
  ///
  /// In en, this message translates to:
  /// **'{gigabytes} GB'**
  String backupSizeGb(String gigabytes);

  /// Backup page: switch above “Back up now”. On: the backup also holds all music files.
  ///
  /// In en, this message translates to:
  /// **'Include your songs'**
  String get fullBackupSwitch;

  /// Under the switch “Include your songs”. The quoted words are the button's (backupNow). size: “4.2 GB”.
  ///
  /// In en, this message translates to:
  /// **'“Back up now” also saves every song in your library, in its folders. About {size}. Automatic backups never hold songs.'**
  String fullBackupSwitchSubtitle(String size);

  /// Note on the Backup page while “Include your songs” is on.
  ///
  /// In en, this message translates to:
  /// **'Your songs and their lyrics files (.lrc) are copied into the backup. The files on your phone stay as they are. When you restore, lyrics files come back only in Music and Download.'**
  String get fullBackupMusicCopied;

  /// Title of the card while a backup with all songs is made.
  ///
  /// In en, this message translates to:
  /// **'Backing up your songs'**
  String get fullBackupRunningTitle;

  /// In the card “Backing up your songs”.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} songs · {percent}%. You can close the app.'**
  String fullBackupRunningBody(int done, int total, int percent);

  /// Message after a backup with all songs.
  ///
  /// In en, this message translates to:
  /// **'Backed up with {count, plural, =1{1 song} other{{count} songs}} to {folder}/{fileName}'**
  String fullBackupSavedSnack(int count, String folder, String fileName);

  /// Title of the sheet with the songs that could not be read, and the message about it on other pages.
  ///
  /// In en, this message translates to:
  /// **'Backup saved, but {count, plural, =1{1 song is} other{{count} songs are}} missing from it'**
  String fullBackupLeftOutTitle(int count);

  /// Above the list of songs that are missing from the backup.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Suzu couldn’t read this song. Don’t delete it from your phone.} other{Suzu couldn’t read these songs. Don’t delete them from your phone.}}'**
  String fullBackupLeftOutBody(int count);

  /// Red card on the Backup page.
  ///
  /// In en, this message translates to:
  /// **'Not enough room'**
  String get fullBackupNoRoomTitle;

  /// In the card “Not enough room”. needed and free: “4.2 GB”.
  ///
  /// In en, this message translates to:
  /// **'The backup needs {needed}. {folder} has {free} free. Nothing was saved.'**
  String fullBackupNoRoomBody(String needed, String folder, String free);

  /// In the card “Not enough room”, when the storage does not say how much is free.
  ///
  /// In en, this message translates to:
  /// **'The backup needs {needed}. {folder} has less free. Nothing was saved.'**
  String fullBackupNoRoomUnknownBody(String needed, String folder);

  /// Red card on the Backup page.
  ///
  /// In en, this message translates to:
  /// **'This SD card can’t hold a file this big'**
  String get fullBackupCardLimitTitle;

  /// In the card “This SD card can’t hold a file this big”.
  ///
  /// In en, this message translates to:
  /// **'Its format allows files up to 4 GB; this backup needs {needed}. Choose a folder on your phone.'**
  String fullBackupCardLimitBody(String needed);

  /// Red card on the Backup page.
  ///
  /// In en, this message translates to:
  /// **'The backup with your songs failed'**
  String get fullBackupFailedTitle;

  /// In the card “The backup with your songs failed”.
  ///
  /// In en, this message translates to:
  /// **'Your earlier backups and your songs are fine.'**
  String get fullBackupFailedBody;

  /// In the card “The backup with your songs failed”.
  ///
  /// In en, this message translates to:
  /// **'Suzu can’t save to {folder}. The folder may have been deleted, or the SD card taken out. Your songs are fine.'**
  String fullBackupFolderGoneBody(String folder);

  /// In the card “The backup with your songs failed”.
  ///
  /// In en, this message translates to:
  /// **'Suzu couldn’t read any of your songs, so nothing was saved. If they are on an SD card, check that it is in your phone.'**
  String get fullBackupNoSongReadableBody;

  /// Red card on the Backup page: Android or the end of the app stopped the work.
  ///
  /// In en, this message translates to:
  /// **'The backup with your songs was cut off'**
  String get fullBackupCutOffTitle;

  /// In the card “The backup with your songs was cut off”, above the button “Back up now”.
  ///
  /// In en, this message translates to:
  /// **'Make it again.'**
  String get fullBackupCutOffBody;

  /// Message at the next start of the app.
  ///
  /// In en, this message translates to:
  /// **'The backup with your songs was cut off. Make it again.'**
  String get fullBackupCutOffSnack;

  /// Message after Stop.
  ///
  /// In en, this message translates to:
  /// **'Backup stopped. Nothing was saved.'**
  String get fullBackupStoppedSnack;

  /// Message after “Back up now” with “Include your songs” on.
  ///
  /// In en, this message translates to:
  /// **'No songs to back up yet. Your library is empty.'**
  String get fullBackupNoSongsSnack;

  /// Button of a message on another page about a backup with songs: opens the Backup page.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get fullBackupShow;

  /// A backup with all songs in the list of backups. when: “Today, 14:48”.
  ///
  /// In en, this message translates to:
  /// **'{when} · With songs'**
  String fullBackupRowTitle(String when);

  /// Title of the card about the songs of a backup, in “Restore this backup?”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String songRestoreConfirmSongs(int count);

  /// In the card with the number of songs in a backup. size: “4.0 GB”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No song is added to your phone.} =1{1 is added to your phone ({size}).} other{{count} are added to your phone ({size}).}}'**
  String songRestoreConfirmAdded(int count, String size);

  /// After “610 are added to your phone (4.0 GB).”
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 is here already.} other{{count} are here already.}}'**
  String songRestoreConfirmHere(int count);

  /// In the card with the number of songs in a backup.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 has another file in its place. That file stays, and the song is left out.} other{{count} have another file in their place. That file stays, and the song is left out.}}'**
  String songRestoreConfirmInTheWay(int count);

  /// In the card with the number of songs in a backup. The Music folder is the phone’s folder “Music”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 goes to the Music folder, because Android doesn’t let apps write to its old folder.} other{{count} go to the Music folder, because Android doesn’t let apps write to their old folder.}}'**
  String songRestoreConfirmToMusic(int count);

  /// In the card with the number of songs in a backup.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 can’t be restored: it is damaged, or not a song.} other{{count} can’t be restored: they are damaged, or not songs.}}'**
  String songRestoreConfirmNotRestorable(int count);

  /// In the card with the number of songs in a backup.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more song is missing from the backup: Suzu couldn’t read it when the backup was made.} other{{count} more songs are missing from the backup: Suzu couldn’t read them when the backup was made.}}'**
  String songRestoreConfirmNeverInBackup(int count);

  /// In the card with the number of songs in a backup.
  ///
  /// In en, this message translates to:
  /// **'A part of this backup is damaged, so the song analysis or the chords in it may not come back.'**
  String get songRestoreConfirmDamagedParts;

  /// After the bold sentence “This replaces your current playlists…”, when the backup has songs in it.
  ///
  /// In en, this message translates to:
  /// **'None of your music files is changed or deleted. The app backs up how things are now first, so you can go back.'**
  String get songRestoreWarningRest;

  /// In a yellow card with the number of songs in the backup, on Android 7 to 9.
  ///
  /// In en, this message translates to:
  /// **'This Android version doesn’t let Suzu add songs. Unzip the file into your Music folder first, then restore it here.'**
  String get songRestoreOldAndroidBody;

  /// Sheet after picking a backup with songs from a cloud app.
  ///
  /// In en, this message translates to:
  /// **'Save this file to your phone first'**
  String get songRestoreCloudTitle;

  /// Under “Save this file to your phone first”.
  ///
  /// In en, this message translates to:
  /// **'Suzu can’t read a backup with songs straight from a cloud app.'**
  String get songRestoreCloudBody;

  /// Sheet after picking a backup with songs while the app may not see the music on the phone.
  ///
  /// In en, this message translates to:
  /// **'Suzu needs music access first'**
  String get songRestoreAccessTitle;

  /// Under “Suzu needs music access first”.
  ///
  /// In en, this message translates to:
  /// **'Then it can see which songs of this backup are on your phone already.'**
  String get songRestoreAccessBody;

  /// Sheet before a restore starts, or when the phone filled up during it.
  ///
  /// In en, this message translates to:
  /// **'Not enough room for the songs'**
  String get songRestoreNoRoomTitle;

  /// needed and free: “4.2 GB”.
  ///
  /// In en, this message translates to:
  /// **'They need {needed}; your phone has {free} free.'**
  String songRestoreNoRoomBody(String needed, String free);

  /// When the phone doesn’t say how much is free. needed: “4.2 GB”.
  ///
  /// In en, this message translates to:
  /// **'They need {needed}; your phone has less free.'**
  String songRestoreNoRoomUnknownBody(String needed);

  /// Button of the sheet “Not enough room for the songs”.
  ///
  /// In en, this message translates to:
  /// **'Restore without songs'**
  String get songRestoreWithoutSongs;

  /// Message after tapping Restore or “Back up now”.
  ///
  /// In en, this message translates to:
  /// **'A backup or restore is still running. Try again when it is done.'**
  String get songRestoreBusySnack;

  /// Title of the sheet, and of the card on the page, while songs are restored.
  ///
  /// In en, this message translates to:
  /// **'Bringing back your songs'**
  String get songRestoreRunningTitle;

  /// Under “Bringing back your songs”: numbers of songs.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String songRestoreRunningBody(int done, int total);

  /// Under “Bringing back your songs” when no song has to be added, and under “Restoring your playlists…”.
  ///
  /// In en, this message translates to:
  /// **'Suzu checks which songs are here.'**
  String get songRestoreCheckingBody;

  /// Under the progress bar, while songs are restored.
  ///
  /// In en, this message translates to:
  /// **'You can close this or leave the app. Suzu goes on.'**
  String get songRestoreRunningNote;

  /// Title of the sheet once the songs are back.
  ///
  /// In en, this message translates to:
  /// **'Restoring your playlists…'**
  String get songRestoreFinishingTitle;

  /// Under the progress bar of “Restoring your playlists…”.
  ///
  /// In en, this message translates to:
  /// **'This can take a minute. Keep Suzu open.'**
  String get songRestoreFinishingNote;

  /// Message after “Stop”.
  ///
  /// In en, this message translates to:
  /// **'Restore stopped. The songs added so far stay on your phone.'**
  String get songRestoreStoppedSnack;

  /// Message after “Stop” when no song was added yet.
  ///
  /// In en, this message translates to:
  /// **'Restore stopped. Nothing was changed.'**
  String get songRestoreStoppedNothingSnack;

  /// Sheet when a restore ended because the backup went away.
  ///
  /// In en, this message translates to:
  /// **'Suzu can’t read the backup any more'**
  String get songRestoreFileGoneTitle;

  /// Under “Suzu can’t read the backup any more”.
  ///
  /// In en, this message translates to:
  /// **'It may have been moved or deleted, or the SD card taken out.'**
  String get songRestoreFileGoneBody;

  /// Sheet when Android ended the app during a restore.
  ///
  /// In en, this message translates to:
  /// **'The restore was cut off'**
  String get songRestoreCutOffTitle;

  /// Under “The restore was cut off”.
  ///
  /// In en, this message translates to:
  /// **'Android closed Suzu before all songs were back.'**
  String get songRestoreCutOffBody;

  /// Sheet when a restore of songs failed.
  ///
  /// In en, this message translates to:
  /// **'Suzu couldn’t bring back all songs'**
  String get songRestoreFailedTitle;

  /// Under “Suzu couldn’t bring back all songs”.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while the songs were copied.'**
  String get songRestoreFailedBody;

  /// Under “Not enough room for the songs” when the phone filled up during the restore. Also a message at the bottom when a backup can’t be opened because the phone is full.
  ///
  /// In en, this message translates to:
  /// **'Your phone is full now. Make some room first.'**
  String get songRestoreFilledUpBody;

  /// After the reason why a restore of songs ended early.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song was added and stays on your phone.} other{{count} songs were added and stay on your phone.}}'**
  String songRestoreAddedStay(int count);

  /// Title of the card with a tick when a restore of songs did not finish.
  ///
  /// In en, this message translates to:
  /// **'Your playlists were not changed'**
  String get songRestorePlaylistsSafeTitle;

  /// Under “Your playlists were not changed”.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup again to go on. Songs that are here already are skipped.'**
  String get songRestoreAgainBody;

  /// Sheet and message when the app was closed between bringing back the songs and the playlists.
  ///
  /// In en, this message translates to:
  /// **'Your songs are back. Restore your playlists too?'**
  String get songRestoreWaitTitle;

  /// Under “Your songs are back. Restore your playlists too?”. when: “yesterday, 11:07”.
  ///
  /// In en, this message translates to:
  /// **'From the backup of {when}'**
  String songRestoreWaitFrom(String when);

  /// Button: the playlists of the backup are not restored. Final.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get songRestoreNotNow;

  /// Note in the sheet “Your songs are back. Restore your playlists too?”.
  ///
  /// In en, this message translates to:
  /// **'With “Not now” you can still open the backup again later.'**
  String get songRestoreNotNowNote;

  /// Sheet with a list of songs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Suzu can’t find 1 of the restored songs yet} other{Suzu can’t find {count} of the restored songs yet}}'**
  String songRestoreMissingTitle(int count);

  /// Under “Suzu can’t find 3 of the restored songs yet”.
  ///
  /// In en, this message translates to:
  /// **'Your playlists were not changed.'**
  String get songRestoreMissingBody;

  /// Note under the list of songs that can’t be found yet.
  ///
  /// In en, this message translates to:
  /// **'Android may need a little longer to list new songs. If you deleted them, tap “Restore anyway”.'**
  String get songRestoreMissingNote;

  /// Button: restore the playlists without the songs that can’t be found.
  ///
  /// In en, this message translates to:
  /// **'Restore anyway'**
  String get songRestoreAnyway;

  /// Sheet and message when the playlists could not be restored.
  ///
  /// In en, this message translates to:
  /// **'Your songs are back. Your playlists were not changed'**
  String get songRestoreNotFinishedTitle;

  /// Reason under “Your songs are back. Your playlists were not changed”.
  ///
  /// In en, this message translates to:
  /// **'Suzu isn’t allowed to see your music. Allow music access to go on.'**
  String get songRestoreNoAccessReason;

  /// Reason under “Your songs are back. Your playlists were not changed”.
  ///
  /// In en, this message translates to:
  /// **'Suzu couldn’t check the music on your phone.'**
  String get songRestoreScanReason;

  /// Reason under “Your songs are back. Your playlists were not changed”.
  ///
  /// In en, this message translates to:
  /// **'Suzu couldn’t read the playlists it kept. If trying again doesn’t help, open the backup again. Songs that are here already are skipped.'**
  String get songRestoreUnreadableReason;

  /// Reason under “Your songs are back. Your playlists were not changed”.
  ///
  /// In en, this message translates to:
  /// **'Suzu couldn’t save them. Your phone may be full.'**
  String get songRestoreNotSavedReason;

  /// Note when the playlists could not be restored now.
  ///
  /// In en, this message translates to:
  /// **'The playlists stay ready. Suzu asks again when you open Restore from backup.'**
  String get songRestoreStillThereNote;

  /// Button that closes the sheet; the playlists can be restored later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get songRestoreLater;

  /// Under “Backup restored” when the backup’s name is not known. when: “yesterday, 11:07”.
  ///
  /// In en, this message translates to:
  /// **'From {when}'**
  String songRestoreDoneFrom(String when);

  /// Row in the list “What came back”.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get songRestoreSongsRow;

  /// Value of the row “Songs”: numbers of songs.
  ///
  /// In en, this message translates to:
  /// **'{count} added, {here} here already'**
  String songRestoreSongsAdded(int count, int here);

  /// Note in “Backup restored”.
  ///
  /// In en, this message translates to:
  /// **'None of your music files was changed.'**
  String get songRestoreFilesNotChanged;

  /// Heading above the songs of a backup that did not come back.
  ///
  /// In en, this message translates to:
  /// **'Left out'**
  String get songRestoreLeftOutHeader;

  /// Why a song was left out.
  ///
  /// In en, this message translates to:
  /// **'It is damaged in the backup'**
  String get songRestoreReasonDamaged;

  /// Under a song in the list “Left out” of “Backup restored”: the song is not in the backup.
  ///
  /// In en, this message translates to:
  /// **'Suzu couldn’t read it when the backup was made'**
  String get songRestoreReasonNeverInBackup;

  /// Why something in the backup was left out.
  ///
  /// In en, this message translates to:
  /// **'It isn’t a song'**
  String get songRestoreReasonNoSong;

  /// Why a song was left out.
  ///
  /// In en, this message translates to:
  /// **'This version of Suzu can’t restore it'**
  String get songRestoreReasonNotSupported;

  /// Why a song was left out.
  ///
  /// In en, this message translates to:
  /// **'Another file is in its place'**
  String get songRestoreReasonInTheWay;

  /// Why a song was left out.
  ///
  /// In en, this message translates to:
  /// **'Android didn’t save it'**
  String get songRestoreReasonWriteFailed;

  /// Why a song was left out.
  ///
  /// In en, this message translates to:
  /// **'Suzu couldn’t find it on your phone'**
  String get songRestoreReasonNotFound;

  /// Heading above the music folders that a restore switched on.
  ///
  /// In en, this message translates to:
  /// **'Folders switched on'**
  String get songRestoreFoldersHeader;

  /// Under “Folders switched on”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Restored songs are in this folder, so Suzu shows its music now.} other{Restored songs are in these folders, so Suzu shows their music now.}}'**
  String songRestoreFoldersBody(int count);

  /// Under the name of a folder.
  ///
  /// In en, this message translates to:
  /// **'You had switched this folder off. It is on again.'**
  String get songRestoreFolderWasOff;

  /// Heading above songs that a restore put in another folder than before.
  ///
  /// In en, this message translates to:
  /// **'Now in the Music folder'**
  String get songRestoreMovedHeader;

  /// Under “Now in the Music folder”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Android doesn’t let apps write to the old folder of this song.} other{Android doesn’t let apps write to the old folder of these songs.}}'**
  String songRestoreMovedBody(int count);

  /// Note in “Backup restored”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song is on your phone, but not in your library: Android doesn’t count its folder as music (for example Ringtones).} other{{count} songs are on your phone, but not in your library: Android doesn’t count their folder as music (for example Ringtones).}}'**
  String songRestoreHiddenNote(int count);

  /// Note in “Backup restored”.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song is in a folder that you switched off, so it isn’t in your library. You can change that in Settings › Music folders.} other{{count} songs are in folders that you switched off, so they aren’t in your library. You can change that in Settings › Music folders.}}'**
  String songRestoreFolderOffNote(int count);

  /// Message after “Undo restore”.
  ///
  /// In en, this message translates to:
  /// **'Back to how things were. The songs that were added stay on your phone.'**
  String get songRestoreUndoneSnack;

  /// Sheet 'Chord progression' and its card in Song info, above the progressions, when they repeat but do not fit the key. {key}: the key that the numbers count from; it follows Pitch and the capo, as the chords do.
  ///
  /// In en, this message translates to:
  /// **'The same chords repeat, but not all of them fit the song’s key, {key}. The key may be wrong, so the numbers may be off.'**
  String chordProgressionKeyUnsure(String key);

  /// Page Chord progressions, under the numbers of a progression: the same one with more or other chords.
  ///
  /// In en, this message translates to:
  /// **'Also {numbers}'**
  String progressionsPageAlso(String numbers);

  /// Switch in Settings › Playback, under “Starting and stopping”: song, place in the song, repeat and queue come back after the user closed the app. Off by default.
  ///
  /// In en, this message translates to:
  /// **'Keep the queue'**
  String get playbackKeepQueue;

  /// Under the switch “Keep the queue”.
  ///
  /// In en, this message translates to:
  /// **'When you close Suzu or restart your phone, your song and queue are there again next time, paused.'**
  String get playbackKeepQueueSubtitle;

  /// Tooltip and screen-reader label of the − button beside the Pitch slider: one small step (0.1 semitones) down.
  ///
  /// In en, this message translates to:
  /// **'Pitch down'**
  String get speedPitchPitchDown;

  /// As speedPitchPitchDown, for the + button: one small step up.
  ///
  /// In en, this message translates to:
  /// **'Pitch up'**
  String get speedPitchPitchUp;

  /// Sheet 'Chord progression' and its card in Song info, under the numbers of a loop that is none of those on the page 'Chord progressions'. Others without a name say 'No name'.
  ///
  /// In en, this message translates to:
  /// **'This song’s own loop. It isn’t in the list of chord progressions.'**
  String get chordProgressionOnlyThisSongs;

  /// Page Chord progressions: the first of the genre buttons at the top (All, Pop, Jazz …). On when no genre is picked; a tap switches the picked genres off.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get progressionsPageAllGenres;

  /// Screen reader, page Chord progressions: the name of the row of genre buttons.
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get progressionsPageGenres;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'hi',
    'id',
    'ja',
    'ko',
    'pt',
    'ru',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'hi':
      return AppLocalizationsHi();
    case 'id':
      return AppLocalizationsId();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
