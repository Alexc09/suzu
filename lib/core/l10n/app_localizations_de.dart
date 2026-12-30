// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Suzu';

  @override
  String get navHome => 'Start';

  @override
  String get navLibrary => 'Bibliothek';

  @override
  String get navPlaylists => 'Playlists';

  @override
  String get navSearch => 'Suche';

  @override
  String get topBarSettings => 'Einstellungen';

  @override
  String get topBarMenuStats => 'Statistiken';

  @override
  String get topBarMore => 'Weitere Optionen';

  @override
  String get topBarRescanStarted => 'Musikordner werden geprüft…';

  @override
  String get back => 'Zurück';

  @override
  String get close => 'Schließen';

  @override
  String get moreOptions => 'Weitere Optionen';

  @override
  String get pageSettings => 'Einstellungen';

  @override
  String get pageStats => 'Deine Statistiken';

  @override
  String get unknownArtist => 'Unbekannter Künstler';

  @override
  String get unknownAlbum => 'Unbekanntes Album';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
      zero: 'Keine Songs',
    );
    return '$_temp0';
  }

  @override
  String mixMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount Songs',
      one: '1 Song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount mit Gesang',
      zero: 'kein Gesang',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get mixMoodCalm => 'Ruhig';

  @override
  String get mixMoodEnergetic => 'Energiegeladen';

  @override
  String get mixOnHome => 'Auf der Startseite';

  @override
  String aiTagSure(String styles) {
    return 'Klingt nach: $styles';
  }

  @override
  String aiTagMaybe(String styles) {
    return 'Vielleicht $styles';
  }

  @override
  String get aiTagUnsure => 'Stil: unsicher';

  @override
  String aiTagFixedByYou(String styles) {
    return 'Klingt nach: $styles. Von dir korrigiert';
  }

  @override
  String songMoreFor(String title) {
    return 'Mehr zu $title';
  }

  @override
  String get songNowPlaying => 'Läuft gerade';

  @override
  String get miniPlayerOpen => '„Läuft gerade“ öffnen';

  @override
  String get play => 'Abspielen';

  @override
  String get pause => 'Pause';

  @override
  String get next => 'Nächster Song';

  @override
  String get previous => 'Vorheriger Song';

  @override
  String get undoFailed => 'Rückgängig nicht möglich.';

  @override
  String get undoTryAgain => 'Erneut versuchen';

  @override
  String get saveFailed => 'Speichern nicht möglich. Es wurde nichts geändert.';

  @override
  String get soundSaveFailed =>
      'Speichern nicht möglich. Suzu vergisst diese Änderung vielleicht beim Schließen.';

  @override
  String get undo => 'Rückgängig';

  @override
  String get loading => 'Wird geladen';

  @override
  String get sheetDragHandle => 'Zum Schließen nach unten ziehen';

  @override
  String get libraryTabSongs => 'Songs';

  @override
  String get libraryTabAlbums => 'Alben';

  @override
  String get libraryTabArtists => 'Künstler';

  @override
  String get libraryTabFolders => 'Ordner';

  @override
  String get libraryTabStyles => 'Stile';

  @override
  String librarySongsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$shown von $total Songs',
      one: '$shown von 1 Song',
    );
    return '$_temp0';
  }

  @override
  String librarySortButtonLabel(String choice) {
    return 'Sortierung: $choice. Ändern';
  }

  @override
  String librarySortChoice(String key, String direction) {
    return '$key · $direction';
  }

  @override
  String get librarySortSheetTitle => 'Songs sortieren';

  @override
  String get librarySortTitle => 'Titel';

  @override
  String get librarySortTitleHint => 'Der Name des Songs';

  @override
  String get librarySortArtist => 'Künstler';

  @override
  String get librarySortArtistHint => 'Songs ohne Künstler stehen am Ende';

  @override
  String get librarySortAlbum => 'Album';

  @override
  String get librarySortAlbumHint => 'Songs ohne Album stehen am Ende';

  @override
  String get librarySortDateAdded => 'Hinzugefügt am';

  @override
  String get librarySortDateAddedHint => 'Wann die Datei aufs Handy kam';

  @override
  String get librarySortYear => 'Erscheinungsjahr';

  @override
  String librarySortYearHint(int withYear, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Songs haben',
      one: '1 Song hat',
    );
    return '$withYear von $_temp0 ein Jahr in den Tags. Der Rest steht am Ende.';
  }

  @override
  String get librarySortLength => 'Länge';

  @override
  String get librarySortLengthHint => 'Wie lang jeder Song ist';

  @override
  String get librarySortOrder => 'Reihenfolge';

  @override
  String get librarySortAToZ => 'A bis Z';

  @override
  String get librarySortZToA => 'Z bis A';

  @override
  String get librarySortOldestFirst => 'Älteste zuerst';

  @override
  String get librarySortNewestFirst => 'Neueste zuerst';

  @override
  String get librarySortShortestFirst => 'Kürzeste zuerst';

  @override
  String get librarySortLongestFirst => 'Längste zuerst';

  @override
  String get libraryDone => 'Fertig';

  @override
  String get libraryNoYear => 'Ohne Jahr';

  @override
  String get libraryFilter => 'Filtern';

  @override
  String libraryFilterOn(int count) {
    return 'Filter, $count aktiv';
  }

  @override
  String libraryFilterRemove(String name) {
    return 'Filter $name entfernen';
  }

  @override
  String get libraryFilterClearAll => 'Alle löschen';

  @override
  String get libraryFiltersCleared => 'Filter gelöscht';

  @override
  String get libraryFilterEmptyTitle => 'Keine Songs passen zu diesen Filtern';

  @override
  String get libraryFilterEmptyText => 'Entferne oben einen Filter oder lösche alle.';

  @override
  String get libraryFilterClearFilters => 'Filter löschen';

  @override
  String get libraryFilterSheetTitle => 'Songs filtern';

  @override
  String get libraryFilterSheetSubtitle =>
      'In einer Gruppe genügt eine deiner Auswahlmöglichkeiten. Über Gruppen hinweg muss alles passen.';

  @override
  String get libraryFilterAnalysingNote =>
      'Nur die bisher analysierten Songs haben Stil, Stimmung, Tempo und andere Tags. Die übrigen kommen dazu, wenn die Analyse fertig ist.';

  @override
  String get libraryFilterName => 'Name';

  @override
  String get libraryFilterNameHint => 'Titel oder Künstler';

  @override
  String get libraryFilterNameLabel => 'Titel oder Künstler enthält';

  @override
  String libraryFilterNameChip(String name) {
    return '„$name“';
  }

  @override
  String get libraryFilterAnyTime => 'Jederzeit';

  @override
  String get libraryFilterThisYear => 'Dieses Jahr';

  @override
  String get libraryFilterLastYear => 'Letztes Jahr';

  @override
  String libraryFilterYearAndOlder(String year) {
    return '$year und älter';
  }

  @override
  String get libraryFilterAddedThisYear => 'Dieses Jahr hinzugefügt';

  @override
  String get libraryFilterAddedLastYear => 'Letztes Jahr hinzugefügt';

  @override
  String libraryFilterAddedYear(String year) {
    return '$year hinzugefügt';
  }

  @override
  String libraryFilterAddedYearAndOlder(String year) {
    return '$year und früher hinzugefügt';
  }

  @override
  String get libraryFilterRating => 'Bewertung';

  @override
  String get libraryFilterRatingGroup => 'Bewertung, mindestens';

  @override
  String get libraryFilterRatingAny => 'Jede Bewertung';

  @override
  String libraryFilterStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: 'Ab $stars Sternen',
      one: 'Ab 1 Stern',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterFiveStars => '5 Sterne';

  @override
  String libraryFilterRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
      zero: 'keine Songs',
    );
    return ' · $_temp0';
  }

  @override
  String get libraryFilterRatingNone =>
      'Hier gibt es noch keine bewerteten Songs. Vergib Sterne in den Songinfos.';

  @override
  String get libraryFilterStyle => 'Stil';

  @override
  String get libraryFilterFindStyle => 'Stil suchen';

  @override
  String libraryFilterStyleNote(int shown, int total) {
    return 'Die $shown größten von $total Stilen. Tippe, um die übrigen zu finden.';
  }

  @override
  String get libraryFilterKeepTyping => 'Tippe weiter, um mehr zu sehen.';

  @override
  String libraryFilterNoStyle(String query) {
    return 'Kein Stil hat „$query“ im Namen.';
  }

  @override
  String get libraryFilterLanguage => 'Gesungene Sprache';

  @override
  String get libraryFilterVoice => 'Stimme';

  @override
  String get libraryFilterVocals => 'Mit Gesang';

  @override
  String get libraryFilterInstrumental => 'Instrumental';

  @override
  String moodName(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'Entspannt',
      'happy': 'Fröhlich',
      'sad': 'Traurig',
      'aggressive': 'Aggressiv',
      'party': 'Party',
      'other': 'Akustisch',
    });
    return '$_temp0';
  }

  @override
  String moodNameLower(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'entspannt',
      'happy': 'fröhlich',
      'sad': 'traurig',
      'aggressive': 'aggressiv',
      'party': 'Party',
      'other': 'akustisch',
    });
    return '$_temp0';
  }

  @override
  String get libraryFilterMood => 'Stimmung';

  @override
  String get libraryFilterTempo => 'Tempo';

  @override
  String get libraryTempoAny => 'Jedes Tempo';

  @override
  String libraryTempoUnder(int bpm) {
    return 'Unter $bpm BPM';
  }

  @override
  String libraryTempoAndUp(int bpm) {
    return 'Ab $bpm BPM';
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
  String get libraryTempoSlow => 'Langsam';

  @override
  String get libraryTempoMedium => 'Mittel';

  @override
  String get libraryTempoFast => 'Schnell';

  @override
  String libraryTempoPresetUnder(int bpm) {
    return 'unter $bpm';
  }

  @override
  String libraryTempoPresetRange(int low, int high) {
    return '$low–$high';
  }

  @override
  String libraryTempoPresetAndUp(int bpm) {
    return 'ab $bpm';
  }

  @override
  String libraryFilterShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Songs anzeigen',
      one: 'Den Song anzeigen',
    );
    return '$_temp0';
  }

  @override
  String libraryFilterShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs anzeigen',
      one: '1 Song anzeigen',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterNoMatch => 'Keine passenden Songs';

  @override
  String libraryFolderSummary(int folders, int songs) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders Ordner',
      one: '1 Ordner',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs Songs',
      one: '1 Song',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get libraryMusicRoot => '(Musik-Hauptordner)';

  @override
  String get libraryPlayNext => 'Als Nächstes spielen';

  @override
  String get libraryAddToEndOfQueue => 'Ans Ende der Warteschlange';

  @override
  String get libraryAddToPlaylist => 'Zu Playlist hinzufügen…';

  @override
  String get libraryGoToAlbum => 'Zum Album';

  @override
  String get libraryGoToArtist => 'Zum Künstler';

  @override
  String get libraryLoadError => 'Deine Songs konnten nicht geladen werden.';

  @override
  String get libraryTryAgain => 'Erneut versuchen';

  @override
  String get stylesAnalysingText =>
      'Die Zahlen zeigen die bisher analysierten Songs. Sie wachsen mit der Analyse.';

  @override
  String stylesAnalysisPausedText(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$done von $total Songs fertig. Die Zahlen zeigen die bisher analysierten Songs.',
      zero: 'Die Zahlen zeigen die bisher analysierten Songs.',
    );
    return '$_temp0';
  }

  @override
  String get stylesAnalysisNotRunningText =>
      'Die Analyse läuft nicht, die Zahlen umfassen daher nur diese Songs. Starte sie unter Einstellungen › KI-Funktionen.';

  @override
  String stylesSongsSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bisher $count Songs',
      one: 'Bisher 1 Song',
    );
    return '$_temp0';
  }

  @override
  String get stylesPinned => 'Angeheftet';

  @override
  String get stylesPickLabels => 'Labels wählen';

  @override
  String get stylesNothingPinned =>
      'Nichts angeheftet. Tippe auf „Labels wählen“, um die Stile auszusuchen, die dir wichtig sind.';

  @override
  String stylesLabelMeta(String group, String songs) {
    return '$group · $songs';
  }

  @override
  String get stylesLanguageSung => 'Gesungene Sprache';

  @override
  String get stylesMoreStyles => 'Weitere Stile';

  @override
  String stylesStyleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stile',
      one: '1 Stil',
    );
    return '$_temp0';
  }

  @override
  String stylesShowAll(int count) {
    return 'Alle $count Stile nach Gruppen zeigen';
  }

  @override
  String get stylesShowFewer => 'Weniger zeigen';

  @override
  String get stylesLanguagesSung => 'Gesungene Sprachen';

  @override
  String stylesLanguageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sprachen',
      one: '1 Sprache',
    );
    return '$_temp0';
  }

  @override
  String get stylesHiddenByYou => 'Von dir ausgeblendet';

  @override
  String get stylesShowAgain => 'Wieder zeigen';

  @override
  String stylesShowsAgain(String label) {
    return '$label erscheint wieder unter „Stile“';
  }

  @override
  String get stylesBeforeTitle => 'Stile erscheinen nach der Analyse';

  @override
  String stylesBeforeText(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '0 von $total Songs',
      one: '0 von 1 Song',
    );
    return 'Die App hört sich jeden Song einmal auf deinem Handy an und ordnet ihn Stilen wie J-Pop oder Ambient zu. Sie hat noch nicht angefangen: bisher $_temp0.';
  }

  @override
  String get stylesBeforeStartedText =>
      'Die App hört sich jeden Song einmal auf deinem Handy an und ordnet ihn Stilen wie J-Pop oder Ambient zu. Die ersten erscheinen bald hier.';

  @override
  String get stylesBeforeCheck => 'Songs, Alben, Künstler und Ordner funktionieren wie gewohnt.';

  @override
  String get stylesMoveUp => 'Nach oben';

  @override
  String get stylesMoveDown => 'Nach unten';

  @override
  String stylesDragHandle(String label) {
    return '$label verschieben';
  }

  @override
  String get stylesPickerSubtitle =>
      'Angeheftete Labels stehen auf dem Tab „Stile“ oben. Nur Labels, die deine Songs haben, werden aufgelistet.';

  @override
  String get stylesPickerSearch => 'Stil oder Sprache tippen, z. B. K-Pop';

  @override
  String get stylesPickerFieldLabel => 'Stile und Sprachen suchen';

  @override
  String get stylesPickerMostSongs => 'Meiste Songs';

  @override
  String stylesPickerLabelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Labels',
      one: '1 Label',
    );
    return '$_temp0';
  }

  @override
  String get stylesPickerNoMatchTitle => 'Noch keine Songs mit diesem Label';

  @override
  String get stylesPickerNoMatchText =>
      'Nur Stile und Sprachen, die deine Songs haben, werden aufgelistet.';

  @override
  String get stylesPin => 'Anheften';

  @override
  String get stylesPinToStyles => 'Unter „Stile“ anheften';

  @override
  String get stylesUnpinFromStyles => 'Von „Stile“ lösen';

  @override
  String get stylesHideLabel => 'Dieses Label ausblenden';

  @override
  String stylesHidden(String label) {
    return '$label ist unter „Stile“ ausgeblendet';
  }

  @override
  String stylesTip(String label) {
    return 'Falscher Song hier? Tippe daneben auf ⋮ und dann auf „Nicht $label“.';
  }

  @override
  String stylesNotLabel(String label) {
    return 'Nicht $label';
  }

  @override
  String stylesRemovedFrom(String label) {
    return 'Aus $label entfernt';
  }

  @override
  String get stylesRemovedByYou => 'Von dir entfernt';

  @override
  String stylesYouSaidNot(String label) {
    return 'Du hast gesagt: nicht $label';
  }

  @override
  String get stylesPutBack => 'Wieder hinzufügen';

  @override
  String stylesPutBackIn(String label) {
    return 'Wieder zu $label hinzufügen';
  }

  @override
  String get stylesChangesStay =>
      'Deine Änderungen bleiben. Eine neue Analyse macht sie nie rückgängig.';

  @override
  String get stylesNotStartedTitle => 'Wird analysiert…';

  @override
  String get stylesNotStartedText => 'Songs erscheinen hier, sobald die App sie angehört hat.';

  @override
  String get stylesEmptyText =>
      'Du hast alle herausgenommen. Unten kannst du welche wieder hinzufügen.';

  @override
  String get stylesSortTitle => 'Stile sortieren';

  @override
  String get stylesSortSubtitle => 'Für „Weitere Stile“ auf dem Tab „Stile“';

  @override
  String get stylesSortMost => 'Meiste Songs';

  @override
  String get stylesSortMostHint => 'Größte Stile zuerst';

  @override
  String get stylesSortFewest => 'Wenigste Songs';

  @override
  String get stylesSortFewestHint => 'Kleinste Stile zuerst';

  @override
  String get stylesSortAToZ => 'A bis Z';

  @override
  String get stylesSortAToZHint => 'Nach Name';

  @override
  String get stylesSortFamily => 'Nach Stilfamilie';

  @override
  String get stylesSortFamilyHint => 'Gruppiert, z. B. Pop oder Klassik';

  @override
  String stylesSortButtonLabel(String order) {
    return 'Stile sortieren: $order. Ändern';
  }

  @override
  String stylesShowAllPlain(int count) {
    return 'Alle $count Stile zeigen';
  }

  @override
  String get stylesHoldToHide => 'Halte eine Sprache gedrückt, um sie auszublenden.';

  @override
  String stylesHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '„$label“ ausgeblendet. Die $count Songs bleiben.',
      one: '„$label“ ausgeblendet. Der 1 Song bleibt.',
      zero: '„$label“ ausgeblendet.',
    );
    return '$_temp0';
  }

  @override
  String get stylesEmptyNow => 'Keine Songs hier';

  @override
  String get stylesEmptyYet => 'Noch keine Songs hier';

  @override
  String get mixesAllTitle => 'Alle Klang-Mixe';

  @override
  String mixesInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return 'Deine $_temp0, auf deinem Handy nach Klang gruppiert. Jeder Song ist in einem Mix.';
  }

  @override
  String get mixesOnHomeNow => 'Gerade auf Start';

  @override
  String get mixesMore => 'Weitere Mixe';

  @override
  String get mixesHiddenFromHome => 'Auf der Startseite ausgeblendet';

  @override
  String get mixesShowOnHome => 'Wieder auf der Startseite zeigen';

  @override
  String mixesShowOnHomeLabel(String title) {
    return '$title wieder auf der Startseite zeigen';
  }

  @override
  String mixesShowsOnHomeAgain(String title) {
    return '„$title“ kann wieder auf der Startseite erscheinen';
  }

  @override
  String get mixesFootnote =>
      'Die Startseite wechselt diese je nachdem, was du zuletzt gehört hast, und nach Tageszeit. Spät abends kommen ruhigere Mixe zuerst.';

  @override
  String mixesNamesTitle(String names) {
    return '$names & mehr';
  }

  @override
  String mixesFullTitle(String mood, String names) {
    return '$mood · $names & mehr';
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
    return 'Klingt nach $styles';
  }

  @override
  String mixesGuessLanguage(String language) {
    return 'Meist $language';
  }

  @override
  String mixesGuessStylesAndLanguage(String styles, String language) {
    return 'Klingt nach $styles · meist $language';
  }

  @override
  String mixesPageMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount Songs',
      one: '1 Song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount mit Gesang',
      zero: 'kein Gesang',
    );
    return '$_temp0 · $_temp1 · nach Klang ausgewählt';
  }

  @override
  String get mixesSoundsLike => 'Klingt nach';

  @override
  String get mixesPlay => 'Abspielen';

  @override
  String get mixesPlayNext => 'Als Nächstes spielen';

  @override
  String get mixesAddToEnd => 'Ans Ende der Warteschlange';

  @override
  String get mixesAddedToEnd => 'Ans Ende der Warteschlange gesetzt';

  @override
  String get mixesSongIsPlaying => 'Dieser Song läuft gerade';

  @override
  String get mixesEmptyTitle => 'Noch keine Klang-Mixe';

  @override
  String get mixesEmptyMessage => 'Klang-Mixe erscheinen hier, sobald deine Songs analysiert sind.';

  @override
  String get mixesLoadError => 'Die Klang-Mixe konnten nicht geladen werden';

  @override
  String get mixesTryAgain => 'Erneut versuchen';

  @override
  String get mixesOneTitle => 'Klang-Mix';

  @override
  String get libraryScanFindingSongs => 'Songs werden gesucht…';

  @override
  String get libraryScanSavingChanges => 'Deine Bibliothek wird aktualisiert…';

  @override
  String libraryScanSongsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs gefunden',
      one: '1 Song gefunden',
      zero: 'Keine Songs gefunden',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNewSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Songs hinzugefügt',
      one: '1 neuer Song hinzugefügt',
      zero: 'Keine neuen Songs gefunden',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNoChanges(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return 'Keine Änderungen. $_temp0. Geprüft um $time.';
  }

  @override
  String libraryScanChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return 'Bibliothek aktualisiert. Jetzt $_temp0.';
  }

  @override
  String get libraryScanFailed => 'Deine Musik konnte nicht geprüft werden. Versuch es erneut.';

  @override
  String get libraryScanAccessLostTitle => 'Musikzugriff wurde deaktiviert';

  @override
  String get libraryScanAccessLostMessage =>
      'Android hat ihn deaktiviert, meist nach einem Systemupdate. Bis er wieder da ist, kann die App keine Songs abspielen oder finden.';

  @override
  String get libraryScanTurnBackOn => 'Wieder aktivieren';

  @override
  String get libraryScanTryAgain => 'Erneut versuchen';

  @override
  String get libraryScanRescan => 'Bibliothek neu scannen';

  @override
  String get libraryScanRescanToApply => 'Mit diesen Ordnern neu scannen';

  @override
  String libraryScanFolderRoot(String folder) {
    return 'Songs direkt in $folder';
  }

  @override
  String get libraryScanFolderSeparator => ' › ';

  @override
  String libraryScanFolderSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0';
  }

  @override
  String libraryScanFolderSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 · übersprungen';
  }

  @override
  String libraryScanShowAllFolders(int count) {
    return 'Alle $count Ordner zeigen';
  }

  @override
  String libraryScanFoldersHeader(int count) {
    return 'Ordner · $count';
  }

  @override
  String get libraryScanNoFoldersTitle => 'Keine Musik gefunden';

  @override
  String get libraryScanNoFoldersMessage =>
      'Auf diesem Handy sind noch keine Songs. Kopiere Musik in den Ordner „Music“ oder „Download“ und versuch es erneut.';

  @override
  String get libraryScanFoldersFailed => 'Deine Ordner konnten nicht aufgelistet werden.';

  @override
  String get libraryScanFoldersPageTitle => 'Musikordner';

  @override
  String libraryScanSummaryLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Songs in deiner Bibliothek',
      one: 'Song in deiner Bibliothek',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummaryAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Aus allen $count Ordnern. Entferne den Haken bei einem Ordner, um seine Songs wegzulassen.',
      one: 'Aus 1 Ordner.',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummarySkipped(int folderCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: '$folderCount Ordner',
      one: '1 Ordner',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount Songs',
      one: '1 Song',
    );
    String _temp2 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: 'Ihre Songs bleiben',
      one: 'Seine Songs bleiben',
    );
    return 'Übersprungen: $_temp0 mit $_temp1. $_temp2 außerhalb der App, werden aber nicht gelöscht.';
  }

  @override
  String get libraryScanTickAll => 'Alle Ordner anhaken';

  @override
  String get libraryScanNoFolderTicked => 'Hake mindestens einen Ordner an.';

  @override
  String libraryScanSongsAfterRescan(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 nach einem Scan mit diesen Ordnern.';
  }

  @override
  String get libraryScanLeaveTitle => 'Mit diesen Ordnern neu scannen?';

  @override
  String libraryScanLeaveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 nach dem Scan. „Verwerfen“ lässt deine Bibliothek, wie sie ist.';
  }

  @override
  String get libraryScanLeaveRescan => 'Neu scannen';

  @override
  String get libraryScanLeaveDiscard => 'Verwerfen';

  @override
  String get musicPlacesHeader => 'Hier nach Musik suchen';

  @override
  String musicPlacesInternalSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return 'Interner Speicher · $_temp0';
  }

  @override
  String get musicPlacesInternalNone => 'Interner Speicher · keine Songs gefunden';

  @override
  String get musicPlacesNoneYet => 'Noch keine Songs gefunden';

  @override
  String musicPlacesStop(String name) {
    return 'Nicht mehr in $name suchen';
  }

  @override
  String get musicPlacesAdd => 'Ordner hinzufügen';

  @override
  String get musicPlacesAddHint => 'Zum Beispiel ein Ordner auf einer SD-Karte';

  @override
  String musicPlacesAddBack(String name) {
    return '$name wieder hinzufügen';
  }

  @override
  String musicPlacesBackSnack(String name) {
    return '$name wird wieder durchsucht.';
  }

  @override
  String musicPlacesStoppedAnnounce(String name) {
    return '$name wird nicht mehr durchsucht. Schaltfläche „Rückgängig“ verfügbar.';
  }

  @override
  String musicPlacesUndoLabel(String name) {
    return 'Rückgängig: wieder in $name suchen';
  }

  @override
  String get musicPlacesDownloadOff =>
      '„Download“ steht nicht auf der Liste, und Androids Ordnerauswahl kann ihn nicht wählen. Füge ihn hier wieder hinzu oder wähle einen anderen Ordner.';

  @override
  String get musicPlacesMusicOffLine =>
      '„Music“ steht nicht auf der Liste. Füge ihn hier wieder hinzu oder wähle einen anderen Ordner.';

  @override
  String get musicPlacesBothOff =>
      '„Music“ und „Download“ stehen nicht auf der Liste, und Androids Ordnerauswahl kann „Download“ nicht wählen. Füge sie hier wieder hinzu oder wähle einen anderen Ordner.';

  @override
  String get musicPlacesChooseFolder => 'Ordner wählen';

  @override
  String get musicPlacesMusicOff =>
      'Die App sucht jetzt nicht in „Music“, daher fehlen dessen Songs. Sie werden nicht gelöscht.';

  @override
  String get musicPlacesNoSongs =>
      'Die App hat an den durchsuchten Orten keine Songs gefunden. Füge den Ordner hinzu, in dem deine Musik liegt.';

  @override
  String musicPlacesAddedSnack(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs gefunden.',
      one: '1 Song gefunden.',
      zero: 'Keine neuen Songs gefunden.',
    );
    return 'Jetzt wird auch $name durchsucht. $_temp0';
  }

  @override
  String musicPlacesAddedSnackFirstStart(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dort $count Songs gefunden.',
      one: 'Dort 1 Song gefunden.',
      zero: 'Dort keine Songs gefunden.',
    );
    return 'Jetzt wird auch $name durchsucht. $_temp0';
  }

  @override
  String musicPlacesStoppedSnack(String name) {
    return '$name wird nicht mehr durchsucht';
  }

  @override
  String musicPlacesAlready(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die App durchsucht $name bereits und hat dort $count Songs gefunden.',
      one: 'Die App durchsucht $name bereits und hat dort 1 Song gefunden.',
      zero: 'Die App durchsucht $name bereits, hat dort aber keine Songs gefunden.',
    );
    return '$_temp0';
  }

  @override
  String get musicPlacesNotSupported =>
      'Dieser Ordner kann nicht verwendet werden. Wähle einen Ordner im Handyspeicher oder auf einer SD-Karte.';

  @override
  String get musicPlacesPickAgain => 'Neu wählen';

  @override
  String get musicPlacesOtherHeader => 'Andere Orte';

  @override
  String get musicPlacesOtherAdd => 'Ordner hinzufügen';

  @override
  String onboardingStepOf(int step, int count) {
    return 'Schritt $step von $count';
  }

  @override
  String get onboardingWelcomeTitle => 'Deine Musik, auf deinem Handy';

  @override
  String get onboardingGetStarted => 'Los geht’s';

  @override
  String get onboardingPermissionTitle => 'Zugriff auf Musik erlauben';

  @override
  String get onboardingAllowAccess => 'Zugriff erlauben';

  @override
  String get onboardingDeniedTitle => 'Musikzugriff ist aus';

  @override
  String get onboardingOpenAppSettings => 'App-Einstellungen öffnen';

  @override
  String get onboardingTryAgain => 'Erneut versuchen';

  @override
  String get onboardingFoldersTitle => 'Musikordner wählen';

  @override
  String get onboardingContinue => 'Weiter';

  @override
  String get onboardingAnalysisTitle => 'Songanalyse';

  @override
  String get onboardingAnalysisQuestion => 'Wann soll sie laufen?';

  @override
  String get onboardingAnalysisStartNow => 'Jetzt starten';

  @override
  String get onboardingAnalysisStartNowHint => 'Läuft im Hintergrund. Am schnellsten beim Laden.';

  @override
  String get onboardingAnalysisWhileCharging => 'Nur beim Laden';

  @override
  String get onboardingAnalysisWhileChargingHint => 'Schont den Akku, dauert aber länger.';

  @override
  String get onboardingAnalysisNotNow => 'Nicht jetzt';

  @override
  String get onboardingAnalysisNotNowHint =>
      'Du kannst sie später unter Einstellungen › KI-Funktionen starten.';

  @override
  String get onboardingAnalysisNotificationsNote =>
      'Nach „Fertig“ fragt Android, ob die App dir Benachrichtigungen senden darf: Dort zeigt die Analyse ihren Fortschritt.';

  @override
  String get onboardingDone => 'Fertig';

  @override
  String get settingsGroupLibrary => 'Bibliothek';

  @override
  String get settingsMusicFolders => 'Musikordner';

  @override
  String get settingsMusicFoldersSubtitle => 'Wähle, welche Ordner gescannt werden';

  @override
  String get settingsRescan => 'Bibliothek neu scannen';

  @override
  String get settingsRescanRunning => 'Deine Musik wird geprüft…';

  @override
  String get settingsRescanAccessLost =>
      'Musikzugriff ist aus. Tippen, um ihn wieder zu aktivieren.';

  @override
  String get settingsRescanFailed =>
      'Deine Musik konnte nicht geprüft werden. Zum Wiederholen tippen.';

  @override
  String get settingsDeleteWithoutAsking => 'Ohne Nachfrage löschen';

  @override
  String get settingsDeleteWithoutAskingOffSubtitle =>
      'Aus. Android fragt vor jedem Löschen und jedem Rückgängigmachen. Erlaube diese App unter „Medienverwaltung“ (Samsung: „Medien verwalten“).';

  @override
  String get settingsDeleteWithoutAskingSuzuAsksSubtitle => 'Aus. Suzu fragt vor jedem Löschen.';

  @override
  String get settingsDeleteWithoutAskingOnSubtitle =>
      'Songs landen ohne Pop-up im Papierkorb des Handys. „Rückgängig“ holt sie trotzdem zurück.';

  @override
  String get settingsDeleteWithoutAskingOpenFailed =>
      'Die Einstellungen konnten nicht geöffnet werden. Öffne die Einstellungen-App und suche nach „Medienverwaltung“ oder „Medien verwalten“.';

  @override
  String get settingsDeleteWithoutAskingTurnedOn =>
      '„Ohne Nachfrage löschen“ ist an. Gelöschte Songs landen weiterhin im Papierkorb des Handys.';

  @override
  String get settingsGroupAi => 'KI-Funktionen';

  @override
  String get settingsAiSwitch => 'Songanalyse und Vorschläge';

  @override
  String get settingsAiOnSubtitle => 'Tags, Vorschläge und Klang-Mixe werden angezeigt.';

  @override
  String get settingsAiOffSubtitle => 'Aus. Tags, Vorschläge und Klang-Mixe sind ausgeblendet.';

  @override
  String get settingsAiOnPhone => 'Die Analyse läuft auf deinem Handy. Nichts wird gesendet.';

  @override
  String get settingsAiOffSnack =>
      'KI-Funktionen aus. Tags, Vorschläge und Klang-Mixe sind ausgeblendet.';

  @override
  String get settingsAiOnSnack => 'KI-Funktionen an';

  @override
  String get settingsGroupLook => 'Aussehen';

  @override
  String get settingsTheme => 'Design';

  @override
  String get settingsThemeLight => 'Hell';

  @override
  String get settingsThemeDark => 'Dunkel';

  @override
  String get settingsThemeSystem => 'Wie System';

  @override
  String get settingsThemeCandy => 'Candy';

  @override
  String get settingsThemeSky => 'Sky';

  @override
  String get settingsThemeCloud => 'Cloud';

  @override
  String get settingsThemeFox => 'Fox';

  @override
  String get settingsColoursFollowSong => 'Farben folgen dem Song';

  @override
  String get settingsColoursFollowSongNote =>
      'Hintergrund und Buttons übernehmen ihre Farben vom Cover des laufenden Songs.';

  @override
  String get settingsColoursFollowSongNotePastel =>
      'Buttons und „Läuft gerade“ übernehmen ihre Farben vom Cover des laufenden Songs.';

  @override
  String get settingsColoursFollowSongNoteOff => 'Aus. Die Farben bleiben bei jedem Song gleich.';

  @override
  String get allFeaturesTitle => 'Alle Funktionen';

  @override
  String get allFeaturesRowSubtitle => 'Was Suzu kann';

  @override
  String allFeaturesIntro(int count) {
    return 'Was Suzu kann, in $count Funktionen.';
  }

  @override
  String get featureGroupUnderstands => 'Versteht deine Musik';

  @override
  String get featureGroupSound => 'Klang';

  @override
  String get featureGroupPlayAlong => 'Mitspielen';

  @override
  String get featureGroupLibrary => 'Deine Bibliothek';

  @override
  String get featureGroupPhone => 'Rund um dein Handy';

  @override
  String get featureSongAnalysisName => 'Songanalyse';

  @override
  String get featureSongAnalysisLine =>
      'KI auf dem Handy erkennt Stil, Stimmung, Tempo, Tonart und Sprache jedes Songs.';

  @override
  String get featureSearchName => 'Nach Gefühl suchen';

  @override
  String get featureSearchLine => 'Suche nach Stimmung, Stil, Sprache, Stimme und Instrument.';

  @override
  String get featureSmartPlaylistsName => 'Smarte Playlists';

  @override
  String get featureSmartPlaylistsLine =>
      'Regeln einmal festlegen, passende Songs kommen von selbst dazu.';

  @override
  String get featureSoundMixesName => 'Klang-Mixe';

  @override
  String get featureSoundMixesLine =>
      'Die Startseite gruppiert deine Bibliothek in Mixe ähnlich klingender Songs.';

  @override
  String get featureMusicMapName => 'Musikkarte';

  @override
  String get featureMusicMapLine =>
      'Deine Musik als kleine Stadt, mit einem Viertel für jede Art von Musik.';

  @override
  String get featureMoreLikeThisName => 'Ähnliche Songs';

  @override
  String get featureMoreLikeThisLine =>
      'Songs in deiner Bibliothek, die ähnlich klingen wie der laufende.';

  @override
  String get featureShuffleSimilarityName => 'Zufall nach Ähnlichkeit';

  @override
  String get featureShuffleSimilarityLine => 'Jeder nächste Song klingt wie der davor.';

  @override
  String get featureEqualizerName => 'Equalizer';

  @override
  String get featureEqualizerLine =>
      'Einfach oder Erweitert, mit 8.850 Kopfhörerkorrekturen an Bord.';

  @override
  String get featureLoudnessName => 'Lautstärkeangleichung';

  @override
  String get featureLoudnessLine => 'Jeder Song spielt ähnlich laut: Leise, Normal oder Laut.';

  @override
  String get featureEffectsName => 'EQ & FX';

  @override
  String get featureEffectsLine => 'Elf Effekte und fertige Klänge. Speichere eigene Klänge.';

  @override
  String get featureSongFileLine =>
      'Eine neue Datei mit deinen Effekten, Geschwindigkeit und Tonhöhe. Das Original bleibt.';

  @override
  String get featureSpeedPitchName => 'Geschwindigkeit und Tonhöhe';

  @override
  String get featureSpeedPitchLine =>
      'Von halber bis doppelter Geschwindigkeit, sechs Halbtöne rauf oder runter.';

  @override
  String get featureChordsName => 'Akkorde';

  @override
  String get featureChordsLine =>
      'Die Akkorde zum laufenden Song, für Gitarre, Klavier, Bass und Ukulele.';

  @override
  String get featureProgressionsName => 'Akkordfolgen';

  @override
  String get featureProgressionsLine =>
      'Die Akkorde, die sich wiederholen, mit Namen. Spring hin und sieh, welche Songs sie teilen.';

  @override
  String get featureLyricsName => 'Karaoke-Songtext';

  @override
  String get featureLyricsLine => 'Der Songtext läuft mit, Zeile für Zeile oder Wort für Wort.';

  @override
  String get featureTrimName => 'Song zuschneiden';

  @override
  String get featureTrimLine =>
      'Schneide Stille oder Geräusche am Anfang oder Ende eines Songs weg.';

  @override
  String get featureEditTagsName => 'Tags bearbeiten';

  @override
  String get featureEditTagsLine =>
      'Titel, Künstler, Album, Cover, Songtext und mehr, mit „Rückgängig“.';

  @override
  String get featureStatsName => 'Deine Statistiken';

  @override
  String get featureStatsLine =>
      'Wie lange du gehört hast, wann und wen. Auf deinem Handy gezählt.';

  @override
  String get featureFavouritesName => 'Favoriten und Bewertungen';

  @override
  String get featureFavouritesLine =>
      'Ein Herz und 1 bis 5 Sterne. Beides geht als Playlist-Regel.';

  @override
  String get featurePlaylistFilesName => 'Playlists importieren und exportieren';

  @override
  String get featurePlaylistFilesLine =>
      'M3U und M3U8 rein; raus allein oder als ZIP mit den Songs.';

  @override
  String get featureBackupName => 'Sicherung';

  @override
  String get featureBackupLine =>
      'Playlists, Einstellungen und Songanalyse in einen Ordner deiner Wahl.';

  @override
  String get featureDeleteName => 'Löschen mit „Rückgängig“';

  @override
  String get featureDeleteLine => 'Gelöschte Songs landen zuerst im Papierkorb des Handys.';

  @override
  String get featureCarName => 'Android Auto';

  @override
  String get featureCarLine => 'Deine Playlists, Klang-Mixe, Ordner und Künstler im Auto.';

  @override
  String get featureWidgetsName => 'Widgets';

  @override
  String get featureWidgetsLine =>
      'Zwei Widgets für den Startbildschirm: Abspielen und Überspringen, im großen auch „Gefällt mir“.';

  @override
  String get featureSleepTimerName => 'Sleeptimer';

  @override
  String get featureSleepTimerLine =>
      'Blendet nach einigen Minuten aus oder stoppt am Ende des Songs.';

  @override
  String get featureThemesName => 'Designs';

  @override
  String get featureThemesLine => 'Hell, Dunkel, AMOLED-Schwarz und vier Pastell-Designs.';

  @override
  String get featureLanguagesName => 'Elf Sprachen';

  @override
  String get featureLanguagesLine => 'Wähle die Sprache der App in den Einstellungen.';

  @override
  String get featureTourLabel => 'Was Suzu kann';

  @override
  String get featureTourSkip => 'Überspringen';

  @override
  String get featureTourNext => 'Weiter';

  @override
  String get featureTourDone => 'Okay, los geht’s';

  @override
  String get featureTourSeeAll => 'Alle Funktionen ansehen';

  @override
  String featureTourDot(int number, int count, String title) {
    return '$number von $count: $title';
  }

  @override
  String get featureTourAnalysisTitle => 'Suzu versteht deine Songs';

  @override
  String get featureTourAnalysisText =>
      'KI auf dem Handy hört jeden Song einmal und erkennt Stil, Stimmung, Tempo, Tonart und gesungene Sprache.';

  @override
  String get featureTourMapTitle => 'Deine Musik als kleine Stadt';

  @override
  String get featureTourMapText =>
      'Jedes Viertel ist einer deiner Stile. Besuche eins oder zeichne einen Spaziergang, und Suzu spielt Songs entlang des Wegs.';

  @override
  String get featureTourMapCaption => 'Songs laufen in der Reihenfolge deines Spaziergangs';

  @override
  String get featureTourSmartTitle => 'Playlists, die sich selbst aktuell halten';

  @override
  String get featureTourSmartText =>
      'Lege einmal Regeln fest, etwa Stimmung und Tempo. Passende neue Songs kommen von selbst dazu.';

  @override
  String get featureTourEffectsTitle => 'Jeder Song klingt, wie du willst';

  @override
  String get featureTourEffectsText =>
      'EQ & FX hat elf Effekte und fertige Klänge. Speichere eigene Klänge oder den Song als neue Datei.';

  @override
  String get featureTourChordsTitle => 'Spiel mit den Akkorden mit';

  @override
  String get featureTourChordsText =>
      'Sieh die Akkorde zum laufenden Song für Gitarre, Klavier, Bass oder Ukulele. Suzu nennt die Akkordfolge, die sich wiederholt, und ein Tipp springt hin.';

  @override
  String get featureTourSimilarTitle => 'Ähnliche Songs';

  @override
  String get featureTourSimilarText =>
      'Spiel Songs, die ähnlich klingen wie dein Liebling, oder mische so, dass ein Song in den nächsten führt.';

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
  String get featureTourSampleSound => 'Späte Fahrt';

  @override
  String featureTourRuleMood(String mood) {
    return 'Stimmung ist $mood';
  }

  @override
  String featureTourRuleTempo(String tempo) {
    return 'Tempo unter $tempo';
  }

  @override
  String get featureTourJoinCaption => 'Passende neue Songs kommen von selbst dazu';

  @override
  String featureTourInstruments(String guitar, String piano, String bass, String ukulele) {
    return '$guitar · $piano · $bass · $ukulele';
  }

  @override
  String featureTourMoreLike(String title) {
    return 'Ähnlich wie $title';
  }

  @override
  String get featureTourShuffleCaption =>
      'Zufall nach Ähnlichkeit: Jeder nächste Song klingt wie der davor';

  @override
  String get settingsGroupAbout => 'Über die App';

  @override
  String get settingsAbout => 'Info und Mitwirkende';

  @override
  String get settingsAboutSubtitle => 'Neuigkeiten, Lizenzen';

  @override
  String get settingsEssentiaCredit =>
      'Musikanalyse mit Essentia (MTG, Universitat Pompeu Fabra), CC BY-NC-SA 4.0';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsOpenSourceTitle => 'Open Source (GPL-3.0)';

  @override
  String get settingsCreditsHeader => 'Mitwirkende';

  @override
  String get settingsCreditEssentiaModels => 'Essentia-Modelle';

  @override
  String get settingsCreditEssentiaModelsText =>
      'Stil, Gesang, Stimmung, Tanzbarkeit, Party, Akustik, Elektronik und Instrumente. CC BY-NC-SA 4.0';

  @override
  String get settingsCreditEssentiaLibrary => 'Essentia-Bibliothek';

  @override
  String get settingsCreditEssentiaLibraryText => 'Tempo und Tonart. AGPL-3.0';

  @override
  String get settingsCreditWhisper => 'Whisper';

  @override
  String get settingsCreditWhisperText =>
      'Die gesungene Sprache, mit OpenAIs „base“-Modell, ausgeführt mit whisper.cpp. MIT';

  @override
  String get settingsCreditChordMini => 'ChordMini';

  @override
  String get settingsCreditChordMiniText =>
      'Akkorde, mit dem BTC-Modell von Jonggwon Park und anderen. MIT';

  @override
  String get settingsCreditTsumugi => 'Tsumugi Chords';

  @override
  String get settingsCreditTsumugiText => 'Detaillierte Akkorde. CC BY-NC 4.0';

  @override
  String get settingsFontsHeader => 'Schriften und Symbole';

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
  String get settingsAllLicences => 'Alle Open-Source-Lizenzen';

  @override
  String get settingsOpenSourceRowSubtitle => 'Code ansehen';

  @override
  String get aboutSourceSheetTitle => 'Kostenlos und Open Source';

  @override
  String get aboutSourceSheetSubtitle => 'GNU General Public License 3.0 (GPL-3.0)';

  @override
  String get aboutSourceFactRead => 'Jeder kann den Code lesen';

  @override
  String get aboutSourceFactReadText =>
      'So kann jeder prüfen, was die App mit deiner Musik und deinen Daten macht.';

  @override
  String get aboutSourceFactShare => 'Jeder kann ihn ändern und teilen';

  @override
  String get aboutSourceFactShareText =>
      'Geänderte Versionen müssen unter derselben Lizenz offen bleiben.';

  @override
  String get aboutSourceClose => 'Schließen';

  @override
  String get aboutSourceOpenCode => 'Code öffnen';

  @override
  String get aboutPrivacyPolicy => 'Datenschutz';

  @override
  String get aboutPrivacyPolicySubtitle => 'Was Suzu liest, speichert und sendet';

  @override
  String aboutSourceNotOpened(String address) {
    return 'Keine App konnte $address öffnen';
  }

  @override
  String aboutWhatsNewHeader(String version) {
    return 'Neu in $version';
  }

  @override
  String get aboutWhatsNewSeeAll => 'Alle Neuerungen ansehen';

  @override
  String get aboutCreditAutoEq => 'AutoEq';

  @override
  String get aboutCreditAutoEqText =>
      'Kopfhörerkorrektur von Jaakko Pasanen, mit Kopfhörermessungen von oratory1990 und crinacle. MIT';

  @override
  String get settingsReanalyse => 'Bibliothek neu analysieren';

  @override
  String get settingsReanalyseSubtitle => 'Alle Songs noch einmal anhören';

  @override
  String get settingsReanalyseTitle => 'Bibliothek neu analysieren?';

  @override
  String settingsReanalyseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Die App hört alle $count Songs erneut an und schätzt Stil, Sprache, Stimmung, Instrumente, Tempo und Tonart neu.',
      one:
          'Die App hört deinen 1 Song erneut an und schätzt Stil, Sprache, Stimmung, Instrumente, Tempo und Tonart neu.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseFactTime => 'Das dauert eine Weile';

  @override
  String get settingsReanalyseFactTimeText =>
      'Die App hört jeden Song an, eine große Bibliothek dauert also länger';

  @override
  String get settingsReanalyseFactBackground => 'Läuft im Hintergrund';

  @override
  String get settingsReanalyseFactBackgroundText => 'Du kannst weiterhören.';

  @override
  String get settingsReanalyseFactBackgroundCharging =>
      'Nur während das Handy lädt, wie du gewählt hast. Du kannst weiterhören.';

  @override
  String get settingsReanalyseFactFixes => 'Deine Korrekturen bleiben';

  @override
  String settingsReanalyseFactFixesText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Songs mit von dir geänderten Tags behalten deine Antwort. Eine neue Analyse überschreibt nie eine Korrektur.',
      one:
          '1 Song mit von dir geänderten Tags behält deine Antwort. Eine neue Analyse überschreibt nie eine Korrektur.',
      zero: 'Tags, die du änderst, werden nie überschrieben.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseCancel => 'Abbrechen';

  @override
  String get settingsReanalyseConfirm => 'Neu analysieren';

  @override
  String get settingsReanalyseStarted => 'Neue Analyse gestartet. Sie läuft im Hintergrund.';

  @override
  String get settingsReanalyseStop => 'Abbrechen';

  @override
  String get settingsReanalyseStopped =>
      'Neue Analyse gestoppt. Songs, die sie noch nicht erreicht hat, behalten ihre Tags.';

  @override
  String get settingsThemeAmoled => 'AMOLED-Schwarz';

  @override
  String get settingsThemeSheetSubtitle => 'Ändert die Farben der ganzen App.';

  @override
  String get settingsThemeDone => 'Fertig';

  @override
  String get settingsThemeSystemNoteNowDark => 'Hell oder Dunkel, wie dein Handy. Jetzt: Dunkel.';

  @override
  String get settingsThemeSystemNoteNowLight => 'Hell oder Dunkel, wie dein Handy. Jetzt: Hell.';

  @override
  String get settingsThemeSystemNowDark => 'Wie System · gerade Dunkel';

  @override
  String get settingsThemeSystemNowLight => 'Wie System · gerade Hell';

  @override
  String get settingsAppLanguage => 'App-Sprache';

  @override
  String settingsAppLanguagePhone(String language) {
    return 'Sprache des Handys ($language)';
  }

  @override
  String get appLanguageOwnName => 'Deutsch';

  @override
  String get appLanguagePhoneTitle => 'Sprache des Handys';

  @override
  String appLanguagePhoneNote(String language) {
    return '$language, aus den Einstellungen deines Handys';
  }

  @override
  String get appLanguageSearchHint => 'Sprache suchen';

  @override
  String appLanguageNoMatch(String query) {
    return 'Keine Sprache passt zu „$query“';
  }

  @override
  String get appLanguageNoMatchHint => 'Versuch den englischen Namen, z. B. German.';

  @override
  String get settingsCreditInstruments => 'Instrumentenmodell';

  @override
  String get settingsCreditInstrumentsText =>
      'Trainiert auf dem MTG-Jamendo-Datensatz von Pablo Alonso (MTG). CC BY-NC-SA 4.0';

  @override
  String get settingsLibrariesHeader => 'Bibliotheken';

  @override
  String get settingsLicenceMit => 'MIT License';

  @override
  String get settingsLicenceBsd3 => 'BSD 3-Clause License';

  @override
  String get settingsLicencePublicDomain => 'Gemeinfrei';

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
    return 'Neue Playlist $number';
  }

  @override
  String get homeRecentlyPlayed => 'Zuletzt gespielt';

  @override
  String get homeRecentEmpty => 'Gespielte Songs erscheinen hier.';

  @override
  String get homeFavourites => 'Favoriten';

  @override
  String get homeFavouritesEmpty => 'Tippe bei einem Song auf das Herz, um ihn hier zu behalten.';

  @override
  String get homeMostPlayed => 'Diesen Monat am meisten gespielt';

  @override
  String get homeMostPlayedEmpty =>
      'Deine meistgespielten Songs erscheinen hier nach ein paar Tagen Hören.';

  @override
  String get homeMostPlayedNoHistory =>
      'Deine meistgespielten Songs erscheinen hier, sobald du Musik hörst.';

  @override
  String homePlayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mal gespielt',
      one: '1 Mal gespielt',
    );
    return '$_temp0';
  }

  @override
  String homePlaySong(String title) {
    return '$title abspielen';
  }

  @override
  String get homeMoreLikeTitle => 'Ähnlich wie zuletzt Gehörtes';

  @override
  String homeMoreLikeSubtitle(String title) {
    return 'Klingt ähnlich wie $title';
  }

  @override
  String homeMixTitle(String mood, String names) {
    return '$mood · $names & mehr';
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
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 · nach Klang ausgewählt';
  }

  @override
  String get homeMixWhyLibrary => 'Nach Klang aus deiner Bibliothek ausgewählt.';

  @override
  String homeMixWhyRecent(String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'heute Morgen',
      'afternoon': 'heute Nachmittag',
      'other': 'heute Abend',
    });
    return 'Ähnlich wie deine letzten Songs, für $_temp0.';
  }

  @override
  String get homeMixWhyLateNight =>
      'Ruhigere Mixe für den späten Abend, nach deinen letzten Songs.';

  @override
  String homeSeeAllMixes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Mixe ansehen',
      one: '1 Mix ansehen',
    );
    return '$_temp0';
  }

  @override
  String get homeHideRow => 'Diese Reihe ausblenden';

  @override
  String homeMixHidden(String title) {
    return '„$title“ ausgeblendet. Erscheint nicht mehr auf der Startseite.';
  }

  @override
  String homeRowHidden(String title) {
    return '„$title“ ausgeblendet';
  }

  @override
  String homeCollapseRow(String title) {
    return '$title einklappen';
  }

  @override
  String homeExpandRow(String title) {
    return '$title ausklappen';
  }

  @override
  String homeRowMoreFor(String title) {
    return 'Mehr zu $title';
  }

  @override
  String get homeAccessLostTitle => 'Musikzugriff wurde deaktiviert';

  @override
  String get homeAccessLostMessage =>
      'Android hat ihn deaktiviert, meist nach einem Systemupdate. Bis er wieder da ist, kann die App keine Songs abspielen oder finden.';

  @override
  String get homeAccessTurnOn => 'Wieder aktivieren';

  @override
  String get homeNoMusicTitle => 'Keine Musik auf diesem Handy gefunden';

  @override
  String get homeNoMusicMessage =>
      'Die App hat in „Music“ und „Download“ gesucht. Leg Songs dort ab oder wähle den Ordner mit deiner Musik.';

  @override
  String get homeChooseFolder => 'Musikordner wählen';

  @override
  String get homeScanAgain => 'Erneut scannen';

  @override
  String get homeLoadError => 'Start konnte nicht geladen werden';

  @override
  String get homeTryAgain => 'Erneut versuchen';

  @override
  String homeMixWhyRecentStyle(String style, String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'heute Morgen',
      'afternoon': 'heute Nachmittag',
      'other': 'heute Abend',
    });
    return 'Ähnlich wie deine letzten $style-Songs, für $_temp0.';
  }

  @override
  String homeMixWhyLateNightStyle(String style) {
    return 'Ruhigere Mixe für den späten Abend, nach deinen $style-Songs.';
  }

  @override
  String get homeYourLibrary => 'Deine Bibliothek';

  @override
  String get homeTileShuffleAll => 'Alle mischen';

  @override
  String get homeTileFavouritesHint => 'Deine Herzen';

  @override
  String get homeTileFolders => 'Ordner';

  @override
  String homeTileFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ordner',
      one: '1 Ordner',
    );
    return '$_temp0';
  }

  @override
  String homeTileProgressionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in deinen Songs',
      zero: 'Noch keine',
    );
    return '$_temp0';
  }

  @override
  String get playlistsExportAll => 'Alle Playlists exportieren';

  @override
  String get playlistsNew => 'Neue Playlist';

  @override
  String get playlistsFavourites => 'Favoriten';

  @override
  String get playlistsFavouritesHint => 'Gelikte Songs · tippe bei einem Song auf das Herz';

  @override
  String get playlistsNone => 'Noch keine Playlists. Tippe auf „Neue Playlist“, um eine anzulegen.';

  @override
  String playlistsRowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
      zero: 'Noch keine Songs',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsAndLength(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 · $length';
  }

  @override
  String playlistsMinutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String playlistsHoursMinutes(int hours, int minutes) {
    return '$hours Std. $minutes Min.';
  }

  @override
  String playlistsPlay(String name) {
    return '$name abspielen';
  }

  @override
  String playlistsPlaying(String name) {
    return '„$name“ läuft';
  }

  @override
  String playlistsNoSongsIn(String name) {
    return 'Noch keine Songs in „$name“';
  }

  @override
  String get playlistsOpenMenu => 'Menü öffnen';

  @override
  String get playlistsAddSongs => 'Songs hinzufügen';

  @override
  String addSongsTitle(String name) {
    return 'Songs zu „$name“ hinzufügen';
  }

  @override
  String addSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 darin';
  }

  @override
  String get addSongsSearch => 'Deine Songs durchsuchen';

  @override
  String addSongsAlreadyIn(String artist) {
    return '$artist · Schon drin';
  }

  @override
  String addSongsNone(String query) {
    return 'Keine Songs passen zu „$query“.';
  }

  @override
  String addSongsMore(int shown, int count) {
    return '$shown von $count Songs angezeigt. Tippe, um mehr zu finden.';
  }

  @override
  String addSongsDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 zu „$name“ hinzugefügt';
  }

  @override
  String get addSongsPick => 'Songs zum Hinzufügen wählen';

  @override
  String addSongsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs hinzufügen',
      one: '1 Song hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs hier',
      one: '1 Song hier',
    );
    return '$_temp0';
  }

  @override
  String playlistsCountAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 · Schon drin';
  }

  @override
  String get playlistsRename => 'Umbenennen';

  @override
  String get playlistsReorder => 'Neu ordnen';

  @override
  String get playlistsSelectSongs => 'Songs auswählen';

  @override
  String get playlistsShuffleOptions => 'Zufallsoptionen';

  @override
  String get playlistsSortMyOrder => 'Meine Reihenfolge';

  @override
  String get playlistsSortMyOrderHint =>
      'Halte einen Song und zieh ihn, um diese Reihenfolge zu ändern';

  @override
  String playlistsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Songs',
      one: '1 Song',
    );
    return '$shown von $_temp0';
  }

  @override
  String smartShownOfSoFar(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Songs',
      one: '1 Song',
    );
    return '$shown von bisher $_temp0';
  }

  @override
  String playlistsCountAndLength(String count, String length) {
    return '$count · $length';
  }

  @override
  String get smartNote => 'Nach deinen Regeln erstellt. Aktualisiert sich selbst.';

  @override
  String get smartNoteAiTags =>
      'Nach deinen Regeln erstellt. Nutzt KI-Tags samt deinen Korrekturen und aktualisiert sich, wenn Tags sich ändern.';

  @override
  String get playlistsExport => 'Exportieren';

  @override
  String get playlistsDelete => 'Löschen';

  @override
  String playlistsCreated(String name) {
    return '„$name“ erstellt';
  }

  @override
  String get playlistsOpen => 'Öffnen';

  @override
  String playlistsDeleted(String name) {
    return 'Playlist „$name“ gelöscht';
  }

  @override
  String playlistsRenamed(String name) {
    return 'In „$name“ umbenannt';
  }

  @override
  String playlistsUndoNameTaken(String name) {
    return 'Rückgängig nicht möglich. Eine andere Playlist heißt jetzt „$name“.';
  }

  @override
  String playlistsRemoved(String title) {
    return '„$title“ entfernt';
  }

  @override
  String get playlistsDone => 'Fertig';

  @override
  String get playlistsOrderSaved => 'Neue Reihenfolge gespeichert';

  @override
  String playlistsSortedBy(String sort) {
    return 'Songs sind nach $sort sortiert';
  }

  @override
  String get playlistsFilterIsOn => 'Ein Filter ist aktiv';

  @override
  String get playlistsUseMyOrder => 'Meine Reihenfolge nutzen';

  @override
  String playlistsDragMode(String songs, String name) {
    return 'Ziehmodus. $songs in $name. „Fertig“ ist oben rechts.';
  }

  @override
  String playlistsSongAt(String title, int place, int total) {
    return '$title, Position $place von $total';
  }

  @override
  String playlistsSongPlace(int place, int total) {
    return 'Position $place von $total';
  }

  @override
  String get playlistsMoveSongs => 'Songs verschieben';

  @override
  String get playlistsOrderUp => 'Nach oben';

  @override
  String get playlistsOrderDown => 'Nach unten';

  @override
  String get playlistsRemoveFromPlaylist => 'Aus Playlist entfernen';

  @override
  String get playlistsEmptyTitle => 'Noch keine Songs';

  @override
  String get playlistsEmptyText => 'Nutze bei einem Song ⋮ › Zu Playlist hinzufügen.';

  @override
  String get playlistsGoToSongs => 'Zu deinen Songs';

  @override
  String get playlistsFavouritesEmptyTitle => 'Noch keine Favoriten';

  @override
  String get playlistsFavouritesEmptyText =>
      'Tippe bei einem Song auf das Herz, um ihn hier zu behalten.';

  @override
  String get playlistsLoadFailed => 'Deine Playlists konnten nicht geladen werden';

  @override
  String get playlistsTryAgain => 'Erneut versuchen';

  @override
  String get playlistsNameNewTitle => 'Neue Playlist';

  @override
  String get playlistsNameRenameTitle => 'Playlist umbenennen';

  @override
  String get playlistsNameNewSubtitle =>
      'Sie ist anfangs leer. Füge Songs über ⋮ › Zu Playlist hinzufügen hinzu.';

  @override
  String playlistsNameWithSongSubtitle(String title) {
    return '„$title“ kommt als Erstes rein.';
  }

  @override
  String get playlistsNameField => 'Name';

  @override
  String get playlistsNameEmpty => 'Gib zuerst einen Namen ein.';

  @override
  String playlistsNameTaken(String name) {
    return 'Du hast bereits eine Playlist namens „$name“.';
  }

  @override
  String get playlistsCancel => 'Abbrechen';

  @override
  String get playlistsCreate => 'Erstellen';

  @override
  String get playlistsAddTitle => 'Zu Playlist hinzufügen';

  @override
  String get playlistsAddNewHint => 'Benenne sie, dann kommt dieser Song als Erstes rein';

  @override
  String playlistsRemovedSongsFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 aus „$name“ entfernt';
  }

  @override
  String get smartSectionTitle => 'Smarte Playlists';

  @override
  String get smartSectionSubtitle => 'Nach deinen Regeln erstellt.';

  @override
  String get smartNew => 'Neue smarte Playlist';

  @override
  String get smartNewHint => 'Regeln wählen, z. B. Sprache ist Japanisch';

  @override
  String get smartNewHintAiOff => 'Regeln wählen, z. B. Bewertung ist 4 Sterne oder mehr';

  @override
  String get smartNeedsAi => 'Braucht KI-Funktionen. Sie sind in den Einstellungen aus.';

  @override
  String get smartNeedsAiTitle => 'Diese Playlist braucht KI-Funktionen';

  @override
  String smartNewNumbered(int number) {
    return 'Neue smarte Playlist $number';
  }

  @override
  String smartCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
      zero: 'Keine passenden Songs',
    );
    return '$_temp0';
  }

  @override
  String smartCardCountSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bisher $count Songs',
      one: 'Bisher 1 Song',
      zero: 'Bisher keine passenden Songs',
    );
    return '$_temp0';
  }

  @override
  String get smartRulesJoin => ' · ';

  @override
  String get smartValuesAnd => ' und ';

  @override
  String get smartValuesOr => ' oder ';

  @override
  String smartFieldName(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Stil',
      'mood': 'Stimmung',
      'energy': 'Energie',
      'instrument': 'Instrument',
      'bpm': 'Tempo (BPM)',
      'key': 'Tonart',
      'vocals': 'Gesang',
      'language': 'Sprache',
      'artist': 'Künstler',
      'album': 'Album',
      'folder': 'Ordner',
      'progression': 'Akkordfolge',
      'year': 'Erscheinungsjahr',
      'length': 'Länge',
      'plays': 'Wiedergaben',
      'liked': 'Favorit',
      'other': 'Bewertung',
    });
    return '$_temp0';
  }

  @override
  String smartFieldWord(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Stil',
      'mood': 'Stimmung',
      'energy': 'Energie',
      'instrument': 'Instrument',
      'bpm': 'BPM',
      'key': 'Tonart',
      'vocals': 'Gesang',
      'language': 'Sprache',
      'artist': 'Künstler',
      'album': 'Album',
      'folder': 'Ordner',
      'progression': 'Akkordfolge',
      'year': 'Jahr',
      'length': 'Länge',
      'plays': 'Gespielt',
      'liked': 'Favorit',
      'other': 'Bewertung',
    });
    return '$_temp0';
  }

  @override
  String smartOpWord(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'is': 'ist',
      'isNot': 'ist nicht',
      'has': 'hat',
      'hasNo': 'hat kein',
      'isIn': 'ist in',
      'isNotIn': 'ist nicht in',
      'below': 'unter',
      'orMore': 'oder mehr',
      'between': 'zwischen',
      'before': 'vor',
      'from': 'ab',
      'moreThan': 'mehr als',
      'longerThan': 'Länger als',
      'shorterThan': 'Kürzer als',
      'other': 'weniger als',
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
      'style': 'Wie K-Pop oder Barock',
      'mood': 'Entspannt, fröhlich, traurig, aggressiv, Party, akustisch',
      'energy': 'Ruhig, gleichmäßig oder energiegeladen',
      'instrument': 'Klavier, Synthesizer, Schlagzeug, Gitarre, Geige',
      'bpm': 'Wie unter 100 oder 120 oder mehr',
      'key': 'Wie C-Dur',
      'vocals': 'Mit Gesang oder instrumental',
      'language': 'Gesungene Sprache, wie Japanisch',
      'artist': 'Ein oder mehrere Künstler',
      'album': 'Ein oder mehrere Alben',
      'folder': 'Wo die Dateien liegen',
      'progression': 'Wie 1-5-6-4 · Axis-Folge',
      'year': 'Wie ab 2015',
      'length': 'Wie kürzer als 5:00',
      'plays': 'Wie mehr als 10-mal',
      'liked': 'Gelikt oder nicht',
      'other': 'Wie 4 Sterne oder mehr',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValue(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'Ruhig',
      'steady': 'Gleichmäßig',
      'other': 'Energiegeladen',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValueLower(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'ruhig',
      'steady': 'gleichmäßig',
      'other': 'energiegeladen',
    });
    return '$_temp0';
  }

  @override
  String get smartVocalsYes => 'Ja, mit Gesang';

  @override
  String get smartVocalsNo => 'Nein, instrumental';

  @override
  String get smartLikedYes => 'Gelikt';

  @override
  String get smartLikedNo => 'Nicht gelikt';

  @override
  String get smartYes => 'ja';

  @override
  String get smartNo => 'nein';

  @override
  String smartRatingValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 Sterne',
      'fourOrMore': '4 Sterne oder mehr',
      'threeOrMore': '3 Sterne oder mehr',
      'twoOrMore': '2 Sterne oder mehr',
      'rated': 'Bewertet',
      'other': 'Nicht bewertet',
    });
    return '$_temp0';
  }

  @override
  String smartRatingRuleValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 Sterne',
      'fourOrMore': '4 Sterne oder mehr',
      'threeOrMore': '3 Sterne oder mehr',
      'twoOrMore': '2 Sterne oder mehr',
      'rated': 'beliebig',
      'other': 'keine',
    });
    return '$_temp0';
  }

  @override
  String get smartTopFolder => 'Music (oberster Ordner)';

  @override
  String smartTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-mal',
      one: '1-mal',
    );
    return '$_temp0';
  }

  @override
  String smartBetweenValue(int from, int to) {
    return '$from und $to';
  }

  @override
  String smartOrMoreValue(int number) {
    return '$number oder mehr';
  }

  @override
  String smartLengthRange(String from, String to) {
    return '$from bis $to';
  }

  @override
  String get smartLengthAny => 'Beliebige Länge';

  @override
  String smartLengthAndMore(String time) {
    return '$time+';
  }

  @override
  String get smartLengthNoShortest => 'Keine Mindestlänge';

  @override
  String get smartLengthNoLongest => 'Keine Höchstlänge';

  @override
  String smartSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours Stunden',
      one: '1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds Sekunden',
      one: '1 Sekunde',
    );
    return '$_temp0';
  }

  @override
  String get smartEditRules => 'Regeln bearbeiten';

  @override
  String get smartRename => 'Umbenennen';

  @override
  String get smartDelete => 'Löschen';

  @override
  String get smartEmptyTitle => 'Gerade passen keine Songs';

  @override
  String get smartEmptyText => 'Ändere die Regeln, damit mehr Songs passen.';

  @override
  String get smartAnalysisRunning => 'Die Analyse läuft noch, später passen vielleicht mehr Songs.';

  @override
  String get smartBuilderEditTitle => 'Regeln bearbeiten';

  @override
  String get smartAiOffNote =>
      'KI-Funktionen sind aus, daher lassen sich Regeln zu Stil, Stimmung, Instrumenten, Tempo, Tonart, Gesang und Sprache nicht hinzufügen oder ändern.';

  @override
  String get smartRulesHeading => 'Songs, die jede Regel erfüllen';

  @override
  String get smartAiTag => 'KI-Tag';

  @override
  String get smartRuleOff => 'Nicht änderbar, solange KI-Funktionen aus sind';

  @override
  String smartChangeRule(String rule) {
    return 'Regel ändern: $rule';
  }

  @override
  String smartRemoveRule(String rule) {
    return 'Regel entfernen: $rule';
  }

  @override
  String smartRuleRemoved(String rule) {
    return '„$rule“ entfernt';
  }

  @override
  String smartNoRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Noch keine Regeln, daher passen alle $count Songs. Füge eine Regel hinzu, um einzugrenzen.',
      one: 'Noch keine Regeln, daher passt der 1 Song. Füge eine Regel hinzu, um einzugrenzen.',
      zero: 'Noch keine Regeln. Füge eine Regel hinzu, um Songs auszuwählen.',
    );
    return '$_temp0';
  }

  @override
  String get smartAddRule => 'Regel hinzufügen';

  @override
  String get smartNone => 'Keine';

  @override
  String smartPreviewMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Songs passen',
      one: 'Song passt',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Songs passen bisher',
      one: 'Song passt bisher',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '…und $count weitere Songs',
      one: '…und 1 weiterer Song',
    );
    return '$_temp0';
  }

  @override
  String get smartNoMatchTitle => 'Keine passenden Songs';

  @override
  String get smartNoMatchText => 'Entferne eine Regel oder wähle mehr Werte in einer.';

  @override
  String get smartNoMusicTitle => 'Deine Bibliothek hat noch keine Musik';

  @override
  String get smartNoMusicText => 'Passende Songs erscheinen hier, sobald die App Musik findet.';

  @override
  String get smartNoMatchTextSoFar =>
      'Die Analyse läuft noch, später passen vielleicht mehr Songs. Entferne eine Regel oder wähle mehr Werte in einer.';

  @override
  String get smartSave => 'Speichern';

  @override
  String get smartSaveChanges => 'Änderungen speichern';

  @override
  String get smartNeedRule => 'Füge zuerst mindestens eine Regel hinzu';

  @override
  String smartSavedNew(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '„$name“ gespeichert · $_temp0';
  }

  @override
  String smartSaved(String name) {
    return '„$name“ gespeichert';
  }

  @override
  String get smartOpen => 'Öffnen';

  @override
  String get smartAddRuleSubtitle => 'Songs müssen jede Regel erfüllen.';

  @override
  String get smartGroupAi => 'KI-Tags';

  @override
  String get smartGroupChords => 'Aus Akkorden';

  @override
  String get smartGroupFiles => 'Deine Dateien und dein Hören';

  @override
  String get smartAiOffGroupNote =>
      'KI-Funktionen sind aus. Aktiviere sie in den Einstellungen, um diese Regeln zu nutzen.';

  @override
  String get smartFieldInUse => 'Aktiv · zum Ändern tippen';

  @override
  String get smartFieldOffAi => 'Aus, solange KI-Funktionen aus sind';

  @override
  String get smartFromFiles => 'Aus deinen Musikdateien.';

  @override
  String smartHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'mood': 'Ein Song kann mehrere Stimmungen haben, z. B. fröhlich und Party.',
      'energy': 'Aus Tanzbarkeit und Stimmung, auf einer Skala von Ruhig bis Energiegeladen.',
      'language': 'Gesungene Sprache. Nur angezeigt, wenn die KI sicher ist.',
      'folder': 'Songs in Unterordnern zählen mit.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String smartHintBpm(int mediumFrom, int fastFrom) {
    return 'Schläge pro Minute. Langsam ist unter $mediumFrom, schnell ab $fastFrom.';
  }

  @override
  String smartYearHint(int withYear, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs haben ein Jahr in den Tags. Der Rest passt nie.',
      one: '1 Song hat ein Jahr in den Tags. Der Rest passt nie.',
    );
    return '$withYear von $_temp0';
  }

  @override
  String get smartNoPlays => 'Noch keine Wiedergaben. Gezählt wird ab deinem ersten Abspielen.';

  @override
  String smartSearchValues(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Stile suchen',
      'key': 'Tonarten suchen',
      'language': 'Sprachen suchen',
      'artist': 'Künstler suchen',
      'album': 'Alben suchen',
      'other': 'Ordner suchen',
    });
    return '$_temp0';
  }

  @override
  String smartMoreValues(int count) {
    return '$count weitere. Tippe, um sie zu finden.';
  }

  @override
  String smartNoValues(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'ai': 'Noch in keinem deiner Songs erkannt.',
      'other': 'Noch in keinem deiner Songs vorhanden.',
    });
    return '$_temp0';
  }

  @override
  String smartNothingCalled(String query) {
    return 'Nichts mit dem Namen „$query“.';
  }

  @override
  String smartValueSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0';
  }

  @override
  String smartValueGroupSongs(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$group · $_temp0';
  }

  @override
  String smartNumberLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'bpm': 'BPM', 'plays': 'Mal', 'other': 'Jahr'});
    return '$_temp0';
  }

  @override
  String get smartFrom => 'Von';

  @override
  String get smartTo => 'Bis';

  @override
  String get smartAnd => 'und';

  @override
  String smartLiveMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Songs passen zu dieser Regel',
      one: 'Song passt zu dieser Regel',
    );
    return '$_temp0';
  }

  @override
  String smartLiveMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Songs passen bisher zu dieser Regel',
      one: 'Song passt bisher zu dieser Regel',
    );
    return '$_temp0';
  }

  @override
  String get smartPickOneToCount => 'Wähle mindestens eins, um zu sehen, wie viele Songs passen';

  @override
  String get smartPickNumberToCount => 'Wähle eine Zahl, um zu sehen, wie viele Songs passen';

  @override
  String get smartPickLengthToCount =>
      'Verschieb einen Regler, um zu sehen, wie viele Songs passen';

  @override
  String get smartCancel => 'Abbrechen';

  @override
  String get smartAddRuleButton => 'Regel hinzufügen';

  @override
  String get smartDone => 'Fertig';

  @override
  String get smartSongsWith => 'Songs mit';

  @override
  String get smartAnyOfThese => 'Eine davon';

  @override
  String get smartAllOfThese => 'Alle davon';

  @override
  String get smartHowItMatches => 'Wie verglichen wird';

  @override
  String get exportPlaylistTitle => 'Playlist exportieren';

  @override
  String get exportAllTitle => 'Alle Playlists exportieren';

  @override
  String exportPlaylistSubtitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '„$name“ · $_temp0';
  }

  @override
  String exportAllSubtitle(int playlistCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount Playlists',
      one: '1 Playlist',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount Songs',
      one: '1 Song',
    );
    return '$_temp0, $_temp1. Eine Datei pro Playlist.';
  }

  @override
  String get exportWhoOpens => 'Wer öffnet die Datei?';

  @override
  String get exportForPhone => 'Für eine andere App auf diesem Handy';

  @override
  String get exportForPhoneHint =>
      'Enthält den vollständigen Speicherort jedes Songs auf dem Handy';

  @override
  String get exportForComputer => 'Für einen Computer';

  @override
  String get exportForComputerHint =>
      'Funktioniert, wenn du den ganzen Ordner „Music“ hinüberkopierst';

  @override
  String get exportFileLooks => 'So sieht die Datei aus';

  @override
  String get exportFirstFile => 'Erste Datei';

  @override
  String exportMoreSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weitere Songs',
      one: '1 weiterer Song',
    );
    return '…und $_temp0';
  }

  @override
  String get exportFileNameSeparator => ' · ';

  @override
  String get exportSaveTo => 'Speichern in';

  @override
  String get exportChange => 'Ändern';

  @override
  String exportChangeFolder(String folder) {
    return 'Ordner ändern, jetzt $folder';
  }

  @override
  String get exportUtf8Note =>
      'Als M3U8-Text gespeichert, damit japanische und koreanische Songnamen korrekt bleiben.';

  @override
  String get exportShare => 'Teilen';

  @override
  String get exportSave => 'Speichern';

  @override
  String exportSaved(String name, int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '„$name“ ($_temp0) nach „$folder“ exportiert';
  }

  @override
  String exportSavedAll(int playlistCount, int songCount, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount Playlists',
      one: '1 Playlist',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount Songs',
      one: '1 Song',
    );
    return '$_temp0 ($_temp1) nach „$folder“ exportiert';
  }

  @override
  String get exportFailed => 'Die Datei konnte nicht gespeichert werden. Versuch es erneut.';

  @override
  String get exportLoadFailed => 'Die Songs für den Export konnten nicht geladen werden.';

  @override
  String get exportNothing => 'Es gibt keine Songs zu exportieren.';

  @override
  String get exportFallbackFileName => 'Playlist';

  @override
  String exportSnapshotNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'die $count Songs, die sie gerade enthält',
      one: 'den 1 Song, den sie gerade enthält',
    );
    return 'Speichert $_temp0. Die Datei ändert sich später nicht.';
  }

  @override
  String get exportSnapshotNoteAll =>
      'Smarte Playlists speichern die Songs, die sie gerade enthalten. Die Dateien ändern sich später nicht.';

  @override
  String exportChoiceTitle(String name) {
    return '„$name“ exportieren';
  }

  @override
  String exportChoiceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0. Was möchtest du speichern?';
  }

  @override
  String get exportChoiceFile => 'Nur die Playlist-Datei';

  @override
  String get exportChoiceFileHint => 'Eine kleine .m3u8-Datei. Die Songs bleiben, wo sie sind.';

  @override
  String get exportChoiceZip => 'Playlist und ihre Songs';

  @override
  String exportChoiceZipHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songdateien',
      one: '1 Songdatei',
    );
    return 'Eine .zip mit der Playlist-Datei und $_temp0';
  }

  @override
  String exportChoiceZipHintSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songdateien',
      one: '1 Songdatei',
    );
    return 'Eine .zip mit der Playlist-Datei und $_temp0 · $size';
  }

  @override
  String exportChoiceSnapshot(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'die $count Songs, die sie gerade enthält.',
      one: 'den 1 Song, den sie gerade enthält.',
    );
    return 'Speichert $_temp0';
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
    return '„$file“ speichern';
  }

  @override
  String exportZipSubtitle(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien',
      one: '1 Datei',
    );
    return '$_temp0 · $size';
  }

  @override
  String get exportZipInside => 'In der .zip';

  @override
  String exportZipMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weitere Songdateien',
      one: '1 weitere Songdatei',
    );
    return '…und $_temp0';
  }

  @override
  String get exportZipNote =>
      'Die Playlist-Datei verweist auf die Songs daneben, sie funktioniert also überall, wo die .zip entpackt wird.';

  @override
  String get exportZipDownload => 'Download';

  @override
  String get exportCancel => 'Abbrechen';

  @override
  String exportZipSaving(String done, String total) {
    return 'Speichern… $done von $total';
  }

  @override
  String exportZipSaved(String file, String folder) {
    return '„$file“ in „$folder“ gespeichert';
  }

  @override
  String get exportZipStopped => 'Export abgebrochen. Nichts wurde gespeichert.';

  @override
  String exportZipLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songdateien können nicht gelesen werden und bleiben außen vor.',
      one: '1 Songdatei kann nicht gelesen werden und bleibt außen vor.',
    );
    return '$_temp0';
  }

  @override
  String exportZipNoSpace(String size) {
    return 'Nicht genug Platz für $size. Nichts wurde gespeichert.';
  }

  @override
  String exportZipTooLarge(String size) {
    return 'Dieser Speicher fasst keine Datei mit $size. Nichts wurde gespeichert.';
  }

  @override
  String exportZipSongUnreadable(String file) {
    return '„$file“ konnte nicht gelesen werden. Nichts wurde gespeichert.';
  }

  @override
  String get exportZipFolderGone =>
      'Speichern in diesem Ordner nicht möglich. Nichts wurde gespeichert.';

  @override
  String get exportZipFailed =>
      'Die .zip konnte nicht gespeichert werden. Nichts wurde gespeichert.';

  @override
  String exportZipInterrupted(String file) {
    return 'Die App wurde geschlossen, bevor „$file“ gespeichert war. Exportiere sie erneut.';
  }

  @override
  String get searchFieldLabel => 'Songs, Künstler, Alben, Playlists und Songtexte suchen';

  @override
  String get searchFieldHint => 'Songs, Künstler, Alben, Songtexte';

  @override
  String get searchClearField => 'Suche löschen';

  @override
  String get searchRecent => 'Letzte Suchanfragen';

  @override
  String get searchClear => 'Löschen';

  @override
  String get searchRecentEmpty =>
      'Deine Suchanfragen erscheinen hier. Sie bleiben auf diesem Handy.';

  @override
  String searchRemoveRecent(String query) {
    return '$query aus den letzten Suchanfragen entfernen';
  }

  @override
  String get searchRecentCleared => 'Suchverlauf gelöscht';

  @override
  String get searchBrowseBy => 'Stöbern nach';

  @override
  String get searchBrowseStyles => 'Stile';

  @override
  String get searchBrowseLanguages => 'Gesungene Sprachen';

  @override
  String searchChipLabel(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$label, $_temp0';
  }

  @override
  String get searchGroupSongs => 'Songs';

  @override
  String get searchGroupArtists => 'Künstler';

  @override
  String get searchGroupAlbums => 'Alben';

  @override
  String get searchGroupPlaylists => 'Playlists';

  @override
  String get searchSeeAll => 'Alle anzeigen';

  @override
  String get searchShowLess => 'Weniger anzeigen';

  @override
  String searchArtistAndAlbum(String artist, String album) {
    return '$artist · $album';
  }

  @override
  String searchNoResults(String query) {
    return 'Keine Ergebnisse für „$query“';
  }

  @override
  String get searchNoResultsHint =>
      'Prüfe die Schreibweise oder versuch es mit weniger Wörtern, einem Künstlernamen oder einer Zeile aus dem Songtext.';

  @override
  String get searchClearSearch => 'Suche löschen';

  @override
  String get searchLoadFailed => 'Deine Bibliothek konnte für die Suche nicht geladen werden';

  @override
  String searchArtistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return 'Künstler · $_temp0';
  }

  @override
  String searchAlbumRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return 'Album · $_temp0';
  }

  @override
  String searchFavouritesRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
      zero: 'Deine Songs mit Herz',
    );
    return 'Playlist · $_temp0';
  }

  @override
  String searchPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
      zero: 'Noch keine Songs',
    );
    return 'Playlist · $_temp0';
  }

  @override
  String searchSmartPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return 'Smarte Playlist · $_temp0';
  }

  @override
  String searchSoundMixRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return 'Klang-Mix · $_temp0';
  }

  @override
  String get searchBrowseNoteAnalysing => 'Die Zahlen umfassen die bisher analysierten Songs.';

  @override
  String get searchBrowseHoldHint => 'Halte eine Sprache gedrückt, um sie auszublenden.';

  @override
  String searchHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die $count Songs bleiben',
      one: 'Der 1 Song bleibt',
    );
    return '„$label“ ausgeblendet. $_temp0.';
  }

  @override
  String get searchVocals => 'Mit Gesang';

  @override
  String get searchInstrumental => 'Instrumental';

  @override
  String get searchClearBlocks => 'Alle löschen';

  @override
  String searchJoin(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {'and': 'und', 'other': 'oder'});
    return '$_temp0';
  }

  @override
  String searchJoinLabel(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {
      'and': 'Mit „und“ verknüpft. Zu „oder“ ändern',
      'other': 'Mit „oder“ verknüpft. Zu „und“ ändern',
    });
    return '$_temp0';
  }

  @override
  String searchBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'Stil',
      'language': 'Sprache',
      'voice': 'Stimme',
      'mood': 'Stimmung',
      'other': 'Instrument',
    });
    return '$_temp0';
  }

  @override
  String searchRemoveBlock(String label, String kind) {
    return '$label ($kind) aus der Suche entfernen';
  }

  @override
  String searchPhraseLanguage(String language) {
    return 'gesungen auf $language';
  }

  @override
  String get searchPhraseVocals => 'mit Gesang';

  @override
  String get searchPhraseInstrumental => 'instrumental';

  @override
  String searchPhraseMood(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'entspannt',
      'happy': 'fröhlich',
      'sad': 'traurig',
      'aggressive': 'aggressiv',
      'party': 'gut für eine Party',
      'other': 'akustisch',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseMoodFeel(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'einer entspannten Stimmung',
      'happy': 'einer fröhlichen Stimmung',
      'sad': 'einer traurigen Stimmung',
      'aggressive': 'einer aggressiven Stimmung',
      'party': 'Partystimmung',
      'other': 'einem akustischen Klang',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseWithFeel(String feel) {
    return 'mit $feel';
  }

  @override
  String searchPhraseInstrument(String instrument) {
    return 'mit $instrument';
  }

  @override
  String searchWordsOr(String left, String right) {
    return '$left oder $right';
  }

  @override
  String searchWordsAnd(String left, String right) {
    return '$left und $right';
  }

  @override
  String searchWordsGroup(String words) {
    return '($words)';
  }

  @override
  String searchWordsEitherThenAll(String either, String rest) {
    return '$either und $rest';
  }

  @override
  String searchSentenceThatAre(String words) {
    return 'Songs, die $words sind';
  }

  @override
  String searchSentence(String words) {
    return 'Songs $words';
  }

  @override
  String searchSentenceWithText(String sentence, String text) {
    return '$sentence, passend zu „$text“';
  }

  @override
  String searchSentenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '· $_temp0';
  }

  @override
  String searchPlayingFromText(String text) {
    return 'Suche „$text“';
  }

  @override
  String searchPlayingFromBlocks(String blocks) {
    return 'Suche: $blocks';
  }

  @override
  String searchPlayingFromTextAndBlocks(String text, String blocks) {
    return 'Suche „$text“ · $blocks';
  }

  @override
  String searchOpenLabelPage(String label) {
    return 'Seite zu $label öffnen';
  }

  @override
  String get searchAddToSearch => 'Zur Suche hinzufügen:';

  @override
  String searchSuggestionMeta(String kind, int count) {
    return '· $kind · $count';
  }

  @override
  String searchSuggestionLabel(String label, String kind, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$label, $kind, $_temp0, zur Suche hinzufügen';
  }

  @override
  String searchBlocksNoMatch(String blocks) {
    return 'Keine Songs passen zu $blocks';
  }

  @override
  String searchBlocksNoMatchWithText(String blocks, String text) {
    return 'Keine Songs passen zu $blocks und „$text“';
  }

  @override
  String get searchBlocksNoMatchHintMany =>
      'Entferne oben einen Baustein oder verknüpfe sie mit „oder“.';

  @override
  String get searchBlocksNoMatchHintOne =>
      'Versuch ein anderes Wort oder entferne den Baustein oben.';

  @override
  String get searchSwitchToOr => 'Zu „oder“ wechseln';

  @override
  String searchFilterName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'voice': 'Stimme',
      'style': 'Stil',
      'language': 'Sprache',
      'mood': 'Stimmung',
      'other': 'Instrumente',
    });
    return '$_temp0';
  }

  @override
  String searchFilterPicked(String name, int count) {
    return '$name, $count ausgewählt';
  }

  @override
  String get searchPickerFindStyle => 'Stil suchen';

  @override
  String get searchPickerFindInstrument => 'Instrument suchen';

  @override
  String get searchPickerHint =>
      'Tippen zum Hinzufügen. Ausgewähltes antippen, um es zu entfernen.';

  @override
  String get searchPickerFieldLabel => 'Label zum Hinzufügen suchen';

  @override
  String searchPickerStylesCapped(int shown, int total) {
    return 'Die $shown größten von $total Stilen. Tippe, um die übrigen zu finden.';
  }

  @override
  String get searchPickerKeepTyping => 'Tippe weiter, um mehr zu sehen.';

  @override
  String searchPickerNone(String query) {
    return 'Kein Label beginnt mit „$query“';
  }

  @override
  String get searchPickerNoneHint => 'Nur Labels, die deine Songs haben, werden aufgelistet.';

  @override
  String get searchPickerNotAnalysed =>
      'Labels erscheinen hier, sobald deine Songs analysiert sind.';

  @override
  String searchPickerShowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs anzeigen',
      one: '1 Song anzeigen',
    );
    return '$_temp0';
  }

  @override
  String get searchPickerDone => 'Fertig';

  @override
  String get nowPlayingPlayingFrom => 'Wiedergabe aus';

  @override
  String get nowPlayingClose => '„Läuft gerade“ schließen';

  @override
  String get nowPlayingNothing => 'Nichts wird abgespielt';

  @override
  String get nowPlayingAddFavourite => 'Zu Favoriten hinzufügen';

  @override
  String get nowPlayingRemoveFavourite => 'Aus Favoriten entfernen';

  @override
  String get nowPlayingAddedToFavourites => 'Zu Favoriten hinzugefügt';

  @override
  String get nowPlayingRemovedFromFavourites => 'Aus Favoriten entfernt';

  @override
  String get nowPlayingRepeatOff => 'Wiederholen aus';

  @override
  String get nowPlayingRepeatAll => 'Alle wiederholen';

  @override
  String get nowPlayingRepeatOne => 'Diesen Song wiederholen';

  @override
  String get aiTagOpenHint => 'Songinfos öffnen';

  @override
  String get nowPlayingSeek => 'Position im Song';

  @override
  String nowPlayingSeekValue(String position, String duration) {
    return '$position von $duration';
  }

  @override
  String get nowPlayingMoreLikeThis => 'Ähnliche Songs';

  @override
  String get nowPlayingSongInfo => 'Songinfos';

  @override
  String get nowPlayingQueue => 'Warteschlange';

  @override
  String nowPlayingMoreLikeSubtitle(String title) {
    return 'Songs in deiner Bibliothek, die ähnlich wie $title klingen.';
  }

  @override
  String get nowPlayingVeryClose => 'Sehr ähnlich';

  @override
  String get nowPlayingCloseMatch => 'Ähnlich';

  @override
  String get nowPlayingLooselySimilar => 'Entfernt ähnlich';

  @override
  String get nowPlayingMoreLikeNone =>
      'Noch klingt kein anderer Song in deiner Bibliothek ähnlich.';

  @override
  String get nowPlayingMoreLikeError =>
      'Ähnliche Songs konnten nicht gefunden werden. Versuch es später erneut.';

  @override
  String get nowPlayingPlayTheseNext => 'Diese als Nächstes spielen';

  @override
  String nowPlayingUpNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs, die so klingen',
      one: '1 Song, der so klingt',
    );
    return 'Als Nächstes: $_temp0';
  }

  @override
  String nowPlayingPlaySong(String title) {
    return '$title abspielen';
  }

  @override
  String nowPlayingSongInfoSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get nowPlayingRatingLabel => 'Deine Bewertung · optional';

  @override
  String nowPlayingRateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars Sterne',
      one: '1 Stern',
    );
    return '$_temp0';
  }

  @override
  String get nowPlayingRatingNote => 'Bewertungen kannst du in Playlists als Filter nutzen.';

  @override
  String get nowPlayingRatingNoteRated =>
      'Zum Löschen denselben Stern erneut antippen. Bewertungen kannst du in Playlists als Filter nutzen.';

  @override
  String get nowPlayingTagsLabel => 'Tags';

  @override
  String get nowPlayingNotAnalysed => 'Noch nicht analysiert';

  @override
  String get nowPlayingCantAnalyse => 'Nicht analysierbar';

  @override
  String get nowPlayingStyleLabel => 'Stil';

  @override
  String get nowPlayingVoiceLabel => 'Stimme';

  @override
  String get nowPlayingLanguageLabel => 'Sprache';

  @override
  String get nowPlayingTempoLabel => 'Tempo';

  @override
  String get nowPlayingKeyLabel => 'Tonart';

  @override
  String get nowPlayingMoodLabel => 'Stimmung';

  @override
  String get nowPlayingEnergyLabel => 'Energie';

  @override
  String get nowPlayingHintSure => 'Ziemlich sicher';

  @override
  String get nowPlayingHintMaybe => 'Nicht sicher, grob geschätzt';

  @override
  String get nowPlayingHintUnsure => 'Zu unsicher zum Benennen';

  @override
  String get nowPlayingFixedByYou => 'Von dir korrigiert';

  @override
  String get nowPlayingVocals => 'Mit Gesang';

  @override
  String get nowPlayingInstrumental => 'Instrumental';

  @override
  String get nowPlayingLanguageUnsure => 'Unsicher';

  @override
  String nowPlayingLanguageMaybe(String language) {
    return 'Vielleicht $language, zu unsicher zum Anzeigen';
  }

  @override
  String get nowPlayingNoSinging => 'Kein Gesang';

  @override
  String nowPlayingTempo(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'langsam',
      'medium': 'mittel',
      'other': 'schnell',
    });
    return '$bpm BPM ($_temp0)';
  }

  @override
  String get nowPlayingEnergyCalm => 'Ruhig';

  @override
  String get nowPlayingEnergyEnergetic => 'Energiegeladen';

  @override
  String get nowPlayingFile => 'Datei';

  @override
  String get nowPlayingLength => 'Länge';

  @override
  String get nowPlayingMenuLabel => 'Weitere Optionen';

  @override
  String get nowPlayingAdd => 'Hinzufügen';

  @override
  String get nowPlayingAddLabel => 'Zu Playlist hinzufügen';

  @override
  String get sleepTimerTitle => 'Sleeptimer';

  @override
  String get sleepTimerMenuOn => 'Sleeptimer · an';

  @override
  String get sleepTimerSubtitle => 'Die Musik blendet aus und stoppt.';

  @override
  String sleepTimerMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String get sleepTimerOneHour => '1 Stunde';

  @override
  String get sleepTimerEndOfSong => 'Ende dieses Songs';

  @override
  String get sleepTimerTurnOff => 'Timer ausschalten';

  @override
  String sleepTimerStopsIn(String time) {
    return 'Musik stoppt in $time';
  }

  @override
  String get sleepTimerStopsAfterSong => 'Musik stoppt nach diesem Song';

  @override
  String get sleepTimerCancel => 'Abbrechen';

  @override
  String get sleepTimerOff => 'Sleeptimer aus';

  @override
  String libraryJoined(String first, String second) {
    return '$first · $second';
  }

  @override
  String libraryChipCount(String label, int count) {
    return '$label  $count';
  }

  @override
  String get queueTitle => 'Warteschlange';

  @override
  String get queueClose => 'Warteschlange schließen';

  @override
  String get queueNowPlaying => 'LÄUFT GERADE';

  @override
  String queuePlayingFrom(String listName) {
    return 'Wiedergabe aus $listName';
  }

  @override
  String get queueAddedByYou => 'Von dir hinzugefügt';

  @override
  String queueAddedByYouCount(String songs) {
    return '$songs · als Nächstes';
  }

  @override
  String get queueUpNext => 'Als Nächstes';

  @override
  String queueThenFrom(String listName) {
    return 'Dann aus $listName';
  }

  @override
  String queueMoreSongs(int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      hidden,
      locale: localeName,
      other: '$hidden weitere Songs',
      one: '1 weiterer Song',
    );
    return '$_temp0';
  }

  @override
  String queueShowMore(int count) {
    return '$count mehr zeigen';
  }

  @override
  String get queuePlayNext => 'Als Nächstes spielen';

  @override
  String get queueRemove => 'Entfernen';

  @override
  String queueRemoved(String title) {
    return '„$title“ entfernt';
  }

  @override
  String queuePlaysNext(String title) {
    return '„$title“ kommt als Nächstes';
  }

  @override
  String queuePlaysNextCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs kommen als Nächstes',
      one: '1 Song kommt als Nächstes',
    );
    return '$_temp0';
  }

  @override
  String queueDragHandle(String title) {
    return '$title verschieben. Lange drücken und ziehen.';
  }

  @override
  String get queueEmptyTitle => 'Nichts in der Warteschlange';

  @override
  String get queueEmptyMessage => 'Nach diesem Song stoppt die Musik.';

  @override
  String get queuePlayMoreLikeThis => 'Mehr davon spielen';

  @override
  String queueHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs davor',
      one: '1 Song davor',
    );
    return '$_temp0';
  }

  @override
  String get queueNoHistory => 'Keine Songs davor';

  @override
  String queueHistoryShowingLast(int shown, int total) {
    return 'Die letzten $shown von $total angezeigt';
  }

  @override
  String queuePlaySong(String title) {
    return '$title abspielen';
  }

  @override
  String get queueClear => 'Leeren';

  @override
  String queueCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count von dir hinzugefügte Songs entfernt',
      one: '1 von dir hinzugefügter Song entfernt',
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
      'calm': 'Ruhig',
      'steady': 'Gleichmäßig',
      'other': 'Energiegeladen',
    });
    return '$_temp0';
  }

  @override
  String tagFixTitle(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Falscher Stil?',
      'language': 'Falsche Sprache?',
      'vocals': 'Gesang oder instrumental?',
      'bpm': 'Falsches Tempo?',
      'longFile': 'Mix oder ein Stück?',
      'other': 'Falsche Tonart?',
    });
    return '$_temp0';
  }

  @override
  String tagFixSongLine(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get tagFixBackToSongInfo => 'Zurück zu den Songinfos';

  @override
  String get aiTagMix => 'Mix aus vielen Songs';

  @override
  String aiTagMixStyle(String style) {
    return 'Mix · $style';
  }

  @override
  String get songInfoLongFileLabel => 'Lange Datei';

  @override
  String get songInfoLongFileMix => 'Mix aus vielen Songs';

  @override
  String get songInfoLongFileMixHint => 'Tempo und Tonart wechseln von Song zu Song';

  @override
  String get songInfoLongFileOnePiece => 'Ein Stück';

  @override
  String get songInfoLongFileOnePieceHint => 'Ein Song mit eigenem Tempo und eigener Tonart';

  @override
  String songInfoAppSaid(String value) {
    return 'Die App meinte: $value';
  }

  @override
  String get songInfoMixValue => 'Mix';

  @override
  String get songInfoMixChanges => 'Wechselt von Song zu Song';

  @override
  String get songInfoMixBlend => 'Eine Mischung des ganzen Mixes';

  @override
  String get songInfoMixBlendRough => 'Eine Mischung des ganzen Mixes, grob geschätzt';

  @override
  String get songInfoMixLanguage => 'Aus einem Teil des Mixes';

  @override
  String get tagFixAppGuessed => 'Die App hat geschätzt';

  @override
  String tagFixLongMixNote(int minutes, String word) {
    return 'Über $minutes Minuten, und „$word“ steht im Namen.';
  }

  @override
  String tagFixLongOnePieceNote(int minutes) {
    return 'Über $minutes Minuten, aber kein Wort wie „mix“ im Namen.';
  }

  @override
  String get tagFixThisIsMix => 'Das ist ein Mix';

  @override
  String get tagFixThisIsMixDetail =>
      'Viele Songs in einer Datei. Tempo und Tonart zeigen „Mix“, und er bleibt aus Tempo- und Tonartfiltern heraus.';

  @override
  String get tagFixThisIsOnePiece => 'Das ist ein Stück';

  @override
  String get tagFixThisIsOnePieceDetail =>
      'Ein langer Song oder ein langes Stück. Es zeigt eigenes Tempo und eigene Tonart.';

  @override
  String get tagFixMarkedMix => 'Als Mix markiert';

  @override
  String get tagFixMarkedOnePiece => 'Als ein Stück markiert';

  @override
  String get tagFixBackToApp => 'Zurück zur Schätzung der App';

  @override
  String get tagFixMixGuess => 'Mix (wechselt von Song zu Song)';

  @override
  String tagFixMixHeardTempo(int minutes, int bpm) {
    return 'In den mittleren $minutes Minuten hat die App $bpm BPM gehört.';
  }

  @override
  String tagFixMixHeardKey(int minutes, String key) {
    return 'In den mittleren $minutes Minuten hat die App $key gehört.';
  }

  @override
  String get tagFixAiGuessed => 'Die KI hat geschätzt';

  @override
  String get tagFixPickRight => 'Wähle die richtige Antwort';

  @override
  String tagFixStyleGuessNote(int percent) {
    return 'Songs erscheinen unter jeder Schätzung ab $percent%.';
  }

  @override
  String tagFixPercent(int percent) {
    return '$percent%';
  }

  @override
  String tagFixLanguageSure(int percent) {
    return '$percent% sicher';
  }

  @override
  String tagFixLanguageTooUnsure(int percent) {
    return '$percent% sicher, zu unsicher zum Anzeigen';
  }

  @override
  String get tagFixNoSinging => 'Kein Gesang';

  @override
  String get tagFixUnknown => 'Unbekannt';

  @override
  String get tagFixHasSinging => 'Mit Gesang';

  @override
  String get tagFixInstrumental => 'Instrumental';

  @override
  String tagFixTempoGuess(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'langsam',
      'medium': 'mittel',
      'other': 'schnell',
    });
    return 'Tempo $bpm BPM ($_temp0)';
  }

  @override
  String tagFixKeyGuess(String key) {
    return 'Tonart: $key';
  }

  @override
  String tagFixNoteName(String note) {
    String _temp0 = intl.Intl.selectLogic(note, {
      'C': 'C',
      'Cs': 'Cis',
      'D': 'D',
      'Eb': 'Es',
      'E': 'E',
      'F': 'F',
      'Fs': 'Fis',
      'G': 'G',
      'Ab': 'As',
      'A': 'A',
      'Bb': 'B',
      'other': 'H',
    });
    return '$_temp0';
  }

  @override
  String tagFixKeyValue(String note, String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'Dur', 'other': 'Moll'});
    return '$note-$_temp0';
  }

  @override
  String tagFixSearchHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Stil tippen, z. B. K-Pop',
      'other': 'Sprache tippen, z. B. Koreanisch',
    });
    return '$_temp0';
  }

  @override
  String tagFixSearchLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Stile suchen',
      'other': 'Sprachen suchen',
    });
    return '$_temp0';
  }

  @override
  String tagFixAiGuessPercent(int percent) {
    return 'Schätzung der KI, $percent%';
  }

  @override
  String get tagFixTheAisGuess => 'Die Schätzung der KI';

  @override
  String get tagFixTheAppsGuess => 'Die Schätzung der App';

  @override
  String get tagFixKeepTyping => 'Tippe weiter, um mehr zu sehen.';

  @override
  String tagFixNoMatch(String field, String typed) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Nichts beginnt mit „$typed“. Die KI kennt nur eine feste Liste von Stilen.',
      'other': 'Nichts beginnt mit „$typed“. Die KI kennt nur eine feste Liste von Sprachen.',
    });
    return '$_temp0';
  }

  @override
  String get tagFixNoSingingChoice => 'Ohne Gesang';

  @override
  String get tagFixNoSingingChoiceDetail =>
      'Markiert ihn als instrumental und entfernt die Sprache';

  @override
  String tagFixAlsoRemovesLanguage(String language) {
    return 'Entfernt auch die Sprache ($language)';
  }

  @override
  String get tagFixTempoSlower => '1 BPM langsamer';

  @override
  String get tagFixTempoFaster => '1 BPM schneller';

  @override
  String get tagFixTempoField => 'Tempo in BPM';

  @override
  String get tagFixBpm => 'BPM';

  @override
  String get tagFixTempoHelp =>
      'Tempo-Schätzungen sind oft halb oder doppelt so schnell wie in Wirklichkeit.';

  @override
  String tagFixHalfTempo(int bpm) {
    return 'Halb: $bpm BPM';
  }

  @override
  String tagFixDoubleTempo(int bpm) {
    return 'Doppelt: $bpm BPM';
  }

  @override
  String get tagFixSaveTempo => 'Tempo speichern';

  @override
  String get tagFixSaveKey => 'Tonart speichern';

  @override
  String get tagFixKeyNote => 'Grundton';

  @override
  String tagFixScale(String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'Dur', 'other': 'Moll'});
    return '$_temp0';
  }

  @override
  String get tagFixNone => 'Nichts davon / nicht taggen';

  @override
  String tagFixNoneDetail(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Der Song erscheint unter keinem Stil',
      'language': 'Keine Sprache wird angezeigt',
      'vocals': 'Die Stimme wird nicht angezeigt',
      'bpm': 'Kein Tempo wird angezeigt',
      'other': 'Keine Tonart wird angezeigt',
    });
    return '$_temp0';
  }

  @override
  String get tagFixStaysInApp =>
      'Deine Korrektur bleibt in dieser App. Sie wird nicht in die Musikdatei geschrieben.';

  @override
  String tagFixStyleSet(String style) {
    return 'Stil auf $style gesetzt';
  }

  @override
  String tagFixLanguageSet(String language) {
    return 'Sprache auf $language gesetzt';
  }

  @override
  String tagFixMoodSet(String mood) {
    return 'Stimmung auf $mood gesetzt';
  }

  @override
  String tagFixTempoSet(int bpm) {
    return 'Tempo auf $bpm BPM gesetzt';
  }

  @override
  String tagFixKeySet(String key) {
    return 'Tonart auf $key gesetzt';
  }

  @override
  String tagFixTagRemoved(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Stil-Tag entfernt',
      'language': 'Sprache entfernt',
      'vocals': 'Stimm-Tag entfernt',
      'bpm': 'Tempo-Tag entfernt',
      'other': 'Tonart-Tag entfernt',
    });
    return '$_temp0';
  }

  @override
  String get tagFixMarkedInstrumental => 'Als instrumental markiert';

  @override
  String get tagFixMarkedInstrumentalLanguageToo =>
      'Als instrumental markiert. Sprache auch entfernt.';

  @override
  String get tagFixMarkedSinging => 'Als mit Gesang markiert';

  @override
  String tagFixAiSaid(String value) {
    return 'KI meinte: $value';
  }

  @override
  String get tagFixBackToAi => 'Zurück zur Schätzung der KI';

  @override
  String get tagFixLoadError => 'Die Tags dieses Songs konnten nicht geladen werden.';

  @override
  String get tagFixSimilarTitle => 'Ähnliche Songs auch korrigieren?';

  @override
  String tagFixSimilarLanguage(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ähnlich klingende Songs sind auch mit $language getaggt. $language wird von ihnen entfernt.',
      one:
          '1 ähnlich klingender Song ist auch mit $language getaggt. $language wird davon entfernt.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarVoice(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ähnlich klingende Songs sind auch mit $language getaggt. Sie werden als instrumental markiert und $language entfernt.',
      one:
          '1 ähnlich klingender Song ist auch mit $language getaggt. Er wird als instrumental markiert und $language entfernt.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarStyle(int count, String style) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ähnlich klingende Songs sind auch mit $style getaggt und im selben Ordner. Ihre Stil-Tags werden entfernt.',
      one:
          '1 ähnlich klingender Song ist auch mit $style getaggt und im selben Ordner. Sein Stil-Tag wird entfernt.',
    );
    return '$_temp0';
  }

  @override
  String tagFixTaggedLanguage(String language, int percent) {
    return 'Getaggt als $language, $percent% sicher';
  }

  @override
  String tagFixTaggedStyle(String style) {
    return 'Getaggt als $style';
  }

  @override
  String get tagFixSimilarNote =>
      'Nur ein Vorschlag nach dem Klang der Songs. Entferne den Haken bei jedem Song, der stimmt.';

  @override
  String get tagFixNotNow => 'Nicht jetzt';

  @override
  String tagFixFixSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs korrigieren',
      one: '1 Song korrigieren',
      zero: 'Keine korrigieren',
    );
    return '$_temp0';
  }

  @override
  String tagFixFixedMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weitere Songs korrigiert',
      one: '1 weiterer Song korrigiert',
    );
    return '$_temp0';
  }

  @override
  String get queueAddedByYouBadge => 'Von dir hinzugefügt';

  @override
  String get languageEn => 'Englisch';

  @override
  String get languageZh => 'Chinesisch';

  @override
  String get languageDe => 'Deutsch';

  @override
  String get languageEs => 'Spanisch';

  @override
  String get languageRu => 'Russisch';

  @override
  String get languageKo => 'Koreanisch';

  @override
  String get languageFr => 'Französisch';

  @override
  String get languageJa => 'Japanisch';

  @override
  String get languagePt => 'Portugiesisch';

  @override
  String get languageTr => 'Türkisch';

  @override
  String get languagePl => 'Polnisch';

  @override
  String get languageCa => 'Katalanisch';

  @override
  String get languageNl => 'Niederländisch';

  @override
  String get languageAr => 'Arabisch';

  @override
  String get languageSv => 'Schwedisch';

  @override
  String get languageIt => 'Italienisch';

  @override
  String get languageId => 'Indonesisch';

  @override
  String get languageHi => 'Hindi';

  @override
  String get languageFi => 'Finnisch';

  @override
  String get languageVi => 'Vietnamesisch';

  @override
  String get languageHe => 'Hebräisch';

  @override
  String get languageUk => 'Ukrainisch';

  @override
  String get languageEl => 'Griechisch';

  @override
  String get languageMs => 'Malaiisch';

  @override
  String get languageCs => 'Tschechisch';

  @override
  String get languageRo => 'Rumänisch';

  @override
  String get languageDa => 'Dänisch';

  @override
  String get languageHu => 'Ungarisch';

  @override
  String get languageTa => 'Tamil';

  @override
  String get languageNo => 'Norwegisch';

  @override
  String get languageTh => 'Thai';

  @override
  String get languageUr => 'Urdu';

  @override
  String get languageHr => 'Kroatisch';

  @override
  String get languageBg => 'Bulgarisch';

  @override
  String get languageLt => 'Litauisch';

  @override
  String get languageLa => 'Latein';

  @override
  String get languageMi => 'Maori';

  @override
  String get languageMl => 'Malayalam';

  @override
  String get languageCy => 'Walisisch';

  @override
  String get languageSk => 'Slowakisch';

  @override
  String get languageTe => 'Telugu';

  @override
  String get languageFa => 'Persisch';

  @override
  String get languageLv => 'Lettisch';

  @override
  String get languageBn => 'Bengalisch';

  @override
  String get languageSr => 'Serbisch';

  @override
  String get languageAz => 'Aserbaidschanisch';

  @override
  String get languageSl => 'Slowenisch';

  @override
  String get languageKn => 'Kannada';

  @override
  String get languageEt => 'Estnisch';

  @override
  String get languageMk => 'Mazedonisch';

  @override
  String get languageBr => 'Bretonisch';

  @override
  String get languageEu => 'Baskisch';

  @override
  String get languageIs => 'Isländisch';

  @override
  String get languageHy => 'Armenisch';

  @override
  String get languageNe => 'Nepalesisch';

  @override
  String get languageMn => 'Mongolisch';

  @override
  String get languageBs => 'Bosnisch';

  @override
  String get languageKk => 'Kasachisch';

  @override
  String get languageSq => 'Albanisch';

  @override
  String get languageSw => 'Suaheli';

  @override
  String get languageGl => 'Galicisch';

  @override
  String get languageMr => 'Marathi';

  @override
  String get languagePa => 'Punjabi';

  @override
  String get languageSi => 'Singhalesisch';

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
  String get languageOc => 'Okzitanisch';

  @override
  String get languageKa => 'Georgisch';

  @override
  String get languageBe => 'Belarussisch';

  @override
  String get languageTg => 'Tadschikisch';

  @override
  String get languageSd => 'Sindhi';

  @override
  String get languageGu => 'Gujarati';

  @override
  String get languageAm => 'Amharisch';

  @override
  String get languageYi => 'Jiddisch';

  @override
  String get languageLo => 'Laotisch';

  @override
  String get languageUz => 'Usbekisch';

  @override
  String get languageFo => 'Färöisch';

  @override
  String get languageHt => 'Haitianisches Kreolisch';

  @override
  String get languagePs => 'Paschtu';

  @override
  String get languageTk => 'Turkmenisch';

  @override
  String get languageNn => 'Nynorsk';

  @override
  String get languageMt => 'Maltesisch';

  @override
  String get languageSa => 'Sanskrit';

  @override
  String get languageLb => 'Luxemburgisch';

  @override
  String get languageMy => 'Birmanisch';

  @override
  String get languageBo => 'Tibetisch';

  @override
  String get languageTl => 'Tagalog';

  @override
  String get languageMg => 'Madagassisch';

  @override
  String get languageAs => 'Assamesisch';

  @override
  String get languageTt => 'Tatarisch';

  @override
  String get languageHaw => 'Hawaiisch';

  @override
  String get languageLn => 'Lingala';

  @override
  String get languageHa => 'Hausa';

  @override
  String get languageBa => 'Baschkirisch';

  @override
  String get languageJw => 'Javanisch';

  @override
  String get languageSu => 'Sundanesisch';

  @override
  String get languageYue => 'Kantonesisch';

  @override
  String languageCodeFallback(String code) {
    return 'Sprachcode $code';
  }

  @override
  String instrumentTagName(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'Klavier',
      'synth': 'Synthesizer',
      'drums': 'Schlagzeug',
      'guitar': 'Gitarre',
      'other': 'Geige',
    });
    return '$_temp0';
  }

  @override
  String instrumentTagNameLower(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'Klavier',
      'synth': 'Synthesizer',
      'drums': 'Schlagzeug',
      'guitar': 'Gitarre',
      'other': 'Geige',
    });
    return '$_temp0';
  }

  @override
  String instrumentNoTag(String instrument) {
    return 'Ohne $instrument';
  }

  @override
  String tagKindName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'Stil',
      'language': 'Sprache',
      'mood': 'Stimmung',
      'other': 'Instrument',
    });
    return '$_temp0';
  }

  @override
  String get appSongInfoWrong => 'Falsch?';

  @override
  String get appSongInfoChange => 'Ändern';

  @override
  String get shuffleTitle => 'Zufallswiedergabe';

  @override
  String get shuffleScopeWholeLibrary => 'Ganze Bibliothek';

  @override
  String get shuffleKindOff => 'Aus';

  @override
  String get shuffleKindOffDetail => 'Songs laufen in Listenreihenfolge';

  @override
  String get shuffleKindRandom => 'Zufall';

  @override
  String get shuffleKindRandomDetail => 'Zufällige Reihenfolge';

  @override
  String get shuffleKindSimilarity => 'Zufall nach Ähnlichkeit';

  @override
  String get shuffleKindSimilarityDetail =>
      'Jeder nächste Song klingt wie der davor. Dieselbe Zuordnung wie bei „Ähnliche Songs“.';

  @override
  String shuffleButtonTooltip(String kind) {
    return 'Zufallswiedergabe: $kind';
  }

  @override
  String get onboardingWelcomeBody =>
      'Ein kostenloser Player für deine eigenen Songs. Er funktioniert offline und versteht deine Musik.';

  @override
  String get onboardingAccessBody =>
      'Android fragt nach „Musik und Audio“, damit die App die Songs auf diesem Handy finden und abspielen kann.';

  @override
  String get onboardingAccessFactOnlyAudio => 'Nur Musik- und Audiodateien';

  @override
  String get onboardingAccessFactOnlyAudioHint => 'Nicht deine Fotos, Videos oder andere Dateien.';

  @override
  String get onboardingAccessFactFilesKept => 'Deine Dateien bleiben, wie sie sind';

  @override
  String get onboardingAccessFactFilesKeptHint =>
      'Die App ändert oder löscht eine Datei nur, wenn du es willst.';

  @override
  String get onboardingAccessFactNothingSent => 'Nichts wird irgendwohin gesendet';

  @override
  String get onboardingAccessFactNothingSentHint => 'Deine Musik bleibt auf diesem Handy.';

  @override
  String get onboardingDeniedBody =>
      'Ohne Zugriff findet die App keine Songs. Tippe auf „Erneut versuchen“ und wähle „Zulassen“.';

  @override
  String get onboardingDeniedNote =>
      'Android fragt höchstens zweimal. Danach kann der Musikzugriff nur in den Einstellungen des Handys aktiviert werden.';

  @override
  String get onboardingBlockedTitle => 'Musikzugriff in den Einstellungen aktivieren';

  @override
  String get onboardingBlockedBody =>
      'Android fragt nicht erneut. Du kannst ihn trotzdem in den Handy-Einstellungen für diese App aktivieren.';

  @override
  String onboardingBlockedStepOpen(String button) {
    return 'Tippe auf $button.';
  }

  @override
  String onboardingBlockedStepPermissions(String permissions, String musicAndAudio) {
    return 'Tippe auf $permissions, dann auf $musicAndAudio.';
  }

  @override
  String onboardingBlockedStepAllow(String allow) {
    return 'Wähle $allow und komm dann zurück. Die App macht von selbst weiter.';
  }

  @override
  String get onboardingAndroidPermissions => 'Berechtigungen';

  @override
  String get onboardingAndroidMusicAndAudio => 'Musik und Audio';

  @override
  String get onboardingAndroidAllow => 'Zulassen';

  @override
  String get onboardingFoldersBody =>
      'Entferne den Haken bei Ordnern, die nicht in deine Bibliothek sollen, etwa Hörbücher oder Klingeltöne. So bleiben sie aus deinen Songs und Mixen heraus.';

  @override
  String onboardingFoldersSummary(String songs, String folders) {
    return '$songs in $folders';
  }

  @override
  String onboardingFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ordner',
      one: '1 Ordner',
    );
    return '$_temp0';
  }

  @override
  String onboardingFoldersSummarySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Ordner übersprungen. Ihre Songs bleiben außerhalb der App, werden aber nicht gelöscht.',
      one:
          '1 Ordner übersprungen. Seine Songs bleiben außerhalb der App, werden aber nicht gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersSummaryAllTicked => 'Alle angehakt';

  @override
  String onboardingFoldersLookLikeNotMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Ordner sahen nach Hörbüchern oder Klingeltönen aus und sind daher nicht angehakt.',
      one: '1 Ordner sah nach Hörbüchern oder Klingeltönen aus und ist daher nicht angehakt.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersNoneLookLikeNotMusic =>
      'Keiner deiner Ordner sieht nach Hörbüchern oder Klingeltönen aus.';

  @override
  String onboardingFolderLooksLike(String kind) {
    return 'sieht aus wie $kind';
  }

  @override
  String onboardingFolderRowHint(String songs, String looksLike) {
    return '$songs · $looksLike';
  }

  @override
  String get onboardingAnalysisBody =>
      'Die App hört jeden Song einmal an und erkennt Stil, Stimmung und Tempo. Darauf bauen „Ähnliche Songs“ und die Mixe auf der Startseite auf.';

  @override
  String get onboardingAnalysisFactOnPhone => 'Auf diesem Handy';

  @override
  String get onboardingAnalysisFactOnPhoneHint =>
      'Nichts verlässt das Handy, und es funktioniert offline.';

  @override
  String get onboardingAnalysisFactBackground => 'Im Hintergrund';

  @override
  String get onboardingAnalysisFactBackgroundHint => 'Du kannst die App weiter nutzen.';

  @override
  String get onboardingAnalysisFactCharging => 'Am schnellsten beim Laden';

  @override
  String shuffleSheetStartList(String list) {
    return '$list in neuer Reihenfolge starten.';
  }

  @override
  String get shuffleSheetStartLibrary => 'Die ganze Bibliothek mischen.';

  @override
  String shuffleSheetPlayingFrom(String list) {
    return 'Wiedergabe aus $list. Ändert, was als Nächstes kommt.';
  }

  @override
  String shuffleSimilarityPartial(int analysed, int total) {
    return '$analysed von $total Songs sind bisher analysiert. Der Rest folgt danach in zufälliger Reihenfolge.';
  }

  @override
  String get shuffleSimilarityAiOff => 'Braucht KI-Funktionen. Sie sind in den Einstellungen aus.';

  @override
  String get shuffleSimilarityNoSongsAnalysed =>
      'Braucht die Songanalyse. Noch ist kein Song analysiert. Starte sie in den Einstellungen.';

  @override
  String get shuffleSimilarityAnalysing =>
      'Braucht die Songanalyse. Die Analyse läuft; das geht, sobald die ersten Songs fertig sind.';

  @override
  String get shuffleSimilarityNoneInList => 'Noch keiner dieser Songs ist analysiert.';

  @override
  String shuffleCoversList(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mischt die $count Songs in $list',
      one: 'Mischt den 1 Song in $list',
    );
    return '$_temp0';
  }

  @override
  String shuffleCoversLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mischt alle $count Songs',
      one: 'Mischt den 1 Song',
    );
    return '$_temp0';
  }

  @override
  String get shuffleDone => 'Fertig';

  @override
  String get shuffleOn => 'Zufallswiedergabe an';

  @override
  String get shuffleSimilarityOn => 'Zufall nach Ähnlichkeit an';

  @override
  String get shuffleOffSnack => 'Zufall aus · zurück zur Listenreihenfolge';

  @override
  String get shuffleOptions => 'Optionen';

  @override
  String shuffleSnackFromPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 aus Playlist „$name“';
  }

  @override
  String shuffleSnackFromSmartPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 aus smarter Playlist „$name“';
  }

  @override
  String shuffleSnackFromMix(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 aus dem Mix „$name“';
  }

  @override
  String shuffleSnackFromAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 vom Album „$name“';
  }

  @override
  String shuffleSnackByArtist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 von $name';
  }

  @override
  String shuffleSnackFromFolder(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 aus Ordner „$name“';
  }

  @override
  String shuffleSnackFromStyle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 im Stil „$name“';
  }

  @override
  String shuffleSnackFromLanguage(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 auf $name';
  }

  @override
  String shuffleSnackFromFavourites(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 aus Favoriten';
  }

  @override
  String shuffleSnackFromSearch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 aus deinen Suchergebnissen';
  }

  @override
  String shuffleSnackFromRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 aus „Zuletzt gespielt“';
  }

  @override
  String shuffleSnackFromMostPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 aus „Am meisten gespielt“';
  }

  @override
  String shuffleSnackFromOther(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 aus „$name“';
  }

  @override
  String shuffleSnackFromMood(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 mit Tag „$name“';
  }

  @override
  String shuffleSnackFromInstrument(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 mit $name';
  }

  @override
  String shuffleSnackFromProgression(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 mit der Akkordfolge „$name“';
  }

  @override
  String shuffleSnackFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 aus deiner Bibliothek';
  }

  @override
  String shuffleSnackWholeLibrary(int count) {
    return 'alle $count Songs in deiner Bibliothek';
  }

  @override
  String shuffleSnackRandom(String what) {
    return 'Zufallswiedergabe: $what';
  }

  @override
  String shuffleSnackSimilarity(String what) {
    return 'Zufall nach Ähnlichkeit · $what';
  }

  @override
  String shuffleSnackTapAgain(String message) {
    return '$message · Nochmal tippen für „Zufall nach Ähnlichkeit“';
  }

  @override
  String get shuffleSnackSimilarityExplained =>
      'Zufall nach Ähnlichkeit · Jeder nächste Song klingt wie der davor.';

  @override
  String shuffleSnackSimilarityExplainedPartial(int analysed, int total) {
    return 'Zufall nach Ähnlichkeit · Jeder nächste Song klingt wie der davor. $analysed von $total sind analysiert; der Rest folgt danach.';
  }

  @override
  String get shuffleTapHintTurnOn => 'Zufallswiedergabe einschalten';

  @override
  String get shuffleTapHintNext => 'Zufallswiedergabe ändern';

  @override
  String get shuffleTapHintTurnOff => 'Zufallswiedergabe ausschalten';

  @override
  String get shuffleMoreWays => 'Weitere Mischoptionen';

  @override
  String get shuffleRowOff => 'Zufallswiedergabe ist aus';

  @override
  String get shuffleRowOn => 'Zufallswiedergabe ist an';

  @override
  String get shuffleRowSimilarityOn => 'Zufall nach Ähnlichkeit ist an';

  @override
  String get shuffleRowSimilarityDetail => 'Jeder nächste Song klingt wie der davor';

  @override
  String shuffleUpNextShuffled(String songs) {
    return '$songs · gemischt';
  }

  @override
  String shuffleUpNextShuffledBySimilarity(String songs) {
    return '$songs · nach Ähnlichkeit gemischt';
  }

  @override
  String get shuffleWholeLibrary => 'Ganze Bibliothek mischen';

  @override
  String shuffleEmptyQueueHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '„Ganze Bibliothek mischen“ spielt alle $count Songs in zufälliger Reihenfolge.',
      one: '„Ganze Bibliothek mischen“ spielt den 1 Song in zufälliger Reihenfolge.',
    );
    return '$_temp0';
  }

  @override
  String get shuffleEmptyQueueMoreLikeThisHint =>
      '„Ähnliche Songs“ fügt Songs hinzu, die wie dieser klingen.';

  @override
  String get shuffleAiOffFallback =>
      'KI-Funktionen aus, daher ist „Zufall nach Ähnlichkeit“ jetzt einfacher Zufall';

  @override
  String tagFamilyFixTitle(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Falsche Stimmung?',
      'other': 'Falsches Instrument?',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyShown => 'Wird angezeigt';

  @override
  String get tagFamilyNotShown => 'Wird nicht angezeigt';

  @override
  String tagFamilyMoodRule(int percent) {
    return 'Eine Stimmung erscheint, wenn die KI mindestens $percent% sicher ist. Die stärkste der ersten vier erscheint immer. Ein Song, der Traurig und Entspannt ist, zeigt nur Traurig.';
  }

  @override
  String get tagFamilyTurnOnMoods => 'Alle passenden Stimmungen einschalten';

  @override
  String get tagFixSaveMood => 'Stimmung speichern';

  @override
  String tagFamilyInstrumentRule(int rank, int percent) {
    return 'Ein Instrument erscheint, wenn es zu den $rank gehört, die die KI am stärksten hört, ab $percent%.';
  }

  @override
  String tagFamilyRemovesTag(String tag) {
    return 'Entfernt $tag von diesem Song';
  }

  @override
  String get tagFamilyAddMissing => 'Fehlendes hinzufügen';

  @override
  String tagFamilyAiSure(int percent) {
    return 'Die KI: $percent% sicher';
  }

  @override
  String tagFamilyNoneDetail(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Keine Stimmung wird angezeigt',
      'other': 'Kein Instrument wird angezeigt',
    });
    return '$_temp0';
  }

  @override
  String tagFamilyRemoved(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Stimmungs-Tags entfernt',
      'other': 'Instrument-Tags entfernt',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyNone => 'Keine';

  @override
  String get songInfoInstrumentsLabel => 'Instrumente';

  @override
  String songInfoTagChipLabel(String tag) {
    return '$tag. Falsch? Ändern';
  }

  @override
  String get songInfoAddInstrument => 'Instrument hinzufügen';

  @override
  String get stylesMoodsAndInstruments => 'Stimmungen und Instrumente';

  @override
  String get songInfoMoodSeparator => ' · ';

  @override
  String get songInfoInstrumentsWrongLabel => 'Instrumente falsch? Ändern';

  @override
  String get songInfoNotTagged => 'Nicht getaggt';

  @override
  String get songInfoNoStyle => 'Kein Stil';

  @override
  String get songInfoNoLanguage => 'Keine Sprache';

  @override
  String get songInfoLanguageNotShown => 'Nicht angezeigt';

  @override
  String songInfoLanguageHiddenHint(String language) {
    return 'Du hast $language ausgeblendet. Zeig die Sprache unter Bibliothek › Stile wieder an.';
  }

  @override
  String get songInfoLanguageRemovedHint => 'Entfernt, als du ihn als instrumental markiert hast';

  @override
  String songInfoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String songInfoRowWrongLabel(String label) {
    return '$label ist falsch? Ändern';
  }

  @override
  String get songInfoLoudnessLabel => 'Lautstärke';

  @override
  String songInfoLoudnessValue(String loudness) {
    return '$loudness LUFS';
  }

  @override
  String get songInfoLoudnessNotMeasured => 'Noch nicht gemessen';

  @override
  String get songInfoLoudnessCantMeasure => 'Nicht messbar';

  @override
  String get songInfoLoudnessFromTag => 'Aus dem ReplayGain-Tag der Datei';

  @override
  String songInfoLoudnessDbLouder(String db) {
    return '$db dB lauter';
  }

  @override
  String songInfoLoudnessDbQuieter(String db) {
    return '$db dB leiser';
  }

  @override
  String songInfoLoudnessTarget(String target, String name) {
    return 'dein Ziel von $target LUFS ($name)';
  }

  @override
  String songInfoLoudnessTargetUnnamed(String target) {
    return 'dein Ziel von $target LUFS';
  }

  @override
  String songInfoLoudnessReaches(String change, String output, String target) {
    return 'Die Lautstärkeangleichung macht ihn über $output $change, um $target zu erreichen.';
  }

  @override
  String songInfoLoudnessMostAdded(String change, String output, String missing, String target) {
    return 'Die Lautstärkeangleichung macht ihn über $output $change, mehr fügt Suzu nicht hinzu. Er bleibt $missing als $target.';
  }

  @override
  String songInfoLoudnessMostTaken(String change, String output, String missing, String target) {
    return 'Die Lautstärkeangleichung macht ihn über $output $change, mehr nimmt Suzu nicht weg. Er bleibt $missing als $target.';
  }

  @override
  String songInfoLoudnessOnTarget(String target) {
    return 'Passt schon für $target, daher lässt die Lautstärkeangleichung ihn, wie er ist.';
  }

  @override
  String songInfoLoudnessOff(String output) {
    return 'Die Lautstärkeangleichung ist für $output aus, daher ändert sie diesen Song nicht.';
  }

  @override
  String get songInfoLoudnessNextStart => 'Gilt ab dem nächsten Abspielen des Songs.';

  @override
  String songInfoLoudnessUnknownUnchanged(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'Der Song ist vielleicht stumm, zu kurz oder beschädigt, daher',
      'other': 'Suzu misst ihn bei der Analyse. Bis dahin',
    });
    return '$_temp0 lässt die Lautstärkeangleichung ihn, wie er ist.';
  }

  @override
  String songInfoLoudnessUnknownChanged(String why, String change, String loudness) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'Der Song ist vielleicht stumm, zu kurz oder beschädigt, daher',
      'other': 'Suzu misst ihn bei der Analyse. Bis dahin',
    });
    return '$_temp0 macht die Lautstärkeangleichung ihn $change, als hätte er $loudness LUFS.';
  }

  @override
  String songInfoLoudnessUnknownOff(String why, String output) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'Der Song ist vielleicht stumm, zu kurz oder beschädigt.',
      'other': 'Suzu misst ihn bei der Analyse.',
    });
    return '$_temp0 Die Lautstärkeangleichung ist für $output aus, daher ändert sie diesen Song nicht.';
  }

  @override
  String get songInfoLoudnessSoftening =>
      '„Laute Stellen dämpfen“ senkt zusätzlich laute Stellen darin.';

  @override
  String get songInfoLoudnessUnit =>
      'LUFS ist die Einheit dafür, wie laut ein Song im Durchschnitt klingt.';

  @override
  String get songInfoLoudnessScaleQuieter => 'Leiser';

  @override
  String get songInfoLoudnessScaleLouder => 'Lauter';

  @override
  String get songInfoLoudnessKeyFile => 'Die Datei';

  @override
  String get songInfoLoudnessKeyAfter => 'Nach Angleichung';

  @override
  String get songInfoLoudnessKeyTarget => 'Dein Ziel';

  @override
  String get songInfoLoudnessSettings => 'Einstellungen zur Lautstärkeangleichung';

  @override
  String tagFixFamilyTagRemoved(String tag) {
    return '$tag entfernt';
  }

  @override
  String tagFixFamilyTagAdded(String tag) {
    return '$tag hinzugefügt';
  }

  @override
  String tagFixAiGuessAlsoRemovesLanguage(String language) {
    return 'Die Schätzung der KI. Entfernt auch die Sprache ($language)';
  }

  @override
  String stylesTagChipLabel(String label, String kind, String songs) {
    return '$label, $kind, $songs';
  }

  @override
  String get libraryFilterInstruments => 'Instrumente';

  @override
  String analysisRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done von $total Songs analysiert',
      one: '$done von 1 Song analysiert',
    );
    return '$_temp0';
  }

  @override
  String analysisStarting(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Analyse von $total Songs startet',
      one: 'Analyse von 1 Song startet',
    );
    return '$_temp0';
  }

  @override
  String get analysisTimeLeftNotKnown => 'Restzeit wird berechnet';

  @override
  String get analysisTimeLeftUnderAMinute => 'Noch weniger als eine Minute';

  @override
  String analysisTimeLeftMinutes(int minutes) {
    return 'Noch ca. $minutes Min.';
  }

  @override
  String analysisTimeLeftHours(int hours) {
    return 'Noch ca. $hours Std.';
  }

  @override
  String analysisTimeLeftHoursMinutes(int hours, int minutes) {
    return 'Noch ca. $hours Std. $minutes Min.';
  }

  @override
  String get analysisWaitingForCharging => 'Pausiert · wartet aufs Laden';

  @override
  String analysisSongsDone(int done, int total) {
    return '$done von $total Songs fertig';
  }

  @override
  String analysisSongsAnalysed(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done von $total Songs analysiert',
      one: '$done von 1 Song analysiert',
    );
    return '$_temp0';
  }

  @override
  String get analysisStartNow => 'Jetzt starten';

  @override
  String get analysisStartedNowSnack => 'Analyse läuft jetzt, ohne aufs Laden zu warten';

  @override
  String settingsAiAllAnalysed(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Alle $total Songs analysiert',
      one: '1 Song analysiert',
    );
    return '$_temp0';
  }

  @override
  String settingsAiNotRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$done von $total Songs analysiert · läuft nicht',
      zero: 'Nicht gestartet',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStart => 'Songanalyse starten';

  @override
  String settingsAnalysisStartSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Songs noch nicht analysiert. Du hast bei der Einrichtung „Nicht jetzt“ gewählt.',
      one: '1 Song noch nicht analysiert. Du hast bei der Einrichtung „Nicht jetzt“ gewählt.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStartButton => 'Starten';

  @override
  String get settingsAnalysisStartsWhenCharging => 'Die Songanalyse startet, wenn das Handy lädt';

  @override
  String get settingsAnalysisStarted => 'Songanalyse gestartet';

  @override
  String get settingsAnalysisChargingOnly => 'Nur beim Laden analysieren';

  @override
  String get settingsAnalysisPause => 'Songanalyse pausieren';

  @override
  String get settingsAnalysisPauseButton => 'Pausieren';

  @override
  String get settingsAnalysisPaused => 'Songanalyse ist pausiert';

  @override
  String settingsAnalysisNotAnalysedYet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs noch nicht analysiert.',
      one: '1 Song noch nicht analysiert.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisResume => 'Fortsetzen';

  @override
  String onboardingDoneAnalysingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alles bereit. $count Songs werden im Hintergrund analysiert.',
      one: 'Alles bereit. 1 Song wird im Hintergrund analysiert.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingDoneAnalysing =>
      'Alles bereit. Deine Songs werden im Hintergrund analysiert.';

  @override
  String get onboardingDoneWhenCharging =>
      'Alles bereit. Die Analyse startet, wenn das Handy lädt.';

  @override
  String get onboardingDoneNotNow =>
      'Alles bereit. Starte die Songanalyse jederzeit in den Einstellungen.';

  @override
  String get speedPitchTitle => 'Geschwindigkeit und Tonhöhe';

  @override
  String get speedPitchSubtitle => 'Für diesen Song und die danach, bis du zurücksetzt.';

  @override
  String speedPitchSetBySound(String what, String sound) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': '„$sound“ legt diese Geschwindigkeit fest. Eine Änderung hier ändert deine Effekte.',
      'pitch': '„$sound“ legt diese Tonhöhe fest. Eine Änderung hier ändert deine Effekte.',
      'other':
          '„$sound“ legt Geschwindigkeit und Tonhöhe fest. Eine Änderung hier ändert deine Effekte.',
    });
    return '$_temp0';
  }

  @override
  String speedPitchSetByEffects(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': 'Deine Effekte legen diese Geschwindigkeit fest. Eine Änderung hier ändert sie.',
      'pitch': 'Deine Effekte legen diese Tonhöhe fest. Eine Änderung hier ändert sie.',
      'other':
          'Deine Effekte legen Geschwindigkeit und Tonhöhe fest. Eine Änderung hier ändert sie.',
    });
    return '$_temp0';
  }

  @override
  String get speedPitchSpeed => 'Geschwindigkeit';

  @override
  String get speedPitchPitch => 'Tonhöhe';

  @override
  String get speedPitchReset => 'Zurücksetzen';

  @override
  String get speedPitchResetSpeed => 'Geschwindigkeit zurücksetzen';

  @override
  String get speedPitchResetPitch => 'Tonhöhe zurücksetzen';

  @override
  String get speedPitchFollowsSpeed => 'Tonhöhe folgt Geschwindigkeit';

  @override
  String get speedPitchFollowsSpeedHint =>
      'Wie eine Schallplatte: langsamer klingt tiefer, schneller klingt höher.';

  @override
  String get speedPitchFooter =>
      'Die Tonhöhe verschiebt die Tonart nach oben oder unten, ohne die Geschwindigkeit zu ändern.';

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
    return 'Geschwindigkeit und Tonhöhe geändert: $value. Geschwindigkeit und Tonhöhe öffnen';
  }

  @override
  String get settingsGroupPlayback => 'Wiedergabe';

  @override
  String get settingsBatteryHelper => 'Stoppt die Musik im Hintergrund?';

  @override
  String get settingsBatteryHelperSubtitle => 'Akku-Hilfe: Schritte für Samsung, Xiaomi, Pixel';

  @override
  String get playbackRowTitle => 'Wiedergabe';

  @override
  String get playbackRowSubtitle => 'Lückenlos, Blenden, Startseite';

  @override
  String get playbackPageTitle => 'Wiedergabe';

  @override
  String get playbackGroupBetweenSongs => 'Zwischen Songs';

  @override
  String get playbackGapless => 'Lückenlose Wiedergabe';

  @override
  String get playbackGaplessSubtitle =>
      'Keine Stille zwischen Titeln eines durchgehenden Albums, wie bei einer Liveaufnahme';

  @override
  String get playbackSongFade => 'Zwischen Songs überblenden';

  @override
  String get playbackSongFadeOff => 'Aus';

  @override
  String get playbackSongFadeShort => 'Kurz';

  @override
  String get playbackSongFadeLong => 'Lang';

  @override
  String get playbackSongFadeOffSubtitle => 'Songs laufen nacheinander.';

  @override
  String get playbackSongFadeShortSubtitle =>
      'Das Ende jedes Songs blendet aus und der nächste blendet ein, über 2 Sekunden.';

  @override
  String get playbackSongFadeLongSubtitle =>
      'Das Ende jedes Songs blendet aus und der nächste blendet ein, über 6 Sekunden.';

  @override
  String get playbackFadeOnPause => 'Blenden bei Pause und Abspielen';

  @override
  String get playbackFadeOnPauseSubtitle =>
      'Die Lautstärke wird sanft aus- und eingeblendet statt abrupt gestoppt';

  @override
  String get playbackGroupStartStop => 'Starten und Stoppen';

  @override
  String get playbackStartPage => 'App öffnen mit';

  @override
  String get playbackStartHome => 'Start';

  @override
  String get playbackStartLibrary => 'Bibliothek';

  @override
  String get playbackStartLast => 'Letzte Seite';

  @override
  String playbackStartSnack(String page) {
    return 'Beim nächsten Mal öffnet die App mit $page';
  }

  @override
  String get playbackStartLastSnack =>
      'Beim nächsten Mal öffnet die App mit der Seite, die du verlassen hast';

  @override
  String get playbackResumeAfterCall => 'Nach Anruf fortsetzen';

  @override
  String get playbackResumeAfterCallSubtitle =>
      'Die Musik pausiert bei einem Anruf und spielt danach weiter';

  @override
  String get playbackHeadphones => 'Abspielen beim Einstecken von Kopfhörern';

  @override
  String get playbackHeadphonesSubtitle => 'Kabel- und USB-Kopfhörer';

  @override
  String get playbackGroupAdvanced => 'Erweitert';

  @override
  String get playbackSkipSilence => 'Stille überspringen';

  @override
  String get playbackSkipSilenceSubtitle =>
      'Überspringt lange leise Stellen am Anfang und Ende von Songs';

  @override
  String get batteryHelperTitle => 'Akku-Hilfe';

  @override
  String get batteryHelperIntro =>
      'Manche Handys schließen Apps im Hintergrund, um Akku zu sparen, dann stoppt die Musik bei ausgeschaltetem Bildschirm. Mit diesen Schritten spielt die App weiter.';

  @override
  String get batteryUseOptimisedTitle => 'Akkunutzung: Optimiert';

  @override
  String get batteryUseOptimisedBody => 'Android kann die Musik nach einer Weile stoppen.';

  @override
  String get batteryUseUnrestrictedTitle => 'Akkunutzung: Uneingeschränkt';

  @override
  String get batteryUseUnrestrictedBody => 'Android stoppt die Musik nicht.';

  @override
  String get batteryUseRestrictedTitle => 'Akkunutzung: Eingeschränkt';

  @override
  String get batteryUseRestrictedBody =>
      'Android stoppt die Musik, wenn die App im Hintergrund ist. Wähle „Uneingeschränkt“.';

  @override
  String get batteryUseUnknownTitle =>
      'Die App konnte die Akkunutzung auf diesem Handy nicht prüfen';

  @override
  String get batteryUseUnknownBody =>
      'Wenn die Musik bei ausgeschaltetem Bildschirm stoppt, folge den Schritten unten.';

  @override
  String get batteryOpenSettings => 'Akku-Einstellungen öffnen';

  @override
  String get batteryOpenSettingsFailed =>
      'Die Akku-Einstellungen konnten nicht geöffnet werden. Öffne die Einstellungen-App, dann „Apps“.';

  @override
  String get batteryStepsHeader => 'Schritte für dein Handy';

  @override
  String get batteryPhoneBrand => 'Handymarke';

  @override
  String get batteryBrandSamsung => 'Samsung';

  @override
  String get batteryBrandXiaomi => 'Xiaomi';

  @override
  String get batteryBrandPixel => 'Pixel';

  @override
  String get batteryBrandOther => 'Andere';

  @override
  String batteryStepsSamsung(String app) {
    return 'Öffne Einstellungen › Apps › $app › Akku.\nWähle „Uneingeschränkt“.\nÖffne Einstellungen › Akku › Nutzungslimits im Hintergrund.\nPrüfe, dass $app nicht unter „Apps im Standby“ oder „Apps im Tiefschlaf“ steht. Du kannst sie zu „Apps, die nie im Standby sind“ hinzufügen.';
  }

  @override
  String batteryStepsXiaomi(String app) {
    return 'Öffne Einstellungen › Apps › Apps verwalten › $app.\nAktiviere „Autostart“.\nTippe auf „Akkusparmodus“ und wähle „Keine Beschränkungen“.\nÖffne die letzten Apps, halte $app gedrückt und tippe auf das Schloss. Dann läuft sie beim Schließen weiter.';
  }

  @override
  String batteryStepsPixel(String app) {
    return 'Öffne Einstellungen › Apps › $app › App-Akkunutzung.\nWähle „Uneingeschränkt“.';
  }

  @override
  String batteryStepsOther(String app) {
    return 'Öffne Einstellungen › Apps › $app.\nSuche „Akku“ und wähle „Uneingeschränkt“, „Keine Beschränkungen“ oder „Nicht optimieren“.';
  }

  @override
  String get batteryNotePixel =>
      'Pixel-Handys stoppen Musik selten. Mach das nur, wenn es passiert.';

  @override
  String get batteryNoteOther => 'Auf dontkillmyapp.com gibt es Schritte für die meisten Marken.';

  @override
  String get batteryCheckHeader => 'Prüfen, ob es klappt';

  @override
  String get batteryCheckLockTitle => 'Spiel einen Song und sperre das Handy';

  @override
  String get batteryCheckLockBody =>
      'Lass es 10 Minuten liegen. Wenn die Musik noch läuft, bist du fertig.';

  @override
  String get batteryCheckSaverTitle => 'Der Energiesparmodus kann sie trotzdem stoppen';

  @override
  String get batteryCheckSaverBody =>
      'Ist der Energiesparmodus an, stoppen manche Handys alle Hintergrund-Apps.';

  @override
  String get batteryCredit =>
      'Die Schritte folgen dontkillmyapp.com. Menünamen unterscheiden sich je nach Handymodell und Android-Version.';

  @override
  String get statsListening => 'Hören';

  @override
  String get statsListeningTime => 'Hörzeit';

  @override
  String statsWeekAgo(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'Vor $weeks Wochen',
      one: 'Letzte Woche',
      zero: 'Diese Woche',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours Std. $minutes Min.';
  }

  @override
  String statsMinutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String statsHours(int hours) {
    return '$hours Std.';
  }

  @override
  String statsChartValue(String name, String time) {
    return '$name: $time';
  }

  @override
  String statsTotalWeeks(int weeks, String biggest) {
    return 'Über die letzten $weeks Wochen. $biggest';
  }

  @override
  String statsBiggestWeek(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'Deine stärkste Woche war vor $weeks Wochen.',
      one: 'Letzte Woche war deine stärkste.',
      zero: 'Diese Woche war deine stärkste.',
    );
    return '$_temp0';
  }

  @override
  String statsPerDay(String time) {
    return 'Das sind etwa $time pro Tag in den letzten 7 Tagen.';
  }

  @override
  String get statsDaysChart => 'Gespielte Zeit pro Tag';

  @override
  String get statsTimeOfDay => 'Tageszeit';

  @override
  String statsBusiestHour(String time) {
    return 'deine stärkste Stunde, $time';
  }

  @override
  String get statsHoursChart => 'Gespielte Zeit je Stunde des Tages';

  @override
  String statsUntil(String time, String end) {
    return '$time bis $end';
  }

  @override
  String statsHourRange(String start, String end) {
    return '$start bis $end';
  }

  @override
  String get statsMornings => 'Du hörst am meisten morgens.';

  @override
  String get statsAfternoons => 'Du hörst am meisten nachmittags.';

  @override
  String get statsEvenings => 'Du hörst am meisten abends.';

  @override
  String get statsLateNights => 'Du hörst am meisten spätnachts.';

  @override
  String get statsDayOfWeek => 'Wochentag';

  @override
  String statsInWeeks(String time, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks Wochen',
      one: 'den letzten 7 Tagen',
    );
    return '$time in $_temp0';
  }

  @override
  String get statsWeekdaysChart => 'Gespielte Zeit je Wochentag';

  @override
  String statsWeekdayShare(String day, int percent) {
    return '$day allein macht $percent% deiner Hörzeit aus.';
  }

  @override
  String get statsTopSong => 'Top-Song';

  @override
  String statsTopSongPlays(int count, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Du hast ihn $count-mal gespielt',
      one: 'Du hast ihn einmal gespielt',
    );
    return '$_temp0 in $weeks Wochen.';
  }

  @override
  String get statsTopArtist => 'Top-Künstler';

  @override
  String statsTopArtistPlays(String plays) {
    return '$plays.';
  }

  @override
  String statsTopArtistLead(String plays, int more, String artist) {
    return '$plays, $more mehr als $artist.';
  }

  @override
  String statsTopArtistTie(String plays, String artist) {
    return '$plays, genauso viele wie $artist.';
  }

  @override
  String get statsChooseCard => 'Karte wählen';

  @override
  String statsCardOf(int number, int count) {
    return 'Karte $number von $count';
  }

  @override
  String get statsListeningEmptyTitle => 'Meistgespielt, Top-Künstler, Zeit pro Woche';

  @override
  String get statsListeningEmptyText => 'Zählt ab deinem ersten Abspielen.';

  @override
  String get statsLoadError => 'Deine Hörstatistiken konnten nicht geladen werden';

  @override
  String get statsYourLibrary => 'Deine Bibliothek';

  @override
  String statsSongsOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Songs auf diesem Handy',
      one: 'Song auf diesem Handy',
    );
    return '$_temp0';
  }

  @override
  String get statsVocalsTitle => 'Gesang und Instrumental';

  @override
  String get statsWithVocals => 'mit Gesang';

  @override
  String get statsInstrumental => 'instrumental';

  @override
  String statsVocalsSplit(int vocals, int instrumental) {
    return '$vocals mit Gesang, $instrumental instrumental';
  }

  @override
  String get statsSoFar => 'Bisher';

  @override
  String get statsTopStyles => 'Top-Stile';

  @override
  String get statsMoods => 'Stimmungen';

  @override
  String get statsTopLanguages => 'Meistgesungene Sprachen';

  @override
  String get statsNoneAnalysed => 'Noch keine Songs analysiert.';

  @override
  String get statsNoneDetected => 'In deinen Songs nichts erkannt.';

  @override
  String searchShowingResultsFor(String words) {
    return 'Ergebnisse für $words';
  }

  @override
  String get searchGroupLyrics => 'Songtexte';

  @override
  String get searchLyricsSearching => 'Songtexte werden durchsucht…';

  @override
  String get searchLyricsNone => 'Keine passenden Songtexte auf diesem Handy';

  @override
  String searchLyricLine(String line) {
    return '„$line“';
  }

  @override
  String searchLyricSongAndTime(String title, String time) {
    return '$title · $time';
  }

  @override
  String get nowPlayingShowLyrics => 'Songtext anzeigen';

  @override
  String get nowPlayingShowCover => 'Cover anzeigen';

  @override
  String get nowPlayingLyrics => 'Songtext';

  @override
  String get lyricsKaraoke => 'Karaoke';

  @override
  String get lyricsTranslation => 'Übersetzung';

  @override
  String get lyricsNone => 'Kein Songtext zu diesem Song';

  @override
  String get lyricsOnlineNote =>
      'Sucht Songtexte auf LRCLIB, wenn ein Song keinen hat. Das ist die einzige Funktion, die das Internet nutzt.';

  @override
  String get lyricsTurnOnOnline => 'Online-Songtexte aktivieren';

  @override
  String get lyricsOnlineOnSnack =>
      'Online-Songtexte an. Nur die Songtextsuche nutzt das Internet.';

  @override
  String get lyricsSearchesNote => 'Sucht auf LRCLIB nach Titel, Künstler, Album und Länge.';

  @override
  String get lyricsFindOnline => 'Songtexte online suchen';

  @override
  String get lyricsSearching => 'LRCLIB wird durchsucht…';

  @override
  String get lyricsNotOnLrclib => 'LRCLIB hat keinen Songtext zu diesem Song';

  @override
  String get lyricsInstrumentalOnLrclib => 'LRCLIB führt diesen Song als instrumental';

  @override
  String get lyricsSearchAgain => 'Erneut suchen';

  @override
  String get lyricsNoInternet => 'Keine Internetverbindung. Die Songtextsuche braucht sie';

  @override
  String get lyricsUnreachable => 'LRCLIB nicht erreichbar. Versuch es später erneut';

  @override
  String get lyricsTryAgain => 'Erneut versuchen';

  @override
  String get lyricsFromLrclib => 'Songtext von LRCLIB';

  @override
  String get lyricsFromLrclibUntimed => 'Songtext von LRCLIB · ohne Zeitangaben';

  @override
  String get lyricsWrong => 'Falscher Songtext';

  @override
  String get lyricsRemoved => 'Songtext entfernt';

  @override
  String lyricsInstrumentalGap(String time) {
    return 'Instrumentalteil, $time';
  }

  @override
  String get settingsGroupLyrics => 'Songtext';

  @override
  String get settingsLyricsOnline => 'Songtexte online suchen';

  @override
  String get settingsLyricsOnlineOff => 'Aus';

  @override
  String get settingsLyricsTranslation => 'Übersetzung anzeigen';

  @override
  String get settingsLyricsTranslationSubtitle =>
      'Eine zweite Zeile unter jeder Songtextzeile, wenn die Songtextdatei eine hat';

  @override
  String get settingsLyricsKaraoke => 'Karaoke (Wort für Wort)';

  @override
  String get settingsLyricsKaraokeSubtitle =>
      'Hebt jedes Wort beim Singen hervor, wenn die Songtextdatei Zeiten pro Wort hat';

  @override
  String get settingsLyricsFiles => 'Songtextdateien lesen';

  @override
  String get settingsLyricsFilesSubtitle =>
      'Wähle einmal deinen Musikordner, damit die .lrc-Dateien neben deinen Songs gelesen werden können';

  @override
  String get settingsCreditLrclib => 'Songtexte von LRCLIB';

  @override
  String get settingsCreditLrclibText => 'Nur wenn „Songtexte online suchen“ an ist';

  @override
  String get effectsTitle => 'EQ & FX';

  @override
  String get effectsSettingsSubtitle => 'Equalizer, Effekte und Kopfhörer';

  @override
  String effectsEqualizerSummary(String preset, String output) {
    return '$preset · $output';
  }

  @override
  String effectsPresetWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String get effectsBarTitle => 'Effekte';

  @override
  String get effectsOff => 'Aus';

  @override
  String get effectsAllOff => 'Aus. Du hörst das Original.';

  @override
  String effectsCountOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Effekte an',
      one: '1 Effekt an',
    );
    return '$_temp0';
  }

  @override
  String get effectsHint =>
      'Tippe auf eine Kachel zum Einschalten. Zieh seitlich, um die Stärke einzustellen.';

  @override
  String get effectsYourSounds => 'Deine Klänge';

  @override
  String get effectsEditSounds => 'Bearbeiten';

  @override
  String get effectsEditSoundsDone => 'Fertig';

  @override
  String effectsChangedSound(String sound) {
    return '$sound, geändert';
  }

  @override
  String get effectsSave => 'Speichern';

  @override
  String get effectsSaveLabel => 'Als eigenen Klang speichern';

  @override
  String effectsSavedLabel(String sound) {
    return 'Als $sound gespeichert';
  }

  @override
  String get effectsSaveSound => 'Klang speichern';

  @override
  String get effectsCopySound => 'Klang kopieren';

  @override
  String get effectsCopy => 'Kopieren';

  @override
  String effectsCopyLabel(String sound) {
    return '$sound als eigenen Klang kopieren';
  }

  @override
  String effectsCopyTitle(String sound) {
    return '„$sound“ kopieren';
  }

  @override
  String get effectsSaveChangesTitle => 'Änderungen speichern';

  @override
  String get effectsSaveNewTitle => 'Als eigenen Klang speichern';

  @override
  String effectsCopyNote(String sound) {
    return '„$sound“ bleibt, wie er ist. Die Kopie kannst du ändern, umbenennen oder löschen.';
  }

  @override
  String effectsSaveNewNote(String sound) {
    return '„$sound“ bleibt, wie er ist. Deine Änderungen werden ein neuer Klang.';
  }

  @override
  String get effectsAddSound => 'Eigenen Klang hinzufügen';

  @override
  String get effectsMakeSoundTitle => 'Eigenen Klang erstellen';

  @override
  String get effectsMakeSoundNote =>
      'Stell unten Geschwindigkeit, Tonhöhe oder einen Effekt ein. Deine Auswahl erscheint hier, bereit zum Speichern.';

  @override
  String get effectsNothingYet => 'Noch nichts';

  @override
  String get effectsNothingSet => 'Stell zuerst Geschwindigkeit, Tonhöhe oder einen Effekt ein.';

  @override
  String effectsSaveInto(String sound) {
    return 'In „$sound“ speichern';
  }

  @override
  String effectsSaveIntoHint(String sound) {
    return 'Ersetzt, was „$sound“ hatte.';
  }

  @override
  String get effectsSaveAsNew => 'Als neuen Klang speichern';

  @override
  String effectsSaveAsNewHint(String sound) {
    return '„$sound“ bleibt, wie er war.';
  }

  @override
  String get effectsSoundName => 'Name';

  @override
  String effectsNameCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get effectsNameEmpty => 'Gib zuerst einen Namen ein.';

  @override
  String effectsNameTaken(String sound) {
    return 'Du hast bereits einen Klang namens „$sound“.';
  }

  @override
  String effectsNameReadyMade(String sound) {
    return '„$sound“ ist ein fertiger Klang. Wähle einen anderen Namen.';
  }

  @override
  String effectsNameLongest(int most) {
    return 'Namen können bis zu $most Zeichen lang sein.';
  }

  @override
  String get effectsMySound => 'Mein Klang';

  @override
  String effectsMyCopy(String sound) {
    return 'Mein $sound';
  }

  @override
  String effectsNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get effectsInThisSound => 'In diesem Klang';

  @override
  String get effectsKnobOn => 'an';

  @override
  String get effectsKnobOff => 'aus';

  @override
  String get effectsEqualizerNotSaved =>
      'Der Equalizer wird nicht gespeichert. Jede Ausgabe behält ihren eigenen.';

  @override
  String get effectsCancel => 'Abbrechen';

  @override
  String get effectsSaveCopy => 'Kopie speichern';

  @override
  String effectsSoundSaved(String sound) {
    return '„$sound“ gespeichert';
  }

  @override
  String effectsChangesSaved(String sound) {
    return 'Änderungen an „$sound“ gespeichert';
  }

  @override
  String effectsChangesCleared(String sound) {
    return 'Änderungen an „$sound“ verworfen';
  }

  @override
  String get effectsOwnCleared => 'Deine Effekte wurden verworfen';

  @override
  String get effectsRename => 'Umbenennen';

  @override
  String effectsRenameLabel(String sound) {
    return '„$sound“ umbenennen';
  }

  @override
  String effectsDeleteLabel(String sound) {
    return '„$sound“ löschen';
  }

  @override
  String effectsSoundRenamed(String sound) {
    return 'In „$sound“ umbenannt';
  }

  @override
  String effectsSoundDeleted(String sound) {
    return '„$sound“ gelöscht';
  }

  @override
  String effectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Effekte',
      one: '1 Effekt',
    );
    return '$_temp0';
  }

  @override
  String get effectsReadyMade => 'Fertige Klänge';

  @override
  String get effectsSlowedReverb => 'Slowed + Reverb';

  @override
  String get effectsSingAlong => 'Mitsingen';

  @override
  String get effectsNightcore => 'Nightcore';

  @override
  String get effectsVaporwave => 'Vaporwave';

  @override
  String get effectsOldRadio => 'Altes Radio';

  @override
  String get effectsDreamy => 'Verträumt';

  @override
  String get effectsCathedral => 'Kathedrale';

  @override
  String effectsSpeedOn(String speed) {
    return 'Geschwindigkeit $speed';
  }

  @override
  String effectsPitchOn(String pitch) {
    return 'Tonhöhe $pitch';
  }

  @override
  String effectsOwnSpeedPlaying(String speed) {
    return 'Läuft mit deiner eigenen Geschwindigkeit $speed. Beweg einen Regler, damit sie zum Klang gehört.';
  }

  @override
  String effectsOwnPitchPlaying(String pitch) {
    return 'Läuft mit deiner eigenen Tonhöhe $pitch. Beweg einen Regler, damit sie zum Klang gehört.';
  }

  @override
  String effectsOwnSpeedPitchPlaying(String speed, String pitch) {
    return 'Läuft mit deiner eigenen Geschwindigkeit $speed und Tonhöhe $pitch. Beweg einen Regler, damit sie zum Klang gehören.';
  }

  @override
  String get effectsSetSpeedFirst => 'Stell zuerst eine Geschwindigkeit ein.';

  @override
  String get effectsReverb => 'Hall';

  @override
  String get effectsDelay => 'Delay';

  @override
  String get effectsChorus => 'Chorus';

  @override
  String get effectsFlanger => 'Flanger';

  @override
  String get effectsLofi => 'Lo-fi';

  @override
  String get effectsLowerVocals => 'Gesang absenken';

  @override
  String get effectsStereoWidth => 'Stereobreite';

  @override
  String get effectsCompressor => 'Kompressor';

  @override
  String get effectsEightD => '8D';

  @override
  String get effectsFilter => 'Filter';

  @override
  String get effectsPhaser => 'Phaser';

  @override
  String get effectsRoomLabel => 'Raumart';

  @override
  String get effectsSmallRoom => 'Kleiner Raum';

  @override
  String get effectsStage => 'Bühne';

  @override
  String get effectsHall => 'Saal';

  @override
  String effectsPercent(int amount) {
    return '$amount%';
  }

  @override
  String effectsWider(int amount) {
    return '$amount% breiter';
  }

  @override
  String effectsNarrower(int amount) {
    return '$amount% schmaler';
  }

  @override
  String get effectsOriginalWidth => 'Original';

  @override
  String get effectsTileOnHint => 'einschalten';

  @override
  String get effectsTileOffHint => 'ausschalten';

  @override
  String effectsOwnSettings(String amount) {
    return '$amount, eigene Einstellungen';
  }

  @override
  String get effectsMono =>
      'Dieser Song ist mono. Die Stereobreite ändert daran nichts, und „Gesang absenken“ wirkt nur wenig.';

  @override
  String get effectsStay =>
      'Effekte bleiben für jeden Song und jede Ausgabe an, bis du sie ausschaltest.';

  @override
  String get effectsBadge => 'FX';

  @override
  String effectsBadgeLabel(String names) {
    return 'Effekte an: $names. Effekte öffnen';
  }

  @override
  String effectsSettingsOf(String effect) {
    return 'Einstellungen für $effect';
  }

  @override
  String effectsSettingsChanged(String effect) {
    return 'Einstellungen für $effect, geändert';
  }

  @override
  String get effectsStandardSound => 'Standardklang';

  @override
  String get effectsReverbSettingsNote =>
      'Kleiner Raum, Bühne und Saal starten jeweils mit eigenen Einstellungen.';

  @override
  String effectsSetBy(String sound) {
    return 'Von $sound eingestellt.';
  }

  @override
  String get effectsLofiSettingsNote => 'Der Wert auf der Kachel bewegt all diese zusammen.';

  @override
  String get effectsDecay => 'Abklingzeit';

  @override
  String get effectsDecayHint =>
      'Wie lange der Hall ausklingt, sodass der Raum kleiner oder größer wirkt.';

  @override
  String get effectsPreDelay => 'Pre-Delay';

  @override
  String get effectsPreDelayHint =>
      'Verzögert den Beginn des Halls, damit das Original klarer bleibt.';

  @override
  String get effectsHighCut => 'High Cut';

  @override
  String get effectsSize => 'Größe';

  @override
  String get effectsTime => 'Zeit';

  @override
  String get effectsTimeHint => 'Zeit zwischen den Echos, in Schlägen, passend zum BPM des Songs.';

  @override
  String get effectsFeedback => 'Feedback';

  @override
  String get effectsPingPong => 'Ping-Pong';

  @override
  String get effectsPingPongHint => 'Wechselt die Echos zwischen links und rechts.';

  @override
  String get effectsTone => 'Klangfarbe';

  @override
  String get effectsRate => 'Rate';

  @override
  String get effectsDepth => 'Tiefe';

  @override
  String get effectsLowPass => 'Tiefpass';

  @override
  String get effectsWowFlutter => 'Gleichlaufschwankung';

  @override
  String get effectsDrive => 'Drive';

  @override
  String get effectsCrackle => 'Vinyl-Knistern';

  @override
  String get effectsCrackleHint => 'Fügt zufälliges Knacken und Knistern hinzu.';

  @override
  String get effectsLowPassHint =>
      'Beschneidet höhere Frequenzen, sodass es dunkler und dumpfer klingt.';

  @override
  String get effectsWowFlutterHint => 'Lässt die Tonhöhe schwanken, sodass Töne leicht verstimmen.';

  @override
  String get effectsDriveHint =>
      'Fügt harmonische Verzerrung hinzu, sodass es wärmer und rauer klingt.';

  @override
  String get effectsHissHint => 'Fügt gleichmäßiges hochfrequentes Rauschen unter die Musik.';

  @override
  String get effectsHighCutHint => 'Beschneidet die höheren Frequenzen des Halls.';

  @override
  String get effectsSizeHint =>
      'Bestimmt die Raumgröße, sodass die Reflexionen weiter auseinander liegen.';

  @override
  String get effectsFeedbackHint =>
      'Speist jedes Echo wieder ein, sodass mehr Wiederholungen folgen.';

  @override
  String get effectsToneHint => 'Filtert die Echos, von dunkler bis heller.';

  @override
  String get effectsChorusRateHint => 'Geschwindigkeit der Tonhöhenmodulation.';

  @override
  String get effectsChorusDepthHint =>
      'Stärke der Tonhöhenmodulation, sodass die Kopie stärker verstimmt.';

  @override
  String get effectsFlangerRateHint => 'Geschwindigkeit des Sweeps.';

  @override
  String get effectsFlangerDepthHint => 'Bereich des Sweeps.';

  @override
  String get effectsFlangerFeedbackHint =>
      'Speist den Sweep wieder ein, sodass er metallischer klingt.';

  @override
  String get effectsCutHint => 'Wie stark die Mitte abgesenkt wird, in dB.';

  @override
  String get effectsHiss => 'Bandrauschen';

  @override
  String get effectsBand => 'Frequenzband';

  @override
  String get effectsBandHint =>
      'Frequenzbereich, der aus der Mitte geschnitten wird. Schmal behält mehr Instrumente, breit entfernt mehr Stimme.';

  @override
  String get effectsBandNarrow => 'Schmal';

  @override
  String get effectsBandNormal => 'Normal';

  @override
  String get effectsBandWide => 'Breit';

  @override
  String get effectsCut => 'Absenkung';

  @override
  String get effectsMonoBass => 'Mono-Bass';

  @override
  String get effectsMonoBassHint =>
      'Hält Frequenzen darunter in Mono, damit der Bass straff bleibt.';

  @override
  String get effectsThreshold => 'Schwelle';

  @override
  String get effectsThresholdHint =>
      'Pegel, ab dem laute Stellen leiser werden. Eine niedrigere Schwelle gleicht mehr vom Song an.';

  @override
  String get effectsRatio => 'Ratio';

  @override
  String get effectsRatioHint =>
      'Wie stark laute Stellen abgesenkt werden. Bei 4:1 werden 4 dB über der Schwelle zu 1 dB.';

  @override
  String effectsRatioValue(String value) {
    return '$value:1';
  }

  @override
  String get effectsAttack => 'Attack';

  @override
  String get effectsAttackHint =>
      'Wie schnell ein lauter Ton abgesenkt wird, eine langsamere Attack lässt Schlagzeugschläge durch.';

  @override
  String get effectsRelease => 'Release';

  @override
  String get effectsReleaseHint => 'Wie schnell er nach einem lauten Ton wieder loslässt.';

  @override
  String get effectsCompressorSettingsNote =>
      'Der Wert auf der Kachel mischt ihn mit dem Original. Das Make-up-Gain ist automatisch, die Lautstärke bleibt etwa gleich.';

  @override
  String get effectsEightDRateHint =>
      'Geschwindigkeit der Drehung um deinen Kopf. Bei 0,1 Hz dauert eine Runde 10 s.';

  @override
  String get effectsEightDSync => 'Auf Takt synchronisieren';

  @override
  String get effectsEightDSyncHint =>
      'Rundet die Rate, sodass jede Runde eine ganze Zahl von Takten des Songs dauert.';

  @override
  String get effectsEightDSettingsNote =>
      'Der Wert auf der Kachel bestimmt, wie weit sich der Klang um deinen Kopf bewegt. Am besten mit Kopfhörern.';

  @override
  String get effectsFilterType => 'Typ';

  @override
  String get effectsFilterTypeHint =>
      'Tiefpass schneidet die Höhen weg, Hochpass die Tiefen, Bandpass behält nur die Mitte.';

  @override
  String get effectsHighPass => 'Hochpass';

  @override
  String get effectsBandPass => 'Bandpass';

  @override
  String get effectsResonance => 'Resonanz';

  @override
  String get effectsResonanceHint =>
      'Hebt die Frequenzen an der Grenzfrequenz an, sodass der Filter schärfer klingt.';

  @override
  String get effectsFilterSettingsNote =>
      'Der Wert auf der Kachel verschiebt die Grenzfrequenz: mehr schneidet mehr weg.';

  @override
  String effectsAbove(String frequency) {
    return 'Über $frequency';
  }

  @override
  String effectsFrequencyRange(String low, String high) {
    return '$low–$high';
  }

  @override
  String get effectsPhaserRateHint => 'Geschwindigkeit des Sweeps.';

  @override
  String get effectsPhaserDepthHint => 'Bereich des Sweeps.';

  @override
  String get effectsPhaserFeedbackHint =>
      'Speist den Sweep wieder ein, sodass der Wirbel stärker klingt.';

  @override
  String get effectsStages => 'Stufen';

  @override
  String get effectsStagesHint => 'Anzahl der Kerben im Sweep, mehr Stufen wirbeln tiefer.';

  @override
  String get effectsBeatQuarter => '¼ Schlag';

  @override
  String get effectsBeatHalf => '½ Schlag';

  @override
  String get effectsBeatThreeQuarters => '¾ Schlag';

  @override
  String get effectsBeatOne => '1 Schlag';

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
    return 'Unter $frequency';
  }

  @override
  String get effectsNone => 'Keine';

  @override
  String get effectsEndDark => 'Dunkel';

  @override
  String get effectsEndBright => 'Hell';

  @override
  String get effectsEndSmall => 'Klein';

  @override
  String get effectsEndBig => 'Groß';

  @override
  String get effectsEndOneEcho => 'Ein Echo';

  @override
  String get effectsEndManyEchoes => 'Viele Echos';

  @override
  String get effectsEndSlow => 'Langsam';

  @override
  String get effectsEndFast => 'Schnell';

  @override
  String get effectsEndLight => 'Leicht';

  @override
  String get effectsEndDeep => 'Tief';

  @override
  String get effectsEndSoft => 'Sanft';

  @override
  String get effectsEndMetallic => 'Metallisch';

  @override
  String get effectsEndClear => 'Klar';

  @override
  String get effectsEndDull => 'Dumpf';

  @override
  String get effectsEndSteady => 'Stabil';

  @override
  String get effectsEndWobbly => 'Wackelig';

  @override
  String get effectsEndClean => 'Sauber';

  @override
  String get effectsEndWarm => 'Warm';

  @override
  String get effectsEndALot => 'Viel';

  @override
  String get effectsEndGentle => 'Sanft';

  @override
  String get effectsEndHard => 'Hart';

  @override
  String get effectsEndSmooth => 'Weich';

  @override
  String get effectsEndRinging => 'Klingend';

  @override
  String get effectsEndSharp => 'Scharf';

  @override
  String get soundTitle => 'Equalizer';

  @override
  String soundPlayingOn(String output) {
    return 'Wiedergabe auf: $output';
  }

  @override
  String get soundOutputPhone => 'Handylautsprecher';

  @override
  String get soundOutputWired => 'Kabel';

  @override
  String get soundOutputUsb => 'USB';

  @override
  String get soundOutputsLabel => 'Ausgabe zum Bearbeiten';

  @override
  String get soundChipPlayingNow => 'Spielt gerade';

  @override
  String get soundChipNotPlaying => 'Nutzt eigene Einstellungen, wenn verbunden';

  @override
  String get soundChipOptions => 'Optionen anzeigen';

  @override
  String get soundNoteApplies => 'Änderungen gelten sofort.';

  @override
  String soundNoteNewDevice(String output) {
    return '$output ist hier neu und startet daher neutral. Änderungen gelten sofort.';
  }

  @override
  String soundNoteNotConnected(String output) {
    return '$output ist nicht verbunden. Beim Verbinden gelten die eigenen Einstellungen.';
  }

  @override
  String soundNoteNotConnectedBluetooth(String output) {
    return '$output (Bluetooth) ist nicht verbunden. Beim Verbinden gelten die eigenen Einstellungen.';
  }

  @override
  String get soundViewLabel => 'Equalizer-Ansicht';

  @override
  String get soundViewSimple => 'Einfach';

  @override
  String get soundViewAdvanced => 'Erweitert';

  @override
  String get soundEqualizer => 'Equalizer';

  @override
  String soundEqOn(String preset) {
    return 'An · $preset';
  }

  @override
  String soundEqOnWithAutoEq(String preset) {
    return 'An · $preset + AutoEq';
  }

  @override
  String get soundEqOff => 'Aus · Klang unverändert';

  @override
  String get soundPresetsLabel => 'Presets';

  @override
  String get soundPresetFlat => 'Neutral';

  @override
  String get soundPresetBass => 'Bass verstärkt';

  @override
  String get soundPresetVocal => 'Stimme';

  @override
  String get soundPresetTreble => 'Höhen verstärkt';

  @override
  String get soundPresetClassical => 'Klassik';

  @override
  String get soundPresetNight => 'Später Abend';

  @override
  String get soundPresetCustom => 'Eigenes';

  @override
  String soundPresetReplacedCustom(String preset) {
    return '$preset hat deine eigenen Punkte ersetzt.';
  }

  @override
  String get soundSourceResponse => 'Frequenzgang';

  @override
  String soundSourceParametric(int count, int max) {
    return 'Parametrisch · $count von $max Punkten';
  }

  @override
  String soundAutoEqChip(String model, String source) {
    return 'AutoEq · $model ($source)';
  }

  @override
  String get soundAutoEqRemove => 'Entfernen';

  @override
  String get soundBass => 'Bässe';

  @override
  String get soundTreble => 'Höhen';

  @override
  String get soundPreamp => 'Vorverstärker';

  @override
  String get soundPreampAuto => 'Auto';

  @override
  String soundDbValue(String value) {
    return '$value dB';
  }

  @override
  String get soundPreampCaption =>
      'Der Vorverstärker senkt den ganzen Klang, damit Anhebungen Platz haben. „Auto“ stellt ihn für dich ein.';

  @override
  String soundPointHint(int max) {
    return 'Tippe auf die Grafik, um einen Punkt hinzuzufügen (bis zu $max). Zieh einen Punkt zum Verschieben. Kneif ihn, um ihn breiter oder schmaler zu machen.';
  }

  @override
  String soundPointSummary(String frequency, String gain, String q) {
    return '$frequency · $gain · Q $q';
  }

  @override
  String soundPointLabel(int number, String summary) {
    return 'Punkt $number: $summary';
  }

  @override
  String soundRemovePoint(int number) {
    return 'Punkt $number entfernen';
  }

  @override
  String get soundWidth => 'Breite (Q)';

  @override
  String get soundWidthWide => 'Breit';

  @override
  String get soundWidthNarrow => 'Schmal';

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
  String get soundDistortsAbove => 'Ab hier verzerrt es';

  @override
  String get soundHeadroom => 'Aussteuerungsreserve';

  @override
  String soundPointTooltip(String frequency, String gain) {
    return '$frequency · $gain';
  }

  @override
  String soundPinchWider(String q) {
    return 'Q $q · breiter';
  }

  @override
  String soundPinchNarrower(String q) {
    return 'Q $q · schmaler';
  }

  @override
  String get soundReleaseToRemove => 'Loslassen zum Entfernen';

  @override
  String soundMaxPoints(int max) {
    return 'Bis zu $max Punkte. Entferne einen, um einen neuen hinzuzufügen.';
  }

  @override
  String get soundPointRemoved => 'Punkt entfernt';

  @override
  String get soundClipTitle => 'Manche Songs können verzerren.';

  @override
  String soundClipBody(String amount) {
    return 'Der Limiter fängt Spitzen ab, oder senke den Vorverstärker um $amount dB.';
  }

  @override
  String get soundLowerPreamp => 'Vorverstärker senken';

  @override
  String soundPreampLowered(String value) {
    return 'Vorverstärker auf $value dB gesenkt';
  }

  @override
  String get soundFindHeadphones => 'Deine Kopfhörer finden';

  @override
  String get soundFindHeadphonesSubtitle =>
      'AutoEq korrigiert den Klang deines Modells. Funktioniert offline.';

  @override
  String get soundAutoEqSpeakerNote => 'Nur für Kopfhörer, nicht für den Handylautsprecher.';

  @override
  String get soundHeadphoneCorrection => 'Kopfhörerkorrektur';

  @override
  String get soundCorrectionRemoved => 'Kopfhörerkorrektur entfernt';

  @override
  String soundAutoEqOn(String output, String model) {
    return 'AutoEq an für $output: $model';
  }

  @override
  String get soundLevelling => 'Lautstärkeangleichung';

  @override
  String get soundLevellingSubtitle => 'Leise und laute Songs spielen ähnlich laut';

  @override
  String get soundTarget => 'Ziel';

  @override
  String get soundTargetLabel => 'Ziellautstärke';

  @override
  String get soundTargetQuiet => 'Leise';

  @override
  String get soundTargetNormal => 'Normal';

  @override
  String get soundTargetLoud => 'Laut';

  @override
  String get soundTargetCaption =>
      'LUFS ist die Einheit dafür, wie laut ein Song im Durchschnitt klingt.';

  @override
  String get soundSoftening => 'Laute Stellen dämpfen';

  @override
  String get soundSofteningSubtitle => 'Gleicht auch laute Stellen innerhalb eines Songs an';

  @override
  String get soundFooter => 'Änderungen werden für jede Ausgabe getrennt gespeichert.';

  @override
  String get soundResetOutput => 'Diese Ausgabe zurücksetzen';

  @override
  String soundResetDone(String output) {
    return '$output hat wieder den Standardklang';
  }

  @override
  String get soundForgetHint => 'Halte ein Bluetooth-Gerät gedrückt, um es zu entfernen.';

  @override
  String get soundForgetDevice => 'Dieses Gerät entfernen';

  @override
  String soundForgot(String output) {
    return '$output und dessen Klangeinstellungen entfernt';
  }

  @override
  String soundForgetRefused(String output) {
    return '$output spielt gerade und kann nicht entfernt werden.';
  }

  @override
  String soundNewDevice(String output) {
    return '$output verbunden. Es startet neutral, mit eigenen Einstellungen.';
  }

  @override
  String get soundCopySettings => 'Einstellungen kopieren';

  @override
  String soundCopyTitle(String output) {
    return 'Einstellungen auf $output kopieren';
  }

  @override
  String get soundCopySubtitle =>
      'Equalizer, Kopfhörerkorrektur und Lautstärkeangleichung. Du kannst sie danach ändern.';

  @override
  String get soundCopyEqOff => 'Equalizer aus';

  @override
  String soundCopyWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String soundCopyWithLevelling(String sound, String target) {
    return '$sound · Angleichung $target';
  }

  @override
  String soundCopied(String from, String to) {
    return 'Einstellungen von $from auf $to kopiert';
  }

  @override
  String get soundSettingsLevelling => 'Lautstärkeangleichung';

  @override
  String get soundSettingsLevellingSubtitle => 'Leise und laute Songs spielen ähnlich laut';

  @override
  String get soundSettingsGroup => 'Klang';

  @override
  String autoEqSubtitle(String output) {
    return 'Korrigiert den Klang deiner Kopfhörer für $output. Messungen aus dem AutoEq-Projekt.';
  }

  @override
  String get autoEqSearchHint => 'Kopfhörermodell, z. B. HD 600';

  @override
  String get autoEqSearchLabel => 'Kopfhörermodelle suchen';

  @override
  String get autoEqPopular => 'Beliebte Modelle';

  @override
  String get autoEqResults => 'Ergebnisse';

  @override
  String autoEqRowSubtitle(String fit, String source, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Filter',
      one: '1 Filter',
    );
    return '$fit · gemessen von $source · $_temp0';
  }

  @override
  String get autoEqFitOverEar => 'Over-Ear';

  @override
  String get autoEqFitInEar => 'In-Ear';

  @override
  String get autoEqFitEarbud => 'Earbud';

  @override
  String get autoEqApplied => 'An';

  @override
  String autoEqNoMatch(String query) {
    return 'Keine Kopfhörer passen zu „$query“';
  }

  @override
  String get autoEqNoMatchHint => 'Prüfe die Schreibweise oder suche nach der Marke.';

  @override
  String autoEqShowingFirst(int count) {
    return 'Die ersten $count angezeigt. Tippe mehr, um die Liste einzugrenzen.';
  }

  @override
  String get autoEqLoading => 'Kopfhörermodelle werden geladen';

  @override
  String get autoEqLoadFailed => 'Die Kopfhörerliste konnte nicht geladen werden';

  @override
  String get autoEqCredit =>
      'AutoEq von Jaakko Pasanen (MIT-Lizenz). Messungen von oratory1990, crinacle und anderen Testern.';

  @override
  String get playlistImportMenu => 'Playlist importieren';

  @override
  String playlistImportedTitle(String name) {
    return '„$name“ importiert';
  }

  @override
  String playlistImportSummaryMissing(int found, int total, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Songs',
      one: '1 Song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing Songs',
      one: '1 Song',
    );
    return '$found von $_temp0 gefunden. $_temp1 nicht auf diesem Handy.';
  }

  @override
  String playlistImportSummaryAllFound(int found, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Songs',
      one: '1 Song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Alle sind',
      one: 'Er ist',
    );
    return '$found von $_temp0 gefunden. $_temp1 auf diesem Handy.';
  }

  @override
  String playlistImportNameClash(String baseName, String name) {
    return 'Du hast bereits eine Playlist namens „$baseName“, daher heißt diese „$name“.';
  }

  @override
  String get playlistImportRename => 'Umbenennen';

  @override
  String get playlistImportMissingHeader => 'Nicht auf diesem Handy';

  @override
  String playlistImportMissingNoteMade(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: 'Sie fehlen in der Playlist. Kopiere sie',
      one: 'Er fehlt in der Playlist. Kopiere ihn',
    );
    return '$_temp0 in deinen Ordner „Music“ und importiere die Datei erneut.';
  }

  @override
  String playlistImportMissingNoteNothing(int missing) {
    String _temp0 = intl.Intl.pluralLogic(missing, locale: localeName, other: 'sie', one: 'ihn');
    return 'Kopiere $_temp0 in deinen Ordner „Music“ und importiere die Datei erneut.';
  }

  @override
  String get playlistImportNothingTitle => 'Nichts importiert';

  @override
  String playlistImportNothingSummary(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Keiner der $total Songs in „$name“ ist auf diesem Handy.',
      one: 'Der einzige Song in „$name“ ist nicht auf diesem Handy.',
    );
    return '$_temp0';
  }

  @override
  String playlistImportUnreadableTitle(String fileName) {
    return '„$fileName“ konnte nicht gelesen werden';
  }

  @override
  String get playlistImportUnreadableSummary =>
      'Die Datei ist vielleicht beschädigt oder leer. Es wurde keine Playlist erstellt.';

  @override
  String get playlistImportDone => 'Fertig';

  @override
  String get playlistImportOpen => 'Playlist öffnen';

  @override
  String get playlistImportOk => 'OK';

  @override
  String playlistImportNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get playlistImportFallbackName => 'Playlist';

  @override
  String get playlistImportFailed => 'Die Playlist konnte nicht importiert werden.';

  @override
  String get playlistImportTryAgain => 'Erneut versuchen';

  @override
  String get backupSettingsGroup => 'Sicherung';

  @override
  String get backupSettingsRowTitle => 'Playlists und Einstellungen sichern';

  @override
  String get backupSettingsRowSubtitle => 'In einen sichtbaren Ordner';

  @override
  String get backupSettingsRowFailed => 'Letzte Sicherung fehlgeschlagen. Zum Beheben tippen.';

  @override
  String get backupRestoreRowTitle => 'Aus Sicherung wiederherstellen';

  @override
  String get backupPageTitle => 'Sicherung';

  @override
  String get backupStatusSafeTitle => 'Deine Playlists und Einstellungen sind gesichert';

  @override
  String get backupStatusOffTitle => 'Automatische Sicherung ist aus';

  @override
  String backupStatusLastBody(String when, String folder) {
    return 'Letzte Sicherung: $when. Die Dateien liegen in „$folder“, sichtbar für jeden Dateimanager.';
  }

  @override
  String get backupStatusNoneTitle => 'Noch keine Sicherungen';

  @override
  String get backupStatusNoneAutoBody =>
      'Die App erstellt die erste selbst, sobald du eine Playlist, einen Favoriten oder eine Bewertung hast.';

  @override
  String get backupStatusNoneNoFolderBody =>
      'Wähle zuerst einen Ordner auf diesem Handy. Dort werden deine Sicherungen gespeichert.';

  @override
  String get backupStatusNoneOffBody =>
      'Automatische Sicherung ist aus. Erstelle jetzt eine, um Playlists und Einstellungen zu schützen.';

  @override
  String get backupStatusFailedTitle => 'Die letzte Sicherung ist fehlgeschlagen';

  @override
  String backupStatusFailedBody(String folder) {
    return 'Sicherung nicht möglich. Die App kann nicht in „$folder“ speichern. Vielleicht wurde der Ordner gelöscht oder die SD-Karte entnommen. Deine Playlists und Einstellungen auf diesem Handy sind unversehrt.';
  }

  @override
  String get backupChooseFolder => 'Ordner wählen';

  @override
  String get backupTryAgain => 'Erneut versuchen';

  @override
  String get backupNow => 'Jetzt sichern';

  @override
  String get backupNowBusy => 'Wird gesichert…';

  @override
  String get backupAutoHeader => 'Automatische Sicherung';

  @override
  String get backupAutoSwitch => 'Automatisch sichern';

  @override
  String backupAutoDailySubtitle(int count) {
    return 'Einmal am Tag, auch bei geschlossener App. Die letzten $count Sicherungen bleiben erhalten.';
  }

  @override
  String backupAutoWeeklySubtitle(int count) {
    return 'Einmal pro Woche, auch bei geschlossener App. Die letzten $count Sicherungen bleiben erhalten.';
  }

  @override
  String get backupAutoOffSubtitle => 'Aus. Mit „Jetzt sichern“ erstellst du eine.';

  @override
  String get backupAutoNoFolderSubtitle => 'Startet, sobald du einen Ordner wählst';

  @override
  String get backupAutoOffNoFolderSubtitle => 'Aus';

  @override
  String get backupHowOften => 'Wie oft';

  @override
  String get backupEveryDay => 'Täglich';

  @override
  String get backupEveryWeek => 'Wöchentlich';

  @override
  String get backupFolderSubtitle => 'Sicherungsordner';

  @override
  String get backupFolderCantSave => 'Speichern hier nicht möglich';

  @override
  String get backupFolderNone => 'Noch kein Ordner gewählt';

  @override
  String get backupFolderChange => 'Ändern';

  @override
  String get backupFolderChoose => 'Wählen';

  @override
  String get backupHoldsHeader => 'Was eine Sicherung enthält';

  @override
  String get backupHoldsPlaylists => 'Playlists';

  @override
  String get backupHoldsFavourites => 'Favoriten';

  @override
  String get backupHoldsRatings => 'Bewertungen';

  @override
  String get backupHoldsTagFixes => 'Tag-Korrekturen';

  @override
  String get backupHoldsAnalysis => 'Songanalyse';

  @override
  String backupAnalysisSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0';
  }

  @override
  String get backupAnalysisNone => 'Noch keine';

  @override
  String get backupAnalysisAddedNote =>
      'Kommt zu Songs hinzu, die auf diesem Handy noch nicht analysiert sind';

  @override
  String get backupAnalysisSomeNote =>
      'Die anderen sind bereits analysiert, geändert oder nicht auf diesem Handy';

  @override
  String get backupAnalysisZeroNote =>
      'Die Songs sind bereits analysiert, geändert oder nicht auf diesem Handy';

  @override
  String get backupHoldsChords => 'Akkorde';

  @override
  String backupChordsSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0';
  }

  @override
  String get backupChordsNone => 'Noch keine';

  @override
  String get backupChordsAddedNote =>
      'Kommt zu Songs hinzu, die auf diesem Handy noch keine Akkorde haben';

  @override
  String get backupChordsSomeNote =>
      'Die anderen haben hier schon Akkorde oder sind nicht auf dem Handy';

  @override
  String get backupChordsZeroNote =>
      'Diese Songs haben hier schon Akkorde oder sind nicht auf dem Handy';

  @override
  String get backupHoldsSettings => 'Einstellungen';

  @override
  String get backupHoldsAll => 'Alle';

  @override
  String get backupHoldsSounds => 'Deine Klänge';

  @override
  String get backupHoldsSoundsNote => 'Deine eigenen Klänge in EQ & FX';

  @override
  String backupSoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Klänge',
      one: '1 Klang',
      zero: 'Keine',
    );
    return '$_temp0';
  }

  @override
  String get backupHoldsProgressions => 'Deine Akkordfolgen';

  @override
  String backupProgressionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Folgen',
      one: '1 Folge',
      zero: 'Keine',
    );
    return '$_temp0';
  }

  @override
  String get backupMusicNotCopied =>
      'Deine Musikdateien werden nicht kopiert. Sie bleiben, wo sie sind.';

  @override
  String backupBeforeRestoreTitle(String when) {
    return '$when · Vor Wiederherstellung';
  }

  @override
  String get backupRecentHeader => 'Letzte Sicherungen';

  @override
  String backupRecentNone(String fileName) {
    return 'Sicherungen erscheinen hier, mit Namen wie $fileName.';
  }

  @override
  String backupFileDetails(String fileName, String size) {
    return '$fileName · $size';
  }

  @override
  String backupSizeKb(int kilobytes) {
    return '$kilobytes KB';
  }

  @override
  String backupSizeMb(String megabytes) {
    return '$megabytes MB';
  }

  @override
  String backupWhenToday(String time) {
    return 'Heute, $time';
  }

  @override
  String backupWhenYesterday(String time) {
    return 'Gestern, $time';
  }

  @override
  String backupWhenDay(String date, String time) {
    return '$date, $time';
  }

  @override
  String backupWhenTodayInSentence(String time) {
    return 'heute, $time';
  }

  @override
  String backupWhenYesterdayInSentence(String time) {
    return 'gestern, $time';
  }

  @override
  String get backupOpenRestoreSubtitle => 'Sicherung wählen und zuerst den Inhalt ansehen';

  @override
  String backupSavedSnack(String folder, String fileName) {
    return 'In $folder/$fileName gesichert';
  }

  @override
  String get backupNothingToSaveSnack =>
      'Noch nichts zu sichern. Erstelle zuerst eine Playlist, füge einen Favoriten hinzu oder bewerte einen Song.';

  @override
  String get backupUnchangedSnack =>
      'Seit der letzten Sicherung hat sich nichts geändert, daher wurde keine neue Datei benötigt.';

  @override
  String backupFailedSnack(String folder) {
    return 'Sicherung nicht möglich. Die App kann nicht in „$folder“ speichern.';
  }

  @override
  String backupFolderShownSnack(String folder) {
    return 'Sicherungen in $folder werden angezeigt';
  }

  @override
  String backupFolderChangedSnack(String folder) {
    return 'Neue Sicherungen landen in „$folder“. Alte bleiben, wo sie sind.';
  }

  @override
  String backupFolderPickedSnack(String folder) {
    return 'Sicherungen landen in „$folder“';
  }

  @override
  String get backupRestoreIntro =>
      'Wähle eine Sicherung. Du siehst ihren Inhalt, bevor sich etwas ändert.';

  @override
  String backupRestoreInFolder(String folder) {
    return 'In $folder';
  }

  @override
  String get backupChooseFile => 'Sicherungsdatei wählen…';

  @override
  String get backupChooseFileSubtitle =>
      'Aus einem anderen Ordner oder eine Sicherung von deinem alten Handy';

  @override
  String backupRestoreNoneTitle(String folder) {
    return 'Keine Sicherungen in $folder';
  }

  @override
  String get backupRestoreNoneBody =>
      'Eine Sicherung von deinem alten Handy liegt vielleicht in einem anderen Ordner, z. B. „Download“.';

  @override
  String get backupRestoreNoFolderTitle => 'Noch kein Sicherungsordner gewählt';

  @override
  String get backupRestoreNoFolderBody =>
      'Wähle den Ordner mit deinen Sicherungen oder eine Sicherungsdatei.';

  @override
  String backupRestoreListFailed(String folder) {
    return 'Die App kann $folder nicht öffnen';
  }

  @override
  String get backupChangeFolder => 'Ordner ändern';

  @override
  String get backupRestoreListFailedBody => 'Wähle stattdessen eine Sicherungsdatei.';

  @override
  String get backupRestoreConfirmTitle => 'Diese Sicherung wiederherstellen?';

  @override
  String backupRestoreFileLine(String when, String fileName) {
    return '$when · $fileName';
  }

  @override
  String get backupRestoreWarningStrong =>
      'Dies ersetzt deine aktuellen Playlists, Favoriten, Bewertungen, Tag-Korrekturen und Einstellungen.';

  @override
  String get backupRestoreWarningStrongWithSounds =>
      'Dies ersetzt deine aktuellen Playlists, Favoriten, Bewertungen, Tag-Korrekturen, Einstellungen und eigenen Klänge in EQ & FX.';

  @override
  String get backupRestoreWarningStrongWithProgressions =>
      'Dies ersetzt deine aktuellen Playlists, Favoriten, Bewertungen, Tag-Korrekturen, Einstellungen, eigenen Klänge in EQ & FX und eigenen Akkordfolgen.';

  @override
  String get backupRestoreWarningRest =>
      'Deine Musikdateien werden nicht angerührt. Die App sichert zuerst den jetzigen Stand, damit du zurückkannst.';

  @override
  String get backupCancel => 'Abbrechen';

  @override
  String get backupRestoreAction => 'Wiederherstellen';

  @override
  String get backupRestoring => 'Wird wiederhergestellt…';

  @override
  String get backupWrongNotBackupTitle => 'Das ist keine Sicherung dieser App';

  @override
  String backupWrongNotBackupBody(String fileName) {
    return '„$fileName“ enthält keine Playlists oder Einstellungen, die diese App lesen kann.';
  }

  @override
  String get backupWrongDamagedTitle => 'Diese Sicherung ist beschädigt';

  @override
  String backupWrongDamagedBody(String fileName) {
    return '„$fileName“ lässt sich nicht öffnen. Vielleicht wurde sie beim Kopieren abgeschnitten.';
  }

  @override
  String get backupWrongNewerTitle => 'Diese Sicherung stammt aus einer neueren App-Version';

  @override
  String backupWrongNewerBody(String fileName) {
    return 'Aktualisiere die App und versuch „$fileName“ erneut.';
  }

  @override
  String get backupNothingChangedTitle => 'Nichts wurde geändert';

  @override
  String get backupNothingChangedBody =>
      'Deine Playlists, Favoriten, Bewertungen, Notizen, Tag-Korrekturen, Einstellungen, eigenen Klänge in EQ & FX und eigenen Akkordfolgen sind unverändert.';

  @override
  String get backupChooseAnother => 'Andere wählen';

  @override
  String get backupOk => 'OK';

  @override
  String backupOpenFailedSnack(String fileName) {
    return '$fileName konnte nicht geöffnet werden. Versuch es erneut.';
  }

  @override
  String get backupRestoreFailedSnack => 'Wiederherstellung nicht möglich. Nichts wurde geändert.';

  @override
  String get backupDoneTitle => 'Sicherung wiederhergestellt';

  @override
  String backupDoneFrom(String when, String fileName) {
    return 'Stand: $when · $fileName';
  }

  @override
  String get backupDoneWhatCameBack => 'Was zurückgekommen ist';

  @override
  String get backupDoneMusicNotTouched => 'Deine Musikdateien wurden nicht angerührt.';

  @override
  String get backupDoneFoldersNotInBackup =>
      'Deine Auswahl der Musikordner ist in keiner Sicherung enthalten. Du kannst sie unter Einstellungen › Musikordner prüfen.';

  @override
  String get backupUndoRestore => 'Rückgängig';

  @override
  String get backupDone => 'Fertig';

  @override
  String get backupUndoFailedSnack => 'Wiederherstellung konnte nicht rückgängig gemacht werden';

  @override
  String get backupUndoneSnack => 'Stand vor der Wiederherstellung ist zurück';

  @override
  String get backupUndoneAnalysisStaysSnack => 'Alter Stand ist zurück. Die Songanalyse bleibt.';

  @override
  String get backupUndoneAnalysisAndChordsStaySnack =>
      'Alter Stand ist zurück. Songanalyse und Akkorde bleiben.';

  @override
  String get backupUndoneChordsStaySnack => 'Alter Stand ist zurück. Die Akkorde bleiben.';

  @override
  String get backupMissingHeader => 'Nicht auf diesem Handy';

  @override
  String backupMissingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Songs der Sicherung sind nicht auf diesem Handy. Was dazugehört, wurde weggelassen:',
      one: '1 Song der Sicherung ist nicht auf diesem Handy. Was dazugehört, wurde weggelassen:',
    );
    return '$_temp0';
  }

  @override
  String get backupMissingPlaylistSongs => 'Songs in Playlists';

  @override
  String get backupMissingPlays => 'Wiedergaben';

  @override
  String backupMissingSong(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String backupMissingShowAll(int count) {
    return 'Alle $count zeigen';
  }

  @override
  String get tagEditorMenuItem => 'Tags bearbeiten';

  @override
  String get tagEditorEditAlbum => 'Tags bearbeiten';

  @override
  String tagEditorEditAlbumLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tags aller $count Songs bearbeiten',
      one: 'Tags dieses Songs bearbeiten',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorTitleOne => 'Tags bearbeiten';

  @override
  String tagEditorTitleMany(int count) {
    return '$count Songs bearbeiten';
  }

  @override
  String get tagEditorSave => 'Speichern';

  @override
  String tagEditorSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorPickedSongs => 'Ausgewählte Songs';

  @override
  String tagEditorShowAllSongs(int count) {
    return 'Alle $count Songs zeigen';
  }

  @override
  String get tagEditorShowFewer => 'Weniger zeigen';

  @override
  String get tagEditorBackupNoteTitle => 'Eine Sicherung bleibt erhalten';

  @override
  String tagEditorBackupNoteBody(String folder) {
    return 'Bevor sich eine Datei ändert, werden die alten Tags nach „$folder“ kopiert. Direkt nach dem Speichern kannst du auch „Rückgängig“ nutzen.';
  }

  @override
  String get tagEditorBackupNoteNoFolder =>
      'Bevor sich eine Datei ändert, werden die alten Tags in deinen Sicherungsordner kopiert. Du wählst ihn beim Speichern. Direkt danach kannst du auch „Rückgängig“ nutzen.';

  @override
  String get tagEditorTagsHeader => 'Tags';

  @override
  String get tagEditorFieldTitle => 'Titel';

  @override
  String get tagEditorFieldArtist => 'Künstler';

  @override
  String get tagEditorFieldAlbum => 'Album';

  @override
  String get tagEditorFieldAlbumArtist => 'Albumkünstler';

  @override
  String get tagEditorFieldGenre => 'Genre';

  @override
  String get tagEditorFieldYear => 'Jahr';

  @override
  String get tagEditorFieldTrackNumber => 'Titelnummer';

  @override
  String get tagEditorChanged => 'Geändert';

  @override
  String tagEditorRevert(String field) {
    return 'Änderung an $field rückgängig machen';
  }

  @override
  String tagEditorWas(String value) {
    return 'Vorher: „$value“';
  }

  @override
  String tagEditorForAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Für alle $count Songs',
      two: 'Für beide Songs',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixed(String values, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bei jedem Song anders: $values. Tippe, um einen Wert für alle $count zu setzen.',
      two: 'Bei jedem Song anders: $values. Tippe, um einen Wert für beide zu setzen.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixedMore(String shown, int count) {
    return '$shown und $count weitere';
  }

  @override
  String tagEditorQuoted(String value) {
    return '„$value“';
  }

  @override
  String get tagEditorEmptyValue => '(leer)';

  @override
  String tagEditorMixedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Jeder Song behält seinen Titel. Tippe nur, um allen $count denselben zu geben.',
      two: 'Jeder Song behält seinen Titel. Tippe nur, um beiden denselben zu geben.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepDifferent => 'Unterschiedliche Werte behalten';

  @override
  String get tagEditorNoYear => 'Ohne Jahr';

  @override
  String get tagEditorNoTrackNumber => 'Keine Titelnummer';

  @override
  String get tagEditorTrackKeepsOwn => 'Jeder Song behält seine eigene';

  @override
  String tagEditorTrackNow(String values) {
    return 'Jetzt: $values.';
  }

  @override
  String tagEditorTrackNowSomeWithout(String values, int count) {
    return 'Jetzt: $values ($count ohne).';
  }

  @override
  String get tagEditorTrackAlone => 'Zum Ändern der Titelnummer bearbeite den Song einzeln.';

  @override
  String get tagEditorEmpty => 'Leer';

  @override
  String get tagEditorYearError => 'Gib ein Jahr mit 4 Ziffern ein, z. B. 2016';

  @override
  String get tagEditorTrackNumberError => 'Gib eine Titelnummer ein, z. B. 3 oder 3/12';

  @override
  String tagEditorRemoveJunk(String part) {
    return '„$part“ aus dem Titel entfernen?';
  }

  @override
  String get tagEditorRemove => 'Entfernen';

  @override
  String tagEditorSplitArtistsAsk(int count) {
    return 'Sieht nach $count Künstlern aus. Trennen, damit jeder eine eigene Künstlerseite bekommt?';
  }

  @override
  String tagEditorSplitGenresAsk(int count) {
    return 'Sieht nach $count Genres aus. Trennen?';
  }

  @override
  String get tagEditorSplitArtistsNote =>
      'Nur ein Vorschlag: Manche Namen enthalten Komma, & oder /, wie AC/DC oder Earth, Wind & Fire.';

  @override
  String get tagEditorSplitGenresNote =>
      'Nur ein Vorschlag: Manche Genres enthalten / oder &, wie R&B oder Drum & Bass.';

  @override
  String tagEditorSplitIntoArtists(int count) {
    return 'In $count Künstler trennen';
  }

  @override
  String get tagEditorSplit => 'Trennen';

  @override
  String tagEditorSplitEachArtistsAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs haben mehr als einen Künstler in einem Namen, z. B. „$example“.',
      one: '1 Song hat mehr als einen Künstler in einem Namen, z. B. „$example“.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorSplitEachGenresAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs haben mehr als ein Genre in einem Namen, z. B. „$example“.',
      one: '1 Song hat mehr als ein Genre in einem Namen, z. B. „$example“.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorSplitEach => 'Jeden einzeln trennen';

  @override
  String tagEditorWillSplitArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bei $count Songs werden die Künstler getrennt.',
      one: 'Bei 1 Song werden die Künstler getrennt.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorWillSplitGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bei $count Songs werden die Genres getrennt.',
      one: 'Bei 1 Song werden die Genres getrennt.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorDontSplit => 'Nicht trennen';

  @override
  String tagEditorArtistsLabel(int count) {
    return 'Künstler · $count';
  }

  @override
  String tagEditorGenresLabel(int count) {
    return 'Genres · $count';
  }

  @override
  String tagEditorSavedAsArtists(int count) {
    return 'Als $count getrennte Künstler in der Datei gespeichert.';
  }

  @override
  String tagEditorSavedAsGenres(int count) {
    return 'Als $count getrennte Genres in der Datei gespeichert.';
  }

  @override
  String get tagEditorJoin => 'Zu einem Namen verbinden';

  @override
  String get tagEditorAiNote =>
      'KI-Tags (Stil, Stimmung, Instrumente, Sprache) werden hier nicht bearbeitet. Tippe in „Läuft gerade“ › Songinfos auf eines und nutze „Falsch?“.';

  @override
  String get tagEditorDiscardTitle => 'Änderungen verwerfen?';

  @override
  String tagEditorDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Die Änderungen an $count Songs werden nicht gespeichert. Die Dateien bleiben, wie sie sind.',
      one:
          'Die Änderungen an diesem Song werden nicht gespeichert. Die Dateien bleiben, wie sie sind.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepEditing => 'Weiter bearbeiten';

  @override
  String get tagEditorDiscard => 'Verwerfen';

  @override
  String tagEditorConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Änderungen in $count Dateien speichern?',
      one: 'Änderungen in dieser Datei speichern?',
    );
    return '$_temp0';
  }

  @override
  String tagEditorAlreadyMatch(String what, int count) {
    return '$what · $count stimmen schon überein';
  }

  @override
  String tagEditorPickedSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ausgewählte Songs',
      one: '1 ausgewählter Song',
    );
    return '$_temp0';
  }

  @override
  String tagEditorLineLabel(String field, String songs) {
    return '$field · $songs';
  }

  @override
  String tagEditorSplitInto(int count, String names) {
    return 'In $count getrennt: $names';
  }

  @override
  String tagEditorJoinedBack(String name) {
    return 'Zu einem Namen verbunden: $name';
  }

  @override
  String get tagEditorSplitSeparateArtists => 'In einzelne Künstler aufgeteilt';

  @override
  String get tagEditorSplitSeparateGenres => 'In einzelne Genres aufgeteilt';

  @override
  String get tagEditorRemoved => 'Entfernt';

  @override
  String get tagEditorBackedUpFirst => 'Die alten Tags werden zuerst gesichert';

  @override
  String tagEditorBackedUpTo(String path) {
    return 'Nach $path. Deine KI-Tag-Korrekturen ändern sich nicht.';
  }

  @override
  String get tagEditorCancel => 'Abbrechen';

  @override
  String tagEditorSaveFiles(int count) {
    return '$count Dateien speichern';
  }

  @override
  String get tagEditorSaving => 'Speichern…';

  @override
  String tagEditorSavingProgress(int done, int total) {
    return '$done von $total Dateien werden gespeichert…';
  }

  @override
  String get tagEditorSavedOne => 'Gespeichert. Die alten Tags sind gesichert.';

  @override
  String tagEditorSavedMany(int count) {
    return '$count Dateien gespeichert. Die alten Tags sind gesichert.';
  }

  @override
  String get tagEditorUndoneOne => 'Rückgängig gemacht. Die Datei hat wieder die alten Tags.';

  @override
  String tagEditorUndoneMany(int count) {
    return 'Rückgängig gemacht. $count Dateien haben wieder die alten Tags.';
  }

  @override
  String tagEditorUndonePartly(int left, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other:
          'Bei $done von $total Dateien rückgängig gemacht. Die anderen behalten die neuen Tags.',
      one: 'Bei $done von $total Dateien rückgängig gemacht. Die andere behält die neuen Tags.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorUndoFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rückgängig nicht möglich. Die Dateien behalten die neuen Tags.',
      one: 'Rückgängig nicht möglich. Die Datei behält die neuen Tags.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultTitle(int saved, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total Songs',
      one: '1 Song',
    );
    return '$saved von $_temp0 gespeichert';
  }

  @override
  String tagEditorResultSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count konnten nicht geändert werden und blieben, wie sie waren.',
      one: '1 konnte nicht geändert werden und blieb, wie er war.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorNothingChangedTitle => 'Keine Songs geändert';

  @override
  String tagEditorNothingChangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Keiner der $count Songs konnte geändert werden. Sie blieben, wie sie waren.',
      one: 'Dieser Song konnte nicht geändert werden. Er blieb, wie er war.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCouldntChangeHeader => 'Nicht änderbar';

  @override
  String tagEditorResultBackupTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die alten Tags der $count gespeicherten Songs sind gesichert',
      one: 'Die alten Tags des gespeicherten Songs sind gesichert',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultBackupBody(String path) {
    return 'Nach $path. „Rückgängig“ stellt sie wieder her.';
  }

  @override
  String get tagEditorOk => 'OK';

  @override
  String get tagEditorNoFolderTitle => 'Wähle zuerst einen Sicherungsordner';

  @override
  String get tagEditorNoFolderBody =>
      'Die alten Tags werden dorthin kopiert, bevor sich eine Datei ändert, damit du sie zurückholen kannst.';

  @override
  String get tagEditorFolderFailedTitle => 'Alte Tags konnten nicht gesichert werden';

  @override
  String get tagEditorFolderFailedBody =>
      'Nichts wurde geändert. Der Sicherungsordner kann nicht genutzt werden. Wähle einen anderen und speichere erneut.';

  @override
  String get tagEditorChooseFolder => 'Ordner wählen';

  @override
  String tagEditorProblemFileType(String type) {
    return '$type-Datei. Die App kann in diesen Dateityp keine Tags schreiben.';
  }

  @override
  String get tagEditorProblemStorage => 'Auf der SD-Karte, die diese App nicht ändern darf.';

  @override
  String get tagEditorProblemAndroidTooOld =>
      'Dieses Handy läuft mit Android 10 oder älter. Die App kann Dateien ab Android 11 ändern.';

  @override
  String get tagEditorProblemSpace =>
      'Nicht genug freier Speicher, um diese Datei sicher zu ändern.';

  @override
  String get tagEditorProblemAccess => 'Du hast der App nicht erlaubt, diese Datei zu ändern.';

  @override
  String get tagEditorProblemNotFound =>
      'Die Datei ist weg. Sie wurde vielleicht verschoben oder gelöscht.';

  @override
  String get tagEditorProblemRead => 'Die Tags der Datei konnten nicht gelesen werden.';

  @override
  String get tagEditorProblemWrite => 'Schreiben der neuen Tags fehlgeschlagen.';

  @override
  String get tagEditorProblemVerify => 'Die neuen Tags ließen sich nicht wie erwartet zurücklesen.';

  @override
  String tagEditorProblemRestore(String path) {
    return 'Schreiben fehlgeschlagen und die alte Datei ließ sich nicht wiederherstellen. Der alte Song liegt in $path.';
  }

  @override
  String get tagEditorProblemRestoreKept =>
      'Schreiben fehlgeschlagen und die alte Datei ließ sich nicht wiederherstellen. Die App behält den alten Song und fragt beim nächsten Öffnen, ihn wiederherzustellen.';

  @override
  String get tagEditorProblemBrokenEarlier =>
      'Die App wurde beim Speichern dieses Songs geschlossen, und er ist noch nicht wiederhergestellt.';

  @override
  String get tagEditorFieldLyrics => 'Songtext';

  @override
  String get tagEditorLyricsHeader => 'Songtext';

  @override
  String get tagEditorNoLyrics => 'Kein Songtext. Hier tippen oder einfügen.';

  @override
  String get tagEditorKeepEachLyrics => 'Songtext jedes Songs behalten';

  @override
  String get tagEditorLyricsHelp => 'Reiner Text, in der Musikdatei gespeichert.';

  @override
  String get tagEditorLyricsFileWins =>
      'In der Musikdatei gespeichert. Suzu zeigt für diesen Song die .lrc-Datei statt dieses Texts.';

  @override
  String get tagEditorTimedLyricsWin =>
      'In der Musikdatei gespeichert. Suzu zeigt für diesen Song den Songtext mit Zeitangaben statt dieses Texts.';

  @override
  String tagEditorLyricsMixed(int count, int total) {
    return '$count von $total Songs haben Songtext. Tippe, um ihn bei allen $total zu ersetzen.';
  }

  @override
  String tagEditorNewLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Neuer Songtext, $count Zeilen',
      one: 'Neuer Songtext, 1 Zeile',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCoverHeader => 'Cover';

  @override
  String get tagEditorFieldCover => 'Cover';

  @override
  String get tagEditorCoverInFile => 'Cover in der Datei';

  @override
  String get tagEditorCoverInFileBody => 'Das im Song gespeicherte Bild';

  @override
  String get tagEditorNoCoverInFile => 'Kein Cover in der Datei';

  @override
  String get tagEditorNoCoverInFileBody => 'Die App zeigt ein Standardcover';

  @override
  String get tagEditorKeepEachCover => 'Cover jedes Songs behalten';

  @override
  String tagEditorCoverCount(int count, int total) {
    return '$count von $total Songs haben eines';
  }

  @override
  String get tagEditorChooseImage => 'Bild wählen…';

  @override
  String get tagEditorChooseImageBody => 'Aus deinen Fotos';

  @override
  String get tagEditorImagePicked => 'Aus deinen Fotos gewählt';

  @override
  String get tagEditorRemoveCover => 'Cover entfernen';

  @override
  String get tagEditorRemoveCoverBody => 'Stattdessen erscheint das Standardcover';

  @override
  String get tagEditorNewCover => 'Neues Bild';

  @override
  String get tagEditorCoverRemoved => 'Entfernt. Das Standardcover erscheint.';

  @override
  String get trimSongMenu => 'Song zuschneiden';

  @override
  String get trimSongTitle => 'Song zuschneiden';

  @override
  String get trimSongSave => 'Speichern';

  @override
  String trimSongFacts(String artist, String length, String type) {
    return '$artist · $length · $type';
  }

  @override
  String get trimSongHint =>
      'Zieh die beiden Griffe, um den Teil zu wählen, der bleibt. Zum Vergrößern aufziehen.';

  @override
  String get trimSongReading => 'Song wird gelesen…';

  @override
  String get trimSongWaveformFailed => 'Der Ton dieses Songs konnte nicht gelesen werden.';

  @override
  String get trimSongWaveformFailedBody =>
      'Die Datei ist vielleicht beschädigt. Der Song spielt wie bisher.';

  @override
  String get trimSongTryAgain => 'Erneut versuchen';

  @override
  String trimSongUnsupported(String type) {
    return 'Zuschneiden ist für $type-Dateien noch nicht möglich.';
  }

  @override
  String trimSongUnsupportedFile(String type) {
    return 'Diese $type-Datei lässt sich nicht zuschneiden.';
  }

  @override
  String get trimSongUnsupportedBody =>
      'Die meisten MP3-, WAV-, M4A-, FLAC-, OGG- und Opus-Songs lassen sich zuschneiden.';

  @override
  String get trimSongAndroidTooOld => 'Zum Zuschneiden braucht es Android 11 oder neuer.';

  @override
  String trimSongAndroidTooOldBody(String version) {
    return 'Dieses Handy läuft mit Android $version. Der Song spielt wie bisher.';
  }

  @override
  String get trimSongStartHandle => 'Anfang des Teils, der bleibt';

  @override
  String get trimSongEndHandle => 'Ende des Teils, der bleibt';

  @override
  String trimSongStartValue(String time) {
    return 'Anfang $time';
  }

  @override
  String trimSongEndValue(String time) {
    return 'Ende $time';
  }

  @override
  String get trimSongPlayFromView => 'Ab der Mitte des sichtbaren Teils abspielen';

  @override
  String trimSongKeptEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString Sekunden',
      one: '1 Sekunde',
    );
    return 'Den bleibenden Teil $_temp0 früher setzen';
  }

  @override
  String trimSongKeptLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString Sekunden',
      one: '1 Sekunde',
    );
    return 'Den bleibenden Teil $_temp0 später setzen';
  }

  @override
  String get trimSongZoomOut => 'Verkleinern';

  @override
  String get trimSongZoomIn => 'Vergrößern';

  @override
  String get trimSongInView => 'Sichtbarer Teil des Songs';

  @override
  String trimSongRange(String start, String end) {
    return '$start bis $end';
  }

  @override
  String get trimSongStart => 'Anfang';

  @override
  String get trimSongEnd => 'Ende';

  @override
  String get trimSongNewLength => 'Neue Länge';

  @override
  String trimSongOldLength(String length) {
    return 'vorher $length';
  }

  @override
  String get trimSongPlay => 'Abspielen';

  @override
  String trimSongPlayLast(int seconds) {
    return 'Letzte $seconds s abspielen';
  }

  @override
  String get trimSongStop => 'Stopp';

  @override
  String get trimSongTapTip => 'Tippe in den bleibenden Teil, um von dort abzuspielen.';

  @override
  String get trimSongFineTune => 'Feinabstimmung';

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
      other: '$secondsString Sekunden',
      one: '1 Sekunde',
    );
    return 'Anfang $_temp0 früher';
  }

  @override
  String trimSongStartLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString Sekunden',
      one: '1 Sekunde',
    );
    return 'Anfang $_temp0 später';
  }

  @override
  String trimSongEndEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString Sekunden',
      one: '1 Sekunde',
    );
    return 'Ende $_temp0 früher';
  }

  @override
  String trimSongEndLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString Sekunden',
      one: '1 Sekunde',
    );
    return 'Ende $_temp0 später';
  }

  @override
  String trimSongConfirmTitle(String title, String length) {
    return '„$title“ auf $length kürzen?';
  }

  @override
  String get trimSongConfirmBody =>
      'Die abgeschnittenen Teile werden dauerhaft aus der Datei entfernt.';

  @override
  String get trimSongKeeps => 'Bleibt';

  @override
  String get trimSongLength => 'Länge';

  @override
  String trimSongLengthChange(String oldLength, String newLength) {
    return '$oldLength → $newLength';
  }

  @override
  String get trimSongCancel => 'Abbrechen';

  @override
  String get trimSongConfirmCut => 'Schneiden und speichern';

  @override
  String get trimSongTrimming => 'Wird zugeschnitten…';

  @override
  String trimSongDone(String title, String oldLength, String newLength) {
    return '„$title“ zugeschnitten · $oldLength → $newLength';
  }

  @override
  String trimSongFailed(String title) {
    return '„$title“ konnte nicht zugeschnitten werden.';
  }

  @override
  String get trimSongFileUnchanged => 'Die Datei wurde nicht geändert.';

  @override
  String get trimSongNoSpace => 'Nicht genug freier Speicher, um diesen Song sicher zuzuschneiden.';

  @override
  String trimSongRestoreFailed(String path) {
    return 'Schreiben fehlgeschlagen und die alte Datei ließ sich nicht wiederherstellen. Der alte Song liegt in $path.';
  }

  @override
  String get trimSongRestoreKept =>
      'Schreiben fehlgeschlagen und die alte Datei ließ sich nicht wiederherstellen. Die App behält den alten Song und fragt beim nächsten Öffnen, ihn wiederherzustellen.';

  @override
  String get trimSongBrokenEarlier =>
      'Die App wurde beim Speichern dieses Songs geschlossen, und er ist noch nicht wiederhergestellt.';

  @override
  String songRescueTitle(String title) {
    return 'Die App wurde beim Speichern von „$title“ geschlossen';
  }

  @override
  String get songRescueBody =>
      'Die Songdatei ist abgeschnitten. Die App hat noch den ganzen Song, wie er vorher war.';

  @override
  String get songRescuePutBack => 'Song wiederherstellen';

  @override
  String get songRescuePuttingBack => 'Wird wiederhergestellt…';

  @override
  String get songRescueNotNow => 'Nicht jetzt';

  @override
  String songRescueDone(String title) {
    return '„$title“ ist wieder wie vorher';
  }

  @override
  String songRescueDoneOtherFile(String title, String path) {
    return '„$title“ ist wieder wie vorher. Die Datei, die an seiner Stelle lag, ist in $path.';
  }

  @override
  String songRescueFailedTitle(String title) {
    return '„$title“ konnte nicht wiederhergestellt werden';
  }

  @override
  String songRescueSavedTitle(String title) {
    return '„$title“ ist in einem anderen Ordner gespeichert';
  }

  @override
  String songRescueCopyAt(String path) {
    return 'Er konnte nicht an seinen alten Platz zurück. Der ganze Song liegt in $path.';
  }

  @override
  String get songRescueCopyKept =>
      'Die App behält den alten Song und fragt beim nächsten Öffnen erneut.';

  @override
  String songRescueOtherFileAt(String path) {
    return 'Die Datei, die an seiner Stelle lag, ist in $path.';
  }

  @override
  String get songRescueOk => 'OK';

  @override
  String get trimSongOk => 'OK';

  @override
  String get whatsNewTitle => 'Neuigkeiten';

  @override
  String whatsNewRowSubtitle(String version) {
    return 'Version $version';
  }

  @override
  String get whatsNewPromiseTitle => 'Unser Versprechen: Kein Update entfernt eine Funktion';

  @override
  String get whatsNewPromiseBody =>
      'Große Neugestaltungen wählst immer du selbst, und dein jetziges Layout bleibt, bis du wechselst.';

  @override
  String whatsNewVersion(String version) {
    return 'Version $version';
  }

  @override
  String get whatsNewFooter => 'Hier steht jede Version mit ihren Änderungen.';

  @override
  String get settingsGroupCar => 'Auto und Bluetooth';

  @override
  String get settingsBluetoothAutoPlay => 'Bei Bluetooth-Verbindung abspielen';

  @override
  String get batteryStillStopsTitle => 'Stoppt immer noch? Schritte ansehen';

  @override
  String get batteryStillStopsSubtitle =>
      'Xiaomi und manche andere Handys haben einen eigenen Energiesparmodus';

  @override
  String get deleteFromPhone => 'Vom Handy löschen';

  @override
  String deleteConfirmTitleOne(String title) {
    return '„$title“ löschen?';
  }

  @override
  String deleteConfirmTitleMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs löschen?',
      one: 'Diesen Song löschen?',
    );
    return '$_temp0';
  }

  @override
  String deleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sie kommen in den Papierkorb des Handys. Du kannst es rückgängig machen.',
      one: 'Er kommt in den Papierkorb des Handys. Du kannst es rückgängig machen.',
    );
    return '$_temp0';
  }

  @override
  String get deleteConfirmCancel => 'Abbrechen';

  @override
  String get deleteUndoDeleted => 'Gelöscht';

  @override
  String deleteUndoQuotedTitle(String title) {
    return '„$title“';
  }

  @override
  String deleteUndoSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0';
  }

  @override
  String get deleteUndoInTrash => '30 Tage im Papierkorb';

  @override
  String deleteUndoStrip(String title) {
    return '„$title“ gelöscht';
  }

  @override
  String deleteUndoButtonLabel(String what) {
    return 'Rückgängig: $what wiederherstellen';
  }

  @override
  String deleteAnnounceOne(String title) {
    return '„$title“ in den Papierkorb des Handys verschoben. Schaltfläche „Rückgängig“ verfügbar.';
  }

  @override
  String deleteAnnounceMany(int count) {
    return '$count Songs in den Papierkorb des Handys verschoben. Schaltfläche „Rückgängig“ verfügbar.';
  }

  @override
  String deleteUndoClosedAnnounce(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '„Rückgängig“ geschlossen. Die Songs bleiben im Papierkorb des Handys.',
      one: '„Rückgängig“ geschlossen. Der Song bleibt im Papierkorb des Handys.',
    );
    return '$_temp0';
  }

  @override
  String deleteRestoredOne(String title) {
    return '„$title“ wiederhergestellt';
  }

  @override
  String deleteRestoredMany(int count) {
    return '$count Songs wiederhergestellt';
  }

  @override
  String get deleteNeedsAndroid11 => 'Zum Löschen von Songs braucht es Android 11 oder neuer.';

  @override
  String selectionCount(int count) {
    return '$count ausgewählt';
  }

  @override
  String get selectionNone => 'Songs auswählen';

  @override
  String get selectionClose => 'Auswahl schließen';

  @override
  String get selectionSelectAll => 'Alle auswählen';

  @override
  String selectionSelectAllLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Songs in dieser Liste auswählen',
      one: 'Den 1 Song in dieser Liste auswählen',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeselectAll => 'Auswahl aufheben';

  @override
  String get selectionDeselectAllLabel => 'Alle Songs abwählen';

  @override
  String get selectionTopBarLabel => 'Ausgewählte Songs';

  @override
  String get selectionActionsLabel => 'Aktionen für die ausgewählten Songs';

  @override
  String get selectionAddToPlaylist => 'Zu Playlist hinzufügen';

  @override
  String get selectionDelete => 'Löschen';

  @override
  String get selectionRemove => 'Entfernen';

  @override
  String get selectionMore => 'Mehr';

  @override
  String addManyTitle(int count) {
    return '$count Songs hinzufügen zu…';
  }

  @override
  String addManyNamesTwo(String first, String second) {
    return '$first, $second';
  }

  @override
  String addManyNamesMore(String first, String second, int more) {
    return '$first, $second und $more weitere';
  }

  @override
  String addManyNewHint(int count) {
    return 'Benenne sie, dann kommen diese $count Songs als Erstes rein';
  }

  @override
  String addManyAllIn(int count) {
    return 'Alle $count schon drin';
  }

  @override
  String addManySomeIn(int inCount, int count) {
    return '$inCount von $count schon drin';
  }

  @override
  String addManyAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 zu $name hinzugefügt';
  }

  @override
  String addManyAddedSomeIn(int count, String name, int already) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 zu $name hinzugefügt · $already schon drin';
  }

  @override
  String addManyNameSubtitle(int count) {
    return 'Die $count gewählten Songs kommen als Erstes rein.';
  }

  @override
  String get addToPlaylistPick => 'Playlist wählen';

  @override
  String addToPlaylistAddTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Playlists',
      one: '1 Playlist',
    );
    return 'Zu $_temp0 hinzufügen';
  }

  @override
  String addToPlaylistRemoveFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Playlists',
      one: '1 Playlist',
    );
    return 'Aus $_temp0 entfernen';
  }

  @override
  String get addToPlaylistSaveChanges => 'Änderungen speichern';

  @override
  String addToPlaylistAdded(String where) {
    return 'Zu $where hinzugefügt';
  }

  @override
  String addToPlaylistRemoved(String where) {
    return 'Aus $where entfernt';
  }

  @override
  String addToPlaylistQuoted(String name) {
    return '„$name“';
  }

  @override
  String addToPlaylistTwo(String first, String second) {
    return '$first und $second';
  }

  @override
  String addToPlaylistCount(int count) {
    return '$count Playlists';
  }

  @override
  String playerSongFailedSkipped(String title) {
    return '„$title“ konnte nicht abgespielt werden und wurde übersprungen.';
  }

  @override
  String playerSongFailed(String title) {
    return '„$title“ konnte nicht abgespielt werden.';
  }

  @override
  String get playerSongFailedNoTitleSkipped =>
      'Ein Song konnte nicht abgespielt werden und wurde übersprungen.';

  @override
  String get playerSongFailedNoTitle => 'Dieser Song konnte nicht abgespielt werden.';

  @override
  String get openedFileListName => 'Geöffnete Datei';

  @override
  String openedFileFailed(String name) {
    return '„$name“ konnte nicht geöffnet werden.';
  }

  @override
  String get openedFileFailedNoName => 'Diese Datei konnte nicht geöffnet werden.';

  @override
  String get nowPlayingStyleUnsure => 'Unsicher';

  @override
  String get lyricsWithChords => 'Mit Akkorden';

  @override
  String get chordsTitle => 'Akkorde';

  @override
  String get chordsAnalysingFast => 'Song wird mit den schnellen Akkorden analysiert…';

  @override
  String get chordsAnalysingDetailed => 'Song wird mit den detaillierten Akkorden analysiert…';

  @override
  String get chordsAnalysingText =>
      'Die schnellen Akkorde brauchen einige Sekunden, bei sehr langen Songs einige Minuten. Sie werden für diesen Song gespeichert, du musst es also nicht wiederholen. Du kannst weiterhören.';

  @override
  String get chordsAnalysingDetailedText =>
      'Die detaillierten Akkorde dauern etwa so lange wie der Song. Sie werden für diesen Song gespeichert, du musst es also nicht wiederholen. Du kannst weiterhören.';

  @override
  String chordsPercent(int percent) {
    return '$percent%';
  }

  @override
  String chordsPercentAndTime(int percent, String timeLeft) {
    return '$percent% · $timeLeft';
  }

  @override
  String get chordsStop => 'Stopp';

  @override
  String get chordsUseFast => '„Schnell“ für diesen Song nutzen';

  @override
  String get chordsNotAnalysed => 'Dieser Song ist noch nicht analysiert';

  @override
  String get chordsAnalyse => 'Song analysieren';

  @override
  String get chordsNone => 'Keine Akkorde erkannt';

  @override
  String get chordsNoneText => 'Das kann bei Sprache, Schlagzeug oder Geräuschen passieren.';

  @override
  String get chordsFailed => 'Dieser Song konnte nicht analysiert werden';

  @override
  String get chordsAiNote => 'Von KI erkannt. Manche Akkorde können falsch sein.';

  @override
  String get chordsAiNoteShort => 'Von KI erkannt, kann falsch sein.';

  @override
  String get chordsGetDetailed => 'Detaillierte holen';

  @override
  String get chordsDetailedFailed => 'Die detaillierten Akkorde haben nicht geklappt.';

  @override
  String get chordsDetailedWaiting => 'Detaillierte Akkorde warten auf einen anderen Song…';

  @override
  String chordsDetailedWorking(String progress) {
    return 'Detaillierte Akkorde… $progress';
  }

  @override
  String chordsFastWorking(String progress) {
    return 'Schnelle Akkorde… $progress';
  }

  @override
  String get chordsDetailedReady => 'Detaillierte Akkorde sind fertig';

  @override
  String get chordsShowDetailed => 'Zeigen';

  @override
  String get chordsModelFast => 'Schnell';

  @override
  String get chordsModelFastText =>
      'Nutzt ein kleineres Modell, ChordMini BTC. Grundakkorde (M, m, 7, sus, aug, dim).';

  @override
  String get chordsModelDetailed => 'Detailliert';

  @override
  String get chordsModelDetailedText =>
      'Nutzt ein größeres Modell, Tsumugi Chords. Kennt mehr Akkordtypen, z. B. C/E, add und alt. Braucht ein paar Minuten pro Song.';

  @override
  String chordsModelChip(String model) {
    return 'Akkorde: $model. Für diesen Song ändern';
  }

  @override
  String get chordsOfThisSong => 'Akkorde dieses Songs';

  @override
  String get chordProgression => 'Akkordfolge';

  @override
  String chordProgressionName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'axis': 'Axis-Folge',
      'fifties': '50er-Jahre-Folge',
      'komuro': 'Komuro-Folge',
      'turnaround': 'Turnaround',
      'circleOfFifths': 'Quintenzirkel',
      'twoFiveOne': 'Zwei-Fünf-Eins',
      'threeChords': 'Drei-Akkorde-Trick',
      'royalRoad': 'Royal road',
      'justTheTwoOfUs': 'Just-the-Two-of-Us-Folge',
      'andalusian': 'Andalusische Kadenz',
      'canon': 'Pachelbels Kanon',
      'mixolydian': 'Mixolydischer Vamp',
      'twelveBarBlues': '12-Takt-Blues',
      'hopscotch': 'Hopscotch-Folge',
      'marioCadence': 'Mario-Kadenz',
      'junjo': 'Junjo-Folge',
      'ragtime': 'Ragtime-Folge',
      'backdoor': 'Backdoor-Folge',
      'dameronTurnaround': 'Tadd-Dameron-Turnaround',
      'coltraneChanges': 'Coltrane Changes',
      'minorTwoFiveOne': 'Moll-Zwei-Fünf-Eins',
      'aeolianShuttle': 'Äolisches Pendel',
      'lament': 'Lamento',
      'extendedPlagal': 'Erweiterte plagale Folge',
      'minorBlues': 'Moll-Blues',
      'eightBarBlues': '8-Takt-Blues',
      'sixteenBarBlues': '16-Takt-Blues',
      'cityPopDescent': 'City-Pop-Abstieg',
      'stepwiseDescent': 'Stufenweiser Abstieg',
      'plagalSigh': 'Plagaler Seufzer',
      'creep': 'Creep-Folge',
      'lydianCadence': 'Lydische Kadenz',
      'chromaticDescent': 'Chromatischer Abstieg',
      'risingSun': 'Rising-Sun-Folge',
      'folia': 'La Folia',
      'romanesca': 'Romanesca',
      'passamezzoAntico': 'Passamezzo antico',
      'neapolitanCadence': 'Neapolitanische Kadenz',
      'tritoneTwoFiveOne': 'Tritonussubstitution',
      'tritoneTurnaround': 'Tritonus-Turnaround',
      'aTrain': 'A-Train-Folge',
      'minorTurnaround': 'Moll-Turnaround',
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
    return 'Akkordfolge: $numbers';
  }

  @override
  String get chordProgressionTwo => 'In diesem Song wiederholen sich zwei Schleifen.';

  @override
  String chordProgressionDetectedWith(String model) {
    return 'Nur in den Akkorden von „$model“ erkannt';
  }

  @override
  String get chordProgressionPlaying => 'Läuft gerade';

  @override
  String progressionPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stellen · eine antippen zum Abspielen',
      one: '1 Stelle · zum Abspielen antippen',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesOfSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stellen · eine antippen, um diesen Song zu spielen',
      one: '1 Stelle · antippen, um diesen Song zu spielen',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesSpoken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stellen',
      one: '1 Stelle',
    );
    return 'Wo sie im Song läuft, $_temp0';
  }

  @override
  String progressionPlayingFrom(String time) {
    return 'Wiedergabe ab $time';
  }

  @override
  String progressionPlayFrom(String time) {
    return 'Ab $time abspielen';
  }

  @override
  String progressionPlaySongFrom(String time) {
    return 'Diesen Song ab $time abspielen';
  }

  @override
  String progressionPlayingSong(String title, String time) {
    return '„$title“ läuft ab $time';
  }

  @override
  String get chordProgressionNoName => 'Kein Name';

  @override
  String get progressionYours => 'Deine';

  @override
  String get progressionAll => 'Alle Akkordfolgen';

  @override
  String chordProgressionText(String key, String note) {
    return 'Jede Zahl ist eine Stufe der Tonleiter $key, 1 ist also $note.';
  }

  @override
  String chordProgressionInKey(String progression, String key) {
    return '$progression (in $key)';
  }

  @override
  String chordProgressionOtherKey(String key) {
    return 'Die Akkorde passen besser zu dieser Tonart als zur Tonart des Songs ($key).';
  }

  @override
  String get chordProgressionNone =>
      'In diesem Song wurden keine sich wiederholenden Akkorde erkannt.';

  @override
  String get chordProgressionNotAnalysed =>
      'Die Akkorde dieses Songs sind noch nicht analysiert. Die Akkordfolge erscheint, sobald sie es sind.';

  @override
  String get chordProgressionOpenChords => 'Akkorde öffnen';

  @override
  String progressionSongsWithChords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nur deine $count Songs mit Akkorden können passen.',
      one: 'Nur dein 1 Song mit Akkorden kann passen.',
    );
    return '$_temp0';
  }

  @override
  String progressionSongsWithChordsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nur die $count Songs hier mit Akkorden können passen.',
      one: 'Nur der 1 Song hier mit Akkorden kann passen.',
    );
    return '$_temp0';
  }

  @override
  String get progressionNoChords =>
      'Noch haben keine Songs Akkorde. Spiel einen Song und öffne „Akkorde“ in „Läuft gerade“. Sobald die Akkorde fertig sind, erscheinen die Akkordfolgen hier.';

  @override
  String get progressionNoChordsHere =>
      'Noch haben keine Songs dieser Playlist Akkorde. Spiel einen Song und öffne „Akkorde“ in „Läuft gerade“. Sobald die Akkorde fertig sind, erscheinen die Akkordfolgen hier.';

  @override
  String progressionRuleSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nur deine $count Songs mit Akkorden',
      one: 'Nur dein 1 Song mit Akkorden',
    );
    return 'Wie 1-5-6-4 · Axis-Folge. $_temp0';
  }

  @override
  String get progressionNoChordsRule =>
      'Noch haben keine Songs Akkorde. Spiel einen Song und öffne „Akkorde“ in „Läuft gerade“. Sobald die Akkorde fertig sind, kannst du diese Regel nutzen.';

  @override
  String progressionRuleHint(String songs) {
    return '$songs Jede Zahl ist eine Stufe der Tonleiter.';
  }

  @override
  String get progressionsAbout => 'Über Akkordfolgen';

  @override
  String get progressionCommonLoop => 'Gängige Schleife';

  @override
  String get progressionAddOwn => 'Eigene Akkordfolge hinzufügen';

  @override
  String progressionEditOwn(String name) {
    return '$name bearbeiten';
  }

  @override
  String get progressionEditOwnAll => 'Eigene Akkordfolgen hinzufügen oder bearbeiten';

  @override
  String progressionNoneNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Keine bekannte Akkordfolge in den $count Songs mit Akkorden.',
      one: 'Keine bekannte Akkordfolge im 1 Song mit Akkorden.',
    );
    return '$_temp0';
  }

  @override
  String get progressionWorkingOut =>
      'Suzu ermittelt noch die Akkordfolgen deiner Songs, gleich passen also vielleicht mehr Songs.';

  @override
  String progressionFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return 'Suzu konnte die Akkordfolgen von $_temp0 nicht ermitteln, daher fehlen hier vielleicht Songs. Beim nächsten Öffnen der App wird es erneut versucht.';
  }

  @override
  String get progressionUnknownRule =>
      'Diese Suzu-Version kennt die Akkordfolge in den Regeln nicht. Aktualisiere Suzu oder wähle eine andere.';

  @override
  String get progressionDeletedRule =>
      'Jede Akkordfolge in der Regel wurde gelöscht, daher passen keine Songs. Wähle eine andere.';

  @override
  String get progressionDeletedFilter =>
      'Jede gewählte Akkordfolge wurde gelöscht, daher passen keine Songs.';

  @override
  String get progressionDeleted => 'Gelöschte Akkordfolge';

  @override
  String progressionMajorStep(String step) {
    return 'Dur $step';
  }

  @override
  String progressionMinorStep(String step) {
    return 'Moll $step';
  }

  @override
  String get progressionUnknown => 'Unbekannte Akkordfolge';

  @override
  String chordsWorkingOnSong(String progress) {
    return 'Arbeitet an diesem Song… $progress';
  }

  @override
  String get chordsWaitingForSong => 'Wartet auf einen anderen Song…';

  @override
  String get chordsModelFailed => 'Hat nicht geklappt. Zum Wiederholen tippen.';

  @override
  String get chordsForEverySong => 'Für jeden Song';

  @override
  String get chordsDetail => 'Akkorddetails';

  @override
  String get allChordsTitle => 'Akkorde aller Songs analysieren';

  @override
  String allChordsWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs ohne Akkorde',
      one: '1 Song ohne Akkorde',
    );
    return '$_temp0';
  }

  @override
  String get allChordsNoSongs => 'Deine Bibliothek hat noch keine Songs';

  @override
  String get allChordsRunning => 'Akkorde aller Songs werden analysiert';

  @override
  String allChordsProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done von $total Songs',
      one: '$done von 1 Song',
    );
    return '$_temp0';
  }

  @override
  String allChordsTimeLeft(String time) {
    return 'noch ca. $time';
  }

  @override
  String get allChordsTimeLeftUnderAMinute => 'noch weniger als eine Minute';

  @override
  String get allChordsAfterAnalysis => 'Geht nach der Songanalyse weiter';

  @override
  String get allChordsStop => 'Stopp';

  @override
  String allChordsStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Gestoppt. $count Songs haben Akkorde bekommen.',
      one: 'Gestoppt. 1 Song hat Akkorde bekommen.',
      zero: 'Gestoppt. Kein Song hat Akkorde bekommen.',
    );
    return '$_temp0';
  }

  @override
  String allChordsReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Akkorde für $count Songs fertig',
      one: 'Akkorde für 1 Song fertig',
    );
    return '$_temp0';
  }

  @override
  String get allChordsEverySong => 'Jeder Song hat Akkorde.';

  @override
  String allChordsEverySongExcept(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Jeder Song hat Akkorde, außer $count Songs über $length.',
      one: 'Jeder Song hat Akkorde, außer 1 Song über $length.',
    );
    return '$_temp0';
  }

  @override
  String allChordsFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs konnten nicht analysiert werden.',
      one: '1 Song konnte nicht analysiert werden.',
    );
    return '$_temp0';
  }

  @override
  String allChordsMissing(int count, String model) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs haben noch keine Akkorde von „$model“.',
      one: '1 Song hat noch keine Akkorde von „$model“.',
    );
    return '$_temp0';
  }

  @override
  String allChordsHaveThem(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs haben sie schon.',
      one: '1 Song hat sie schon.',
    );
    return '$_temp0';
  }

  @override
  String allChordsNoneMissing(String model) {
    return 'Kein Song ist mehr mit „$model“ zu analysieren.';
  }

  @override
  String allChordsFastText(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Grundakkorde, z. B. Moll, Septakkord und sus4. Etwa $seconds Sekunden pro Song.',
      one: 'Grundakkorde, z. B. Moll, Septakkord und sus4. Etwa 1 Sekunde pro Song.',
    );
    return '$_temp0';
  }

  @override
  String get allChordsDetailedText =>
      'Mehr Akkordtypen, z. B. C/E und add9. Etwa so lang wie der jeweilige Song.';

  @override
  String allChordsAllSongs(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Songs: etwa $time',
      one: '1 Song: etwa $time',
    );
    return '$_temp0';
  }

  @override
  String allChordsAllSongsUnderAMinute(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Songs: unter einer Minute',
      one: '1 Song: unter einer Minute',
    );
    return '$_temp0';
  }

  @override
  String allChordsMinutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String allChordsHours(int hours) {
    return '$hours Std.';
  }

  @override
  String allChordsHoursMinutes(int hours, int minutes) {
    return '$hours Std. $minutes Min.';
  }

  @override
  String get allChordsBattery => 'Verbraucht Akku und läuft im Hintergrund weiter';

  @override
  String get allChordsBatteryText => 'Du kannst weiterhören oder die App schließen.';

  @override
  String get allChordsBatteryCharging =>
      'Nur während das Handy lädt, wie du gewählt hast. Du kannst weiterhören oder die App schließen.';

  @override
  String allChordsLeftOut(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs über $length werden ausgelassen',
      one: '1 Song über $length wird ausgelassen',
    );
    return '$_temp0';
  }

  @override
  String allChordsLeftOutText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zum Analysieren spiel einen ab und öffne „Akkorde“.',
      one: 'Zum Analysieren spiel ihn ab und öffne „Akkorde“.',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours Stunden',
      one: '1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String allChordsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs sind nicht lesbar und werden ausgelassen',
      one: '1 Song ist nicht lesbar und wird ausgelassen',
    );
    return '$_temp0';
  }

  @override
  String get allChordsUnreadableText =>
      'Suzu kann ihre Länge nicht ermitteln, oder die App wurde beim Analysieren geschlossen.';

  @override
  String get allChordsCancel => 'Abbrechen';

  @override
  String allChordsStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs analysieren',
      one: '1 Song analysieren',
      zero: 'Analysieren',
    );
    return '$_temp0';
  }

  @override
  String get chordsNext => 'Nächster';

  @override
  String chordsInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count Schlägen',
      one: 'in 1 Schlag',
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
      other: 'Nächster in $count Schlägen',
      one: 'Nächster in 1 Schlag',
    );
    return '$_temp0';
  }

  @override
  String chordsNextInTime(String time) {
    return 'Nächster in $time';
  }

  @override
  String chordsBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schläge',
      one: '1 Schlag',
    );
    return '$_temp0';
  }

  @override
  String get chordsSideBySide => 'Akkorde nebeneinander';

  @override
  String get chordsAllBeats => 'Alle Akkorde, Schlag für Schlag';

  @override
  String get chordsLast => 'Letzter Akkord';

  @override
  String get chordsNoMore => 'Keine Akkorde mehr';

  @override
  String get chordsNoChord => 'Kein Akkord';

  @override
  String chordsSpokenPart(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'flat': 'B',
      'sharp': 'Kreuz',
      'major': 'Dur',
      'minor': 'Moll',
      'dim': 'vermindert',
      'aug': 'übermäßig',
      'sus': 'sus',
      'add': 'add',
      'over': 'über',
      'n2': 'zwei',
      'n4': 'vier',
      'n5': 'fünf',
      'n6': 'sechs',
      'n7': 'sieben',
      'n9': 'neun',
      'n11': 'elf',
      'n13': 'dreizehn',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordsSpokenNowAndNext(String now, String next) {
    return '$now. Als Nächstes: $next';
  }

  @override
  String chordsSoundsLike(String chord) {
    return 'klingt wie $chord';
  }

  @override
  String chordsBassNote(String note) {
    return 'Basston: $note';
  }

  @override
  String get chordsNow => 'Jetzt';

  @override
  String chordsJumpTo(String chord, String time) {
    return '$chord, bei $time. Dorthin springen';
  }

  @override
  String get chordsComing => 'Kommende Akkorde';

  @override
  String get chordsViewTitle => 'Akkordansicht';

  @override
  String chordsViewChip(String view) {
    return 'Akkordansicht: $view. Ändern';
  }

  @override
  String chordsWithCapo(String instrument, int fret) {
    return '$instrument · Kapo $fret';
  }

  @override
  String get chordsShapes => 'Griffe';

  @override
  String get chordsOverview => 'Übersicht';

  @override
  String get chordsGroupsLabel => 'Mit Griffen oder nur die Akkorde';

  @override
  String get chordsGuitar => 'Gitarre';

  @override
  String get chordsPiano => 'Klavier';

  @override
  String get chordsBass => 'Bass';

  @override
  String get chordsUkulele => 'Ukulele';

  @override
  String get chordsStyle => 'Stil';

  @override
  String get chordsStyleBig => 'Großer Akkord';

  @override
  String get chordsStyleCards => 'Karten';

  @override
  String get chordsStyleTable => 'Tabelle';

  @override
  String get chordsBigLetters => 'Große Buchstaben';

  @override
  String get chordsCapo => 'Kapodaster';

  @override
  String get chordsCapoText => 'Die Akkorde zeigen die Griffe, die du hältst';

  @override
  String get chordsCapoOff => 'Aus';

  @override
  String chordsCapoFret(int fret) {
    return 'Bund $fret';
  }

  @override
  String get chordsCapoDown => 'Kapodaster einen Bund tiefer';

  @override
  String get chordsCapoUp => 'Kapodaster einen Bund höher';

  @override
  String get chordsLeftHanded => 'Linkshänder';

  @override
  String get chordsLeftHandedText => 'Spiegelt die Griffe';

  @override
  String get chordsInTable => 'In der Tabelle';

  @override
  String get chordsInTableBoth => 'Beides';

  @override
  String get chordsInTableNumbers => 'Zahlen';

  @override
  String get chordsNotation => 'Schreibweise';

  @override
  String get chordsNotationFull => 'Ausgeschrieben';

  @override
  String get chordsNotationJazz => 'Jazz';

  @override
  String chordsSpokenNumber(String number) {
    return 'Stufe $number';
  }

  @override
  String get progressionsPageTitle => 'Akkordfolgen';

  @override
  String get progressionsPageNoChords =>
      'Noch haben keine Songs Akkorde. Spiel einen Song und öffne „Akkorde“ in „Läuft gerade“.';

  @override
  String get progressionsPageStep => 'Jede Zahl ist eine Stufe der Tonleiter.';

  @override
  String progressionsPageDetected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bekannte Akkordfolgen erkannt.',
      one: '1 bekannte Akkordfolge erkannt.',
      zero: 'Noch keine bekannten Akkordfolgen erkannt.',
    );
    return '$_temp0';
  }

  @override
  String get progressionsPageYours => 'Deine';

  @override
  String get progressionsPageAdd => 'Eigene Akkordfolge hinzufügen';

  @override
  String progressionsPageEdit(String name) {
    return '$name bearbeiten';
  }

  @override
  String progressionsPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'pop': 'Pop',
      'japanesePop': 'Japanischer Pop',
      'kPop': 'K-Pop',
      'cityPop': 'City Pop',
      'jazz': 'Jazz',
      'gospelSoul': 'Gospel und Soul',
      'bluesRock': 'Blues und Rock',
      'folkCountry': 'Folk und Country',
      'latinFlamenco': 'Latin und Flamenco',
      'electronic': 'Elektronisch',
      'filmGames': 'Film und Spiele',
      'classical': 'Klassik und Barock',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get progressionsPageLoops => 'Gängige Schleifen';

  @override
  String get progressionsPageLoopsNote => 'Kein üblicher Name, daher stehen nur die Zahlen da.';

  @override
  String progressionsPageSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
      zero: 'Noch keiner deiner Songs',
    );
    return '$_temp0';
  }

  @override
  String progressionsPageInMinor(String numbers) {
    return 'In Moll $numbers';
  }

  @override
  String get progressionsPageEndsMajor => 'Endet auf einem Dur-Akkord.';

  @override
  String get progressionsPageEndsMinor => 'Endet auf einem Moll-Akkord.';

  @override
  String progressionsPageBars(String bars, int last) {
    return 'Akkorde dauern $bars und $last Takte.';
  }

  @override
  String get progressionsPageMajorThree => 'Die 3 ist ein Dur-Akkord.';

  @override
  String get progressionsPageMinorThree => 'Die 3 ist ein Moll-Akkord.';

  @override
  String progressionSongsLine(String detail, String songs) {
    return '$detail · $songs';
  }

  @override
  String get progressionSongsNone => 'Keiner deiner Songs hat diese Akkordfolge';

  @override
  String get progressionSongsDeleted => 'Du hast diese Akkordfolge gelöscht';

  @override
  String get progressionSongsNotYet => 'Noch keine Songs';

  @override
  String get ownProgressionNew => 'Neue Akkordfolge';

  @override
  String get ownProgressionEdit => 'Akkordfolge bearbeiten';

  @override
  String get ownProgressionName => 'Name';

  @override
  String get ownProgressionNameHint => 'Wie Regentag-Schleife';

  @override
  String get ownProgressionLoop => 'Die Schleife';

  @override
  String get ownProgressionLoopEmpty => 'Deine Schleife erscheint hier';

  @override
  String ownProgressionStart(int fewest, int most) {
    return 'Tippe auf die Zahlen, um die Schleife zu bauen. Eine Schleife hat $fewest bis $most Stufen.';
  }

  @override
  String ownProgressionMoreSteps(int count, int fewest, int most) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Noch $count Stufen hinzufügen.',
      one: 'Noch 1 Stufe hinzufügen.',
    );
    return '$_temp0 Eine Schleife hat $fewest bis $most.';
  }

  @override
  String get ownProgressionRepeats => 'Wiederholte Stufen zählen nur einmal.';

  @override
  String ownProgressionKnown(String name) {
    return 'Das ist „$name“. Suzu kennt sie schon, daher erscheinen Songs damit unter diesem Namen.';
  }

  @override
  String ownProgressionKnownBars(String name) {
    return 'Das sind die Akkorde von „$name“, die Suzu schon kennt. Songs erscheinen unter diesem Namen, wenn auch jeder Akkord so lange dauert wie bei „$name“.';
  }

  @override
  String ownProgressionYoursAlready(String name) {
    return 'Diese Schleife hast du schon: $name.';
  }

  @override
  String get ownProgressionNeedsName => 'Gib ihr einen Namen, um sie zu speichern.';

  @override
  String get ownProgressionCounting => 'Deine Songs mit dieser Schleife werden gezählt…';

  @override
  String ownProgressionSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count deiner Songs wiederholen diese Schleife.',
      one: '1 deiner Songs wiederholt diese Schleife.',
      zero:
          'Noch wiederholt keiner deiner Songs diese Schleife. Suzu sucht sie in jedem Song mit analysierten Akkorden.',
    );
    return '$_temp0';
  }

  @override
  String get ownProgressionReady =>
      'Suzu sucht diese Schleife in jedem Song mit analysierten Akkorden.';

  @override
  String ownProgressionStep(int number) {
    return 'Stufe $number';
  }

  @override
  String ownProgressionStepSpoken(int number, String step) {
    return 'Stufe $number, $step';
  }

  @override
  String ownProgressionRemoveStep(int number) {
    return 'Stufe $number entfernen';
  }

  @override
  String get ownProgressionRemoveLast => 'Letzte Stufe entfernen';

  @override
  String get ownProgressionSignChoice => 'B oder Kreuz';

  @override
  String get ownProgressionFlat => 'B';

  @override
  String get ownProgressionNatural => 'Weder B noch Kreuz';

  @override
  String get ownProgressionSharp => 'Kreuz';

  @override
  String get ownProgressionKindChoice => 'Dur oder Moll';

  @override
  String get ownProgressionMajor => 'Dur';

  @override
  String get ownProgressionMinor => 'Moll';

  @override
  String get ownProgressionEither => 'Beides';

  @override
  String get ownProgressionPickStep =>
      'Tippe oben auf eine Stufe, um sie zu erniedrigen, zu erhöhen, Dur oder Moll zu machen.';

  @override
  String ownProgressionFull(int most) {
    return '$most Stufen sind das Maximum.';
  }

  @override
  String get ownProgressionExplain =>
      'Jede Zahl ist eine Stufe der Dur-Tonleiter, wie in der Liste. Suzu erkennt die Schleife auch in Moll und von jedem Startakkord.';

  @override
  String get ownProgressionSave => 'Speichern';

  @override
  String get ownProgressionSaveChanges => 'Änderungen speichern';

  @override
  String get ownProgressionDelete => 'Akkordfolge löschen';

  @override
  String ownProgressionSaved(String name) {
    return '„$name“ gespeichert';
  }

  @override
  String ownProgressionChanged(String name) {
    return 'Änderungen an „$name“ gespeichert';
  }

  @override
  String ownProgressionUndoNameTaken(String name) {
    return 'Rückgängig nicht möglich. Eine andere Akkordfolge heißt jetzt „$name“.';
  }

  @override
  String ownProgressionUndoLoopTaken(String name) {
    return 'Rückgängig nicht möglich. „$name“ hat jetzt die alten Zahlen.';
  }

  @override
  String ownProgressionDeleted(String name) {
    return '„$name“ gelöscht';
  }

  @override
  String ownProgressionFailed(String name) {
    return '„$name“ konnte nicht gespeichert werden. Versuch es erneut.';
  }

  @override
  String ownProgressionDeleteFailed(String name) {
    return '„$name“ konnte nicht gelöscht werden. Versuch es erneut.';
  }

  @override
  String get ownProgressionDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get ownProgressionDiscardBody => 'Die Akkordfolge ist noch nicht gespeichert.';

  @override
  String get ownProgressionDiscardChangesBody => 'Deine Änderungen sind noch nicht gespeichert.';

  @override
  String get smartDiscardBody => 'Die smarte Playlist ist noch nicht gespeichert.';

  @override
  String get ownProgressionKeepEditing => 'Weiter bearbeiten';

  @override
  String get ownProgressionDiscard => 'Verwerfen';

  @override
  String get mapKindOther => 'Andere Musik';

  @override
  String get mapKindContemporaryClassical => 'Zeitgenössische Klassik';

  @override
  String get mapKindModernClassical => 'Klassik der Moderne';

  @override
  String get mapKindRomanticClassical => 'Klassik der Romantik';

  @override
  String mapKindStyleOfGenre(String style, String genre) {
    return '$style ($genre)';
  }

  @override
  String get genreBrass => 'Blasmusik und Märsche';

  @override
  String get genreChildren => 'Kindermusik';

  @override
  String get genreFolk => 'Folk, World und Country';

  @override
  String get genreFunk => 'Funk und Soul';

  @override
  String get genreHipHop => 'Hip-Hop';

  @override
  String get genreStage => 'Film, Spiele und Bühne';

  @override
  String get genreBlues => 'Blues';

  @override
  String get genreClassical => 'Klassik';

  @override
  String get genreElectronic => 'Elektronisch';

  @override
  String get genreJazz => 'Jazz';

  @override
  String get genreLatin => 'Latin';

  @override
  String get genreNonMusic => 'Sprache und Geräusche';

  @override
  String get genrePop => 'Pop';

  @override
  String get genreReggae => 'Reggae';

  @override
  String get genreRock => 'Rock';

  @override
  String mapKindLineStyle(String genre) {
    return 'Teil von $genre';
  }

  @override
  String get mapKindLineGenre => 'Alle deine Songs dieser Art';

  @override
  String get mapKindLineGenreRest => 'Deine anderen Songs dieser Art';

  @override
  String get mapKindLineOther => 'Songs und Klänge ohne Stil';

  @override
  String get mapListIntro =>
      'Die Karte in Worten: jede Art von Musik mit ihren Songs, die größte zuerst. Songs einer Art klingen ähnlich.';

  @override
  String get mapListIntroNoKinds => 'Noch ist keiner deiner Songs auf der Karte. Der Grund:';

  @override
  String get mapListWalkLine => 'Wähle Viertel der Reihe nach; ihre Songs spielen nacheinander';

  @override
  String mapListKindMeta(String songs, String line) {
    return '$songs · $line';
  }

  @override
  String mapListPlayKind(String kind) {
    return '$kind abspielen';
  }

  @override
  String mapListShowAll(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Alle $countString Songs zeigen';
  }

  @override
  String mapListShowAllLabel(int count, String kind) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Alle $countString Songs zeigen, $kind';
  }

  @override
  String get mapListShowFewer => 'Weniger zeigen';

  @override
  String mapListShowFewerLabel(String kind) {
    return 'Weniger zeigen, $kind';
  }

  @override
  String get mapListNotYet => 'Noch nicht auf der Karte';

  @override
  String get mapListNotYetLine => 'Sie kommen dazu, sobald sie analysiert sind';

  @override
  String get mapListFailed => 'Nicht analysierbar';

  @override
  String mapListFailedTitle(String name, int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name · $countString';
  }

  @override
  String get mapListFailedLine =>
      'Suzu konnte nicht lesen, wie diese Songs klingen, daher kommen sie nicht auf die Karte. Überall sonst spielen sie.';

  @override
  String mapListMixes(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Lange Mixe sind nicht auf der Karte ($countString): Die Songs einer Datei klingen zu verschieden, um sie einzuordnen.';
  }

  @override
  String mapKindPlayingFrom(String kind) {
    return 'Musikkarte · $kind';
  }

  @override
  String get mapWalkPlayingFrom => 'Dein Spaziergang auf der Karte';

  @override
  String shuffleSnackFromMapWalk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0 von deinem Spaziergang auf der Karte';
  }

  @override
  String get homeMapTitle => 'Karte deiner Musik';

  @override
  String get homeMapLine => 'Deine Musik als kleine Stadt. Tippe auf ein Viertel, um es zu hören.';

  @override
  String get homeMapNotYetLine => 'Beginnt, sobald Songs analysiert sind';

  @override
  String get mapTitle => 'Musikkarte';

  @override
  String mapSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Songs',
      one: '1 Song',
    );
    return '$_temp0';
  }

  @override
  String mapSmallSign(String kind, int count) {
    return '$kind $count';
  }

  @override
  String mapTownLabel(String songs) {
    return 'Karte mit $songs.';
  }

  @override
  String mapTownLabelWithList(String songs) {
    return 'Karte mit $songs. Für eine Liste derselben Songs nutze „Als Liste anzeigen“.';
  }

  @override
  String mapVisitLabel(String kind, String songs) {
    return '$kind, $songs. Besuchen';
  }

  @override
  String mapVisitLabelOnWalk(String kind, String songs, int count, String numbers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Stationen',
      one: 'Station',
    );
    return '$kind, $songs, $_temp0 $numbers deines Spaziergangs. Besuchen';
  }

  @override
  String mapTownWalkLabel(String town, String songs, int count) {
    return '$town Spaziergang mit $songs, $count Stationen.';
  }

  @override
  String get mapTapHint => 'Tippe auf ein Viertel, um es zu besuchen';

  @override
  String get mapWalkButton => 'Von Viertel zu Viertel spazieren';

  @override
  String get mapDrawHint =>
      'Zeichne von einem Viertel zum nächsten. Du kannst auch zu einem zurückgehen.';

  @override
  String get mapDrawScrollHint =>
      'Zeichne von einem Viertel zum nächsten. Scrolle mit zwei Fingern.';

  @override
  String get mapDrawChooseFromList => 'Aus einer Liste wählen';

  @override
  String get mapDrawTooFewStops => 'Geh durch mindestens zwei Viertel';

  @override
  String get mapWalkIntro =>
      'Tippe die Viertel in der Reihenfolge an, in der du sie besuchen willst. Du kannst später zu einem zurück.';

  @override
  String get mapWalkNoStops => 'Noch keine Stationen. Tippe unten auf ein Viertel.';

  @override
  String mapWalkStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stationen.',
      one: '1 Station. Füge zum Starten noch eine hinzu.',
      zero: 'Füge 2 oder mehr Stationen hinzu.',
    );
    return '$_temp0';
  }

  @override
  String mapWalkMostStops(int count) {
    return '$count Stationen. Mehr geht bei einem Spaziergang nicht.';
  }

  @override
  String get mapWalkStopsLabel => 'Stationen in Reihenfolge';

  @override
  String mapWalkRemoveStop(int number, String kind) {
    return 'Station $number entfernen, $kind';
  }

  @override
  String get mapWalkPlacesLabel => 'Viertel: antippen, um eine Station hinzuzufügen';

  @override
  String mapWalkAddStop(String kind, String songs) {
    return '$kind hinzufügen, $songs';
  }

  @override
  String mapWalkAddLastStop(String kind) {
    return '$kind hinzufügen (ist schon die letzte Station)';
  }

  @override
  String get mapWalkCancel => 'Abbrechen';

  @override
  String get mapWalkStart => 'Spaziergang starten';

  @override
  String mapWalkCardTitle(String songs, int count) {
    return '$songs auf deinem Spaziergang · $count Stationen';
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
  String get mapWalkClear => 'Spaziergang löschen';

  @override
  String get mapWalkSave => 'Als Playlist speichern';

  @override
  String mapWalkSaveSubtitle(String songs) {
    return 'Die $songs auf deinem Spaziergang kommen in derselben Reihenfolge hinein.';
  }

  @override
  String mapWalkName(String from, String to) {
    return 'Spaziergang von $from nach $to';
  }

  @override
  String mapWalkNameBack(String from) {
    return 'Spaziergang von $from und zurück';
  }

  @override
  String mapWalkNameNumbered(String name, int number) {
    return '$name $number';
  }

  @override
  String get mapWalkCleared => 'Spaziergang gelöscht';

  @override
  String mapNewsTitle(String names) {
    return 'Neu in deiner Stadt: $names';
  }

  @override
  String mapNewsTwo(String first, String second) {
    return '$first und $second';
  }

  @override
  String mapNewsThree(String first, String second, String third) {
    return '$first, $second und $third';
  }

  @override
  String mapNewsMore(String first, String second, int count) {
    return '$first, $second und $count weitere';
  }

  @override
  String mapNewsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Du hast genug Songs dieser Stile für eigene Viertel.',
      one: 'Du hast genug Songs dieses Stils für ein eigenes Viertel.',
    );
    return '$_temp0';
  }

  @override
  String get mapNewsOk => 'OK';

  @override
  String get mapShowAsList => 'Als Liste anzeigen';

  @override
  String get mapShowAsMap => 'Als Karte anzeigen';

  @override
  String mapSoFar(int onMap, int total) {
    final intl.NumberFormat onMapNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String onMapString = onMapNumberFormat.format(onMap);
    final intl.NumberFormat totalNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$onMapString von $totalString Songs sind bisher auf der Karte.';
  }

  @override
  String get mapOthersJoin => 'Die anderen kommen dazu, sobald sie analysiert sind.';

  @override
  String get mapAiOffTitle => 'Die Karte braucht die Songanalyse';

  @override
  String get mapAiOffText =>
      'Suzu ordnet jeden Song nach seinem Klang ein. Dafür braucht es „Songanalyse und Vorschläge“, das aus ist.';

  @override
  String get mapAiOffButton => 'Songanalyse aktivieren';

  @override
  String get mapNoSongsTitle => 'Noch keine Songs für die Karte';

  @override
  String get mapNoSongsText =>
      'Lange Mixe und nicht analysierbare Songs sind nicht auf der Karte. „Als Liste anzeigen“ erklärt warum.';

  @override
  String get mapEmptyTitle => 'Deine Karte beginnt, sobald Songs analysiert sind';

  @override
  String get mapEmptyText => 'Songs erscheinen auf der Karte, sobald sie fertig sind.';

  @override
  String mapEmptyTextWithStatus(String status) {
    return '$status. Songs erscheinen auf der Karte, sobald sie fertig sind.';
  }

  @override
  String mapPlaySong(String title, String artist) {
    return '$title von $artist abspielen';
  }

  @override
  String mapMoreSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'und $countString weitere';
  }

  @override
  String mapMoreSongsLabel(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Und $countString weitere: alle Songs als Liste zeigen';
  }

  @override
  String get mapBackToTown => 'Zurück zur ganzen Stadt';

  @override
  String get mapBackInTown => 'Wieder in der ganzen Stadt';

  @override
  String mapInsideLabel(String kind, String songs) {
    return '$kind: $songs, meistgespielte zuerst';
  }

  @override
  String get songFileMenu => 'Als Songdatei speichern…';

  @override
  String get songFileTitle => 'Als Songdatei speichern';

  @override
  String songFileSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get songFileEditedWord => 'Bearbeitet';

  @override
  String get songFileName => 'Dateiname';

  @override
  String get songFileNameEmpty => 'Gib einen Dateinamen ein.';

  @override
  String songFileNameSign(String sign) {
    return '„$sign“';
  }

  @override
  String songFileNameSignAnd(String signs, String sign) {
    return '$signs und $sign';
  }

  @override
  String songFileNameSigns(String signs) {
    return 'Entferne $signs. Dateinamen dürfen kein / \\ : * ? \" < > | enthalten.';
  }

  @override
  String songFileNameTooLong(int count) {
    return 'Dateinamen können bis zu $count Zeichen lang sein.';
  }

  @override
  String songFileNameTaken(String file, String folder) {
    return 'In „$folder“ gibt es schon eine Datei namens „$file“.';
  }

  @override
  String songFileUseName(String name) {
    return '„$name“ verwenden';
  }

  @override
  String get songFileInsideNote =>
      'So, wie du ihn jetzt hörst. Der Song selbst bleibt, wie er ist.';

  @override
  String songFileInsideChanged(String sound) {
    return '$sound, geändert';
  }

  @override
  String songFileInsideEffects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Effekte',
      one: '1 Effekt',
    );
    return '$_temp0';
  }

  @override
  String songFileInsideSpeed(String speed) {
    return 'Geschwindigkeit $speed';
  }

  @override
  String songFileInsidePitch(String pitch) {
    return 'Tonhöhe $pitch';
  }

  @override
  String get songFileEqualizer => 'Auch deinen Equalizer anwenden';

  @override
  String get songFileEqualizerNote =>
      'Schreibt deine Equalizer-Einstellungen fest in den Klang der neuen Songdatei. Dein Originalsong bleibt gleich.';

  @override
  String get songFileEqualizerOff => 'Dein Equalizer ist aus, es gibt also nichts hinzuzufügen.';

  @override
  String songFileFolderLabel(String folder) {
    return 'Ordner: $folder. Anderen Ordner wählen';
  }

  @override
  String get songFileFolderInLibrary => 'Erscheint mit deinen anderen Songs in deiner Bibliothek';

  @override
  String get songFileFolderOutside =>
      'Suzu sucht nicht in diesem Ordner, daher erscheint die Datei nicht in deiner Bibliothek';

  @override
  String songFileSize(String size) {
    return 'Etwa $size';
  }

  @override
  String songFileSizeNote(String kind, String free) {
    return '$kind · $free frei';
  }

  @override
  String songFileKind(String type, int kbps) {
    return '$type, $kbps kbps';
  }

  @override
  String songFileKindLossless(String type) {
    return '$type, verlustfrei';
  }

  @override
  String get songFileCancel => 'Abbrechen';

  @override
  String get songFileSave => 'Speichern';

  @override
  String get songFileSavingTitle => 'Songdatei wird gespeichert';

  @override
  String songFileSavingName(String file) {
    return '„$file“';
  }

  @override
  String songFilePercent(int percent) {
    return '$percent%';
  }

  @override
  String get songFileSavingNote =>
      'Du kannst das schließen oder Suzu verlassen. Es läuft weiter, und deine Benachrichtigungen zeigen den Stand.';

  @override
  String get songFileSavingNoteQuiet =>
      'Du kannst das schließen oder Suzu verlassen. Es läuft weiter.';

  @override
  String get songFileGoesOn =>
      'Das Speichern läuft weiter. Deine Benachrichtigungen zeigen den Stand.';

  @override
  String get songFileGoesOnQuiet => 'Das Speichern läuft weiter.';

  @override
  String songFileStopped(String file) {
    return 'Speichern von „$file“ abgebrochen. Nichts ist zurückgeblieben.';
  }

  @override
  String get songFileSavedTitle => 'Gespeichert';

  @override
  String songFileSavedName(String file) {
    return '„$file“ ist gespeichert';
  }

  @override
  String songFileSavedInLibrary(String folder, String size) {
    return 'In $folder · $size. Sie ist jetzt mit deinen anderen Songs in deiner Bibliothek.';
  }

  @override
  String songFileSavedOutside(String folder, String size) {
    return 'In $folder · $size. Suzu sucht nicht in diesem Ordner, daher ist sie nicht in deiner Bibliothek. Öffne sie mit der Dateien-App.';
  }

  @override
  String get songFileSavedEffectsNote =>
      'Deine Effekte sind noch an. „Abspielen“ schaltet sie aus, damit du die Datei hörst, wie sie gespeichert wurde.';

  @override
  String get songFileSavedEffectsEqualizerNote =>
      'Deine Effekte und der Equalizer sind noch an. „Abspielen“ schaltet sie aus, damit du die Datei hörst, wie sie gespeichert wurde.';

  @override
  String get songFileSavedEqualizerNote =>
      'Dein Equalizer ist noch an. „Abspielen“ schaltet ihn aus, damit du die Datei hörst, wie sie gespeichert wurde.';

  @override
  String get songFileDone => 'Fertig';

  @override
  String songFileSavedMessage(String file) {
    return '„$file“ gespeichert';
  }

  @override
  String songFileSavedOutsideMessage(String file, String folder) {
    return '„$file“ in „$folder“ gespeichert';
  }

  @override
  String get songFileEffectsOff =>
      'Effekte aus, damit du die Datei hörst, wie sie gespeichert wurde';

  @override
  String get songFilePlayEffectsEqualizerOff =>
      'Effekte und Equalizer aus, damit du die Datei hörst, wie sie gespeichert wurde';

  @override
  String get songFilePlayEqualizerOff =>
      'Equalizer aus, damit du die Datei hörst, wie sie gespeichert wurde';

  @override
  String get songFilePlaySpeedPitchNormal =>
      'Normale Geschwindigkeit und Tonhöhe, damit du die Datei hörst, wie sie gespeichert wurde';

  @override
  String get songFilePlaySpeedPitchEqualizerOff =>
      'Equalizer aus, normale Geschwindigkeit und Tonhöhe, damit du die Datei hörst, wie sie gespeichert wurde';

  @override
  String get songFileNoRoomTitle => 'Nicht genug Platz';

  @override
  String songFileNoRoom(String size, String free) {
    return 'Die Datei braucht etwa $size, und dein Handy hat $free frei. Schaffe Platz und versuch es erneut.';
  }

  @override
  String get songFileFailedTitle => 'Datei konnte nicht gespeichert werden';

  @override
  String songFileFailed(String file, String title) {
    return 'Beim Speichern von „$file“ ist etwas schiefgegangen. Nichts ist zurückgeblieben, und „$title“ ist wie zuvor.';
  }

  @override
  String songFileFailedMessage(String file) {
    return '„$file“ konnte nicht gespeichert werden';
  }

  @override
  String get songFileTryAgain => 'Erneut versuchen';

  @override
  String songFileMegabytes(String amount) {
    return '$amount MB';
  }

  @override
  String get songFileChooseFolder => 'Ordner wählen';

  @override
  String get songFileChooseFolderNote => 'Wähle auf diesem Handy vor dem Speichern einen Ordner.';

  @override
  String get songFileOtherSave =>
      'Ein anderer Song wird gerade gespeichert. Du kannst diesen speichern, wenn er fertig ist.';

  @override
  String songFileKindNotSupported(String type) {
    return '$type-Songs lassen sich nicht als neue Datei speichern.';
  }

  @override
  String get songFileSongNotSupported => 'Dieser Song lässt sich nicht als neue Datei speichern.';

  @override
  String get songFileNameHidden => 'Dateinamen dürfen nicht mit einem Punkt beginnen.';

  @override
  String get songFileNameTooManyBytes => 'Dieser Name ist für eine Datei zu lang. Kürze ihn.';

  @override
  String get songFileNoRoomLeft =>
      'Nicht genug freier Platz für die Datei. Schaffe Platz und versuch es erneut.';

  @override
  String songFileFolderGone(String folder) {
    return 'Suzu kann diesen Ordner nicht mehr nutzen, daher wurde nichts gespeichert. Tippe auf „Erneut versuchen“ und speichere dann in „$folder“ oder wähle einen anderen Ordner.';
  }

  @override
  String songFileSongUnreadable(String title) {
    return '„$title“ kann nicht gelesen werden. Prüfe, ob die Datei noch auf deinem Handy ist.';
  }

  @override
  String songFileInterrupted(String file) {
    return 'Die App wurde geschlossen, bevor „$file“ gespeichert war. Speichere sie erneut.';
  }

  @override
  String get songFileTooLarge =>
      'Die neue Datei wäre für diesen Speicher zu groß. Wähle einen Ordner auf einem anderen Speicher.';

  @override
  String get songFileTooLongForM4a => 'Dieser Song ist zu lang, um ihn als M4A zu speichern.';

  @override
  String songFileSavedFolderUnknown(String size) {
    return 'Sie ist $size groß. Du findest sie in dem Ordner, den du gewählt hast.';
  }

  @override
  String get songFileRowNote => 'Eine neue Datei mit diesem Klang. Der Song bleibt, wie er ist.';

  @override
  String get songFileRowNothingSet =>
      'Stell zuerst einen Effekt, eine Geschwindigkeit oder eine Tonhöhe ein.';

  @override
  String get songFileRowEffectsOff => 'Effekte sind aus. Schalte sie zuerst ein.';

  @override
  String songFileJobTitle(String file) {
    return '„$file“ wird gespeichert';
  }

  @override
  String songFileJobPercent(int percent) {
    return '$percent% · läuft weiter, wenn du das schließt';
  }

  @override
  String get songFileJobNote => 'Läuft weiter, wenn du das schließt';

  @override
  String get backupHoldsNotes => 'Notizen zu Songs';

  @override
  String backupNotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen',
      one: '1 Notiz',
      zero: 'Keine',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreWarningStrongWithNotes =>
      'Dies ersetzt deine aktuellen Playlists, Favoriten, Bewertungen, Notizen, Tag-Korrekturen, Einstellungen, eigenen Klänge in EQ & FX und eigenen Akkordfolgen.';

  @override
  String get backupResultsConfirmTitle => 'Ergebnisse von deinem Computer hinzufügen?';

  @override
  String get backupResultsPromiseTitle => 'Sonst ändert sich nichts';

  @override
  String get backupResultsPromiseBody =>
      'Suzu fügt sie zu Songs hinzu, die noch keine haben. Deine Playlists, Favoriten, Bewertungen, Notizen, Tag-Korrekturen, Einstellungen und Musikdateien bleiben, wie sie sind.';

  @override
  String get backupResultsAddAction => 'Hinzufügen';

  @override
  String get backupResultsAdding => 'Wird hinzugefügt…';

  @override
  String backupResultsAddedBothSnack(int analysisCount, int chordsCount) {
    String _temp0 = intl.Intl.pluralLogic(
      analysisCount,
      locale: localeName,
      other: '$analysisCount Songs',
      one: '1 Song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      chordsCount,
      locale: localeName,
      other: '$chordsCount Songs',
      one: '1 Song',
    );
    return 'Songanalyse zu $_temp0 und Akkorde zu $_temp1 hinzugefügt';
  }

  @override
  String backupResultsAddedAnalysisSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return 'Songanalyse zu $_temp0 hinzugefügt';
  }

  @override
  String backupResultsAddedChordsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return 'Akkorde zu $_temp0 hinzugefügt';
  }

  @override
  String get backupResultsNothingToAddSnack =>
      'Nichts hinzuzufügen. Kein Song auf diesem Handy braucht diese Ergebnisse.';

  @override
  String get memoriesTitle => 'Erinnerungen';

  @override
  String get memoriesMonths => 'Monate, neueste zuerst. Für ältere wischen';

  @override
  String get memoriesWeeks => 'Wochen, neueste zuerst. Für ältere wischen';

  @override
  String get memoriesThisWeek => 'Diese Woche';

  @override
  String get memoriesLastWeek => 'Letzte Woche';

  @override
  String memoriesDates(String first, String last) {
    return '$first – $last';
  }

  @override
  String memoriesHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours Stunden',
      one: '1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String memoriesMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String memoriesSoFar(String time) {
    return 'Bisher · $time';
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
      other: 'Am meisten gespielt · $count Mal',
      two: 'Am meisten gespielt · zweimal',
      one: 'Am meisten gespielt · einmal',
    );
    return '$_temp0';
  }

  @override
  String memoriesPlayedOnDay(int count, String day, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Am $day hast du $title $count Mal gespielt.',
      two: 'Am $day hast du $title zweimal gespielt.',
      one: 'Am $day hast du $title einmal gespielt.',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstHeard(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs zum ersten Mal gehört',
      one: '1 Song zum ersten Mal gehört',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Deine erste Woche mit Suzu: $count Songs zum ersten Mal gehört',
      one: 'Deine erste Woche mit Suzu: 1 Song zum ersten Mal gehört',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dein erster Monat mit Suzu: $count Songs zum ersten Mal gehört',
      one: 'Dein erster Monat mit Suzu: 1 Song zum ersten Mal gehört',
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
  String get memoriesSongsGone =>
      'Die Songs, die du damals gespielt hast, sind nicht mehr auf diesem Handy.';

  @override
  String get memoriesYearAgo => 'Heute vor einem Jahr';

  @override
  String memoriesYearAgoPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Du hast ihn an diesem Tag $count Mal gespielt.',
      two: 'Du hast ihn an diesem Tag zweimal gespielt.',
      one: 'Du hast ihn an diesem Tag einmal gespielt.',
    );
    return '$_temp0';
  }

  @override
  String get memoriesEmptyTitle => 'Hier beginnen deine Erinnerungen';

  @override
  String get memoriesEmptyText =>
      'Während du hörst, bewahrt Suzu jeden Monat für dich auf: den Song, den du am meisten gespielt hast, den, den du immer wieder gespielt hast, und Songs, die du zum ersten Mal gehört hast.';

  @override
  String get memoriesWeeksNote => 'Jeder Monat bekommt seine eigene Seite, sobald er vorbei ist.';

  @override
  String get songNoteAdd => 'Notiz hinzufügen';

  @override
  String get songNoteChange => 'Notiz ändern';

  @override
  String get songNoteField => 'Deine Notiz';

  @override
  String get songNoteHint => 'Wo du warst, mit wem…';

  @override
  String get songNoteHelp =>
      'Nur du siehst sie. Sie wird dezent angezeigt, wenn dieser Song wieder läuft.';

  @override
  String songNoteHelpWritten(String date) {
    return 'Geschrieben am $date. Beim Ändern bleibt dieses Datum.';
  }

  @override
  String songNoteCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get songNoteEmpty => 'Schreib erst ein paar Worte.';

  @override
  String get songNoteCancel => 'Abbrechen';

  @override
  String get songNoteSave => 'Speichern';

  @override
  String get songNoteDelete => 'Löschen';

  @override
  String get songNoteSaved => 'Notiz gespeichert';

  @override
  String get songNoteChanged => 'Notiz geändert';

  @override
  String get songNoteDeleted => 'Notiz gelöscht';

  @override
  String get songNoteAddHint => 'Ein paar Worte zu diesem Song. Nur du siehst sie.';

  @override
  String songNoteWithDate(String date) {
    return 'Deine Notiz · $date';
  }

  @override
  String songNoteQuoted(String words) {
    return '„$words“';
  }

  @override
  String get songNoteCardChange => 'Ändern';

  @override
  String get songNoteDeleteLabel => 'Notiz löschen';

  @override
  String get yourNotesTitle => 'Deine Notizen';

  @override
  String yourNotesPlay(String title, String words) {
    return '$title abspielen. Deine Notiz: $words';
  }

  @override
  String yourNotesChange(String title) {
    return 'Notiz zu $title ändern';
  }

  @override
  String get yourNotesAdd => 'Notiz zum laufenden Song hinzufügen';

  @override
  String get yourNotesHint => 'Ein paar Worte dazu, wo du warst oder mit wem. Nur du siehst sie.';

  @override
  String songNotePlaying(String words, String date) {
    return 'Deine Notiz: $words. Geschrieben am $date. Ändern';
  }

  @override
  String get deskTitle => 'Suzu auf deinem Tisch';

  @override
  String get deskClose => '„Suzu auf deinem Tisch“ schließen';

  @override
  String get deskNight => 'Nacht: dunkel und gedimmt';

  @override
  String get deskChooseScene => 'Szene wählen';

  @override
  String deskSceneOf(int n, int count) {
    return 'Szene $n von $count';
  }

  @override
  String get deskSwipeHint => 'Für eine andere Szene zur Seite wischen';

  @override
  String get deskScenes => 'Szenen';

  @override
  String get deskDimAtNight => 'Nachts dimmen';

  @override
  String deskDimAtNightHint(String from, String to) {
    return 'Von $from bis $to wird die Szene dunkel und gedimmt.';
  }

  @override
  String get deskStaysOnNote =>
      'Der Bildschirm bleibt an, solange dies offen ist. Am besten schließt du ein Ladegerät an.';

  @override
  String get deskSceneRecord => 'Plattenspieler';

  @override
  String get deskSceneCassette => 'Kassettendeck';

  @override
  String get deskSceneRadio => 'Altes Radio';

  @override
  String get deskSceneComputer => 'Computer, 1990er';

  @override
  String get deskSceneNeon => 'Neonnacht';

  @override
  String get deskSceneCalm => 'Ruhe';

  @override
  String get deskPlaying => 'Läuft';

  @override
  String get deskPaused => 'Pause';

  @override
  String get deskRadioOffOn => 'AUS · AN';

  @override
  String get deskRadioTune => 'SENDER';

  @override
  String get deskStartStop => 'Start · Stopp';

  @override
  String backupSizeGb(String gigabytes) {
    return '$gigabytes GB';
  }

  @override
  String get fullBackupSwitch => 'Deine Songs einschließen';

  @override
  String fullBackupSwitchSubtitle(String size) {
    return '„Jetzt sichern“ speichert auch jeden Song deiner Bibliothek, in seinen Ordnern. Etwa $size. Automatische Sicherungen enthalten nie Songs.';
  }

  @override
  String get fullBackupMusicCopied =>
      'Deine Songs und ihre Songtextdateien (.lrc) werden in die Sicherung kopiert. Die Dateien auf deinem Handy bleiben, wie sie sind. Beim Wiederherstellen kommen Songtextdateien nur in „Music“ und „Download“ zurück.';

  @override
  String get fullBackupRunningTitle => 'Deine Songs werden gesichert';

  @override
  String fullBackupRunningBody(int done, int total, int percent) {
    return '$done von $total Songs · $percent%. Du kannst die App schließen.';
  }

  @override
  String fullBackupSavedSnack(int count, String folder, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return 'Mit $_temp0 in $folder/$fileName gesichert';
  }

  @override
  String fullBackupLeftOutTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs fehlen',
      one: '1 Song fehlt',
    );
    return 'Sicherung gespeichert, aber $_temp0 darin';
  }

  @override
  String fullBackupLeftOutBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu konnte diese Songs nicht lesen. Lösche sie nicht von deinem Handy.',
      one: 'Suzu konnte diesen Song nicht lesen. Lösche ihn nicht von deinem Handy.',
    );
    return '$_temp0';
  }

  @override
  String get fullBackupNoRoomTitle => 'Nicht genug Platz';

  @override
  String fullBackupNoRoomBody(String needed, String folder, String free) {
    return 'Die Sicherung braucht $needed. In $folder sind $free frei. Nichts wurde gespeichert.';
  }

  @override
  String fullBackupNoRoomUnknownBody(String needed, String folder) {
    return 'Die Sicherung braucht $needed. In $folder ist weniger frei. Nichts wurde gespeichert.';
  }

  @override
  String get fullBackupCardLimitTitle => 'So große Dateien passen nicht auf diese SD-Karte';

  @override
  String fullBackupCardLimitBody(String needed) {
    return 'Ihr Format erlaubt Dateien bis 4 GB; diese Sicherung braucht $needed. Wähle einen Ordner auf deinem Handy.';
  }

  @override
  String get fullBackupFailedTitle => 'Die Sicherung mit deinen Songs ist fehlgeschlagen';

  @override
  String get fullBackupFailedBody => 'Deine früheren Sicherungen und deine Songs sind unversehrt.';

  @override
  String fullBackupFolderGoneBody(String folder) {
    return 'Suzu kann nicht in „$folder“ speichern. Vielleicht wurde der Ordner gelöscht oder die SD-Karte entnommen. Deine Songs sind unversehrt.';
  }

  @override
  String get fullBackupNoSongReadableBody =>
      'Suzu konnte keinen deiner Songs lesen, deshalb wurde nichts gespeichert. Falls sie auf einer SD-Karte sind, prüfe, ob sie in deinem Handy steckt.';

  @override
  String get fullBackupCutOffTitle => 'Die Sicherung mit deinen Songs wurde unterbrochen';

  @override
  String get fullBackupCutOffBody => 'Erstelle sie erneut.';

  @override
  String get fullBackupCutOffSnack =>
      'Die Sicherung mit deinen Songs wurde unterbrochen. Erstelle sie erneut.';

  @override
  String get fullBackupStoppedSnack => 'Sicherung gestoppt. Nichts wurde gespeichert.';

  @override
  String get fullBackupNoSongsSnack => 'Noch keine Songs zu sichern. Deine Bibliothek ist leer.';

  @override
  String get fullBackupShow => 'Anzeigen';

  @override
  String fullBackupRowTitle(String when) {
    return '$when · Mit Songs';
  }

  @override
  String songRestoreConfirmSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs',
      one: '1 Song',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmAdded(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count werden zu deinem Handy hinzugefügt ($size).',
      one: '1 wird zu deinem Handy hinzugefügt ($size).',
      zero: 'Kein Song wird zu deinem Handy hinzugefügt.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sind schon da.',
      one: '1 ist schon da.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmInTheWay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bei $count liegt eine andere Datei an ihrer Stelle. Diese Datei bleibt, und der Song wird weggelassen.',
      one:
          'Bei 1 liegt eine andere Datei an seiner Stelle. Diese Datei bleibt, und der Song wird weggelassen.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmToMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count kommen in den Ordner „Music“, weil Android Apps nicht in ihren alten Ordner schreiben lässt.',
      one:
          '1 kommt in den Ordner „Music“, weil Android Apps nicht in seinen alten Ordner schreiben lässt.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNotRestorable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count können nicht wiederhergestellt werden: Sie sind beschädigt oder keine Songs.',
      one: '1 kann nicht wiederhergestellt werden: Er ist beschädigt oder kein Song.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNeverInBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count weitere Songs fehlen in der Sicherung: Suzu konnte sie nicht lesen, als die Sicherung erstellt wurde.',
      one:
          '1 weiterer Song fehlt in der Sicherung: Suzu konnte ihn nicht lesen, als die Sicherung erstellt wurde.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreConfirmDamagedParts =>
      'Ein Teil dieser Sicherung ist beschädigt. Deshalb kommen die Songanalyse oder die Akkorde darin vielleicht nicht zurück.';

  @override
  String get songRestoreWarningRest =>
      'Keine deiner Musikdateien wird geändert oder gelöscht. Die App sichert zuerst den jetzigen Stand, damit du zurückkannst.';

  @override
  String get songRestoreOldAndroidBody =>
      'Bei dieser Android-Version kann Suzu keine Songs hinzufügen. Entpacke die Datei zuerst in deinen Ordner „Music“ und stelle sie dann hier wieder her.';

  @override
  String get songRestoreCloudTitle => 'Speichere diese Datei zuerst auf deinem Handy';

  @override
  String get songRestoreCloudBody =>
      'Suzu kann eine Sicherung mit Songs nicht direkt aus einer Cloud-App lesen.';

  @override
  String get songRestoreAccessTitle => 'Suzu braucht zuerst Zugriff auf deine Musik';

  @override
  String get songRestoreAccessBody =>
      'Dann kann Suzu sehen, welche Songs dieser Sicherung schon auf deinem Handy sind.';

  @override
  String get songRestoreNoRoomTitle => 'Nicht genug Platz für die Songs';

  @override
  String songRestoreNoRoomBody(String needed, String free) {
    return 'Sie brauchen $needed; auf deinem Handy sind $free frei.';
  }

  @override
  String songRestoreNoRoomUnknownBody(String needed) {
    return 'Sie brauchen $needed; auf deinem Handy ist weniger frei.';
  }

  @override
  String get songRestoreWithoutSongs => 'Ohne Songs wiederherstellen';

  @override
  String get songRestoreBusySnack =>
      'Eine Sicherung oder Wiederherstellung läuft noch. Versuch es erneut, wenn sie fertig ist.';

  @override
  String get songRestoreRunningTitle => 'Deine Songs werden zurückgeholt';

  @override
  String songRestoreRunningBody(int done, int total) {
    return '$done von $total';
  }

  @override
  String get songRestoreCheckingBody => 'Suzu prüft, welche Songs schon da sind.';

  @override
  String get songRestoreRunningNote =>
      'Du kannst das schließen oder die App verlassen. Suzu macht weiter.';

  @override
  String get songRestoreFinishingTitle => 'Playlists werden wiederhergestellt…';

  @override
  String get songRestoreFinishingNote => 'Das kann eine Minute dauern. Lass Suzu geöffnet.';

  @override
  String get songRestoreStoppedSnack =>
      'Wiederherstellung gestoppt. Die bisher hinzugefügten Songs bleiben auf deinem Handy.';

  @override
  String get songRestoreStoppedNothingSnack => 'Wiederherstellung gestoppt. Nichts wurde geändert.';

  @override
  String get songRestoreFileGoneTitle => 'Suzu kann die Sicherung nicht mehr lesen';

  @override
  String get songRestoreFileGoneBody =>
      'Vielleicht wurde sie verschoben oder gelöscht oder die SD-Karte entnommen.';

  @override
  String get songRestoreCutOffTitle => 'Die Wiederherstellung wurde unterbrochen';

  @override
  String get songRestoreCutOffBody =>
      'Android hat Suzu geschlossen, bevor alle Songs zurück waren.';

  @override
  String get songRestoreFailedTitle => 'Suzu konnte nicht alle Songs zurückholen';

  @override
  String get songRestoreFailedBody => 'Beim Kopieren der Songs ist etwas schiefgegangen.';

  @override
  String get songRestoreFilledUpBody => 'Dein Handy ist jetzt voll. Schaffe zuerst Platz.';

  @override
  String songRestoreAddedStay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Songs wurden hinzugefügt und bleiben auf deinem Handy.',
      one: '1 Song wurde hinzugefügt und bleibt auf deinem Handy.',
    );
    return '$_temp0';
  }

  @override
  String get songRestorePlaylistsSafeTitle => 'Deine Playlists wurden nicht geändert';

  @override
  String get songRestoreAgainBody =>
      'Stelle diese Sicherung erneut wieder her, um fortzufahren. Songs, die schon da sind, werden übersprungen.';

  @override
  String get songRestoreWaitTitle =>
      'Deine Songs sind wieder da. Auch die Playlists wiederherstellen?';

  @override
  String songRestoreWaitFrom(String when) {
    return 'Stand der Sicherung: $when';
  }

  @override
  String get songRestoreNotNow => 'Nicht jetzt';

  @override
  String get songRestoreNotNowNote =>
      'Auch nach „Nicht jetzt“ kannst du die Sicherung später noch einmal öffnen.';

  @override
  String songRestoreMissingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu findet $count der wiederhergestellten Songs noch nicht',
      one: 'Suzu findet 1 der wiederhergestellten Songs noch nicht',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreMissingBody => 'Deine Playlists wurden nicht geändert.';

  @override
  String get songRestoreMissingNote =>
      'Android braucht vielleicht etwas länger, um neue Songs aufzulisten. Falls du sie gelöscht hast, tippe auf „Trotzdem wiederherstellen“.';

  @override
  String get songRestoreAnyway => 'Trotzdem wiederherstellen';

  @override
  String get songRestoreNotFinishedTitle =>
      'Deine Songs sind wieder da. Deine Playlists wurden nicht geändert';

  @override
  String get songRestoreNoAccessReason =>
      'Suzu darf deine Musik nicht sehen. Erlaube den Zugriff auf Musik, um fortzufahren.';

  @override
  String get songRestoreScanReason => 'Suzu konnte die Musik auf deinem Handy nicht prüfen.';

  @override
  String get songRestoreUnreadableReason =>
      'Suzu konnte die aufbewahrten Playlists nicht lesen. Wenn ein neuer Versuch nicht hilft, öffne die Sicherung erneut. Songs, die schon da sind, werden übersprungen.';

  @override
  String get songRestoreNotSavedReason =>
      'Suzu konnte sie nicht speichern. Vielleicht ist dein Handy voll.';

  @override
  String get songRestoreStillThereNote =>
      'Die Playlists bleiben bereit. Suzu fragt erneut, wenn du „Aus Sicherung wiederherstellen“ öffnest.';

  @override
  String get songRestoreLater => 'Später';

  @override
  String songRestoreDoneFrom(String when) {
    return 'Stand: $when';
  }

  @override
  String get songRestoreSongsRow => 'Songs';

  @override
  String songRestoreSongsAdded(int count, int here) {
    return '$count hinzugefügt, $here schon da';
  }

  @override
  String get songRestoreFilesNotChanged => 'Keine deiner Musikdateien wurde geändert.';

  @override
  String get songRestoreLeftOutHeader => 'Weggelassen';

  @override
  String get songRestoreReasonDamaged => 'Er ist in der Sicherung beschädigt';

  @override
  String get songRestoreReasonNeverInBackup =>
      'Suzu konnte ihn nicht lesen, als die Sicherung erstellt wurde';

  @override
  String get songRestoreReasonNoSong => 'Das ist kein Song';

  @override
  String get songRestoreReasonNotSupported =>
      'Diese Version von Suzu kann ihn nicht wiederherstellen';

  @override
  String get songRestoreReasonInTheWay => 'Eine andere Datei liegt an seiner Stelle';

  @override
  String get songRestoreReasonWriteFailed => 'Android hat ihn nicht gespeichert';

  @override
  String get songRestoreReasonNotFound => 'Suzu konnte ihn auf deinem Handy nicht finden';

  @override
  String get songRestoreFoldersHeader => 'Eingeschaltete Ordner';

  @override
  String songRestoreFoldersBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'In diesen Ordnern liegen wiederhergestellte Songs, deshalb zeigt Suzu jetzt ihre Musik.',
      one:
          'In diesem Ordner liegen wiederhergestellte Songs, deshalb zeigt Suzu jetzt seine Musik.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreFolderWasOff =>
      'Du hattest diesen Ordner ausgeschaltet. Er ist wieder eingeschaltet.';

  @override
  String get songRestoreMovedHeader => 'Jetzt im Ordner „Music“';

  @override
  String songRestoreMovedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Android lässt Apps nicht in den alten Ordner dieser Songs schreiben.',
      one: 'Android lässt Apps nicht in den alten Ordner dieses Songs schreiben.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreHiddenNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Songs sind auf deinem Handy, aber nicht in deiner Bibliothek: Android zählt ihren Ordner nicht als Musik (zum Beispiel Ringtones).',
      one:
          '1 Song ist auf deinem Handy, aber nicht in deiner Bibliothek: Android zählt seinen Ordner nicht als Musik (zum Beispiel Ringtones).',
    );
    return '$_temp0';
  }

  @override
  String songRestoreFolderOffNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Songs liegen in Ordnern, die du ausgeschaltet hast, und sind deshalb nicht in deiner Bibliothek. Du kannst das unter Einstellungen › Musikordner ändern.',
      one:
          '1 Song liegt in einem Ordner, den du ausgeschaltet hast, und ist deshalb nicht in deiner Bibliothek. Du kannst das unter Einstellungen › Musikordner ändern.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreUndoneSnack =>
      'Alter Stand ist zurück. Die hinzugefügten Songs bleiben auf deinem Handy.';

  @override
  String chordProgressionKeyUnsure(String key) {
    return 'Dieselben Akkorde wiederholen sich, aber nicht alle passen zur Tonart des Songs, $key. Die Tonart kann falsch sein, dann stimmen auch die Zahlen nicht.';
  }

  @override
  String progressionsPageAlso(String numbers) {
    return 'Auch $numbers';
  }

  @override
  String get playbackKeepQueue => 'Warteschlange behalten';

  @override
  String get playbackKeepQueueSubtitle =>
      'Wenn du Suzu schließt oder dein Handy neu startest, sind Song und Warteschlange beim nächsten Mal wieder da, pausiert.';

  @override
  String get speedPitchPitchDown => 'Tonhöhe senken';

  @override
  String get speedPitchPitchUp => 'Tonhöhe erhöhen';

  @override
  String get chordProgressionOnlyThisSongs =>
      'Die eigene Schleife dieses Songs. Sie steht nicht in der Liste der Akkordfolgen.';

  @override
  String get progressionsPageAllGenres => 'Alle';

  @override
  String get progressionsPageGenres => 'Genres';
}
