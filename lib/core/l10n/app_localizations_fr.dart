// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Suzu';

  @override
  String get navHome => 'Accueil';

  @override
  String get navLibrary => 'Bibliothèque';

  @override
  String get navPlaylists => 'Playlists';

  @override
  String get navSearch => 'Recherche';

  @override
  String get topBarSettings => 'Paramètres';

  @override
  String get topBarMenuStats => 'Statistiques';

  @override
  String get topBarMore => 'Plus d’options';

  @override
  String get topBarRescanStarted => 'Vérification de vos dossiers de musique…';

  @override
  String get back => 'Retour';

  @override
  String get close => 'Fermer';

  @override
  String get moreOptions => 'Plus d’options';

  @override
  String get pageSettings => 'Paramètres';

  @override
  String get pageStats => 'Vos statistiques';

  @override
  String get unknownArtist => 'Artiste inconnu';

  @override
  String get unknownAlbum => 'Album inconnu';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
      zero: 'Aucun morceau',
    );
    return '$_temp0';
  }

  @override
  String mixMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount morceaux',
      one: '$songCount morceau',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount avec chant',
      one: '$singingCount avec chant',
      zero: 'sans chant',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get mixMoodCalm => 'Calme';

  @override
  String get mixMoodEnergetic => 'Énergique';

  @override
  String get mixOnHome => 'Sur l’accueil';

  @override
  String aiTagSure(String styles) {
    return 'Ressemble à : $styles';
  }

  @override
  String aiTagMaybe(String styles) {
    return 'Peut-être $styles';
  }

  @override
  String get aiTagUnsure => 'Style : incertain';

  @override
  String aiTagFixedByYou(String styles) {
    return 'Ressemble à : $styles. Corrigé par vous';
  }

  @override
  String songMoreFor(String title) {
    return 'Plus pour $title';
  }

  @override
  String get songNowPlaying => 'En cours de lecture';

  @override
  String get miniPlayerOpen => 'Ouvrir la lecture en cours';

  @override
  String get play => 'Lire';

  @override
  String get pause => 'Pause';

  @override
  String get next => 'Suivant';

  @override
  String get previous => 'Précédent';

  @override
  String get undoFailed => 'Impossible d’annuler.';

  @override
  String get undoTryAgain => 'Réessayer';

  @override
  String get saveFailed => 'Impossible d’enregistrer. Rien n’a été modifié.';

  @override
  String get soundSaveFailed =>
      'Impossible d’enregistrer. Suzu risque d’oublier cette modification à sa fermeture.';

  @override
  String get undo => 'Annuler';

  @override
  String get loading => 'Chargement';

  @override
  String get sheetDragHandle => 'Glisser vers le bas pour fermer';

  @override
  String get libraryTabSongs => 'Morceaux';

  @override
  String get libraryTabAlbums => 'Albums';

  @override
  String get libraryTabArtists => 'Artistes';

  @override
  String get libraryTabFolders => 'Dossiers';

  @override
  String get libraryTabStyles => 'Styles';

  @override
  String librarySongsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$shown sur $total morceaux',
      one: '$shown sur $total morceau',
    );
    return '$_temp0';
  }

  @override
  String librarySortButtonLabel(String choice) {
    return 'Tri : $choice. Modifier';
  }

  @override
  String librarySortChoice(String key, String direction) {
    return '$key · $direction';
  }

  @override
  String get librarySortSheetTitle => 'Trier les morceaux';

  @override
  String get librarySortTitle => 'Titre';

  @override
  String get librarySortTitleHint => 'Le nom du morceau';

  @override
  String get librarySortArtist => 'Artiste';

  @override
  String get librarySortArtistHint => 'Les morceaux sans artiste vont à la fin';

  @override
  String get librarySortAlbum => 'Album';

  @override
  String get librarySortAlbumHint => 'Les morceaux sans album vont à la fin';

  @override
  String get librarySortDateAdded => 'Date d’ajout';

  @override
  String get librarySortDateAddedHint => 'Quand le fichier est arrivé sur le téléphone';

  @override
  String get librarySortYear => 'Année de sortie';

  @override
  String librarySortYearHint(int withYear, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total morceaux avec',
      one: '$total morceau avec',
    );
    return '$withYear sur $_temp0 une année dans les tags. Les autres vont à la fin.';
  }

  @override
  String get librarySortLength => 'Durée';

  @override
  String get librarySortLengthHint => 'La longueur de chaque morceau';

  @override
  String get librarySortOrder => 'Ordre';

  @override
  String get librarySortAToZ => 'De A à Z';

  @override
  String get librarySortZToA => 'De Z à A';

  @override
  String get librarySortOldestFirst => 'Plus anciens d’abord';

  @override
  String get librarySortNewestFirst => 'Plus récents d’abord';

  @override
  String get librarySortShortestFirst => 'Plus courts d’abord';

  @override
  String get librarySortLongestFirst => 'Plus longs d’abord';

  @override
  String get libraryDone => 'Terminé';

  @override
  String get libraryNoYear => 'Sans année';

  @override
  String get libraryFilter => 'Filtrer';

  @override
  String libraryFilterOn(int count) {
    return 'Filtrer, filtres actifs : $count';
  }

  @override
  String libraryFilterRemove(String name) {
    return 'Retirer le filtre $name';
  }

  @override
  String get libraryFilterClearAll => 'Tout effacer';

  @override
  String get libraryFiltersCleared => 'Filtres effacés';

  @override
  String get libraryFilterEmptyTitle => 'Aucun morceau ne correspond à ces filtres';

  @override
  String get libraryFilterEmptyText => 'Retirez un filtre ci-dessus ou effacez-les tous.';

  @override
  String get libraryFilterClearFilters => 'Effacer les filtres';

  @override
  String get libraryFilterSheetTitle => 'Filtrer les morceaux';

  @override
  String get libraryFilterSheetSubtitle =>
      'Dans un groupe, un morceau peut correspondre à n’importe lequel de vos choix. Entre les groupes, il doit correspondre à tous.';

  @override
  String get libraryFilterAnalysingNote =>
      'Seuls les morceaux déjà analysés ont un style, une ambiance, un tempo et d’autres tags. Les autres suivront à la fin de l’analyse.';

  @override
  String get libraryFilterName => 'Nom';

  @override
  String get libraryFilterNameHint => 'Titre ou artiste';

  @override
  String get libraryFilterNameLabel => 'Le titre ou l’artiste contient';

  @override
  String libraryFilterNameChip(String name) {
    return '« $name »';
  }

  @override
  String get libraryFilterAnyTime => 'Peu importe';

  @override
  String get libraryFilterThisYear => 'Cette année';

  @override
  String get libraryFilterLastYear => 'L’an dernier';

  @override
  String libraryFilterYearAndOlder(String year) {
    return '$year et avant';
  }

  @override
  String get libraryFilterAddedThisYear => 'Ajoutés cette année';

  @override
  String get libraryFilterAddedLastYear => 'Ajoutés l’an dernier';

  @override
  String libraryFilterAddedYear(String year) {
    return 'Ajoutés en $year';
  }

  @override
  String libraryFilterAddedYearAndOlder(String year) {
    return 'Ajoutés en $year et avant';
  }

  @override
  String get libraryFilterRating => 'Note';

  @override
  String get libraryFilterRatingGroup => 'Note minimale';

  @override
  String get libraryFilterRatingAny => 'Toutes les notes';

  @override
  String libraryFilterStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars étoiles ou plus',
      one: '$stars étoile ou plus',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterFiveStars => '5 étoiles';

  @override
  String libraryFilterRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
      zero: 'aucun morceau',
    );
    return ' · $_temp0';
  }

  @override
  String get libraryFilterRatingNone =>
      'Aucun morceau noté ici pour l’instant. Donnez des étoiles dans les infos du morceau.';

  @override
  String get libraryFilterStyle => 'Style';

  @override
  String get libraryFilterFindStyle => 'Chercher un style';

  @override
  String libraryFilterStyleNote(int shown, int total) {
    return 'Les $shown plus grands styles sur $total. Saisissez pour trouver les autres.';
  }

  @override
  String get libraryFilterKeepTyping => 'Continuez à saisir pour en voir plus.';

  @override
  String libraryFilterNoStyle(String query) {
    return 'Aucun style n’a « $query » dans son nom.';
  }

  @override
  String get libraryFilterLanguage => 'Langue chantée';

  @override
  String get libraryFilterVoice => 'Voix';

  @override
  String get libraryFilterVocals => 'Chant';

  @override
  String get libraryFilterInstrumental => 'Instrumental';

  @override
  String moodName(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'Détendu',
      'happy': 'Joyeux',
      'sad': 'Triste',
      'aggressive': 'Agressif',
      'party': 'Festif',
      'other': 'Acoustique',
    });
    return '$_temp0';
  }

  @override
  String moodNameLower(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'détendu',
      'happy': 'joyeux',
      'sad': 'triste',
      'aggressive': 'agressif',
      'party': 'festif',
      'other': 'acoustique',
    });
    return '$_temp0';
  }

  @override
  String get libraryFilterMood => 'Ambiance';

  @override
  String get libraryFilterTempo => 'Tempo';

  @override
  String get libraryTempoAny => 'Tous les tempos';

  @override
  String libraryTempoUnder(int bpm) {
    return 'Moins de $bpm BPM';
  }

  @override
  String libraryTempoAndUp(int bpm) {
    return '$bpm BPM et plus';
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
  String get libraryTempoSlow => 'Lent';

  @override
  String get libraryTempoMedium => 'Moyen';

  @override
  String get libraryTempoFast => 'Rapide';

  @override
  String libraryTempoPresetUnder(int bpm) {
    return 'moins de $bpm';
  }

  @override
  String libraryTempoPresetRange(int low, int high) {
    return '$low–$high';
  }

  @override
  String libraryTempoPresetAndUp(int bpm) {
    return '$bpm et plus';
  }

  @override
  String libraryFilterShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Afficher les $count morceaux',
      one: 'Afficher $count morceau',
    );
    return '$_temp0';
  }

  @override
  String libraryFilterShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Afficher $count morceaux',
      one: 'Afficher $count morceau',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterNoMatch => 'Aucun morceau trouvé';

  @override
  String libraryFolderSummary(int folders, int songs) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders dossiers',
      one: '$folders dossier',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs morceaux',
      one: '$songs morceau',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get libraryMusicRoot => '(Racine)';

  @override
  String get libraryPlayNext => 'Lire ensuite';

  @override
  String get libraryAddToEndOfQueue => 'Ajouter en fin de file';

  @override
  String get libraryAddToPlaylist => 'Ajouter à une playlist…';

  @override
  String get libraryGoToAlbum => 'Voir l’album';

  @override
  String get libraryGoToArtist => 'Voir l’artiste';

  @override
  String get libraryLoadError => 'Impossible de charger vos morceaux.';

  @override
  String get libraryTryAgain => 'Réessayer';

  @override
  String get stylesAnalysingText =>
      'Les chiffres comptent les morceaux analysés. Ils augmentent au fil de l’analyse.';

  @override
  String stylesAnalysisPausedText(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: 'Morceaux traités : $done sur $total. Les chiffres comptent les morceaux analysés.',
      zero: 'Les chiffres comptent les morceaux analysés.',
    );
    return '$_temp0';
  }

  @override
  String get stylesAnalysisNotRunningText =>
      'L’analyse est à l’arrêt, les chiffres ne comptent que ces morceaux. Lancez-la dans Paramètres › Fonctions d’IA.';

  @override
  String stylesSongsSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux pour l’instant',
      one: '$count morceau pour l’instant',
    );
    return '$_temp0';
  }

  @override
  String get stylesPinned => 'Épinglés';

  @override
  String get stylesPickLabels => 'Choisir des étiquettes';

  @override
  String get stylesNothingPinned =>
      'Rien d’épinglé. Touchez Choisir des étiquettes pour choisir vos styles préférés.';

  @override
  String stylesLabelMeta(String group, String songs) {
    return '$group · $songs';
  }

  @override
  String get stylesLanguageSung => 'Langue chantée';

  @override
  String get stylesMoreStyles => 'Autres styles';

  @override
  String stylesStyleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count styles',
      one: '$count style',
    );
    return '$_temp0';
  }

  @override
  String stylesShowAll(int count) {
    return 'Afficher les $count styles, par groupe';
  }

  @override
  String get stylesShowFewer => 'Afficher moins';

  @override
  String get stylesLanguagesSung => 'Langues chantées';

  @override
  String stylesLanguageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count langues',
      one: '$count langue',
    );
    return '$_temp0';
  }

  @override
  String get stylesHiddenByYou => 'Masqués par vous';

  @override
  String get stylesShowAgain => 'Réafficher';

  @override
  String stylesShowsAgain(String label) {
    return '$label est de nouveau dans Styles';
  }

  @override
  String get stylesBeforeTitle => 'Les styles apparaissent après l’analyse';

  @override
  String stylesBeforeText(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '0 sur $total morceaux',
      one: '0 sur $total morceau',
    );
    return 'L’appli écoute chaque morceau une fois, sur votre téléphone, et le classe par style, comme J-pop ou Ambient. L’analyse n’a pas commencé : $_temp0 pour l’instant.';
  }

  @override
  String get stylesBeforeStartedText =>
      'L’appli écoute chaque morceau une fois, sur votre téléphone, et le classe par style, comme J-pop ou Ambient. Les premiers arrivent bientôt ici.';

  @override
  String get stylesBeforeCheck =>
      'Les morceaux, albums, artistes et dossiers fonctionnent normalement.';

  @override
  String get stylesMoveUp => 'Monter';

  @override
  String get stylesMoveDown => 'Descendre';

  @override
  String stylesDragHandle(String label) {
    return 'Déplacer $label';
  }

  @override
  String get stylesPickerSubtitle =>
      'Les étiquettes épinglées sont en tête de l’onglet Styles. Seules celles de vos morceaux figurent ici.';

  @override
  String get stylesPickerSearch => 'Un style ou une langue, ex. K-pop';

  @override
  String get stylesPickerFieldLabel => 'Chercher des styles et des langues';

  @override
  String get stylesPickerMostSongs => 'Le plus de morceaux';

  @override
  String stylesPickerLabelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count étiquettes',
      one: '$count étiquette',
    );
    return '$_temp0';
  }

  @override
  String get stylesPickerNoMatchTitle => 'Aucun morceau avec cette étiquette';

  @override
  String get stylesPickerNoMatchText => 'Seuls les styles et langues de vos morceaux figurent ici.';

  @override
  String get stylesPin => 'Épingler';

  @override
  String get stylesPinToStyles => 'Épingler dans Styles';

  @override
  String get stylesUnpinFromStyles => 'Désépingler de Styles';

  @override
  String get stylesHideLabel => 'Masquer cette étiquette';

  @override
  String stylesHidden(String label) {
    return '$label est masqué dans Styles';
  }

  @override
  String stylesTip(String label) {
    return 'Un morceau en trop ? Touchez ⋮ à côté, puis « Pas $label ».';
  }

  @override
  String stylesNotLabel(String label) {
    return 'Pas $label';
  }

  @override
  String stylesRemovedFrom(String label) {
    return 'Retiré de $label';
  }

  @override
  String get stylesRemovedByYou => 'Retirés par vous';

  @override
  String stylesYouSaidNot(String label) {
    return 'Vous avez dit : pas $label';
  }

  @override
  String get stylesPutBack => 'Remettre';

  @override
  String stylesPutBackIn(String label) {
    return 'Remettre dans $label';
  }

  @override
  String get stylesChangesStay =>
      'Vos modifications sont conservées. Une nouvelle analyse ne les annule jamais.';

  @override
  String get stylesNotStartedTitle => 'Analyse en cours…';

  @override
  String get stylesNotStartedText =>
      'Les morceaux s’affichent ici une fois que l’appli les a écoutés.';

  @override
  String get stylesEmptyText => 'Vous les avez tous retirés. Remettez-en ci-dessous.';

  @override
  String get stylesSortTitle => 'Trier les styles';

  @override
  String get stylesSortSubtitle => 'Pour Autres styles dans l’onglet Styles';

  @override
  String get stylesSortMost => 'Le plus de morceaux';

  @override
  String get stylesSortMostHint => 'Les plus grands styles d’abord';

  @override
  String get stylesSortFewest => 'Le moins de morceaux';

  @override
  String get stylesSortFewestHint => 'Les plus petits styles d’abord';

  @override
  String get stylesSortAToZ => 'De A à Z';

  @override
  String get stylesSortAToZHint => 'Par nom';

  @override
  String get stylesSortFamily => 'Par famille de styles';

  @override
  String get stylesSortFamilyHint => 'Regroupés, comme Pop ou Classique';

  @override
  String stylesSortButtonLabel(String order) {
    return 'Trier les styles : $order. Modifier';
  }

  @override
  String stylesShowAllPlain(int count) {
    return 'Afficher les $count styles';
  }

  @override
  String get stylesHoldToHide => 'Appui long sur une langue pour la masquer.';

  @override
  String stylesHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '« $label » masqué. Ses $count morceaux restent.',
      one: '« $label » masqué. Son $count morceau reste.',
      zero: '« $label » masqué.',
    );
    return '$_temp0';
  }

  @override
  String get stylesEmptyNow => 'Aucun morceau ici';

  @override
  String get stylesEmptyYet => 'Pas encore de morceaux ici';

  @override
  String get mixesAllTitle => 'Tous les mix sonores';

  @override
  String mixesInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vos $count morceaux, groupés',
      one: 'Votre $count morceau, classé',
    );
    return '$_temp0 sur votre téléphone selon leur son. Chaque morceau est dans un seul mix.';
  }

  @override
  String get mixesOnHomeNow => 'Sur l’accueil';

  @override
  String get mixesMore => 'Autres mix';

  @override
  String get mixesHiddenFromHome => 'Masqués de l’accueil';

  @override
  String get mixesShowOnHome => 'Remettre sur l’accueil';

  @override
  String mixesShowOnHomeLabel(String title) {
    return 'Remettre $title sur l’accueil';
  }

  @override
  String mixesShowsOnHomeAgain(String title) {
    return '« $title » peut revenir sur l’accueil';
  }

  @override
  String get mixesFootnote =>
      'L’accueil les change selon vos dernières écoutes et l’heure. Tard le soir, les mix calmes passent en premier.';

  @override
  String mixesNamesTitle(String names) {
    return '$names et plus';
  }

  @override
  String mixesFullTitle(String mood, String names) {
    return '$mood · $names et plus';
  }

  @override
  String mixesFullTitleAllNamed(String mood, String names) {
    return '$mood · $names';
  }

  @override
  String mixMoodWithStyle(String mood, String style) {
    return '$style · $mood';
  }

  @override
  String mixesGuessStyles(String styles) {
    return 'Ressemble à $styles';
  }

  @override
  String mixesGuessLanguage(String language) {
    return 'Surtout en $language';
  }

  @override
  String mixesGuessStylesAndLanguage(String styles, String language) {
    return 'Ressemble à $styles · surtout en $language';
  }

  @override
  String mixesPageMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount morceaux',
      one: '$songCount morceau',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount avec chant',
      one: '$singingCount avec chant',
      zero: 'sans chant',
    );
    return '$_temp0 · $_temp1 · choisis au son';
  }

  @override
  String get mixesSoundsLike => 'Ressemble à';

  @override
  String get mixesPlay => 'Lire';

  @override
  String get mixesPlayNext => 'Lire ensuite';

  @override
  String get mixesAddToEnd => 'Ajouter en fin de file';

  @override
  String get mixesAddedToEnd => 'Ajouté en fin de file';

  @override
  String get mixesSongIsPlaying => 'Ce morceau est en cours de lecture';

  @override
  String get mixesEmptyTitle => 'Pas encore de mix sonores';

  @override
  String get mixesEmptyMessage => 'Les mix sonores apparaissent une fois vos morceaux analysés.';

  @override
  String get mixesLoadError => 'Impossible de charger les mix sonores';

  @override
  String get mixesTryAgain => 'Réessayer';

  @override
  String get mixesOneTitle => 'Mix sonore';

  @override
  String get libraryScanFindingSongs => 'Recherche de morceaux…';

  @override
  String get libraryScanSavingChanges => 'Mise à jour de la bibliothèque…';

  @override
  String libraryScanSongsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux trouvés',
      one: '$count morceau trouvé',
      zero: 'Aucun morceau trouvé',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNewSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouveaux morceaux ajoutés',
      one: '$count nouveau morceau ajouté',
      zero: 'Aucun nouveau morceau trouvé',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNoChanges(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Aucun changement. $_temp0. Vérifié à $time.';
  }

  @override
  String libraryScanChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Bibliothèque à jour. $_temp0 maintenant.';
  }

  @override
  String get libraryScanFailed => 'Impossible de vérifier votre musique. Réessayez.';

  @override
  String get libraryScanAccessLostTitle => 'L’accès à la musique a été désactivé';

  @override
  String get libraryScanAccessLostMessage =>
      'Android l’a désactivé, souvent après une mise à jour. Sans cet accès, l’appli ne peut ni lire ni trouver de morceaux.';

  @override
  String get libraryScanTurnBackOn => 'Réactiver l’accès';

  @override
  String get libraryScanTryAgain => 'Réessayer';

  @override
  String get libraryScanRescan => 'Actualiser la bibliothèque';

  @override
  String get libraryScanRescanToApply => 'Actualiser avec ces dossiers';

  @override
  String libraryScanFolderRoot(String folder) {
    return 'Morceaux directement dans $folder';
  }

  @override
  String get libraryScanFolderSeparator => ' › ';

  @override
  String libraryScanFolderSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0';
  }

  @override
  String libraryScanFolderSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 · ignoré';
  }

  @override
  String libraryScanShowAllFolders(int count) {
    return 'Afficher les $count dossiers';
  }

  @override
  String libraryScanFoldersHeader(int count) {
    return 'Dossiers · $count';
  }

  @override
  String get libraryScanNoFoldersTitle => 'Aucune musique trouvée';

  @override
  String get libraryScanNoFoldersMessage =>
      'Il n’y a pas encore de morceaux sur ce téléphone. Copiez de la musique dans le dossier Music ou Download, puis réessayez.';

  @override
  String get libraryScanFoldersFailed => 'Impossible de lister vos dossiers.';

  @override
  String get libraryScanFoldersPageTitle => 'Dossiers de musique';

  @override
  String libraryScanSummaryLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'morceaux dans votre bibliothèque',
      one: 'morceau dans votre bibliothèque',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummaryAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Depuis les $count dossiers. Décochez un dossier pour exclure ses morceaux.',
      one: 'Depuis $count dossier.',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummarySkipped(int folderCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: '$folderCount dossiers',
      one: '$folderCount dossier',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount morceaux',
      one: '$songCount morceau',
    );
    String _temp2 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: 'Leurs morceaux sont exclus',
      one: 'Ses morceaux sont exclus',
    );
    return 'Ignorés : $_temp0 avec $_temp1. $_temp2 de l’appli, mais pas supprimés.';
  }

  @override
  String get libraryScanTickAll => 'Cocher tous les dossiers';

  @override
  String get libraryScanNoFolderTicked => 'Cochez au moins un dossier.';

  @override
  String libraryScanSongsAfterRescan(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 après actualisation avec ces dossiers.';
  }

  @override
  String get libraryScanLeaveTitle => 'Actualiser avec ces dossiers ?';

  @override
  String libraryScanLeaveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 après l’actualisation. Ignorer garde votre bibliothèque telle quelle.';
  }

  @override
  String get libraryScanLeaveRescan => 'Actualiser';

  @override
  String get libraryScanLeaveDiscard => 'Ignorer';

  @override
  String get musicPlacesHeader => 'Où chercher la musique';

  @override
  String musicPlacesInternalSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Stockage interne · $_temp0';
  }

  @override
  String get musicPlacesInternalNone => 'Stockage interne · aucun morceau trouvé';

  @override
  String get musicPlacesNoneYet => 'Aucun morceau trouvé pour l’instant';

  @override
  String musicPlacesStop(String name) {
    return 'Ne plus chercher dans $name';
  }

  @override
  String get musicPlacesAdd => 'Ajouter un dossier';

  @override
  String get musicPlacesAddHint => 'Par exemple un dossier sur carte SD';

  @override
  String musicPlacesAddBack(String name) {
    return 'Remettre $name';
  }

  @override
  String musicPlacesBackSnack(String name) {
    return 'Recherche à nouveau dans $name.';
  }

  @override
  String musicPlacesStoppedAnnounce(String name) {
    return 'Recherche arrêtée dans $name. Bouton Annuler disponible.';
  }

  @override
  String musicPlacesUndoLabel(String name) {
    return 'Annuler : chercher à nouveau dans $name';
  }

  @override
  String get musicPlacesDownloadOff =>
      'Download n’est plus dans la liste, et le sélecteur de dossiers d’Android ne peut pas le choisir. Remettez-le ici ou choisissez un autre dossier.';

  @override
  String get musicPlacesMusicOffLine =>
      'Music n’est plus dans la liste. Remettez-le ici ou choisissez un autre dossier.';

  @override
  String get musicPlacesBothOff =>
      'Music et Download ne sont plus dans la liste, et le sélecteur de dossiers d’Android ne peut pas choisir Download. Remettez-les ici ou choisissez un autre dossier.';

  @override
  String get musicPlacesChooseFolder => 'Choisir un dossier';

  @override
  String get musicPlacesMusicOff =>
      'L’appli ne cherche plus dans Music, ses morceaux sont donc exclus. Ils ne sont pas supprimés.';

  @override
  String get musicPlacesNoSongs =>
      'L’appli n’a trouvé aucun morceau là où elle cherche. Ajoutez le dossier où se trouve votre musique.';

  @override
  String musicPlacesAddedSnack(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux trouvés.',
      one: '$count morceau trouvé.',
      zero: 'Aucun nouveau morceau.',
    );
    return 'Recherche aussi dans $name. $_temp0';
  }

  @override
  String musicPlacesAddedSnackFirstStart(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux trouvés là.',
      one: '$count morceau trouvé là.',
      zero: 'Aucun morceau là.',
    );
    return 'Recherche aussi dans $name. $_temp0';
  }

  @override
  String musicPlacesStoppedSnack(String name) {
    return 'Recherche arrêtée dans $name';
  }

  @override
  String musicPlacesAlready(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'L’appli cherche déjà dans $name et y a trouvé $count morceaux.',
      one: 'L’appli cherche déjà dans $name et y a trouvé $count morceau.',
      zero: 'L’appli cherche déjà dans $name, mais n’y a trouvé aucun morceau.',
    );
    return '$_temp0';
  }

  @override
  String get musicPlacesNotSupported =>
      'Ce dossier ne peut pas être utilisé. Choisissez-en un sur le téléphone ou une carte SD.';

  @override
  String get musicPlacesPickAgain => 'Rechoisir';

  @override
  String get musicPlacesOtherHeader => 'Autres emplacements';

  @override
  String get musicPlacesOtherAdd => 'Ajouter un dossier';

  @override
  String onboardingStepOf(int step, int count) {
    return 'Étape $step sur $count';
  }

  @override
  String get onboardingWelcomeTitle => 'Votre musique, sur votre téléphone';

  @override
  String get onboardingGetStarted => 'Commencer';

  @override
  String get onboardingPermissionTitle => 'Autoriser l’accès à la musique';

  @override
  String get onboardingAllowAccess => 'Autoriser l’accès';

  @override
  String get onboardingDeniedTitle => 'L’accès à la musique est désactivé';

  @override
  String get onboardingOpenAppSettings => 'Ouvrir les paramètres de l’appli';

  @override
  String get onboardingTryAgain => 'Réessayer';

  @override
  String get onboardingFoldersTitle => 'Choisissez vos dossiers de musique';

  @override
  String get onboardingContinue => 'Continuer';

  @override
  String get onboardingAnalysisTitle => 'Analyse des morceaux';

  @override
  String get onboardingAnalysisQuestion => 'Quand la lancer ?';

  @override
  String get onboardingAnalysisStartNow => 'Lancer maintenant';

  @override
  String get onboardingAnalysisStartNowHint => 'S’exécute en arrière-plan. Plus rapide en charge.';

  @override
  String get onboardingAnalysisWhileCharging => 'Seulement en charge';

  @override
  String get onboardingAnalysisWhileChargingHint =>
      'Économise la batterie, mais prend plus de temps.';

  @override
  String get onboardingAnalysisNotNow => 'Pas maintenant';

  @override
  String get onboardingAnalysisNotNowHint =>
      'Vous pourrez la lancer plus tard dans Paramètres › Fonctions d’IA.';

  @override
  String get onboardingAnalysisNotificationsNote =>
      'Après Terminé, Android demande si l’appli peut vous envoyer des notifications : l’analyse y affiche sa progression.';

  @override
  String get onboardingDone => 'Terminé';

  @override
  String get settingsGroupLibrary => 'Bibliothèque';

  @override
  String get settingsMusicFolders => 'Dossiers de musique';

  @override
  String get settingsMusicFoldersSubtitle => 'Choisir les dossiers à parcourir';

  @override
  String get settingsRescan => 'Actualiser la bibliothèque';

  @override
  String get settingsRescanRunning => 'Vérification de votre musique…';

  @override
  String get settingsRescanAccessLost =>
      'L’accès à la musique est désactivé. Touchez pour le réactiver.';

  @override
  String get settingsRescanFailed =>
      'Impossible de vérifier votre musique. Touchez pour réessayer.';

  @override
  String get settingsDeleteWithoutAsking => 'Supprimer sans demander';

  @override
  String get settingsDeleteWithoutAskingOffSubtitle =>
      'Désactivé. Android demande confirmation avant chaque suppression et chaque annulation. Autorisez l’appli dans Gestion des contenus multimédias (Samsung : Gérer les médias).';

  @override
  String get settingsDeleteWithoutAskingSuzuAsksSubtitle =>
      'Désactivé. Suzu demande confirmation avant chaque suppression.';

  @override
  String get settingsDeleteWithoutAskingOnSubtitle =>
      'Les morceaux vont à la corbeille du téléphone sans fenêtre. Annuler les récupère.';

  @override
  String get settingsDeleteWithoutAskingOpenFailed =>
      'Impossible d’ouvrir les paramètres. Ouvrez Paramètres et cherchez Gestion des contenus multimédias ou Gérer les médias.';

  @override
  String get settingsDeleteWithoutAskingTurnedOn =>
      'Supprimer sans demander est activé. Les morceaux supprimés vont toujours à la corbeille du téléphone.';

  @override
  String get settingsGroupAi => 'Fonctions d’IA';

  @override
  String get settingsAiSwitch => 'Analyse des morceaux et suggestions';

  @override
  String get settingsAiOnSubtitle => 'Les tags, suggestions et mix sonores sont affichés.';

  @override
  String get settingsAiOffSubtitle =>
      'Désactivé. Les tags, suggestions et mix sonores sont masqués.';

  @override
  String get settingsAiOnPhone => 'L’analyse se fait sur votre téléphone. Rien n’est envoyé.';

  @override
  String get settingsAiOffSnack =>
      'Fonctions d’IA désactivées. Les tags, suggestions et mix sonores sont masqués.';

  @override
  String get settingsAiOnSnack => 'Fonctions d’IA activées';

  @override
  String get settingsGroupLook => 'Apparence';

  @override
  String get settingsTheme => 'Thème';

  @override
  String get settingsThemeLight => 'Clair';

  @override
  String get settingsThemeDark => 'Sombre';

  @override
  String get settingsThemeSystem => 'Comme le système';

  @override
  String get settingsThemeCandy => 'Bonbon';

  @override
  String get settingsThemeSky => 'Ciel';

  @override
  String get settingsThemeCloud => 'Nuage';

  @override
  String get settingsThemeFox => 'Renard';

  @override
  String get settingsColoursFollowSong => 'Couleurs selon le morceau';

  @override
  String get settingsColoursFollowSongNote =>
      'Le fond et les boutons prennent les couleurs de la pochette du morceau en cours.';

  @override
  String get settingsColoursFollowSongNotePastel =>
      'Les boutons et la lecture en cours prennent les couleurs de la pochette du morceau.';

  @override
  String get settingsColoursFollowSongNoteOff =>
      'Désactivé. Les couleurs restent les mêmes pour tous les morceaux.';

  @override
  String get allFeaturesTitle => 'Toutes les fonctions';

  @override
  String get allFeaturesRowSubtitle => 'Ce que Suzu sait faire';

  @override
  String allFeaturesIntro(int count) {
    return 'Ce que Suzu sait faire, en $count fonctions.';
  }

  @override
  String get featureGroupUnderstands => 'Suzu comprend votre musique';

  @override
  String get featureGroupSound => 'Son';

  @override
  String get featureGroupPlayAlong => 'Jouer en même temps';

  @override
  String get featureGroupLibrary => 'Votre bibliothèque';

  @override
  String get featureGroupPhone => 'Sur votre téléphone';

  @override
  String get featureSongAnalysisName => 'Analyse des morceaux';

  @override
  String get featureSongAnalysisLine =>
      'Une IA sur le téléphone tague le style, l’ambiance, le tempo, la tonalité et la langue.';

  @override
  String get featureSearchName => 'Recherche par ressenti';

  @override
  String get featureSearchLine => 'Cherchez par ambiance, style, langue, voix et instrument.';

  @override
  String get featureSmartPlaylistsName => 'Playlists intelligentes';

  @override
  String get featureSmartPlaylistsLine =>
      'Définissez des règles ; les morceaux adaptés s’ajoutent seuls.';

  @override
  String get featureSoundMixesName => 'Mix sonores';

  @override
  String get featureSoundMixesLine =>
      'L’accueil regroupe votre bibliothèque en mix de morceaux au son proche.';

  @override
  String get featureMusicMapName => 'Carte musicale';

  @override
  String get featureMusicMapLine =>
      'Votre musique en petite ville, avec un quartier par type de musique.';

  @override
  String get featureMoreLikeThisName => 'Dans le même style';

  @override
  String get featureMoreLikeThisLine =>
      'Des morceaux de votre bibliothèque proches de celui en cours.';

  @override
  String get featureShuffleSimilarityName => 'Aléatoire par ressemblance';

  @override
  String get featureShuffleSimilarityLine => 'Chaque morceau suivant ressemble au précédent.';

  @override
  String get featureEqualizerName => 'Égaliseur';

  @override
  String get featureEqualizerLine =>
      'Simple ou avancé, avec 8 850 corrections de casques incluses.';

  @override
  String get featureLoudnessName => 'Égalisation du volume';

  @override
  String get featureLoudnessLine => 'Tous les morceaux au même volume : Faible, Normal ou Fort.';

  @override
  String get featureEffectsName => 'EQ & FX';

  @override
  String get featureEffectsLine =>
      'Onze effets et des sons prêts à l’emploi. Enregistrez les vôtres.';

  @override
  String get featureSongFileLine =>
      'Un nouveau fichier avec vos effets, la vitesse et la hauteur. L’original reste intact.';

  @override
  String get featureSpeedPitchName => 'Vitesse et hauteur';

  @override
  String get featureSpeedPitchLine =>
      'De la moitié au double de la vitesse, et six demi-tons en plus ou en moins.';

  @override
  String get featureChordsName => 'Accords';

  @override
  String get featureChordsLine =>
      'Les accords pendant la lecture, pour guitare, piano, basse et ukulélé.';

  @override
  String get featureProgressionsName => 'Suites d’accords';

  @override
  String get featureProgressionsLine =>
      'Les accords qui se répètent, avec leur nom. Allez-y directement et voyez quels titres les partagent.';

  @override
  String get featureLyricsName => 'Paroles karaoké';

  @override
  String get featureLyricsLine => 'Les paroles suivent le morceau, ligne par ligne ou mot par mot.';

  @override
  String get featureTrimName => 'Découper le morceau';

  @override
  String get featureTrimLine => 'Coupez le silence ou le bruit au début ou à la fin d’un morceau.';

  @override
  String get featureEditTagsName => 'Modifier les tags';

  @override
  String get featureEditTagsLine =>
      'Titre, artiste, album, pochette, paroles et plus, avec annulation.';

  @override
  String get featureStatsName => 'Vos statistiques';

  @override
  String get featureStatsLine =>
      'Combien de temps, quand et qui vous avez écouté. Compté sur votre téléphone.';

  @override
  String get featureFavouritesName => 'Favoris et notes';

  @override
  String get featureFavouritesLine =>
      'Un cœur et 1 à 5 étoiles. Utilisables dans les règles de playlists.';

  @override
  String get featurePlaylistFilesName => 'Importer et exporter des playlists';

  @override
  String get featurePlaylistFilesLine =>
      'Import M3U et M3U8 ; export seul ou en zip avec les morceaux.';

  @override
  String get featureBackupName => 'Sauvegarde';

  @override
  String get featureBackupLine =>
      'Playlists, paramètres et analyse, dans un dossier de votre choix.';

  @override
  String get featureDeleteName => 'Suppression annulable';

  @override
  String get featureDeleteLine =>
      'Les morceaux supprimés vont d’abord à la corbeille du téléphone.';

  @override
  String get featureCarName => 'Android Auto';

  @override
  String get featureCarLine => 'Vos playlists, mix sonores, dossiers et artistes en voiture.';

  @override
  String get featureWidgetsName => 'Widgets';

  @override
  String get featureWidgetsLine =>
      'Deux widgets d’accueil : lecture et suivant, plus J’aime sur le grand.';

  @override
  String get featureSleepTimerName => 'Minuteur de sommeil';

  @override
  String get featureSleepTimerLine =>
      'Baisse le son après quelques minutes, ou s’arrête à la fin du morceau.';

  @override
  String get featureThemesName => 'Thèmes';

  @override
  String get featureThemesLine => 'Clair, Sombre, noir AMOLED et quatre thèmes pastel.';

  @override
  String get featureLanguagesName => 'Onze langues';

  @override
  String get featureLanguagesLine => 'Choisissez la langue de l’appli dans les paramètres.';

  @override
  String get featureTourLabel => 'Ce que Suzu sait faire';

  @override
  String get featureTourSkip => 'Passer';

  @override
  String get featureTourNext => 'Suivant';

  @override
  String get featureTourDone => 'OK, c’est parti';

  @override
  String get featureTourSeeAll => 'Voir toutes les fonctions';

  @override
  String featureTourDot(int number, int count, String title) {
    return '$number sur $count : $title';
  }

  @override
  String get featureTourAnalysisTitle => 'Suzu comprend vos morceaux';

  @override
  String get featureTourAnalysisText =>
      'Une IA sur le téléphone écoute chaque morceau une fois et tague style, ambiance, tempo, tonalité et langue chantée.';

  @override
  String get featureTourMapTitle => 'Votre musique en petite ville';

  @override
  String get featureTourMapText =>
      'Chaque quartier est l’un de vos styles. Visitez-en un, ou tracez une balade et Suzu joue des titres en chemin.';

  @override
  String get featureTourMapCaption => 'Les titres suivent l’ordre de votre balade';

  @override
  String get featureTourSmartTitle => 'Des playlists qui se mettent à jour seules';

  @override
  String get featureTourSmartText =>
      'Définissez des règles, comme une ambiance et un tempo. Les nouveaux morceaux adaptés s’ajoutent seuls.';

  @override
  String get featureTourEffectsTitle => 'Faites sonner chaque morceau à votre goût';

  @override
  String get featureTourEffectsText =>
      'EQ & FX a onze effets et des sons prêts à l’emploi. Enregistrez vos propres sons, ou le titre dans un nouveau fichier.';

  @override
  String get featureTourChordsTitle => 'Jouez avec les accords';

  @override
  String get featureTourChordsText =>
      'Voyez les accords pendant la lecture, pour guitare, piano, basse ou ukulélé. Suzu nomme la suite d’accords qui se répète, et un appui vous y emmène.';

  @override
  String get featureTourSimilarTitle => 'Dans le même style';

  @override
  String get featureTourSimilarText =>
      'Écoutez des morceaux proches de votre préféré, ou mélangez pour que chacun mène au suivant.';

  @override
  String featureTourSampleSong(String song) {
    String _temp0 = intl.Intl.selectLogic(song, {
      'a': 'Lanternes de papier',
      'b': 'Port tranquille',
      'c': 'Parapluie de fer',
      'd': 'Tram du matin',
      'e': 'Orbite calme',
      'other': 'Jardin de verre',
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
  String get featureTourSampleSound => 'Route de nuit';

  @override
  String featureTourRuleMood(String mood) {
    return 'Ambiance : $mood';
  }

  @override
  String featureTourRuleTempo(String tempo) {
    return 'Tempo sous $tempo';
  }

  @override
  String get featureTourJoinCaption => 'Les nouveaux morceaux adaptés s’ajoutent seuls';

  @override
  String featureTourInstruments(String guitar, String piano, String bass, String ukulele) {
    return '$guitar · $piano · $bass · $ukulele';
  }

  @override
  String featureTourMoreLike(String title) {
    return 'Proche de $title';
  }

  @override
  String get featureTourShuffleCaption =>
      'Aléatoire par ressemblance : chaque morceau ressemble au précédent';

  @override
  String get settingsGroupAbout => 'À propos';

  @override
  String get settingsAbout => 'À propos et crédits';

  @override
  String get settingsAboutSubtitle => 'Nouveautés, licences';

  @override
  String get settingsEssentiaCredit =>
      'Analyse musicale par Essentia (MTG, Universitat Pompeu Fabra), CC BY-NC-SA 4.0';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsOpenSourceTitle => 'Open source (GPL-3.0)';

  @override
  String get settingsCreditsHeader => 'Crédits';

  @override
  String get settingsCreditEssentiaModels => 'Modèles Essentia';

  @override
  String get settingsCreditEssentiaModelsText =>
      'Style, chant, ambiance, dansabilité, fête, acoustique, électronique et instruments. CC BY-NC-SA 4.0';

  @override
  String get settingsCreditEssentiaLibrary => 'Bibliothèque Essentia';

  @override
  String get settingsCreditEssentiaLibraryText => 'Tempo et tonalité. AGPL-3.0';

  @override
  String get settingsCreditWhisper => 'Whisper';

  @override
  String get settingsCreditWhisperText =>
      'La langue chantée, avec le modèle « base » d’OpenAI exécuté par whisper.cpp. MIT';

  @override
  String get settingsCreditChordMini => 'ChordMini';

  @override
  String get settingsCreditChordMiniText =>
      'Les accords, avec le modèle BTC de Jonggwon Park et autres. MIT';

  @override
  String get settingsCreditTsumugi => 'Tsumugi Chords';

  @override
  String get settingsCreditTsumugiText => 'Accords détaillés. CC BY-NC 4.0';

  @override
  String get settingsFontsHeader => 'Polices et icônes';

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
  String get settingsAllLicences => 'Toutes les licences open source';

  @override
  String get settingsOpenSourceRowSubtitle => 'Voir le code';

  @override
  String get aboutSourceSheetTitle => 'Libre et open source';

  @override
  String get aboutSourceSheetSubtitle => 'GNU General Public License 3.0 (GPL-3.0)';

  @override
  String get aboutSourceFactRead => 'Tout le monde peut lire le code';

  @override
  String get aboutSourceFactReadText =>
      'Chacun peut vérifier ce que l’appli fait de votre musique et de vos données.';

  @override
  String get aboutSourceFactShare => 'Tout le monde peut le modifier et le partager';

  @override
  String get aboutSourceFactShareText =>
      'Les versions modifiées doivent rester ouvertes, sous la même licence.';

  @override
  String get aboutSourceClose => 'Fermer';

  @override
  String get aboutSourceOpenCode => 'Ouvrir le code';

  @override
  String get aboutPrivacyPolicy => 'Politique de confidentialité';

  @override
  String get aboutPrivacyPolicySubtitle => 'Ce que Suzu lit, garde et envoie';

  @override
  String aboutSourceNotOpened(String address) {
    return 'Aucune appli n’a pu ouvrir $address';
  }

  @override
  String aboutWhatsNewHeader(String version) {
    return 'Nouveautés de la version $version';
  }

  @override
  String get aboutWhatsNewSeeAll => 'Voir toutes les nouveautés';

  @override
  String get aboutCreditAutoEq => 'AutoEq';

  @override
  String get aboutCreditAutoEqText =>
      'Correction de casques par Jaakko Pasanen, avec des mesures d’oratory1990 et de crinacle. MIT';

  @override
  String get settingsReanalyse => 'Réanalyser la bibliothèque';

  @override
  String get settingsReanalyseSubtitle => 'Réécouter tous les morceaux';

  @override
  String get settingsReanalyseTitle => 'Réanalyser votre bibliothèque ?';

  @override
  String settingsReanalyseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'L’appli réécoute les $count morceaux et propose de nouveau le style, la langue, l’ambiance, les instruments, le tempo et la tonalité.',
      one:
          'L’appli réécoute votre $count morceau et propose de nouveau le style, la langue, l’ambiance, les instruments, le tempo et la tonalité.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseFactTime => 'Cela prend du temps';

  @override
  String get settingsReanalyseFactTimeText =>
      'L’appli écoute chaque morceau : une grande bibliothèque prend plus de temps';

  @override
  String get settingsReanalyseFactBackground => 'En arrière-plan';

  @override
  String get settingsReanalyseFactBackgroundText => 'Vous pouvez continuer à écouter.';

  @override
  String get settingsReanalyseFactBackgroundCharging =>
      'Seulement quand le téléphone charge, comme vous l’avez choisi. Vous pouvez continuer à écouter.';

  @override
  String get settingsReanalyseFactFixes => 'Vos corrections sont conservées';

  @override
  String settingsReanalyseFactFixesText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count morceaux aux tags modifiés gardent votre réponse. Une nouvelle analyse n’écrase jamais une correction.',
      one:
          '$count morceau aux tags modifiés garde votre réponse. Une nouvelle analyse n’écrase jamais une correction.',
      zero: 'Les tags que vous modifiez ne sont jamais écrasés.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseCancel => 'Annuler';

  @override
  String get settingsReanalyseConfirm => 'Réanalyser';

  @override
  String get settingsReanalyseStarted => 'Réanalyse lancée. Elle tourne en arrière-plan.';

  @override
  String get settingsReanalyseStop => 'Annuler';

  @override
  String get settingsReanalyseStopped =>
      'Réanalyse arrêtée. Les morceaux non traités gardent leurs tags.';

  @override
  String get settingsThemeAmoled => 'Noir AMOLED';

  @override
  String get settingsThemeSheetSubtitle => 'Change les couleurs de toute l’appli.';

  @override
  String get settingsThemeDone => 'Terminé';

  @override
  String get settingsThemeSystemNoteNowDark =>
      'Clair ou sombre, comme votre téléphone. Maintenant : sombre.';

  @override
  String get settingsThemeSystemNoteNowLight =>
      'Clair ou sombre, comme votre téléphone. Maintenant : clair.';

  @override
  String get settingsThemeSystemNowDark => 'Comme le système · sombre';

  @override
  String get settingsThemeSystemNowLight => 'Comme le système · clair';

  @override
  String get settingsAppLanguage => 'Langue de l’appli';

  @override
  String settingsAppLanguagePhone(String language) {
    return 'Langue du téléphone ($language)';
  }

  @override
  String get appLanguageOwnName => 'Français';

  @override
  String get appLanguagePhoneTitle => 'Langue du téléphone';

  @override
  String appLanguagePhoneNote(String language) {
    return '$language, d’après les réglages du téléphone';
  }

  @override
  String get appLanguageSearchHint => 'Chercher une langue';

  @override
  String appLanguageNoMatch(String query) {
    return 'Aucune langue ne correspond à « $query »';
  }

  @override
  String get appLanguageNoMatchHint => 'Essayez son nom en anglais, comme German.';

  @override
  String get settingsCreditInstruments => 'Modèle d’instruments';

  @override
  String get settingsCreditInstrumentsText =>
      'Entraîné sur le jeu de données MTG-Jamendo par Pablo Alonso (MTG). CC BY-NC-SA 4.0';

  @override
  String get settingsLibrariesHeader => 'Bibliothèques';

  @override
  String get settingsLicenceMit => 'MIT License';

  @override
  String get settingsLicenceBsd3 => 'BSD 3-Clause License';

  @override
  String get settingsLicencePublicDomain => 'Domaine public';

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
    return 'Nouvelle playlist $number';
  }

  @override
  String get homeRecentlyPlayed => 'Écoutés récemment';

  @override
  String get homeRecentEmpty => 'Vos écoutes s’affichent ici.';

  @override
  String get homeFavourites => 'Favoris';

  @override
  String get homeFavouritesEmpty => 'Touchez le cœur d’un morceau pour le garder ici.';

  @override
  String get homeMostPlayed => 'Les plus écoutés du mois';

  @override
  String get homeMostPlayedEmpty =>
      'Vos morceaux les plus écoutés apparaîtront ici après quelques jours d’écoute.';

  @override
  String get homeMostPlayedNoHistory =>
      'Vos morceaux les plus écoutés apparaîtront ici dès que vous commencerez à écouter.';

  @override
  String homePlayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count écoutes',
      one: '$count écoute',
    );
    return '$_temp0';
  }

  @override
  String homePlaySong(String title) {
    return 'Lire $title';
  }

  @override
  String get homeMoreLikeTitle => 'Proche de vos écoutes';

  @override
  String homeMoreLikeSubtitle(String title) {
    return 'Sonne comme $title';
  }

  @override
  String homeMixTitle(String mood, String names) {
    return '$mood · $names et plus';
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
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 · choisis au son';
  }

  @override
  String get homeMixWhyLibrary => 'Choisis au son dans votre bibliothèque.';

  @override
  String homeMixWhyRecent(String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'ce matin',
      'afternoon': 'cet après-midi',
      'other': 'ce soir',
    });
    return 'Un son proche de vos dernières écoutes, pour $_temp0.';
  }

  @override
  String get homeMixWhyLateNight =>
      'Des mix plus calmes pour tard le soir, d’après vos dernières écoutes.';

  @override
  String homeSeeAllMixes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir les $count mix',
      one: 'Voir $count mix',
    );
    return '$_temp0';
  }

  @override
  String get homeHideRow => 'Masquer cette section';

  @override
  String homeMixHidden(String title) {
    return '« $title » masqué. Il ne reviendra pas sur l’accueil.';
  }

  @override
  String homeRowHidden(String title) {
    return '« $title » masqué';
  }

  @override
  String homeCollapseRow(String title) {
    return 'Réduire $title';
  }

  @override
  String homeExpandRow(String title) {
    return 'Développer $title';
  }

  @override
  String homeRowMoreFor(String title) {
    return 'Plus pour $title';
  }

  @override
  String get homeAccessLostTitle => 'L’accès à la musique a été désactivé';

  @override
  String get homeAccessLostMessage =>
      'Android l’a désactivé, souvent après une mise à jour. Sans cet accès, l’appli ne peut ni lire ni trouver de morceaux.';

  @override
  String get homeAccessTurnOn => 'Réactiver l’accès';

  @override
  String get homeNoMusicTitle => 'Aucune musique sur ce téléphone';

  @override
  String get homeNoMusicMessage =>
      'L’appli a cherché dans Music et Download. Mettez-y des morceaux ou choisissez le dossier de votre musique.';

  @override
  String get homeChooseFolder => 'Choisir le dossier de musique';

  @override
  String get homeScanAgain => 'Chercher à nouveau';

  @override
  String get homeLoadError => 'Impossible de charger l’accueil';

  @override
  String get homeTryAgain => 'Réessayer';

  @override
  String homeMixWhyRecentStyle(String style, String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'ce matin',
      'afternoon': 'cet après-midi',
      'other': 'ce soir',
    });
    return 'Un son proche de vos derniers morceaux $style, pour $_temp0.';
  }

  @override
  String homeMixWhyLateNightStyle(String style) {
    return 'Des mix plus calmes pour tard le soir, après vos morceaux $style.';
  }

  @override
  String get homeYourLibrary => 'Votre bibliothèque';

  @override
  String get homeTileShuffleAll => 'Tout en aléatoire';

  @override
  String get homeTileFavouritesHint => 'Vos cœurs';

  @override
  String get homeTileFolders => 'Dossiers';

  @override
  String homeTileFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dossiers',
      one: '$count dossier',
    );
    return '$_temp0';
  }

  @override
  String homeTileProgressionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dans vos morceaux',
      zero: 'Aucune pour l’instant',
    );
    return '$_temp0';
  }

  @override
  String get playlistsExportAll => 'Exporter toutes les playlists';

  @override
  String get playlistsNew => 'Nouvelle playlist';

  @override
  String get playlistsFavourites => 'Favoris';

  @override
  String get playlistsFavouritesHint => 'Morceaux aimés · touchez le cœur d’un morceau';

  @override
  String get playlistsNone =>
      'Pas encore de playlist. Touchez Nouvelle playlist pour en créer une.';

  @override
  String playlistsRowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
      zero: 'Aucun morceau pour l’instant',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsAndLength(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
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
    return 'Lire $name';
  }

  @override
  String playlistsPlaying(String name) {
    return 'Lecture de « $name »';
  }

  @override
  String playlistsNoSongsIn(String name) {
    return 'Aucun morceau dans « $name » pour l’instant';
  }

  @override
  String get playlistsOpenMenu => 'Ouvrir le menu';

  @override
  String get playlistsAddSongs => 'Ajouter des morceaux';

  @override
  String addSongsTitle(String name) {
    return 'Ajouter des morceaux à « $name »';
  }

  @override
  String addSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 dedans';
  }

  @override
  String get addSongsSearch => 'Chercher dans vos morceaux';

  @override
  String addSongsAlreadyIn(String artist) {
    return '$artist · Déjà ajouté';
  }

  @override
  String addSongsNone(String query) {
    return 'Aucun morceau ne correspond à « $query ».';
  }

  @override
  String addSongsMore(int shown, int count) {
    return '$shown morceaux sur $count affichés. Saisissez pour en trouver d’autres.';
  }

  @override
  String addSongsDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux ajoutés',
      one: '$count morceau ajouté',
    );
    return '$_temp0 à « $name »';
  }

  @override
  String get addSongsPick => 'Choisissez des morceaux';

  @override
  String addSongsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ajouter $count morceaux',
      one: 'Ajouter $count morceau',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux ici',
      one: '$count morceau ici',
    );
    return '$_temp0';
  }

  @override
  String playlistsCountAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 · Déjà ajouté';
  }

  @override
  String get playlistsRename => 'Renommer';

  @override
  String get playlistsReorder => 'Réorganiser';

  @override
  String get playlistsSelectSongs => 'Sélectionner des morceaux';

  @override
  String get playlistsShuffleOptions => 'Options de l’aléatoire';

  @override
  String get playlistsSortMyOrder => 'Mon ordre';

  @override
  String get playlistsSortMyOrderHint =>
      'Maintenez un morceau et faites-le glisser pour changer cet ordre';

  @override
  String playlistsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total morceaux',
      one: '$total morceau',
    );
    return '$shown sur $_temp0';
  }

  @override
  String smartShownOfSoFar(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total morceaux',
      one: '$total morceau',
    );
    return '$shown sur $_temp0 pour l’instant';
  }

  @override
  String playlistsCountAndLength(String count, String length) {
    return '$count · $length';
  }

  @override
  String get smartNote => 'Créée à partir de vos règles. Elle se met à jour seule.';

  @override
  String get smartNoteAiTags =>
      'Créée à partir de vos règles. Utilise les tags IA, avec vos corrections, et se met à jour quand les tags changent.';

  @override
  String get playlistsExport => 'Exporter';

  @override
  String get playlistsDelete => 'Supprimer';

  @override
  String playlistsCreated(String name) {
    return '« $name » créée';
  }

  @override
  String get playlistsOpen => 'Ouvrir';

  @override
  String playlistsDeleted(String name) {
    return 'Playlist « $name » supprimée';
  }

  @override
  String playlistsRenamed(String name) {
    return 'Renommée « $name »';
  }

  @override
  String playlistsUndoNameTaken(String name) {
    return 'Impossible d’annuler. Une autre playlist s’appelle maintenant « $name ».';
  }

  @override
  String playlistsRemoved(String title) {
    return '« $title » retiré';
  }

  @override
  String get playlistsDone => 'Terminé';

  @override
  String get playlistsOrderSaved => 'Nouvel ordre enregistré';

  @override
  String playlistsSortedBy(String sort) {
    return 'Les morceaux sont triés par $sort';
  }

  @override
  String get playlistsFilterIsOn => 'Un filtre est actif';

  @override
  String get playlistsUseMyOrder => 'Utiliser mon ordre';

  @override
  String playlistsDragMode(String songs, String name) {
    return 'Mode déplacement. $songs dans $name. Terminé est en haut à droite.';
  }

  @override
  String playlistsSongAt(String title, int place, int total) {
    return '$title, position $place sur $total';
  }

  @override
  String playlistsSongPlace(int place, int total) {
    return 'Position $place sur $total';
  }

  @override
  String get playlistsMoveSongs => 'Déplacer les morceaux';

  @override
  String get playlistsOrderUp => 'Monter';

  @override
  String get playlistsOrderDown => 'Descendre';

  @override
  String get playlistsRemoveFromPlaylist => 'Retirer de la playlist';

  @override
  String get playlistsEmptyTitle => 'Aucun morceau pour l’instant';

  @override
  String get playlistsEmptyText => 'Utilisez ⋮ › Ajouter à une playlist sur un morceau.';

  @override
  String get playlistsGoToSongs => 'Voir vos morceaux';

  @override
  String get playlistsFavouritesEmptyTitle => 'Pas encore de favoris';

  @override
  String get playlistsFavouritesEmptyText => 'Touchez le cœur d’un morceau pour le garder ici.';

  @override
  String get playlistsLoadFailed => 'Impossible de charger vos playlists';

  @override
  String get playlistsTryAgain => 'Réessayer';

  @override
  String get playlistsNameNewTitle => 'Nouvelle playlist';

  @override
  String get playlistsNameRenameTitle => 'Renommer la playlist';

  @override
  String get playlistsNameNewSubtitle =>
      'Elle est vide au départ. Ajoutez des morceaux avec ⋮ › Ajouter à une playlist.';

  @override
  String playlistsNameWithSongSubtitle(String title) {
    return '« $title » y sera ajouté en premier.';
  }

  @override
  String get playlistsNameField => 'Nom';

  @override
  String get playlistsNameEmpty => 'Saisissez d’abord un nom.';

  @override
  String playlistsNameTaken(String name) {
    return 'Vous avez déjà une playlist nommée « $name ».';
  }

  @override
  String get playlistsCancel => 'Annuler';

  @override
  String get playlistsCreate => 'Créer';

  @override
  String get playlistsAddTitle => 'Ajouter à une playlist';

  @override
  String get playlistsAddNewHint => 'Nommez-la, puis ce morceau y sera ajouté';

  @override
  String playlistsRemovedSongsFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux retirés',
      one: '$count morceau retiré',
    );
    return '$_temp0 de « $name »';
  }

  @override
  String get smartSectionTitle => 'Playlists intelligentes';

  @override
  String get smartSectionSubtitle => 'Créées à partir de vos règles.';

  @override
  String get smartNew => 'Nouvelle playlist intelligente';

  @override
  String get smartNewHint => 'Choisissez des règles, comme Langue est japonais';

  @override
  String get smartNewHintAiOff => 'Choisissez des règles, comme Note est 4 étoiles ou plus';

  @override
  String get smartNeedsAi => 'Nécessite les fonctions d’IA, désactivées dans les paramètres.';

  @override
  String get smartNeedsAiTitle => 'Cette playlist nécessite les fonctions d’IA';

  @override
  String smartNewNumbered(int number) {
    return 'Nouvelle playlist intelligente $number';
  }

  @override
  String smartCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
      zero: 'Aucun morceau ne correspond',
    );
    return '$_temp0';
  }

  @override
  String smartCardCountSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux pour l’instant',
      one: '$count morceau pour l’instant',
      zero: 'Aucun morceau pour l’instant',
    );
    return '$_temp0';
  }

  @override
  String get smartRulesJoin => ' · ';

  @override
  String get smartValuesAnd => ' et ';

  @override
  String get smartValuesOr => ' ou ';

  @override
  String smartFieldName(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Style',
      'mood': 'Ambiance',
      'energy': 'Énergie',
      'instrument': 'Instrument',
      'bpm': 'Tempo (BPM)',
      'key': 'Tonalité',
      'vocals': 'Chant',
      'language': 'Langue',
      'artist': 'Artiste',
      'album': 'Album',
      'folder': 'Dossier',
      'progression': 'Suite d’accords',
      'year': 'Année de sortie',
      'length': 'Durée',
      'plays': 'Nombre d’écoutes',
      'liked': 'Favori',
      'other': 'Note',
    });
    return '$_temp0';
  }

  @override
  String smartFieldWord(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Style',
      'mood': 'Ambiance',
      'energy': 'Énergie',
      'instrument': 'Instrument',
      'bpm': 'BPM',
      'key': 'Tonalité',
      'vocals': 'Chant',
      'language': 'Langue',
      'artist': 'Artiste',
      'album': 'Album',
      'folder': 'Dossier',
      'progression': 'Suite d’accords',
      'year': 'Année',
      'length': 'Durée',
      'plays': 'Écouté',
      'liked': 'Favori',
      'other': 'Note',
    });
    return '$_temp0';
  }

  @override
  String smartOpWord(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'is': 'est',
      'isNot': 'n’est pas',
      'has': 'contient',
      'hasNo': 'ne contient pas',
      'isIn': 'est dans',
      'isNotIn': 'n’est pas dans',
      'below': 'sous',
      'orMore': 'ou plus',
      'between': 'entre',
      'before': 'avant',
      'from': 'à partir de',
      'moreThan': 'plus de',
      'longerThan': 'Plus long que',
      'shorterThan': 'Plus court que',
      'other': 'moins de',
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
      'style': 'Comme K-pop ou Baroque',
      'mood': 'Détendu, joyeux, triste, agressif, festif, acoustique',
      'energy': 'Calme, stable ou énergique',
      'instrument': 'Piano, synthé, batterie, guitare, violon',
      'bpm': 'Comme moins de 100, ou 120 et plus',
      'key': 'Comme Do majeur',
      'vocals': 'Avec chant ou instrumental',
      'language': 'La langue chantée, comme le japonais',
      'artist': 'Un ou plusieurs artistes',
      'album': 'Un ou plusieurs albums',
      'folder': 'Où sont les fichiers',
      'progression': 'Comme 1-5-6-4 · suite Axis',
      'year': 'Comme depuis 2015',
      'length': 'Comme moins de 5:00',
      'plays': 'Comme plus de 10 fois',
      'liked': 'Aimé ou non',
      'other': 'Comme 4 étoiles ou plus',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValue(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'Calme',
      'steady': 'Stable',
      'other': 'Énergique',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValueLower(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'calme',
      'steady': 'stable',
      'other': 'énergique',
    });
    return '$_temp0';
  }

  @override
  String get smartVocalsYes => 'Oui, avec chant';

  @override
  String get smartVocalsNo => 'Non, instrumental';

  @override
  String get smartLikedYes => 'Aimé';

  @override
  String get smartLikedNo => 'Pas aimé';

  @override
  String get smartYes => 'oui';

  @override
  String get smartNo => 'non';

  @override
  String smartRatingValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 étoiles',
      'fourOrMore': '4 étoiles ou plus',
      'threeOrMore': '3 étoiles ou plus',
      'twoOrMore': '2 étoiles ou plus',
      'rated': 'Noté',
      'other': 'Non noté',
    });
    return '$_temp0';
  }

  @override
  String smartRatingRuleValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 étoiles',
      'fourOrMore': '4 étoiles ou plus',
      'threeOrMore': '3 étoiles ou plus',
      'twoOrMore': '2 étoiles ou plus',
      'rated': 'quelconque',
      'other': 'aucune',
    });
    return '$_temp0';
  }

  @override
  String get smartTopFolder => 'Music (dossier principal)';

  @override
  String smartTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fois',
      one: '$count fois',
    );
    return '$_temp0';
  }

  @override
  String smartBetweenValue(int from, int to) {
    return '$from et $to';
  }

  @override
  String smartOrMoreValue(int number) {
    return '$number ou plus';
  }

  @override
  String smartLengthRange(String from, String to) {
    return '$from à $to';
  }

  @override
  String get smartLengthAny => 'Toute durée';

  @override
  String smartLengthAndMore(String time) {
    return '$time+';
  }

  @override
  String get smartLengthNoShortest => 'Aucune durée minimale';

  @override
  String get smartLengthNoLongest => 'Aucune durée maximale';

  @override
  String smartSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours heures',
      one: '$hours heure',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '$minutes minute',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds secondes',
      one: '$seconds seconde',
    );
    return '$_temp0';
  }

  @override
  String get smartEditRules => 'Modifier les règles';

  @override
  String get smartRename => 'Renommer';

  @override
  String get smartDelete => 'Supprimer';

  @override
  String get smartEmptyTitle => 'Aucun morceau ne correspond pour l’instant';

  @override
  String get smartEmptyText => 'Changez les règles pour accepter plus de morceaux.';

  @override
  String get smartAnalysisRunning =>
      'L’analyse est en cours, d’autres morceaux pourront correspondre.';

  @override
  String get smartBuilderEditTitle => 'Modifier les règles';

  @override
  String get smartAiOffNote =>
      'Les fonctions d’IA sont désactivées : les règles sur le style, l’ambiance, les instruments, le tempo, la tonalité, le chant et la langue ne peuvent pas être ajoutées ni modifiées.';

  @override
  String get smartRulesHeading => 'Morceaux qui respectent toutes les règles';

  @override
  String get smartAiTag => 'Tag IA';

  @override
  String get smartRuleOff => 'Non modifiable sans les fonctions d’IA';

  @override
  String smartChangeRule(String rule) {
    return 'Modifier la règle : $rule';
  }

  @override
  String smartRemoveRule(String rule) {
    return 'Retirer la règle : $rule';
  }

  @override
  String smartRuleRemoved(String rule) {
    return '« $rule » retirée';
  }

  @override
  String smartNoRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aucune règle : les $count morceaux correspondent. Ajoutez-en une pour affiner.',
      one: 'Aucune règle : $count morceau correspond. Ajoutez-en une pour affiner.',
      zero: 'Aucune règle. Ajoutez-en une pour choisir les morceaux.',
    );
    return '$_temp0';
  }

  @override
  String get smartAddRule => 'Ajouter une règle';

  @override
  String get smartNone => '0';

  @override
  String smartPreviewMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'morceaux correspondent',
      one: 'morceau correspond',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'morceaux correspondent pour l’instant',
      one: 'morceau correspond pour l’instant',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '…et $count autres morceaux',
      one: '…et $count autre morceau',
    );
    return '$_temp0';
  }

  @override
  String get smartNoMatchTitle => 'Aucun morceau ne correspond';

  @override
  String get smartNoMatchText =>
      'Retirez une règle, ou choisissez plus de valeurs dans l’une d’elles.';

  @override
  String get smartNoMusicTitle => 'Il n’y a pas encore de musique dans votre bibliothèque';

  @override
  String get smartNoMusicText =>
      'Les morceaux correspondant à vos règles apparaîtront ici dès que l’appli trouvera de la musique.';

  @override
  String get smartNoMatchTextSoFar =>
      'L’analyse est en cours, d’autres morceaux pourront correspondre. Retirez une règle, ou choisissez plus de valeurs dans l’une d’elles.';

  @override
  String get smartSave => 'Enregistrer';

  @override
  String get smartSaveChanges => 'Enregistrer les modifications';

  @override
  String get smartNeedRule => 'Ajoutez d’abord au moins une règle';

  @override
  String smartSavedNew(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '« $name » enregistrée · $_temp0';
  }

  @override
  String smartSaved(String name) {
    return '« $name » enregistrée';
  }

  @override
  String get smartOpen => 'Ouvrir';

  @override
  String get smartAddRuleSubtitle => 'Les morceaux doivent respecter toutes les règles.';

  @override
  String get smartGroupAi => 'Tags IA';

  @override
  String get smartGroupChords => 'D’après les accords';

  @override
  String get smartGroupFiles => 'Vos fichiers et écoutes';

  @override
  String get smartAiOffGroupNote =>
      'Les fonctions d’IA sont désactivées. Activez-les dans les paramètres pour utiliser ces règles.';

  @override
  String get smartFieldInUse => 'Utilisé · toucher pour changer';

  @override
  String get smartFieldOffAi => 'Désactivé sans les fonctions d’IA';

  @override
  String get smartFromFiles => 'D’après vos fichiers.';

  @override
  String smartHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'mood': 'Un morceau peut avoir plusieurs ambiances, comme joyeux et festif.',
      'energy': 'D’après la dansabilité et l’ambiance, de Calme à Énergique.',
      'language': 'La langue chantée. Affichée seulement si l’IA en est sûre.',
      'folder': 'Les morceaux des sous-dossiers comptent aussi.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String smartHintBpm(int mediumFrom, int fastFrom) {
    return 'Battements par minute. Lent sous $mediumFrom, rapide à partir de $fastFrom.';
  }

  @override
  String smartYearHint(int withYear, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux avec une année dans les tags. Les autres ne correspondent jamais.',
      one: '$count morceau avec une année dans les tags. Les autres ne correspondent jamais.',
    );
    return '$withYear sur $_temp0';
  }

  @override
  String get smartNoPlays => 'Pas encore d’historique. Il commence à votre première écoute.';

  @override
  String smartSearchValues(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Chercher des styles',
      'key': 'Chercher des tonalités',
      'language': 'Chercher des langues',
      'artist': 'Chercher des artistes',
      'album': 'Chercher des albums',
      'other': 'Chercher des dossiers',
    });
    return '$_temp0';
  }

  @override
  String smartMoreValues(int count) {
    return '$count de plus. Saisissez pour les trouver.';
  }

  @override
  String smartNoValues(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'ai': 'Rien de détecté dans vos morceaux pour l’instant.',
      'other': 'Rien dans vos morceaux pour l’instant.',
    });
    return '$_temp0';
  }

  @override
  String smartNothingCalled(String query) {
    return 'Rien ne s’appelle « $query ».';
  }

  @override
  String smartValueSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0';
  }

  @override
  String smartValueGroupSongs(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$group · $_temp0';
  }

  @override
  String smartNumberLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'bpm': 'BPM', 'plays': 'Fois', 'other': 'Année'});
    return '$_temp0';
  }

  @override
  String get smartFrom => 'De';

  @override
  String get smartTo => 'À';

  @override
  String get smartAnd => 'et';

  @override
  String smartLiveMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'morceaux correspondent à cette règle',
      one: 'morceau correspond à cette règle',
    );
    return '$_temp0';
  }

  @override
  String smartLiveMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'morceaux correspondent à cette règle pour l’instant',
      one: 'morceau correspond à cette règle pour l’instant',
    );
    return '$_temp0';
  }

  @override
  String get smartPickOneToCount => 'Choisissez-en au moins un pour compter les morceaux';

  @override
  String get smartPickNumberToCount => 'Choisissez un nombre pour compter les morceaux';

  @override
  String get smartPickLengthToCount => 'Déplacez un curseur pour compter les morceaux';

  @override
  String get smartCancel => 'Annuler';

  @override
  String get smartAddRuleButton => 'Ajouter la règle';

  @override
  String get smartDone => 'Terminé';

  @override
  String get smartSongsWith => 'Morceaux avec';

  @override
  String get smartAnyOfThese => 'L’une de celles-ci';

  @override
  String get smartAllOfThese => 'Toutes celles-ci';

  @override
  String get smartHowItMatches => 'Mode de correspondance';

  @override
  String get exportPlaylistTitle => 'Exporter la playlist';

  @override
  String get exportAllTitle => 'Exporter toutes les playlists';

  @override
  String exportPlaylistSubtitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '« $name » · $_temp0';
  }

  @override
  String exportAllSubtitle(int playlistCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount playlists',
      one: '$playlistCount playlist',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount morceaux',
      one: '$songCount morceau',
    );
    return '$_temp0, $_temp1. Un fichier par playlist.';
  }

  @override
  String get exportWhoOpens => 'Qui ouvrira le fichier ?';

  @override
  String get exportForPhone => 'Une autre appli sur ce téléphone';

  @override
  String get exportForPhoneHint => 'Indique l’emplacement complet de chaque morceau';

  @override
  String get exportForComputer => 'Un ordinateur';

  @override
  String get exportForComputerHint => 'Fonctionne si vous copiez tout votre dossier Music';

  @override
  String get exportFileLooks => 'Aperçu du fichier';

  @override
  String get exportFirstFile => 'Premier fichier';

  @override
  String exportMoreSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres morceaux',
      one: '$count autre morceau',
    );
    return '…et $_temp0';
  }

  @override
  String get exportFileNameSeparator => ' · ';

  @override
  String get exportSaveTo => 'Enregistrer dans';

  @override
  String get exportChange => 'Changer';

  @override
  String exportChangeFolder(String folder) {
    return 'Changer de dossier, actuellement $folder';
  }

  @override
  String get exportUtf8Note =>
      'Enregistré en texte M3U8, pour garder les titres en japonais et en coréen.';

  @override
  String get exportShare => 'Partager';

  @override
  String get exportSave => 'Enregistrer';

  @override
  String exportSaved(String name, int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '« $name » exportée ($_temp0) dans « $folder »';
  }

  @override
  String exportSavedAll(int playlistCount, int songCount, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount playlists exportées',
      one: '$playlistCount playlist exportée',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount morceaux',
      one: '$songCount morceau',
    );
    return '$_temp0 ($_temp1) dans « $folder »';
  }

  @override
  String get exportFailed => 'Impossible d’enregistrer le fichier. Réessayez.';

  @override
  String get exportLoadFailed => 'Impossible de charger les morceaux à exporter.';

  @override
  String get exportNothing => 'Aucun morceau à exporter.';

  @override
  String get exportFallbackFileName => 'Playlist';

  @override
  String exportSnapshotNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'les $count morceaux actuels',
      one: '$count morceau actuel',
    );
    return 'Enregistre $_temp0. Le fichier ne changera plus.';
  }

  @override
  String get exportSnapshotNoteAll =>
      'Les playlists intelligentes enregistrent leurs morceaux actuels. Les fichiers ne changeront plus.';

  @override
  String exportChoiceTitle(String name) {
    return 'Exporter « $name »';
  }

  @override
  String exportChoiceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0. Que voulez-vous enregistrer ?';
  }

  @override
  String get exportChoiceFile => 'Fichier de playlist seul';

  @override
  String get exportChoiceFileHint => 'Un petit fichier .m3u8. Les morceaux restent où ils sont.';

  @override
  String get exportChoiceZip => 'La playlist et ses morceaux';

  @override
  String exportChoiceZipHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'les $count fichiers audio',
      one: '$count fichier audio',
    );
    return 'Un .zip avec le fichier de playlist et $_temp0';
  }

  @override
  String exportChoiceZipHintSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'les $count fichiers audio',
      one: '$count fichier audio',
    );
    return 'Un .zip avec le fichier de playlist et $_temp0 · $size';
  }

  @override
  String exportChoiceSnapshot(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'les $count morceaux actuels',
      one: '$count morceau actuel',
    );
    return 'Enregistre $_temp0.';
  }

  @override
  String exportMegabytes(int count) {
    return '$count Mo';
  }

  @override
  String exportGigabytes(String amount) {
    return '$amount Go';
  }

  @override
  String exportZipTitle(String file) {
    return 'Enregistrer « $file »';
  }

  @override
  String exportZipSubtitle(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers',
      one: '$count fichier',
    );
    return '$_temp0 · $size';
  }

  @override
  String get exportZipInside => 'Dans le .zip';

  @override
  String exportZipMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres fichiers audio',
      one: '$count autre fichier audio',
    );
    return '…et $_temp0';
  }

  @override
  String get exportZipNote =>
      'La playlist pointe vers les morceaux à côté d’elle : elle marche où que le .zip soit décompressé.';

  @override
  String get exportZipDownload => 'Download';

  @override
  String get exportCancel => 'Annuler';

  @override
  String exportZipSaving(String done, String total) {
    return 'Enregistrement… $done sur $total';
  }

  @override
  String exportZipSaved(String file, String folder) {
    return '« $file » enregistré dans « $folder »';
  }

  @override
  String get exportZipStopped => 'Exportation arrêtée. Rien n’a été enregistré.';

  @override
  String exportZipLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers audio illisibles sont exclus.',
      one: '$count fichier audio illisible est exclu.',
    );
    return '$_temp0';
  }

  @override
  String exportZipNoSpace(String size) {
    return 'Pas assez d’espace pour $size. Rien n’a été enregistré.';
  }

  @override
  String exportZipTooLarge(String size) {
    return 'Ce stockage n’accepte pas un fichier de $size. Rien n’a été enregistré.';
  }

  @override
  String exportZipSongUnreadable(String file) {
    return 'Impossible de lire « $file ». Rien n’a été enregistré.';
  }

  @override
  String get exportZipFolderGone =>
      'Impossible d’enregistrer dans ce dossier. Rien n’a été enregistré.';

  @override
  String get exportZipFailed => 'Impossible d’enregistrer le .zip. Rien n’a été enregistré.';

  @override
  String exportZipInterrupted(String file) {
    return 'L’appli s’est fermée avant d’enregistrer « $file ». Exportez-le à nouveau.';
  }

  @override
  String get searchFieldLabel => 'Chercher morceaux, artistes, albums, playlists et paroles';

  @override
  String get searchFieldHint => 'Morceaux, artistes, albums, paroles';

  @override
  String get searchClearField => 'Effacer la recherche';

  @override
  String get searchRecent => 'Recherches récentes';

  @override
  String get searchClear => 'Effacer';

  @override
  String get searchRecentEmpty => 'Vos recherches s’affichent ici. Elles restent sur ce téléphone.';

  @override
  String searchRemoveRecent(String query) {
    return 'Retirer $query des recherches récentes';
  }

  @override
  String get searchRecentCleared => 'Recherches récentes effacées';

  @override
  String get searchBrowseBy => 'Parcourir par';

  @override
  String get searchBrowseStyles => 'Styles';

  @override
  String get searchBrowseLanguages => 'Langues chantées';

  @override
  String searchChipLabel(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$label, $_temp0';
  }

  @override
  String get searchGroupSongs => 'Morceaux';

  @override
  String get searchGroupArtists => 'Artistes';

  @override
  String get searchGroupAlbums => 'Albums';

  @override
  String get searchGroupPlaylists => 'Playlists';

  @override
  String get searchSeeAll => 'Tout voir';

  @override
  String get searchShowLess => 'Afficher moins';

  @override
  String searchArtistAndAlbum(String artist, String album) {
    return '$artist · $album';
  }

  @override
  String searchNoResults(String query) {
    return 'Aucun résultat pour « $query »';
  }

  @override
  String get searchNoResultsHint =>
      'Vérifiez l’orthographe, ou essayez moins de mots, un artiste ou un vers des paroles.';

  @override
  String get searchClearSearch => 'Effacer la recherche';

  @override
  String get searchLoadFailed => 'Impossible de charger votre bibliothèque pour la recherche';

  @override
  String searchArtistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Artiste · $_temp0';
  }

  @override
  String searchAlbumRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Album · $_temp0';
  }

  @override
  String searchFavouritesRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
      zero: 'Vos morceaux aimés',
    );
    return 'Playlist · $_temp0';
  }

  @override
  String searchPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
      zero: 'Aucun morceau pour l’instant',
    );
    return 'Playlist · $_temp0';
  }

  @override
  String searchSmartPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Playlist intelligente · $_temp0';
  }

  @override
  String searchSoundMixRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Mix sonore · $_temp0';
  }

  @override
  String get searchBrowseNoteAnalysing => 'Les chiffres comptent les morceaux analysés.';

  @override
  String get searchBrowseHoldHint => 'Appui long sur une langue pour la masquer.';

  @override
  String searchHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ses $count morceaux restent.',
      one: 'Son $count morceau reste.',
    );
    return '« $label » masqué. $_temp0';
  }

  @override
  String get searchVocals => 'Chant';

  @override
  String get searchInstrumental => 'Instrumental';

  @override
  String get searchClearBlocks => 'Tout effacer';

  @override
  String searchJoin(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {'and': 'et', 'other': 'ou'});
    return '$_temp0';
  }

  @override
  String searchJoinLabel(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {
      'and': 'Liés par « et ». Passer à « ou »',
      'other': 'Liés par « ou ». Passer à « et »',
    });
    return '$_temp0';
  }

  @override
  String searchBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'style',
      'language': 'langue',
      'voice': 'voix',
      'mood': 'ambiance',
      'other': 'instrument',
    });
    return '$_temp0';
  }

  @override
  String searchRemoveBlock(String label, String kind) {
    return 'Retirer $label ($kind) de la recherche';
  }

  @override
  String searchPhraseLanguage(String language) {
    return 'chantés en $language';
  }

  @override
  String get searchPhraseVocals => 'avec chant';

  @override
  String get searchPhraseInstrumental => 'instrumentaux';

  @override
  String searchPhraseMood(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'détendus',
      'happy': 'joyeux',
      'sad': 'tristes',
      'aggressive': 'agressifs',
      'party': 'parfaits pour la fête',
      'other': 'acoustiques',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseMoodFeel(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'une ambiance détendue',
      'happy': 'une ambiance joyeuse',
      'sad': 'une ambiance triste',
      'aggressive': 'une ambiance agressive',
      'party': 'une ambiance festive',
      'other': 'une ambiance acoustique',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseWithFeel(String feel) {
    return 'avec $feel';
  }

  @override
  String searchPhraseInstrument(String instrument) {
    return 'avec $instrument';
  }

  @override
  String searchWordsOr(String left, String right) {
    return '$left ou $right';
  }

  @override
  String searchWordsAnd(String left, String right) {
    return '$left et $right';
  }

  @override
  String searchWordsGroup(String words) {
    return '($words)';
  }

  @override
  String searchWordsEitherThenAll(String either, String rest) {
    return '$either, et $rest';
  }

  @override
  String searchSentenceThatAre(String words) {
    return 'Morceaux $words';
  }

  @override
  String searchSentence(String words) {
    return 'Morceaux $words';
  }

  @override
  String searchSentenceWithText(String sentence, String text) {
    return '$sentence, et contenant « $text »';
  }

  @override
  String searchSentenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '· $_temp0';
  }

  @override
  String searchPlayingFromText(String text) {
    return 'Recherche « $text »';
  }

  @override
  String searchPlayingFromBlocks(String blocks) {
    return 'Recherche : $blocks';
  }

  @override
  String searchPlayingFromTextAndBlocks(String text, String blocks) {
    return 'Recherche « $text » · $blocks';
  }

  @override
  String searchOpenLabelPage(String label) {
    return 'Ouvrir la page $label';
  }

  @override
  String get searchAddToSearch => 'Ajouter à la recherche :';

  @override
  String searchSuggestionMeta(String kind, int count) {
    return '· $kind · $count';
  }

  @override
  String searchSuggestionLabel(String label, String kind, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Ajouter $label, $kind, $_temp0, à la recherche';
  }

  @override
  String searchBlocksNoMatch(String blocks) {
    return 'Aucun morceau ne correspond à $blocks';
  }

  @override
  String searchBlocksNoMatchWithText(String blocks, String text) {
    return 'Aucun morceau ne correspond à $blocks et « $text »';
  }

  @override
  String get searchBlocksNoMatchHintMany => 'Retirez un bloc ci-dessus, ou liez-les avec « ou ».';

  @override
  String get searchBlocksNoMatchHintOne => 'Essayez un autre mot, ou retirez le bloc ci-dessus.';

  @override
  String get searchSwitchToOr => 'Passer à « ou »';

  @override
  String searchFilterName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'voice': 'Voix',
      'style': 'Style',
      'language': 'Langue',
      'mood': 'Ambiance',
      'other': 'Instruments',
    });
    return '$_temp0';
  }

  @override
  String searchFilterPicked(String name, int count) {
    return '$name, $count choisis';
  }

  @override
  String get searchPickerFindStyle => 'Chercher un style';

  @override
  String get searchPickerFindInstrument => 'Chercher un instrument';

  @override
  String get searchPickerHint => 'Touchez pour ajouter. Touchez un choix pour le retirer.';

  @override
  String get searchPickerFieldLabel => 'Chercher une étiquette à ajouter';

  @override
  String searchPickerStylesCapped(int shown, int total) {
    return 'Les $shown plus grands styles sur $total. Saisissez pour trouver les autres.';
  }

  @override
  String get searchPickerKeepTyping => 'Continuez à saisir pour en voir plus.';

  @override
  String searchPickerNone(String query) {
    return 'Aucune étiquette ne commence par « $query »';
  }

  @override
  String get searchPickerNoneHint => 'Seules les étiquettes de vos morceaux figurent ici.';

  @override
  String get searchPickerNotAnalysed =>
      'Les étiquettes apparaissent une fois vos morceaux analysés.';

  @override
  String searchPickerShowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Afficher $_temp0';
  }

  @override
  String get searchPickerDone => 'Terminé';

  @override
  String get nowPlayingPlayingFrom => 'Lecture depuis';

  @override
  String get nowPlayingClose => 'Fermer la lecture en cours';

  @override
  String get nowPlayingNothing => 'Aucune lecture en cours';

  @override
  String get nowPlayingAddFavourite => 'Ajouter aux favoris';

  @override
  String get nowPlayingRemoveFavourite => 'Retirer des favoris';

  @override
  String get nowPlayingAddedToFavourites => 'Ajouté aux favoris';

  @override
  String get nowPlayingRemovedFromFavourites => 'Retiré des favoris';

  @override
  String get nowPlayingRepeatOff => 'Répétition désactivée';

  @override
  String get nowPlayingRepeatAll => 'Tout répéter';

  @override
  String get nowPlayingRepeatOne => 'Répéter ce morceau';

  @override
  String get aiTagOpenHint => 'ouvrir les infos du morceau';

  @override
  String get nowPlayingSeek => 'Position dans le morceau';

  @override
  String nowPlayingSeekValue(String position, String duration) {
    return '$position sur $duration';
  }

  @override
  String get nowPlayingMoreLikeThis => 'Dans le même style';

  @override
  String get nowPlayingSongInfo => 'Infos du morceau';

  @override
  String get nowPlayingQueue => 'File d’attente';

  @override
  String nowPlayingMoreLikeSubtitle(String title) {
    return 'Morceaux de votre bibliothèque proches de $title.';
  }

  @override
  String get nowPlayingVeryClose => 'Très proche';

  @override
  String get nowPlayingCloseMatch => 'Proche';

  @override
  String get nowPlayingLooselySimilar => 'Vaguement proche';

  @override
  String get nowPlayingMoreLikeNone =>
      'Aucun autre morceau de votre bibliothèque ne ressemble encore à celui-ci.';

  @override
  String get nowPlayingMoreLikeError =>
      'Impossible de trouver des morceaux proches. Réessayez plus tard.';

  @override
  String get nowPlayingPlayTheseNext => 'Lire ceux-ci ensuite';

  @override
  String nowPlayingUpNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux proches',
      one: '$count morceau proche',
    );
    return 'À suivre : $_temp0';
  }

  @override
  String nowPlayingPlaySong(String title) {
    return 'Lire $title';
  }

  @override
  String nowPlayingSongInfoSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get nowPlayingRatingLabel => 'Votre note · facultative';

  @override
  String nowPlayingRateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars étoiles',
      one: '$stars étoile',
    );
    return '$_temp0';
  }

  @override
  String get nowPlayingRatingNote => 'Les notes peuvent servir de filtre dans les playlists.';

  @override
  String get nowPlayingRatingNoteRated =>
      'Touchez la même étoile pour effacer. Les notes peuvent servir de filtre dans les playlists.';

  @override
  String get nowPlayingTagsLabel => 'Tags';

  @override
  String get nowPlayingNotAnalysed => 'Pas encore analysé';

  @override
  String get nowPlayingCantAnalyse => 'Analyse impossible';

  @override
  String get nowPlayingStyleLabel => 'Style';

  @override
  String get nowPlayingVoiceLabel => 'Voix';

  @override
  String get nowPlayingLanguageLabel => 'Langue';

  @override
  String get nowPlayingTempoLabel => 'Tempo';

  @override
  String get nowPlayingKeyLabel => 'Tonalité';

  @override
  String get nowPlayingMoodLabel => 'Ambiance';

  @override
  String get nowPlayingEnergyLabel => 'Énergie';

  @override
  String get nowPlayingHintSure => 'Assez sûr';

  @override
  String get nowPlayingHintMaybe => 'Pas sûr, estimation approximative';

  @override
  String get nowPlayingHintUnsure => 'Trop incertain pour nommer';

  @override
  String get nowPlayingFixedByYou => 'Corrigé par vous';

  @override
  String get nowPlayingVocals => 'Chant';

  @override
  String get nowPlayingInstrumental => 'Instrumental';

  @override
  String get nowPlayingLanguageUnsure => 'Incertain';

  @override
  String nowPlayingLanguageMaybe(String language) {
    return 'Peut-être $language, trop incertain pour l’afficher';
  }

  @override
  String get nowPlayingNoSinging => 'Sans chant';

  @override
  String nowPlayingTempo(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'lent',
      'medium': 'moyen',
      'other': 'rapide',
    });
    return '$bpm BPM ($_temp0)';
  }

  @override
  String get nowPlayingEnergyCalm => 'Calme';

  @override
  String get nowPlayingEnergyEnergetic => 'Énergique';

  @override
  String get nowPlayingFile => 'Fichier';

  @override
  String get nowPlayingLength => 'Durée';

  @override
  String get nowPlayingMenuLabel => 'Plus d’options';

  @override
  String get nowPlayingAdd => 'Ajouter';

  @override
  String get nowPlayingAddLabel => 'Ajouter à une playlist';

  @override
  String get sleepTimerTitle => 'Minuteur de sommeil';

  @override
  String get sleepTimerMenuOn => 'Minuteur de sommeil · activé';

  @override
  String get sleepTimerSubtitle => 'La musique baisse puis s’arrête.';

  @override
  String sleepTimerMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '$minutes minute',
    );
    return '$_temp0';
  }

  @override
  String get sleepTimerOneHour => '1 heure';

  @override
  String get sleepTimerEndOfSong => 'Fin de ce morceau';

  @override
  String get sleepTimerTurnOff => 'Désactiver le minuteur';

  @override
  String sleepTimerStopsIn(String time) {
    return 'La musique s’arrête dans $time';
  }

  @override
  String get sleepTimerStopsAfterSong => 'La musique s’arrête après ce morceau';

  @override
  String get sleepTimerCancel => 'Annuler';

  @override
  String get sleepTimerOff => 'Minuteur désactivé';

  @override
  String libraryJoined(String first, String second) {
    return '$first · $second';
  }

  @override
  String libraryChipCount(String label, int count) {
    return '$label  $count';
  }

  @override
  String get queueTitle => 'File d’attente';

  @override
  String get queueClose => 'Fermer la file d’attente';

  @override
  String get queueNowPlaying => 'EN COURS';

  @override
  String queuePlayingFrom(String listName) {
    return 'Lecture depuis $listName';
  }

  @override
  String get queueAddedByYou => 'Ajoutés par vous';

  @override
  String queueAddedByYouCount(String songs) {
    return '$songs · lire ensuite';
  }

  @override
  String get queueUpNext => 'À suivre';

  @override
  String queueThenFrom(String listName) {
    return 'Puis depuis $listName';
  }

  @override
  String queueMoreSongs(int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      hidden,
      locale: localeName,
      other: '$hidden autres morceaux',
      one: '$hidden autre morceau',
    );
    return '$_temp0';
  }

  @override
  String queueShowMore(int count) {
    return 'Voir $count de plus';
  }

  @override
  String get queuePlayNext => 'Lire ensuite';

  @override
  String get queueRemove => 'Retirer';

  @override
  String queueRemoved(String title) {
    return '« $title » retiré';
  }

  @override
  String queuePlaysNext(String title) {
    return '« $title » sera lu ensuite';
  }

  @override
  String queuePlaysNextCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux seront lus ensuite',
      one: '$count morceau sera lu ensuite',
    );
    return '$_temp0';
  }

  @override
  String queueDragHandle(String title) {
    return 'Déplacer $title. Appui long puis glisser.';
  }

  @override
  String get queueEmptyTitle => 'Rien à suivre';

  @override
  String get queueEmptyMessage => 'À la fin de ce morceau, la musique s’arrête.';

  @override
  String get queuePlayMoreLikeThis => 'Lire d’autres du même style';

  @override
  String queueHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux avant celui-ci',
      one: '$count morceau avant celui-ci',
    );
    return '$_temp0';
  }

  @override
  String get queueNoHistory => 'Aucun morceau avant celui-ci';

  @override
  String queueHistoryShowingLast(int shown, int total) {
    return 'Les $shown derniers sur $total affichés';
  }

  @override
  String queuePlaySong(String title) {
    return 'Lire $title';
  }

  @override
  String get queueClear => 'Effacer';

  @override
  String queueCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux que vous aviez ajoutés retirés',
      one: '$count morceau que vous aviez ajouté retiré',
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
      'calm': 'Calme',
      'steady': 'Stable',
      'other': 'Énergique',
    });
    return '$_temp0';
  }

  @override
  String tagFixTitle(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Mauvais style ?',
      'language': 'Mauvaise langue ?',
      'vocals': 'Chanté ou instrumental ?',
      'bpm': 'Mauvais tempo ?',
      'longFile': 'Mix ou un seul morceau ?',
      'other': 'Mauvaise tonalité ?',
    });
    return '$_temp0';
  }

  @override
  String tagFixSongLine(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get tagFixBackToSongInfo => 'Retour aux infos du morceau';

  @override
  String get aiTagMix => 'Mix de nombreux morceaux';

  @override
  String aiTagMixStyle(String style) {
    return 'Mix · $style';
  }

  @override
  String get songInfoLongFileLabel => 'Fichier long';

  @override
  String get songInfoLongFileMix => 'Mix de nombreux morceaux';

  @override
  String get songInfoLongFileMixHint => 'Tempo et tonalité changent d’un morceau à l’autre';

  @override
  String get songInfoLongFileOnePiece => 'Un seul morceau';

  @override
  String get songInfoLongFileOnePieceHint => 'Un morceau, avec son tempo et sa tonalité';

  @override
  String songInfoAppSaid(String value) {
    return 'L’appli avait dit : $value';
  }

  @override
  String get songInfoMixValue => 'Mix';

  @override
  String get songInfoMixChanges => 'Change d’un morceau à l’autre';

  @override
  String get songInfoMixBlend => 'Une moyenne de tout le mix';

  @override
  String get songInfoMixBlendRough => 'Une moyenne de tout le mix, approximative';

  @override
  String get songInfoMixLanguage => 'D’après une partie du mix';

  @override
  String get tagFixAppGuessed => 'L’appli a deviné';

  @override
  String tagFixLongMixNote(int minutes, String word) {
    return 'Plus de $minutes minutes, et « $word » est dans son nom.';
  }

  @override
  String tagFixLongOnePieceNote(int minutes) {
    return 'Plus de $minutes minutes, mais pas de mot comme « mix » dans son nom.';
  }

  @override
  String get tagFixThisIsMix => 'C’est un mix';

  @override
  String get tagFixThisIsMixDetail =>
      'Plusieurs morceaux en un fichier. Tempo et tonalité affichent « Mix » et il est exclu des filtres correspondants.';

  @override
  String get tagFixThisIsOnePiece => 'C’est un seul morceau';

  @override
  String get tagFixThisIsOnePieceDetail => 'Un long morceau. Il affiche son tempo et sa tonalité.';

  @override
  String get tagFixMarkedMix => 'Marqué comme mix';

  @override
  String get tagFixMarkedOnePiece => 'Marqué comme un seul morceau';

  @override
  String get tagFixBackToApp => 'Revenir à l’estimation de l’appli';

  @override
  String get tagFixMixGuess => 'Mix (change d’un morceau à l’autre)';

  @override
  String tagFixMixHeardTempo(int minutes, int bpm) {
    return 'Sur les $minutes minutes du milieu : $bpm BPM.';
  }

  @override
  String tagFixMixHeardKey(int minutes, String key) {
    return 'Sur les $minutes minutes du milieu : $key.';
  }

  @override
  String get tagFixAiGuessed => 'L’IA a deviné';

  @override
  String get tagFixPickRight => 'Choisissez la bonne réponse';

  @override
  String tagFixStyleGuessNote(int percent) {
    return 'Le morceau figure sous chaque estimation d’au moins $percent %.';
  }

  @override
  String tagFixPercent(int percent) {
    return '$percent %';
  }

  @override
  String tagFixLanguageSure(int percent) {
    return 'Sûr à $percent %';
  }

  @override
  String tagFixLanguageTooUnsure(int percent) {
    return 'Sûr à $percent %, trop peu pour l’afficher';
  }

  @override
  String get tagFixNoSinging => 'Sans chant';

  @override
  String get tagFixUnknown => 'Inconnu';

  @override
  String get tagFixHasSinging => 'Avec chant';

  @override
  String get tagFixInstrumental => 'Instrumental';

  @override
  String tagFixTempoGuess(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'lent',
      'medium': 'moyen',
      'other': 'rapide',
    });
    return 'Tempo $bpm BPM ($_temp0)';
  }

  @override
  String tagFixKeyGuess(String key) {
    return 'Tonalité : $key';
  }

  @override
  String tagFixNoteName(String note) {
    String _temp0 = intl.Intl.selectLogic(note, {
      'C': 'Do',
      'Cs': 'Do#',
      'D': 'Ré',
      'Eb': 'Mi♭',
      'E': 'Mi',
      'F': 'Fa',
      'Fs': 'Fa#',
      'G': 'Sol',
      'Ab': 'La♭',
      'A': 'La',
      'Bb': 'Si♭',
      'other': 'Si',
    });
    return '$_temp0';
  }

  @override
  String tagFixKeyValue(String note, String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'majeur', 'other': 'mineur'});
    return '$note $_temp0';
  }

  @override
  String tagFixSearchHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Un style, comme K-pop',
      'other': 'Une langue, comme le coréen',
    });
    return '$_temp0';
  }

  @override
  String tagFixSearchLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Chercher des styles',
      'other': 'Chercher des langues',
    });
    return '$_temp0';
  }

  @override
  String tagFixAiGuessPercent(int percent) {
    return 'Estimation de l’IA, $percent %';
  }

  @override
  String get tagFixTheAisGuess => 'L’estimation de l’IA';

  @override
  String get tagFixTheAppsGuess => 'L’estimation de l’appli';

  @override
  String get tagFixKeepTyping => 'Continuez à saisir pour en voir plus.';

  @override
  String tagFixNoMatch(String field, String typed) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Rien ne commence par « $typed ». L’IA ne connaît qu’une liste fixe de styles.',
      'other': 'Rien ne commence par « $typed ». L’IA ne connaît qu’une liste fixe de langues.',
    });
    return '$_temp0';
  }

  @override
  String get tagFixNoSingingChoice => 'Il n’y a pas de chant';

  @override
  String get tagFixNoSingingChoiceDetail => 'Le marque Instrumental et retire la langue';

  @override
  String tagFixAlsoRemovesLanguage(String language) {
    return 'Retire aussi la langue ($language)';
  }

  @override
  String get tagFixTempoSlower => '1 BPM de moins';

  @override
  String get tagFixTempoFaster => '1 BPM de plus';

  @override
  String get tagFixTempoField => 'Tempo en BPM';

  @override
  String get tagFixBpm => 'BPM';

  @override
  String get tagFixTempoHelp => 'Le tempo estimé est souvent la moitié ou le double du réel.';

  @override
  String tagFixHalfTempo(int bpm) {
    return 'Moitié : $bpm BPM';
  }

  @override
  String tagFixDoubleTempo(int bpm) {
    return 'Double : $bpm BPM';
  }

  @override
  String get tagFixSaveTempo => 'Enregistrer le tempo';

  @override
  String get tagFixSaveKey => 'Enregistrer la tonalité';

  @override
  String get tagFixKeyNote => 'Note de la tonalité';

  @override
  String tagFixScale(String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'Majeur', 'other': 'Mineur'});
    return '$_temp0';
  }

  @override
  String get tagFixNone => 'Aucune de ces réponses / pas de tag';

  @override
  String tagFixNoneDetail(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Le morceau n’apparaît sous aucun style',
      'language': 'Aucune langue affichée',
      'vocals': 'La voix n’est pas affichée',
      'bpm': 'Aucun tempo affiché',
      'other': 'Aucune tonalité affichée',
    });
    return '$_temp0';
  }

  @override
  String get tagFixStaysInApp =>
      'Votre correction reste dans cette appli. Elle n’est pas écrite dans le fichier.';

  @override
  String tagFixStyleSet(String style) {
    return 'Style défini sur $style';
  }

  @override
  String tagFixLanguageSet(String language) {
    return 'Langue définie sur $language';
  }

  @override
  String tagFixMoodSet(String mood) {
    return 'Ambiance définie sur $mood';
  }

  @override
  String tagFixTempoSet(int bpm) {
    return 'Tempo défini sur $bpm BPM';
  }

  @override
  String tagFixKeySet(String key) {
    return 'Tonalité définie sur $key';
  }

  @override
  String tagFixTagRemoved(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Tag de style retiré',
      'language': 'Langue retirée',
      'vocals': 'Tag de voix retiré',
      'bpm': 'Tag de tempo retiré',
      'other': 'Tag de tonalité retiré',
    });
    return '$_temp0';
  }

  @override
  String get tagFixMarkedInstrumental => 'Marqué Instrumental';

  @override
  String get tagFixMarkedInstrumentalLanguageToo => 'Marqué Instrumental. Langue aussi retirée.';

  @override
  String get tagFixMarkedSinging => 'Marqué comme chanté';

  @override
  String tagFixAiSaid(String value) {
    return 'L’IA avait dit : $value';
  }

  @override
  String get tagFixBackToAi => 'Revenir à l’estimation de l’IA';

  @override
  String get tagFixLoadError => 'Impossible de charger les tags de ce morceau.';

  @override
  String get tagFixSimilarTitle => 'Corriger aussi les morceaux proches ?';

  @override
  String tagFixSimilarLanguage(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count morceaux qui ressemblent sont aussi tagués $language. $language en sera retiré.',
      one: '$count morceau qui ressemble est aussi tagué $language. $language en sera retiré.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarVoice(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count morceaux qui ressemblent sont aussi tagués $language. Ils seront marqués Instrumental et $language retiré.',
      one:
          '$count morceau qui ressemble est aussi tagué $language. Il sera marqué Instrumental et $language retiré.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarStyle(int count, String style) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count morceaux proches, dans le même dossier, sont aussi tagués $style. Leurs tags de style seront retirés.',
      one:
          '$count morceau proche, dans le même dossier, est aussi tagué $style. Son tag de style sera retiré.',
    );
    return '$_temp0';
  }

  @override
  String tagFixTaggedLanguage(String language, int percent) {
    return 'Tagué $language, sûr à $percent %';
  }

  @override
  String tagFixTaggedStyle(String style) {
    return 'Tagué $style';
  }

  @override
  String get tagFixSimilarNote =>
      'Simple suggestion, d’après le son. Décochez les morceaux corrects.';

  @override
  String get tagFixNotNow => 'Pas maintenant';

  @override
  String tagFixFixSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Corriger $count morceaux',
      one: 'Corriger $count morceau',
      zero: 'Ne rien corriger',
    );
    return '$_temp0';
  }

  @override
  String tagFixFixedMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres morceaux corrigés',
      one: '$count autre morceau corrigé',
    );
    return '$_temp0';
  }

  @override
  String get queueAddedByYouBadge => 'Ajouté par vous';

  @override
  String get languageEn => 'Anglais';

  @override
  String get languageZh => 'Chinois';

  @override
  String get languageDe => 'Allemand';

  @override
  String get languageEs => 'Espagnol';

  @override
  String get languageRu => 'Russe';

  @override
  String get languageKo => 'Coréen';

  @override
  String get languageFr => 'Français';

  @override
  String get languageJa => 'Japonais';

  @override
  String get languagePt => 'Portugais';

  @override
  String get languageTr => 'Turc';

  @override
  String get languagePl => 'Polonais';

  @override
  String get languageCa => 'Catalan';

  @override
  String get languageNl => 'Néerlandais';

  @override
  String get languageAr => 'Arabe';

  @override
  String get languageSv => 'Suédois';

  @override
  String get languageIt => 'Italien';

  @override
  String get languageId => 'Indonésien';

  @override
  String get languageHi => 'Hindi';

  @override
  String get languageFi => 'Finnois';

  @override
  String get languageVi => 'Vietnamien';

  @override
  String get languageHe => 'Hébreu';

  @override
  String get languageUk => 'Ukrainien';

  @override
  String get languageEl => 'Grec';

  @override
  String get languageMs => 'Malais';

  @override
  String get languageCs => 'Tchèque';

  @override
  String get languageRo => 'Roumain';

  @override
  String get languageDa => 'Danois';

  @override
  String get languageHu => 'Hongrois';

  @override
  String get languageTa => 'Tamoul';

  @override
  String get languageNo => 'Norvégien';

  @override
  String get languageTh => 'Thaï';

  @override
  String get languageUr => 'Ourdou';

  @override
  String get languageHr => 'Croate';

  @override
  String get languageBg => 'Bulgare';

  @override
  String get languageLt => 'Lituanien';

  @override
  String get languageLa => 'Latin';

  @override
  String get languageMi => 'Maori';

  @override
  String get languageMl => 'Malayalam';

  @override
  String get languageCy => 'Gallois';

  @override
  String get languageSk => 'Slovaque';

  @override
  String get languageTe => 'Télougou';

  @override
  String get languageFa => 'Persan';

  @override
  String get languageLv => 'Letton';

  @override
  String get languageBn => 'Bengali';

  @override
  String get languageSr => 'Serbe';

  @override
  String get languageAz => 'Azéri';

  @override
  String get languageSl => 'Slovène';

  @override
  String get languageKn => 'Kannada';

  @override
  String get languageEt => 'Estonien';

  @override
  String get languageMk => 'Macédonien';

  @override
  String get languageBr => 'Breton';

  @override
  String get languageEu => 'Basque';

  @override
  String get languageIs => 'Islandais';

  @override
  String get languageHy => 'Arménien';

  @override
  String get languageNe => 'Népalais';

  @override
  String get languageMn => 'Mongol';

  @override
  String get languageBs => 'Bosniaque';

  @override
  String get languageKk => 'Kazakh';

  @override
  String get languageSq => 'Albanais';

  @override
  String get languageSw => 'Swahili';

  @override
  String get languageGl => 'Galicien';

  @override
  String get languageMr => 'Marathi';

  @override
  String get languagePa => 'Pendjabi';

  @override
  String get languageSi => 'Cingalais';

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
  String get languageKa => 'Géorgien';

  @override
  String get languageBe => 'Biélorusse';

  @override
  String get languageTg => 'Tadjik';

  @override
  String get languageSd => 'Sindhi';

  @override
  String get languageGu => 'Gujarati';

  @override
  String get languageAm => 'Amharique';

  @override
  String get languageYi => 'Yiddish';

  @override
  String get languageLo => 'Lao';

  @override
  String get languageUz => 'Ouzbek';

  @override
  String get languageFo => 'Féroïen';

  @override
  String get languageHt => 'Créole haïtien';

  @override
  String get languagePs => 'Pachto';

  @override
  String get languageTk => 'Turkmène';

  @override
  String get languageNn => 'Nynorsk';

  @override
  String get languageMt => 'Maltais';

  @override
  String get languageSa => 'Sanskrit';

  @override
  String get languageLb => 'Luxembourgeois';

  @override
  String get languageMy => 'Birman';

  @override
  String get languageBo => 'Tibétain';

  @override
  String get languageTl => 'Tagalog';

  @override
  String get languageMg => 'Malgache';

  @override
  String get languageAs => 'Assamais';

  @override
  String get languageTt => 'Tatar';

  @override
  String get languageHaw => 'Hawaïen';

  @override
  String get languageLn => 'Lingala';

  @override
  String get languageHa => 'Haoussa';

  @override
  String get languageBa => 'Bachkir';

  @override
  String get languageJw => 'Javanais';

  @override
  String get languageSu => 'Soundanais';

  @override
  String get languageYue => 'Cantonais';

  @override
  String languageCodeFallback(String code) {
    return 'Code de langue $code';
  }

  @override
  String instrumentTagName(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'Piano',
      'synth': 'Synthé',
      'drums': 'Batterie',
      'guitar': 'Guitare',
      'other': 'Violon',
    });
    return '$_temp0';
  }

  @override
  String instrumentTagNameLower(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'piano',
      'synth': 'synthé',
      'drums': 'batterie',
      'guitar': 'guitare',
      'other': 'violon',
    });
    return '$_temp0';
  }

  @override
  String instrumentNoTag(String instrument) {
    return 'Sans $instrument';
  }

  @override
  String tagKindName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'Style',
      'language': 'Langue',
      'mood': 'Ambiance',
      'other': 'Instrument',
    });
    return '$_temp0';
  }

  @override
  String get appSongInfoWrong => 'Faux ?';

  @override
  String get appSongInfoChange => 'Modifier';

  @override
  String get shuffleTitle => 'Aléatoire';

  @override
  String get shuffleScopeWholeLibrary => 'Toute la bibliothèque';

  @override
  String get shuffleKindOff => 'Désactivé';

  @override
  String get shuffleKindOffDetail => 'Dans l’ordre de la liste';

  @override
  String get shuffleKindRandom => 'Aléatoire';

  @override
  String get shuffleKindRandomDetail => 'Ordre au hasard';

  @override
  String get shuffleKindSimilarity => 'Aléatoire par ressemblance';

  @override
  String get shuffleKindSimilarityDetail =>
      'Chaque morceau ressemble au précédent. Même principe que Dans le même style.';

  @override
  String shuffleButtonTooltip(String kind) {
    return 'Aléatoire : $kind';
  }

  @override
  String get onboardingWelcomeBody =>
      'Un lecteur gratuit pour vos morceaux. Il marche hors connexion et comprend votre musique.';

  @override
  String get onboardingAccessBody =>
      'Android demandera « Musique et audio », pour que l’appli trouve et lise les morceaux de ce téléphone.';

  @override
  String get onboardingAccessFactOnlyAudio => 'Seulement la musique et l’audio';

  @override
  String get onboardingAccessFactOnlyAudioHint =>
      'Ni vos photos, ni vos vidéos, ni d’autres fichiers.';

  @override
  String get onboardingAccessFactFilesKept => 'Vos fichiers restent intacts';

  @override
  String get onboardingAccessFactFilesKeptHint =>
      'L’appli ne modifie ou ne supprime un fichier que si vous le demandez.';

  @override
  String get onboardingAccessFactNothingSent => 'Rien n’est envoyé nulle part';

  @override
  String get onboardingAccessFactNothingSentHint => 'Votre musique reste sur ce téléphone.';

  @override
  String get onboardingDeniedBody =>
      'Sans cela, l’appli ne peut trouver aucun morceau. Touchez Réessayer et choisissez Autoriser.';

  @override
  String get onboardingDeniedNote =>
      'Android demande deux fois au maximum. Ensuite, l’accès à la musique ne s’active que dans les paramètres du téléphone.';

  @override
  String get onboardingBlockedTitle => 'Activez l’accès à la musique dans les paramètres';

  @override
  String get onboardingBlockedBody =>
      'Android ne redemandera pas. Vous pouvez encore l’activer pour cette appli dans les paramètres.';

  @override
  String onboardingBlockedStepOpen(String button) {
    return 'Touchez $button.';
  }

  @override
  String onboardingBlockedStepPermissions(String permissions, String musicAndAudio) {
    return 'Touchez $permissions, puis $musicAndAudio.';
  }

  @override
  String onboardingBlockedStepAllow(String allow) {
    return 'Choisissez $allow, puis revenez. L’appli continue toute seule.';
  }

  @override
  String get onboardingAndroidPermissions => 'Autorisations';

  @override
  String get onboardingAndroidMusicAndAudio => 'Musique et audio';

  @override
  String get onboardingAndroidAllow => 'Autoriser';

  @override
  String get onboardingFoldersBody =>
      'Décochez les dossiers à exclure, comme les livres audio ou les sonneries. Ils resteront hors de vos morceaux et mix.';

  @override
  String onboardingFoldersSummary(String songs, String folders) {
    return '$songs dans $folders';
  }

  @override
  String onboardingFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dossiers',
      one: '$count dossier',
    );
    return '$_temp0';
  }

  @override
  String onboardingFoldersSummarySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dossiers ignorés. Leurs morceaux sont exclus de l’appli, mais pas supprimés.',
      one: '$count dossier ignoré. Ses morceaux sont exclus de l’appli, mais pas supprimés.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersSummaryAllTicked => 'Tout coché';

  @override
  String onboardingFoldersLookLikeNotMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count dossiers ressemblant à des livres audio ou des sonneries sont décochés au départ.',
      one: '$count dossier ressemblant à des livres audio ou des sonneries est décoché au départ.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersNoneLookLikeNotMusic =>
      'Aucun de vos dossiers ne ressemble à des livres audio ou des sonneries.';

  @override
  String onboardingFolderLooksLike(String kind) {
    return 'ressemble à : $kind';
  }

  @override
  String onboardingFolderRowHint(String songs, String looksLike) {
    return '$songs · $looksLike';
  }

  @override
  String get onboardingAnalysisBody =>
      'L’appli écoute chaque morceau une fois pour taguer son style, son ambiance et son tempo. Cela alimente « Dans le même style » et les mix de l’accueil.';

  @override
  String get onboardingAnalysisFactOnPhone => 'Sur ce téléphone';

  @override
  String get onboardingAnalysisFactOnPhoneHint =>
      'Rien ne quitte le téléphone, et tout marche hors connexion.';

  @override
  String get onboardingAnalysisFactBackground => 'En arrière-plan';

  @override
  String get onboardingAnalysisFactBackgroundHint => 'Continuez à utiliser l’appli.';

  @override
  String get onboardingAnalysisFactCharging => 'Plus rapide en charge';

  @override
  String shuffleSheetStartList(String list) {
    return 'Lancer $list dans un nouvel ordre.';
  }

  @override
  String get shuffleSheetStartLibrary => 'Mélanger toute la bibliothèque.';

  @override
  String shuffleSheetPlayingFrom(String list) {
    return 'Lecture depuis $list. Change la suite.';
  }

  @override
  String shuffleSimilarityPartial(int analysed, int total) {
    return 'Morceaux analysés pour l’instant : $analysed sur $total. Les autres suivent, au hasard.';
  }

  @override
  String get shuffleSimilarityAiOff =>
      'Nécessite les fonctions d’IA, désactivées dans les paramètres.';

  @override
  String get shuffleSimilarityNoSongsAnalysed =>
      'Nécessite l’analyse des morceaux. Aucun n’est encore analysé. Lancez-la dans les paramètres.';

  @override
  String get shuffleSimilarityAnalysing =>
      'Nécessite l’analyse des morceaux. Elle a commencé ; disponible dès que le premier lot est prêt.';

  @override
  String get shuffleSimilarityNoneInList => 'Aucun de ces morceaux n’est encore analysé.';

  @override
  String shuffleCoversList(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mélange les $count morceaux de $list',
      one: 'Mélange $count morceau de $list',
    );
    return '$_temp0';
  }

  @override
  String shuffleCoversLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mélange les $count morceaux',
      one: 'Mélange $count morceau',
    );
    return '$_temp0';
  }

  @override
  String get shuffleDone => 'Terminé';

  @override
  String get shuffleOn => 'Aléatoire activé';

  @override
  String get shuffleSimilarityOn => 'Aléatoire par ressemblance activé';

  @override
  String get shuffleOffSnack => 'Aléatoire désactivé · retour à l’ordre de la liste';

  @override
  String get shuffleOptions => 'Options';

  @override
  String shuffleSnackFromPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 de la playlist « $name »';
  }

  @override
  String shuffleSnackFromSmartPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 de la playlist intelligente « $name »';
  }

  @override
  String shuffleSnackFromMix(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 du mix « $name »';
  }

  @override
  String shuffleSnackFromAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 de l’album « $name »';
  }

  @override
  String shuffleSnackByArtist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 de $name';
  }

  @override
  String shuffleSnackFromFolder(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 du dossier « $name »';
  }

  @override
  String shuffleSnackFromStyle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 du style « $name »';
  }

  @override
  String shuffleSnackFromLanguage(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux chantés',
      one: '$count morceau chanté',
    );
    return '$_temp0 en $name';
  }

  @override
  String shuffleSnackFromFavourites(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 des favoris';
  }

  @override
  String shuffleSnackFromSearch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 de vos résultats de recherche';
  }

  @override
  String shuffleSnackFromRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 des écoutes récentes';
  }

  @override
  String shuffleSnackFromMostPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 des plus écoutés';
  }

  @override
  String shuffleSnackFromOther(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 de « $name »';
  }

  @override
  String shuffleSnackFromMood(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux tagués',
      one: '$count morceau tagué',
    );
    return '$_temp0 « $name »';
  }

  @override
  String shuffleSnackFromInstrument(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 avec $name';
  }

  @override
  String shuffleSnackFromProgression(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 avec la suite d’accords « $name »';
  }

  @override
  String shuffleSnackFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 de votre bibliothèque';
  }

  @override
  String shuffleSnackWholeLibrary(int count) {
    return 'les $count morceaux de votre bibliothèque';
  }

  @override
  String shuffleSnackRandom(String what) {
    return 'Aléatoire : $what';
  }

  @override
  String shuffleSnackSimilarity(String what) {
    return 'Aléatoire par ressemblance · $what';
  }

  @override
  String shuffleSnackTapAgain(String message) {
    return '$message · Touchez encore pour l’aléatoire par ressemblance';
  }

  @override
  String get shuffleSnackSimilarityExplained =>
      'Aléatoire par ressemblance · Chaque morceau ressemble au précédent.';

  @override
  String shuffleSnackSimilarityExplainedPartial(int analysed, int total) {
    return 'Aléatoire par ressemblance · Chaque morceau ressemble au précédent. $analysed sur $total sont analysés ; les autres suivent.';
  }

  @override
  String get shuffleTapHintTurnOn => 'activer l’aléatoire';

  @override
  String get shuffleTapHintNext => 'changer l’aléatoire';

  @override
  String get shuffleTapHintTurnOff => 'désactiver l’aléatoire';

  @override
  String get shuffleMoreWays => 'Autres façons de mélanger';

  @override
  String get shuffleRowOff => 'Aléatoire désactivé';

  @override
  String get shuffleRowOn => 'Aléatoire activé';

  @override
  String get shuffleRowSimilarityOn => 'Aléatoire par ressemblance activé';

  @override
  String get shuffleRowSimilarityDetail => 'Chaque morceau ressemble au précédent';

  @override
  String shuffleUpNextShuffled(String songs) {
    return '$songs · en aléatoire';
  }

  @override
  String shuffleUpNextShuffledBySimilarity(String songs) {
    return '$songs · aléatoire par ressemblance';
  }

  @override
  String get shuffleWholeLibrary => 'Toute la bibliothèque au hasard';

  @override
  String shuffleEmptyQueueHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '« Toute la bibliothèque au hasard » lit les $count morceaux au hasard.',
      one: '« Toute la bibliothèque au hasard » lit $count morceau au hasard.',
    );
    return '$_temp0';
  }

  @override
  String get shuffleEmptyQueueMoreLikeThisHint =>
      'Dans le même style ajoute des morceaux proches de celui-ci.';

  @override
  String get shuffleAiOffFallback =>
      'Fonctions d’IA désactivées : l’aléatoire par ressemblance devient un aléatoire simple';

  @override
  String tagFamilyFixTitle(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Mauvaise ambiance ?',
      'other': 'Mauvais instrument ?',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyShown => 'Affiché';

  @override
  String get tagFamilyNotShown => 'Non affiché';

  @override
  String tagFamilyMoodRule(int percent) {
    return 'Une ambiance s’affiche si l’IA est sûre à au moins $percent %. La plus forte des quatre premières s’affiche toujours. Un morceau à la fois Triste et Détendu n’affiche que Triste.';
  }

  @override
  String get tagFamilyTurnOnMoods => 'Activez toutes les ambiances qui conviennent';

  @override
  String get tagFixSaveMood => 'Enregistrer l’ambiance';

  @override
  String tagFamilyInstrumentRule(int rank, int percent) {
    return 'Un instrument s’affiche s’il fait partie des $rank que l’IA entend le plus, à $percent % ou plus.';
  }

  @override
  String tagFamilyRemovesTag(String tag) {
    return 'Retire $tag de ce morceau';
  }

  @override
  String get tagFamilyAddMissing => 'Ajouter un tag manquant';

  @override
  String tagFamilyAiSure(int percent) {
    return 'L’IA : sûre à $percent %';
  }

  @override
  String tagFamilyNoneDetail(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Aucune ambiance affichée',
      'other': 'Aucun instrument affiché',
    });
    return '$_temp0';
  }

  @override
  String tagFamilyRemoved(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Tags d’ambiance retirés',
      'other': 'Tags d’instrument retirés',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyNone => 'Aucun';

  @override
  String get songInfoInstrumentsLabel => 'Instruments';

  @override
  String songInfoTagChipLabel(String tag) {
    return '$tag. Faux ? Modifier';
  }

  @override
  String get songInfoAddInstrument => 'Ajouter un instrument';

  @override
  String get stylesMoodsAndInstruments => 'Ambiances et instruments';

  @override
  String get songInfoMoodSeparator => ' · ';

  @override
  String get songInfoInstrumentsWrongLabel => 'Instruments incorrects ? Modifier';

  @override
  String get songInfoNotTagged => 'Non tagué';

  @override
  String get songInfoNoStyle => 'Aucun style';

  @override
  String get songInfoNoLanguage => 'Aucune langue';

  @override
  String get songInfoLanguageNotShown => 'Non affichée';

  @override
  String songInfoLanguageHiddenHint(String language) {
    return 'Vous avez masqué $language. Réaffichez-la dans Bibliothèque › Styles.';
  }

  @override
  String get songInfoLanguageRemovedHint => 'Retirée quand vous l’avez marqué Instrumental';

  @override
  String songInfoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String songInfoRowWrongLabel(String label) {
    return '$label : faux ? Modifier';
  }

  @override
  String get songInfoLoudnessLabel => 'Volume sonore';

  @override
  String songInfoLoudnessValue(String loudness) {
    return '$loudness LUFS';
  }

  @override
  String get songInfoLoudnessNotMeasured => 'Pas encore mesuré';

  @override
  String get songInfoLoudnessCantMeasure => 'Impossible à mesurer';

  @override
  String get songInfoLoudnessFromTag => 'D’après le tag ReplayGain du fichier';

  @override
  String songInfoLoudnessDbLouder(String db) {
    return '$db dB plus fort';
  }

  @override
  String songInfoLoudnessDbQuieter(String db) {
    return '$db dB moins fort';
  }

  @override
  String songInfoLoudnessTarget(String target, String name) {
    return 'votre cible de $target LUFS ($name)';
  }

  @override
  String songInfoLoudnessTargetUnnamed(String target) {
    return 'votre cible de $target LUFS';
  }

  @override
  String songInfoLoudnessReaches(String change, String output, String target) {
    return 'L’égalisation du volume le rend $change sur $output, pour atteindre $target.';
  }

  @override
  String songInfoLoudnessMostAdded(String change, String output, String missing, String target) {
    return 'L’égalisation du volume le rend $change sur $output, le maximum que Suzu ajoute. Il reste $missing que $target.';
  }

  @override
  String songInfoLoudnessMostTaken(String change, String output, String missing, String target) {
    return 'L’égalisation du volume le rend $change sur $output, le maximum que Suzu retire. Il reste $missing que $target.';
  }

  @override
  String songInfoLoudnessOnTarget(String target) {
    return 'Déjà à $target : l’égalisation du volume le laisse tel quel.';
  }

  @override
  String songInfoLoudnessOff(String output) {
    return 'L’égalisation du volume est désactivée pour $output, ce morceau n’est pas modifié.';
  }

  @override
  String get songInfoLoudnessNextStart => 'Cela s’appliquera à la prochaine lecture du morceau.';

  @override
  String songInfoLoudnessUnknownUnchanged(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'Le morceau est peut-être silencieux, trop court ou abîmé :',
      'other': 'Suzu le mesure en l’analysant. D’ici là,',
    });
    return '$_temp0 l’égalisation du volume le laisse tel quel.';
  }

  @override
  String songInfoLoudnessUnknownChanged(String why, String change, String loudness) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'Le morceau est peut-être silencieux, trop court ou abîmé :',
      'other': 'Suzu le mesure en l’analysant. D’ici là,',
    });
    return '$_temp0 l’égalisation du volume le rend $change, comme s’il était à $loudness LUFS.';
  }

  @override
  String songInfoLoudnessUnknownOff(String why, String output) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'Le morceau est peut-être silencieux, trop court ou abîmé.',
      'other': 'Suzu le mesure en l’analysant.',
    });
    return '$_temp0 L’égalisation du volume est désactivée pour $output, ce morceau n’est pas modifié.';
  }

  @override
  String get songInfoLoudnessSoftening =>
      '« Adoucir les passages forts » baisse aussi ses passages forts.';

  @override
  String get songInfoLoudnessUnit => 'Le LUFS mesure le volume moyen perçu d’un morceau.';

  @override
  String get songInfoLoudnessScaleQuieter => 'Moins fort';

  @override
  String get songInfoLoudnessScaleLouder => 'Plus fort';

  @override
  String get songInfoLoudnessKeyFile => 'Le fichier';

  @override
  String get songInfoLoudnessKeyAfter => 'Après égalisation';

  @override
  String get songInfoLoudnessKeyTarget => 'Votre cible';

  @override
  String get songInfoLoudnessSettings => 'Réglages de l’égalisation du volume';

  @override
  String tagFixFamilyTagRemoved(String tag) {
    return '$tag retiré';
  }

  @override
  String tagFixFamilyTagAdded(String tag) {
    return '$tag ajouté';
  }

  @override
  String tagFixAiGuessAlsoRemovesLanguage(String language) {
    return 'L’estimation de l’IA. Retire aussi la langue ($language)';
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
      other: '$done sur $total morceaux analysés',
      one: '$done sur $total morceau analysé',
    );
    return '$_temp0';
  }

  @override
  String analysisStarting(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Début de l’analyse de $total morceaux',
      one: 'Début de l’analyse de $total morceau',
    );
    return '$_temp0';
  }

  @override
  String get analysisTimeLeftNotKnown => 'Calcul du temps restant';

  @override
  String get analysisTimeLeftUnderAMinute => 'Moins d’une minute restante';

  @override
  String analysisTimeLeftMinutes(int minutes) {
    return 'Environ $minutes min restantes';
  }

  @override
  String analysisTimeLeftHours(int hours) {
    return 'Environ $hours h restantes';
  }

  @override
  String analysisTimeLeftHoursMinutes(int hours, int minutes) {
    return 'Environ $hours h $minutes min restantes';
  }

  @override
  String get analysisWaitingForCharging => 'En pause · en attente de charge';

  @override
  String analysisSongsDone(int done, int total) {
    return 'Morceaux traités : $done sur $total';
  }

  @override
  String analysisSongsAnalysed(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done sur $total morceaux analysés',
      one: '$done sur $total morceau analysé',
    );
    return '$_temp0';
  }

  @override
  String get analysisStartNow => 'Lancer maintenant';

  @override
  String get analysisStartedNowSnack => 'Analyse en cours, sans attendre la charge';

  @override
  String settingsAiAllAnalysed(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Les $total morceaux sont analysés',
      one: '$total morceau analysé',
    );
    return '$_temp0';
  }

  @override
  String settingsAiNotRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$done sur $total morceaux analysés · à l’arrêt',
      zero: 'Non lancée',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStart => 'Lancer l’analyse des morceaux';

  @override
  String settingsAnalysisStartSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count morceaux pas encore analysés. Vous avez choisi « Pas maintenant » à l’installation.',
      one:
          '$count morceau pas encore analysé. Vous avez choisi « Pas maintenant » à l’installation.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStartButton => 'Lancer';

  @override
  String get settingsAnalysisStartsWhenCharging =>
      'L’analyse des morceaux commencera quand le téléphone chargera';

  @override
  String get settingsAnalysisStarted => 'Analyse des morceaux lancée';

  @override
  String get settingsAnalysisChargingOnly => 'Analyser seulement en charge';

  @override
  String get settingsAnalysisPause => 'Mettre l’analyse en pause';

  @override
  String get settingsAnalysisPauseButton => 'Pause';

  @override
  String get settingsAnalysisPaused => 'L’analyse des morceaux est en pause';

  @override
  String settingsAnalysisNotAnalysedYet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux pas encore analysés.',
      one: '$count morceau pas encore analysé.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisResume => 'Reprendre';

  @override
  String onboardingDoneAnalysingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'C’est prêt. Analyse de $count morceaux en arrière-plan.',
      one: 'C’est prêt. Analyse de $count morceau en arrière-plan.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingDoneAnalysing => 'C’est prêt. Analyse de vos morceaux en arrière-plan.';

  @override
  String get onboardingDoneWhenCharging =>
      'C’est prêt. L’analyse commencera quand le téléphone chargera.';

  @override
  String get onboardingDoneNotNow =>
      'C’est prêt. Lancez l’analyse quand vous voulez dans les paramètres.';

  @override
  String get speedPitchTitle => 'Vitesse et hauteur';

  @override
  String get speedPitchSubtitle => 'Pour ce morceau et les suivants, jusqu’à réinitialisation.';

  @override
  String speedPitchSetBySound(String what, String sound) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': '« $sound » fixe cette vitesse. Un changement ici modifie vos effets.',
      'pitch': '« $sound » fixe cette hauteur. Un changement ici modifie vos effets.',
      'other':
          '« $sound » fixe cette vitesse et cette hauteur. Un changement ici modifie vos effets.',
    });
    return '$_temp0';
  }

  @override
  String speedPitchSetByEffects(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': 'Vos effets fixent cette vitesse. Un changement ici les modifie.',
      'pitch': 'Vos effets fixent cette hauteur. Un changement ici les modifie.',
      'other': 'Vos effets fixent cette vitesse et cette hauteur. Un changement ici les modifie.',
    });
    return '$_temp0';
  }

  @override
  String get speedPitchSpeed => 'Vitesse';

  @override
  String get speedPitchPitch => 'Hauteur';

  @override
  String get speedPitchReset => 'Réinitialiser';

  @override
  String get speedPitchResetSpeed => 'Réinitialiser la vitesse';

  @override
  String get speedPitchResetPitch => 'Réinitialiser la hauteur';

  @override
  String get speedPitchFollowsSpeed => 'La hauteur suit la vitesse';

  @override
  String get speedPitchFollowsSpeedHint =>
      'Comme un disque : plus lent sonne plus grave, plus rapide plus aigu.';

  @override
  String get speedPitchFooter => 'La hauteur change la tonalité sans changer la vitesse.';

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
    return 'Vitesse et hauteur modifiées : $value. Ouvrir Vitesse et hauteur';
  }

  @override
  String get settingsGroupPlayback => 'Lecture';

  @override
  String get settingsBatteryHelper => 'La musique s’arrête en arrière-plan ?';

  @override
  String get settingsBatteryHelperSubtitle => 'Aide batterie : étapes pour Samsung, Xiaomi, Pixel';

  @override
  String get playbackRowTitle => 'Lecture';

  @override
  String get playbackRowSubtitle => 'Sans blanc, fondus, page de départ';

  @override
  String get playbackPageTitle => 'Lecture';

  @override
  String get playbackGroupBetweenSongs => 'Entre les morceaux';

  @override
  String get playbackGapless => 'Lecture sans blanc';

  @override
  String get playbackGaplessSubtitle =>
      'Aucun silence entre les pistes d’un album enchaîné, comme un concert';

  @override
  String get playbackSongFade => 'Fondu entre les morceaux';

  @override
  String get playbackSongFadeOff => 'Désactivé';

  @override
  String get playbackSongFadeShort => 'Court';

  @override
  String get playbackSongFadeLong => 'Long';

  @override
  String get playbackSongFadeOffSubtitle => 'Les morceaux s’enchaînent normalement.';

  @override
  String get playbackSongFadeShortSubtitle =>
      'La fin de chaque morceau s’efface puis le suivant monte, sur 2 secondes.';

  @override
  String get playbackSongFadeLongSubtitle =>
      'La fin de chaque morceau s’efface puis le suivant monte, sur 6 secondes.';

  @override
  String get playbackFadeOnPause => 'Fondu à la pause et à la lecture';

  @override
  String get playbackFadeOnPauseSubtitle =>
      'Le volume baisse et remonte en douceur, sans coupure nette';

  @override
  String get playbackGroupStartStop => 'Démarrage et arrêt';

  @override
  String get playbackStartPage => 'Ouvrir l’appli sur';

  @override
  String get playbackStartHome => 'Accueil';

  @override
  String get playbackStartLibrary => 'Bibliothèque';

  @override
  String get playbackStartLast => 'Dernière page';

  @override
  String playbackStartSnack(String page) {
    return 'La prochaine fois, l’appli s’ouvre sur $page';
  }

  @override
  String get playbackStartLastSnack =>
      'La prochaine fois, l’appli s’ouvre sur la page que vous quittiez';

  @override
  String get playbackResumeAfterCall => 'Reprendre après un appel';

  @override
  String get playbackResumeAfterCallSubtitle =>
      'La musique se met en pause pendant un appel puis reprend';

  @override
  String get playbackHeadphones => 'Lire au branchement des écouteurs';

  @override
  String get playbackHeadphonesSubtitle => 'Écouteurs filaires et USB';

  @override
  String get playbackGroupAdvanced => 'Avancé';

  @override
  String get playbackSkipSilence => 'Passer les silences';

  @override
  String get playbackSkipSilenceSubtitle =>
      'Passe les longs silences au début et à la fin des morceaux';

  @override
  String get batteryHelperTitle => 'Aide batterie';

  @override
  String get batteryHelperIntro =>
      'Certains téléphones ferment les applis en arrière-plan pour économiser la batterie, et la musique s’arrête écran éteint. Ces étapes laissent l’appli continuer.';

  @override
  String get batteryUseOptimisedTitle => 'Batterie : Optimisée';

  @override
  String get batteryUseOptimisedBody => 'Android peut arrêter la musique au bout d’un moment.';

  @override
  String get batteryUseUnrestrictedTitle => 'Batterie : Sans restriction';

  @override
  String get batteryUseUnrestrictedBody => 'Android n’arrêtera pas la musique.';

  @override
  String get batteryUseRestrictedTitle => 'Batterie : Restreinte';

  @override
  String get batteryUseRestrictedBody =>
      'Android arrête la musique quand l’appli est en arrière-plan. Choisissez « Sans restriction ».';

  @override
  String get batteryUseUnknownTitle => 'L’appli n’a pas pu vérifier l’usage de la batterie';

  @override
  String get batteryUseUnknownBody =>
      'Si la musique s’arrête écran éteint, suivez les étapes ci-dessous.';

  @override
  String get batteryOpenSettings => 'Ouvrir les réglages de batterie';

  @override
  String get batteryOpenSettingsFailed =>
      'Impossible d’ouvrir les réglages de batterie. Ouvrez Paramètres, puis Applications.';

  @override
  String get batteryStepsHeader => 'Étapes pour votre téléphone';

  @override
  String get batteryPhoneBrand => 'Marque du téléphone';

  @override
  String get batteryBrandSamsung => 'Samsung';

  @override
  String get batteryBrandXiaomi => 'Xiaomi';

  @override
  String get batteryBrandPixel => 'Pixel';

  @override
  String get batteryBrandOther => 'Autre';

  @override
  String batteryStepsSamsung(String app) {
    return 'Ouvrez Paramètres › Applications › $app › Batterie.\nChoisissez « Sans restriction ».\nOuvrez Paramètres › Batterie › Limites d’utilisation en arrière-plan.\nVérifiez que $app n’est pas dans « Applis en veille » ou « Applis en veille profonde ». Vous pouvez l’ajouter à « Applis jamais en veille ».';
  }

  @override
  String batteryStepsXiaomi(String app) {
    return 'Ouvrez Paramètres › Applications › Gérer les applications › $app.\nActivez « Démarrage automatique ».\nTouchez « Économiseur de batterie » et choisissez « Aucune restriction ».\nOuvrez les applis récentes, appuyez longuement sur $app et touchez le cadenas. Vider les applis récentes la laisse alors active.';
  }

  @override
  String batteryStepsPixel(String app) {
    return 'Ouvrez Paramètres › Applications › $app › Utilisation de la batterie par l’appli.\nChoisissez « Sans restriction ».';
  }

  @override
  String batteryStepsOther(String app) {
    return 'Ouvrez Paramètres › Applications › $app.\nTrouvez « Batterie » et choisissez « Sans restriction », « Aucune restriction » ou « Ne pas optimiser ».';
  }

  @override
  String get batteryNotePixel =>
      'Les Pixel arrêtent rarement la musique. Ne le faites que si cela arrive.';

  @override
  String get batteryNoteOther => 'dontkillmyapp.com donne les étapes pour la plupart des marques.';

  @override
  String get batteryCheckHeader => 'Vérifiez que ça marche';

  @override
  String get batteryCheckLockTitle => 'Lancez un morceau et verrouillez le téléphone';

  @override
  String get batteryCheckLockBody => 'Laissez-le 10 minutes. Si la musique joue encore, c’est bon.';

  @override
  String get batteryCheckSaverTitle => 'L’économiseur de batterie peut encore l’arrêter';

  @override
  String get batteryCheckSaverBody =>
      'Avec l’économiseur de batterie, certains téléphones arrêtent toutes les applis en arrière-plan.';

  @override
  String get batteryCredit =>
      'Étapes tirées de dontkillmyapp.com. Les noms des menus varient selon le téléphone et la version d’Android.';

  @override
  String get statsListening => 'Écoute';

  @override
  String get statsListeningTime => 'Temps d’écoute';

  @override
  String statsWeekAgo(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'Il y a $weeks semaines',
      one: 'La semaine dernière',
      zero: 'Cette semaine',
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
    return '$name : $time';
  }

  @override
  String statsTotalWeeks(int weeks, String biggest) {
    return 'Sur les $weeks dernières semaines. $biggest';
  }

  @override
  String statsBiggestWeek(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'Votre record date d’il y a $weeks semaines.',
      one: 'Votre record date de la semaine dernière.',
      zero: 'Votre record date de cette semaine.',
    );
    return '$_temp0';
  }

  @override
  String statsPerDay(String time) {
    return 'Environ $time par jour sur les 7 derniers jours.';
  }

  @override
  String get statsDaysChart => 'Temps d’écoute par jour';

  @override
  String get statsTimeOfDay => 'Moment de la journée';

  @override
  String statsBusiestHour(String time) {
    return 'votre heure la plus active, $time';
  }

  @override
  String get statsHoursChart => 'Temps d’écoute par heure de la journée';

  @override
  String statsUntil(String time, String end) {
    return '$time jusqu’à $end';
  }

  @override
  String statsHourRange(String start, String end) {
    return 'De $start à $end';
  }

  @override
  String get statsMornings => 'Vous écoutez surtout le matin.';

  @override
  String get statsAfternoons => 'Vous écoutez surtout l’après-midi.';

  @override
  String get statsEvenings => 'Vous écoutez surtout le soir.';

  @override
  String get statsLateNights => 'Vous écoutez surtout tard la nuit.';

  @override
  String get statsDayOfWeek => 'Jour de la semaine';

  @override
  String statsInWeeks(String time, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks semaines',
      one: 'les 7 derniers jours',
    );
    return '$time sur $_temp0';
  }

  @override
  String get statsWeekdaysChart => 'Temps d’écoute par jour de la semaine';

  @override
  String statsWeekdayShare(String day, int percent) {
    return 'Le $day seul représente $percent % de votre écoute.';
  }

  @override
  String get statsTopSong => 'Morceau le plus écouté';

  @override
  String statsTopSongPlays(int count, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vous l’avez écouté $count fois',
      one: 'Vous l’avez écouté $count fois',
    );
    return '$_temp0 en $weeks semaines.';
  }

  @override
  String get statsTopArtist => 'Artiste le plus écouté';

  @override
  String statsTopArtistPlays(String plays) {
    return '$plays.';
  }

  @override
  String statsTopArtistLead(String plays, int more, String artist) {
    return '$plays, $more de plus que $artist.';
  }

  @override
  String statsTopArtistTie(String plays, String artist) {
    return '$plays, autant que $artist.';
  }

  @override
  String get statsChooseCard => 'Choisir une carte';

  @override
  String statsCardOf(int number, int count) {
    return 'Carte $number sur $count';
  }

  @override
  String get statsListeningEmptyTitle =>
      'Les plus écoutés, artistes les plus écoutés, temps par semaine';

  @override
  String get statsListeningEmptyText => 'Le comptage commence à votre première écoute.';

  @override
  String get statsLoadError => 'Impossible de charger vos statistiques';

  @override
  String get statsYourLibrary => 'Votre bibliothèque';

  @override
  String statsSongsOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'morceaux sur ce téléphone',
      one: 'morceau sur ce téléphone',
    );
    return '$_temp0';
  }

  @override
  String get statsVocalsTitle => 'Chant et instrumental';

  @override
  String get statsWithVocals => 'avec chant';

  @override
  String get statsInstrumental => 'instrumentaux';

  @override
  String statsVocalsSplit(int vocals, int instrumental) {
    return '$vocals avec chant, $instrumental instrumentaux';
  }

  @override
  String get statsSoFar => 'Pour l’instant';

  @override
  String get statsTopStyles => 'Styles principaux';

  @override
  String get statsMoods => 'Ambiances';

  @override
  String get statsTopLanguages => 'Langues chantées principales';

  @override
  String get statsNoneAnalysed => 'Aucun morceau analysé pour l’instant.';

  @override
  String get statsNoneDetected => 'Rien de détecté dans vos morceaux.';

  @override
  String searchShowingResultsFor(String words) {
    return 'Résultats pour $words';
  }

  @override
  String get searchGroupLyrics => 'Paroles';

  @override
  String get searchLyricsSearching => 'Recherche dans les paroles…';

  @override
  String get searchLyricsNone => 'Aucune parole sur ce téléphone ne correspond';

  @override
  String searchLyricLine(String line) {
    return '« $line »';
  }

  @override
  String searchLyricSongAndTime(String title, String time) {
    return '$title · $time';
  }

  @override
  String get nowPlayingShowLyrics => 'Afficher les paroles';

  @override
  String get nowPlayingShowCover => 'Afficher la pochette';

  @override
  String get nowPlayingLyrics => 'Paroles';

  @override
  String get lyricsKaraoke => 'Karaoké';

  @override
  String get lyricsTranslation => 'Traduction';

  @override
  String get lyricsNone => 'Pas de paroles pour ce morceau';

  @override
  String get lyricsOnlineNote =>
      'Cherche les paroles sur LRCLIB quand un morceau n’en a pas. C’est la seule fonction qui utilise internet.';

  @override
  String get lyricsTurnOnOnline => 'Activer les paroles en ligne';

  @override
  String get lyricsOnlineOnSnack =>
      'Paroles en ligne activées. Seule la recherche de paroles utilise internet.';

  @override
  String get lyricsSearchesNote => 'Cherche sur LRCLIB par titre, artiste, album et durée.';

  @override
  String get lyricsFindOnline => 'Chercher les paroles en ligne';

  @override
  String get lyricsSearching => 'Recherche sur LRCLIB…';

  @override
  String get lyricsNotOnLrclib => 'LRCLIB n’a pas de paroles pour ce morceau';

  @override
  String get lyricsInstrumentalOnLrclib => 'LRCLIB indique que ce morceau est instrumental';

  @override
  String get lyricsSearchAgain => 'Chercher à nouveau';

  @override
  String get lyricsNoInternet =>
      'Pas de connexion internet. Il en faut une pour chercher les paroles';

  @override
  String get lyricsUnreachable => 'LRCLIB inaccessible. Réessayez plus tard';

  @override
  String get lyricsTryAgain => 'Réessayer';

  @override
  String get lyricsFromLrclib => 'Paroles de LRCLIB';

  @override
  String get lyricsFromLrclibUntimed => 'Paroles de LRCLIB · sans synchronisation';

  @override
  String get lyricsWrong => 'Mauvaises paroles';

  @override
  String get lyricsRemoved => 'Paroles retirées';

  @override
  String lyricsInstrumentalGap(String time) {
    return 'Instrumental, $time';
  }

  @override
  String get settingsGroupLyrics => 'Paroles';

  @override
  String get settingsLyricsOnline => 'Chercher les paroles en ligne';

  @override
  String get settingsLyricsOnlineOff => 'Désactivé';

  @override
  String get settingsLyricsTranslation => 'Afficher la traduction';

  @override
  String get settingsLyricsTranslationSubtitle =>
      'Une seconde ligne sous chaque ligne, si le fichier en contient une';

  @override
  String get settingsLyricsKaraoke => 'Karaoké (mot par mot)';

  @override
  String get settingsLyricsKaraokeSubtitle =>
      'Éclaire chaque mot chanté, si le fichier contient ce minutage';

  @override
  String get settingsLyricsFiles => 'Lire les fichiers de paroles';

  @override
  String get settingsLyricsFilesSubtitle =>
      'Choisissez une fois votre dossier de musique pour lire les fichiers .lrc à côté des morceaux';

  @override
  String get settingsCreditLrclib => 'Paroles de LRCLIB';

  @override
  String get settingsCreditLrclibText =>
      'Seulement si « Chercher les paroles en ligne » est activé';

  @override
  String get effectsTitle => 'EQ & FX';

  @override
  String get effectsSettingsSubtitle => 'Égaliseur, effets et casque';

  @override
  String effectsEqualizerSummary(String preset, String output) {
    return '$preset · $output';
  }

  @override
  String effectsPresetWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String get effectsBarTitle => 'Effets';

  @override
  String get effectsOff => 'Désactivé';

  @override
  String get effectsAllOff => 'Désactivés. Vous entendez l’original.';

  @override
  String effectsCountOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count effets actifs',
      one: '$count effet actif',
    );
    return '$_temp0';
  }

  @override
  String get effectsHint => 'Touchez une tuile pour l’activer. Faites-la glisser pour doser.';

  @override
  String get effectsYourSounds => 'Vos sons';

  @override
  String get effectsEditSounds => 'Modifier';

  @override
  String get effectsEditSoundsDone => 'Terminé';

  @override
  String effectsChangedSound(String sound) {
    return '$sound, modifié';
  }

  @override
  String get effectsSave => 'Enregistrer';

  @override
  String get effectsSaveLabel => 'Enregistrer comme votre son';

  @override
  String effectsSavedLabel(String sound) {
    return 'Enregistré : $sound';
  }

  @override
  String get effectsSaveSound => 'Enregistrer le son';

  @override
  String get effectsCopySound => 'Copier le son';

  @override
  String get effectsCopy => 'Copier';

  @override
  String effectsCopyLabel(String sound) {
    return 'Copier $sound comme votre son';
  }

  @override
  String effectsCopyTitle(String sound) {
    return 'Copier « $sound »';
  }

  @override
  String get effectsSaveChangesTitle => 'Enregistrer vos changements';

  @override
  String get effectsSaveNewTitle => 'Enregistrer comme votre son';

  @override
  String effectsCopyNote(String sound) {
    return '« $sound » reste tel quel. La copie est à vous : modifiez-la, renommez-la ou supprimez-la.';
  }

  @override
  String effectsSaveNewNote(String sound) {
    return '« $sound » reste tel quel. Vos changements forment un nouveau son.';
  }

  @override
  String get effectsAddSound => 'Ajouter votre son';

  @override
  String get effectsMakeSoundTitle => 'Créez votre son';

  @override
  String get effectsMakeSoundNote =>
      'Réglez ci-dessous une vitesse, une hauteur ou un effet. Vos réglages s’affichent ici, prêts à enregistrer.';

  @override
  String get effectsNothingYet => 'Rien pour l’instant';

  @override
  String get effectsNothingSet => 'Réglez d’abord une vitesse, une hauteur ou un effet.';

  @override
  String effectsSaveInto(String sound) {
    return 'Enregistrer dans « $sound »';
  }

  @override
  String effectsSaveIntoHint(String sound) {
    return 'Remplace le contenu de « $sound ».';
  }

  @override
  String get effectsSaveAsNew => 'Enregistrer comme nouveau son';

  @override
  String effectsSaveAsNewHint(String sound) {
    return '« $sound » reste comme avant.';
  }

  @override
  String get effectsSoundName => 'Nom';

  @override
  String effectsNameCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get effectsNameEmpty => 'Saisissez d’abord un nom.';

  @override
  String effectsNameTaken(String sound) {
    return 'Vous avez déjà un son nommé « $sound ».';
  }

  @override
  String effectsNameReadyMade(String sound) {
    return '« $sound » est un son prêt à l’emploi. Choisissez un autre nom.';
  }

  @override
  String effectsNameLongest(int most) {
    return 'Les noms font $most caractères au maximum.';
  }

  @override
  String get effectsMySound => 'Mon son';

  @override
  String effectsMyCopy(String sound) {
    return 'Mon $sound';
  }

  @override
  String effectsNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get effectsInThisSound => 'Dans ce son';

  @override
  String get effectsKnobOn => 'activé';

  @override
  String get effectsKnobOff => 'désactivé';

  @override
  String get effectsEqualizerNotSaved =>
      'L’égaliseur n’est pas enregistré. Chaque sortie garde le sien.';

  @override
  String get effectsCancel => 'Annuler';

  @override
  String get effectsSaveCopy => 'Enregistrer la copie';

  @override
  String effectsSoundSaved(String sound) {
    return '« $sound » enregistré';
  }

  @override
  String effectsChangesSaved(String sound) {
    return 'Changements de « $sound » enregistrés';
  }

  @override
  String effectsChangesCleared(String sound) {
    return 'Changements de « $sound » effacés';
  }

  @override
  String get effectsOwnCleared => 'Vos effets effacés';

  @override
  String get effectsRename => 'Renommer';

  @override
  String effectsRenameLabel(String sound) {
    return 'Renommer « $sound »';
  }

  @override
  String effectsDeleteLabel(String sound) {
    return 'Supprimer « $sound »';
  }

  @override
  String effectsSoundRenamed(String sound) {
    return 'Renommé « $sound »';
  }

  @override
  String effectsSoundDeleted(String sound) {
    return '« $sound » supprimé';
  }

  @override
  String effectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count effets',
      one: '$count effet',
    );
    return '$_temp0';
  }

  @override
  String get effectsReadyMade => 'Prêts à l’emploi';

  @override
  String get effectsSlowedReverb => 'Ralenti + réverb';

  @override
  String get effectsSingAlong => 'Chanter avec';

  @override
  String get effectsNightcore => 'Nightcore';

  @override
  String get effectsVaporwave => 'Vaporwave';

  @override
  String get effectsOldRadio => 'Vieille radio';

  @override
  String get effectsDreamy => 'Rêveur';

  @override
  String get effectsCathedral => 'Cathédrale';

  @override
  String effectsSpeedOn(String speed) {
    return 'Vitesse $speed';
  }

  @override
  String effectsPitchOn(String pitch) {
    return 'Hauteur $pitch';
  }

  @override
  String effectsOwnSpeedPlaying(String speed) {
    return 'Lecture à votre vitesse $speed. Déplacez un curseur pour l’inclure au son.';
  }

  @override
  String effectsOwnPitchPlaying(String pitch) {
    return 'Lecture à votre hauteur $pitch. Déplacez un curseur pour l’inclure au son.';
  }

  @override
  String effectsOwnSpeedPitchPlaying(String speed, String pitch) {
    return 'Lecture à votre vitesse $speed et hauteur $pitch. Déplacez un curseur pour les inclure au son.';
  }

  @override
  String get effectsSetSpeedFirst => 'Réglez d’abord une vitesse.';

  @override
  String get effectsReverb => 'Réverb';

  @override
  String get effectsDelay => 'Delay';

  @override
  String get effectsChorus => 'Chorus';

  @override
  String get effectsFlanger => 'Flanger';

  @override
  String get effectsLofi => 'Lo-fi';

  @override
  String get effectsLowerVocals => 'Atténuer la voix';

  @override
  String get effectsStereoWidth => 'Largeur stéréo';

  @override
  String get effectsCompressor => 'Compresseur';

  @override
  String get effectsEightD => '8D';

  @override
  String get effectsFilter => 'Filtre';

  @override
  String get effectsPhaser => 'Phaser';

  @override
  String get effectsRoomLabel => 'Type de salle';

  @override
  String get effectsSmallRoom => 'Petite salle';

  @override
  String get effectsStage => 'Scène';

  @override
  String get effectsHall => 'Grande salle';

  @override
  String effectsPercent(int amount) {
    return '$amount %';
  }

  @override
  String effectsWider(int amount) {
    return '$amount % plus large';
  }

  @override
  String effectsNarrower(int amount) {
    return '$amount % plus étroit';
  }

  @override
  String get effectsOriginalWidth => 'Original';

  @override
  String get effectsTileOnHint => 'activer';

  @override
  String get effectsTileOffHint => 'désactiver';

  @override
  String effectsOwnSettings(String amount) {
    return '$amount, réglages personnalisés';
  }

  @override
  String get effectsMono =>
      'Ce morceau est mono. La largeur stéréo ne le change pas, et Atténuer la voix agit peu.';

  @override
  String get effectsStay =>
      'Les effets restent actifs pour tous les morceaux et sorties jusqu’à désactivation.';

  @override
  String get effectsBadge => 'FX';

  @override
  String effectsBadgeLabel(String names) {
    return 'Effets actifs : $names. Ouvrir les effets';
  }

  @override
  String effectsSettingsOf(String effect) {
    return 'Réglages : $effect';
  }

  @override
  String effectsSettingsChanged(String effect) {
    return 'Réglages : $effect, modifiés';
  }

  @override
  String get effectsStandardSound => 'Son standard';

  @override
  String get effectsReverbSettingsNote =>
      'Petite salle, Scène et Grande salle ont chacune leurs réglages.';

  @override
  String effectsSetBy(String sound) {
    return 'Réglé par $sound.';
  }

  @override
  String get effectsLofiSettingsNote => 'La quantité sur la tuile les fait tous varier.';

  @override
  String get effectsDecay => 'Déclin';

  @override
  String get effectsDecayHint =>
      'Durée d’extinction de la réverb : espace plus petit ou plus grand.';

  @override
  String get effectsPreDelay => 'Pré-délai';

  @override
  String get effectsPreDelayHint => 'Retarde la réverb, pour garder l’original plus clair.';

  @override
  String get effectsHighCut => 'Coupe-haut';

  @override
  String get effectsSize => 'Taille';

  @override
  String get effectsTime => 'Temps';

  @override
  String get effectsTimeHint =>
      'Temps entre les échos, en temps musicaux, calé sur le BPM du morceau.';

  @override
  String get effectsFeedback => 'Réinjection';

  @override
  String get effectsPingPong => 'Ping-pong';

  @override
  String get effectsPingPongHint => 'Alterne les échos entre gauche et droite.';

  @override
  String get effectsTone => 'Tonalité du son';

  @override
  String get effectsRate => 'Vitesse';

  @override
  String get effectsDepth => 'Profondeur';

  @override
  String get effectsLowPass => 'Passe-bas';

  @override
  String get effectsWowFlutter => 'Pleurage';

  @override
  String get effectsDrive => 'Drive';

  @override
  String get effectsCrackle => 'Craquements de vinyle';

  @override
  String get effectsCrackleHint => 'Ajoute des clics et des craquements aléatoires.';

  @override
  String get effectsLowPassHint => 'Coupe les aigus, pour un son plus sombre et étouffé.';

  @override
  String get effectsWowFlutterHint => 'Fait onduler la hauteur, les notes se désaccordent un peu.';

  @override
  String get effectsDriveHint =>
      'Ajoute de la distorsion harmonique, pour un son plus chaud et granuleux.';

  @override
  String get effectsHissHint => 'Ajoute un souffle aigu constant sous la musique.';

  @override
  String get effectsHighCutHint => 'Coupe les aigus de la réverb.';

  @override
  String get effectsSizeHint => 'Règle la taille de la salle : les réflexions s’espacent.';

  @override
  String get effectsFeedbackHint => 'Réinjecte chaque écho : plus de répétitions.';

  @override
  String get effectsToneHint => 'Filtre les échos, du plus sombre au plus brillant.';

  @override
  String get effectsChorusRateHint => 'Vitesse de la modulation de hauteur.';

  @override
  String get effectsChorusDepthHint => 'Quantité de modulation : la copie se désaccorde plus.';

  @override
  String get effectsFlangerRateHint => 'Vitesse du balayage.';

  @override
  String get effectsFlangerDepthHint => 'Étendue du balayage.';

  @override
  String get effectsFlangerFeedbackHint => 'Réinjecte le balayage, pour un son plus métallique.';

  @override
  String get effectsCutHint => 'De combien le centre est atténué, en dB.';

  @override
  String get effectsHiss => 'Souffle de bande';

  @override
  String get effectsBand => 'Bande';

  @override
  String get effectsBandHint =>
      'Plage de fréquences retirée au centre. Étroite garde plus d’instruments ; large retire plus de voix.';

  @override
  String get effectsBandNarrow => 'Étroite';

  @override
  String get effectsBandNormal => 'Normale';

  @override
  String get effectsBandWide => 'Large';

  @override
  String get effectsCut => 'Atténuation';

  @override
  String get effectsMonoBass => 'Basses en mono';

  @override
  String get effectsMonoBassHint =>
      'Garde en mono les fréquences sous ce seuil, pour des basses nettes.';

  @override
  String get effectsThreshold => 'Seuil';

  @override
  String get effectsThresholdHint =>
      'Niveau au-delà duquel les passages forts sont baissés : un seuil bas lisse davantage.';

  @override
  String get effectsRatio => 'Ratio';

  @override
  String get effectsRatioHint =>
      'Force de la baisse des passages forts. À 4:1, 4 dB au-dessus du seuil ressortent à 1 dB.';

  @override
  String effectsRatioValue(String value) {
    return '$value:1';
  }

  @override
  String get effectsAttack => 'Attaque';

  @override
  String get effectsAttackHint =>
      'Rapidité pour baisser un son fort : une attaque lente laisse passer les coups de batterie.';

  @override
  String get effectsRelease => 'Relâchement';

  @override
  String get effectsReleaseHint => 'Rapidité pour relâcher après un son fort.';

  @override
  String get effectsCompressorSettingsNote =>
      'La quantité sur la tuile le mélange à l’original. Le gain de compensation est automatique, le volume reste proche.';

  @override
  String get effectsEightDRateHint =>
      'Vitesse de rotation autour de la tête. À 0,1 Hz, un tour dure 10 s.';

  @override
  String get effectsEightDSync => 'Caler sur le tempo';

  @override
  String get effectsEightDSyncHint =>
      'Arrondit la vitesse pour que chaque tour dure un nombre entier de mesures.';

  @override
  String get effectsEightDSettingsNote =>
      'La quantité sur la tuile règle jusqu’où le son tourne autour de la tête. Mieux au casque.';

  @override
  String get effectsFilterType => 'Type';

  @override
  String get effectsFilterTypeHint =>
      'Passe-bas coupe les aigus, passe-haut les graves, passe-bande ne garde que le milieu.';

  @override
  String get effectsHighPass => 'Passe-haut';

  @override
  String get effectsBandPass => 'Passe-bande';

  @override
  String get effectsResonance => 'Résonance';

  @override
  String get effectsResonanceHint =>
      'Renforce les fréquences à la coupure, pour un son plus incisif.';

  @override
  String get effectsFilterSettingsNote =>
      'La quantité sur la tuile déplace la coupure : plus on monte, plus on coupe.';

  @override
  String effectsAbove(String frequency) {
    return 'Au-dessus de $frequency';
  }

  @override
  String effectsFrequencyRange(String low, String high) {
    return '$low–$high';
  }

  @override
  String get effectsPhaserRateHint => 'Vitesse du balayage.';

  @override
  String get effectsPhaserDepthHint => 'Étendue du balayage.';

  @override
  String get effectsPhaserFeedbackHint => 'Réinjecte le balayage, le tourbillon résonne davantage.';

  @override
  String get effectsStages => 'Étages';

  @override
  String get effectsStagesHint => 'Nombre de creux dans le balayage : plus d’étages, plus profond.';

  @override
  String get effectsBeatQuarter => '¼ de temps';

  @override
  String get effectsBeatHalf => '½ temps';

  @override
  String get effectsBeatThreeQuarters => '¾ de temps';

  @override
  String get effectsBeatOne => '1 temps';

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
    return 'Sous $frequency';
  }

  @override
  String get effectsNone => 'Aucun';

  @override
  String get effectsEndDark => 'Sombre';

  @override
  String get effectsEndBright => 'Brillant';

  @override
  String get effectsEndSmall => 'Petite';

  @override
  String get effectsEndBig => 'Grande';

  @override
  String get effectsEndOneEcho => 'Un écho';

  @override
  String get effectsEndManyEchoes => 'Beaucoup d’échos';

  @override
  String get effectsEndSlow => 'Lent';

  @override
  String get effectsEndFast => 'Rapide';

  @override
  String get effectsEndLight => 'Légère';

  @override
  String get effectsEndDeep => 'Profonde';

  @override
  String get effectsEndSoft => 'Doux';

  @override
  String get effectsEndMetallic => 'Métallique';

  @override
  String get effectsEndClear => 'Clair';

  @override
  String get effectsEndDull => 'Sourd';

  @override
  String get effectsEndSteady => 'Stable';

  @override
  String get effectsEndWobbly => 'Ondulant';

  @override
  String get effectsEndClean => 'Propre';

  @override
  String get effectsEndWarm => 'Chaud';

  @override
  String get effectsEndALot => 'Beaucoup';

  @override
  String get effectsEndGentle => 'Doux';

  @override
  String get effectsEndHard => 'Fort';

  @override
  String get effectsEndSmooth => 'Lisse';

  @override
  String get effectsEndRinging => 'Résonant';

  @override
  String get effectsEndSharp => 'Incisif';

  @override
  String get soundTitle => 'Égaliseur';

  @override
  String soundPlayingOn(String output) {
    return 'Lecture sur : $output';
  }

  @override
  String get soundOutputPhone => 'Haut-parleur';

  @override
  String get soundOutputWired => 'Filaire';

  @override
  String get soundOutputUsb => 'USB';

  @override
  String get soundOutputsLabel => 'Sortie à modifier';

  @override
  String get soundChipPlayingNow => 'Lecture en cours';

  @override
  String get soundChipNotPlaying => 'Utilise ses propres réglages une fois connecté';

  @override
  String get soundChipOptions => 'Afficher les options';

  @override
  String get soundNoteApplies => 'Les changements s’appliquent tout de suite.';

  @override
  String soundNoteNewDevice(String output) {
    return '$output est nouveau, les réglages sont plats. Les changements s’appliquent tout de suite.';
  }

  @override
  String soundNoteNotConnected(String output) {
    return '$output n’est pas connecté. Il utilise ses réglages une fois connecté.';
  }

  @override
  String soundNoteNotConnectedBluetooth(String output) {
    return '$output (Bluetooth) n’est pas connecté. Il utilise ses réglages une fois connecté.';
  }

  @override
  String get soundViewLabel => 'Vue de l’égaliseur';

  @override
  String get soundViewSimple => 'Simple';

  @override
  String get soundViewAdvanced => 'Avancé';

  @override
  String get soundEqualizer => 'Égaliseur';

  @override
  String soundEqOn(String preset) {
    return 'Activé · $preset';
  }

  @override
  String soundEqOnWithAutoEq(String preset) {
    return 'Activé · $preset + AutoEq';
  }

  @override
  String get soundEqOff => 'Désactivé · son inchangé';

  @override
  String get soundPresetsLabel => 'Préréglages';

  @override
  String get soundPresetFlat => 'Plat';

  @override
  String get soundPresetBass => 'Basses renforcées';

  @override
  String get soundPresetVocal => 'Voix';

  @override
  String get soundPresetTreble => 'Aigus renforcés';

  @override
  String get soundPresetClassical => 'Classique';

  @override
  String get soundPresetNight => 'Nuit';

  @override
  String get soundPresetCustom => 'Personnalisé';

  @override
  String soundPresetReplacedCustom(String preset) {
    return '$preset a remplacé vos points Personnalisé.';
  }

  @override
  String get soundSourceResponse => 'Réponse';

  @override
  String soundSourceParametric(int count, int max) {
    return 'Paramétrique · $count points sur $max';
  }

  @override
  String soundAutoEqChip(String model, String source) {
    return 'AutoEq · $model ($source)';
  }

  @override
  String get soundAutoEqRemove => 'Retirer';

  @override
  String get soundBass => 'Graves';

  @override
  String get soundTreble => 'Aigus';

  @override
  String get soundPreamp => 'Préampli';

  @override
  String get soundPreampAuto => 'Auto';

  @override
  String soundDbValue(String value) {
    return '$value dB';
  }

  @override
  String get soundPreampCaption =>
      'Le préampli baisse tout le son pour laisser de la marge aux renforts. Auto le règle pour vous.';

  @override
  String soundPointHint(int max) {
    return 'Touchez le graphique pour ajouter un point (jusqu’à $max). Faites-le glisser pour le déplacer. Pincez pour l’élargir ou l’affiner.';
  }

  @override
  String soundPointSummary(String frequency, String gain, String q) {
    return '$frequency · $gain · Q $q';
  }

  @override
  String soundPointLabel(int number, String summary) {
    return 'Point $number : $summary';
  }

  @override
  String soundRemovePoint(int number) {
    return 'Retirer le point $number';
  }

  @override
  String get soundWidth => 'Largeur (Q)';

  @override
  String get soundWidthWide => 'Large';

  @override
  String get soundWidthNarrow => 'Étroit';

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
  String get soundDistortsAbove => 'Distorsion au-dessus';

  @override
  String get soundHeadroom => 'Marge';

  @override
  String soundPointTooltip(String frequency, String gain) {
    return '$frequency · $gain';
  }

  @override
  String soundPinchWider(String q) {
    return 'Q $q · plus large';
  }

  @override
  String soundPinchNarrower(String q) {
    return 'Q $q · plus étroit';
  }

  @override
  String get soundReleaseToRemove => 'Relâchez pour retirer';

  @override
  String soundMaxPoints(int max) {
    return '$max points au maximum. Retirez-en un pour en ajouter.';
  }

  @override
  String get soundPointRemoved => 'Point retiré';

  @override
  String get soundClipTitle => 'Certains morceaux peuvent saturer.';

  @override
  String soundClipBody(String amount) {
    return 'Le limiteur rattrapera les crêtes, ou baissez le préampli de $amount dB.';
  }

  @override
  String get soundLowerPreamp => 'Baisser le préampli';

  @override
  String soundPreampLowered(String value) {
    return 'Préampli baissé à $value dB';
  }

  @override
  String get soundFindHeadphones => 'Trouver votre casque';

  @override
  String get soundFindHeadphonesSubtitle =>
      'AutoEq corrige le son de votre modèle. Fonctionne hors connexion.';

  @override
  String get soundAutoEqSpeakerNote => 'Pour les casques seulement, pas le haut-parleur.';

  @override
  String get soundHeadphoneCorrection => 'Correction du casque';

  @override
  String get soundCorrectionRemoved => 'Correction du casque retirée';

  @override
  String soundAutoEqOn(String output, String model) {
    return 'AutoEq activé pour $output : $model';
  }

  @override
  String get soundLevelling => 'Égalisation du volume';

  @override
  String get soundLevellingSubtitle => 'Lit les morceaux faibles et forts à un volume proche';

  @override
  String get soundTarget => 'Cible';

  @override
  String get soundTargetLabel => 'Volume cible';

  @override
  String get soundTargetQuiet => 'Faible';

  @override
  String get soundTargetNormal => 'Normal';

  @override
  String get soundTargetLoud => 'Fort';

  @override
  String get soundTargetCaption => 'Le LUFS mesure le volume moyen perçu d’un morceau.';

  @override
  String get soundSoftening => 'Adoucir les passages forts';

  @override
  String get soundSofteningSubtitle => 'Lisse aussi les passages forts dans un morceau';

  @override
  String get soundFooter => 'Les réglages sont gardés séparément pour chaque sortie.';

  @override
  String get soundResetOutput => 'Réinitialiser cette sortie';

  @override
  String soundResetDone(String output) {
    return '$output a retrouvé son son par défaut';
  }

  @override
  String get soundForgetHint => 'Appui long sur un appareil Bluetooth pour l’oublier.';

  @override
  String get soundForgetDevice => 'Oublier cet appareil';

  @override
  String soundForgot(String output) {
    return '$output et ses réglages oubliés';
  }

  @override
  String soundForgetRefused(String output) {
    return '$output est en cours d’écoute, impossible de l’oublier.';
  }

  @override
  String soundNewDevice(String output) {
    return '$output connecté. Ses réglages sont à plat et lui sont propres.';
  }

  @override
  String get soundCopySettings => 'Copier les réglages';

  @override
  String soundCopyTitle(String output) {
    return 'Copier les réglages vers $output';
  }

  @override
  String get soundCopySubtitle =>
      'Égaliseur, correction du casque et égalisation du volume. Modifiables ensuite.';

  @override
  String get soundCopyEqOff => 'Égaliseur désactivé';

  @override
  String soundCopyWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String soundCopyWithLevelling(String sound, String target) {
    return '$sound · Égalisation $target';
  }

  @override
  String soundCopied(String from, String to) {
    return 'Réglages de $from copiés vers $to';
  }

  @override
  String get soundSettingsLevelling => 'Égalisation du volume';

  @override
  String get soundSettingsLevellingSubtitle =>
      'Lit les morceaux faibles et forts à un volume proche';

  @override
  String get soundSettingsGroup => 'Son';

  @override
  String autoEqSubtitle(String output) {
    return 'Corrige le son de votre casque pour $output. Mesures du projet AutoEq.';
  }

  @override
  String get autoEqSearchHint => 'Modèle de casque, ex. HD 600';

  @override
  String get autoEqSearchLabel => 'Chercher un modèle de casque';

  @override
  String get autoEqPopular => 'Modèles populaires';

  @override
  String get autoEqResults => 'Résultats';

  @override
  String autoEqRowSubtitle(String fit, String source, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filtres',
      one: '$count filtre',
    );
    return '$fit · mesuré par $source · $_temp0';
  }

  @override
  String get autoEqFitOverEar => 'Circum-aural';

  @override
  String get autoEqFitInEar => 'Intra-auriculaire';

  @override
  String get autoEqFitEarbud => 'Écouteur bouton';

  @override
  String get autoEqApplied => 'Actif';

  @override
  String autoEqNoMatch(String query) {
    return 'Aucun casque ne correspond à « $query »';
  }

  @override
  String get autoEqNoMatchHint => 'Vérifiez l’orthographe ou cherchez la marque.';

  @override
  String autoEqShowingFirst(int count) {
    return 'Les $count premiers affichés. Saisissez pour affiner.';
  }

  @override
  String get autoEqLoading => 'Chargement des modèles de casque';

  @override
  String get autoEqLoadFailed => 'Impossible de charger la liste des casques';

  @override
  String get autoEqCredit =>
      'AutoEq de Jaakko Pasanen (licence MIT). Mesures d’oratory1990, de crinacle et d’autres testeurs.';

  @override
  String get playlistImportMenu => 'Importer une playlist';

  @override
  String playlistImportedTitle(String name) {
    return '« $name » importée';
  }

  @override
  String playlistImportSummaryMissing(int found, int total, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total morceaux',
      one: '$total morceau',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing morceaux absents',
      one: '$missing morceau absent',
    );
    return '$found sur $_temp0 trouvés. $_temp1 de ce téléphone.';
  }

  @override
  String playlistImportSummaryAllFound(int found, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total morceaux',
      one: '$total morceau',
    );
    String _temp1 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Ils sont tous',
      one: 'Il est',
    );
    return '$found sur $_temp0 trouvés. $_temp1 sur ce téléphone.';
  }

  @override
  String playlistImportNameClash(String baseName, String name) {
    return 'Vous avez déjà une playlist « $baseName », celle-ci s’appelle donc « $name ».';
  }

  @override
  String get playlistImportRename => 'Renommer';

  @override
  String get playlistImportMissingHeader => 'Absents de ce téléphone';

  @override
  String playlistImportMissingNoteMade(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: 'Ils sont exclus de la playlist. Copiez-les',
      one: 'Il est exclu de la playlist. Copiez-le',
    );
    return '$_temp0 dans votre dossier Music, puis réimportez le fichier.';
  }

  @override
  String playlistImportMissingNoteNothing(int missing) {
    String _temp0 = intl.Intl.pluralLogic(missing, locale: localeName, other: 'les', one: 'le');
    return 'Copiez-$_temp0 dans votre dossier Music, puis réimportez le fichier.';
  }

  @override
  String get playlistImportNothingTitle => 'Rien d’importé';

  @override
  String playlistImportNothingSummary(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Aucun des $total morceaux de « $name » n’est sur ce téléphone.',
      one: 'Le seul morceau de « $name » n’est pas sur ce téléphone.',
    );
    return '$_temp0';
  }

  @override
  String playlistImportUnreadableTitle(String fileName) {
    return 'Impossible de lire « $fileName »';
  }

  @override
  String get playlistImportUnreadableSummary =>
      'Le fichier est peut-être abîmé ou vide. Aucune playlist créée.';

  @override
  String get playlistImportDone => 'Terminé';

  @override
  String get playlistImportOpen => 'Ouvrir la playlist';

  @override
  String get playlistImportOk => 'OK';

  @override
  String playlistImportNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get playlistImportFallbackName => 'Playlist';

  @override
  String get playlistImportFailed => 'Impossible d’importer la playlist.';

  @override
  String get playlistImportTryAgain => 'Réessayer';

  @override
  String get backupSettingsGroup => 'Sauvegarde';

  @override
  String get backupSettingsRowTitle => 'Sauvegarder playlists et paramètres';

  @override
  String get backupSettingsRowSubtitle => 'Dans un dossier visible';

  @override
  String get backupSettingsRowFailed => 'La dernière sauvegarde a échoué. Touchez pour corriger.';

  @override
  String get backupRestoreRowTitle => 'Restaurer une sauvegarde';

  @override
  String get backupPageTitle => 'Sauvegarde';

  @override
  String get backupStatusSafeTitle => 'Vos playlists et paramètres sont sauvegardés';

  @override
  String get backupStatusOffTitle => 'La sauvegarde automatique est désactivée';

  @override
  String backupStatusLastBody(String when, String folder) {
    return 'Dernière sauvegarde : $when. Les fichiers sont dans « $folder », visibles par tout gestionnaire de fichiers.';
  }

  @override
  String get backupStatusNoneTitle => 'Aucune sauvegarde';

  @override
  String get backupStatusNoneAutoBody =>
      'L’appli fait la première d’elle-même dès que vous avez une playlist, un favori ou une note.';

  @override
  String get backupStatusNoneNoFolderBody =>
      'Choisissez d’abord un dossier sur ce téléphone. Vos sauvegardes y seront enregistrées.';

  @override
  String get backupStatusNoneOffBody =>
      'La sauvegarde automatique est désactivée. Faites-en une pour protéger vos playlists et paramètres.';

  @override
  String get backupStatusFailedTitle => 'La dernière sauvegarde a échoué';

  @override
  String backupStatusFailedBody(String folder) {
    return 'Échec de la sauvegarde. L’appli ne peut pas écrire dans « $folder ». Le dossier a peut-être été supprimé ou la carte SD retirée. Vos playlists et paramètres sur ce téléphone sont intacts.';
  }

  @override
  String get backupChooseFolder => 'Choisir un dossier';

  @override
  String get backupTryAgain => 'Réessayer';

  @override
  String get backupNow => 'Sauvegarder maintenant';

  @override
  String get backupNowBusy => 'Sauvegarde…';

  @override
  String get backupAutoHeader => 'Sauvegarde automatique';

  @override
  String get backupAutoSwitch => 'Sauvegarder automatiquement';

  @override
  String backupAutoDailySubtitle(int count) {
    return 'Une fois par jour, même appli fermée. Les $count dernières sauvegardes sont gardées.';
  }

  @override
  String backupAutoWeeklySubtitle(int count) {
    return 'Une fois par semaine, même appli fermée. Les $count dernières sauvegardes sont gardées.';
  }

  @override
  String get backupAutoOffSubtitle => 'Désactivé. Utilisez « Sauvegarder maintenant ».';

  @override
  String get backupAutoNoFolderSubtitle => 'Démarre quand vous choisissez un dossier';

  @override
  String get backupAutoOffNoFolderSubtitle => 'Désactivé';

  @override
  String get backupHowOften => 'Fréquence';

  @override
  String get backupEveryDay => 'Chaque jour';

  @override
  String get backupEveryWeek => 'Chaque semaine';

  @override
  String get backupFolderSubtitle => 'Dossier de sauvegarde';

  @override
  String get backupFolderCantSave => 'Écriture impossible ici';

  @override
  String get backupFolderNone => 'Aucun dossier choisi';

  @override
  String get backupFolderChange => 'Changer';

  @override
  String get backupFolderChoose => 'Choisir';

  @override
  String get backupHoldsHeader => 'Contenu d’une sauvegarde';

  @override
  String get backupHoldsPlaylists => 'Playlists';

  @override
  String get backupHoldsFavourites => 'Favoris';

  @override
  String get backupHoldsRatings => 'Notes';

  @override
  String get backupHoldsTagFixes => 'Corrections de tags';

  @override
  String get backupHoldsAnalysis => 'Analyse des morceaux';

  @override
  String backupAnalysisSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0';
  }

  @override
  String get backupAnalysisNone => 'Aucune pour l’instant';

  @override
  String get backupAnalysisAddedNote => 'Ajoutée aux morceaux pas encore analysés sur ce téléphone';

  @override
  String get backupAnalysisSomeNote =>
      'Les autres sont déjà analysés, modifiés ou absents de ce téléphone';

  @override
  String get backupAnalysisZeroNote =>
      'Les morceaux sont déjà analysés, modifiés ou absents de ce téléphone';

  @override
  String get backupHoldsChords => 'Accords';

  @override
  String backupChordsSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0';
  }

  @override
  String get backupChordsNone => 'Aucun pour l’instant';

  @override
  String get backupChordsAddedNote => 'Ajoutés aux morceaux sans accords sur ce téléphone';

  @override
  String get backupChordsSomeNote =>
      'Les autres ont déjà des accords sur ce téléphone, ou n’y sont pas';

  @override
  String get backupChordsZeroNote =>
      'Ces morceaux ont déjà des accords sur ce téléphone, ou n’y sont pas';

  @override
  String get backupHoldsSettings => 'Paramètres';

  @override
  String get backupHoldsAll => 'Tous';

  @override
  String get backupHoldsSounds => 'Vos sons';

  @override
  String get backupHoldsSoundsNote => 'Vos sons dans EQ & FX';

  @override
  String backupSoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sons',
      one: '$count son',
      zero: 'Aucun',
    );
    return '$_temp0';
  }

  @override
  String get backupHoldsProgressions => 'Vos suites d’accords';

  @override
  String backupProgressionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suites',
      one: '$count suite',
      zero: 'Aucune',
    );
    return '$_temp0';
  }

  @override
  String get backupMusicNotCopied =>
      'Vos fichiers de musique ne sont pas copiés. Ils restent où ils sont.';

  @override
  String backupBeforeRestoreTitle(String when) {
    return '$when · Avant restauration';
  }

  @override
  String get backupRecentHeader => 'Sauvegardes récentes';

  @override
  String backupRecentNone(String fileName) {
    return 'Les sauvegardes s’affichent ici, avec un nom comme $fileName.';
  }

  @override
  String backupFileDetails(String fileName, String size) {
    return '$fileName · $size';
  }

  @override
  String backupSizeKb(int kilobytes) {
    return '$kilobytes Ko';
  }

  @override
  String backupSizeMb(String megabytes) {
    return '$megabytes Mo';
  }

  @override
  String backupWhenToday(String time) {
    return 'Aujourd’hui, $time';
  }

  @override
  String backupWhenYesterday(String time) {
    return 'Hier, $time';
  }

  @override
  String backupWhenDay(String date, String time) {
    return '$date, $time';
  }

  @override
  String backupWhenTodayInSentence(String time) {
    return 'aujourd’hui, $time';
  }

  @override
  String backupWhenYesterdayInSentence(String time) {
    return 'hier, $time';
  }

  @override
  String get backupOpenRestoreSubtitle => 'Choisissez une sauvegarde et voyez d’abord son contenu';

  @override
  String backupSavedSnack(String folder, String fileName) {
    return 'Sauvegardé dans $folder/$fileName';
  }

  @override
  String get backupNothingToSaveSnack =>
      'Rien à sauvegarder pour l’instant. Créez une playlist, ajoutez un favori ou notez un morceau.';

  @override
  String get backupUnchangedSnack =>
      'Rien n’a changé depuis la dernière sauvegarde, aucun nouveau fichier nécessaire.';

  @override
  String backupFailedSnack(String folder) {
    return 'Échec de la sauvegarde. L’appli ne peut pas écrire dans « $folder ».';
  }

  @override
  String backupFolderShownSnack(String folder) {
    return 'Sauvegardes de $folder';
  }

  @override
  String backupFolderChangedSnack(String folder) {
    return 'Les nouvelles sauvegardes vont dans « $folder ». Les anciennes restent en place.';
  }

  @override
  String backupFolderPickedSnack(String folder) {
    return 'Les sauvegardes vont dans « $folder »';
  }

  @override
  String get backupRestoreIntro =>
      'Choisissez une sauvegarde. Son contenu s’affiche avant tout changement.';

  @override
  String backupRestoreInFolder(String folder) {
    return 'Dans $folder';
  }

  @override
  String get backupChooseFile => 'Choisir un fichier de sauvegarde…';

  @override
  String get backupChooseFileSubtitle =>
      'D’un autre dossier, ou une sauvegarde de votre ancien téléphone';

  @override
  String backupRestoreNoneTitle(String folder) {
    return 'Aucune sauvegarde dans $folder';
  }

  @override
  String get backupRestoreNoneBody =>
      'Une sauvegarde de votre ancien téléphone est peut-être dans un autre dossier, comme Download.';

  @override
  String get backupRestoreNoFolderTitle => 'Aucun dossier de sauvegarde choisi';

  @override
  String get backupRestoreNoFolderBody =>
      'Choisissez le dossier de vos sauvegardes, ou un fichier de sauvegarde.';

  @override
  String backupRestoreListFailed(String folder) {
    return 'L’appli ne peut pas ouvrir $folder';
  }

  @override
  String get backupChangeFolder => 'Changer de dossier';

  @override
  String get backupRestoreListFailedBody => 'Ou choisissez un fichier de sauvegarde.';

  @override
  String get backupRestoreConfirmTitle => 'Restaurer cette sauvegarde ?';

  @override
  String backupRestoreFileLine(String when, String fileName) {
    return '$when · $fileName';
  }

  @override
  String get backupRestoreWarningStrong =>
      'Cela remplace vos playlists, favoris, notes, corrections de tags et paramètres actuels.';

  @override
  String get backupRestoreWarningStrongWithSounds =>
      'Cela remplace vos playlists, favoris, notes, corrections de tags, paramètres et sons EQ & FX actuels.';

  @override
  String get backupRestoreWarningStrongWithProgressions =>
      'Cela remplace vos playlists, favoris, notes, corrections de tags, paramètres, sons EQ & FX et suites d’accords actuels.';

  @override
  String get backupRestoreWarningRest =>
      'Vos fichiers de musique ne sont pas touchés. L’appli sauvegarde d’abord l’état actuel, pour revenir en arrière.';

  @override
  String get backupCancel => 'Annuler';

  @override
  String get backupRestoreAction => 'Restaurer';

  @override
  String get backupRestoring => 'Restauration…';

  @override
  String get backupWrongNotBackupTitle => 'Ce n’est pas une sauvegarde de cette appli';

  @override
  String backupWrongNotBackupBody(String fileName) {
    return '« $fileName » ne contient ni playlists ni paramètres lisibles par cette appli.';
  }

  @override
  String get backupWrongDamagedTitle => 'Cette sauvegarde est abîmée';

  @override
  String backupWrongDamagedBody(String fileName) {
    return 'Impossible d’ouvrir « $fileName ». La copie a peut-être été coupée.';
  }

  @override
  String get backupWrongNewerTitle =>
      'Cette sauvegarde vient d’une version plus récente de l’appli';

  @override
  String backupWrongNewerBody(String fileName) {
    return 'Mettez l’appli à jour, puis réessayez « $fileName ».';
  }

  @override
  String get backupNothingChangedTitle => 'Rien n’a été modifié';

  @override
  String get backupNothingChangedBody =>
      'Vos playlists, favoris, notes, notes personnelles, corrections de tags, paramètres, sons EQ & FX et suites d’accords sont intacts.';

  @override
  String get backupChooseAnother => 'Choisir une autre';

  @override
  String get backupOk => 'OK';

  @override
  String backupOpenFailedSnack(String fileName) {
    return 'Impossible d’ouvrir $fileName. Réessayez.';
  }

  @override
  String get backupRestoreFailedSnack => 'Impossible de restaurer. Rien n’a été modifié.';

  @override
  String get backupDoneTitle => 'Sauvegarde restaurée';

  @override
  String backupDoneFrom(String when, String fileName) {
    return 'Date : $when · $fileName';
  }

  @override
  String get backupDoneWhatCameBack => 'Ce qui est revenu';

  @override
  String get backupDoneMusicNotTouched => 'Vos fichiers de musique n’ont pas été touchés.';

  @override
  String get backupDoneFoldersNotInBackup =>
      'Votre choix de dossiers de musique n’est pas dans les sauvegardes. Vous pouvez le vérifier dans Paramètres › Dossiers de musique.';

  @override
  String get backupUndoRestore => 'Annuler la restauration';

  @override
  String get backupDone => 'Terminé';

  @override
  String get backupUndoFailedSnack => 'Impossible d’annuler la restauration';

  @override
  String get backupUndoneSnack => 'État d’avant la restauration rétabli';

  @override
  String get backupUndoneAnalysisStaysSnack =>
      'État précédent rétabli. L’analyse des morceaux est conservée.';

  @override
  String get backupUndoneAnalysisAndChordsStaySnack =>
      'État précédent rétabli. L’analyse des morceaux et les accords sont conservés.';

  @override
  String get backupUndoneChordsStaySnack => 'État précédent rétabli. Les accords sont conservés.';

  @override
  String get backupMissingHeader => 'Absents de ce téléphone';

  @override
  String backupMissingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count morceaux de la sauvegarde ne sont pas sur ce téléphone. Ce qui les concerne est exclu :',
      one:
          '$count morceau de la sauvegarde n’est pas sur ce téléphone. Ce qui le concerne est exclu :',
    );
    return '$_temp0';
  }

  @override
  String get backupMissingPlaylistSongs => 'Morceaux de playlists';

  @override
  String get backupMissingPlays => 'Écoutes';

  @override
  String backupMissingSong(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String backupMissingShowAll(int count) {
    return 'Tout voir ($count)';
  }

  @override
  String get tagEditorMenuItem => 'Modifier les tags';

  @override
  String get tagEditorEditAlbum => 'Modifier les tags';

  @override
  String tagEditorEditAlbumLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Modifier les tags des $count morceaux',
      one: 'Modifier les tags de $count morceau',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorTitleOne => 'Modifier les tags';

  @override
  String tagEditorTitleMany(int count) {
    return 'Modifier $count morceaux';
  }

  @override
  String get tagEditorSave => 'Enregistrer';

  @override
  String tagEditorSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorPickedSongs => 'Morceaux choisis';

  @override
  String tagEditorShowAllSongs(int count) {
    return 'Voir les $count morceaux';
  }

  @override
  String get tagEditorShowFewer => 'Afficher moins';

  @override
  String get tagEditorBackupNoteTitle => 'Une sauvegarde est gardée';

  @override
  String tagEditorBackupNoteBody(String folder) {
    return 'Avant tout changement, les anciens tags sont copiés dans « $folder ». Vous pouvez aussi annuler juste après.';
  }

  @override
  String get tagEditorBackupNoteNoFolder =>
      'Avant tout changement, les anciens tags sont copiés dans votre dossier de sauvegarde. Vous le choisissez à l’enregistrement. Vous pouvez aussi annuler juste après.';

  @override
  String get tagEditorTagsHeader => 'Tags';

  @override
  String get tagEditorFieldTitle => 'Titre';

  @override
  String get tagEditorFieldArtist => 'Artiste';

  @override
  String get tagEditorFieldAlbum => 'Album';

  @override
  String get tagEditorFieldAlbumArtist => 'Artiste de l’album';

  @override
  String get tagEditorFieldGenre => 'Genre';

  @override
  String get tagEditorFieldYear => 'Année';

  @override
  String get tagEditorFieldTrackNumber => 'Numéro de piste';

  @override
  String get tagEditorChanged => 'Modifié';

  @override
  String tagEditorRevert(String field) {
    return 'Annuler le changement : $field';
  }

  @override
  String tagEditorWas(String value) {
    return 'Avant : « $value »';
  }

  @override
  String tagEditorForAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pour les $count morceaux',
      two: 'Pour les deux morceaux',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixed(String values, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Différent sur chaque morceau : $values. Saisissez pour une seule valeur aux $count.',
      two: 'Différent sur chaque morceau : $values. Saisissez pour une seule valeur aux deux.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixedMore(String shown, int count) {
    return '$shown et $count autres';
  }

  @override
  String tagEditorQuoted(String value) {
    return '« $value »';
  }

  @override
  String get tagEditorEmptyValue => '(vide)';

  @override
  String tagEditorMixedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Chaque morceau garde son titre. Saisissez seulement pour donner le même aux $count.',
      two: 'Chaque morceau garde son titre. Saisissez seulement pour donner le même aux deux.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepDifferent => 'Garder les valeurs différentes';

  @override
  String get tagEditorNoYear => 'Sans année';

  @override
  String get tagEditorNoTrackNumber => 'Sans numéro de piste';

  @override
  String get tagEditorTrackKeepsOwn => 'Chaque morceau garde le sien';

  @override
  String tagEditorTrackNow(String values) {
    return 'Actuellement : $values.';
  }

  @override
  String tagEditorTrackNowSomeWithout(String values, int count) {
    return 'Actuellement : $values ($count sans).';
  }

  @override
  String get tagEditorTrackAlone => 'Pour changer un numéro de piste, modifiez ce morceau seul.';

  @override
  String get tagEditorEmpty => 'Vide';

  @override
  String get tagEditorYearError => 'Saisissez une année à 4 chiffres, comme 2016';

  @override
  String get tagEditorTrackNumberError => 'Saisissez un numéro de piste, comme 3 ou 3/12';

  @override
  String tagEditorRemoveJunk(String part) {
    return 'Retirer « $part » du titre ?';
  }

  @override
  String get tagEditorRemove => 'Retirer';

  @override
  String tagEditorSplitArtistsAsk(int count) {
    return 'On dirait $count artistes. Les séparer pour que chacun ait sa page ?';
  }

  @override
  String tagEditorSplitGenresAsk(int count) {
    return 'On dirait $count genres. Les séparer ?';
  }

  @override
  String get tagEditorSplitArtistsNote =>
      'Simple suggestion : certains noms contiennent une virgule, & ou /, comme AC/DC ou Earth, Wind & Fire.';

  @override
  String get tagEditorSplitGenresNote =>
      'Simple suggestion : certains genres contiennent / ou &, comme R&B ou Drum & Bass.';

  @override
  String tagEditorSplitIntoArtists(int count) {
    return 'Séparer en $count artistes';
  }

  @override
  String get tagEditorSplit => 'Séparer';

  @override
  String tagEditorSplitEachArtistsAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux ont plusieurs artistes dans un seul nom, comme « $example ».',
      one: '$count morceau a plusieurs artistes dans un seul nom, comme « $example ».',
    );
    return '$_temp0';
  }

  @override
  String tagEditorSplitEachGenresAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux ont plusieurs genres dans un seul nom, comme « $example ».',
      one: '$count morceau a plusieurs genres dans un seul nom, comme « $example ».',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorSplitEach => 'Tout séparer';

  @override
  String tagEditorWillSplitArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Les artistes de $count morceaux seront séparés.',
      one: 'Les artistes de $count morceau seront séparés.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorWillSplitGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Les genres de $count morceaux seront séparés.',
      one: 'Les genres de $count morceau seront séparés.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorDontSplit => 'Ne pas séparer';

  @override
  String tagEditorArtistsLabel(int count) {
    return 'Artistes · $count';
  }

  @override
  String tagEditorGenresLabel(int count) {
    return 'Genres · $count';
  }

  @override
  String tagEditorSavedAsArtists(int count) {
    return 'Enregistrés comme $count artistes distincts dans le fichier.';
  }

  @override
  String tagEditorSavedAsGenres(int count) {
    return 'Enregistrés comme $count genres distincts dans le fichier.';
  }

  @override
  String get tagEditorJoin => 'Réunir en un seul nom';

  @override
  String get tagEditorAiNote =>
      'Les tags IA (style, ambiance, instruments, langue) ne se modifient pas ici. Touchez-en un dans Lecture en cours › Infos du morceau et utilisez « Faux ? ».';

  @override
  String get tagEditorDiscardTitle => 'Abandonner vos changements ?';

  @override
  String tagEditorDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Les changements de $count morceaux ne sont pas enregistrés. Les fichiers restent tels quels.',
      one:
          'Les changements de $count morceau ne sont pas enregistrés. Les fichiers restent tels quels.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepEditing => 'Continuer à modifier';

  @override
  String get tagEditorDiscard => 'Abandonner';

  @override
  String tagEditorConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enregistrer les changements dans $count fichiers ?',
      one: 'Enregistrer les changements dans $count fichier ?',
    );
    return '$_temp0';
  }

  @override
  String tagEditorAlreadyMatch(String what, int count) {
    return '$what · $count déjà identiques';
  }

  @override
  String tagEditorPickedSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux choisis',
      one: '$count morceau choisi',
    );
    return '$_temp0';
  }

  @override
  String tagEditorLineLabel(String field, String songs) {
    return '$field · $songs';
  }

  @override
  String tagEditorSplitInto(int count, String names) {
    return 'Séparé en $count : $names';
  }

  @override
  String tagEditorJoinedBack(String name) {
    return 'Réuni en un seul nom : $name';
  }

  @override
  String get tagEditorSplitSeparateArtists => 'Séparer en artistes distincts';

  @override
  String get tagEditorSplitSeparateGenres => 'Séparer en genres distincts';

  @override
  String get tagEditorRemoved => 'Retiré';

  @override
  String get tagEditorBackedUpFirst => 'Les anciens tags sont d’abord sauvegardés';

  @override
  String tagEditorBackedUpTo(String path) {
    return 'Dans $path. Vos corrections de tags IA ne changent pas.';
  }

  @override
  String get tagEditorCancel => 'Annuler';

  @override
  String tagEditorSaveFiles(int count) {
    return 'Enregistrer $count fichiers';
  }

  @override
  String get tagEditorSaving => 'Enregistrement…';

  @override
  String tagEditorSavingProgress(int done, int total) {
    return 'Enregistrement : $done sur $total fichiers…';
  }

  @override
  String get tagEditorSavedOne => 'Enregistré. Les anciens tags sont sauvegardés.';

  @override
  String tagEditorSavedMany(int count) {
    return '$count fichiers enregistrés. Les anciens tags sont sauvegardés.';
  }

  @override
  String get tagEditorUndoneOne => 'Annulé. Le fichier a retrouvé ses anciens tags.';

  @override
  String tagEditorUndoneMany(int count) {
    return 'Annulé. $count fichiers ont retrouvé leurs anciens tags.';
  }

  @override
  String tagEditorUndonePartly(int left, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'Fichiers annulés : $done sur $total. Les autres gardent leurs nouveaux tags.',
      one: 'Fichiers annulés : $done sur $total. L’autre garde ses nouveaux tags.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorUndoFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Impossible d’annuler. Les fichiers gardent leurs nouveaux tags.',
      one: 'Impossible d’annuler. Le fichier garde ses nouveaux tags.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultTitle(int saved, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total morceaux enregistrés',
      one: '$total morceau enregistré',
    );
    return '$saved sur $_temp0';
  }

  @override
  String tagEditorResultSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count n’ont pas pu être modifiés et restent tels quels.',
      one: '$count n’a pas pu être modifié et reste tel quel.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorNothingChangedTitle => 'Aucun morceau modifié';

  @override
  String tagEditorNothingChangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aucun des $count morceaux n’a pu être modifié. Ils restent tels quels.',
      one: '$count morceau n’a pas pu être modifié. Il reste tel quel.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCouldntChangeHeader => 'Non modifiables';

  @override
  String tagEditorResultBackupTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Les anciens tags des $count morceaux enregistrés sont sauvegardés',
      one: 'Les anciens tags de $count morceau enregistré sont sauvegardés',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultBackupBody(String path) {
    return 'Dans $path. Annuler les remet.';
  }

  @override
  String get tagEditorOk => 'OK';

  @override
  String get tagEditorNoFolderTitle => 'Choisissez d’abord un dossier de sauvegarde';

  @override
  String get tagEditorNoFolderBody =>
      'Les anciens tags y sont copiés avant tout changement, pour pouvoir les remettre.';

  @override
  String get tagEditorFolderFailedTitle => 'Impossible de sauvegarder les anciens tags';

  @override
  String get tagEditorFolderFailedBody =>
      'Rien n’a été modifié. Le dossier de sauvegarde est inutilisable. Choisissez-en un autre, puis réenregistrez.';

  @override
  String get tagEditorChooseFolder => 'Choisir un dossier';

  @override
  String tagEditorProblemFileType(String type) {
    return 'Fichier $type. L’appli ne peut pas écrire de tags dans ce type de fichier.';
  }

  @override
  String get tagEditorProblemStorage =>
      'Sur la carte SD, que l’appli n’a pas le droit de modifier.';

  @override
  String get tagEditorProblemAndroidTooOld =>
      'Ce téléphone a Android 10 ou plus ancien. L’appli modifie les fichiers à partir d’Android 11.';

  @override
  String get tagEditorProblemSpace =>
      'Pas assez d’espace libre pour modifier ce fichier sans risque.';

  @override
  String get tagEditorProblemAccess => 'Vous n’avez pas autorisé l’appli à modifier ce fichier.';

  @override
  String get tagEditorProblemNotFound =>
      'Le fichier a disparu. Il a peut-être été déplacé ou supprimé.';

  @override
  String get tagEditorProblemRead => 'Impossible de lire les tags du fichier.';

  @override
  String get tagEditorProblemWrite => 'L’écriture des nouveaux tags a échoué.';

  @override
  String get tagEditorProblemVerify => 'Les nouveaux tags n’ont pas été relus comme prévu.';

  @override
  String tagEditorProblemRestore(String path) {
    return 'L’écriture a échoué et l’ancien fichier n’a pas pu être remis. L’ancien morceau est dans $path.';
  }

  @override
  String get tagEditorProblemRestoreKept =>
      'L’écriture a échoué et l’ancien fichier n’a pas pu être remis. L’appli garde l’ancien morceau et proposera de le remettre à la prochaine ouverture.';

  @override
  String get tagEditorProblemBrokenEarlier =>
      'L’appli s’est fermée pendant l’enregistrement, et le morceau n’est pas encore rétabli.';

  @override
  String get tagEditorFieldLyrics => 'Paroles';

  @override
  String get tagEditorLyricsHeader => 'Paroles';

  @override
  String get tagEditorNoLyrics => 'Pas de paroles. Saisissez-les ou collez-les ici.';

  @override
  String get tagEditorKeepEachLyrics => 'Garder les paroles de chaque morceau';

  @override
  String get tagEditorLyricsHelp => 'Texte brut, enregistré dans le fichier.';

  @override
  String get tagEditorLyricsFileWins =>
      'Enregistré dans le fichier. Suzu affiche le fichier .lrc du morceau à la place de ce texte.';

  @override
  String get tagEditorTimedLyricsWin =>
      'Enregistré dans le fichier. Suzu affiche les paroles synchronisées à la place de ce texte.';

  @override
  String tagEditorLyricsMixed(int count, int total) {
    return 'Morceaux avec des paroles : $count sur $total. Saisissez pour les remplacer sur les $total.';
  }

  @override
  String tagEditorNewLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nouvelles paroles, $count lignes',
      one: 'Nouvelles paroles, $count ligne',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCoverHeader => 'Pochette';

  @override
  String get tagEditorFieldCover => 'Pochette';

  @override
  String get tagEditorCoverInFile => 'Pochette dans le fichier';

  @override
  String get tagEditorCoverInFileBody => 'L’image enregistrée dans le morceau';

  @override
  String get tagEditorNoCoverInFile => 'Pas de pochette dans le fichier';

  @override
  String get tagEditorNoCoverInFileBody => 'L’appli affiche une pochette par défaut';

  @override
  String get tagEditorKeepEachCover => 'Garder la pochette de chaque morceau';

  @override
  String tagEditorCoverCount(int count, int total) {
    return 'Morceaux qui en ont une : $count sur $total';
  }

  @override
  String get tagEditorChooseImage => 'Choisir une image…';

  @override
  String get tagEditorChooseImageBody => 'Dans vos photos';

  @override
  String get tagEditorImagePicked => 'Choisie dans vos photos';

  @override
  String get tagEditorRemoveCover => 'Retirer la pochette';

  @override
  String get tagEditorRemoveCoverBody => 'La pochette par défaut s’affiche à la place';

  @override
  String get tagEditorNewCover => 'Nouvelle image';

  @override
  String get tagEditorCoverRemoved => 'Retirée. La pochette par défaut s’affiche.';

  @override
  String get trimSongMenu => 'Découper le morceau';

  @override
  String get trimSongTitle => 'Découper le morceau';

  @override
  String get trimSongSave => 'Enregistrer';

  @override
  String trimSongFacts(String artist, String length, String type) {
    return '$artist · $length · $type';
  }

  @override
  String get trimSongHint =>
      'Faites glisser les deux poignées pour choisir la partie à garder. Pincez pour zoomer.';

  @override
  String get trimSongReading => 'Lecture du morceau…';

  @override
  String get trimSongWaveformFailed => 'Impossible de lire le son de ce morceau.';

  @override
  String get trimSongWaveformFailedBody =>
      'Le fichier est peut-être abîmé. Le morceau se lit comme avant.';

  @override
  String get trimSongTryAgain => 'Réessayer';

  @override
  String trimSongUnsupported(String type) {
    return 'La découpe n’est pas encore possible pour les fichiers $type.';
  }

  @override
  String trimSongUnsupportedFile(String type) {
    return 'Ce fichier $type ne peut pas être découpé.';
  }

  @override
  String get trimSongUnsupportedBody =>
      'La plupart des morceaux MP3, WAV, M4A, FLAC, OGG et Opus peuvent être découpés.';

  @override
  String get trimSongAndroidTooOld => 'La découpe nécessite Android 11 ou plus récent.';

  @override
  String trimSongAndroidTooOldBody(String version) {
    return 'Ce téléphone a Android $version. Le morceau se lit comme avant.';
  }

  @override
  String get trimSongStartHandle => 'Début de la partie à garder';

  @override
  String get trimSongEndHandle => 'Fin de la partie à garder';

  @override
  String trimSongStartValue(String time) {
    return 'Début $time';
  }

  @override
  String trimSongEndValue(String time) {
    return 'Fin $time';
  }

  @override
  String get trimSongPlayFromView => 'Lire à partir du milieu de la partie affichée';

  @override
  String trimSongKeptEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString secondes',
      one: '$secondsString seconde',
    );
    return 'Déplacer la partie gardée de $_temp0 plus tôt';
  }

  @override
  String trimSongKeptLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString secondes',
      one: '$secondsString seconde',
    );
    return 'Déplacer la partie gardée de $_temp0 plus tard';
  }

  @override
  String get trimSongZoomOut => 'Dézoomer';

  @override
  String get trimSongZoomIn => 'Zoomer';

  @override
  String get trimSongInView => 'Partie du morceau affichée';

  @override
  String trimSongRange(String start, String end) {
    return 'De $start à $end';
  }

  @override
  String get trimSongStart => 'Début';

  @override
  String get trimSongEnd => 'Fin';

  @override
  String get trimSongNewLength => 'Nouvelle durée';

  @override
  String trimSongOldLength(String length) {
    return 'avant : $length';
  }

  @override
  String get trimSongPlay => 'Lire';

  @override
  String trimSongPlayLast(int seconds) {
    return 'Lire la fin ($seconds s)';
  }

  @override
  String get trimSongStop => 'Arrêter';

  @override
  String get trimSongTapTip => 'Touchez la partie gardée pour lire à partir de là.';

  @override
  String get trimSongFineTune => 'Ajuster';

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
      other: '$secondsString secondes',
      one: '$secondsString seconde',
    );
    return 'Déplacer le début de $_temp0 plus tôt';
  }

  @override
  String trimSongStartLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString secondes',
      one: '$secondsString seconde',
    );
    return 'Déplacer le début de $_temp0 plus tard';
  }

  @override
  String trimSongEndEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString secondes',
      one: '$secondsString seconde',
    );
    return 'Déplacer la fin de $_temp0 plus tôt';
  }

  @override
  String trimSongEndLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString secondes',
      one: '$secondsString seconde',
    );
    return 'Déplacer la fin de $_temp0 plus tard';
  }

  @override
  String trimSongConfirmTitle(String title, String length) {
    return 'Découper « $title » à $length ?';
  }

  @override
  String get trimSongConfirmBody => 'Les parties coupées sont retirées du fichier définitivement.';

  @override
  String get trimSongKeeps => 'Garde';

  @override
  String get trimSongLength => 'Durée';

  @override
  String trimSongLengthChange(String oldLength, String newLength) {
    return '$oldLength → $newLength';
  }

  @override
  String get trimSongCancel => 'Annuler';

  @override
  String get trimSongConfirmCut => 'Couper et enregistrer';

  @override
  String get trimSongTrimming => 'Découpe…';

  @override
  String trimSongDone(String title, String oldLength, String newLength) {
    return '« $title » découpé · $oldLength → $newLength';
  }

  @override
  String trimSongFailed(String title) {
    return 'Impossible de découper « $title ».';
  }

  @override
  String get trimSongFileUnchanged => 'Le fichier n’a pas été modifié.';

  @override
  String get trimSongNoSpace => 'Pas assez d’espace libre pour découper ce morceau sans risque.';

  @override
  String trimSongRestoreFailed(String path) {
    return 'L’écriture a échoué et l’ancien fichier n’a pas pu être remis. L’ancien morceau est dans $path.';
  }

  @override
  String get trimSongRestoreKept =>
      'L’écriture a échoué et l’ancien fichier n’a pas pu être remis. L’appli garde l’ancien morceau et proposera de le remettre à la prochaine ouverture.';

  @override
  String get trimSongBrokenEarlier =>
      'L’appli s’est fermée pendant l’enregistrement, et le morceau n’est pas encore rétabli.';

  @override
  String songRescueTitle(String title) {
    return 'L’appli s’est fermée pendant l’enregistrement de « $title »';
  }

  @override
  String get songRescueBody =>
      'Le fichier du morceau est tronqué. L’appli a toujours le morceau entier d’avant.';

  @override
  String get songRescuePutBack => 'Remettre le morceau';

  @override
  String get songRescuePuttingBack => 'Remise en place…';

  @override
  String get songRescueNotNow => 'Pas maintenant';

  @override
  String songRescueDone(String title) {
    return '« $title » est comme avant';
  }

  @override
  String songRescueDoneOtherFile(String title, String path) {
    return '« $title » est comme avant. Le fichier qui était à sa place est dans $path.';
  }

  @override
  String songRescueFailedTitle(String title) {
    return 'Impossible de remettre « $title »';
  }

  @override
  String songRescueSavedTitle(String title) {
    return '« $title » est enregistré dans un autre dossier';
  }

  @override
  String songRescueCopyAt(String path) {
    return 'Impossible de le remettre à sa place. Le morceau entier est dans $path.';
  }

  @override
  String get songRescueCopyKept =>
      'L’appli garde l’ancien morceau et redemandera à la prochaine ouverture.';

  @override
  String songRescueOtherFileAt(String path) {
    return 'Le fichier qui était à sa place est dans $path.';
  }

  @override
  String get songRescueOk => 'OK';

  @override
  String get trimSongOk => 'OK';

  @override
  String get whatsNewTitle => 'Nouveautés';

  @override
  String whatsNewRowSubtitle(String version) {
    return 'Version $version';
  }

  @override
  String get whatsNewPromiseTitle => 'Notre promesse : aucune mise à jour ne retire une fonction';

  @override
  String get whatsNewPromiseBody =>
      'Les grandes refontes restent votre choix : votre disposition actuelle reste tant que vous ne changez pas.';

  @override
  String whatsNewVersion(String version) {
    return 'Version $version';
  }

  @override
  String get whatsNewFooter => 'Toutes les versions figurent ici, avec leurs changements.';

  @override
  String get settingsGroupCar => 'Voiture et Bluetooth';

  @override
  String get settingsBluetoothAutoPlay => 'Lire à la connexion Bluetooth';

  @override
  String get batteryStillStopsTitle => 'Toujours coupée ? Voir les étapes';

  @override
  String get batteryStillStopsSubtitle =>
      'Xiaomi et d’autres téléphones ont leur propre économiseur de batterie';

  @override
  String get deleteFromPhone => 'Supprimer du téléphone';

  @override
  String deleteConfirmTitleOne(String title) {
    return 'Supprimer « $title » ?';
  }

  @override
  String deleteConfirmTitleMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count morceaux ?',
      one: 'Supprimer $count morceau ?',
    );
    return '$_temp0';
  }

  @override
  String deleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ils vont à la corbeille du téléphone. Vous pouvez annuler.',
      one: 'Il va à la corbeille du téléphone. Vous pouvez annuler.',
    );
    return '$_temp0';
  }

  @override
  String get deleteConfirmCancel => 'Annuler';

  @override
  String get deleteUndoDeleted => 'Supprimé';

  @override
  String deleteUndoQuotedTitle(String title) {
    return '« $title »';
  }

  @override
  String deleteUndoSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0';
  }

  @override
  String get deleteUndoInTrash => 'Dans la corbeille pendant 30 jours';

  @override
  String deleteUndoStrip(String title) {
    return '« $title » supprimé';
  }

  @override
  String deleteUndoButtonLabel(String what) {
    return 'Annuler : remettre $what';
  }

  @override
  String deleteAnnounceOne(String title) {
    return '« $title » mis à la corbeille du téléphone. Bouton Annuler disponible.';
  }

  @override
  String deleteAnnounceMany(int count) {
    return '$count morceaux mis à la corbeille du téléphone. Bouton Annuler disponible.';
  }

  @override
  String deleteUndoClosedAnnounce(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Annulation fermée. Les morceaux restent dans la corbeille du téléphone.',
      one: 'Annulation fermée. Le morceau reste dans la corbeille du téléphone.',
    );
    return '$_temp0';
  }

  @override
  String deleteRestoredOne(String title) {
    return '« $title » restauré';
  }

  @override
  String deleteRestoredMany(int count) {
    return '$count morceaux restaurés';
  }

  @override
  String get deleteNeedsAndroid11 => 'La suppression nécessite Android 11 ou plus récent.';

  @override
  String selectionCount(int count) {
    return '$count sélectionnés';
  }

  @override
  String get selectionNone => 'Sélectionner des morceaux';

  @override
  String get selectionClose => 'Fermer la sélection';

  @override
  String get selectionSelectAll => 'Tout sélectionner';

  @override
  String selectionSelectAllLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sélectionner les $count morceaux de cette liste',
      one: 'Sélectionner $count morceau de cette liste',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeselectAll => 'Tout désélectionner';

  @override
  String get selectionDeselectAllLabel => 'Désélectionner tous les morceaux';

  @override
  String get selectionTopBarLabel => 'Morceaux sélectionnés';

  @override
  String get selectionActionsLabel => 'Actions pour les morceaux sélectionnés';

  @override
  String get selectionAddToPlaylist => 'Ajouter à une playlist';

  @override
  String get selectionDelete => 'Supprimer';

  @override
  String get selectionRemove => 'Retirer';

  @override
  String get selectionMore => 'Plus';

  @override
  String addManyTitle(int count) {
    return 'Ajouter $count morceaux à…';
  }

  @override
  String addManyNamesTwo(String first, String second) {
    return '$first, $second';
  }

  @override
  String addManyNamesMore(String first, String second, int more) {
    return '$first, $second et $more de plus';
  }

  @override
  String addManyNewHint(int count) {
    return 'Nommez-la, puis ces $count morceaux y seront ajoutés';
  }

  @override
  String addManyAllIn(int count) {
    return 'Les $count y sont déjà';
  }

  @override
  String addManySomeIn(int inCount, int count) {
    return '$inCount sur $count déjà présents';
  }

  @override
  String addManyAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux ajoutés',
      one: '$count morceau ajouté',
    );
    return '$_temp0 à $name';
  }

  @override
  String addManyAddedSomeIn(int count, String name, int already) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux ajoutés',
      one: '$count morceau ajouté',
    );
    return '$_temp0 à $name · $already déjà présents';
  }

  @override
  String addManyNameSubtitle(int count) {
    return 'Les $count morceaux choisis y seront ajoutés.';
  }

  @override
  String get addToPlaylistPick => 'Choisissez une playlist';

  @override
  String addToPlaylistAddTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '$count playlist',
    );
    return 'Ajouter à $_temp0';
  }

  @override
  String addToPlaylistRemoveFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '$count playlist',
    );
    return 'Retirer de $_temp0';
  }

  @override
  String get addToPlaylistSaveChanges => 'Enregistrer les modifications';

  @override
  String addToPlaylistAdded(String where) {
    return 'Ajouté à $where';
  }

  @override
  String addToPlaylistRemoved(String where) {
    return 'Retiré de $where';
  }

  @override
  String addToPlaylistQuoted(String name) {
    return '« $name »';
  }

  @override
  String addToPlaylistTwo(String first, String second) {
    return '$first et $second';
  }

  @override
  String addToPlaylistCount(int count) {
    return '$count playlists';
  }

  @override
  String playerSongFailedSkipped(String title) {
    return 'Impossible de lire « $title », morceau passé.';
  }

  @override
  String playerSongFailed(String title) {
    return 'Impossible de lire « $title ».';
  }

  @override
  String get playerSongFailedNoTitleSkipped => 'Impossible de lire un morceau, il a été passé.';

  @override
  String get playerSongFailedNoTitle => 'Impossible de lire ce morceau.';

  @override
  String get openedFileListName => 'Fichier ouvert';

  @override
  String openedFileFailed(String name) {
    return 'Impossible d’ouvrir « $name ».';
  }

  @override
  String get openedFileFailedNoName => 'Impossible d’ouvrir ce fichier.';

  @override
  String get nowPlayingStyleUnsure => 'Incertain';

  @override
  String get lyricsWithChords => 'Avec accords';

  @override
  String get chordsTitle => 'Accords';

  @override
  String get chordsAnalysingFast => 'Analyse du morceau avec les accords rapides…';

  @override
  String get chordsAnalysingDetailed => 'Analyse du morceau avec les accords détaillés…';

  @override
  String get chordsAnalysingText =>
      'Les accords rapides prennent quelques secondes, ou quelques minutes pour un très long morceau. Ils sont enregistrés, inutile de recommencer. Vous pouvez continuer à écouter.';

  @override
  String get chordsAnalysingDetailedText =>
      'Les accords détaillés prennent à peu près la durée du morceau. Ils sont enregistrés, inutile de recommencer. Vous pouvez continuer à écouter.';

  @override
  String chordsPercent(int percent) {
    return '$percent %';
  }

  @override
  String chordsPercentAndTime(int percent, String timeLeft) {
    return '$percent % · $timeLeft';
  }

  @override
  String get chordsStop => 'Arrêter';

  @override
  String get chordsUseFast => 'Utiliser Rapide pour ce morceau';

  @override
  String get chordsNotAnalysed => 'Ce morceau n’est pas encore analysé';

  @override
  String get chordsAnalyse => 'Analyser le morceau';

  @override
  String get chordsNone => 'Aucun accord détecté';

  @override
  String get chordsNoneText => 'C’est possible avec de la parole, de la batterie ou du bruit.';

  @override
  String get chordsFailed => 'Impossible d’analyser ce morceau';

  @override
  String get chordsAiNote => 'Détectés par IA. Certains accords peuvent être faux.';

  @override
  String get chordsAiNoteShort => 'Détectés par IA, erreurs possibles.';

  @override
  String get chordsGetDetailed => 'Obtenir les détaillés';

  @override
  String get chordsDetailedFailed => 'Les accords détaillés ont échoué.';

  @override
  String get chordsDetailedWaiting => 'Les accords détaillés attendent un autre morceau…';

  @override
  String chordsDetailedWorking(String progress) {
    return 'Accords détaillés… $progress';
  }

  @override
  String chordsFastWorking(String progress) {
    return 'Accords rapides… $progress';
  }

  @override
  String get chordsDetailedReady => 'Les accords détaillés sont prêts';

  @override
  String get chordsShowDetailed => 'Afficher';

  @override
  String get chordsModelFast => 'Rapide';

  @override
  String get chordsModelFastText =>
      'Utilise un petit modèle, ChordMini BTC. Accords de base (M, m, 7, sus, aug, dim).';

  @override
  String get chordsModelDetailed => 'Détaillé';

  @override
  String get chordsModelDetailedText =>
      'Utilise un plus grand modèle, Tsumugi Chords. Connaît plus d’accords, comme C/E, add et alt. Prend quelques minutes par morceau.';

  @override
  String chordsModelChip(String model) {
    return 'Modèle d’accords : $model. Changer pour ce morceau';
  }

  @override
  String get chordsOfThisSong => 'Accords de ce morceau';

  @override
  String get chordProgression => 'Suite d’accords';

  @override
  String chordProgressionName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'axis': 'Suite Axis',
      'fifties': 'Suite années 50',
      'komuro': 'Suite Komuro',
      'turnaround': 'Turnaround',
      'circleOfFifths': 'Cycle des quintes',
      'twoFiveOne': 'II-V-I',
      'threeChords': 'Les trois accords',
      'royalRoad': 'Royal road',
      'justTheTwoOfUs': 'Suite Just the Two of Us',
      'andalusian': 'Cadence andalouse',
      'canon': 'Canon de Pachelbel',
      'mixolydian': 'Vamp mixolydien',
      'twelveBarBlues': 'Blues en 12 mesures',
      'hopscotch': 'Suite Hopscotch',
      'marioCadence': 'Cadence Mario',
      'junjo': 'Suite Junjo',
      'ragtime': 'Suite ragtime',
      'backdoor': 'Suite backdoor',
      'dameronTurnaround': 'Turnaround de Tadd Dameron',
      'coltraneChanges': 'Coltrane changes',
      'minorTwoFiveOne': 'II-V-I mineur',
      'aeolianShuttle': 'Va-et-vient éolien',
      'lament': 'Lamento',
      'extendedPlagal': 'Suite plagale étendue',
      'minorBlues': 'Blues mineur',
      'eightBarBlues': 'Blues en 8 mesures',
      'sixteenBarBlues': 'Blues en 16 mesures',
      'cityPopDescent': 'Descente city pop',
      'stepwiseDescent': 'Descente par degrés',
      'plagalSigh': 'Soupir plagal',
      'creep': 'Suite Creep',
      'lydianCadence': 'Cadence lydienne',
      'chromaticDescent': 'Descente chromatique',
      'risingSun': 'Suite Rising Sun',
      'folia': 'La Folia',
      'romanesca': 'Romanesca',
      'passamezzoAntico': 'Passamezzo antico',
      'neapolitanCadence': 'Cadence napolitaine',
      'tritoneTwoFiveOne': 'Substitution tritonique',
      'tritoneTurnaround': 'Turnaround tritonique',
      'aTrain': 'Suite A Train',
      'minorTurnaround': 'Turnaround mineur',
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
    return 'Suite d’accords : $numbers';
  }

  @override
  String get chordProgressionTwo => 'Deux boucles se répètent dans ce morceau.';

  @override
  String chordProgressionDetectedWith(String model) {
    return 'Détectée seulement avec le modèle $model';
  }

  @override
  String get chordProgressionPlaying => 'En cours de lecture';

  @override
  String progressionPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count endroits · touchez-en un pour lire',
      one: '$count endroit · touchez pour lire',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesOfSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count endroits · touchez-en un pour lire ce morceau',
      one: '$count endroit · touchez pour lire ce morceau',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesSpoken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count endroits',
      one: '$count endroit',
    );
    return 'Où elle apparaît dans le morceau, $_temp0';
  }

  @override
  String progressionPlayingFrom(String time) {
    return 'Lecture à partir de $time';
  }

  @override
  String progressionPlayFrom(String time) {
    return 'Lire à partir de $time';
  }

  @override
  String progressionPlaySongFrom(String time) {
    return 'Lire ce morceau à partir de $time';
  }

  @override
  String progressionPlayingSong(String title, String time) {
    return 'Lecture de « $title » à partir de $time';
  }

  @override
  String get chordProgressionNoName => 'Sans nom';

  @override
  String get progressionYours => 'À vous';

  @override
  String get progressionAll => 'Toutes les suites d’accords';

  @override
  String chordProgressionText(String key, String note) {
    return 'Chaque nombre est un degré de la gamme de $key, où 1 correspond à $note.';
  }

  @override
  String chordProgressionInKey(String progression, String key) {
    return '$progression (en $key)';
  }

  @override
  String chordProgressionOtherKey(String key) {
    return 'Les accords correspondent mieux à cette tonalité qu’à celle du morceau ($key).';
  }

  @override
  String get chordProgressionNone => 'Aucun accord répété détecté dans ce morceau.';

  @override
  String get chordProgressionNotAnalysed =>
      'Les accords de ce morceau ne sont pas encore analysés. La suite d’accords s’affichera ensuite.';

  @override
  String get chordProgressionOpenChords => 'Ouvrir Accords';

  @override
  String progressionSongsWithChords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seuls vos $count morceaux avec accords peuvent correspondre.',
      one: 'Seul votre $count morceau avec accords peut correspondre.',
    );
    return '$_temp0';
  }

  @override
  String progressionSongsWithChordsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seuls les $count morceaux avec accords ici peuvent correspondre.',
      one: 'Seul $count morceau avec accords ici peut correspondre.',
    );
    return '$_temp0';
  }

  @override
  String get progressionNoChords =>
      'Aucun morceau n’a encore d’accords. Lancez un morceau et ouvrez Accords dans Lecture en cours. Une fois prêts, les suites s’affichent ici.';

  @override
  String get progressionNoChordsHere =>
      'Aucun morceau de cette playlist n’a d’accords. Lancez un morceau et ouvrez Accords dans Lecture en cours. Une fois prêts, les suites s’affichent ici.';

  @override
  String progressionRuleSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seuls vos $count morceaux avec accords',
      one: 'Seul votre $count morceau avec accords',
    );
    return 'Comme 1-5-6-4 · suite Axis. $_temp0';
  }

  @override
  String get progressionNoChordsRule =>
      'Aucun morceau n’a encore d’accords. Lancez un morceau et ouvrez Accords dans Lecture en cours. Une fois prêts, vous pourrez utiliser cette règle.';

  @override
  String progressionRuleHint(String songs) {
    return '$songs Chaque nombre est un degré de la gamme.';
  }

  @override
  String get progressionsAbout => 'À propos des suites d’accords';

  @override
  String get progressionCommonLoop => 'Boucle courante';

  @override
  String get progressionAddOwn => 'Ajouter votre suite';

  @override
  String progressionEditOwn(String name) {
    return 'Modifier $name';
  }

  @override
  String get progressionEditOwnAll => 'Ajouter ou modifier vos suites';

  @override
  String progressionNoneNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aucune suite connue dans les $count morceaux avec accords.',
      one: 'Aucune suite connue dans $count morceau avec accords.',
    );
    return '$_temp0';
  }

  @override
  String get progressionWorkingOut =>
      'Suzu calcule encore les suites d’accords ; d’autres morceaux pourront bientôt correspondre.';

  @override
  String progressionFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Suzu n’a pas pu calculer les suites d’accords de $_temp0, il peut en manquer ici. Nouvel essai à la prochaine ouverture.';
  }

  @override
  String get progressionUnknownRule =>
      'Cette version de Suzu ne connaît pas la suite d’accords des règles. Mettez Suzu à jour ou choisissez-en une autre.';

  @override
  String get progressionDeletedRule =>
      'Toutes les suites d’accords de la règle ont été supprimées, aucun morceau ne correspond. Choisissez-en une autre.';

  @override
  String get progressionDeletedFilter =>
      'Toutes les suites d’accords choisies ont été supprimées, aucun morceau ne correspond.';

  @override
  String get progressionDeleted => 'Suite supprimée';

  @override
  String progressionMajorStep(String step) {
    return '$step majeur';
  }

  @override
  String progressionMinorStep(String step) {
    return '$step mineur';
  }

  @override
  String get progressionUnknown => 'Suite inconnue';

  @override
  String chordsWorkingOnSong(String progress) {
    return 'Traitement de ce morceau… $progress';
  }

  @override
  String get chordsWaitingForSong => 'En attente d’un autre morceau…';

  @override
  String get chordsModelFailed => 'Échec. Touchez pour réessayer.';

  @override
  String get chordsForEverySong => 'Pour tous les morceaux';

  @override
  String get chordsDetail => 'Détail des accords';

  @override
  String get allChordsTitle => 'Analyser les accords de tous les morceaux';

  @override
  String allChordsWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux sans accords',
      one: '$count morceau sans accords',
    );
    return '$_temp0';
  }

  @override
  String get allChordsNoSongs => 'Il n’y a pas encore de morceaux dans votre bibliothèque';

  @override
  String get allChordsRunning => 'Analyse des accords de tous les morceaux';

  @override
  String allChordsProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done sur $total morceaux',
      one: '$done sur $total morceau',
    );
    return '$_temp0';
  }

  @override
  String allChordsTimeLeft(String time) {
    return 'environ $time restant';
  }

  @override
  String get allChordsTimeLeftUnderAMinute => 'moins d’une minute restante';

  @override
  String get allChordsAfterAnalysis => 'Reprend après l’analyse des morceaux';

  @override
  String get allChordsStop => 'Arrêter';

  @override
  String allChordsStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Arrêté. $count morceaux ont des accords.',
      one: 'Arrêté. $count morceau a des accords.',
      zero: 'Arrêté. Aucun morceau n’a d’accords.',
    );
    return '$_temp0';
  }

  @override
  String allChordsReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Accords prêts pour $count morceaux',
      one: 'Accords prêts pour $count morceau',
    );
    return '$_temp0';
  }

  @override
  String get allChordsEverySong => 'Tous les morceaux ont des accords.';

  @override
  String allChordsEverySongExcept(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tous les morceaux ont des accords, sauf $count morceaux de plus de $length.',
      one: 'Tous les morceaux ont des accords, sauf $count morceau de plus de $length.',
    );
    return '$_temp0';
  }

  @override
  String allChordsFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux n’ont pas pu être analysés.',
      one: '$count morceau n’a pas pu être analysé.',
    );
    return '$_temp0';
  }

  @override
  String allChordsMissing(int count, String model) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux n’ont pas encore d’accords $model.',
      one: '$count morceau n’a pas encore d’accords $model.',
    );
    return '$_temp0';
  }

  @override
  String allChordsHaveThem(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux en ont déjà.',
      one: '$count morceau en a déjà.',
    );
    return '$_temp0';
  }

  @override
  String allChordsNoneMissing(String model) {
    return 'Il ne reste aucun morceau à analyser avec $model.';
  }

  @override
  String allChordsFastText(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other:
          'Accords de base, comme mineur, septième et sus4. Environ $seconds secondes par morceau.',
      one: 'Accords de base, comme mineur, septième et sus4. Environ $seconds seconde par morceau.',
    );
    return '$_temp0';
  }

  @override
  String get allChordsDetailedText =>
      'Plus de types d’accords, comme C/E et add9. Environ la durée de chaque morceau.';

  @override
  String allChordsAllSongs(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Les $count morceaux : environ $time',
      one: '$count morceau : environ $time',
    );
    return '$_temp0';
  }

  @override
  String allChordsAllSongsUnderAMinute(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Les $count morceaux : moins d’une minute',
      one: '$count morceau : moins d’une minute',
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
  String get allChordsBattery => 'Utilise la batterie et continue en arrière-plan';

  @override
  String get allChordsBatteryText => 'Vous pouvez continuer à écouter ou fermer l’appli.';

  @override
  String get allChordsBatteryCharging =>
      'Seulement quand le téléphone charge, comme vous l’avez choisi. Vous pouvez continuer à écouter ou fermer l’appli.';

  @override
  String allChordsLeftOut(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux de plus de $length sont exclus',
      one: '$count morceau de plus de $length est exclu',
    );
    return '$_temp0';
  }

  @override
  String allChordsLeftOutText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pour en analyser un, lancez-le et ouvrez Accords.',
      one: 'Pour l’analyser, lancez-le et ouvrez Accords.',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours heures',
      one: '$hours heure',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '$minutes minute',
    );
    return '$_temp0';
  }

  @override
  String allChordsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux illisibles sont exclus',
      one: '$count morceau illisible est exclu',
    );
    return '$_temp0';
  }

  @override
  String get allChordsUnreadableText =>
      'Suzu ne peut pas connaître leur durée, ou l’appli s’est fermée pendant leur analyse.';

  @override
  String get allChordsCancel => 'Annuler';

  @override
  String allChordsStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Analyser $count morceaux',
      one: 'Analyser $count morceau',
      zero: 'Analyser',
    );
    return '$_temp0';
  }

  @override
  String get chordsNext => 'Suivant';

  @override
  String chordsInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dans $count temps',
      one: 'dans $count temps',
    );
    return '$_temp0';
  }

  @override
  String chordsInTime(String time) {
    return 'dans $time';
  }

  @override
  String chordsNextInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suivant dans $count temps',
      one: 'Suivant dans $count temps',
    );
    return '$_temp0';
  }

  @override
  String chordsNextInTime(String time) {
    return 'Suivant dans $time';
  }

  @override
  String chordsBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count temps',
      one: '$count temps',
    );
    return '$_temp0';
  }

  @override
  String get chordsSideBySide => 'Accords côte à côte';

  @override
  String get chordsAllBeats => 'Tous les accords, temps par temps';

  @override
  String get chordsLast => 'Dernier accord';

  @override
  String get chordsNoMore => 'Plus d’accords';

  @override
  String get chordsNoChord => 'Aucun accord';

  @override
  String chordsSpokenPart(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'flat': 'bémol',
      'sharp': 'dièse',
      'major': 'majeur',
      'minor': 'mineur',
      'dim': 'diminué',
      'aug': 'augmenté',
      'sus': 'sus',
      'add': 'add',
      'over': 'sur',
      'n2': 'deux',
      'n4': 'quatre',
      'n5': 'cinq',
      'n6': 'six',
      'n7': 'sept',
      'n9': 'neuf',
      'n11': 'onze',
      'n13': 'treize',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordsSpokenNowAndNext(String now, String next) {
    return '$now. Ensuite : $next';
  }

  @override
  String chordsSoundsLike(String chord) {
    return 'sonne comme $chord';
  }

  @override
  String chordsBassNote(String note) {
    return 'Basse : $note';
  }

  @override
  String get chordsNow => 'Maintenant';

  @override
  String chordsJumpTo(String chord, String time) {
    return '$chord, à $time. Aller là';
  }

  @override
  String get chordsComing => 'Accords à venir';

  @override
  String get chordsViewTitle => 'Affichage des accords';

  @override
  String chordsViewChip(String view) {
    return 'Affichage des accords : $view. Changer';
  }

  @override
  String chordsWithCapo(String instrument, int fret) {
    return '$instrument · capo $fret';
  }

  @override
  String get chordsShapes => 'Positions';

  @override
  String get chordsOverview => 'Aperçu';

  @override
  String get chordsGroupsLabel => 'Avec positions ou accords seuls';

  @override
  String get chordsGuitar => 'Guitare';

  @override
  String get chordsPiano => 'Piano';

  @override
  String get chordsBass => 'Basse';

  @override
  String get chordsUkulele => 'Ukulélé';

  @override
  String get chordsStyle => 'Style';

  @override
  String get chordsStyleBig => 'Grand accord';

  @override
  String get chordsStyleCards => 'Cartes';

  @override
  String get chordsStyleTable => 'Tableau';

  @override
  String get chordsBigLetters => 'Grandes lettres';

  @override
  String get chordsCapo => 'Capo';

  @override
  String get chordsCapoText => 'Les accords montrent les positions que vous jouez';

  @override
  String get chordsCapoOff => 'Désactivé';

  @override
  String chordsCapoFret(int fret) {
    return 'Case $fret';
  }

  @override
  String get chordsCapoDown => 'Capo une case plus bas';

  @override
  String get chordsCapoUp => 'Capo une case plus haut';

  @override
  String get chordsLeftHanded => 'Gaucher';

  @override
  String get chordsLeftHandedText => 'Inverse les positions';

  @override
  String get chordsInTable => 'Dans le tableau';

  @override
  String get chordsInTableBoth => 'Les deux';

  @override
  String get chordsInTableNumbers => 'Chiffres';

  @override
  String get chordsNotation => 'Notation';

  @override
  String get chordsNotationFull => 'Complète';

  @override
  String get chordsNotationJazz => 'Jazz';

  @override
  String chordsSpokenNumber(String number) {
    return 'chiffre $number';
  }

  @override
  String get progressionsPageTitle => 'Suites d’accords';

  @override
  String get progressionsPageNoChords =>
      'Aucun morceau n’a encore d’accords. Lancez un morceau et ouvrez Accords dans Lecture en cours.';

  @override
  String get progressionsPageStep => 'Chaque nombre est un degré de la gamme.';

  @override
  String progressionsPageDetected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suites d’accords connues détectées.',
      one: '$count suite d’accords connue détectée.',
      zero: 'Aucune suite d’accords connue pour l’instant.',
    );
    return '$_temp0';
  }

  @override
  String get progressionsPageYours => 'À vous';

  @override
  String get progressionsPageAdd => 'Ajouter votre suite';

  @override
  String progressionsPageEdit(String name) {
    return 'Modifier $name';
  }

  @override
  String progressionsPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'pop': 'Pop',
      'japanesePop': 'Pop japonaise',
      'kPop': 'K-pop',
      'cityPop': 'City pop',
      'jazz': 'Jazz',
      'gospelSoul': 'Gospel et soul',
      'bluesRock': 'Blues et rock',
      'folkCountry': 'Folk et country',
      'latinFlamenco': 'Latino et flamenco',
      'electronic': 'Électronique',
      'filmGames': 'Films et jeux',
      'classical': 'Classique et baroque',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get progressionsPageLoops => 'Boucles courantes';

  @override
  String get progressionsPageLoopsNote => 'Pas de nom usuel, seuls les chiffres s’affichent.';

  @override
  String progressionsPageSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
      zero: 'Aucun de vos morceaux pour l’instant',
    );
    return '$_temp0';
  }

  @override
  String progressionsPageInMinor(String numbers) {
    return 'En mineur : $numbers';
  }

  @override
  String get progressionsPageEndsMajor => 'Finit sur un accord majeur.';

  @override
  String get progressionsPageEndsMinor => 'Finit sur un accord mineur.';

  @override
  String progressionsPageBars(String bars, int last) {
    return 'Les accords durent $bars et $last mesures.';
  }

  @override
  String get progressionsPageMajorThree => 'Le 3 est un accord majeur.';

  @override
  String get progressionsPageMinorThree => 'Le 3 est un accord mineur.';

  @override
  String progressionSongsLine(String detail, String songs) {
    return '$detail · $songs';
  }

  @override
  String get progressionSongsNone => 'Aucun de vos morceaux n’a cette suite d’accords';

  @override
  String get progressionSongsDeleted => 'Vous avez supprimé cette suite';

  @override
  String get progressionSongsNotYet => 'Aucun morceau pour l’instant';

  @override
  String get ownProgressionNew => 'Nouvelle suite';

  @override
  String get ownProgressionEdit => 'Modifier la suite';

  @override
  String get ownProgressionName => 'Nom';

  @override
  String get ownProgressionNameHint => 'Comme Boucle pluvieuse';

  @override
  String get ownProgressionLoop => 'La boucle';

  @override
  String get ownProgressionLoopEmpty => 'Votre boucle s’affiche ici';

  @override
  String ownProgressionStart(int fewest, int most) {
    return 'Touchez les chiffres pour créer la boucle. Une boucle a de $fewest à $most étapes.';
  }

  @override
  String ownProgressionMoreSteps(int count, int fewest, int most) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ajoutez encore $count étapes.',
      one: 'Ajoutez encore $count étape.',
    );
    return '$_temp0 Une boucle en a de $fewest à $most.';
  }

  @override
  String get ownProgressionRepeats => 'Les étapes répétées comptent une seule fois.';

  @override
  String ownProgressionKnown(String name) {
    return 'C’est : $name. Suzu la connaît déjà, les morceaux s’affichent sous ce nom.';
  }

  @override
  String ownProgressionKnownBars(String name) {
    return 'Ce sont les accords de « $name », que Suzu connaît déjà. Les morceaux s’affichent sous ce nom quand chaque accord dure aussi longtemps que dans « $name ».';
  }

  @override
  String ownProgressionYoursAlready(String name) {
    return 'Vous avez déjà cette boucle : $name.';
  }

  @override
  String get ownProgressionNeedsName => 'Donnez-lui un nom pour l’enregistrer.';

  @override
  String get ownProgressionCounting => 'Recherche de vos morceaux avec cette boucle…';

  @override
  String ownProgressionSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de vos morceaux répètent cette boucle.',
      one: '$count de vos morceaux répète cette boucle.',
      zero:
          'Aucun de vos morceaux ne répète encore cette boucle. Suzu la cherche dans tous les morceaux aux accords analysés.',
    );
    return '$_temp0';
  }

  @override
  String get ownProgressionReady =>
      'Suzu cherche cette boucle dans tous les morceaux aux accords analysés.';

  @override
  String ownProgressionStep(int number) {
    return 'Étape $number';
  }

  @override
  String ownProgressionStepSpoken(int number, String step) {
    return 'Étape $number, $step';
  }

  @override
  String ownProgressionRemoveStep(int number) {
    return 'Retirer l’étape $number';
  }

  @override
  String get ownProgressionRemoveLast => 'Retirer la dernière étape';

  @override
  String get ownProgressionSignChoice => 'Bémol ou dièse';

  @override
  String get ownProgressionFlat => 'Bémol';

  @override
  String get ownProgressionNatural => 'Ni bémol ni dièse';

  @override
  String get ownProgressionSharp => 'Dièse';

  @override
  String get ownProgressionKindChoice => 'Majeur ou mineur';

  @override
  String get ownProgressionMajor => 'Majeur';

  @override
  String get ownProgressionMinor => 'Mineur';

  @override
  String get ownProgressionEither => 'L’un ou l’autre';

  @override
  String get ownProgressionPickStep =>
      'Touchez une étape ci-dessus pour la rendre bémol, dièse, majeure ou mineure.';

  @override
  String ownProgressionFull(int most) {
    return '$most étapes au maximum.';
  }

  @override
  String get ownProgressionExplain =>
      'Chaque nombre est un degré d’une gamme majeure, comme dans la liste. Suzu détecte aussi la boucle en mineur, et depuis n’importe quel accord.';

  @override
  String get ownProgressionSave => 'Enregistrer';

  @override
  String get ownProgressionSaveChanges => 'Enregistrer les modifications';

  @override
  String get ownProgressionDelete => 'Supprimer la suite';

  @override
  String ownProgressionSaved(String name) {
    return '« $name » enregistrée';
  }

  @override
  String ownProgressionChanged(String name) {
    return 'Modifications de « $name » enregistrées';
  }

  @override
  String ownProgressionUndoNameTaken(String name) {
    return 'Impossible d’annuler. Une autre suite s’appelle maintenant « $name ».';
  }

  @override
  String ownProgressionUndoLoopTaken(String name) {
    return 'Impossible d’annuler. « $name » a maintenant les anciens numéros.';
  }

  @override
  String ownProgressionDeleted(String name) {
    return '« $name » supprimée';
  }

  @override
  String ownProgressionFailed(String name) {
    return 'Impossible d’enregistrer « $name ». Réessayez.';
  }

  @override
  String ownProgressionDeleteFailed(String name) {
    return 'Impossible de supprimer « $name ». Réessayez.';
  }

  @override
  String get ownProgressionDiscardTitle => 'Abandonner vos changements ?';

  @override
  String get ownProgressionDiscardBody => 'La suite n’est pas encore enregistrée.';

  @override
  String get ownProgressionDiscardChangesBody => 'Vos changements ne sont pas encore enregistrés.';

  @override
  String get smartDiscardBody => 'La playlist intelligente n’est pas encore enregistrée.';

  @override
  String get ownProgressionKeepEditing => 'Continuer à modifier';

  @override
  String get ownProgressionDiscard => 'Abandonner';

  @override
  String get mapKindOther => 'Autres musiques';

  @override
  String get mapKindContemporaryClassical => 'Classique contemporaine';

  @override
  String get mapKindModernClassical => 'Classique moderne';

  @override
  String get mapKindRomanticClassical => 'Classique romantique';

  @override
  String mapKindStyleOfGenre(String style, String genre) {
    return '$style ($genre)';
  }

  @override
  String get genreBrass => 'Fanfares et marches';

  @override
  String get genreChildren => 'Musique pour enfants';

  @override
  String get genreFolk => 'Folk, musiques du monde et country';

  @override
  String get genreFunk => 'Funk et soul';

  @override
  String get genreHipHop => 'Hip-hop';

  @override
  String get genreStage => 'Films, jeux et scène';

  @override
  String get genreBlues => 'Blues';

  @override
  String get genreClassical => 'Classique';

  @override
  String get genreElectronic => 'Électronique';

  @override
  String get genreJazz => 'Jazz';

  @override
  String get genreLatin => 'Latino';

  @override
  String get genreNonMusic => 'Voix et sons';

  @override
  String get genrePop => 'Pop';

  @override
  String get genreReggae => 'Reggae';

  @override
  String get genreRock => 'Rock';

  @override
  String mapKindLineStyle(String genre) {
    return 'Fait partie de $genre';
  }

  @override
  String get mapKindLineGenre => 'Tous vos morceaux de ce type';

  @override
  String get mapKindLineGenreRest => 'Vos autres morceaux de ce type';

  @override
  String get mapKindLineOther => 'Morceaux et sons sans style';

  @override
  String get mapListIntro =>
      'La carte en mots : chaque type de musique et ses morceaux, les plus grands d’abord. Les morceaux d’un type se ressemblent.';

  @override
  String get mapListIntroNoKinds =>
      'Aucun de vos morceaux n’est encore sur la carte. Voici pourquoi :';

  @override
  String get mapListWalkLine =>
      'Choisissez des quartiers dans l’ordre ; leurs morceaux s’enchaînent';

  @override
  String mapListKindMeta(String songs, String line) {
    return '$songs · $line';
  }

  @override
  String mapListPlayKind(String kind) {
    return 'Lire $kind';
  }

  @override
  String mapListShowAll(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Voir les $countString morceaux';
  }

  @override
  String mapListShowAllLabel(int count, String kind) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Voir les $countString morceaux, $kind';
  }

  @override
  String get mapListShowFewer => 'Afficher moins';

  @override
  String mapListShowFewerLabel(String kind) {
    return 'Afficher moins, $kind';
  }

  @override
  String get mapListNotYet => 'Pas encore sur la carte';

  @override
  String get mapListNotYetLine => 'Ils arrivent dès qu’ils sont analysés';

  @override
  String get mapListFailed => 'Analyse impossible';

  @override
  String mapListFailedTitle(String name, int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name · $countString';
  }

  @override
  String get mapListFailedLine =>
      'Suzu n’a pas pu lire le son de ces morceaux, ils ne peuvent pas aller sur la carte. Ils se lisent ailleurs.';

  @override
  String mapListMixes(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Les longs mix ne sont pas sur la carte ($countString) : les morceaux d’un fichier diffèrent trop pour être placés.';
  }

  @override
  String mapKindPlayingFrom(String kind) {
    return 'Carte musicale · $kind';
  }

  @override
  String get mapWalkPlayingFrom => 'Votre balade sur la carte';

  @override
  String shuffleSnackFromMapWalk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0 de votre balade sur la carte';
  }

  @override
  String get homeMapTitle => 'Carte de votre musique';

  @override
  String get homeMapLine => 'Votre musique en petite ville. Touchez un quartier pour l’écouter.';

  @override
  String get homeMapNotYetLine => 'Commence quand des morceaux sont analysés';

  @override
  String get mapTitle => 'Carte musicale';

  @override
  String mapSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString morceaux',
      one: '$countString morceau',
    );
    return '$_temp0';
  }

  @override
  String mapSmallSign(String kind, int count) {
    return '$kind $count';
  }

  @override
  String mapTownLabel(String songs) {
    return 'Carte de $songs.';
  }

  @override
  String mapTownLabelWithList(String songs) {
    return 'Carte de $songs. Pour la liste des mêmes morceaux, utilisez Afficher en liste.';
  }

  @override
  String mapVisitLabel(String kind, String songs) {
    return '$kind, $songs. Visiter';
  }

  @override
  String mapVisitLabelOnWalk(String kind, String songs, int count, String numbers) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'étapes', one: 'étape');
    return '$kind, $songs, $_temp0 $numbers de votre balade. Visiter';
  }

  @override
  String mapTownWalkLabel(String town, String songs, int count) {
    return '$town Balade de $songs, $count étapes.';
  }

  @override
  String get mapTapHint => 'Touchez un quartier pour le visiter';

  @override
  String get mapWalkButton => 'Se balader entre les quartiers';

  @override
  String get mapDrawHint => 'Tracez d’un quartier au suivant. Vous pouvez revenir sur un quartier.';

  @override
  String get mapDrawScrollHint =>
      'Tracez d’un quartier au suivant. Faites défiler avec deux doigts.';

  @override
  String get mapDrawChooseFromList => 'Choisir dans une liste';

  @override
  String get mapDrawTooFewStops => 'Passez par au moins deux quartiers';

  @override
  String get mapWalkIntro =>
      'Touchez les quartiers dans l’ordre de visite. Vous pouvez revenir sur un quartier.';

  @override
  String get mapWalkNoStops => 'Aucune étape. Touchez un quartier ci-dessous.';

  @override
  String mapWalkStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count étapes.',
      one: '$count étape. Ajoutez-en une pour commencer.',
      zero: 'Ajoutez au moins 2 étapes.',
    );
    return '$_temp0';
  }

  @override
  String mapWalkMostStops(int count) {
    return '$count étapes. C’est le maximum d’une balade.';
  }

  @override
  String get mapWalkStopsLabel => 'Étapes dans l’ordre';

  @override
  String mapWalkRemoveStop(int number, String kind) {
    return 'Retirer l’étape $number, $kind';
  }

  @override
  String get mapWalkPlacesLabel => 'Quartiers : touchez pour ajouter une étape';

  @override
  String mapWalkAddStop(String kind, String songs) {
    return 'Ajouter $kind, $songs';
  }

  @override
  String mapWalkAddLastStop(String kind) {
    return 'Ajouter $kind (c’est déjà la dernière étape)';
  }

  @override
  String get mapWalkCancel => 'Annuler';

  @override
  String get mapWalkStart => 'Commencer la balade';

  @override
  String mapWalkCardTitle(String songs, int count) {
    return '$songs sur votre balade · $count étapes';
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
  String get mapWalkClear => 'Effacer la balade';

  @override
  String get mapWalkSave => 'Enregistrer en playlist';

  @override
  String mapWalkSaveSubtitle(String songs) {
    return 'Les $songs de votre balade y entrent, dans le même ordre.';
  }

  @override
  String mapWalkName(String from, String to) {
    return 'Balade de $from à $to';
  }

  @override
  String mapWalkNameBack(String from) {
    return 'Balade depuis $from et retour';
  }

  @override
  String mapWalkNameNumbered(String name, int number) {
    return '$name $number';
  }

  @override
  String get mapWalkCleared => 'Balade effacée';

  @override
  String mapNewsTitle(String names) {
    return 'Nouveau dans votre ville : $names';
  }

  @override
  String mapNewsTwo(String first, String second) {
    return '$first et $second';
  }

  @override
  String mapNewsThree(String first, String second, String third) {
    return '$first, $second et $third';
  }

  @override
  String mapNewsMore(String first, String second, int count) {
    return '$first, $second et $count autres';
  }

  @override
  String mapNewsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vous avez assez de morceaux de ces styles pour qu’ils aient chacun leur quartier.',
      one: 'Vous avez assez de morceaux de ce style pour qu’il ait son propre quartier.',
    );
    return '$_temp0';
  }

  @override
  String get mapNewsOk => 'OK';

  @override
  String get mapShowAsList => 'Afficher en liste';

  @override
  String get mapShowAsMap => 'Afficher en carte';

  @override
  String mapSoFar(int onMap, int total) {
    final intl.NumberFormat onMapNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String onMapString = onMapNumberFormat.format(onMap);
    final intl.NumberFormat totalNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Morceaux sur la carte pour l’instant : $onMapString sur $totalString.';
  }

  @override
  String get mapOthersJoin => 'Les autres arrivent dès qu’ils sont analysés.';

  @override
  String get mapAiOffTitle => 'La carte nécessite l’analyse des morceaux';

  @override
  String get mapAiOffText =>
      'Suzu place chaque morceau selon son son. Il faut Analyse des morceaux et suggestions, désactivée.';

  @override
  String get mapAiOffButton => 'Activer l’analyse des morceaux';

  @override
  String get mapNoSongsTitle => 'Pas encore de morceaux pour la carte';

  @override
  String get mapNoSongsText =>
      'Les longs mix et les morceaux impossibles à analyser ne sont pas sur la carte. « Afficher en liste » explique pourquoi.';

  @override
  String get mapEmptyTitle => 'Votre carte commence quand des morceaux sont analysés';

  @override
  String get mapEmptyText => 'Chaque morceau apparaît sur la carte dès qu’il est prêt.';

  @override
  String mapEmptyTextWithStatus(String status) {
    return '$status. Chaque morceau apparaît sur la carte dès qu’il est prêt.';
  }

  @override
  String mapPlaySong(String title, String artist) {
    return 'Lire $title, $artist';
  }

  @override
  String mapMoreSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'et $countString de plus';
  }

  @override
  String mapMoreSongsLabel(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Et $countString de plus : voir tous les morceaux en liste';
  }

  @override
  String get mapBackToTown => 'Revenir à toute la ville';

  @override
  String get mapBackInTown => 'Retour à toute la ville';

  @override
  String mapInsideLabel(String kind, String songs) {
    return '$kind : $songs, les plus écoutés d’abord';
  }

  @override
  String get songFileMenu => 'Enregistrer en fichier audio…';

  @override
  String get songFileTitle => 'Enregistrer en fichier audio';

  @override
  String songFileSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get songFileEditedWord => 'Modifié';

  @override
  String get songFileName => 'Nom du fichier';

  @override
  String get songFileNameEmpty => 'Saisissez un nom de fichier.';

  @override
  String songFileNameSign(String sign) {
    return '« $sign »';
  }

  @override
  String songFileNameSignAnd(String signs, String sign) {
    return '$signs et $sign';
  }

  @override
  String songFileNameSigns(String signs) {
    return 'Retirez $signs. Les noms de fichiers ne peuvent contenir / \\ : * ? \" < > |';
  }

  @override
  String songFileNameTooLong(int count) {
    return 'Les noms de fichiers font $count caractères au maximum.';
  }

  @override
  String songFileNameTaken(String file, String folder) {
    return 'Un fichier « $file » existe déjà dans « $folder ».';
  }

  @override
  String songFileUseName(String name) {
    return 'Utiliser « $name »';
  }

  @override
  String get songFileInsideNote => 'Tel que vous l’entendez. Le morceau reste intact.';

  @override
  String songFileInsideChanged(String sound) {
    return '$sound, modifié';
  }

  @override
  String songFileInsideEffects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count effets',
      one: '$count effet',
    );
    return '$_temp0';
  }

  @override
  String songFileInsideSpeed(String speed) {
    return 'vitesse $speed';
  }

  @override
  String songFileInsidePitch(String pitch) {
    return 'hauteur $pitch';
  }

  @override
  String get songFileEqualizer => 'Ajouter aussi votre égaliseur';

  @override
  String get songFileEqualizerNote =>
      'Intègre vos réglages d’égaliseur au son du nouveau fichier. Le morceau d’origine reste intact.';

  @override
  String get songFileEqualizerOff => 'Votre égaliseur est désactivé, il n’y a rien à ajouter.';

  @override
  String songFileFolderLabel(String folder) {
    return 'Dossier : $folder. Choisir un autre dossier';
  }

  @override
  String get songFileFolderInLibrary => 'Apparaît dans votre bibliothèque avec vos autres morceaux';

  @override
  String get songFileFolderOutside =>
      'Suzu ne cherche pas dans ce dossier, le fichier n’apparaîtra pas dans la bibliothèque';

  @override
  String songFileSize(String size) {
    return 'Environ $size';
  }

  @override
  String songFileSizeNote(String kind, String free) {
    return '$kind · $free libres';
  }

  @override
  String songFileKind(String type, int kbps) {
    return '$type, $kbps kbps';
  }

  @override
  String songFileKindLossless(String type) {
    return '$type, sans perte';
  }

  @override
  String get songFileCancel => 'Annuler';

  @override
  String get songFileSave => 'Enregistrer';

  @override
  String get songFileSavingTitle => 'Enregistrement du fichier audio';

  @override
  String songFileSavingName(String file) {
    return '« $file »';
  }

  @override
  String songFilePercent(int percent) {
    return '$percent %';
  }

  @override
  String get songFileSavingNote =>
      'Vous pouvez fermer ceci ou quitter Suzu. Cela continue, et vos notifications montrent l’avancement.';

  @override
  String get songFileSavingNoteQuiet => 'Vous pouvez fermer ceci ou quitter Suzu. Cela continue.';

  @override
  String get songFileGoesOn =>
      'L’enregistrement continue. Vos notifications montrent l’avancement.';

  @override
  String get songFileGoesOnQuiet => 'L’enregistrement continue.';

  @override
  String songFileStopped(String file) {
    return 'Enregistrement de « $file » arrêté. Rien n’est resté.';
  }

  @override
  String get songFileSavedTitle => 'Enregistré';

  @override
  String songFileSavedName(String file) {
    return '« $file » est enregistré';
  }

  @override
  String songFileSavedInLibrary(String folder, String size) {
    return 'Dans $folder · $size. Il est dans votre bibliothèque avec vos autres morceaux.';
  }

  @override
  String songFileSavedOutside(String folder, String size) {
    return 'Dans $folder · $size. Suzu ne cherche pas dans ce dossier, il n’est pas dans la bibliothèque. Ouvrez-le avec l’appli Fichiers.';
  }

  @override
  String get songFileSavedEffectsNote =>
      'Vos effets sont encore actifs. « Lire » les désactive, pour entendre le fichier tel qu’enregistré.';

  @override
  String get songFileSavedEffectsEqualizerNote =>
      'Vos effets et l’égaliseur sont encore actifs. « Lire » les désactive, pour entendre le fichier tel qu’enregistré.';

  @override
  String get songFileSavedEqualizerNote =>
      'Votre égaliseur est encore actif. « Lire » le désactive, pour entendre le fichier tel qu’enregistré.';

  @override
  String get songFileDone => 'Terminé';

  @override
  String songFileSavedMessage(String file) {
    return '« $file » enregistré';
  }

  @override
  String songFileSavedOutsideMessage(String file, String folder) {
    return '« $file » enregistré dans « $folder »';
  }

  @override
  String get songFileEffectsOff => 'Effets désactivés, pour entendre le fichier tel qu’enregistré';

  @override
  String get songFilePlayEffectsEqualizerOff =>
      'Effets et égaliseur désactivés, pour entendre le fichier tel qu’enregistré';

  @override
  String get songFilePlayEqualizerOff =>
      'Égaliseur désactivé, pour entendre le fichier tel qu’enregistré';

  @override
  String get songFilePlaySpeedPitchNormal =>
      'Vitesse et hauteur normales, pour entendre le fichier tel qu’enregistré';

  @override
  String get songFilePlaySpeedPitchEqualizerOff =>
      'Égaliseur désactivé, vitesse et hauteur normales, pour entendre le fichier tel qu’enregistré';

  @override
  String get songFileNoRoomTitle => 'Pas assez d’espace';

  @override
  String songFileNoRoom(String size, String free) {
    return 'Le fichier demande environ $size et votre téléphone a $free libres. Libérez de l’espace, puis réessayez.';
  }

  @override
  String get songFileFailedTitle => 'Impossible d’enregistrer le fichier';

  @override
  String songFileFailed(String file, String title) {
    return 'Un problème est survenu en enregistrant « $file ». Rien n’est resté, et « $title » est comme avant.';
  }

  @override
  String songFileFailedMessage(String file) {
    return 'Impossible d’enregistrer « $file »';
  }

  @override
  String get songFileTryAgain => 'Réessayer';

  @override
  String songFileMegabytes(String amount) {
    return '$amount Mo';
  }

  @override
  String get songFileChooseFolder => 'Choisir un dossier';

  @override
  String get songFileChooseFolderNote =>
      'Sur ce téléphone, choisissez un dossier avant d’enregistrer.';

  @override
  String get songFileOtherSave =>
      'Un autre morceau est en cours d’enregistrement. Vous pourrez enregistrer celui-ci ensuite.';

  @override
  String songFileKindNotSupported(String type) {
    return 'Les morceaux $type ne peuvent pas être enregistrés en nouveau fichier.';
  }

  @override
  String get songFileSongNotSupported =>
      'Ce morceau ne peut pas être enregistré en nouveau fichier.';

  @override
  String get songFileNameHidden => 'Les noms de fichiers ne peuvent pas commencer par un point.';

  @override
  String get songFileNameTooManyBytes => 'Ce nom est trop long pour un fichier. Raccourcissez-le.';

  @override
  String get songFileNoRoomLeft =>
      'Pas assez d’espace libre pour le fichier. Libérez de l’espace, puis réessayez.';

  @override
  String songFileFolderGone(String folder) {
    return 'Suzu ne peut plus utiliser ce dossier, rien n’a été enregistré. Touchez Réessayer, puis enregistrez dans « $folder » ou choisissez un autre dossier.';
  }

  @override
  String songFileSongUnreadable(String title) {
    return 'Impossible de lire « $title ». Vérifiez que son fichier est toujours sur votre téléphone.';
  }

  @override
  String songFileInterrupted(String file) {
    return 'L’appli s’est fermée avant d’enregistrer « $file ». Enregistrez-le à nouveau.';
  }

  @override
  String get songFileTooLarge =>
      'Le nouveau fichier serait trop gros pour ce stockage. Choisissez un dossier sur un autre stockage.';

  @override
  String get songFileTooLongForM4a => 'Ce morceau est trop long pour être enregistré en M4A.';

  @override
  String songFileSavedFolderUnknown(String size) {
    return 'Il fait $size. Il est dans le dossier choisi.';
  }

  @override
  String get songFileRowNote => 'Un nouveau fichier avec ce son. Le morceau reste intact.';

  @override
  String get songFileRowNothingSet => 'Réglez d’abord un effet, une vitesse ou une hauteur.';

  @override
  String get songFileRowEffectsOff => 'Les effets sont désactivés. Activez-les d’abord.';

  @override
  String songFileJobTitle(String file) {
    return 'Enregistrement de « $file »';
  }

  @override
  String songFileJobPercent(int percent) {
    return '$percent % · continue si vous fermez ceci';
  }

  @override
  String get songFileJobNote => 'Continue si vous fermez ceci';

  @override
  String get backupHoldsNotes => 'Notes personnelles sur les morceaux';

  @override
  String backupNotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '$count note',
      zero: 'Aucune',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreWarningStrongWithNotes =>
      'Cela remplace vos playlists, favoris, notes, notes personnelles, corrections de tags, paramètres, sons EQ & FX et suites d’accords actuels.';

  @override
  String get backupResultsConfirmTitle => 'Ajouter les résultats de votre ordinateur ?';

  @override
  String get backupResultsPromiseTitle => 'Rien d’autre ne change';

  @override
  String get backupResultsPromiseBody =>
      'Suzu les ajoute aux morceaux qui ne les ont pas encore. Vos playlists, favoris, notes, notes personnelles, corrections de tags, paramètres et fichiers de musique restent tels quels.';

  @override
  String get backupResultsAddAction => 'Ajouter';

  @override
  String get backupResultsAdding => 'Ajout…';

  @override
  String backupResultsAddedBothSnack(int analysisCount, int chordsCount) {
    String _temp0 = intl.Intl.pluralLogic(
      analysisCount,
      locale: localeName,
      other: '$analysisCount morceaux',
      one: '$analysisCount morceau',
    );
    String _temp1 = intl.Intl.pluralLogic(
      chordsCount,
      locale: localeName,
      other: '$chordsCount morceaux',
      one: '$chordsCount morceau',
    );
    return 'Analyse ajoutée à $_temp0 et accords à $_temp1';
  }

  @override
  String backupResultsAddedAnalysisSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Analyse ajoutée à $_temp0';
  }

  @override
  String backupResultsAddedChordsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Accords ajoutés à $_temp0';
  }

  @override
  String get backupResultsNothingToAddSnack =>
      'Rien à ajouter. Aucun morceau de ce téléphone n’a besoin de ces résultats.';

  @override
  String get memoriesTitle => 'Souvenirs';

  @override
  String get memoriesMonths =>
      'Mois, du plus récent au plus ancien. Balayez pour voir les précédents';

  @override
  String get memoriesWeeks =>
      'Semaines, de la plus récente à la plus ancienne. Balayez pour voir les précédentes';

  @override
  String get memoriesThisWeek => 'Cette semaine';

  @override
  String get memoriesLastWeek => 'La semaine dernière';

  @override
  String memoriesDates(String first, String last) {
    return '$first – $last';
  }

  @override
  String memoriesHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours heures',
      one: '$hours heure',
    );
    return '$_temp0';
  }

  @override
  String memoriesMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '$minutes minute',
    );
    return '$_temp0';
  }

  @override
  String memoriesSoFar(String time) {
    return 'Pour l’instant · $time';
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
      other: 'Le plus écouté · $count fois',
      two: 'Le plus écouté · deux fois',
      one: 'Le plus écouté · $count fois',
    );
    return '$_temp0';
  }

  @override
  String memoriesPlayedOnDay(int count, String day, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Le $day, vous avez écouté $title $count fois.',
      two: 'Le $day, vous avez écouté $title deux fois.',
      one: 'Le $day, vous avez écouté $title $count fois.',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstHeard(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux écoutés pour la première fois',
      one: '$count morceau écouté pour la première fois',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Votre première semaine avec Suzu : $count morceaux écoutés pour la première fois',
      one: 'Votre première semaine avec Suzu : $count morceau écouté pour la première fois',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Votre premier mois avec Suzu : $count morceaux écoutés pour la première fois',
      one: 'Votre premier mois avec Suzu : $count morceau écouté pour la première fois',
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
      'Les morceaux que vous écoutiez alors ne sont plus sur ce téléphone.';

  @override
  String get memoriesYearAgo => 'Il y a un an jour pour jour';

  @override
  String memoriesYearAgoPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Vous l’avez écouté $count fois ce jour-là.',
      two: 'Vous l’avez écouté deux fois ce jour-là.',
      one: 'Vous l’avez écouté $count fois ce jour-là.',
    );
    return '$_temp0';
  }

  @override
  String get memoriesEmptyTitle => 'Vos souvenirs commencent ici';

  @override
  String get memoriesEmptyText =>
      'Au fil de vos écoutes, Suzu garde pour vous chaque mois : le morceau le plus écouté, celui que vous avez remis encore et encore, et les morceaux écoutés pour la première fois.';

  @override
  String get memoriesWeeksNote => 'Chaque mois a sa propre page une fois terminé.';

  @override
  String get songNoteAdd => 'Ajouter une note personnelle';

  @override
  String get songNoteChange => 'Modifier la note personnelle';

  @override
  String get songNoteField => 'Votre note personnelle';

  @override
  String get songNoteHint => 'Où vous étiez, avec qui…';

  @override
  String get songNoteHelp =>
      'Vous seul la voyez. Elle s’affiche discrètement quand ce morceau repasse.';

  @override
  String songNoteHelpWritten(String date) {
    return 'Écrite le $date. Modifier le texte conserve cette date.';
  }

  @override
  String songNoteCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get songNoteEmpty => 'Écrivez d’abord quelques mots.';

  @override
  String get songNoteCancel => 'Annuler';

  @override
  String get songNoteSave => 'Enregistrer';

  @override
  String get songNoteDelete => 'Supprimer';

  @override
  String get songNoteSaved => 'Note personnelle enregistrée';

  @override
  String get songNoteChanged => 'Note personnelle modifiée';

  @override
  String get songNoteDeleted => 'Note personnelle supprimée';

  @override
  String get songNoteAddHint => 'Quelques mots sur ce morceau. Vous seul les voyez.';

  @override
  String songNoteWithDate(String date) {
    return 'Votre note personnelle · $date';
  }

  @override
  String songNoteQuoted(String words) {
    return '« $words »';
  }

  @override
  String get songNoteCardChange => 'Modifier';

  @override
  String get songNoteDeleteLabel => 'Supprimer la note personnelle';

  @override
  String get yourNotesTitle => 'Vos notes personnelles';

  @override
  String yourNotesPlay(String title, String words) {
    return 'Écouter $title. Votre note personnelle : $words';
  }

  @override
  String yourNotesChange(String title) {
    return 'Modifier la note personnelle sur $title';
  }

  @override
  String get yourNotesAdd => 'Ajouter une note personnelle au morceau en cours';

  @override
  String get yourNotesHint =>
      'Quelques mots sur l’endroit où vous étiez ou les personnes avec vous. Vous seul les voyez.';

  @override
  String songNotePlaying(String words, String date) {
    return 'Votre note personnelle : $words. Écrite le $date. La modifier';
  }

  @override
  String get deskTitle => 'Suzu sur votre bureau';

  @override
  String get deskClose => 'Fermer « Suzu sur votre bureau »';

  @override
  String get deskNight => 'Nuit : sombre et tamisé';

  @override
  String get deskChooseScene => 'Choisir une scène';

  @override
  String deskSceneOf(int n, int count) {
    return 'Scène $n sur $count';
  }

  @override
  String get deskSwipeHint => 'Balayez sur le côté pour changer de scène';

  @override
  String get deskScenes => 'Scènes';

  @override
  String get deskDimAtNight => 'Tamiser la nuit';

  @override
  String deskDimAtNightHint(String from, String to) {
    return 'De $from à $to, la scène devient sombre et tamisée.';
  }

  @override
  String get deskStaysOnNote =>
      'L’écran reste allumé tant que cette page est ouverte : mieux vaut brancher le chargeur.';

  @override
  String get deskSceneRecord => 'Platine vinyle';

  @override
  String get deskSceneCassette => 'Platine cassette';

  @override
  String get deskSceneRadio => 'Vieille radio';

  @override
  String get deskSceneComputer => 'PC, années 90';

  @override
  String get deskSceneNeon => 'Nuit néon';

  @override
  String get deskSceneCalm => 'Calme';

  @override
  String get deskPlaying => 'Lecture';

  @override
  String get deskPaused => 'En pause';

  @override
  String get deskRadioOffOn => 'ARRÊT · MARCHE';

  @override
  String get deskRadioTune => 'STATIONS';

  @override
  String get deskStartStop => 'Marche · Arrêt';

  @override
  String backupSizeGb(String gigabytes) {
    return '$gigabytes Go';
  }

  @override
  String get fullBackupSwitch => 'Inclure vos morceaux';

  @override
  String fullBackupSwitchSubtitle(String size) {
    return '« Sauvegarder maintenant » enregistre aussi tous les morceaux de votre bibliothèque, dans leurs dossiers. Environ $size. Les sauvegardes automatiques ne contiennent jamais les morceaux.';
  }

  @override
  String get fullBackupMusicCopied =>
      'Vos morceaux et leurs fichiers de paroles (.lrc) sont copiés dans la sauvegarde. Les fichiers sur votre téléphone restent tels quels. À la restauration, les fichiers de paroles ne reviennent que dans Music et Download.';

  @override
  String get fullBackupRunningTitle => 'Sauvegarde de vos morceaux';

  @override
  String fullBackupRunningBody(int done, int total, int percent) {
    return '$done morceaux sur $total · $percent %. Vous pouvez fermer l’appli.';
  }

  @override
  String fullBackupSavedSnack(int count, String folder, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Sauvegarde avec $_temp0 dans $folder/$fileName';
  }

  @override
  String fullBackupLeftOutTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return 'Sauvegarde enregistrée, mais il y manque $_temp0';
  }

  @override
  String fullBackupLeftOutBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu n’a pas pu lire ces morceaux. Ne les supprimez pas de votre téléphone.',
      one: 'Suzu n’a pas pu lire ce morceau. Ne le supprimez pas de votre téléphone.',
    );
    return '$_temp0';
  }

  @override
  String get fullBackupNoRoomTitle => 'Pas assez d’espace';

  @override
  String fullBackupNoRoomBody(String needed, String folder, String free) {
    return 'La sauvegarde demande $needed. $folder a $free libres. Rien n’a été enregistré.';
  }

  @override
  String fullBackupNoRoomUnknownBody(String needed, String folder) {
    return 'La sauvegarde demande $needed. $folder a moins d’espace libre. Rien n’a été enregistré.';
  }

  @override
  String get fullBackupCardLimitTitle => 'Cette carte SD n’accepte pas un fichier aussi gros';

  @override
  String fullBackupCardLimitBody(String needed) {
    return 'Son format accepte des fichiers de 4 Go au maximum ; cette sauvegarde demande $needed. Choisissez un dossier sur votre téléphone.';
  }

  @override
  String get fullBackupFailedTitle => 'La sauvegarde avec vos morceaux a échoué';

  @override
  String get fullBackupFailedBody => 'Vos sauvegardes précédentes et vos morceaux sont intacts.';

  @override
  String fullBackupFolderGoneBody(String folder) {
    return 'Suzu ne peut pas écrire dans « $folder ». Le dossier a peut-être été supprimé ou la carte SD retirée. Vos morceaux sont intacts.';
  }

  @override
  String get fullBackupNoSongReadableBody =>
      'Suzu n’a pu lire aucun de vos morceaux, rien n’a donc été enregistré. S’ils sont sur une carte SD, vérifiez qu’elle est dans votre téléphone.';

  @override
  String get fullBackupCutOffTitle => 'La sauvegarde avec vos morceaux a été interrompue';

  @override
  String get fullBackupCutOffBody => 'Refaites-la.';

  @override
  String get fullBackupCutOffSnack =>
      'La sauvegarde avec vos morceaux a été interrompue. Refaites-la.';

  @override
  String get fullBackupStoppedSnack => 'Sauvegarde arrêtée. Rien n’a été enregistré.';

  @override
  String get fullBackupNoSongsSnack =>
      'Aucun morceau à sauvegarder pour l’instant. Votre bibliothèque est vide.';

  @override
  String get fullBackupShow => 'Voir';

  @override
  String fullBackupRowTitle(String when) {
    return '$when · Avec les morceaux';
  }

  @override
  String songRestoreConfirmSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux',
      one: '$count morceau',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmAdded(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sont ajoutés à votre téléphone ($size).',
      one: '$count est ajouté à votre téléphone ($size).',
      zero: 'Aucun morceau n’est ajouté à votre téléphone.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sont déjà là.',
      one: '$count est déjà là.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmInTheWay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ont un autre fichier à leur place. Ce fichier reste, et le morceau est exclu.',
      one: '$count a un autre fichier à sa place. Ce fichier reste, et le morceau est exclu.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmToMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count vont dans le dossier Music, car Android ne laisse pas les applis écrire dans leur ancien dossier.',
      one:
          '$count va dans le dossier Music, car Android ne laisse pas les applis écrire dans son ancien dossier.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNotRestorable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ne peuvent pas être restaurés : ils sont abîmés, ou ce ne sont pas des morceaux.',
      one: '$count ne peut pas être restauré : il est abîmé, ou ce n’est pas un morceau.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNeverInBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Il manque $count autres morceaux dans la sauvegarde : Suzu n’a pas pu les lire quand elle a été faite.',
      one:
          'Il manque $count autre morceau dans la sauvegarde : Suzu n’a pas pu le lire quand elle a été faite.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreConfirmDamagedParts =>
      'Une partie de cette sauvegarde est abîmée : l’analyse des morceaux ou les accords qu’elle contient pourraient ne pas revenir.';

  @override
  String get songRestoreWarningRest =>
      'Aucun de vos fichiers de musique n’est modifié ni supprimé. L’appli sauvegarde d’abord l’état actuel, pour revenir en arrière.';

  @override
  String get songRestoreOldAndroidBody =>
      'Cette version d’Android ne permet pas à Suzu d’ajouter des morceaux. Décompressez d’abord le fichier dans votre dossier Music, puis restaurez-le ici.';

  @override
  String get songRestoreCloudTitle => 'Enregistrez d’abord ce fichier sur votre téléphone';

  @override
  String get songRestoreCloudBody =>
      'Suzu ne peut pas lire une sauvegarde avec des morceaux directement depuis une appli cloud.';

  @override
  String get songRestoreAccessTitle => 'Suzu a d’abord besoin d’accéder à votre musique';

  @override
  String get songRestoreAccessBody =>
      'L’appli pourra alors voir quels morceaux de cette sauvegarde sont déjà sur votre téléphone.';

  @override
  String get songRestoreNoRoomTitle => 'Pas assez d’espace pour les morceaux';

  @override
  String songRestoreNoRoomBody(String needed, String free) {
    return 'Ils demandent $needed ; votre téléphone a $free libres.';
  }

  @override
  String songRestoreNoRoomUnknownBody(String needed) {
    return 'Ils demandent $needed ; votre téléphone a moins d’espace libre.';
  }

  @override
  String get songRestoreWithoutSongs => 'Restaurer sans les morceaux';

  @override
  String get songRestoreBusySnack =>
      'Une sauvegarde ou une restauration est encore en cours. Réessayez quand elle sera terminée.';

  @override
  String get songRestoreRunningTitle => 'Récupération de vos morceaux';

  @override
  String songRestoreRunningBody(int done, int total) {
    return '$done sur $total';
  }

  @override
  String get songRestoreCheckingBody => 'Suzu vérifie quels morceaux sont là.';

  @override
  String get songRestoreRunningNote => 'Vous pouvez fermer ceci ou quitter l’appli. Suzu continue.';

  @override
  String get songRestoreFinishingTitle => 'Restauration de vos playlists…';

  @override
  String get songRestoreFinishingNote => 'Cela peut prendre une minute. Gardez Suzu ouverte.';

  @override
  String get songRestoreStoppedSnack =>
      'Restauration arrêtée. Les morceaux déjà ajoutés restent sur votre téléphone.';

  @override
  String get songRestoreStoppedNothingSnack => 'Restauration arrêtée. Rien n’a été modifié.';

  @override
  String get songRestoreFileGoneTitle => 'Suzu ne peut plus lire la sauvegarde';

  @override
  String get songRestoreFileGoneBody =>
      'Elle a peut-être été déplacée ou supprimée, ou la carte SD retirée.';

  @override
  String get songRestoreCutOffTitle => 'La restauration a été interrompue';

  @override
  String get songRestoreCutOffBody => 'Android a fermé Suzu avant le retour de tous les morceaux.';

  @override
  String get songRestoreFailedTitle => 'Suzu n’a pas pu récupérer tous les morceaux';

  @override
  String get songRestoreFailedBody => 'Un problème est survenu pendant la copie des morceaux.';

  @override
  String get songRestoreFilledUpBody =>
      'Votre téléphone est maintenant plein. Libérez d’abord de l’espace.';

  @override
  String songRestoreAddedStay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count morceaux ont été ajoutés et restent sur votre téléphone.',
      one: '$count morceau a été ajouté et reste sur votre téléphone.',
    );
    return '$_temp0';
  }

  @override
  String get songRestorePlaylistsSafeTitle => 'Vos playlists n’ont pas été modifiées';

  @override
  String get songRestoreAgainBody =>
      'Restaurez à nouveau cette sauvegarde pour continuer. Les morceaux déjà là sont ignorés.';

  @override
  String get songRestoreWaitTitle => 'Vos morceaux sont revenus. Restaurer aussi vos playlists ?';

  @override
  String songRestoreWaitFrom(String when) {
    return 'De la sauvegarde : $when';
  }

  @override
  String get songRestoreNotNow => 'Pas maintenant';

  @override
  String get songRestoreNotNowNote =>
      'Avec « Pas maintenant », vous pourrez toujours rouvrir la sauvegarde plus tard.';

  @override
  String songRestoreMissingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu ne trouve pas encore $count des morceaux restaurés',
      one: 'Suzu ne trouve pas encore $count des morceaux restaurés',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreMissingBody => 'Vos playlists n’ont pas été modifiées.';

  @override
  String get songRestoreMissingNote =>
      'Android a peut-être besoin d’un peu plus de temps pour répertorier les nouveaux morceaux. Si vous les avez supprimés, touchez « Restaurer quand même ».';

  @override
  String get songRestoreAnyway => 'Restaurer quand même';

  @override
  String get songRestoreNotFinishedTitle =>
      'Vos morceaux sont revenus. Vos playlists n’ont pas été modifiées';

  @override
  String get songRestoreNoAccessReason =>
      'Suzu n’est pas autorisée à voir votre musique. Autorisez l’accès à la musique pour continuer.';

  @override
  String get songRestoreScanReason => 'Suzu n’a pas pu vérifier la musique sur votre téléphone.';

  @override
  String get songRestoreUnreadableReason =>
      'Suzu n’a pas pu lire les playlists qu’elle avait gardées. Si un nouvel essai n’aide pas, rouvrez la sauvegarde. Les morceaux déjà là sont ignorés.';

  @override
  String get songRestoreNotSavedReason =>
      'Suzu n’a pas pu les enregistrer. Votre téléphone est peut-être plein.';

  @override
  String get songRestoreStillThereNote =>
      'Les playlists restent prêtes. Suzu vous le redemandera quand vous ouvrirez Restaurer une sauvegarde.';

  @override
  String get songRestoreLater => 'Plus tard';

  @override
  String songRestoreDoneFrom(String when) {
    return 'Date : $when';
  }

  @override
  String get songRestoreSongsRow => 'Morceaux';

  @override
  String songRestoreSongsAdded(int count, int here) {
    return 'Ajoutés : $count, déjà là : $here';
  }

  @override
  String get songRestoreFilesNotChanged => 'Aucun de vos fichiers de musique n’a été modifié.';

  @override
  String get songRestoreLeftOutHeader => 'Exclus';

  @override
  String get songRestoreReasonDamaged => 'Il est abîmé dans la sauvegarde';

  @override
  String get songRestoreReasonNeverInBackup =>
      'Suzu n’a pas pu le lire quand la sauvegarde a été faite';

  @override
  String get songRestoreReasonNoSong => 'Ce n’est pas un morceau';

  @override
  String get songRestoreReasonNotSupported => 'Cette version de Suzu ne peut pas le restaurer';

  @override
  String get songRestoreReasonInTheWay => 'Un autre fichier est à sa place';

  @override
  String get songRestoreReasonWriteFailed => 'Android ne l’a pas enregistré';

  @override
  String get songRestoreReasonNotFound => 'Suzu ne l’a pas trouvé sur votre téléphone';

  @override
  String get songRestoreFoldersHeader => 'Dossiers activés';

  @override
  String songRestoreFoldersBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Des morceaux restaurés sont dans ces dossiers, Suzu affiche donc leur musique maintenant.',
      one: 'Des morceaux restaurés sont dans ce dossier, Suzu affiche donc sa musique maintenant.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreFolderWasOff =>
      'Vous aviez désactivé ce dossier. Il est de nouveau activé.';

  @override
  String get songRestoreMovedHeader => 'Maintenant dans le dossier Music';

  @override
  String songRestoreMovedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Android ne laisse pas les applis écrire dans l’ancien dossier de ces morceaux.',
      one: 'Android ne laisse pas les applis écrire dans l’ancien dossier de ce morceau.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreHiddenNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count morceaux sont sur votre téléphone, mais pas dans votre bibliothèque : Android ne compte pas leur dossier comme de la musique (par exemple Ringtones).',
      one:
          '$count morceau est sur votre téléphone, mais pas dans votre bibliothèque : Android ne compte pas son dossier comme de la musique (par exemple Ringtones).',
    );
    return '$_temp0';
  }

  @override
  String songRestoreFolderOffNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count morceaux sont dans des dossiers que vous avez désactivés, ils ne sont donc pas dans votre bibliothèque. Vous pouvez changer cela dans Paramètres › Dossiers de musique.',
      one:
          '$count morceau est dans un dossier que vous avez désactivé, il n’est donc pas dans votre bibliothèque. Vous pouvez changer cela dans Paramètres › Dossiers de musique.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreUndoneSnack =>
      'État précédent rétabli. Les morceaux ajoutés restent sur votre téléphone.';

  @override
  String chordProgressionKeyUnsure(String key) {
    return 'Les mêmes accords se répètent, mais tous n’entrent pas dans la tonalité du morceau, $key. La tonalité est peut-être fausse, et les chiffres aussi.';
  }

  @override
  String progressionsPageAlso(String numbers) {
    return 'Aussi $numbers';
  }

  @override
  String get playbackKeepQueue => 'Garder la file d’attente';

  @override
  String get playbackKeepQueueSubtitle =>
      'Si vous fermez Suzu ou redémarrez le téléphone, votre morceau et la file d’attente seront là la prochaine fois, en pause.';

  @override
  String get speedPitchPitchDown => 'Baisser la hauteur';

  @override
  String get speedPitchPitchUp => 'Monter la hauteur';

  @override
  String get chordProgressionOnlyThisSongs =>
      'La boucle propre à ce morceau. Elle ne figure pas dans la liste des suites d’accords.';

  @override
  String get progressionsPageAllGenres => 'Tout';

  @override
  String get progressionsPageGenres => 'Genres';
}
