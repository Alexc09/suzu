// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Music player';

  @override
  String get wordmarkPlaceholder => 'Name TBD';

  @override
  String get navHome => 'Home';

  @override
  String get navLibrary => 'Library';

  @override
  String get navPlaylists => 'Playlists';

  @override
  String get navSearch => 'Search';

  @override
  String get topBarStats => 'Your stats';

  @override
  String get topBarSettings => 'Settings';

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
  String placeholderScreen(String screen) {
    return 'The $screen screen comes here.';
  }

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
    return '$_temp0 · $singingCount with singing';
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
  String get undo => 'Undo';

  @override
  String get loading => 'Loading';

  @override
  String get sheetDragHandle => 'Drag down to close';
}
