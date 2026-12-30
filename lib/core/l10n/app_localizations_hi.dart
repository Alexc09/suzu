// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'Suzu';

  @override
  String get navHome => 'होम';

  @override
  String get navLibrary => 'लाइब्रेरी';

  @override
  String get navPlaylists => 'प्लेलिस्ट';

  @override
  String get navSearch => 'खोजें';

  @override
  String get topBarSettings => 'सेटिंग';

  @override
  String get topBarMenuStats => 'आँकड़े';

  @override
  String get topBarMore => 'और विकल्प';

  @override
  String get topBarRescanStarted => 'आपके म्यूज़िक फ़ोल्डर जाँचे जा रहे हैं…';

  @override
  String get back => 'वापस';

  @override
  String get close => 'बंद करें';

  @override
  String get moreOptions => 'और विकल्प';

  @override
  String get pageSettings => 'सेटिंग';

  @override
  String get pageStats => 'आपके आँकड़े';

  @override
  String get unknownArtist => 'अज्ञात कलाकार';

  @override
  String get unknownAlbum => 'अज्ञात एल्बम';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
      zero: 'कोई गाना नहीं',
    );
    return '$_temp0';
  }

  @override
  String mixMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount गाने',
      one: '$songCount गाना',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount में गायन',
      one: '$singingCount में गायन',
      zero: 'गायन नहीं',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get mixMoodCalm => 'सुकून भरा';

  @override
  String get mixMoodEnergetic => 'जोशीला';

  @override
  String get mixOnHome => 'होम पर';

  @override
  String aiTagSure(String styles) {
    return 'सुनने में: $styles';
  }

  @override
  String aiTagMaybe(String styles) {
    return 'शायद $styles';
  }

  @override
  String get aiTagUnsure => 'स्टाइल: पक्का नहीं';

  @override
  String aiTagFixedByYou(String styles) {
    return 'सुनने में: $styles। आपने ठीक किया';
  }

  @override
  String songMoreFor(String title) {
    return '$title के लिए और विकल्प';
  }

  @override
  String get songNowPlaying => 'अभी चल रहा है';

  @override
  String get miniPlayerOpen => 'अभी चल रहा है स्क्रीन खोलें';

  @override
  String get play => 'चलाएँ';

  @override
  String get pause => 'रोकें';

  @override
  String get next => 'अगला';

  @override
  String get previous => 'पिछला';

  @override
  String get undoFailed => 'अनडू नहीं हो सका।';

  @override
  String get undoTryAgain => 'फिर से कोशिश करें';

  @override
  String get saveFailed => 'सेव नहीं हो सका। कुछ भी नहीं बदला।';

  @override
  String get soundSaveFailed => 'सेव नहीं हो सका। बंद होने पर Suzu यह बदलाव भूल सकता है।';

  @override
  String get undo => 'अनडू';

  @override
  String get loading => 'लोड हो रहा है';

  @override
  String get sheetDragHandle => 'बंद करने के लिए नीचे खींचें';

  @override
  String get libraryTabSongs => 'गाने';

  @override
  String get libraryTabAlbums => 'एल्बम';

  @override
  String get libraryTabArtists => 'कलाकार';

  @override
  String get libraryTabFolders => 'फ़ोल्डर';

  @override
  String get libraryTabStyles => 'स्टाइल';

  @override
  String librarySongsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $shown गाने',
      one: '$total में से $shown गाना',
    );
    return '$_temp0';
  }

  @override
  String librarySortButtonLabel(String choice) {
    return 'क्रम: $choice। बदलें';
  }

  @override
  String librarySortChoice(String key, String direction) {
    return '$key · $direction';
  }

  @override
  String get librarySortSheetTitle => 'गानों का क्रम';

  @override
  String get librarySortTitle => 'शीर्षक';

  @override
  String get librarySortTitleHint => 'गाने का नाम';

  @override
  String get librarySortArtist => 'कलाकार';

  @override
  String get librarySortArtistHint => 'बिना कलाकार वाले गाने आखिर में';

  @override
  String get librarySortAlbum => 'एल्बम';

  @override
  String get librarySortAlbumHint => 'बिना एल्बम वाले गाने आखिर में';

  @override
  String get librarySortDateAdded => 'जोड़ने की तारीख';

  @override
  String get librarySortDateAddedHint => 'फ़ाइल फ़ोन में कब आई';

  @override
  String get librarySortYear => 'रिलीज़ का साल';

  @override
  String librarySortYearHint(int withYear, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $withYear गानों के',
      one: '$total में से $withYear गाने के',
    );
    return '$_temp0 टैग में साल है। बाकी आखिर में आते हैं।';
  }

  @override
  String get librarySortLength => 'अवधि';

  @override
  String get librarySortLengthHint => 'हर गाना कितना लंबा है';

  @override
  String get librarySortOrder => 'क्रम';

  @override
  String get librarySortAToZ => 'A से Z';

  @override
  String get librarySortZToA => 'Z से A';

  @override
  String get librarySortOldestFirst => 'सबसे पुराने पहले';

  @override
  String get librarySortNewestFirst => 'सबसे नए पहले';

  @override
  String get librarySortShortestFirst => 'सबसे छोटे पहले';

  @override
  String get librarySortLongestFirst => 'सबसे लंबे पहले';

  @override
  String get libraryDone => 'हो गया';

  @override
  String get libraryNoYear => 'साल नहीं';

  @override
  String get libraryFilter => 'फ़िल्टर';

  @override
  String libraryFilterOn(int count) {
    return 'फ़िल्टर, $count चालू';
  }

  @override
  String libraryFilterRemove(String name) {
    return '$name फ़िल्टर हटाएँ';
  }

  @override
  String get libraryFilterClearAll => 'सब हटाएँ';

  @override
  String get libraryFiltersCleared => 'फ़िल्टर हटा दिए गए';

  @override
  String get libraryFilterEmptyTitle => 'इन फ़िल्टर से कोई गाना मेल नहीं खाता';

  @override
  String get libraryFilterEmptyText => 'ऊपर से कोई फ़िल्टर हटाएँ, या सब हटा दें।';

  @override
  String get libraryFilterClearFilters => 'फ़िल्टर हटाएँ';

  @override
  String get libraryFilterSheetTitle => 'गाने फ़िल्टर करें';

  @override
  String get libraryFilterSheetSubtitle =>
      'एक समूह में गाना आपकी किसी भी पसंद से मेल खा सकता है। अलग-अलग समूहों में सभी से मेल ज़रूरी है।';

  @override
  String get libraryFilterAnalysingNote =>
      'अभी तक सिर्फ़ विश्लेषण हो चुके गानों में स्टाइल, मूड, टेम्पो और दूसरे टैग हैं। बाकी विश्लेषण पूरा होने पर जुड़ेंगे।';

  @override
  String get libraryFilterName => 'नाम';

  @override
  String get libraryFilterNameHint => 'शीर्षक या कलाकार';

  @override
  String get libraryFilterNameLabel => 'शीर्षक या कलाकार में शामिल';

  @override
  String libraryFilterNameChip(String name) {
    return '“$name”';
  }

  @override
  String get libraryFilterAnyTime => 'कभी भी';

  @override
  String get libraryFilterThisYear => 'इस साल';

  @override
  String get libraryFilterLastYear => 'पिछले साल';

  @override
  String libraryFilterYearAndOlder(String year) {
    return '$year और उससे पुराने';
  }

  @override
  String get libraryFilterAddedThisYear => 'इस साल जोड़े गए';

  @override
  String get libraryFilterAddedLastYear => 'पिछले साल जोड़े गए';

  @override
  String libraryFilterAddedYear(String year) {
    return '$year में जोड़े गए';
  }

  @override
  String libraryFilterAddedYearAndOlder(String year) {
    return '$year या उससे पहले जोड़े गए';
  }

  @override
  String get libraryFilterRating => 'रेटिंग';

  @override
  String get libraryFilterRatingGroup => 'रेटिंग, कम से कम';

  @override
  String get libraryFilterRatingAny => 'कोई भी रेटिंग';

  @override
  String libraryFilterStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars स्टार या ज़्यादा',
      one: '$stars स्टार या ज़्यादा',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterFiveStars => '5 स्टार';

  @override
  String libraryFilterRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
      zero: 'कोई गाना नहीं',
    );
    return ' · $_temp0';
  }

  @override
  String get libraryFilterRatingNone =>
      'यहाँ अभी कोई रेटिंग वाला गाना नहीं है। गाने की जानकारी में जाकर गाने को स्टार दें।';

  @override
  String get libraryFilterStyle => 'स्टाइल';

  @override
  String get libraryFilterFindStyle => 'स्टाइल खोजें';

  @override
  String libraryFilterStyleNote(int shown, int total) {
    return '$total में से $shown सबसे बड़े स्टाइल दिख रहे हैं। बाकी के लिए टाइप करें।';
  }

  @override
  String get libraryFilterKeepTyping => 'और देखने के लिए टाइप करते रहें।';

  @override
  String libraryFilterNoStyle(String query) {
    return 'किसी स्टाइल के नाम में “$query” नहीं है।';
  }

  @override
  String get libraryFilterLanguage => 'गाने की भाषा';

  @override
  String get libraryFilterVoice => 'आवाज़';

  @override
  String get libraryFilterVocals => 'गायन वाले';

  @override
  String get libraryFilterInstrumental => 'सिर्फ़ संगीत';

  @override
  String moodName(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'सुकून भरा',
      'happy': 'खुश',
      'sad': 'उदास',
      'aggressive': 'उग्र',
      'party': 'पार्टी',
      'other': 'अकूस्टिक',
    });
    return '$_temp0';
  }

  @override
  String moodNameLower(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'सुकून भरा',
      'happy': 'खुश',
      'sad': 'उदास',
      'aggressive': 'उग्र',
      'party': 'पार्टी',
      'other': 'अकूस्टिक',
    });
    return '$_temp0';
  }

  @override
  String get libraryFilterMood => 'मूड';

  @override
  String get libraryFilterTempo => 'टेम्पो';

  @override
  String get libraryTempoAny => 'कोई भी टेम्पो';

  @override
  String libraryTempoUnder(int bpm) {
    return '$bpm BPM से कम';
  }

  @override
  String libraryTempoAndUp(int bpm) {
    return '$bpm BPM और ज़्यादा';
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
  String get libraryTempoSlow => 'धीमा';

  @override
  String get libraryTempoMedium => 'मध्यम';

  @override
  String get libraryTempoFast => 'तेज़';

  @override
  String libraryTempoPresetUnder(int bpm) {
    return '$bpm से कम';
  }

  @override
  String libraryTempoPresetRange(int low, int high) {
    return '$low–$high';
  }

  @override
  String libraryTempoPresetAndUp(int bpm) {
    return '$bpm और ज़्यादा';
  }

  @override
  String libraryFilterShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count गाने दिखाएँ',
      one: '$count गाना दिखाएँ',
    );
    return '$_temp0';
  }

  @override
  String libraryFilterShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने दिखाएँ',
      one: '$count गाना दिखाएँ',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterNoMatch => 'कोई गाना मेल नहीं खाता';

  @override
  String libraryFolderSummary(int folders, int songs) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders फ़ोल्डर',
      one: '$folders फ़ोल्डर',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs गाने',
      one: '$songs गाना',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get libraryMusicRoot => '(म्यूज़िक का मुख्य फ़ोल्डर)';

  @override
  String get libraryPlayNext => 'अगला चलाएँ';

  @override
  String get libraryAddToEndOfQueue => 'कतार के आखिर में जोड़ें';

  @override
  String get libraryAddToPlaylist => 'प्लेलिस्ट में जोड़ें…';

  @override
  String get libraryGoToAlbum => 'एल्बम पर जाएँ';

  @override
  String get libraryGoToArtist => 'कलाकार पर जाएँ';

  @override
  String get libraryLoadError => 'आपके गाने लोड नहीं हो सके।';

  @override
  String get libraryTryAgain => 'फिर से कोशिश करें';

  @override
  String get stylesAnalysingText =>
      'गिनती में अब तक विश्लेषण हुए गाने हैं। विश्लेषण आगे बढ़ने पर यह बढ़ेगी।';

  @override
  String stylesAnalysisPausedText(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$total में से $done गाने पूरे। गिनती में अब तक विश्लेषण हुए गाने हैं।',
      zero: 'गिनती में अब तक विश्लेषण हुए गाने हैं।',
    );
    return '$_temp0';
  }

  @override
  String get stylesAnalysisNotRunningText =>
      'विश्लेषण नहीं चल रहा, इसलिए गिनती में सिर्फ़ ये गाने हैं। इसे सेटिंग › AI फ़ीचर में शुरू करें।';

  @override
  String stylesSongsSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'अब तक $count गाने',
      one: 'अब तक $count गाना',
    );
    return '$_temp0';
  }

  @override
  String get stylesPinned => 'पिन किए गए';

  @override
  String get stylesPickLabels => 'लेबल चुनें';

  @override
  String get stylesNothingPinned =>
      'कुछ भी पिन नहीं है। अपनी पसंद के स्टाइल चुनने के लिए “लेबल चुनें” पर टैप करें।';

  @override
  String stylesLabelMeta(String group, String songs) {
    return '$group · $songs';
  }

  @override
  String get stylesLanguageSung => 'गाने की भाषा';

  @override
  String get stylesMoreStyles => 'और स्टाइल';

  @override
  String stylesStyleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count स्टाइल',
      one: '$count स्टाइल',
    );
    return '$_temp0';
  }

  @override
  String stylesShowAll(int count) {
    return 'सभी $count स्टाइल, समूह के हिसाब से दिखाएँ';
  }

  @override
  String get stylesShowFewer => 'कम दिखाएँ';

  @override
  String get stylesLanguagesSung => 'गानों की भाषाएँ';

  @override
  String stylesLanguageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count भाषाएँ',
      one: '$count भाषा',
    );
    return '$_temp0';
  }

  @override
  String get stylesHiddenByYou => 'आपने छिपाए';

  @override
  String get stylesShowAgain => 'फिर से दिखाएँ';

  @override
  String stylesShowsAgain(String label) {
    return '$label अब स्टाइल में फिर दिखेगा';
  }

  @override
  String get stylesBeforeTitle => 'विश्लेषण के बाद स्टाइल दिखेंगे';

  @override
  String stylesBeforeText(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से 0 गाने',
      one: '$total में से 0 गाना',
    );
    return 'ऐप आपके फ़ोन पर हर गाना एक बार सुनता है और उसे J-pop या Ambient जैसे स्टाइल में रखता है। अभी शुरू नहीं हुआ है: अब तक $_temp0।';
  }

  @override
  String get stylesBeforeStartedText =>
      'ऐप आपके फ़ोन पर हर गाना एक बार सुनता है और उसे J-pop या Ambient जैसे स्टाइल में रखता है। पहले स्टाइल जल्द ही यहाँ दिखेंगे।';

  @override
  String get stylesBeforeCheck => 'गाने, एल्बम, कलाकार और फ़ोल्डर हमेशा की तरह काम करते हैं।';

  @override
  String get stylesMoveUp => 'ऊपर ले जाएँ';

  @override
  String get stylesMoveDown => 'नीचे ले जाएँ';

  @override
  String stylesDragHandle(String label) {
    return '$label का क्रम बदलें';
  }

  @override
  String get stylesPickerSubtitle =>
      'पिन किए लेबल स्टाइल टैब में सबसे पहले दिखते हैं। सिर्फ़ आपके गानों वाले लेबल सूची में हैं।';

  @override
  String get stylesPickerSearch => 'स्टाइल या भाषा लिखें, जैसे K-pop';

  @override
  String get stylesPickerFieldLabel => 'स्टाइल और भाषाएँ खोजें';

  @override
  String get stylesPickerMostSongs => 'सबसे ज़्यादा गाने';

  @override
  String stylesPickerLabelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count लेबल',
      one: '$count लेबल',
    );
    return '$_temp0';
  }

  @override
  String get stylesPickerNoMatchTitle => 'इस लेबल वाले गाने अभी नहीं हैं';

  @override
  String get stylesPickerNoMatchText =>
      'सिर्फ़ वही स्टाइल और भाषाएँ सूची में हैं जो आपके गानों में हैं।';

  @override
  String get stylesPin => 'पिन करें';

  @override
  String get stylesPinToStyles => 'स्टाइल में पिन करें';

  @override
  String get stylesUnpinFromStyles => 'स्टाइल से अनपिन करें';

  @override
  String get stylesHideLabel => 'यह लेबल छिपाएँ';

  @override
  String stylesHidden(String label) {
    return '$label अब स्टाइल से छिपा है';
  }

  @override
  String stylesTip(String label) {
    return 'कोई गलत गाना है? उसके पास ⋮ पर टैप करें, फिर “$label नहीं” चुनें।';
  }

  @override
  String stylesNotLabel(String label) {
    return '$label नहीं';
  }

  @override
  String stylesRemovedFrom(String label) {
    return '$label से हटाया गया';
  }

  @override
  String get stylesRemovedByYou => 'आपने हटाए';

  @override
  String stylesYouSaidNot(String label) {
    return 'आपने कहा: $label नहीं';
  }

  @override
  String get stylesPutBack => 'वापस रखें';

  @override
  String stylesPutBackIn(String label) {
    return '$label में वापस रखें';
  }

  @override
  String get stylesChangesStay => 'आपके बदलाव बने रहते हैं। नया विश्लेषण उन्हें कभी नहीं हटाता।';

  @override
  String get stylesNotStartedTitle => 'विश्लेषण जारी है…';

  @override
  String get stylesNotStartedText => 'ऐप के सुनने के बाद गाने यहाँ दिखेंगे।';

  @override
  String get stylesEmptyText => 'आपने सभी हटा दिए हैं। नीचे से कोई भी वापस रखें।';

  @override
  String get stylesSortTitle => 'स्टाइल का क्रम';

  @override
  String get stylesSortSubtitle => 'स्टाइल टैब में और स्टाइल के लिए';

  @override
  String get stylesSortMost => 'सबसे ज़्यादा गाने';

  @override
  String get stylesSortMostHint => 'सबसे बड़े स्टाइल पहले';

  @override
  String get stylesSortFewest => 'सबसे कम गाने';

  @override
  String get stylesSortFewestHint => 'सबसे छोटे स्टाइल पहले';

  @override
  String get stylesSortAToZ => 'A से Z';

  @override
  String get stylesSortAToZHint => 'नाम से';

  @override
  String get stylesSortFamily => 'स्टाइल परिवार से';

  @override
  String get stylesSortFamilyHint => 'समूहों में, जैसे Pop या Classical';

  @override
  String stylesSortButtonLabel(String order) {
    return 'स्टाइल का क्रम: $order। बदलें';
  }

  @override
  String stylesShowAllPlain(int count) {
    return 'सभी $count स्टाइल दिखाएँ';
  }

  @override
  String get stylesHoldToHide => 'कोई भाषा छिपाने के लिए उसे दबाए रखें।';

  @override
  String stylesHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '“$label” छिपाया। इसके $count गाने बने रहेंगे।',
      one: '“$label” छिपाया। इसका $count गाना बना रहेगा।',
      zero: '“$label” छिपाया।',
    );
    return '$_temp0';
  }

  @override
  String get stylesEmptyNow => 'यहाँ कोई गाना नहीं';

  @override
  String get stylesEmptyYet => 'यहाँ अभी कोई गाना नहीं';

  @override
  String get mixesAllTitle => 'सभी साउंड मिक्स';

  @override
  String mixesInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return 'आपके $_temp0, आवाज़ के आधार पर आपके फ़ोन में समूहों में बाँटे गए। हर गाना एक मिक्स में है।';
  }

  @override
  String get mixesOnHomeNow => 'अभी होम पर';

  @override
  String get mixesMore => 'और मिक्स';

  @override
  String get mixesHiddenFromHome => 'होम से छिपाए गए';

  @override
  String get mixesShowOnHome => 'होम पर फिर दिखाएँ';

  @override
  String mixesShowOnHomeLabel(String title) {
    return '$title को होम पर फिर दिखाएँ';
  }

  @override
  String mixesShowsOnHomeAgain(String title) {
    return '“$title” होम पर फिर दिख सकता है';
  }

  @override
  String get mixesFootnote =>
      'होम इन्हें आपके पिछली बार सुने गानों और दिन के समय के हिसाब से बदलता है। देर रात में शांत मिक्स पहले आते हैं।';

  @override
  String mixesNamesTitle(String names) {
    return '$names और अन्य';
  }

  @override
  String mixesFullTitle(String mood, String names) {
    return '$mood · $names और अन्य';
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
    return 'सुनने में $styles';
  }

  @override
  String mixesGuessLanguage(String language) {
    return 'ज़्यादातर $language';
  }

  @override
  String mixesGuessStylesAndLanguage(String styles, String language) {
    return 'सुनने में $styles · ज़्यादातर $language';
  }

  @override
  String mixesPageMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount गाने',
      one: '$songCount गाना',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount में गायन',
      one: '$singingCount में गायन',
      zero: 'गायन नहीं',
    );
    return '$_temp0 · $_temp1 · आवाज़ से चुने गए';
  }

  @override
  String get mixesSoundsLike => 'इन जैसा लगता है';

  @override
  String get mixesPlay => 'चलाएँ';

  @override
  String get mixesPlayNext => 'अगला चलाएँ';

  @override
  String get mixesAddToEnd => 'कतार के आखिर में जोड़ें';

  @override
  String get mixesAddedToEnd => 'कतार के आखिर में जोड़ा गया';

  @override
  String get mixesSongIsPlaying => 'यह गाना अभी चल रहा है';

  @override
  String get mixesEmptyTitle => 'अभी कोई साउंड मिक्स नहीं';

  @override
  String get mixesEmptyMessage => 'आपके गानों का विश्लेषण होने पर साउंड मिक्स यहाँ दिखेंगे।';

  @override
  String get mixesLoadError => 'साउंड मिक्स लोड नहीं हो सके';

  @override
  String get mixesTryAgain => 'फिर से कोशिश करें';

  @override
  String get mixesOneTitle => 'साउंड मिक्स';

  @override
  String get libraryScanFindingSongs => 'गाने खोजे जा रहे हैं…';

  @override
  String get libraryScanSavingChanges => 'आपकी लाइब्रेरी अपडेट हो रही है…';

  @override
  String libraryScanSongsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने मिले',
      one: '$count गाना मिला',
      zero: 'कोई गाना नहीं मिला',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNewSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count नए गाने जोड़े गए',
      one: '$count नया गाना जोड़ा गया',
      zero: 'कोई नया गाना नहीं मिला',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNoChanges(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return 'कोई बदलाव नहीं। $_temp0। $time पर जाँचा गया।';
  }

  @override
  String libraryScanChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return 'लाइब्रेरी अपडेट हो गई। अब $_temp0।';
  }

  @override
  String get libraryScanFailed => 'आपका म्यूज़िक जाँचा नहीं जा सका। फिर से कोशिश करें।';

  @override
  String get libraryScanAccessLostTitle => 'म्यूज़िक की अनुमति बंद हो गई';

  @override
  String get libraryScanAccessLostMessage =>
      'Android ने इसे बंद कर दिया, आम तौर पर सिस्टम अपडेट के बाद। अनुमति वापस मिलने तक ऐप गाने चला या खोज नहीं सकता।';

  @override
  String get libraryScanTurnBackOn => 'फिर से चालू करें';

  @override
  String get libraryScanTryAgain => 'फिर से कोशिश करें';

  @override
  String get libraryScanRescan => 'लाइब्रेरी दोबारा स्कैन करें';

  @override
  String get libraryScanRescanToApply => 'इन फ़ोल्डर के साथ दोबारा स्कैन करें';

  @override
  String libraryScanFolderRoot(String folder) {
    return 'सीधे $folder में पड़े गाने';
  }

  @override
  String get libraryScanFolderSeparator => ' › ';

  @override
  String libraryScanFolderSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0';
  }

  @override
  String libraryScanFolderSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0 · छोड़े गए';
  }

  @override
  String libraryScanShowAllFolders(int count) {
    return 'सभी $count फ़ोल्डर दिखाएँ';
  }

  @override
  String libraryScanFoldersHeader(int count) {
    return 'फ़ोल्डर · $count';
  }

  @override
  String get libraryScanNoFoldersTitle => 'कोई म्यूज़िक नहीं मिला';

  @override
  String get libraryScanNoFoldersMessage =>
      'इस फ़ोन में अभी कोई गाना नहीं है। Music या Download फ़ोल्डर में म्यूज़िक कॉपी करें, फिर दोबारा कोशिश करें।';

  @override
  String get libraryScanFoldersFailed => 'आपके फ़ोल्डर की सूची नहीं बन सकी।';

  @override
  String get libraryScanFoldersPageTitle => 'म्यूज़िक फ़ोल्डर';

  @override
  String libraryScanSummaryLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'गाने आपकी लाइब्रेरी में',
      one: 'गाना आपकी लाइब्रेरी में',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummaryAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count फ़ोल्डर से। किसी फ़ोल्डर के गाने हटाने के लिए उसका टिक हटाएँ।',
      one: '$count फ़ोल्डर से।',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummarySkipped(int folderCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: '$folderCount फ़ोल्डर',
      one: '$folderCount फ़ोल्डर',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount गाने',
      one: '$songCount गाना',
    );
    String _temp2 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: '$folderCount फ़ोल्डर के गाने',
      one: '$folderCount फ़ोल्डर के गाने',
    );
    return 'छोड़े गए: $_temp0, जिनमें $_temp1। $_temp2 ऐप से बाहर रहेंगे, पर हटाए नहीं जाएँगे।';
  }

  @override
  String get libraryScanTickAll => 'सभी फ़ोल्डर पर टिक करें';

  @override
  String get libraryScanNoFolderTicked => 'कम से कम एक फ़ोल्डर पर टिक करें।';

  @override
  String libraryScanSongsAfterRescan(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return 'इन फ़ोल्डर के साथ दोबारा स्कैन के बाद $_temp0।';
  }

  @override
  String get libraryScanLeaveTitle => 'इन फ़ोल्डर के साथ दोबारा स्कैन करें?';

  @override
  String libraryScanLeaveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return 'दोबारा स्कैन के बाद $_temp0। “खारिज करें” दबाने पर आपकी लाइब्रेरी जैसी है वैसी रहेगी।';
  }

  @override
  String get libraryScanLeaveRescan => 'दोबारा स्कैन करें';

  @override
  String get libraryScanLeaveDiscard => 'खारिज करें';

  @override
  String get musicPlacesHeader => 'म्यूज़िक खोजने की जगहें';

  @override
  String musicPlacesInternalSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return 'इंटरनल स्टोरेज · $_temp0';
  }

  @override
  String get musicPlacesInternalNone => 'इंटरनल स्टोरेज · कोई गाना नहीं मिला';

  @override
  String get musicPlacesNoneYet => 'अभी कोई गाना नहीं मिला';

  @override
  String musicPlacesStop(String name) {
    return '$name में खोजना बंद करें';
  }

  @override
  String get musicPlacesAdd => 'फ़ोल्डर जोड़ें';

  @override
  String get musicPlacesAddHint => 'जैसे SD कार्ड का कोई फ़ोल्डर';

  @override
  String musicPlacesAddBack(String name) {
    return '$name को वापस जोड़ें';
  }

  @override
  String musicPlacesBackSnack(String name) {
    return '$name में फिर से खोज रहे हैं।';
  }

  @override
  String musicPlacesStoppedAnnounce(String name) {
    return '$name में खोजना बंद किया। अनडू बटन उपलब्ध है।';
  }

  @override
  String musicPlacesUndoLabel(String name) {
    return 'अनडू: $name में फिर खोजें';
  }

  @override
  String get musicPlacesDownloadOff =>
      'Download सूची में नहीं है, और Android का फ़ोल्डर पिकर इसे नहीं चुन सकता। इसे यहाँ वापस जोड़ें, या कोई दूसरा फ़ोल्डर चुनें।';

  @override
  String get musicPlacesMusicOffLine =>
      'Music सूची में नहीं है। इसे यहाँ वापस जोड़ें, या कोई दूसरा फ़ोल्डर चुनें।';

  @override
  String get musicPlacesBothOff =>
      'Music और Download सूची में नहीं हैं, और Android का फ़ोल्डर पिकर Download नहीं चुन सकता। इन्हें यहाँ वापस जोड़ें, या कोई दूसरा फ़ोल्डर चुनें।';

  @override
  String get musicPlacesChooseFolder => 'फ़ोल्डर चुनें';

  @override
  String get musicPlacesMusicOff =>
      'ऐप अब Music में नहीं खोजता, इसलिए उसके गाने बाहर हैं। वे हटाए नहीं गए हैं।';

  @override
  String get musicPlacesNoSongs =>
      'जिन जगहों पर ऐप खोजता है, वहाँ कोई गाना नहीं मिला। वह फ़ोल्डर जोड़ें जहाँ आपका म्यूज़िक है।';

  @override
  String musicPlacesAddedSnack(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने मिले।',
      one: '$count गाना मिला।',
      zero: 'कोई नया गाना नहीं मिला।',
    );
    return 'अब $name में भी खोज रहे हैं। $_temp0';
  }

  @override
  String musicPlacesAddedSnackFirstStart(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'वहाँ $count गाने मिले।',
      one: 'वहाँ $count गाना मिला।',
      zero: 'वहाँ कोई गाना नहीं मिला।',
    );
    return 'अब $name में भी खोज रहे हैं। $_temp0';
  }

  @override
  String musicPlacesStoppedSnack(String name) {
    return '$name में खोजना बंद किया';
  }

  @override
  String musicPlacesAlready(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ऐप पहले से $name में खोजता है और वहाँ $count गाने मिले।',
      one: 'ऐप पहले से $name में खोजता है और वहाँ $count गाना मिला।',
      zero: 'ऐप पहले से $name में खोजता है, पर वहाँ कोई गाना नहीं मिला।',
    );
    return '$_temp0';
  }

  @override
  String get musicPlacesNotSupported =>
      'वह फ़ोल्डर इस्तेमाल नहीं हो सकता। फ़ोन स्टोरेज या SD कार्ड का कोई फ़ोल्डर चुनें।';

  @override
  String get musicPlacesPickAgain => 'फिर से चुनें';

  @override
  String get musicPlacesOtherHeader => 'दूसरी जगहें';

  @override
  String get musicPlacesOtherAdd => 'फ़ोल्डर जोड़ें';

  @override
  String onboardingStepOf(int step, int count) {
    return 'चरण $step / $count';
  }

  @override
  String get onboardingWelcomeTitle => 'आपका म्यूज़िक, आपके फ़ोन पर';

  @override
  String get onboardingGetStarted => 'शुरू करें';

  @override
  String get onboardingPermissionTitle => 'म्यूज़िक की अनुमति दें';

  @override
  String get onboardingAllowAccess => 'अनुमति दें';

  @override
  String get onboardingDeniedTitle => 'म्यूज़िक की अनुमति बंद है';

  @override
  String get onboardingOpenAppSettings => 'ऐप सेटिंग खोलें';

  @override
  String get onboardingTryAgain => 'फिर से कोशिश करें';

  @override
  String get onboardingFoldersTitle => 'म्यूज़िक फ़ोल्डर चुनें';

  @override
  String get onboardingContinue => 'जारी रखें';

  @override
  String get onboardingAnalysisTitle => 'गानों का विश्लेषण';

  @override
  String get onboardingAnalysisQuestion => 'इसे कब चलाना है?';

  @override
  String get onboardingAnalysisStartNow => 'अभी शुरू करें';

  @override
  String get onboardingAnalysisStartNowHint => 'बैकग्राउंड में चलता है। चार्जिंग के समय सबसे तेज़।';

  @override
  String get onboardingAnalysisWhileCharging => 'सिर्फ़ चार्जिंग के समय';

  @override
  String get onboardingAnalysisWhileChargingHint => 'बैटरी बचती है, पर ज़्यादा समय लगता है।';

  @override
  String get onboardingAnalysisNotNow => 'अभी नहीं';

  @override
  String get onboardingAnalysisNotNowHint =>
      'बाद में आप इसे सेटिंग › AI फ़ीचर में शुरू कर सकते हैं।';

  @override
  String get onboardingAnalysisNotificationsNote =>
      '“हो गया” के बाद Android पूछेगा कि क्या ऐप आपको सूचनाएँ भेज सकता है: विश्लेषण की प्रगति वहीं दिखती है।';

  @override
  String get onboardingDone => 'हो गया';

  @override
  String get settingsGroupLibrary => 'लाइब्रेरी';

  @override
  String get settingsMusicFolders => 'म्यूज़िक फ़ोल्डर';

  @override
  String get settingsMusicFoldersSubtitle => 'चुनें कि कौन-से फ़ोल्डर स्कैन हों';

  @override
  String get settingsRescan => 'लाइब्रेरी दोबारा स्कैन करें';

  @override
  String get settingsRescanRunning => 'आपका म्यूज़िक जाँचा जा रहा है…';

  @override
  String get settingsRescanAccessLost => 'म्यूज़िक की अनुमति बंद है। चालू करने के लिए टैप करें।';

  @override
  String get settingsRescanFailed => 'आपका म्यूज़िक जाँचा नहीं जा सका। फिर कोशिश के लिए टैप करें।';

  @override
  String get settingsDeleteWithoutAsking => 'बिना पूछे हटाएँ';

  @override
  String get settingsDeleteWithoutAskingOffSubtitle =>
      'बंद। Android हर बार हटाने और अनडू करने से पहले पूछता है। इस ऐप को Media management (Samsung: Manage media) में अनुमति दें।';

  @override
  String get settingsDeleteWithoutAskingSuzuAsksSubtitle =>
      'बंद। Suzu हर बार हटाने से पहले पूछता है।';

  @override
  String get settingsDeleteWithoutAskingOnSubtitle =>
      'गाने बिना पॉप-अप के फ़ोन के ट्रैश में जाते हैं। अनडू से वे वापस आ जाते हैं।';

  @override
  String get settingsDeleteWithoutAskingOpenFailed =>
      'सेटिंग नहीं खुल सकीं। सेटिंग ऐप खोलें और Media management या Manage media खोजें।';

  @override
  String get settingsDeleteWithoutAskingTurnedOn =>
      'बिना पूछे हटाएँ चालू है। हटाए गए गाने फिर भी फ़ोन के ट्रैश में जाते हैं।';

  @override
  String get settingsGroupAi => 'AI फ़ीचर';

  @override
  String get settingsAiSwitch => 'गानों का विश्लेषण और सुझाव';

  @override
  String get settingsAiOnSubtitle => 'टैग, सुझाव और साउंड मिक्स दिखते हैं।';

  @override
  String get settingsAiOffSubtitle => 'बंद। टैग, सुझाव और साउंड मिक्स छिपे हैं।';

  @override
  String get settingsAiOnPhone => 'विश्लेषण आपके फ़ोन पर ही होता है। कुछ भी बाहर नहीं भेजा जाता।';

  @override
  String get settingsAiOffSnack => 'AI फ़ीचर बंद। टैग, सुझाव और साउंड मिक्स छिपे हैं।';

  @override
  String get settingsAiOnSnack => 'AI फ़ीचर चालू';

  @override
  String get settingsGroupLook => 'रूप-रंग';

  @override
  String get settingsTheme => 'थीम';

  @override
  String get settingsThemeLight => 'लाइट';

  @override
  String get settingsThemeDark => 'डार्क';

  @override
  String get settingsThemeSystem => 'सिस्टम के अनुसार';

  @override
  String get settingsThemeCandy => 'Candy';

  @override
  String get settingsThemeSky => 'Sky';

  @override
  String get settingsThemeCloud => 'Cloud';

  @override
  String get settingsThemeFox => 'Fox';

  @override
  String get settingsColoursFollowSong => 'रंग गाने के हिसाब से';

  @override
  String get settingsColoursFollowSongNote =>
      'बैकग्राउंड और बटन के रंग चल रहे गाने के कवर से लिए जाते हैं।';

  @override
  String get settingsColoursFollowSongNotePastel =>
      'बटन और अभी चल रहा है स्क्रीन के रंग चल रहे गाने के कवर से लिए जाते हैं।';

  @override
  String get settingsColoursFollowSongNoteOff => 'बंद। हर गाने के लिए रंग एक जैसे रहते हैं।';

  @override
  String get allFeaturesTitle => 'सभी फ़ीचर';

  @override
  String get allFeaturesRowSubtitle => 'Suzu क्या-क्या कर सकता है';

  @override
  String allFeaturesIntro(int count) {
    return 'Suzu क्या कर सकता है, $count फ़ीचर में।';
  }

  @override
  String get featureGroupUnderstands => 'यह आपका म्यूज़िक समझता है';

  @override
  String get featureGroupSound => 'साउंड';

  @override
  String get featureGroupPlayAlong => 'साथ-साथ बजाएँ';

  @override
  String get featureGroupLibrary => 'आपकी लाइब्रेरी';

  @override
  String get featureGroupPhone => 'फ़ोन के साथ';

  @override
  String get featureSongAnalysisName => 'गानों का विश्लेषण';

  @override
  String get featureSongAnalysisLine =>
      'फ़ोन पर ही चलने वाला AI हर गाने का स्टाइल, मूड, टेम्पो, स्केल और भाषा टैग करता है।';

  @override
  String get featureSearchName => 'एहसास से खोजें';

  @override
  String get featureSearchLine => 'मूड, स्टाइल, भाषा, आवाज़ और वाद्य से खोजें।';

  @override
  String get featureSmartPlaylistsName => 'स्मार्ट प्लेलिस्ट';

  @override
  String get featureSmartPlaylistsLine =>
      'नियम एक बार बनाएँ; मेल खाने वाले गाने खुद जुड़ते जाते हैं।';

  @override
  String get featureSoundMixesName => 'साउंड मिक्स';

  @override
  String get featureSoundMixesLine =>
      'होम आपकी लाइब्रेरी को एक जैसे सुनाई देने वाले गानों के मिक्स में बाँटता है।';

  @override
  String get featureMusicMapName => 'म्यूज़िक मैप';

  @override
  String get featureMusicMapLine =>
      'आपका म्यूज़िक एक छोटे से शहर के रूप में, हर तरह के म्यूज़िक का अपना मोहल्ला।';

  @override
  String get featureMoreLikeThisName => 'इसके जैसे और';

  @override
  String get featureMoreLikeThisLine =>
      'आपकी लाइब्रेरी के वे गाने जो चल रहे गाने जैसे सुनाई देते हैं।';

  @override
  String get featureShuffleSimilarityName => 'मिलते-जुलते क्रम में शफ़ल';

  @override
  String get featureShuffleSimilarityLine => 'हर अगला गाना पिछले वाले जैसा सुनाई देता है।';

  @override
  String get featureEqualizerName => 'इक्वलाइज़र';

  @override
  String get featureEqualizerLine => 'सरल या एडवांस्ड, और 8,850 हेडफ़ोन करेक्शन पहले से मौजूद।';

  @override
  String get featureLoudnessName => 'आवाज़ बराबर रखना';

  @override
  String get featureLoudnessLine =>
      'हर गाना लगभग एक जैसी आवाज़ में चलता है: धीमा, सामान्य या तेज़।';

  @override
  String get featureEffectsName => 'EQ & FX';

  @override
  String get featureEffectsLine => 'ग्यारह इफ़ेक्ट और तैयार साउंड। अपने साउंड भी सेव करें।';

  @override
  String get featureSongFileLine =>
      'आपके इफ़ेक्ट, स्पीड और पिच वाली नई फ़ाइल। मूल गाना वैसा ही रहता है।';

  @override
  String get featureSpeedPitchName => 'स्पीड और पिच';

  @override
  String get featureSpeedPitchLine => 'आधी से दोगुनी स्पीड तक, और छह सेमीटोन ऊपर या नीचे।';

  @override
  String get featureChordsName => 'कॉर्ड';

  @override
  String get featureChordsLine => 'गाना चलते-चलते कॉर्ड, गिटार, पियानो, बेस और यूकुलेले के लिए।';

  @override
  String get featureProgressionsName => 'कॉर्ड प्रोग्रेशन';

  @override
  String get featureProgressionsLine =>
      'दोहराने वाले कॉर्ड, नाम के साथ। सीधे वहाँ जाएँ और देखें कि किन गानों में वही कॉर्ड हैं।';

  @override
  String get featureLyricsName => 'कराओके लिरिक्स';

  @override
  String get featureLyricsLine => 'लिरिक्स गाने के साथ पंक्ति दर पंक्ति या शब्द दर शब्द चलते हैं।';

  @override
  String get featureTrimName => 'गाना ट्रिम करें';

  @override
  String get featureTrimLine => 'गाने की शुरुआत या अंत से खामोशी या शोर काटें।';

  @override
  String get featureEditTagsName => 'टैग बदलें';

  @override
  String get featureEditTagsLine => 'शीर्षक, कलाकार, एल्बम, कवर, लिरिक्स और बहुत कुछ, अनडू के साथ।';

  @override
  String get featureStatsName => 'आपके आँकड़े';

  @override
  String get featureStatsLine =>
      'आपने कितनी देर, कब और किसे सुना। सब आपके फ़ोन पर ही गिना जाता है।';

  @override
  String get featureFavouritesName => 'पसंदीदा और रेटिंग';

  @override
  String get featureFavouritesLine =>
      'एक दिल और 1 से 5 स्टार। दोनों प्लेलिस्ट नियमों में काम करते हैं।';

  @override
  String get featurePlaylistFilesName => 'प्लेलिस्ट इम्पोर्ट और एक्सपोर्ट करें';

  @override
  String get featurePlaylistFilesLine => 'M3U और M3U8 अंदर; बाहर अकेले या गानों के साथ zip में।';

  @override
  String get featureBackupName => 'बैकअप';

  @override
  String get featureBackupLine => 'प्लेलिस्ट, सेटिंग और गानों का विश्लेषण, आपके चुने फ़ोल्डर में।';

  @override
  String get featureDeleteName => 'अनडू के साथ हटाएँ';

  @override
  String get featureDeleteLine => 'हटाए गए गाने पहले फ़ोन के ट्रैश में जाते हैं।';

  @override
  String get featureCarName => 'Android Auto';

  @override
  String get featureCarLine => 'कार में आपकी प्लेलिस्ट, साउंड मिक्स, फ़ोल्डर और कलाकार।';

  @override
  String get featureWidgetsName => 'विजेट';

  @override
  String get featureWidgetsLine =>
      'दो होम स्क्रीन विजेट: चलाएँ और आगे बढ़ें, और बड़े वाले पर पसंद करें।';

  @override
  String get featureSleepTimerName => 'स्लीप टाइमर';

  @override
  String get featureSleepTimerLine =>
      'कुछ मिनट बाद धीरे-धीरे बंद होता है, या गाना खत्म होने पर रुक जाता है।';

  @override
  String get featureThemesName => 'थीम';

  @override
  String get featureThemesLine => 'लाइट, डार्क, AMOLED ब्लैक और चार पेस्टल थीम।';

  @override
  String get featureLanguagesName => 'ग्यारह भाषाएँ';

  @override
  String get featureLanguagesLine => 'सेटिंग में ऐप की भाषा चुनें।';

  @override
  String get featureTourLabel => 'Suzu क्या-क्या कर सकता है';

  @override
  String get featureTourSkip => 'छोड़ें';

  @override
  String get featureTourNext => 'आगे';

  @override
  String get featureTourDone => 'ठीक है, चलें';

  @override
  String get featureTourSeeAll => 'सभी फ़ीचर देखें';

  @override
  String featureTourDot(int number, int count, String title) {
    return '$count में से $number: $title';
  }

  @override
  String get featureTourAnalysisTitle => 'Suzu आपके गाने समझता है';

  @override
  String get featureTourAnalysisText =>
      'फ़ोन पर ही चलने वाला AI हर गाने को एक बार सुनता है और उसका स्टाइल, मूड, टेम्पो, स्केल और गाने की भाषा टैग करता है।';

  @override
  String get featureTourMapTitle => 'आपका म्यूज़िक, एक छोटा सा शहर';

  @override
  String get featureTourMapText =>
      'हर मोहल्ला आपका एक स्टाइल है। किसी मोहल्ले में जाएँ, या सैर का रास्ता बनाएँ और Suzu रास्ते के गाने चलाएगा।';

  @override
  String get featureTourMapCaption => 'गाने आपकी सैर के क्रम में चलते हैं';

  @override
  String get featureTourSmartTitle => 'प्लेलिस्ट जो खुद अपडेट रहती हैं';

  @override
  String get featureTourSmartText =>
      'नियम एक बार बनाएँ, जैसे कोई मूड और टेम्पो। मेल खाने वाले नए गाने खुद जुड़ जाते हैं।';

  @override
  String get featureTourEffectsTitle => 'किसी भी गाने को अपने अंदाज़ में सुनें';

  @override
  String get featureTourEffectsText =>
      'EQ & FX में ग्यारह इफ़ेक्ट और तैयार साउंड हैं। अपने साउंड सेव करें, या गाने को नई फ़ाइल के रूप में सेव करें।';

  @override
  String get featureTourChordsTitle => 'कॉर्ड के साथ-साथ बजाएँ';

  @override
  String get featureTourChordsText =>
      'गाना चलते-चलते कॉर्ड देखें, गिटार, पियानो, बेस या यूकुलेले के लिए। Suzu दोहराने वाले कॉर्ड प्रोग्रेशन का नाम बताता है, और एक टैप से आप वहाँ पहुँच जाते हैं।';

  @override
  String get featureTourSimilarTitle => 'इसके जैसे और';

  @override
  String get featureTourSimilarText =>
      'अपने पसंदीदा गाने जैसे गाने चलाएँ, या ऐसे शफ़ल करें कि हर गाना अगले में घुलता जाए।';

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
  String get featureTourSampleSound => 'देर रात की ड्राइव';

  @override
  String featureTourRuleMood(String mood) {
    return 'मूड $mood है';
  }

  @override
  String featureTourRuleTempo(String tempo) {
    return 'टेम्पो $tempo से कम';
  }

  @override
  String get featureTourJoinCaption => 'मेल खाने वाले नए गाने खुद जुड़ जाते हैं';

  @override
  String featureTourInstruments(String guitar, String piano, String bass, String ukulele) {
    return '$guitar · $piano · $bass · $ukulele';
  }

  @override
  String featureTourMoreLike(String title) {
    return '$title जैसे और';
  }

  @override
  String get featureTourShuffleCaption =>
      'मिलते-जुलते क्रम में शफ़ल: हर अगला गाना पिछले वाले जैसा सुनाई देता है';

  @override
  String get settingsGroupAbout => 'ऐप के बारे में';

  @override
  String get settingsAbout => 'ऐप के बारे में और क्रेडिट';

  @override
  String get settingsAboutSubtitle => 'नया क्या है, लाइसेंस';

  @override
  String get settingsEssentiaCredit =>
      'म्यूज़िक विश्लेषण Essentia (MTG, Universitat Pompeu Fabra) से, CC BY-NC-SA 4.0';

  @override
  String settingsVersion(String version) {
    return 'वर्शन $version';
  }

  @override
  String get settingsOpenSourceTitle => 'ओपन सोर्स (GPL-3.0)';

  @override
  String get settingsCreditsHeader => 'क्रेडिट';

  @override
  String get settingsCreditEssentiaModels => 'Essentia मॉडल';

  @override
  String get settingsCreditEssentiaModelsText =>
      'स्टाइल, गायन, मूड, डांस-योग्यता, पार्टी, अकूस्टिक, इलेक्ट्रॉनिक और वाद्य। CC BY-NC-SA 4.0';

  @override
  String get settingsCreditEssentiaLibrary => 'Essentia लाइब्रेरी';

  @override
  String get settingsCreditEssentiaLibraryText => 'टेम्पो और स्केल। AGPL-3.0';

  @override
  String get settingsCreditWhisper => 'Whisper';

  @override
  String get settingsCreditWhisperText =>
      'गाने की भाषा, OpenAI के “base” मॉडल से, जिसे whisper.cpp चलाता है। MIT';

  @override
  String get settingsCreditChordMini => 'ChordMini';

  @override
  String get settingsCreditChordMiniText => 'कॉर्ड, Jonggwon Park और अन्य के BTC मॉडल से। MIT';

  @override
  String get settingsCreditTsumugi => 'Tsumugi Chords';

  @override
  String get settingsCreditTsumugiText => 'विस्तृत कॉर्ड। CC BY-NC 4.0';

  @override
  String get settingsFontsHeader => 'फ़ॉन्ट और आइकन';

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
  String get settingsAllLicences => 'सभी ओपन-सोर्स लाइसेंस';

  @override
  String get settingsOpenSourceRowSubtitle => 'कोड देखें';

  @override
  String get aboutSourceSheetTitle => 'मुफ़्त और ओपन सोर्स';

  @override
  String get aboutSourceSheetSubtitle => 'GNU General Public License 3.0 (GPL-3.0)';

  @override
  String get aboutSourceFactRead => 'कोई भी कोड पढ़ सकता है';

  @override
  String get aboutSourceFactReadText =>
      'ताकि कोई भी जाँच सके कि ऐप आपके म्यूज़िक और डेटा के साथ क्या करता है।';

  @override
  String get aboutSourceFactShare => 'कोई भी इसे बदल और शेयर कर सकता है';

  @override
  String get aboutSourceFactShareText => 'बदले हुए वर्शन भी उसी लाइसेंस के तहत खुले रहने चाहिए।';

  @override
  String get aboutSourceClose => 'बंद करें';

  @override
  String get aboutSourceOpenCode => 'कोड खोलें';

  @override
  String get aboutPrivacyPolicy => 'गोपनीयता नीति';

  @override
  String get aboutPrivacyPolicySubtitle => 'Suzu क्या पढ़ता, रखता और भेजता है';

  @override
  String aboutSourceNotOpened(String address) {
    return 'कोई ऐप $address नहीं खोल सका';
  }

  @override
  String aboutWhatsNewHeader(String version) {
    return '$version में नया क्या है';
  }

  @override
  String get aboutWhatsNewSeeAll => 'सब नया देखें';

  @override
  String get aboutCreditAutoEq => 'AutoEq';

  @override
  String get aboutCreditAutoEqText =>
      'हेडफ़ोन करेक्शन Jaakko Pasanen का, हेडफ़ोन मापन oratory1990 और crinacle के। MIT';

  @override
  String get settingsReanalyse => 'लाइब्रेरी का दोबारा विश्लेषण करें';

  @override
  String get settingsReanalyseSubtitle => 'हर गाने को फिर से सुनें';

  @override
  String get settingsReanalyseTitle => 'अपनी लाइब्रेरी का दोबारा विश्लेषण करें?';

  @override
  String settingsReanalyseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ऐप सभी $count गानों को फिर से सुनेगा और स्टाइल, भाषा, मूड, वाद्य, टेम्पो और स्केल के नए अनुमान लगाएगा।',
      one:
          'ऐप आपके $count गाने को फिर से सुनेगा और स्टाइल, भाषा, मूड, वाद्य, टेम्पो और स्केल के नए अनुमान लगाएगा।',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseFactTime => 'इसमें कुछ समय लगेगा';

  @override
  String get settingsReanalyseFactTimeText =>
      'यह हर गाना सुनता है, इसलिए बड़ी लाइब्रेरी में ज़्यादा समय लगता है';

  @override
  String get settingsReanalyseFactBackground => 'यह बैकग्राउंड में चलता है';

  @override
  String get settingsReanalyseFactBackgroundText => 'आप सुनना जारी रख सकते हैं।';

  @override
  String get settingsReanalyseFactBackgroundCharging =>
      'आपकी पसंद के अनुसार सिर्फ़ फ़ोन चार्ज होते समय। आप सुनना जारी रख सकते हैं।';

  @override
  String get settingsReanalyseFactFixes => 'आपके सुधार बने रहेंगे';

  @override
  String settingsReanalyseFactFixesText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'आपके बदले टैग वाले $count गानों में आपका जवाब बना रहेगा। नया विश्लेषण कभी आपका सुधार नहीं मिटाता।',
      one:
          'आपके बदले टैग वाले $count गाने में आपका जवाब बना रहेगा। नया विश्लेषण कभी आपका सुधार नहीं मिटाता।',
      zero: 'आपके बदले टैग कभी नहीं बदले जाते।',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseCancel => 'रद्द करें';

  @override
  String get settingsReanalyseConfirm => 'दोबारा विश्लेषण करें';

  @override
  String get settingsReanalyseStarted => 'दोबारा विश्लेषण शुरू हुआ। यह बैकग्राउंड में चलता है।';

  @override
  String get settingsReanalyseStop => 'रद्द करें';

  @override
  String get settingsReanalyseStopped =>
      'दोबारा विश्लेषण रोका गया। जिन गानों तक यह नहीं पहुँचा, उनके टैग वही रहेंगे।';

  @override
  String get settingsThemeAmoled => 'AMOLED ब्लैक';

  @override
  String get settingsThemeSheetSubtitle => 'पूरे ऐप के रंग बदलता है।';

  @override
  String get settingsThemeDone => 'हो गया';

  @override
  String get settingsThemeSystemNoteNowDark => 'आपके फ़ोन जैसा लाइट या डार्क। अभी: डार्क।';

  @override
  String get settingsThemeSystemNoteNowLight => 'आपके फ़ोन जैसा लाइट या डार्क। अभी: लाइट।';

  @override
  String get settingsThemeSystemNowDark => 'सिस्टम के अनुसार · अभी डार्क';

  @override
  String get settingsThemeSystemNowLight => 'सिस्टम के अनुसार · अभी लाइट';

  @override
  String get settingsAppLanguage => 'ऐप की भाषा';

  @override
  String settingsAppLanguagePhone(String language) {
    return 'फ़ोन की भाषा ($language)';
  }

  @override
  String get appLanguageOwnName => 'हिन्दी';

  @override
  String get appLanguagePhoneTitle => 'फ़ोन की भाषा';

  @override
  String appLanguagePhoneNote(String language) {
    return '$language, आपके फ़ोन की सेटिंग से';
  }

  @override
  String get appLanguageSearchHint => 'भाषा खोजें';

  @override
  String appLanguageNoMatch(String query) {
    return '“$query” से कोई भाषा मेल नहीं खाती';
  }

  @override
  String get appLanguageNoMatchHint => 'अंग्रेज़ी में उसका नाम लिखकर देखें, जैसे German।';

  @override
  String get settingsCreditInstruments => 'वाद्य मॉडल';

  @override
  String get settingsCreditInstrumentsText =>
      'Pablo Alonso (MTG) ने MTG-Jamendo डेटासेट पर ट्रेन किया। CC BY-NC-SA 4.0';

  @override
  String get settingsLibrariesHeader => 'लाइब्रेरियाँ';

  @override
  String get settingsLicenceMit => 'MIT License';

  @override
  String get settingsLicenceBsd3 => 'BSD 3-Clause License';

  @override
  String get settingsLicencePublicDomain => 'पब्लिक डोमेन';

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
    return 'नई प्लेलिस्ट $number';
  }

  @override
  String get homeRecentlyPlayed => 'हाल में चलाए गए';

  @override
  String get homeRecentEmpty => 'आप जो गाने चलाएँगे, वे यहाँ दिखेंगे।';

  @override
  String get homeFavourites => 'पसंदीदा';

  @override
  String get homeFavouritesEmpty => 'किसी गाने को यहाँ रखने के लिए उसके दिल पर टैप करें।';

  @override
  String get homeMostPlayed => 'इस महीने सबसे ज़्यादा चले';

  @override
  String get homeMostPlayedEmpty => 'कुछ दिन सुनने के बाद आपके सबसे ज़्यादा चले गाने यहाँ दिखेंगे।';

  @override
  String get homeMostPlayedNoHistory =>
      'सुनना शुरू करने पर आपके सबसे ज़्यादा चले गाने यहाँ दिखेंगे।';

  @override
  String homePlayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बार चला',
      one: '$count बार चला',
    );
    return '$_temp0';
  }

  @override
  String homePlaySong(String title) {
    return '$title चलाएँ';
  }

  @override
  String get homeMoreLikeTitle => 'आपके सुने गानों जैसे और';

  @override
  String homeMoreLikeSubtitle(String title) {
    return '$title जैसे सुनाई देने वाले';
  }

  @override
  String homeMixTitle(String mood, String names) {
    return '$mood · $names और अन्य';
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
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0 · आवाज़ से चुने गए';
  }

  @override
  String get homeMixWhyLibrary => 'आपकी लाइब्रेरी से आवाज़ के आधार पर चुने गए।';

  @override
  String homeMixWhyRecent(String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'आज सुबह',
      'afternoon': 'आज दोपहर',
      'other': 'आज शाम',
    });
    return 'आपके पिछले गानों जैसे, $_temp0 के लिए।';
  }

  @override
  String get homeMixWhyLateNight => 'आपके पिछले गानों के बाद, देर रात के लिए शांत मिक्स।';

  @override
  String homeSeeAllMixes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count मिक्स देखें',
      one: '$count मिक्स देखें',
    );
    return '$_temp0';
  }

  @override
  String get homeHideRow => 'यह पंक्ति छिपाएँ';

  @override
  String homeMixHidden(String title) {
    return '“$title” छिपाया गया। यह होम पर वापस नहीं आएगा।';
  }

  @override
  String homeRowHidden(String title) {
    return '“$title” छिपाया गया';
  }

  @override
  String homeCollapseRow(String title) {
    return '$title को समेटें';
  }

  @override
  String homeExpandRow(String title) {
    return '$title को फैलाएँ';
  }

  @override
  String homeRowMoreFor(String title) {
    return '$title के लिए और विकल्प';
  }

  @override
  String get homeAccessLostTitle => 'म्यूज़िक की अनुमति बंद हो गई';

  @override
  String get homeAccessLostMessage =>
      'Android ने इसे बंद कर दिया, आम तौर पर सिस्टम अपडेट के बाद। अनुमति वापस मिलने तक ऐप गाने चला या खोज नहीं सकता।';

  @override
  String get homeAccessTurnOn => 'फिर से चालू करें';

  @override
  String get homeNoMusicTitle => 'इस फ़ोन पर कोई म्यूज़िक नहीं मिला';

  @override
  String get homeNoMusicMessage =>
      'ऐप ने Music और Download में खोजा। वहाँ गाने रखें, या वह फ़ोल्डर चुनें जहाँ आपका म्यूज़िक है।';

  @override
  String get homeChooseFolder => 'म्यूज़िक फ़ोल्डर चुनें';

  @override
  String get homeScanAgain => 'फिर से स्कैन करें';

  @override
  String get homeLoadError => 'होम लोड नहीं हो सका';

  @override
  String get homeTryAgain => 'फिर से कोशिश करें';

  @override
  String homeMixWhyRecentStyle(String style, String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'आज सुबह',
      'afternoon': 'आज दोपहर',
      'other': 'आज शाम',
    });
    return 'आपके पिछले $style गानों जैसे, $_temp0 के लिए।';
  }

  @override
  String homeMixWhyLateNightStyle(String style) {
    return 'आपके $style गानों के बाद, देर रात के लिए शांत मिक्स।';
  }

  @override
  String get homeYourLibrary => 'आपकी लाइब्रेरी';

  @override
  String get homeTileShuffleAll => 'सभी शफ़ल करें';

  @override
  String get homeTileFavouritesHint => 'आपके पसंद किए';

  @override
  String get homeTileFolders => 'फ़ोल्डर';

  @override
  String homeTileFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ोल्डर',
      one: '$count फ़ोल्डर',
    );
    return '$_temp0';
  }

  @override
  String homeTileProgressionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आपके गानों में $count',
      zero: 'अभी कोई नहीं',
    );
    return '$_temp0';
  }

  @override
  String get playlistsExportAll => 'सभी प्लेलिस्ट एक्सपोर्ट करें';

  @override
  String get playlistsNew => 'नई प्लेलिस्ट';

  @override
  String get playlistsFavourites => 'पसंदीदा';

  @override
  String get playlistsFavouritesHint => 'पसंद किए गाने · किसी भी गाने के दिल पर टैप करें';

  @override
  String get playlistsNone => 'अभी कोई प्लेलिस्ट नहीं। बनाने के लिए “नई प्लेलिस्ट” पर टैप करें।';

  @override
  String playlistsRowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
      zero: 'अभी कोई गाना नहीं',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsAndLength(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0 · $length';
  }

  @override
  String playlistsMinutes(int minutes) {
    return '$minutes मिनट';
  }

  @override
  String playlistsHoursMinutes(int hours, int minutes) {
    return '$hours घं $minutes मिनट';
  }

  @override
  String playlistsPlay(String name) {
    return '$name चलाएँ';
  }

  @override
  String playlistsPlaying(String name) {
    return '“$name” चल रही है';
  }

  @override
  String playlistsNoSongsIn(String name) {
    return '“$name” में अभी कोई गाना नहीं';
  }

  @override
  String get playlistsOpenMenu => 'मेन्यू खोलें';

  @override
  String get playlistsAddSongs => 'गाने जोड़ें';

  @override
  String addSongsTitle(String name) {
    return '“$name” में गाने जोड़ें';
  }

  @override
  String addSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'अभी इसमें $count गाने हैं',
      one: 'अभी इसमें $count गाना है',
    );
    return '$_temp0';
  }

  @override
  String get addSongsSearch => 'अपने गाने खोजें';

  @override
  String addSongsAlreadyIn(String artist) {
    return '$artist · पहले से जुड़ा';
  }

  @override
  String addSongsNone(String query) {
    return '“$query” से कोई गाना मेल नहीं खाता।';
  }

  @override
  String addSongsMore(int shown, int count) {
    return '$count में से $shown गाने दिख रहे हैं। और खोजने के लिए टाइप करें।';
  }

  @override
  String addSongsDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '“$name” में $_temp0 जोड़े गए';
  }

  @override
  String get addSongsPick => 'जोड़ने के लिए गाने चुनें';

  @override
  String addSongsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने जोड़ें',
      one: '$count गाना जोड़ें',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'यहाँ $count गाने',
      one: 'यहाँ $count गाना',
    );
    return '$_temp0';
  }

  @override
  String playlistsCountAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0 · पहले से जुड़े';
  }

  @override
  String get playlistsRename => 'नाम बदलें';

  @override
  String get playlistsReorder => 'क्रम बदलें';

  @override
  String get playlistsSelectSongs => 'गाने चुनें';

  @override
  String get playlistsShuffleOptions => 'शफ़ल विकल्प';

  @override
  String get playlistsSortMyOrder => 'मेरा क्रम';

  @override
  String get playlistsSortMyOrderHint => 'क्रम बदलने के लिए गाने को दबाकर खींचें';

  @override
  String playlistsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $shown गाने',
      one: '$total में से $shown गाना',
    );
    return '$_temp0';
  }

  @override
  String smartShownOfSoFar(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'अब तक $total में से $shown गाने',
      one: 'अब तक $total में से $shown गाना',
    );
    return '$_temp0';
  }

  @override
  String playlistsCountAndLength(String count, String length) {
    return '$count · $length';
  }

  @override
  String get smartNote => 'आपके बनाए नियमों से बनी। यह खुद अपडेट होती है।';

  @override
  String get smartNoteAiTags =>
      'आपके बनाए नियमों से बनी। आपके सुधारों के साथ AI टैग इस्तेमाल करती है, और टैग बदलने पर खुद अपडेट होती है।';

  @override
  String get playlistsExport => 'एक्सपोर्ट करें';

  @override
  String get playlistsDelete => 'हटाएँ';

  @override
  String playlistsCreated(String name) {
    return '“$name” बनाई गई';
  }

  @override
  String get playlistsOpen => 'खोलें';

  @override
  String playlistsDeleted(String name) {
    return 'प्लेलिस्ट “$name” हटाई गई';
  }

  @override
  String playlistsRenamed(String name) {
    return 'नाम बदलकर “$name” किया गया';
  }

  @override
  String playlistsUndoNameTaken(String name) {
    return 'अनडू नहीं हो सका। अब किसी दूसरी प्लेलिस्ट का नाम “$name” है।';
  }

  @override
  String playlistsRemoved(String title) {
    return '“$title” हटाया गया';
  }

  @override
  String get playlistsDone => 'हो गया';

  @override
  String get playlistsOrderSaved => 'नया क्रम सेव हुआ';

  @override
  String playlistsSortedBy(String sort) {
    return 'गाने $sort के हिसाब से क्रम में हैं';
  }

  @override
  String get playlistsFilterIsOn => 'फ़िल्टर चालू है';

  @override
  String get playlistsUseMyOrder => 'मेरा क्रम इस्तेमाल करें';

  @override
  String playlistsDragMode(String songs, String name) {
    return 'खींचने वाला मोड। $name में $songs। हो गया बटन ऊपर दाईं ओर है।';
  }

  @override
  String playlistsSongAt(String title, int place, int total) {
    return '$title, $total में से $place स्थान पर';
  }

  @override
  String playlistsSongPlace(int place, int total) {
    return '$total में से स्थान $place';
  }

  @override
  String get playlistsMoveSongs => 'गाने खिसकाएँ';

  @override
  String get playlistsOrderUp => 'ऊपर ले जाएँ';

  @override
  String get playlistsOrderDown => 'नीचे ले जाएँ';

  @override
  String get playlistsRemoveFromPlaylist => 'प्लेलिस्ट से हटाएँ';

  @override
  String get playlistsEmptyTitle => 'अभी कोई गाना नहीं';

  @override
  String get playlistsEmptyText => 'किसी भी गाने पर ⋮ › प्लेलिस्ट में जोड़ें इस्तेमाल करें।';

  @override
  String get playlistsGoToSongs => 'अपने गानों पर जाएँ';

  @override
  String get playlistsFavouritesEmptyTitle => 'अभी कोई पसंदीदा नहीं';

  @override
  String get playlistsFavouritesEmptyText => 'किसी गाने को यहाँ रखने के लिए उसके दिल पर टैप करें।';

  @override
  String get playlistsLoadFailed => 'आपकी प्लेलिस्ट लोड नहीं हो सकीं';

  @override
  String get playlistsTryAgain => 'फिर से कोशिश करें';

  @override
  String get playlistsNameNewTitle => 'नई प्लेलिस्ट';

  @override
  String get playlistsNameRenameTitle => 'प्लेलिस्ट का नाम बदलें';

  @override
  String get playlistsNameNewSubtitle =>
      'यह खाली शुरू होती है। किसी भी गाने पर ⋮ › प्लेलिस्ट में जोड़ें से गाने जोड़ें।';

  @override
  String playlistsNameWithSongSubtitle(String title) {
    return 'सबसे पहले “$title” जुड़ेगा।';
  }

  @override
  String get playlistsNameField => 'नाम';

  @override
  String get playlistsNameEmpty => 'पहले कोई नाम लिखें।';

  @override
  String playlistsNameTaken(String name) {
    return '“$name” नाम की प्लेलिस्ट पहले से है।';
  }

  @override
  String get playlistsCancel => 'रद्द करें';

  @override
  String get playlistsCreate => 'बनाएँ';

  @override
  String get playlistsAddTitle => 'प्लेलिस्ट में जोड़ें';

  @override
  String get playlistsAddNewHint => 'नाम दें, फिर यह गाना सबसे पहले जुड़ेगा';

  @override
  String playlistsRemovedSongsFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '“$name” से $_temp0 हटाए गए';
  }

  @override
  String get smartSectionTitle => 'स्मार्ट प्लेलिस्ट';

  @override
  String get smartSectionSubtitle => 'आपके बनाए नियमों से बनीं।';

  @override
  String get smartNew => 'नई स्मार्ट प्लेलिस्ट';

  @override
  String get smartNewHint => 'नियम चुनें, जैसे भाषा जापानी है';

  @override
  String get smartNewHintAiOff => 'नियम चुनें, जैसे रेटिंग 4 स्टार या ज़्यादा है';

  @override
  String get smartNeedsAi => 'AI फ़ीचर चाहिए। वे सेटिंग में बंद हैं।';

  @override
  String get smartNeedsAiTitle => 'इस प्लेलिस्ट को AI फ़ीचर चाहिए';

  @override
  String smartNewNumbered(int number) {
    return 'नई स्मार्ट प्लेलिस्ट $number';
  }

  @override
  String smartCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
      zero: 'कोई गाना मेल नहीं खाता',
    );
    return '$_temp0';
  }

  @override
  String smartCardCountSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'अब तक $count गाने',
      one: 'अब तक $count गाना',
      zero: 'अब तक कोई गाना मेल नहीं खाता',
    );
    return '$_temp0';
  }

  @override
  String get smartRulesJoin => ' · ';

  @override
  String get smartValuesAnd => ' और ';

  @override
  String get smartValuesOr => ' या ';

  @override
  String smartFieldName(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'स्टाइल',
      'mood': 'मूड',
      'energy': 'एनर्जी',
      'instrument': 'वाद्य',
      'bpm': 'टेम्पो (BPM)',
      'key': 'स्केल',
      'vocals': 'गायन',
      'language': 'भाषा',
      'artist': 'कलाकार',
      'album': 'एल्बम',
      'folder': 'फ़ोल्डर',
      'progression': 'कॉर्ड प्रोग्रेशन',
      'year': 'रिलीज़ का साल',
      'length': 'अवधि',
      'plays': 'चलने की गिनती',
      'liked': 'पसंदीदा',
      'other': 'रेटिंग',
    });
    return '$_temp0';
  }

  @override
  String smartFieldWord(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'स्टाइल',
      'mood': 'मूड',
      'energy': 'एनर्जी',
      'instrument': 'वाद्य',
      'bpm': 'BPM',
      'key': 'स्केल',
      'vocals': 'गायन',
      'language': 'भाषा',
      'artist': 'कलाकार',
      'album': 'एल्बम',
      'folder': 'फ़ोल्डर',
      'progression': 'कॉर्ड प्रोग्रेशन',
      'year': 'साल',
      'length': 'अवधि',
      'plays': 'चला',
      'liked': 'पसंदीदा',
      'other': 'रेटिंग',
    });
    return '$_temp0';
  }

  @override
  String smartOpWord(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'is': 'है',
      'isNot': 'नहीं है',
      'has': 'शामिल है',
      'hasNo': 'शामिल नहीं है',
      'isIn': 'में है',
      'isNotIn': 'में नहीं है',
      'below': 'से कम',
      'orMore': 'या ज़्यादा',
      'between': 'के बीच',
      'before': 'से पहले',
      'from': 'या उसके बाद',
      'moreThan': 'से ज़्यादा',
      'longerThan': 'से लंबा',
      'shorterThan': 'से छोटा',
      'other': 'से कम',
    });
    return '$_temp0';
  }

  @override
  String smartOpChip(String field, String op) {
    return '$field … $op';
  }

  @override
  String smartRule(String name, String op, String value) {
    return '$name $value $op';
  }

  @override
  String smartRuleWithoutName(String op, String value) {
    return '$value $op';
  }

  @override
  String smartRuleWithoutOp(String name, String value) {
    return '$name $value';
  }

  @override
  String smartFieldSub(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'जैसे K-pop या Baroque',
      'mood': 'सुकून भरा, खुश, उदास, उग्र, पार्टी, अकूस्टिक',
      'energy': 'शांत, स्थिर या जोशीला',
      'instrument': 'पियानो, सिंथ, ड्रम, गिटार, वायलिन',
      'bpm': 'जैसे 100 से कम, या 120 या ज़्यादा',
      'key': 'जैसे C मेजर',
      'vocals': 'गायन वाले, या सिर्फ़ संगीत',
      'language': 'गाने की भाषा, जैसे जापानी',
      'artist': 'एक या ज़्यादा कलाकार',
      'album': 'एक या ज़्यादा एल्बम',
      'folder': 'फ़ाइलें कहाँ हैं',
      'progression': 'जैसे 1-5-6-4 · Axis प्रोग्रेशन',
      'year': 'जैसे 2015 से',
      'length': 'जैसे 5:00 से छोटा',
      'plays': 'जैसे 10 से ज़्यादा बार',
      'liked': 'पसंद किया या नहीं',
      'other': 'जैसे 4 स्टार या ज़्यादा',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValue(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'शांत',
      'steady': 'स्थिर',
      'other': 'जोशीला',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValueLower(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'शांत',
      'steady': 'स्थिर',
      'other': 'जोशीला',
    });
    return '$_temp0';
  }

  @override
  String get smartVocalsYes => 'हाँ, गायन है';

  @override
  String get smartVocalsNo => 'नहीं, सिर्फ़ संगीत';

  @override
  String get smartLikedYes => 'पसंद किया';

  @override
  String get smartLikedNo => 'पसंद नहीं किया';

  @override
  String get smartYes => 'हाँ';

  @override
  String get smartNo => 'नहीं';

  @override
  String smartRatingValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 स्टार',
      'fourOrMore': '4 स्टार या ज़्यादा',
      'threeOrMore': '3 स्टार या ज़्यादा',
      'twoOrMore': '2 स्टार या ज़्यादा',
      'rated': 'रेटिंग वाले',
      'other': 'बिना रेटिंग',
    });
    return '$_temp0';
  }

  @override
  String smartRatingRuleValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 स्टार',
      'fourOrMore': '4 स्टार या ज़्यादा',
      'threeOrMore': '3 स्टार या ज़्यादा',
      'twoOrMore': '2 स्टार या ज़्यादा',
      'rated': 'कोई भी',
      'other': 'कोई नहीं',
    });
    return '$_temp0';
  }

  @override
  String get smartTopFolder => 'Music (सबसे ऊपर का फ़ोल्डर)';

  @override
  String smartTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बार',
      one: '$count बार',
    );
    return '$_temp0';
  }

  @override
  String smartBetweenValue(int from, int to) {
    return '$from और $to';
  }

  @override
  String smartOrMoreValue(int number) {
    return '$number या ज़्यादा';
  }

  @override
  String smartLengthRange(String from, String to) {
    return '$from से $to';
  }

  @override
  String get smartLengthAny => 'कोई भी अवधि';

  @override
  String smartLengthAndMore(String time) {
    return '$time+';
  }

  @override
  String get smartLengthNoShortest => 'कोई न्यूनतम अवधि नहीं';

  @override
  String get smartLengthNoLongest => 'कोई अधिकतम अवधि नहीं';

  @override
  String smartSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours घंटे',
      one: '$hours घंटा',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes मिनट',
      one: '$minutes मिनट',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds सेकंड',
      one: '$seconds सेकंड',
    );
    return '$_temp0';
  }

  @override
  String get smartEditRules => 'नियम बदलें';

  @override
  String get smartRename => 'नाम बदलें';

  @override
  String get smartDelete => 'हटाएँ';

  @override
  String get smartEmptyTitle => 'अभी कोई गाना मेल नहीं खाता';

  @override
  String get smartEmptyText => 'ज़्यादा गाने आने देने के लिए नियम बदलें।';

  @override
  String get smartAnalysisRunning =>
      'विश्लेषण अभी चल रहा है, इसलिए बाद में और गाने मेल खा सकते हैं।';

  @override
  String get smartBuilderEditTitle => 'नियम बदलें';

  @override
  String get smartAiOffNote =>
      'AI फ़ीचर बंद हैं, इसलिए स्टाइल, मूड, वाद्य, टेम्पो, स्केल, गायन और भाषा के नियम जोड़े या बदले नहीं जा सकते।';

  @override
  String get smartRulesHeading => 'हर नियम से मेल खाने वाले गाने';

  @override
  String get smartAiTag => 'AI टैग';

  @override
  String get smartRuleOff => 'AI फ़ीचर बंद होने पर बदला नहीं जा सकता';

  @override
  String smartChangeRule(String rule) {
    return 'नियम बदलें: $rule';
  }

  @override
  String smartRemoveRule(String rule) {
    return 'नियम हटाएँ: $rule';
  }

  @override
  String smartRuleRemoved(String rule) {
    return '“$rule” हटाया गया';
  }

  @override
  String smartNoRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'अभी कोई नियम नहीं, इसलिए सभी $count गाने मेल खाते हैं। कम करने के लिए नियम जोड़ें।',
      one: 'अभी कोई नियम नहीं, इसलिए $count गाना मेल खाता है। कम करने के लिए नियम जोड़ें।',
      zero: 'अभी कोई नियम नहीं। गाने चुनने के लिए नियम जोड़ें।',
    );
    return '$_temp0';
  }

  @override
  String get smartAddRule => 'नियम जोड़ें';

  @override
  String get smartNone => '0';

  @override
  String smartPreviewMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'गाने मेल खाते हैं',
      one: 'गाना मेल खाता है',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'गाने अब तक मेल खाते हैं',
      one: 'गाना अब तक मेल खाता है',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '…और $count गाने',
      one: '…और $count गाना',
    );
    return '$_temp0';
  }

  @override
  String get smartNoMatchTitle => 'कोई गाना मेल नहीं खाता';

  @override
  String get smartNoMatchText => 'कोई नियम हटाएँ, या किसी नियम में और वैल्यू चुनें।';

  @override
  String get smartNoMusicTitle => 'आपकी लाइब्रेरी में अभी कोई म्यूज़िक नहीं है';

  @override
  String get smartNoMusicText =>
      'ऐप को म्यूज़िक मिलने पर आपके नियमों से मेल खाते गाने यहाँ दिखेंगे।';

  @override
  String get smartNoMatchTextSoFar =>
      'विश्लेषण अभी चल रहा है, इसलिए बाद में और गाने मेल खा सकते हैं। कोई नियम हटाएँ, या किसी नियम में और वैल्यू चुनें।';

  @override
  String get smartSave => 'सेव करें';

  @override
  String get smartSaveChanges => 'बदलाव सेव करें';

  @override
  String get smartNeedRule => 'पहले कम से कम एक नियम जोड़ें';

  @override
  String smartSavedNew(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '“$name” सेव हुई · $_temp0';
  }

  @override
  String smartSaved(String name) {
    return '“$name” सेव हुई';
  }

  @override
  String get smartOpen => 'खोलें';

  @override
  String get smartAddRuleSubtitle => 'गानों को हर नियम से मेल खाना होगा।';

  @override
  String get smartGroupAi => 'AI टैग';

  @override
  String get smartGroupChords => 'कॉर्ड से';

  @override
  String get smartGroupFiles => 'आपकी फ़ाइलें और सुनना';

  @override
  String get smartAiOffGroupNote =>
      'AI फ़ीचर बंद हैं। इन नियमों के लिए उन्हें सेटिंग में चालू करें।';

  @override
  String get smartFieldInUse => 'इस्तेमाल में · बदलने के लिए टैप करें';

  @override
  String get smartFieldOffAi => 'AI फ़ीचर बंद होने पर बंद';

  @override
  String get smartFromFiles => 'आपकी म्यूज़िक फ़ाइलों से।';

  @override
  String smartHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'mood': 'एक गाने के कई मूड हो सकते हैं, जैसे खुश और पार्टी।',
      'energy': 'डांस-योग्यता और मूड से, शांत से जोशीले पैमाने पर।',
      'language': 'गाने की भाषा। तभी दिखती है जब AI को पक्का हो।',
      'folder': 'सब-फ़ोल्डर के गाने भी गिने जाते हैं।',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String smartHintBpm(int mediumFrom, int fastFrom) {
    return 'प्रति मिनट बीट। $mediumFrom से कम धीमा है, $fastFrom या ज़्यादा तेज़।';
  }

  @override
  String smartYearHint(int withYear, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count में से $withYear गानों के टैग में साल है। बाकी कभी मेल नहीं खाते।',
      one: '$count में से $withYear गाने के टैग में साल है। बाकी कभी मेल नहीं खाते।',
    );
    return '$_temp0';
  }

  @override
  String get smartNoPlays =>
      'अभी कोई सुनने का इतिहास नहीं। गिनती आपके पहली बार चलाने से शुरू होती है।';

  @override
  String smartSearchValues(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'स्टाइल खोजें',
      'key': 'स्केल खोजें',
      'language': 'भाषाएँ खोजें',
      'artist': 'कलाकार खोजें',
      'album': 'एल्बम खोजें',
      'other': 'फ़ोल्डर खोजें',
    });
    return '$_temp0';
  }

  @override
  String smartMoreValues(int count) {
    return '$count और। खोजने के लिए टाइप करें।';
  }

  @override
  String smartNoValues(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'ai': 'आपके गानों में अभी कुछ पहचाना नहीं गया।',
      'other': 'आपके गानों में अभी कुछ नहीं।',
    });
    return '$_temp0';
  }

  @override
  String smartNothingCalled(String query) {
    return '“$query” नाम का कुछ नहीं।';
  }

  @override
  String smartValueSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0';
  }

  @override
  String smartValueGroupSongs(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$group · $_temp0';
  }

  @override
  String smartNumberLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'bpm': 'BPM', 'plays': 'बार', 'other': 'साल'});
    return '$_temp0';
  }

  @override
  String get smartFrom => 'से';

  @override
  String get smartTo => 'तक';

  @override
  String get smartAnd => 'और';

  @override
  String smartLiveMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'गाने इस नियम से मेल खाते हैं',
      one: 'गाना इस नियम से मेल खाता है',
    );
    return '$_temp0';
  }

  @override
  String smartLiveMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'गाने अब तक इस नियम से मेल खाते हैं',
      one: 'गाना अब तक इस नियम से मेल खाता है',
    );
    return '$_temp0';
  }

  @override
  String get smartPickOneToCount => 'कितने गाने मेल खाते हैं, यह देखने के लिए कम से कम एक चुनें';

  @override
  String get smartPickNumberToCount => 'कितने गाने मेल खाते हैं, यह देखने के लिए कोई संख्या चुनें';

  @override
  String get smartPickLengthToCount => 'कितने गाने मेल खाते हैं, यह देखने के लिए कोई हैंडल खिसकाएँ';

  @override
  String get smartCancel => 'रद्द करें';

  @override
  String get smartAddRuleButton => 'नियम जोड़ें';

  @override
  String get smartDone => 'हो गया';

  @override
  String get smartSongsWith => 'गाने जिनमें हों';

  @override
  String get smartAnyOfThese => 'इनमें से कोई भी';

  @override
  String get smartAllOfThese => 'ये सभी';

  @override
  String get smartHowItMatches => 'मिलान कैसे हो';

  @override
  String get exportPlaylistTitle => 'प्लेलिस्ट एक्सपोर्ट करें';

  @override
  String get exportAllTitle => 'सभी प्लेलिस्ट एक्सपोर्ट करें';

  @override
  String exportPlaylistSubtitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '“$name” · $_temp0';
  }

  @override
  String exportAllSubtitle(int playlistCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount प्लेलिस्ट',
      one: '$playlistCount प्लेलिस्ट',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount गाने',
      one: '$songCount गाना',
    );
    return '$_temp0, $_temp1। हर प्लेलिस्ट की एक फ़ाइल।';
  }

  @override
  String get exportWhoOpens => 'फ़ाइल कौन खोलेगा?';

  @override
  String get exportForPhone => 'इस फ़ोन के किसी और ऐप के लिए';

  @override
  String get exportForPhoneHint => 'हर गाने का फ़ोन में पूरा पता लिखा जाता है';

  @override
  String get exportForComputer => 'कंप्यूटर के लिए';

  @override
  String get exportForComputerHint => 'जब आप अपना पूरा Music फ़ोल्डर कॉपी करें, तब काम करता है';

  @override
  String get exportFileLooks => 'फ़ाइल कैसी दिखती है';

  @override
  String get exportFirstFile => 'पहली फ़ाइल';

  @override
  String exportMoreSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '…और $_temp0';
  }

  @override
  String get exportFileNameSeparator => ' · ';

  @override
  String get exportSaveTo => 'यहाँ सेव करें';

  @override
  String get exportChange => 'बदलें';

  @override
  String exportChangeFolder(String folder) {
    return 'फ़ोल्डर बदलें, अभी $folder';
  }

  @override
  String get exportUtf8Note =>
      'M3U8 टेक्स्ट के रूप में सेव होता है, इसलिए जापानी और कोरियाई गानों के नाम सही रहते हैं।';

  @override
  String get exportShare => 'शेयर करें';

  @override
  String get exportSave => 'सेव करें';

  @override
  String exportSaved(String name, int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '“$name” ($_temp0) $folder में एक्सपोर्ट हुई';
  }

  @override
  String exportSavedAll(int playlistCount, int songCount, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount प्लेलिस्ट',
      one: '$playlistCount प्लेलिस्ट',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount गाने',
      one: '$songCount गाना',
    );
    return '$_temp0 ($_temp1) $folder में एक्सपोर्ट हुईं';
  }

  @override
  String get exportFailed => 'फ़ाइल सेव नहीं हो सकी। फिर से कोशिश करें।';

  @override
  String get exportLoadFailed => 'एक्सपोर्ट के लिए गाने लोड नहीं हो सके।';

  @override
  String get exportNothing => 'एक्सपोर्ट करने के लिए कोई गाना नहीं है।';

  @override
  String get exportFallbackFileName => 'प्लेलिस्ट';

  @override
  String exportSnapshotNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return 'इसमें अभी मौजूद $_temp0 सेव होंगे। फ़ाइल बाद में नहीं बदलेगी।';
  }

  @override
  String get exportSnapshotNoteAll =>
      'स्मार्ट प्लेलिस्ट अभी मौजूद गाने सेव करती हैं। फ़ाइलें बाद में नहीं बदलेंगी।';

  @override
  String exportChoiceTitle(String name) {
    return '“$name” एक्सपोर्ट करें';
  }

  @override
  String exportChoiceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0। आप क्या सेव करना चाहते हैं?';
  }

  @override
  String get exportChoiceFile => 'सिर्फ़ प्लेलिस्ट फ़ाइल';

  @override
  String get exportChoiceFileHint => 'एक छोटी .m3u8 फ़ाइल। गाने जहाँ हैं वहीं रहते हैं।';

  @override
  String get exportChoiceZip => 'प्लेलिस्ट और उसके गाने';

  @override
  String exportChoiceZipHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों की फ़ाइलें',
      one: '$count गाने की फ़ाइल',
    );
    return 'एक .zip जिसमें प्लेलिस्ट फ़ाइल और $_temp0';
  }

  @override
  String exportChoiceZipHintSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों की फ़ाइलें',
      one: '$count गाने की फ़ाइल',
    );
    return 'एक .zip जिसमें प्लेलिस्ट फ़ाइल और $_temp0 · $size';
  }

  @override
  String exportChoiceSnapshot(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return 'इसमें अभी मौजूद $_temp0 सेव होंगे।';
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
    return '“$file” सेव करें';
  }

  @override
  String exportZipSubtitle(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ाइलें',
      one: '$count फ़ाइल',
    );
    return '$_temp0 · $size';
  }

  @override
  String get exportZipInside => '.zip के अंदर';

  @override
  String exportZipMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों की फ़ाइलें',
      one: '$count गाने की फ़ाइल',
    );
    return '…और $_temp0';
  }

  @override
  String get exportZipNote =>
      'प्लेलिस्ट फ़ाइल अपने साथ वाले गानों की ओर इशारा करती है, इसलिए .zip कहीं भी खोलने पर काम करती है।';

  @override
  String get exportZipDownload => 'Download';

  @override
  String get exportCancel => 'रद्द करें';

  @override
  String exportZipSaving(String done, String total) {
    return 'सेव हो रहा है… $total में से $done';
  }

  @override
  String exportZipSaved(String file, String folder) {
    return '“$file” $folder में सेव हुई';
  }

  @override
  String get exportZipStopped => 'एक्सपोर्ट रोका गया। कुछ भी सेव नहीं हुआ।';

  @override
  String exportZipLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों की फ़ाइलें पढ़ी नहीं जा सकतीं, इसलिए उन्हें छोड़ा गया है।',
      one: '$count गाने की फ़ाइल पढ़ी नहीं जा सकती, इसलिए उसे छोड़ा गया है।',
    );
    return '$_temp0';
  }

  @override
  String exportZipNoSpace(String size) {
    return '$size के लिए काफ़ी जगह नहीं है। कुछ भी सेव नहीं हुआ।';
  }

  @override
  String exportZipTooLarge(String size) {
    return 'यह स्टोरेज $size की फ़ाइल नहीं रख सकता। कुछ भी सेव नहीं हुआ।';
  }

  @override
  String exportZipSongUnreadable(String file) {
    return '“$file” पढ़ी नहीं जा सकी। कुछ भी सेव नहीं हुआ।';
  }

  @override
  String get exportZipFolderGone => 'इस फ़ोल्डर में सेव नहीं हो सका। कुछ भी सेव नहीं हुआ।';

  @override
  String get exportZipFailed => '.zip सेव नहीं हो सकी। कुछ भी सेव नहीं हुआ।';

  @override
  String exportZipInterrupted(String file) {
    return '“$file” सेव होने से पहले ऐप बंद हो गया। इसे फिर से एक्सपोर्ट करें।';
  }

  @override
  String get searchFieldLabel => 'गाने, कलाकार, एल्बम, प्लेलिस्ट और लिरिक्स खोजें';

  @override
  String get searchFieldHint => 'गाने, कलाकार, एल्बम, लिरिक्स';

  @override
  String get searchClearField => 'खोज मिटाएँ';

  @override
  String get searchRecent => 'हाल की खोजें';

  @override
  String get searchClear => 'मिटाएँ';

  @override
  String get searchRecentEmpty => 'आपकी खोजें यहाँ दिखती हैं। वे इसी फ़ोन पर रहती हैं।';

  @override
  String searchRemoveRecent(String query) {
    return 'हाल की खोजों से $query हटाएँ';
  }

  @override
  String get searchRecentCleared => 'हाल की खोजें मिटा दी गईं';

  @override
  String get searchBrowseBy => 'इनसे ब्राउज़ करें';

  @override
  String get searchBrowseStyles => 'स्टाइल';

  @override
  String get searchBrowseLanguages => 'गानों की भाषाएँ';

  @override
  String searchChipLabel(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$label, $_temp0';
  }

  @override
  String get searchGroupSongs => 'गाने';

  @override
  String get searchGroupArtists => 'कलाकार';

  @override
  String get searchGroupAlbums => 'एल्बम';

  @override
  String get searchGroupPlaylists => 'प्लेलिस्ट';

  @override
  String get searchSeeAll => 'सभी देखें';

  @override
  String get searchShowLess => 'कम दिखाएँ';

  @override
  String searchArtistAndAlbum(String artist, String album) {
    return '$artist · $album';
  }

  @override
  String searchNoResults(String query) {
    return '“$query” के लिए कोई नतीजा नहीं';
  }

  @override
  String get searchNoResultsHint =>
      'वर्तनी जाँचें, या कम शब्द, किसी कलाकार का नाम या लिरिक्स की एक पंक्ति आज़माएँ।';

  @override
  String get searchClearSearch => 'खोज मिटाएँ';

  @override
  String get searchLoadFailed => 'खोज के लिए आपकी लाइब्रेरी लोड नहीं हो सकी';

  @override
  String searchArtistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return 'कलाकार · $_temp0';
  }

  @override
  String searchAlbumRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return 'एल्बम · $_temp0';
  }

  @override
  String searchFavouritesRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
      zero: 'आपके दिल वाले गाने',
    );
    return 'प्लेलिस्ट · $_temp0';
  }

  @override
  String searchPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
      zero: 'अभी कोई गाना नहीं',
    );
    return 'प्लेलिस्ट · $_temp0';
  }

  @override
  String searchSmartPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return 'स्मार्ट प्लेलिस्ट · $_temp0';
  }

  @override
  String searchSoundMixRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return 'साउंड मिक्स · $_temp0';
  }

  @override
  String get searchBrowseNoteAnalysing => 'गिनती में अब तक विश्लेषण हुए गाने हैं।';

  @override
  String get searchBrowseHoldHint => 'कोई भाषा छिपाने के लिए उसे दबाए रखें।';

  @override
  String searchHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने बने रहेंगे',
      one: '$count गाना बना रहेगा',
    );
    return '“$label” छिपाया। इसके $_temp0।';
  }

  @override
  String get searchVocals => 'गायन वाले';

  @override
  String get searchInstrumental => 'सिर्फ़ संगीत';

  @override
  String get searchClearBlocks => 'सब हटाएँ';

  @override
  String searchJoin(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {'and': 'और', 'other': 'या'});
    return '$_temp0';
  }

  @override
  String searchJoinLabel(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {
      'and': '“और” से जुड़े हैं। “या” करें',
      'other': '“या” से जुड़े हैं। “और” करें',
    });
    return '$_temp0';
  }

  @override
  String searchBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'स्टाइल',
      'language': 'भाषा',
      'voice': 'आवाज़',
      'mood': 'मूड',
      'other': 'वाद्य',
    });
    return '$_temp0';
  }

  @override
  String searchRemoveBlock(String label, String kind) {
    return 'खोज से $label ($kind) हटाएँ';
  }

  @override
  String searchPhraseLanguage(String language) {
    return '$language में गाए गए';
  }

  @override
  String get searchPhraseVocals => 'गायन वाले';

  @override
  String get searchPhraseInstrumental => 'सिर्फ़ संगीत वाले';

  @override
  String searchPhraseMood(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'सुकून भरे',
      'happy': 'खुशनुमा',
      'sad': 'उदास',
      'aggressive': 'उग्र',
      'party': 'पार्टी के लिए अच्छे',
      'other': 'अकूस्टिक',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseMoodFeel(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'सुकून भरे एहसास',
      'happy': 'खुशनुमा एहसास',
      'sad': 'उदास एहसास',
      'aggressive': 'उग्र एहसास',
      'party': 'पार्टी के एहसास',
      'other': 'अकूस्टिक एहसास',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseWithFeel(String feel) {
    return '$feel वाले';
  }

  @override
  String searchPhraseInstrument(String instrument) {
    return '$instrument वाले';
  }

  @override
  String searchWordsOr(String left, String right) {
    return '$left या $right';
  }

  @override
  String searchWordsAnd(String left, String right) {
    return '$left और $right';
  }

  @override
  String searchWordsGroup(String words) {
    return '($words)';
  }

  @override
  String searchWordsEitherThenAll(String either, String rest) {
    return '$either, और $rest';
  }

  @override
  String searchSentenceThatAre(String words) {
    return 'गाने जो $words हैं';
  }

  @override
  String searchSentence(String words) {
    return '$words गाने';
  }

  @override
  String searchSentenceWithText(String sentence, String text) {
    return '$sentence, और “$text” से मेल खाते हैं';
  }

  @override
  String searchSentenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '· $_temp0';
  }

  @override
  String searchPlayingFromText(String text) {
    return 'खोज “$text”';
  }

  @override
  String searchPlayingFromBlocks(String blocks) {
    return 'खोज: $blocks';
  }

  @override
  String searchPlayingFromTextAndBlocks(String text, String blocks) {
    return 'खोज “$text” · $blocks';
  }

  @override
  String searchOpenLabelPage(String label) {
    return '$label पेज खोलें';
  }

  @override
  String get searchAddToSearch => 'खोज में जोड़ें:';

  @override
  String searchSuggestionMeta(String kind, int count) {
    return '· $kind · $count';
  }

  @override
  String searchSuggestionLabel(String label, String kind, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$label, $kind, $_temp0, खोज में जोड़ें';
  }

  @override
  String searchBlocksNoMatch(String blocks) {
    return '$blocks से कोई गाना मेल नहीं खाता';
  }

  @override
  String searchBlocksNoMatchWithText(String blocks, String text) {
    return '$blocks और “$text” से कोई गाना मेल नहीं खाता';
  }

  @override
  String get searchBlocksNoMatchHintMany => 'ऊपर से कोई ब्लॉक हटाएँ, या उन्हें “या” से जोड़ें।';

  @override
  String get searchBlocksNoMatchHintOne => 'कोई दूसरा शब्द आज़माएँ, या ऊपर का ब्लॉक हटाएँ।';

  @override
  String get searchSwitchToOr => '“या” पर स्विच करें';

  @override
  String searchFilterName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'voice': 'आवाज़',
      'style': 'स्टाइल',
      'language': 'भाषा',
      'mood': 'मूड',
      'other': 'वाद्य',
    });
    return '$_temp0';
  }

  @override
  String searchFilterPicked(String name, int count) {
    return '$name, $count चुने गए';
  }

  @override
  String get searchPickerFindStyle => 'स्टाइल खोजें';

  @override
  String get searchPickerFindInstrument => 'वाद्य खोजें';

  @override
  String get searchPickerHint => 'जोड़ने के लिए टैप करें। हटाने के लिए चुने हुए पर टैप करें।';

  @override
  String get searchPickerFieldLabel => 'जोड़ने के लिए लेबल खोजें';

  @override
  String searchPickerStylesCapped(int shown, int total) {
    return '$total में से $shown सबसे बड़े स्टाइल दिख रहे हैं। बाकी के लिए टाइप करें।';
  }

  @override
  String get searchPickerKeepTyping => 'और देखने के लिए टाइप करते रहें।';

  @override
  String searchPickerNone(String query) {
    return 'कोई लेबल “$query” से शुरू नहीं होता';
  }

  @override
  String get searchPickerNoneHint => 'सिर्फ़ आपके गानों वाले लेबल सूची में हैं।';

  @override
  String get searchPickerNotAnalysed => 'आपके गानों का विश्लेषण होने पर लेबल यहाँ दिखेंगे।';

  @override
  String searchPickerShowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0 दिखाएँ';
  }

  @override
  String get searchPickerDone => 'हो गया';

  @override
  String get nowPlayingPlayingFrom => 'यहाँ से चल रहा है';

  @override
  String get nowPlayingClose => 'अभी चल रहा है स्क्रीन बंद करें';

  @override
  String get nowPlayingNothing => 'कुछ नहीं चल रहा';

  @override
  String get nowPlayingAddFavourite => 'पसंदीदा में जोड़ें';

  @override
  String get nowPlayingRemoveFavourite => 'पसंदीदा से हटाएँ';

  @override
  String get nowPlayingAddedToFavourites => 'पसंदीदा में जोड़ा गया';

  @override
  String get nowPlayingRemovedFromFavourites => 'पसंदीदा से हटाया गया';

  @override
  String get nowPlayingRepeatOff => 'दोहराना बंद';

  @override
  String get nowPlayingRepeatAll => 'सभी दोहराएँ';

  @override
  String get nowPlayingRepeatOne => 'यह गाना दोहराएँ';

  @override
  String get aiTagOpenHint => 'गाने की जानकारी खोलें';

  @override
  String get nowPlayingSeek => 'गाने में स्थान';

  @override
  String nowPlayingSeekValue(String position, String duration) {
    return '$duration में से $position';
  }

  @override
  String get nowPlayingMoreLikeThis => 'इसके जैसे और';

  @override
  String get nowPlayingSongInfo => 'गाने की जानकारी';

  @override
  String get nowPlayingQueue => 'कतार';

  @override
  String nowPlayingMoreLikeSubtitle(String title) {
    return 'आपकी लाइब्रेरी के गाने जो $title जैसे सुनाई देते हैं।';
  }

  @override
  String get nowPlayingVeryClose => 'बहुत करीबी मेल';

  @override
  String get nowPlayingCloseMatch => 'करीबी मेल';

  @override
  String get nowPlayingLooselySimilar => 'थोड़ा-बहुत मिलता-जुलता';

  @override
  String get nowPlayingMoreLikeNone => 'आपकी लाइब्रेरी में अभी कोई और गाना इस जैसा नहीं है।';

  @override
  String get nowPlayingMoreLikeError => 'इस जैसे गाने नहीं मिल सके। बाद में फिर कोशिश करें।';

  @override
  String get nowPlayingPlayTheseNext => 'इन्हें अगला चलाएँ';

  @override
  String nowPlayingUpNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return 'आगे: इस जैसे $_temp0';
  }

  @override
  String nowPlayingPlaySong(String title) {
    return '$title चलाएँ';
  }

  @override
  String nowPlayingSongInfoSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get nowPlayingRatingLabel => 'आपकी रेटिंग · वैकल्पिक';

  @override
  String nowPlayingRateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars स्टार',
      one: '$stars स्टार',
    );
    return '$_temp0';
  }

  @override
  String get nowPlayingRatingNote =>
      'आप प्लेलिस्ट में रेटिंग को फ़िल्टर की तरह इस्तेमाल कर सकते हैं।';

  @override
  String get nowPlayingRatingNoteRated =>
      'हटाने के लिए उसी स्टार पर फिर टैप करें। आप प्लेलिस्ट में रेटिंग को फ़िल्टर की तरह इस्तेमाल कर सकते हैं।';

  @override
  String get nowPlayingTagsLabel => 'टैग';

  @override
  String get nowPlayingNotAnalysed => 'अभी विश्लेषण नहीं हुआ';

  @override
  String get nowPlayingCantAnalyse => 'विश्लेषण नहीं हो सकता';

  @override
  String get nowPlayingStyleLabel => 'स्टाइल';

  @override
  String get nowPlayingVoiceLabel => 'आवाज़';

  @override
  String get nowPlayingLanguageLabel => 'भाषा';

  @override
  String get nowPlayingTempoLabel => 'टेम्पो';

  @override
  String get nowPlayingKeyLabel => 'स्केल';

  @override
  String get nowPlayingMoodLabel => 'मूड';

  @override
  String get nowPlayingEnergyLabel => 'एनर्जी';

  @override
  String get nowPlayingHintSure => 'काफ़ी हद तक पक्का';

  @override
  String get nowPlayingHintMaybe => 'पक्का नहीं, मोटा अनुमान';

  @override
  String get nowPlayingHintUnsure => 'नाम बताने लायक पक्का नहीं';

  @override
  String get nowPlayingFixedByYou => 'आपने ठीक किया';

  @override
  String get nowPlayingVocals => 'गायन वाला';

  @override
  String get nowPlayingInstrumental => 'सिर्फ़ संगीत';

  @override
  String get nowPlayingLanguageUnsure => 'पक्का नहीं';

  @override
  String nowPlayingLanguageMaybe(String language) {
    return 'शायद $language, दिखाने लायक पक्का नहीं';
  }

  @override
  String get nowPlayingNoSinging => 'गायन नहीं';

  @override
  String nowPlayingTempo(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'धीमा',
      'medium': 'मध्यम',
      'other': 'तेज़',
    });
    return '$bpm BPM ($_temp0)';
  }

  @override
  String get nowPlayingEnergyCalm => 'शांत';

  @override
  String get nowPlayingEnergyEnergetic => 'जोशीला';

  @override
  String get nowPlayingFile => 'फ़ाइल';

  @override
  String get nowPlayingLength => 'अवधि';

  @override
  String get nowPlayingMenuLabel => 'और विकल्प';

  @override
  String get nowPlayingAdd => 'जोड़ें';

  @override
  String get nowPlayingAddLabel => 'प्लेलिस्ट में जोड़ें';

  @override
  String get sleepTimerTitle => 'स्लीप टाइमर';

  @override
  String get sleepTimerMenuOn => 'स्लीप टाइमर · चालू';

  @override
  String get sleepTimerSubtitle => 'म्यूज़िक धीरे-धीरे बंद हो जाएगा।';

  @override
  String sleepTimerMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes मिनट',
      one: '$minutes मिनट',
    );
    return '$_temp0';
  }

  @override
  String get sleepTimerOneHour => '1 घंटा';

  @override
  String get sleepTimerEndOfSong => 'इस गाने के अंत में';

  @override
  String get sleepTimerTurnOff => 'टाइमर बंद करें';

  @override
  String sleepTimerStopsIn(String time) {
    return '$time में म्यूज़िक रुकेगा';
  }

  @override
  String get sleepTimerStopsAfterSong => 'इस गाने के बाद म्यूज़िक रुकेगा';

  @override
  String get sleepTimerCancel => 'रद्द करें';

  @override
  String get sleepTimerOff => 'स्लीप टाइमर बंद';

  @override
  String libraryJoined(String first, String second) {
    return '$first · $second';
  }

  @override
  String libraryChipCount(String label, int count) {
    return '$label  $count';
  }

  @override
  String get queueTitle => 'कतार';

  @override
  String get queueClose => 'कतार बंद करें';

  @override
  String get queueNowPlaying => 'अभी चल रहा है';

  @override
  String queuePlayingFrom(String listName) {
    return '$listName से चल रहा है';
  }

  @override
  String get queueAddedByYou => 'आपने जोड़े';

  @override
  String queueAddedByYouCount(String songs) {
    return '$songs · अगले चलेंगे';
  }

  @override
  String get queueUpNext => 'आगे';

  @override
  String queueThenFrom(String listName) {
    return 'फिर $listName से';
  }

  @override
  String queueMoreSongs(int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      hidden,
      locale: localeName,
      other: '$hidden और गाने',
      one: '$hidden और गाना',
    );
    return '$_temp0';
  }

  @override
  String queueShowMore(int count) {
    return '$count और दिखाएँ';
  }

  @override
  String get queuePlayNext => 'अगला चलाएँ';

  @override
  String get queueRemove => 'हटाएँ';

  @override
  String queueRemoved(String title) {
    return '“$title” हटाया गया';
  }

  @override
  String queuePlaysNext(String title) {
    return '“$title” अगला चलेगा';
  }

  @override
  String queuePlaysNextCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने अगले चलेंगे',
      one: '$count गाना अगला चलेगा',
    );
    return '$_temp0';
  }

  @override
  String queueDragHandle(String title) {
    return '$title का क्रम बदलें। खिसकाने के लिए दबाकर खींचें।';
  }

  @override
  String get queueEmptyTitle => 'आगे कुछ नहीं';

  @override
  String get queueEmptyMessage => 'यह गाना खत्म होने पर म्यूज़िक रुक जाएगा।';

  @override
  String get queuePlayMoreLikeThis => 'इसके जैसे और चलाएँ';

  @override
  String queueHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इससे पहले $count गाने',
      one: 'इससे पहले $count गाना',
    );
    return '$_temp0';
  }

  @override
  String get queueNoHistory => 'इससे पहले कोई गाना नहीं';

  @override
  String queueHistoryShowingLast(int shown, int total) {
    return '$total में से आखिरी $shown दिख रहे हैं';
  }

  @override
  String queuePlaySong(String title) {
    return '$title चलाएँ';
  }

  @override
  String get queueClear => 'हटाएँ';

  @override
  String queueCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आपके जोड़े $count गाने हटाए गए',
      one: 'आपका जोड़ा $count गाना हटाया गया',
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
      'calm': 'शांत',
      'steady': 'स्थिर',
      'other': 'जोशीला',
    });
    return '$_temp0';
  }

  @override
  String tagFixTitle(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'गलत स्टाइल?',
      'language': 'गलत भाषा?',
      'vocals': 'गायन या सिर्फ़ संगीत?',
      'bpm': 'गलत टेम्पो?',
      'longFile': 'मिक्स या एक ही रचना?',
      'other': 'गलत स्केल?',
    });
    return '$_temp0';
  }

  @override
  String tagFixSongLine(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get tagFixBackToSongInfo => 'गाने की जानकारी पर वापस';

  @override
  String get aiTagMix => 'कई गानों का मिक्स';

  @override
  String aiTagMixStyle(String style) {
    return 'मिक्स · $style';
  }

  @override
  String get songInfoLongFileLabel => 'लंबी फ़ाइल';

  @override
  String get songInfoLongFileMix => 'कई गानों का मिक्स';

  @override
  String get songInfoLongFileMixHint => 'टेम्पो और स्केल हर गाने में बदलते हैं';

  @override
  String get songInfoLongFileOnePiece => 'एक ही रचना';

  @override
  String get songInfoLongFileOnePieceHint => 'एक गाना, अपने टेम्पो और स्केल के साथ';

  @override
  String songInfoAppSaid(String value) {
    return 'ऐप ने कहा: $value';
  }

  @override
  String get songInfoMixValue => 'मिक्स';

  @override
  String get songInfoMixChanges => 'हर गाने में बदलता है';

  @override
  String get songInfoMixBlend => 'पूरे मिक्स का मिला-जुला रूप';

  @override
  String get songInfoMixBlendRough => 'पूरे मिक्स का मिला-जुला रूप, मोटा अनुमान';

  @override
  String get songInfoMixLanguage => 'मिक्स के एक हिस्से से';

  @override
  String get tagFixAppGuessed => 'ऐप का अनुमान';

  @override
  String tagFixLongMixNote(int minutes, String word) {
    return '$minutes मिनट से लंबा है, और नाम में “$word” है।';
  }

  @override
  String tagFixLongOnePieceNote(int minutes) {
    return '$minutes मिनट से लंबा है, पर नाम में “mix” जैसा कोई शब्द नहीं।';
  }

  @override
  String get tagFixThisIsMix => 'यह मिक्स है';

  @override
  String get tagFixThisIsMixDetail =>
      'एक फ़ाइल में कई गाने। टेम्पो और स्केल में “मिक्स” दिखेगा, और यह टेम्पो और स्केल फ़िल्टर से बाहर रहेगा।';

  @override
  String get tagFixThisIsOnePiece => 'यह एक ही रचना है';

  @override
  String get tagFixThisIsOnePieceDetail =>
      'एक लंबा गाना या रचना। यह अपना टेम्पो और स्केल दिखाती है।';

  @override
  String get tagFixMarkedMix => 'मिक्स के रूप में चिह्नित';

  @override
  String get tagFixMarkedOnePiece => 'एक रचना के रूप में चिह्नित';

  @override
  String get tagFixBackToApp => 'ऐप के अनुमान पर वापस';

  @override
  String get tagFixMixGuess => 'मिक्स (हर गाने में बदलता है)';

  @override
  String tagFixMixHeardTempo(int minutes, int bpm) {
    return 'बीच के $minutes मिनट में इसने $bpm BPM सुना।';
  }

  @override
  String tagFixMixHeardKey(int minutes, String key) {
    return 'बीच के $minutes मिनट में इसने $key सुना।';
  }

  @override
  String get tagFixAiGuessed => 'AI का अनुमान';

  @override
  String get tagFixPickRight => 'सही जवाब चुनें';

  @override
  String tagFixStyleGuessNote(int percent) {
    return 'गाने $percent% या उससे ज़्यादा वाले हर अनुमान के नीचे दिखते हैं।';
  }

  @override
  String tagFixPercent(int percent) {
    return '$percent%';
  }

  @override
  String tagFixLanguageSure(int percent) {
    return '$percent% पक्का';
  }

  @override
  String tagFixLanguageTooUnsure(int percent) {
    return '$percent% पक्का, दिखाने लायक नहीं';
  }

  @override
  String get tagFixNoSinging => 'गायन नहीं';

  @override
  String get tagFixUnknown => 'अज्ञात';

  @override
  String get tagFixHasSinging => 'गायन है';

  @override
  String get tagFixInstrumental => 'सिर्फ़ संगीत';

  @override
  String tagFixTempoGuess(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'धीमा',
      'medium': 'मध्यम',
      'other': 'तेज़',
    });
    return 'टेम्पो $bpm BPM ($_temp0)';
  }

  @override
  String tagFixKeyGuess(String key) {
    return 'स्केल: $key';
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
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'मेजर', 'other': 'माइनर'});
    return '$note $_temp0';
  }

  @override
  String tagFixSearchHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'कोई स्टाइल लिखें, जैसे K-pop',
      'other': 'कोई भाषा लिखें, जैसे कोरियाई',
    });
    return '$_temp0';
  }

  @override
  String tagFixSearchLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'स्टाइल खोजें',
      'other': 'भाषाएँ खोजें',
    });
    return '$_temp0';
  }

  @override
  String tagFixAiGuessPercent(int percent) {
    return 'AI का अनुमान, $percent%';
  }

  @override
  String get tagFixTheAisGuess => 'AI का अनुमान';

  @override
  String get tagFixTheAppsGuess => 'ऐप का अनुमान';

  @override
  String get tagFixKeepTyping => 'और देखने के लिए टाइप करते रहें।';

  @override
  String tagFixNoMatch(String field, String typed) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '“$typed” से कुछ शुरू नहीं होता। AI सिर्फ़ स्टाइल की एक तय सूची जानता है।',
      'other': '“$typed” से कुछ शुरू नहीं होता। AI सिर्फ़ भाषाओं की एक तय सूची जानता है।',
    });
    return '$_temp0';
  }

  @override
  String get tagFixNoSingingChoice => 'इसमें गायन नहीं है';

  @override
  String get tagFixNoSingingChoiceDetail => 'इसे सिर्फ़ संगीत चिह्नित करता है और भाषा हटा देता है';

  @override
  String tagFixAlsoRemovesLanguage(String language) {
    return 'भाषा ($language) भी हट जाएगी';
  }

  @override
  String get tagFixTempoSlower => '1 BPM धीमा';

  @override
  String get tagFixTempoFaster => '1 BPM तेज़';

  @override
  String get tagFixTempoField => 'BPM में टेम्पो';

  @override
  String get tagFixBpm => 'BPM';

  @override
  String get tagFixTempoHelp => 'टेम्पो के अनुमान अक्सर असली स्पीड से आधे या दोगुने होते हैं।';

  @override
  String tagFixHalfTempo(int bpm) {
    return 'आधा: $bpm BPM';
  }

  @override
  String tagFixDoubleTempo(int bpm) {
    return 'दोगुना: $bpm BPM';
  }

  @override
  String get tagFixSaveTempo => 'टेम्पो सेव करें';

  @override
  String get tagFixSaveKey => 'स्केल सेव करें';

  @override
  String get tagFixKeyNote => 'स्केल का सुर';

  @override
  String tagFixScale(String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'मेजर', 'other': 'माइनर'});
    return '$_temp0';
  }

  @override
  String get tagFixNone => 'इनमें से कोई नहीं / टैग न करें';

  @override
  String tagFixNoneDetail(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'गाना किसी स्टाइल में नहीं दिखेगा',
      'language': 'कोई भाषा नहीं दिखेगी',
      'vocals': 'आवाज़ नहीं दिखेगी',
      'bpm': 'कोई टेम्पो नहीं दिखेगा',
      'other': 'कोई स्केल नहीं दिखेगा',
    });
    return '$_temp0';
  }

  @override
  String get tagFixStaysInApp =>
      'आपका सुधार इसी ऐप में रहता है। यह म्यूज़िक फ़ाइल में नहीं लिखा जाता।';

  @override
  String tagFixStyleSet(String style) {
    return 'स्टाइल $style सेट हुआ';
  }

  @override
  String tagFixLanguageSet(String language) {
    return 'भाषा $language सेट हुई';
  }

  @override
  String tagFixMoodSet(String mood) {
    return 'मूड $mood सेट हुआ';
  }

  @override
  String tagFixTempoSet(int bpm) {
    return 'टेम्पो $bpm BPM सेट हुआ';
  }

  @override
  String tagFixKeySet(String key) {
    return 'स्केल $key सेट हुआ';
  }

  @override
  String tagFixTagRemoved(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'स्टाइल टैग हटाया गया',
      'language': 'भाषा हटाई गई',
      'vocals': 'आवाज़ टैग हटाया गया',
      'bpm': 'टेम्पो टैग हटाया गया',
      'other': 'स्केल टैग हटाया गया',
    });
    return '$_temp0';
  }

  @override
  String get tagFixMarkedInstrumental => 'सिर्फ़ संगीत चिह्नित किया गया';

  @override
  String get tagFixMarkedInstrumentalLanguageToo =>
      'सिर्फ़ संगीत चिह्नित किया गया। भाषा भी हटा दी गई।';

  @override
  String get tagFixMarkedSinging => 'गायन वाला चिह्नित किया गया';

  @override
  String tagFixAiSaid(String value) {
    return 'AI ने कहा: $value';
  }

  @override
  String get tagFixBackToAi => 'AI के अनुमान पर वापस';

  @override
  String get tagFixLoadError => 'इस गाने के टैग लोड नहीं हो सके।';

  @override
  String get tagFixSimilarTitle => 'मिलते-जुलते गाने भी ठीक करें?';

  @override
  String tagFixSimilarLanguage(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इस जैसे $count गानों पर भी $language टैग है। उनसे $language हटा दिया जाएगा।',
      one: 'इस जैसे $count गाने पर भी $language टैग है। उससे $language हटा दिया जाएगा।',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarVoice(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'इस जैसे $count गानों पर भी $language टैग है। उन्हें सिर्फ़ संगीत चिह्नित किया जाएगा और $language हटाया जाएगा।',
      one:
          'इस जैसे $count गाने पर भी $language टैग है। उसे सिर्फ़ संगीत चिह्नित किया जाएगा और $language हटाया जाएगा।',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarStyle(int count, String style) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'इस जैसे और उसी फ़ोल्डर के $count गानों पर भी $style टैग है। उनके स्टाइल टैग हटा दिए जाएँगे।',
      one:
          'इस जैसे और उसी फ़ोल्डर के $count गाने पर भी $style टैग है। उसका स्टाइल टैग हटा दिया जाएगा।',
    );
    return '$_temp0';
  }

  @override
  String tagFixTaggedLanguage(String language, int percent) {
    return '$language टैग है, $percent% पक्का';
  }

  @override
  String tagFixTaggedStyle(String style) {
    return '$style टैग है';
  }

  @override
  String get tagFixSimilarNote =>
      'यह सिर्फ़ सुझाव है, गानों की आवाज़ के आधार पर। जो गाना सही है, उसका टिक हटाएँ।';

  @override
  String get tagFixNotNow => 'अभी नहीं';

  @override
  String tagFixFixSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने ठीक करें',
      one: '$count गाना ठीक करें',
      zero: 'कुछ ठीक न करें',
    );
    return '$_temp0';
  }

  @override
  String tagFixFixedMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count और गाने ठीक किए',
      one: '$count और गाना ठीक किया',
    );
    return '$_temp0';
  }

  @override
  String get queueAddedByYouBadge => 'आपने जोड़ा';

  @override
  String get languageEn => 'अंग्रेज़ी';

  @override
  String get languageZh => 'चीनी';

  @override
  String get languageDe => 'जर्मन';

  @override
  String get languageEs => 'स्पेनिश';

  @override
  String get languageRu => 'रूसी';

  @override
  String get languageKo => 'कोरियाई';

  @override
  String get languageFr => 'फ़्रेंच';

  @override
  String get languageJa => 'जापानी';

  @override
  String get languagePt => 'पुर्तगाली';

  @override
  String get languageTr => 'तुर्की';

  @override
  String get languagePl => 'पोलिश';

  @override
  String get languageCa => 'कातालान';

  @override
  String get languageNl => 'डच';

  @override
  String get languageAr => 'अरबी';

  @override
  String get languageSv => 'स्वीडिश';

  @override
  String get languageIt => 'इतालवी';

  @override
  String get languageId => 'इंडोनेशियाई';

  @override
  String get languageHi => 'हिन्दी';

  @override
  String get languageFi => 'फ़िनिश';

  @override
  String get languageVi => 'वियतनामी';

  @override
  String get languageHe => 'हिब्रू';

  @override
  String get languageUk => 'यूक्रेनियन';

  @override
  String get languageEl => 'ग्रीक';

  @override
  String get languageMs => 'मलय';

  @override
  String get languageCs => 'चेक';

  @override
  String get languageRo => 'रोमानियन';

  @override
  String get languageDa => 'डेनिश';

  @override
  String get languageHu => 'हंगेरियन';

  @override
  String get languageTa => 'तमिल';

  @override
  String get languageNo => 'नॉर्वेजियन';

  @override
  String get languageTh => 'थाई';

  @override
  String get languageUr => 'उर्दू';

  @override
  String get languageHr => 'क्रोएशियन';

  @override
  String get languageBg => 'बल्गेरियन';

  @override
  String get languageLt => 'लिथुआनियन';

  @override
  String get languageLa => 'लैटिन';

  @override
  String get languageMi => 'माओरी';

  @override
  String get languageMl => 'मलयालम';

  @override
  String get languageCy => 'वेल्श';

  @override
  String get languageSk => 'स्लोवाक';

  @override
  String get languageTe => 'तेलुगु';

  @override
  String get languageFa => 'फ़ारसी';

  @override
  String get languageLv => 'लातवियन';

  @override
  String get languageBn => 'बंगाली';

  @override
  String get languageSr => 'सर्बियन';

  @override
  String get languageAz => 'अज़रबैजानी';

  @override
  String get languageSl => 'स्लोवेनियन';

  @override
  String get languageKn => 'कन्नड़';

  @override
  String get languageEt => 'एस्टोनियन';

  @override
  String get languageMk => 'मैसेडोनियन';

  @override
  String get languageBr => 'ब्रेटन';

  @override
  String get languageEu => 'बास्क';

  @override
  String get languageIs => 'आइसलैंडिक';

  @override
  String get languageHy => 'अर्मेनियाई';

  @override
  String get languageNe => 'नेपाली';

  @override
  String get languageMn => 'मंगोलियन';

  @override
  String get languageBs => 'बोस्नियन';

  @override
  String get languageKk => 'कज़ाख़';

  @override
  String get languageSq => 'अल्बानियन';

  @override
  String get languageSw => 'स्वाहिली';

  @override
  String get languageGl => 'गैलिशियन';

  @override
  String get languageMr => 'मराठी';

  @override
  String get languagePa => 'पंजाबी';

  @override
  String get languageSi => 'सिंहला';

  @override
  String get languageKm => 'खमेर';

  @override
  String get languageSn => 'शोना';

  @override
  String get languageYo => 'योरूबा';

  @override
  String get languageSo => 'सोमाली';

  @override
  String get languageAf => 'अफ़्रीकान्स';

  @override
  String get languageOc => 'ओक्सितान';

  @override
  String get languageKa => 'जॉर्जियन';

  @override
  String get languageBe => 'बेलारूसी';

  @override
  String get languageTg => 'ताजिक';

  @override
  String get languageSd => 'सिंधी';

  @override
  String get languageGu => 'गुजराती';

  @override
  String get languageAm => 'अम्हारिक';

  @override
  String get languageYi => 'यिडिश';

  @override
  String get languageLo => 'लाओ';

  @override
  String get languageUz => 'उज़्बेक';

  @override
  String get languageFo => 'फ़ैरोईज़';

  @override
  String get languageHt => 'हैतियन क्रियोल';

  @override
  String get languagePs => 'पश्तो';

  @override
  String get languageTk => 'तुर्कमेन';

  @override
  String get languageNn => 'निनोर्स्क';

  @override
  String get languageMt => 'माल्टीज़';

  @override
  String get languageSa => 'संस्कृत';

  @override
  String get languageLb => 'लक्ज़मबर्गिश';

  @override
  String get languageMy => 'बर्मी';

  @override
  String get languageBo => 'तिब्बती';

  @override
  String get languageTl => 'तागालोग';

  @override
  String get languageMg => 'मालागासी';

  @override
  String get languageAs => 'असमिया';

  @override
  String get languageTt => 'तातार';

  @override
  String get languageHaw => 'हवाईयन';

  @override
  String get languageLn => 'लिंगाला';

  @override
  String get languageHa => 'हौसा';

  @override
  String get languageBa => 'बश्किर';

  @override
  String get languageJw => 'जावानीज़';

  @override
  String get languageSu => 'सुंडानीज़';

  @override
  String get languageYue => 'कैंटोनीज़';

  @override
  String languageCodeFallback(String code) {
    return 'भाषा कोड $code';
  }

  @override
  String instrumentTagName(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'पियानो',
      'synth': 'सिंथ',
      'drums': 'ड्रम',
      'guitar': 'गिटार',
      'other': 'वायलिन',
    });
    return '$_temp0';
  }

  @override
  String instrumentTagNameLower(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'पियानो',
      'synth': 'सिंथ',
      'drums': 'ड्रम',
      'guitar': 'गिटार',
      'other': 'वायलिन',
    });
    return '$_temp0';
  }

  @override
  String instrumentNoTag(String instrument) {
    return '$instrument नहीं';
  }

  @override
  String tagKindName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'स्टाइल',
      'language': 'भाषा',
      'mood': 'मूड',
      'other': 'वाद्य',
    });
    return '$_temp0';
  }

  @override
  String get appSongInfoWrong => 'गलत है?';

  @override
  String get appSongInfoChange => 'बदलें';

  @override
  String get shuffleTitle => 'शफ़ल';

  @override
  String get shuffleScopeWholeLibrary => 'पूरी लाइब्रेरी';

  @override
  String get shuffleKindOff => 'बंद';

  @override
  String get shuffleKindOffDetail => 'गाने सूची के क्रम में चलते हैं';

  @override
  String get shuffleKindRandom => 'शफ़ल';

  @override
  String get shuffleKindRandomDetail => 'बेतरतीब क्रम';

  @override
  String get shuffleKindSimilarity => 'मिलते-जुलते क्रम में शफ़ल';

  @override
  String get shuffleKindSimilarityDetail =>
      'हर अगला गाना पिछले वाले जैसा सुनाई देता है। मिलान “इसके जैसे और” वाला ही है।';

  @override
  String shuffleButtonTooltip(String kind) {
    return 'शफ़ल: $kind';
  }

  @override
  String get onboardingWelcomeBody =>
      'आपके अपने गानों के लिए मुफ़्त प्लेयर। यह ऑफ़लाइन चलता है और आपका म्यूज़िक समझता है।';

  @override
  String get onboardingAccessBody =>
      'Android “संगीत और ऑडियो” की अनुमति माँगेगा, ताकि ऐप इस फ़ोन के गाने खोजकर चला सके।';

  @override
  String get onboardingAccessFactOnlyAudio => 'सिर्फ़ संगीत और ऑडियो फ़ाइलें';

  @override
  String get onboardingAccessFactOnlyAudioHint => 'आपकी फ़ोटो, वीडियो या दूसरी फ़ाइलें नहीं।';

  @override
  String get onboardingAccessFactFilesKept => 'आपकी फ़ाइलें जैसी हैं वैसी रहती हैं';

  @override
  String get onboardingAccessFactFilesKeptHint => 'ऐप कोई फ़ाइल तभी बदलता या हटाता है जब आप कहें।';

  @override
  String get onboardingAccessFactNothingSent => 'कुछ भी कहीं नहीं भेजा जाता';

  @override
  String get onboardingAccessFactNothingSentHint => 'आपका म्यूज़िक इसी फ़ोन पर रहता है।';

  @override
  String get onboardingDeniedBody =>
      'इसके बिना ऐप कोई गाना नहीं खोज सकता। “फिर से कोशिश करें” पर टैप करें और “अनुमति दें” चुनें।';

  @override
  String get onboardingDeniedNote =>
      'Android ज़्यादा से ज़्यादा दो बार पूछता है। उसके बाद म्यूज़िक की अनुमति सिर्फ़ फ़ोन की सेटिंग में चालू हो सकती है।';

  @override
  String get onboardingBlockedTitle => 'सेटिंग में म्यूज़िक की अनुमति चालू करें';

  @override
  String get onboardingBlockedBody =>
      'Android अब दोबारा नहीं पूछेगा। आप फिर भी इसे फ़ोन की सेटिंग में इस ऐप के लिए चालू कर सकते हैं।';

  @override
  String onboardingBlockedStepOpen(String button) {
    return '$button पर टैप करें।';
  }

  @override
  String onboardingBlockedStepPermissions(String permissions, String musicAndAudio) {
    return '$permissions पर टैप करें, फिर $musicAndAudio पर।';
  }

  @override
  String onboardingBlockedStepAllow(String allow) {
    return '$allow चुनें, फिर वापस आएँ। ऐप खुद आगे बढ़ जाएगा।';
  }

  @override
  String get onboardingAndroidPermissions => 'अनुमतियां';

  @override
  String get onboardingAndroidMusicAndAudio => 'संगीत और ऑडियो';

  @override
  String get onboardingAndroidAllow => 'अनुमति दें';

  @override
  String get onboardingFoldersBody =>
      'जो फ़ोल्डर लाइब्रेरी में नहीं चाहिए, जैसे ऑडियोबुक या रिंगटोन, उनका टिक हटाएँ। इससे वे आपके गानों और मिक्स से बाहर रहते हैं।';

  @override
  String onboardingFoldersSummary(String songs, String folders) {
    return '$folders में $songs';
  }

  @override
  String onboardingFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ोल्डर',
      one: '$count फ़ोल्डर',
    );
    return '$_temp0';
  }

  @override
  String onboardingFoldersSummarySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ोल्डर छोड़े गए। उनके गाने ऐप से बाहर रहेंगे, पर हटाए नहीं जाएँगे।',
      one: '$count फ़ोल्डर छोड़ा गया। उसके गाने ऐप से बाहर रहेंगे, पर हटाए नहीं जाएँगे।',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersSummaryAllTicked => 'सभी पर टिक है';

  @override
  String onboardingFoldersLookLikeNotMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ोल्डर ऑडियोबुक या रिंगटोन जैसे लगे, इसलिए शुरू में उन पर टिक नहीं है।',
      one: '$count फ़ोल्डर ऑडियोबुक या रिंगटोन जैसा लगा, इसलिए शुरू में उस पर टिक नहीं है।',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersNoneLookLikeNotMusic =>
      'आपका कोई फ़ोल्डर ऑडियोबुक या रिंगटोन जैसा नहीं लगता।';

  @override
  String onboardingFolderLooksLike(String kind) {
    return '$kind जैसा लगता है';
  }

  @override
  String onboardingFolderRowHint(String songs, String looksLike) {
    return '$songs · $looksLike';
  }

  @override
  String get onboardingAnalysisBody =>
      'ऐप हर गाने को एक बार सुनकर उसका स्टाइल, मूड और टेम्पो टैग करता है। इसी से “इसके जैसे और” और होम के मिक्स बनते हैं।';

  @override
  String get onboardingAnalysisFactOnPhone => 'इसी फ़ोन पर';

  @override
  String get onboardingAnalysisFactOnPhoneHint =>
      'कुछ भी फ़ोन से बाहर नहीं जाता, और यह ऑफ़लाइन काम करता है।';

  @override
  String get onboardingAnalysisFactBackground => 'बैकग्राउंड में';

  @override
  String get onboardingAnalysisFactBackgroundHint => 'ऐप इस्तेमाल करते रहें।';

  @override
  String get onboardingAnalysisFactCharging => 'चार्जिंग के समय सबसे तेज़';

  @override
  String shuffleSheetStartList(String list) {
    return '$list को नए क्रम में शुरू करें।';
  }

  @override
  String get shuffleSheetStartLibrary => 'पूरी लाइब्रेरी शफ़ल करें।';

  @override
  String shuffleSheetPlayingFrom(String list) {
    return '$list से चल रहा है। आगे क्या चलेगा, वह बदलता है।';
  }

  @override
  String shuffleSimilarityPartial(int analysed, int total) {
    return 'अब तक $total में से $analysed गानों का विश्लेषण हुआ है। बाकी उनके बाद बेतरतीब क्रम में चलेंगे।';
  }

  @override
  String get shuffleSimilarityAiOff => 'AI फ़ीचर चाहिए। वे सेटिंग में बंद हैं।';

  @override
  String get shuffleSimilarityNoSongsAnalysed =>
      'गानों का विश्लेषण चाहिए। अभी किसी गाने का विश्लेषण नहीं हुआ है। इसे सेटिंग में शुरू करें।';

  @override
  String get shuffleSimilarityAnalysing =>
      'गानों का विश्लेषण चाहिए। विश्लेषण शुरू हो गया है; गानों का पहला बैच तैयार होने पर यह काम करेगा।';

  @override
  String get shuffleSimilarityNoneInList => 'इन गानों में से किसी का विश्लेषण अभी नहीं हुआ है।';

  @override
  String shuffleCoversList(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$list के $count गाने शफ़ल होते हैं',
      one: '$list का $count गाना शफ़ल होता है',
    );
    return '$_temp0';
  }

  @override
  String shuffleCoversLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count गाने शफ़ल होते हैं',
      one: '$count गाना शफ़ल होता है',
    );
    return '$_temp0';
  }

  @override
  String get shuffleDone => 'हो गया';

  @override
  String get shuffleOn => 'शफ़ल चालू';

  @override
  String get shuffleSimilarityOn => 'मिलते-जुलते क्रम में शफ़ल चालू';

  @override
  String get shuffleOffSnack => 'शफ़ल बंद · सूची के क्रम पर वापस';

  @override
  String get shuffleOptions => 'विकल्प';

  @override
  String shuffleSnackFromPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return 'प्लेलिस्ट “$name” के $_temp0';
  }

  @override
  String shuffleSnackFromSmartPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return 'स्मार्ट प्लेलिस्ट “$name” के $_temp0';
  }

  @override
  String shuffleSnackFromMix(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return 'मिक्स “$name” के $_temp0';
  }

  @override
  String shuffleSnackFromAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return 'एल्बम “$name” के $_temp0';
  }

  @override
  String shuffleSnackByArtist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return '$name के $_temp0';
  }

  @override
  String shuffleSnackFromFolder(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return 'फ़ोल्डर “$name” के $_temp0';
  }

  @override
  String shuffleSnackFromStyle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return 'स्टाइल “$name” के $_temp0';
  }

  @override
  String shuffleSnackFromLanguage(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return '$name में गाए $_temp0';
  }

  @override
  String shuffleSnackFromFavourites(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return 'पसंदीदा के $_temp0';
  }

  @override
  String shuffleSnackFromSearch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return 'आपके खोज नतीजों के $_temp0';
  }

  @override
  String shuffleSnackFromRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return '“हाल में चलाए गए” के $_temp0';
  }

  @override
  String shuffleSnackFromMostPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return '“सबसे ज़्यादा चले” के $_temp0';
  }

  @override
  String shuffleSnackFromOther(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return '“$name” के $_temp0';
  }

  @override
  String shuffleSnackFromMood(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return '“$name” टैग वाले $_temp0';
  }

  @override
  String shuffleSnackFromInstrument(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return '$name वाले $_temp0';
  }

  @override
  String shuffleSnackFromProgression(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return 'कॉर्ड प्रोग्रेशन “$name” वाले $_temp0';
  }

  @override
  String shuffleSnackFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return 'आपकी लाइब्रेरी के $_temp0';
  }

  @override
  String shuffleSnackWholeLibrary(int count) {
    return 'आपकी लाइब्रेरी के सभी $count गाने';
  }

  @override
  String shuffleSnackRandom(String what) {
    return '$what शफ़ल हो रहे हैं';
  }

  @override
  String shuffleSnackSimilarity(String what) {
    return 'मिलते-जुलते क्रम में शफ़ल · $what';
  }

  @override
  String shuffleSnackTapAgain(String message) {
    return '$message · मिलते-जुलते क्रम में शफ़ल के लिए फिर टैप करें';
  }

  @override
  String get shuffleSnackSimilarityExplained =>
      'मिलते-जुलते क्रम में शफ़ल · हर अगला गाना पिछले वाले जैसा सुनाई देता है।';

  @override
  String shuffleSnackSimilarityExplainedPartial(int analysed, int total) {
    return 'मिलते-जुलते क्रम में शफ़ल · हर अगला गाना पिछले वाले जैसा सुनाई देता है। $total में से $analysed का विश्लेषण हुआ है; बाकी उनके बाद चलेंगे।';
  }

  @override
  String get shuffleTapHintTurnOn => 'शफ़ल चालू करें';

  @override
  String get shuffleTapHintNext => 'शफ़ल बदलें';

  @override
  String get shuffleTapHintTurnOff => 'शफ़ल बंद करें';

  @override
  String get shuffleMoreWays => 'शफ़ल के और तरीके';

  @override
  String get shuffleRowOff => 'शफ़ल बंद है';

  @override
  String get shuffleRowOn => 'शफ़ल चालू है';

  @override
  String get shuffleRowSimilarityOn => 'मिलते-जुलते क्रम में शफ़ल चालू है';

  @override
  String get shuffleRowSimilarityDetail => 'हर अगला गाना पिछले वाले जैसा सुनाई देता है';

  @override
  String shuffleUpNextShuffled(String songs) {
    return '$songs · शफ़ल किए हुए';
  }

  @override
  String shuffleUpNextShuffledBySimilarity(String songs) {
    return '$songs · मिलते-जुलते क्रम में शफ़ल किए हुए';
  }

  @override
  String get shuffleWholeLibrary => 'पूरी लाइब्रेरी शफ़ल करें';

  @override
  String shuffleEmptyQueueHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '“पूरी लाइब्रेरी शफ़ल करें” सभी $count गाने बेतरतीब क्रम में चलाता है।',
      one: '“पूरी लाइब्रेरी शफ़ल करें” $count गाना बेतरतीब क्रम में चलाता है।',
    );
    return '$_temp0';
  }

  @override
  String get shuffleEmptyQueueMoreLikeThisHint =>
      '“इसके जैसे और” इस गाने जैसे सुनाई देने वाले गाने जोड़ता है।';

  @override
  String get shuffleAiOffFallback =>
      'AI फ़ीचर बंद हैं, इसलिए मिलते-जुलते क्रम में शफ़ल अब साधारण शफ़ल है';

  @override
  String tagFamilyFixTitle(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {'mood': 'गलत मूड?', 'other': 'गलत वाद्य?'});
    return '$_temp0';
  }

  @override
  String get tagFamilyShown => 'दिख रहा है';

  @override
  String get tagFamilyNotShown => 'नहीं दिख रहा';

  @override
  String tagFamilyMoodRule(int percent) {
    return 'कोई मूड तब दिखता है जब AI कम से कम $percent% पक्का हो। पहले चार में से सबसे मज़बूत वाला हमेशा दिखता है। जो गाना उदास और सुकून भरा दोनों हो, उसमें सिर्फ़ उदास दिखता है।';
  }

  @override
  String get tagFamilyTurnOnMoods => 'हर सही मूड चालू करें';

  @override
  String get tagFixSaveMood => 'मूड सेव करें';

  @override
  String tagFamilyInstrumentRule(int rank, int percent) {
    return 'कोई वाद्य तब दिखता है जब वह AI को सबसे ज़्यादा सुनाई देने वाले $rank वाद्यों में हो, $percent% या ज़्यादा पर।';
  }

  @override
  String tagFamilyRemovesTag(String tag) {
    return 'इस गाने से $tag हटाता है';
  }

  @override
  String get tagFamilyAddMissing => 'कोई छूटा हुआ जोड़ें';

  @override
  String tagFamilyAiSure(int percent) {
    return 'AI: $percent% पक्का';
  }

  @override
  String tagFamilyNoneDetail(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'कोई मूड नहीं दिखेगा',
      'other': 'कोई वाद्य नहीं दिखेगा',
    });
    return '$_temp0';
  }

  @override
  String tagFamilyRemoved(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'मूड टैग हटाए गए',
      'other': 'वाद्य टैग हटाए गए',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyNone => 'कोई नहीं';

  @override
  String get songInfoInstrumentsLabel => 'वाद्य';

  @override
  String songInfoTagChipLabel(String tag) {
    return '$tag। गलत है? इसे बदलें';
  }

  @override
  String get songInfoAddInstrument => 'वाद्य जोड़ें';

  @override
  String get stylesMoodsAndInstruments => 'मूड और वाद्य';

  @override
  String get songInfoMoodSeparator => ' · ';

  @override
  String get songInfoInstrumentsWrongLabel => 'वाद्य गलत हैं? इसे बदलें';

  @override
  String get songInfoNotTagged => 'टैग नहीं किया';

  @override
  String get songInfoNoStyle => 'कोई स्टाइल नहीं';

  @override
  String get songInfoNoLanguage => 'कोई भाषा नहीं';

  @override
  String get songInfoLanguageNotShown => 'नहीं दिख रही';

  @override
  String songInfoLanguageHiddenHint(String language) {
    return 'आपने $language को छिपाया है। लाइब्रेरी › स्टाइल में इसे फिर दिखाएँ।';
  }

  @override
  String get songInfoLanguageRemovedHint => 'आपके सिर्फ़ संगीत चिह्नित करने पर हटाई गई';

  @override
  String songInfoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String songInfoRowWrongLabel(String label) {
    return '$label गलत है? इसे बदलें';
  }

  @override
  String get songInfoLoudnessLabel => 'लाउडनेस';

  @override
  String songInfoLoudnessValue(String loudness) {
    return '$loudness LUFS';
  }

  @override
  String get songInfoLoudnessNotMeasured => 'अभी मापा नहीं गया';

  @override
  String get songInfoLoudnessCantMeasure => 'मापा नहीं जा सकता';

  @override
  String get songInfoLoudnessFromTag => 'फ़ाइल के ReplayGain टैग से';

  @override
  String songInfoLoudnessDbLouder(String db) {
    return '$db dB तेज़';
  }

  @override
  String songInfoLoudnessDbQuieter(String db) {
    return '$db dB धीमा';
  }

  @override
  String songInfoLoudnessTarget(String target, String name) {
    return 'आपके $target LUFS ($name) के लक्ष्य';
  }

  @override
  String songInfoLoudnessTargetUnnamed(String target) {
    return 'आपके $target LUFS के लक्ष्य';
  }

  @override
  String songInfoLoudnessReaches(String change, String output, String target) {
    return 'आवाज़ बराबर रखना इसे $output पर $change करता है, ताकि $target तक पहुँचे।';
  }

  @override
  String songInfoLoudnessMostAdded(String change, String output, String missing, String target) {
    return 'आवाज़ बराबर रखना इसे $output पर $change करता है, Suzu इतना ही बढ़ाता है। यह $target से $missing रहता है।';
  }

  @override
  String songInfoLoudnessMostTaken(String change, String output, String missing, String target) {
    return 'आवाज़ बराबर रखना इसे $output पर $change करता है, Suzu इतना ही घटाता है। यह $target से $missing रहता है।';
  }

  @override
  String songInfoLoudnessOnTarget(String target) {
    return 'पहले से $target पर है, इसलिए आवाज़ बराबर रखना इसे वैसा ही छोड़ता है।';
  }

  @override
  String songInfoLoudnessOff(String output) {
    return '$output के लिए आवाज़ बराबर रखना बंद है, इसलिए यह गाना नहीं बदलता।';
  }

  @override
  String get songInfoLoudnessNextStart => 'यह अगली बार गाना चलाने से लागू होगा।';

  @override
  String songInfoLoudnessUnknownUnchanged(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'हो सकता है गाना खामोश, बहुत छोटा या खराब हो, इसलिए',
      'other': 'Suzu विश्लेषण के समय इसे मापता है। तब तक',
    });
    return '$_temp0 आवाज़ बराबर रखना इसे वैसा ही छोड़ता है।';
  }

  @override
  String songInfoLoudnessUnknownChanged(String why, String change, String loudness) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'हो सकता है गाना खामोश, बहुत छोटा या खराब हो, इसलिए',
      'other': 'Suzu विश्लेषण के समय इसे मापता है। तब तक',
    });
    return '$_temp0 आवाज़ बराबर रखना इसे $change करता है, जैसे यह $loudness LUFS हो।';
  }

  @override
  String songInfoLoudnessUnknownOff(String why, String output) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'हो सकता है गाना खामोश, बहुत छोटा या खराब हो।',
      'other': 'Suzu विश्लेषण के समय इसे मापता है।',
    });
    return '$_temp0 $output के लिए आवाज़ बराबर रखना बंद है, इसलिए यह गाना नहीं बदलता।';
  }

  @override
  String get songInfoLoudnessSoftening =>
      '“तेज़ हिस्से नरम करें” इसके तेज़ हिस्सों को भी धीमा करता है।';

  @override
  String get songInfoLoudnessUnit =>
      'LUFS वह इकाई है जो बताती है कि गाना औसतन कितना तेज़ सुनाई देता है।';

  @override
  String get songInfoLoudnessScaleQuieter => 'धीमा';

  @override
  String get songInfoLoudnessScaleLouder => 'तेज़';

  @override
  String get songInfoLoudnessKeyFile => 'फ़ाइल';

  @override
  String get songInfoLoudnessKeyAfter => 'बराबर करने के बाद';

  @override
  String get songInfoLoudnessKeyTarget => 'आपका लक्ष्य';

  @override
  String get songInfoLoudnessSettings => 'आवाज़ बराबर रखने की सेटिंग';

  @override
  String tagFixFamilyTagRemoved(String tag) {
    return '$tag हटाया गया';
  }

  @override
  String tagFixFamilyTagAdded(String tag) {
    return '$tag जोड़ा गया';
  }

  @override
  String tagFixAiGuessAlsoRemovesLanguage(String language) {
    return 'AI का अनुमान। भाषा ($language) भी हट जाती है';
  }

  @override
  String stylesTagChipLabel(String label, String kind, String songs) {
    return '$label, $kind, $songs';
  }

  @override
  String get libraryFilterInstruments => 'वाद्य';

  @override
  String analysisRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $done गानों का विश्लेषण हुआ',
      one: '$total में से $done गाने का विश्लेषण हुआ',
    );
    return '$_temp0';
  }

  @override
  String analysisStarting(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total गानों का विश्लेषण शुरू हो रहा है',
      one: '$total गाने का विश्लेषण शुरू हो रहा है',
    );
    return '$_temp0';
  }

  @override
  String get analysisTimeLeftNotKnown => 'बचा समय निकाला जा रहा है';

  @override
  String get analysisTimeLeftUnderAMinute => 'एक मिनट से कम बचा';

  @override
  String analysisTimeLeftMinutes(int minutes) {
    return 'लगभग $minutes मिनट बचे';
  }

  @override
  String analysisTimeLeftHours(int hours) {
    return 'लगभग $hours घं बचे';
  }

  @override
  String analysisTimeLeftHoursMinutes(int hours, int minutes) {
    return 'लगभग $hours घं $minutes मिनट बचे';
  }

  @override
  String get analysisWaitingForCharging => 'रुका है · चार्जिंग का इंतज़ार';

  @override
  String analysisSongsDone(int done, int total) {
    return '$total में से $done गाने पूरे';
  }

  @override
  String analysisSongsAnalysed(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $done गानों का विश्लेषण हुआ',
      one: '$total में से $done गाने का विश्लेषण हुआ',
    );
    return '$_temp0';
  }

  @override
  String get analysisStartNow => 'अभी शुरू करें';

  @override
  String get analysisStartedNowSnack => 'चार्जिंग का इंतज़ार किए बिना अभी विश्लेषण हो रहा है';

  @override
  String settingsAiAllAnalysed(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'सभी $total गानों का विश्लेषण हुआ',
      one: '$total गाने का विश्लेषण हुआ',
    );
    return '$_temp0';
  }

  @override
  String settingsAiNotRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$total में से $done गानों का विश्लेषण हुआ · अभी नहीं चल रहा',
      zero: 'शुरू नहीं हुआ',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStart => 'गानों का विश्लेषण शुरू करें';

  @override
  String settingsAnalysisStartSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों का विश्लेषण अभी नहीं हुआ। आपने सेटअप में “अभी नहीं” चुना था।',
      one: '$count गाने का विश्लेषण अभी नहीं हुआ। आपने सेटअप में “अभी नहीं” चुना था।',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStartButton => 'शुरू करें';

  @override
  String get settingsAnalysisStartsWhenCharging => 'फ़ोन चार्ज होने पर गानों का विश्लेषण शुरू होगा';

  @override
  String get settingsAnalysisStarted => 'गानों का विश्लेषण शुरू हुआ';

  @override
  String get settingsAnalysisChargingOnly => 'सिर्फ़ चार्जिंग के समय विश्लेषण करें';

  @override
  String get settingsAnalysisPause => 'गानों का विश्लेषण रोकें';

  @override
  String get settingsAnalysisPauseButton => 'रोकें';

  @override
  String get settingsAnalysisPaused => 'गानों का विश्लेषण रुका हुआ है';

  @override
  String settingsAnalysisNotAnalysedYet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों का विश्लेषण अभी नहीं हुआ।',
      one: '$count गाने का विश्लेषण अभी नहीं हुआ।',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisResume => 'फिर शुरू करें';

  @override
  String onboardingDoneAnalysingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सब तैयार। बैकग्राउंड में $count गानों का विश्लेषण हो रहा है।',
      one: 'सब तैयार। बैकग्राउंड में $count गाने का विश्लेषण हो रहा है।',
    );
    return '$_temp0';
  }

  @override
  String get onboardingDoneAnalysing =>
      'सब तैयार। बैकग्राउंड में आपके गानों का विश्लेषण हो रहा है।';

  @override
  String get onboardingDoneWhenCharging => 'सब तैयार। फ़ोन चार्ज होने पर विश्लेषण शुरू होगा।';

  @override
  String get onboardingDoneNotNow => 'सब तैयार। गानों का विश्लेषण कभी भी सेटिंग में शुरू करें।';

  @override
  String get speedPitchTitle => 'स्पीड और पिच';

  @override
  String get speedPitchSubtitle => 'इस गाने और इसके बाद वालों के लिए, जब तक आप रीसेट न करें।';

  @override
  String speedPitchSetBySound(String what, String sound) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': '“$sound” यह स्पीड सेट करता है। यहाँ बदलने से आपके इफ़ेक्ट बदलते हैं।',
      'pitch': '“$sound” यह पिच सेट करता है। यहाँ बदलने से आपके इफ़ेक्ट बदलते हैं।',
      'other': '“$sound” यह स्पीड और पिच सेट करता है। यहाँ बदलने से आपके इफ़ेक्ट बदलते हैं।',
    });
    return '$_temp0';
  }

  @override
  String speedPitchSetByEffects(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': 'आपके इफ़ेक्ट यह स्पीड सेट करते हैं। यहाँ बदलने से वे बदलते हैं।',
      'pitch': 'आपके इफ़ेक्ट यह पिच सेट करते हैं। यहाँ बदलने से वे बदलते हैं।',
      'other': 'आपके इफ़ेक्ट यह स्पीड और पिच सेट करते हैं। यहाँ बदलने से वे बदलते हैं।',
    });
    return '$_temp0';
  }

  @override
  String get speedPitchSpeed => 'स्पीड';

  @override
  String get speedPitchPitch => 'पिच';

  @override
  String get speedPitchReset => 'रीसेट करें';

  @override
  String get speedPitchResetSpeed => 'स्पीड रीसेट करें';

  @override
  String get speedPitchResetPitch => 'पिच रीसेट करें';

  @override
  String get speedPitchFollowsSpeed => 'पिच स्पीड के साथ बदले';

  @override
  String get speedPitchFollowsSpeedHint =>
      'रिकॉर्ड की तरह: धीमा करने पर आवाज़ भारी, तेज़ करने पर पतली।';

  @override
  String get speedPitchFooter => 'पिच, स्पीड बदले बिना स्केल को ऊपर या नीचे करती है।';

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
    return 'स्पीड और पिच बदली हुई: $value। स्पीड और पिच खोलें';
  }

  @override
  String get settingsGroupPlayback => 'प्लेबैक';

  @override
  String get settingsBatteryHelper => 'बैकग्राउंड में म्यूज़िक रुक जाता है?';

  @override
  String get settingsBatteryHelperSubtitle => 'बैटरी सहायक: Samsung, Xiaomi, Pixel के लिए चरण';

  @override
  String get playbackRowTitle => 'प्लेबैक';

  @override
  String get playbackRowSubtitle => 'गैपलेस, फ़ेड, शुरुआती पेज';

  @override
  String get playbackPageTitle => 'प्लेबैक';

  @override
  String get playbackGroupBetweenSongs => 'गानों के बीच';

  @override
  String get playbackGapless => 'गैपलेस प्लेबैक';

  @override
  String get playbackGaplessSubtitle =>
      'लगातार बहने वाले एल्बम के ट्रैक के बीच कोई खामोशी नहीं, जैसे लाइव रिकॉर्ड';

  @override
  String get playbackSongFade => 'गानों के बीच फ़ेड';

  @override
  String get playbackSongFadeOff => 'बंद';

  @override
  String get playbackSongFadeShort => 'छोटा';

  @override
  String get playbackSongFadeLong => 'लंबा';

  @override
  String get playbackSongFadeOffSubtitle => 'गाने एक के बाद एक चलते हैं।';

  @override
  String get playbackSongFadeShortSubtitle =>
      'हर गाने का अंत धीरे-धीरे घटता है और अगला धीरे-धीरे उभरता है, 2 सेकंड में।';

  @override
  String get playbackSongFadeLongSubtitle =>
      'हर गाने का अंत धीरे-धीरे घटता है और अगला धीरे-धीरे उभरता है, 6 सेकंड में।';

  @override
  String get playbackFadeOnPause => 'रोकने और चलाने पर फ़ेड';

  @override
  String get playbackFadeOnPauseSubtitle => 'अचानक रुकने के बजाय आवाज़ धीरे-धीरे घटती-बढ़ती है';

  @override
  String get playbackGroupStartStop => 'शुरू करना और रोकना';

  @override
  String get playbackStartPage => 'ऐप खुलने पर दिखाएँ';

  @override
  String get playbackStartHome => 'होम';

  @override
  String get playbackStartLibrary => 'लाइब्रेरी';

  @override
  String get playbackStartLast => 'पिछला पेज';

  @override
  String playbackStartSnack(String page) {
    return 'अगली बार ऐप $page पर खुलेगा';
  }

  @override
  String get playbackStartLastSnack => 'अगली बार ऐप उसी पेज पर खुलेगा जहाँ आपने छोड़ा था';

  @override
  String get playbackResumeAfterCall => 'कॉल के बाद फिर चलाएँ';

  @override
  String get playbackResumeAfterCallSubtitle =>
      'कॉल पर म्यूज़िक रुकता है और कॉल खत्म होने पर फिर चलता है';

  @override
  String get playbackHeadphones => 'हेडफ़ोन लगाने पर चलाएँ';

  @override
  String get playbackHeadphonesSubtitle => 'तार वाले और USB हेडफ़ोन';

  @override
  String get playbackGroupAdvanced => 'एडवांस्ड';

  @override
  String get playbackSkipSilence => 'खामोशी छोड़ें';

  @override
  String get playbackSkipSilenceSubtitle => 'गानों की शुरुआत और अंत के लंबे शांत हिस्से छोड़ता है';

  @override
  String get batteryHelperTitle => 'बैटरी सहायक';

  @override
  String get batteryHelperIntro =>
      'कुछ फ़ोन बैटरी बचाने के लिए बैकग्राउंड के ऐप बंद कर देते हैं, इसलिए स्क्रीन बंद होने पर म्यूज़िक रुक जाता है। इन चरणों से ऐप चलता रहता है।';

  @override
  String get batteryUseOptimisedTitle => 'बैटरी इस्तेमाल: ऑप्टिमाइज़ किया हुआ';

  @override
  String get batteryUseOptimisedBody => 'Android कुछ देर बाद म्यूज़िक रोक सकता है।';

  @override
  String get batteryUseUnrestrictedTitle => 'बैटरी इस्तेमाल: पाबंदी नहीं';

  @override
  String get batteryUseUnrestrictedBody => 'Android म्यूज़िक नहीं रोकेगा।';

  @override
  String get batteryUseRestrictedTitle => 'बैटरी इस्तेमाल: पाबंदी है';

  @override
  String get batteryUseRestrictedBody =>
      'ऐप बैकग्राउंड में होने पर Android म्यूज़िक रोक देता है। “पाबंदी नहीं” चुनें।';

  @override
  String get batteryUseUnknownTitle => 'ऐप इस फ़ोन पर बैटरी इस्तेमाल जाँच नहीं सका';

  @override
  String get batteryUseUnknownBody =>
      'अगर स्क्रीन बंद होने पर म्यूज़िक रुकता है, तो नीचे के चरण अपनाएँ।';

  @override
  String get batteryOpenSettings => 'बैटरी सेटिंग खोलें';

  @override
  String get batteryOpenSettingsFailed =>
      'बैटरी सेटिंग नहीं खुल सकी। सेटिंग ऐप खोलें, फिर ऐप्लिकेशन।';

  @override
  String get batteryStepsHeader => 'आपके फ़ोन के लिए चरण';

  @override
  String get batteryPhoneBrand => 'फ़ोन का ब्रांड';

  @override
  String get batteryBrandSamsung => 'Samsung';

  @override
  String get batteryBrandXiaomi => 'Xiaomi';

  @override
  String get batteryBrandPixel => 'Pixel';

  @override
  String get batteryBrandOther => 'अन्य';

  @override
  String batteryStepsSamsung(String app) {
    return 'सेटिंग › ऐप्लिकेशन › $app › बैटरी खोलें।\n“पाबंदी नहीं” चुनें।\nसेटिंग › बैटरी › बैकग्राउंड में इस्तेमाल की सीमा खोलें।\nजाँचें कि $app “स्लीपिंग ऐप्लिकेशन” या “डीप स्लीपिंग ऐप्लिकेशन” में न हो। आप इसे “कभी न सोने वाले ऐप्लिकेशन” में जोड़ सकते हैं।';
  }

  @override
  String batteryStepsXiaomi(String app) {
    return 'सेटिंग › ऐप्लिकेशन › ऐप्लिकेशन मैनेज करें › $app खोलें।\n“ऑटोस्टार्ट” चालू करें।\n“बैटरी सेवर” पर टैप करें और “कोई पाबंदी नहीं” चुनें।\nहाल के ऐप खोलें, $app को दबाकर रखें और लॉक पर टैप करें। फिर हाल के ऐप हटाने पर भी यह चलता रहेगा।';
  }

  @override
  String batteryStepsPixel(String app) {
    return 'सेटिंग › ऐप्लिकेशन › $app › ऐप्लिकेशन का बैटरी इस्तेमाल खोलें।\n“पाबंदी नहीं” चुनें।';
  }

  @override
  String batteryStepsOther(String app) {
    return 'सेटिंग › ऐप्लिकेशन › $app खोलें।\n“बैटरी” ढूँढें और “पाबंदी नहीं”, “कोई पाबंदी नहीं” या “ऑप्टिमाइज़ न करें” चुनें।';
  }

  @override
  String get batteryNotePixel =>
      'Pixel फ़ोन शायद ही कभी म्यूज़िक रोकते हैं। यह तभी करें जब ऐसा हो।';

  @override
  String get batteryNoteOther => 'dontkillmyapp.com पर ज़्यादातर ब्रांड के चरण हैं।';

  @override
  String get batteryCheckHeader => 'जाँचें कि यह काम करता है';

  @override
  String get batteryCheckLockTitle => 'कोई गाना चलाएँ और फ़ोन लॉक करें';

  @override
  String get batteryCheckLockBody =>
      'इसे 10 मिनट छोड़ दें। अगर म्यूज़िक अब भी चल रहा है, तो सब ठीक है।';

  @override
  String get batteryCheckSaverTitle => 'बैटरी सेवर फिर भी इसे रोक सकता है';

  @override
  String get batteryCheckSaverBody =>
      'बैटरी सेवर चालू होने पर कुछ फ़ोन बैकग्राउंड के सभी ऐप रोक देते हैं।';

  @override
  String get batteryCredit =>
      'चरण dontkillmyapp.com के अनुसार हैं। मेन्यू के नाम फ़ोन मॉडल और Android वर्शन के हिसाब से अलग हो सकते हैं।';

  @override
  String get statsListening => 'सुनना';

  @override
  String get statsListeningTime => 'सुनने का समय';

  @override
  String statsWeekAgo(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks हफ़्ते पहले',
      one: 'पिछले हफ़्ते',
      zero: 'इस हफ़्ते',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours घं $minutes मिनट';
  }

  @override
  String statsMinutes(int minutes) {
    return '$minutes मिनट';
  }

  @override
  String statsHours(int hours) {
    return '$hours घं';
  }

  @override
  String statsChartValue(String name, String time) {
    return '$name: $time';
  }

  @override
  String statsTotalWeeks(int weeks, String biggest) {
    return 'पिछले $weeks हफ़्तों में। $biggest';
  }

  @override
  String statsBiggestWeek(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'आपने सबसे ज़्यादा $weeks हफ़्ते पहले सुना।',
      one: 'पिछले हफ़्ते आपने सबसे ज़्यादा सुना।',
      zero: 'इस हफ़्ते आपने सबसे ज़्यादा सुना।',
    );
    return '$_temp0';
  }

  @override
  String statsPerDay(String time) {
    return 'पिछले 7 दिनों में यह रोज़ लगभग $time है।';
  }

  @override
  String get statsDaysChart => 'हर दिन कितनी देर चला';

  @override
  String get statsTimeOfDay => 'दिन का समय';

  @override
  String statsBusiestHour(String time) {
    return 'आपका सबसे व्यस्त घंटा, $time';
  }

  @override
  String get statsHoursChart => 'दिन के हर घंटे में कितनी देर चला';

  @override
  String statsUntil(String time, String end) {
    return '$end तक $time';
  }

  @override
  String statsHourRange(String start, String end) {
    return '$start से $end';
  }

  @override
  String get statsMornings => 'आप सबसे ज़्यादा सुबह सुनते हैं।';

  @override
  String get statsAfternoons => 'आप सबसे ज़्यादा दोपहर में सुनते हैं।';

  @override
  String get statsEvenings => 'आप सबसे ज़्यादा शाम को सुनते हैं।';

  @override
  String get statsLateNights => 'आप सबसे ज़्यादा देर रात सुनते हैं।';

  @override
  String get statsDayOfWeek => 'हफ़्ते का दिन';

  @override
  String statsInWeeks(String time, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks हफ़्तों में $time',
      one: 'पिछले 7 दिनों में $time',
    );
    return '$_temp0';
  }

  @override
  String get statsWeekdaysChart => 'हफ़्ते के हर दिन कितनी देर चला';

  @override
  String statsWeekdayShare(String day, int percent) {
    return 'आपके कुल सुनने का $percent% अकेले $day को होता है।';
  }

  @override
  String get statsTopSong => 'टॉप गाना';

  @override
  String statsTopSongPlays(int count, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आपने इसे $count बार चलाया',
      one: 'आपने इसे $count बार चलाया',
    );
    return '$weeks हफ़्तों में $_temp0।';
  }

  @override
  String get statsTopArtist => 'टॉप कलाकार';

  @override
  String statsTopArtistPlays(String plays) {
    return '$plays।';
  }

  @override
  String statsTopArtistLead(String plays, int more, String artist) {
    return '$plays, $artist से $more ज़्यादा।';
  }

  @override
  String statsTopArtistTie(String plays, String artist) {
    return '$plays, $artist के बराबर।';
  }

  @override
  String get statsChooseCard => 'कोई कार्ड चुनें';

  @override
  String statsCardOf(int number, int count) {
    return '$count में से कार्ड $number';
  }

  @override
  String get statsListeningEmptyTitle => 'सबसे ज़्यादा चले गाने, टॉप कलाकार, हर हफ़्ते का समय';

  @override
  String get statsListeningEmptyText => 'गिनती आपके पहली बार चलाने से शुरू होती है।';

  @override
  String get statsLoadError => 'आपके सुनने के आँकड़े लोड नहीं हो सके';

  @override
  String get statsYourLibrary => 'आपकी लाइब्रेरी';

  @override
  String statsSongsOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'गाने इस फ़ोन पर',
      one: 'गाना इस फ़ोन पर',
    );
    return '$_temp0';
  }

  @override
  String get statsVocalsTitle => 'गायन वाले और सिर्फ़ संगीत';

  @override
  String get statsWithVocals => 'गायन वाले';

  @override
  String get statsInstrumental => 'सिर्फ़ संगीत';

  @override
  String statsVocalsSplit(int vocals, int instrumental) {
    return '$vocals गायन वाले, $instrumental सिर्फ़ संगीत';
  }

  @override
  String get statsSoFar => 'अब तक';

  @override
  String get statsTopStyles => 'टॉप स्टाइल';

  @override
  String get statsMoods => 'मूड';

  @override
  String get statsTopLanguages => 'सबसे ज़्यादा गाई गई भाषाएँ';

  @override
  String get statsNoneAnalysed => 'अभी किसी गाने का विश्लेषण नहीं हुआ।';

  @override
  String get statsNoneDetected => 'आपके गानों में कुछ पहचाना नहीं गया।';

  @override
  String searchShowingResultsFor(String words) {
    return '$words के नतीजे दिख रहे हैं';
  }

  @override
  String get searchGroupLyrics => 'लिरिक्स';

  @override
  String get searchLyricsSearching => 'लिरिक्स खोजे जा रहे हैं…';

  @override
  String get searchLyricsNone => 'इस फ़ोन के कोई लिरिक्स मेल नहीं खाते';

  @override
  String searchLyricLine(String line) {
    return '“$line”';
  }

  @override
  String searchLyricSongAndTime(String title, String time) {
    return '$title · $time';
  }

  @override
  String get nowPlayingShowLyrics => 'लिरिक्स दिखाएँ';

  @override
  String get nowPlayingShowCover => 'कवर दिखाएँ';

  @override
  String get nowPlayingLyrics => 'लिरिक्स';

  @override
  String get lyricsKaraoke => 'कराओके';

  @override
  String get lyricsTranslation => 'अनुवाद';

  @override
  String get lyricsNone => 'इस गाने के लिरिक्स नहीं हैं';

  @override
  String get lyricsOnlineNote =>
      'किसी गाने के लिरिक्स न होने पर LRCLIB पर खोजता है। इंटरनेट इस्तेमाल करने वाला यही एक फ़ीचर है।';

  @override
  String get lyricsTurnOnOnline => 'ऑनलाइन लिरिक्स चालू करें';

  @override
  String get lyricsOnlineOnSnack =>
      'ऑनलाइन लिरिक्स चालू। इंटरनेट सिर्फ़ लिरिक्स खोजने के लिए इस्तेमाल होता है।';

  @override
  String get lyricsSearchesNote => 'LRCLIB पर शीर्षक, कलाकार, एल्बम और अवधि से खोजता है।';

  @override
  String get lyricsFindOnline => 'लिरिक्स ऑनलाइन खोजें';

  @override
  String get lyricsSearching => 'LRCLIB पर खोजा जा रहा है…';

  @override
  String get lyricsNotOnLrclib => 'LRCLIB पर इस गाने के लिरिक्स नहीं हैं';

  @override
  String get lyricsInstrumentalOnLrclib => 'LRCLIB इस गाने को सिर्फ़ संगीत बताता है';

  @override
  String get lyricsSearchAgain => 'फिर खोजें';

  @override
  String get lyricsNoInternet => 'इंटरनेट कनेक्शन नहीं है। लिरिक्स खोजने के लिए यह चाहिए';

  @override
  String get lyricsUnreachable => 'LRCLIB तक पहुँच नहीं हो सकी। बाद में फिर कोशिश करें';

  @override
  String get lyricsTryAgain => 'फिर से कोशिश करें';

  @override
  String get lyricsFromLrclib => 'लिरिक्स LRCLIB से';

  @override
  String get lyricsFromLrclibUntimed => 'लिरिक्स LRCLIB से · बिना टाइमिंग';

  @override
  String get lyricsWrong => 'गलत लिरिक्स';

  @override
  String get lyricsRemoved => 'लिरिक्स हटाए गए';

  @override
  String lyricsInstrumentalGap(String time) {
    return 'सिर्फ़ संगीत, $time';
  }

  @override
  String get settingsGroupLyrics => 'लिरिक्स';

  @override
  String get settingsLyricsOnline => 'लिरिक्स ऑनलाइन खोजें';

  @override
  String get settingsLyricsOnlineOff => 'बंद';

  @override
  String get settingsLyricsTranslation => 'अनुवाद दिखाएँ';

  @override
  String get settingsLyricsTranslationSubtitle =>
      'हर पंक्ति के नीचे दूसरी पंक्ति, जब लिरिक्स फ़ाइल में हो';

  @override
  String get settingsLyricsKaraoke => 'कराओके (शब्द दर शब्द)';

  @override
  String get settingsLyricsKaraokeSubtitle =>
      'हर शब्द गाए जाते समय रोशन होता है, जब लिरिक्स फ़ाइल में शब्दों की टाइमिंग हो';

  @override
  String get settingsLyricsFiles => 'लिरिक्स फ़ाइलें पढ़ें';

  @override
  String get settingsLyricsFilesSubtitle =>
      'एक बार अपना म्यूज़िक फ़ोल्डर चुनें ताकि गानों के साथ रखी .lrc फ़ाइलें पढ़ी जा सकें';

  @override
  String get settingsCreditLrclib => 'LRCLIB से लिरिक्स';

  @override
  String get settingsCreditLrclibText => 'सिर्फ़ “लिरिक्स ऑनलाइन खोजें” चालू होने पर';

  @override
  String get effectsTitle => 'EQ & FX';

  @override
  String get effectsSettingsSubtitle => 'इक्वलाइज़र, इफ़ेक्ट और हेडफ़ोन';

  @override
  String effectsEqualizerSummary(String preset, String output) {
    return '$preset · $output';
  }

  @override
  String effectsPresetWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String get effectsBarTitle => 'इफ़ेक्ट';

  @override
  String get effectsOff => 'बंद';

  @override
  String get effectsAllOff => 'बंद। आप मूल आवाज़ सुन रहे हैं।';

  @override
  String effectsCountOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count इफ़ेक्ट चालू',
      one: '$count इफ़ेक्ट चालू',
    );
    return '$_temp0';
  }

  @override
  String get effectsHint =>
      'चालू करने के लिए कोई टाइल टैप करें। मात्रा तय करने के लिए उसे बगल में खींचें।';

  @override
  String get effectsYourSounds => 'आपके साउंड';

  @override
  String get effectsEditSounds => 'बदलें';

  @override
  String get effectsEditSoundsDone => 'हो गया';

  @override
  String effectsChangedSound(String sound) {
    return '$sound, बदला हुआ';
  }

  @override
  String get effectsSave => 'सेव करें';

  @override
  String get effectsSaveLabel => 'अपने साउंड के रूप में सेव करें';

  @override
  String effectsSavedLabel(String sound) {
    return '$sound के रूप में सेव है';
  }

  @override
  String get effectsSaveSound => 'साउंड सेव करें';

  @override
  String get effectsCopySound => 'साउंड कॉपी करें';

  @override
  String get effectsCopy => 'कॉपी करें';

  @override
  String effectsCopyLabel(String sound) {
    return '$sound को अपने साउंड के रूप में कॉपी करें';
  }

  @override
  String effectsCopyTitle(String sound) {
    return '“$sound” कॉपी करें';
  }

  @override
  String get effectsSaveChangesTitle => 'अपने बदलाव सेव करें';

  @override
  String get effectsSaveNewTitle => 'अपने साउंड के रूप में सेव करें';

  @override
  String effectsCopyNote(String sound) {
    return '“$sound” जैसा है वैसा रहेगा। कॉपी आपकी है; इसे बदलें, नाम बदलें या हटाएँ।';
  }

  @override
  String effectsSaveNewNote(String sound) {
    return '“$sound” जैसा है वैसा रहेगा। आपके बदलाव एक नया साउंड बनेंगे।';
  }

  @override
  String get effectsAddSound => 'अपना साउंड जोड़ें';

  @override
  String get effectsMakeSoundTitle => 'अपना साउंड बनाएँ';

  @override
  String get effectsMakeSoundNote =>
      'नीचे स्पीड, पिच या कोई इफ़ेक्ट सेट करें। आप जो सेट करेंगे, वह यहाँ दिखेगा, सेव के लिए तैयार।';

  @override
  String get effectsNothingYet => 'अभी कुछ नहीं';

  @override
  String get effectsNothingSet => 'पहले स्पीड, पिच या कोई इफ़ेक्ट सेट करें।';

  @override
  String effectsSaveInto(String sound) {
    return '“$sound” में सेव करें';
  }

  @override
  String effectsSaveIntoHint(String sound) {
    return '“$sound” में जो था, उसकी जगह लेगा।';
  }

  @override
  String get effectsSaveAsNew => 'नए साउंड के रूप में सेव करें';

  @override
  String effectsSaveAsNewHint(String sound) {
    return '“$sound” पहले जैसा रहेगा।';
  }

  @override
  String get effectsSoundName => 'नाम';

  @override
  String effectsNameCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get effectsNameEmpty => 'पहले कोई नाम लिखें।';

  @override
  String effectsNameTaken(String sound) {
    return '“$sound” नाम का साउंड पहले से है।';
  }

  @override
  String effectsNameReadyMade(String sound) {
    return '“$sound” एक तैयार साउंड है। कोई दूसरा नाम चुनें।';
  }

  @override
  String effectsNameLongest(int most) {
    return 'नाम ज़्यादा से ज़्यादा $most अक्षरों का हो सकता है।';
  }

  @override
  String get effectsMySound => 'मेरा साउंड';

  @override
  String effectsMyCopy(String sound) {
    return 'मेरा $sound';
  }

  @override
  String effectsNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get effectsInThisSound => 'इस साउंड में';

  @override
  String get effectsKnobOn => 'चालू';

  @override
  String get effectsKnobOff => 'बंद';

  @override
  String get effectsEqualizerNotSaved => 'इक्वलाइज़र सेव नहीं होता। हर आउटपुट अपना रखता है।';

  @override
  String get effectsCancel => 'रद्द करें';

  @override
  String get effectsSaveCopy => 'कॉपी सेव करें';

  @override
  String effectsSoundSaved(String sound) {
    return '“$sound” सेव हुआ';
  }

  @override
  String effectsChangesSaved(String sound) {
    return '“$sound” में आपके बदलाव सेव हुए';
  }

  @override
  String effectsChangesCleared(String sound) {
    return '“$sound” के बदलाव हटा दिए गए';
  }

  @override
  String get effectsOwnCleared => 'आपके इफ़ेक्ट हटा दिए गए';

  @override
  String get effectsRename => 'नाम बदलें';

  @override
  String effectsRenameLabel(String sound) {
    return '“$sound” का नाम बदलें';
  }

  @override
  String effectsDeleteLabel(String sound) {
    return '“$sound” हटाएँ';
  }

  @override
  String effectsSoundRenamed(String sound) {
    return 'नाम बदलकर “$sound” किया गया';
  }

  @override
  String effectsSoundDeleted(String sound) {
    return '“$sound” हटाया गया';
  }

  @override
  String effectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count इफ़ेक्ट',
      one: '$count इफ़ेक्ट',
    );
    return '$_temp0';
  }

  @override
  String get effectsReadyMade => 'तैयार साउंड';

  @override
  String get effectsSlowedReverb => 'Slowed + reverb';

  @override
  String get effectsSingAlong => 'साथ गाएँ';

  @override
  String get effectsNightcore => 'Nightcore';

  @override
  String get effectsVaporwave => 'Vaporwave';

  @override
  String get effectsOldRadio => 'पुराना रेडियो';

  @override
  String get effectsDreamy => 'ड्रीमी';

  @override
  String get effectsCathedral => 'कैथेड्रल';

  @override
  String effectsSpeedOn(String speed) {
    return 'स्पीड $speed';
  }

  @override
  String effectsPitchOn(String pitch) {
    return 'पिच $pitch';
  }

  @override
  String effectsOwnSpeedPlaying(String speed) {
    return 'आपकी अपनी स्पीड $speed पर चल रहा है। इसे साउंड का हिस्सा बनाने के लिए स्लाइडर खिसकाएँ।';
  }

  @override
  String effectsOwnPitchPlaying(String pitch) {
    return 'आपकी अपनी पिच $pitch पर चल रहा है। इसे साउंड का हिस्सा बनाने के लिए स्लाइडर खिसकाएँ।';
  }

  @override
  String effectsOwnSpeedPitchPlaying(String speed, String pitch) {
    return 'आपकी अपनी स्पीड $speed और पिच $pitch पर चल रहा है। इसे साउंड का हिस्सा बनाने के लिए स्लाइडर खिसकाएँ।';
  }

  @override
  String get effectsSetSpeedFirst => 'पहले स्पीड सेट करें।';

  @override
  String get effectsReverb => 'रिवर्ब';

  @override
  String get effectsDelay => 'डिले';

  @override
  String get effectsChorus => 'कोरस';

  @override
  String get effectsFlanger => 'फ़्लैंजर';

  @override
  String get effectsLofi => 'लो-फ़ाई';

  @override
  String get effectsLowerVocals => 'गायन धीमा करें';

  @override
  String get effectsStereoWidth => 'स्टीरियो विड्थ';

  @override
  String get effectsCompressor => 'कंप्रेसर';

  @override
  String get effectsEightD => '8D';

  @override
  String get effectsFilter => 'फ़िल्टर';

  @override
  String get effectsPhaser => 'फ़ेज़र';

  @override
  String get effectsRoomLabel => 'कमरे का प्रकार';

  @override
  String get effectsSmallRoom => 'छोटा कमरा';

  @override
  String get effectsStage => 'स्टेज';

  @override
  String get effectsHall => 'हॉल';

  @override
  String effectsPercent(int amount) {
    return '$amount%';
  }

  @override
  String effectsWider(int amount) {
    return '$amount% ज़्यादा चौड़ा';
  }

  @override
  String effectsNarrower(int amount) {
    return '$amount% कम चौड़ा';
  }

  @override
  String get effectsOriginalWidth => 'मूल';

  @override
  String get effectsTileOnHint => 'चालू करें';

  @override
  String get effectsTileOffHint => 'बंद करें';

  @override
  String effectsOwnSettings(String amount) {
    return '$amount, अपनी सेटिंग';
  }

  @override
  String get effectsMono =>
      'यह गाना मोनो है। स्टीरियो विड्थ इसे नहीं बदलेगा, और “गायन धीमा करें” थोड़ा ही असर करता है।';

  @override
  String get effectsStay => 'जब तक आप बंद न करें, इफ़ेक्ट हर गाने और हर आउटपुट पर चालू रहते हैं।';

  @override
  String get effectsBadge => 'FX';

  @override
  String effectsBadgeLabel(String names) {
    return 'इफ़ेक्ट चालू: $names। इफ़ेक्ट खोलें';
  }

  @override
  String effectsSettingsOf(String effect) {
    return '$effect सेटिंग';
  }

  @override
  String effectsSettingsChanged(String effect) {
    return '$effect सेटिंग, बदली हुई';
  }

  @override
  String get effectsStandardSound => 'सामान्य साउंड';

  @override
  String get effectsReverbSettingsNote =>
      'छोटा कमरा, स्टेज और हॉल, हर एक अपनी अलग सेटिंग से शुरू होता है।';

  @override
  String effectsSetBy(String sound) {
    return '$sound ने सेट किया।';
  }

  @override
  String get effectsLofiSettingsNote => 'टाइल की मात्रा इन सबको एक साथ बदलती है।';

  @override
  String get effectsDecay => 'डिके';

  @override
  String get effectsDecayHint =>
      'रिवर्ब कितनी देर में खत्म होता है, जिससे जगह छोटी या बड़ी लगती है।';

  @override
  String get effectsPreDelay => 'प्री-डिले';

  @override
  String get effectsPreDelayHint => 'रिवर्ब की शुरुआत देर से करता है, ताकि मूल आवाज़ साफ़ रहे।';

  @override
  String get effectsHighCut => 'हाई कट';

  @override
  String get effectsSize => 'आकार';

  @override
  String get effectsTime => 'समय';

  @override
  String get effectsTimeHint => 'गूँज के बीच का समय, बीट में, गाने के BPM के साथ।';

  @override
  String get effectsFeedback => 'फ़ीडबैक';

  @override
  String get effectsPingPong => 'पिंग-पोंग';

  @override
  String get effectsPingPongHint => 'गूँज को बारी-बारी से बाएँ और दाएँ करता है।';

  @override
  String get effectsTone => 'टोन';

  @override
  String get effectsRate => 'रेट';

  @override
  String get effectsDepth => 'गहराई';

  @override
  String get effectsLowPass => 'लो-पास';

  @override
  String get effectsWowFlutter => 'वाउ और फ़्लटर';

  @override
  String get effectsDrive => 'ड्राइव';

  @override
  String get effectsCrackle => 'विनाइल की चटचट';

  @override
  String get effectsCrackleHint => 'बेतरतीब क्लिक और पॉप जोड़ता है।';

  @override
  String get effectsLowPassHint =>
      'ऊँची फ़्रीक्वेंसी काटता है, जिससे आवाज़ गहरी और दबी सुनाई देती है।';

  @override
  String get effectsWowFlutterHint => 'पिच को डगमगाता है, जिससे सुर थोड़े बेसुरे हो जाते हैं।';

  @override
  String get effectsDriveHint =>
      'हार्मोनिक डिस्टॉर्शन जोड़ता है, जिससे आवाज़ गर्म और खुरदरी लगती है।';

  @override
  String get effectsHissHint => 'म्यूज़िक के नीचे लगातार ऊँची फ़्रीक्वेंसी का शोर जोड़ता है।';

  @override
  String get effectsHighCutHint => 'रिवर्ब की ऊँची फ़्रीक्वेंसी काटता है।';

  @override
  String get effectsSizeHint => 'कमरे का आकार तय करता है, जिससे गूँज दूर-दूर तक फैलती है।';

  @override
  String get effectsFeedbackHint => 'हर गूँज को वापस अंदर भेजता है, जिससे और दोहराव आते हैं।';

  @override
  String get effectsToneHint => 'गूँज को गहरी से चमकीली आवाज़ तक फ़िल्टर करता है।';

  @override
  String get effectsChorusRateHint => 'पिच मॉड्यूलेशन की स्पीड।';

  @override
  String get effectsChorusDepthHint => 'पिच मॉड्यूलेशन की मात्रा, जिससे कॉपी का सुर और हटता है।';

  @override
  String get effectsFlangerRateHint => 'स्वीप की स्पीड।';

  @override
  String get effectsFlangerDepthHint => 'स्वीप की रेंज।';

  @override
  String get effectsFlangerFeedbackHint =>
      'स्वीप को वापस अंदर भेजता है, जिससे आवाज़ ज़्यादा धातु जैसी गूँजती है।';

  @override
  String get effectsCutHint => 'बीच की आवाज़ कितनी घटाई जाए, dB में।';

  @override
  String get effectsHiss => 'टेप की हिस';

  @override
  String get effectsBand => 'बैंड';

  @override
  String get effectsBandHint =>
      'बीच से काटी जाने वाली फ़्रीक्वेंसी रेंज। संकरी में ज़्यादा वाद्य बचते हैं; चौड़ी में ज़्यादा आवाज़ हटती है।';

  @override
  String get effectsBandNarrow => 'संकरी';

  @override
  String get effectsBandNormal => 'सामान्य';

  @override
  String get effectsBandWide => 'चौड़ी';

  @override
  String get effectsCut => 'कट';

  @override
  String get effectsMonoBass => 'मोनो बेस';

  @override
  String get effectsMonoBassHint =>
      'इससे नीचे की फ़्रीक्वेंसी मोनो में रखता है, ताकि बेस कसा हुआ रहे।';

  @override
  String get effectsThreshold => 'थ्रेशोल्ड';

  @override
  String get effectsThresholdHint =>
      'वह स्तर जिसके ऊपर तेज़ हिस्से धीमे किए जाते हैं; कम थ्रेशोल्ड से गाने का ज़्यादा हिस्सा बराबर होता है।';

  @override
  String get effectsRatio => 'रेशियो';

  @override
  String get effectsRatioHint =>
      'तेज़ हिस्से कितने धीमे किए जाएँ। 4:1 पर, थ्रेशोल्ड से 4 dB ऊपर की आवाज़ 1 dB ऊपर निकलती है।';

  @override
  String effectsRatioValue(String value) {
    return '$value:1';
  }

  @override
  String get effectsAttack => 'अटैक';

  @override
  String get effectsAttackHint =>
      'तेज़ आवाज़ कितनी जल्दी धीमी हो; धीमा अटैक ड्रम की चोट निकल जाने देता है।';

  @override
  String get effectsRelease => 'रिलीज़';

  @override
  String get effectsReleaseHint => 'तेज़ आवाज़ के बाद कितनी जल्दी छोड़ता है।';

  @override
  String get effectsCompressorSettingsNote =>
      'टाइल की मात्रा इसे मूल आवाज़ के साथ मिलाती है। मेक-अप गेन अपने-आप होता है, इसलिए आवाज़ लगभग उतनी ही तेज़ रहती है।';

  @override
  String get effectsEightDRateHint =>
      'आपके सिर के चारों ओर घूमने की स्पीड। 0.1 Hz पर एक चक्कर में 10 s लगते हैं।';

  @override
  String get effectsEightDSync => 'बीट से मिलाएँ';

  @override
  String get effectsEightDSyncHint => 'रेट को गोल करता है, ताकि हर चक्कर गाने के पूरे बार में हो।';

  @override
  String get effectsEightDSettingsNote =>
      'टाइल की मात्रा तय करती है कि आवाज़ आपके सिर के चारों ओर कितनी घूमे। हेडफ़ोन पर सबसे अच्छा।';

  @override
  String get effectsFilterType => 'प्रकार';

  @override
  String get effectsFilterTypeHint =>
      'लो-पास ऊँची आवाज़ें काटता है, हाई-पास नीची, बैंड-पास सिर्फ़ बीच की रखता है।';

  @override
  String get effectsHighPass => 'हाई-पास';

  @override
  String get effectsBandPass => 'बैंड-पास';

  @override
  String get effectsResonance => 'रेज़ोनेंस';

  @override
  String get effectsResonanceHint =>
      'कटऑफ़ पर फ़्रीक्वेंसी बढ़ाता है, जिससे फ़िल्टर तीखा सुनाई देता है।';

  @override
  String get effectsFilterSettingsNote =>
      'टाइल की मात्रा कटऑफ़ खिसकाती है: ज़्यादा मात्रा से ज़्यादा कटता है।';

  @override
  String effectsAbove(String frequency) {
    return '$frequency से ऊपर';
  }

  @override
  String effectsFrequencyRange(String low, String high) {
    return '$low–$high';
  }

  @override
  String get effectsPhaserRateHint => 'स्वीप की स्पीड।';

  @override
  String get effectsPhaserDepthHint => 'स्वीप की रेंज।';

  @override
  String get effectsPhaserFeedbackHint =>
      'स्वीप को वापस अंदर भेजता है, जिससे घुमाव ज़्यादा गूँजता है।';

  @override
  String get effectsStages => 'स्टेज';

  @override
  String get effectsStagesHint => 'स्वीप में नॉच की संख्या; ज़्यादा स्टेज से घुमाव गहरा होता है।';

  @override
  String get effectsBeatQuarter => '¼ बीट';

  @override
  String get effectsBeatHalf => '½ बीट';

  @override
  String get effectsBeatThreeQuarters => '¾ बीट';

  @override
  String get effectsBeatOne => '1 बीट';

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
    return '$frequency से नीचे';
  }

  @override
  String get effectsNone => 'कुछ नहीं';

  @override
  String get effectsEndDark => 'गहरा';

  @override
  String get effectsEndBright => 'चमकीला';

  @override
  String get effectsEndSmall => 'छोटा';

  @override
  String get effectsEndBig => 'बड़ा';

  @override
  String get effectsEndOneEcho => 'एक गूँज';

  @override
  String get effectsEndManyEchoes => 'कई गूँज';

  @override
  String get effectsEndSlow => 'धीमा';

  @override
  String get effectsEndFast => 'तेज़';

  @override
  String get effectsEndLight => 'हल्का';

  @override
  String get effectsEndDeep => 'गहरा';

  @override
  String get effectsEndSoft => 'मुलायम';

  @override
  String get effectsEndMetallic => 'धातु जैसा';

  @override
  String get effectsEndClear => 'साफ़';

  @override
  String get effectsEndDull => 'दबा हुआ';

  @override
  String get effectsEndSteady => 'स्थिर';

  @override
  String get effectsEndWobbly => 'डगमग';

  @override
  String get effectsEndClean => 'साफ़';

  @override
  String get effectsEndWarm => 'गर्म';

  @override
  String get effectsEndALot => 'बहुत';

  @override
  String get effectsEndGentle => 'हल्का';

  @override
  String get effectsEndHard => 'कड़ा';

  @override
  String get effectsEndSmooth => 'मुलायम';

  @override
  String get effectsEndRinging => 'गूँजता';

  @override
  String get effectsEndSharp => 'तीखा';

  @override
  String get soundTitle => 'इक्वलाइज़र';

  @override
  String soundPlayingOn(String output) {
    return 'चल रहा है: $output';
  }

  @override
  String get soundOutputPhone => 'फ़ोन का स्पीकर';

  @override
  String get soundOutputWired => 'तार वाला';

  @override
  String get soundOutputUsb => 'USB';

  @override
  String get soundOutputsLabel => 'बदलने के लिए आउटपुट';

  @override
  String get soundChipPlayingNow => 'अभी चल रहा है';

  @override
  String get soundChipNotPlaying => 'कनेक्ट होने पर अपनी सेटिंग इस्तेमाल करता है';

  @override
  String get soundChipOptions => 'विकल्प दिखाएँ';

  @override
  String get soundNoteApplies => 'बदलाव तुरंत लागू होते हैं।';

  @override
  String soundNoteNewDevice(String output) {
    return '$output यहाँ नया है, इसलिए सपाट से शुरू होता है। बदलाव तुरंत लागू होते हैं।';
  }

  @override
  String soundNoteNotConnected(String output) {
    return '$output कनेक्ट नहीं है। कनेक्ट होने पर यह अपनी सेटिंग इस्तेमाल करता है।';
  }

  @override
  String soundNoteNotConnectedBluetooth(String output) {
    return '$output (Bluetooth) कनेक्ट नहीं है। कनेक्ट होने पर यह अपनी सेटिंग इस्तेमाल करता है।';
  }

  @override
  String get soundViewLabel => 'इक्वलाइज़र व्यू';

  @override
  String get soundViewSimple => 'सरल';

  @override
  String get soundViewAdvanced => 'एडवांस्ड';

  @override
  String get soundEqualizer => 'इक्वलाइज़र';

  @override
  String soundEqOn(String preset) {
    return 'चालू · $preset';
  }

  @override
  String soundEqOnWithAutoEq(String preset) {
    return 'चालू · $preset + AutoEq';
  }

  @override
  String get soundEqOff => 'बंद · आवाज़ बिना बदलाव के चलती है';

  @override
  String get soundPresetsLabel => 'प्रीसेट';

  @override
  String get soundPresetFlat => 'सपाट';

  @override
  String get soundPresetBass => 'बेस बूस्ट';

  @override
  String get soundPresetVocal => 'वोकल';

  @override
  String get soundPresetTreble => 'ट्रेबल बूस्ट';

  @override
  String get soundPresetClassical => 'क्लासिकल';

  @override
  String get soundPresetNight => 'देर रात';

  @override
  String get soundPresetCustom => 'कस्टम';

  @override
  String soundPresetReplacedCustom(String preset) {
    return '$preset ने आपके कस्टम पॉइंट की जगह ली।';
  }

  @override
  String get soundSourceResponse => 'रिस्पॉन्स';

  @override
  String soundSourceParametric(int count, int max) {
    return 'पैरामेट्रिक · $max में से $count पॉइंट';
  }

  @override
  String soundAutoEqChip(String model, String source) {
    return 'AutoEq · $model ($source)';
  }

  @override
  String get soundAutoEqRemove => 'हटाएँ';

  @override
  String get soundBass => 'बेस';

  @override
  String get soundTreble => 'ट्रेबल';

  @override
  String get soundPreamp => 'प्रीएम्प';

  @override
  String get soundPreampAuto => 'ऑटो';

  @override
  String soundDbValue(String value) {
    return '$value dB';
  }

  @override
  String get soundPreampCaption =>
      'प्रीएम्प पूरी आवाज़ धीमी करता है ताकि बूस्ट के लिए जगह रहे। ऑटो इसे अपने-आप सेट करता है।';

  @override
  String soundPointHint(int max) {
    return 'पॉइंट जोड़ने के लिए ग्राफ़ पर टैप करें ($max तक)। पॉइंट खिसकाने के लिए खींचें। चौड़ा या संकरा करने के लिए पिंच करें।';
  }

  @override
  String soundPointSummary(String frequency, String gain, String q) {
    return '$frequency · $gain · Q $q';
  }

  @override
  String soundPointLabel(int number, String summary) {
    return 'पॉइंट $number: $summary';
  }

  @override
  String soundRemovePoint(int number) {
    return 'पॉइंट $number हटाएँ';
  }

  @override
  String get soundWidth => 'चौड़ाई (Q)';

  @override
  String get soundWidthWide => 'चौड़ा';

  @override
  String get soundWidthNarrow => 'संकरा';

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
  String get soundDistortsAbove => 'इसके ऊपर आवाज़ फटती है';

  @override
  String get soundHeadroom => 'हेडरूम';

  @override
  String soundPointTooltip(String frequency, String gain) {
    return '$frequency · $gain';
  }

  @override
  String soundPinchWider(String q) {
    return 'Q $q · चौड़ा';
  }

  @override
  String soundPinchNarrower(String q) {
    return 'Q $q · संकरा';
  }

  @override
  String get soundReleaseToRemove => 'हटाने के लिए छोड़ें';

  @override
  String soundMaxPoints(int max) {
    return '$max पॉइंट तक। नया जोड़ने के लिए एक हटाएँ।';
  }

  @override
  String get soundPointRemoved => 'पॉइंट हटाया गया';

  @override
  String get soundClipTitle => 'कुछ गानों में आवाज़ फट सकती है।';

  @override
  String soundClipBody(String amount) {
    return 'लिमिटर ऊँचे पीक रोक लेगा, या प्रीएम्प को $amount dB घटाएँ।';
  }

  @override
  String get soundLowerPreamp => 'प्रीएम्प घटाएँ';

  @override
  String soundPreampLowered(String value) {
    return 'प्रीएम्प घटाकर $value dB किया गया';
  }

  @override
  String get soundFindHeadphones => 'अपने हेडफ़ोन खोजें';

  @override
  String get soundFindHeadphonesSubtitle =>
      'AutoEq आपके मॉडल की आवाज़ ठीक करता है। ऑफ़लाइन चलता है।';

  @override
  String get soundAutoEqSpeakerNote => 'सिर्फ़ हेडफ़ोन के लिए, फ़ोन स्पीकर के लिए नहीं।';

  @override
  String get soundHeadphoneCorrection => 'हेडफ़ोन करेक्शन';

  @override
  String get soundCorrectionRemoved => 'हेडफ़ोन करेक्शन हटाया गया';

  @override
  String soundAutoEqOn(String output, String model) {
    return '$output के लिए AutoEq चालू: $model';
  }

  @override
  String get soundLevelling => 'आवाज़ बराबर रखना';

  @override
  String get soundLevellingSubtitle => 'धीमे और तेज़ गाने एक जैसी आवाज़ में चलाता है';

  @override
  String get soundTarget => 'लक्ष्य';

  @override
  String get soundTargetLabel => 'लक्ष्य लाउडनेस';

  @override
  String get soundTargetQuiet => 'धीमा';

  @override
  String get soundTargetNormal => 'सामान्य';

  @override
  String get soundTargetLoud => 'तेज़';

  @override
  String get soundTargetCaption =>
      'LUFS वह इकाई है जो बताती है कि गाना औसतन कितना तेज़ सुनाई देता है।';

  @override
  String get soundSoftening => 'तेज़ हिस्से नरम करें';

  @override
  String get soundSofteningSubtitle => 'गाने के अंदर के तेज़ हिस्से भी बराबर करता है';

  @override
  String get soundFooter => 'हर आउटपुट के बदलाव अलग रखे जाते हैं।';

  @override
  String get soundResetOutput => 'यह आउटपुट रीसेट करें';

  @override
  String soundResetDone(String output) {
    return '$output अपने डिफ़ॉल्ट साउंड पर वापस है';
  }

  @override
  String get soundForgetHint => 'किसी Bluetooth डिवाइस को भुलाने के लिए उसे दबाकर रखें।';

  @override
  String get soundForgetDevice => 'यह डिवाइस भूलें';

  @override
  String soundForgot(String output) {
    return '$output और उसकी साउंड सेटिंग हटा दी गईं';
  }

  @override
  String soundForgetRefused(String output) {
    return '$output अभी चल रहा है, इसलिए इसे भुलाया नहीं जा सकता।';
  }

  @override
  String soundNewDevice(String output) {
    return '$output कनेक्ट हुआ। यह अपनी सेटिंग के साथ सपाट से शुरू होता है।';
  }

  @override
  String get soundCopySettings => 'सेटिंग कॉपी करें';

  @override
  String soundCopyTitle(String output) {
    return '$output में सेटिंग कॉपी करें';
  }

  @override
  String get soundCopySubtitle =>
      'इक्वलाइज़र, हेडफ़ोन करेक्शन और आवाज़ बराबर रखना। आप बाद में इन्हें बदल सकते हैं।';

  @override
  String get soundCopyEqOff => 'इक्वलाइज़र बंद';

  @override
  String soundCopyWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String soundCopyWithLevelling(String sound, String target) {
    return '$sound · बराबर करना $target';
  }

  @override
  String soundCopied(String from, String to) {
    return '$from की सेटिंग $to में कॉपी की गईं';
  }

  @override
  String get soundSettingsLevelling => 'आवाज़ बराबर रखना';

  @override
  String get soundSettingsLevellingSubtitle => 'धीमे और तेज़ गाने एक जैसी आवाज़ में चलाता है';

  @override
  String get soundSettingsGroup => 'साउंड';

  @override
  String autoEqSubtitle(String output) {
    return '$output के लिए आपके हेडफ़ोन की आवाज़ ठीक करता है। माप AutoEq प्रोजेक्ट से।';
  }

  @override
  String get autoEqSearchHint => 'हेडफ़ोन मॉडल, जैसे HD 600';

  @override
  String get autoEqSearchLabel => 'हेडफ़ोन मॉडल खोजें';

  @override
  String get autoEqPopular => 'लोकप्रिय मॉडल';

  @override
  String get autoEqResults => 'नतीजे';

  @override
  String autoEqRowSubtitle(String fit, String source, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़िल्टर',
      one: '$count फ़िल्टर',
    );
    return '$fit · $source ने मापा · $_temp0';
  }

  @override
  String get autoEqFitOverEar => 'ओवर-ईयर';

  @override
  String get autoEqFitInEar => 'इन-ईयर';

  @override
  String get autoEqFitEarbud => 'ईयरबड';

  @override
  String get autoEqApplied => 'चालू';

  @override
  String autoEqNoMatch(String query) {
    return '“$query” से कोई हेडफ़ोन मेल नहीं खाता';
  }

  @override
  String get autoEqNoMatchHint => 'वर्तनी जाँचें, या ब्रांड से खोजें।';

  @override
  String autoEqShowingFirst(int count) {
    return 'पहले $count दिख रहे हैं। सूची छोटी करने के लिए और टाइप करें।';
  }

  @override
  String get autoEqLoading => 'हेडफ़ोन मॉडल लोड हो रहे हैं';

  @override
  String get autoEqLoadFailed => 'हेडफ़ोन की सूची लोड नहीं हो सकी';

  @override
  String get autoEqCredit =>
      'AutoEq, Jaakko Pasanen का (MIT लाइसेंस)। माप oratory1990, crinacle और दूसरे रिव्यूअर के।';

  @override
  String get playlistImportMenu => 'प्लेलिस्ट इम्पोर्ट करें';

  @override
  String playlistImportedTitle(String name) {
    return '“$name” इम्पोर्ट हुई';
  }

  @override
  String playlistImportSummaryMissing(int found, int total, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $found गाने',
      one: '$total में से $found गाना',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing गाने',
      one: '$missing गाना',
    );
    return '$_temp0 मिले। $_temp1 इस फ़ोन पर नहीं।';
  }

  @override
  String playlistImportSummaryAllFound(int found, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $found गाने मिले। सभी इस फ़ोन पर हैं।',
      one: '$total में से $found गाना मिला। यह इस फ़ोन पर है।',
    );
    return '$_temp0';
  }

  @override
  String playlistImportNameClash(String baseName, String name) {
    return '“$baseName” नाम की प्लेलिस्ट पहले से है, इसलिए यह “$name” है।';
  }

  @override
  String get playlistImportRename => 'नाम बदलें';

  @override
  String get playlistImportMissingHeader => 'इस फ़ोन पर नहीं';

  @override
  String playlistImportMissingNoteMade(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing गाने प्लेलिस्ट से बाहर रखे गए हैं। उन्हें',
      one: '$missing गाना प्लेलिस्ट से बाहर रखा गया है। उसे',
    );
    return '$_temp0 अपने Music फ़ोल्डर में कॉपी करें, फिर फ़ाइल दोबारा इम्पोर्ट करें।';
  }

  @override
  String playlistImportMissingNoteNothing(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing गाने',
      one: '$missing गाना',
    );
    return '$_temp0 अपने Music फ़ोल्डर में कॉपी करें, फिर फ़ाइल दोबारा इम्पोर्ट करें।';
  }

  @override
  String get playlistImportNothingTitle => 'कुछ इम्पोर्ट नहीं हुआ';

  @override
  String playlistImportNothingSummary(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '“$name” के $total गानों में से कोई इस फ़ोन पर नहीं है।',
      one: '“$name” का $total गाना इस फ़ोन पर नहीं है।',
    );
    return '$_temp0';
  }

  @override
  String playlistImportUnreadableTitle(String fileName) {
    return '“$fileName” पढ़ी नहीं जा सकी';
  }

  @override
  String get playlistImportUnreadableSummary =>
      'फ़ाइल खराब या खाली हो सकती है। कोई प्लेलिस्ट नहीं बनाई गई।';

  @override
  String get playlistImportDone => 'हो गया';

  @override
  String get playlistImportOpen => 'प्लेलिस्ट खोलें';

  @override
  String get playlistImportOk => 'ठीक है';

  @override
  String playlistImportNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get playlistImportFallbackName => 'प्लेलिस्ट';

  @override
  String get playlistImportFailed => 'प्लेलिस्ट इम्पोर्ट नहीं हो सकी।';

  @override
  String get playlistImportTryAgain => 'फिर से कोशिश करें';

  @override
  String get backupSettingsGroup => 'बैकअप';

  @override
  String get backupSettingsRowTitle => 'प्लेलिस्ट और सेटिंग का बैकअप लें';

  @override
  String get backupSettingsRowSubtitle => 'ऐसे फ़ोल्डर में जिसे आप देख सकें';

  @override
  String get backupSettingsRowFailed => 'पिछला बैकअप नहीं हो सका। ठीक करने के लिए टैप करें।';

  @override
  String get backupRestoreRowTitle => 'बैकअप से रीस्टोर करें';

  @override
  String get backupPageTitle => 'बैकअप';

  @override
  String get backupStatusSafeTitle => 'आपकी प्लेलिस्ट और सेटिंग का बैकअप है';

  @override
  String get backupStatusOffTitle => 'अपने-आप बैकअप बंद है';

  @override
  String backupStatusLastBody(String when, String folder) {
    return 'पिछला बैकअप: $when। फ़ाइलें $folder में हैं, जहाँ कोई भी फ़ाइल मैनेजर उन्हें देख सकता है।';
  }

  @override
  String get backupStatusNoneTitle => 'अभी कोई बैकअप नहीं';

  @override
  String get backupStatusNoneAutoBody =>
      'आपके पास कोई प्लेलिस्ट, पसंदीदा या रेटिंग होने पर ऐप पहला बैकअप खुद बना लेता है।';

  @override
  String get backupStatusNoneNoFolderBody =>
      'पहले इस फ़ोन पर कोई फ़ोल्डर चुनें। आपके बैकअप वहीं सेव होंगे।';

  @override
  String get backupStatusNoneOffBody =>
      'अपने-आप बैकअप बंद है। अपनी प्लेलिस्ट और सेटिंग सुरक्षित रखने के लिए अभी एक बनाएँ।';

  @override
  String get backupStatusFailedTitle => 'पिछला बैकअप नहीं हो सका';

  @override
  String backupStatusFailedBody(String folder) {
    return 'बैकअप नहीं हो सका। ऐप $folder में सेव नहीं कर पा रहा। हो सकता है फ़ोल्डर हटा दिया गया हो, या SD कार्ड निकाल लिया गया हो। इस फ़ोन पर आपकी प्लेलिस्ट और सेटिंग ठीक हैं।';
  }

  @override
  String get backupChooseFolder => 'फ़ोल्डर चुनें';

  @override
  String get backupTryAgain => 'फिर से कोशिश करें';

  @override
  String get backupNow => 'अभी बैकअप लें';

  @override
  String get backupNowBusy => 'बैकअप हो रहा है…';

  @override
  String get backupAutoHeader => 'अपने-आप बैकअप';

  @override
  String get backupAutoSwitch => 'अपने-आप बैकअप लें';

  @override
  String backupAutoDailySubtitle(int count) {
    return 'दिन में एक बार, ऐप बंद होने पर भी। पिछले $count बैकअप रखे जाते हैं।';
  }

  @override
  String backupAutoWeeklySubtitle(int count) {
    return 'हफ़्ते में एक बार, ऐप बंद होने पर भी। पिछले $count बैकअप रखे जाते हैं।';
  }

  @override
  String get backupAutoOffSubtitle => 'बंद। बनाने के लिए “अभी बैकअप लें” इस्तेमाल करें।';

  @override
  String get backupAutoNoFolderSubtitle => 'फ़ोल्डर चुनने पर शुरू होगा';

  @override
  String get backupAutoOffNoFolderSubtitle => 'बंद';

  @override
  String get backupHowOften => 'कितनी बार';

  @override
  String get backupEveryDay => 'हर दिन';

  @override
  String get backupEveryWeek => 'हर हफ़्ते';

  @override
  String get backupFolderSubtitle => 'बैकअप फ़ोल्डर';

  @override
  String get backupFolderCantSave => 'यहाँ सेव नहीं हो सकता';

  @override
  String get backupFolderNone => 'अभी कोई फ़ोल्डर नहीं चुना';

  @override
  String get backupFolderChange => 'बदलें';

  @override
  String get backupFolderChoose => 'चुनें';

  @override
  String get backupHoldsHeader => 'बैकअप में क्या होता है';

  @override
  String get backupHoldsPlaylists => 'प्लेलिस्ट';

  @override
  String get backupHoldsFavourites => 'पसंदीदा';

  @override
  String get backupHoldsRatings => 'रेटिंग';

  @override
  String get backupHoldsTagFixes => 'टैग सुधार';

  @override
  String get backupHoldsAnalysis => 'गानों का विश्लेषण';

  @override
  String backupAnalysisSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0';
  }

  @override
  String get backupAnalysisNone => 'अभी कोई नहीं';

  @override
  String get backupAnalysisAddedNote =>
      'उन गानों में जुड़ता है जिनका इस फ़ोन पर अभी विश्लेषण नहीं हुआ';

  @override
  String get backupAnalysisSomeNote =>
      'बाकी का पहले ही विश्लेषण हो चुका है, वे बदल गए हैं या इस फ़ोन पर नहीं हैं';

  @override
  String get backupAnalysisZeroNote =>
      'गानों का पहले ही विश्लेषण हो चुका है, वे बदल गए हैं या इस फ़ोन पर नहीं हैं';

  @override
  String get backupHoldsChords => 'कॉर्ड';

  @override
  String backupChordsSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0';
  }

  @override
  String get backupChordsNone => 'अभी कोई नहीं';

  @override
  String get backupChordsAddedNote => 'उन गानों में जुड़ता है जिनमें इस फ़ोन पर अभी कॉर्ड नहीं हैं';

  @override
  String get backupChordsSomeNote => 'बाकी में इस फ़ोन पर पहले से कॉर्ड हैं, या वे इस पर नहीं हैं';

  @override
  String get backupChordsZeroNote =>
      'इन गानों में इस फ़ोन पर पहले से कॉर्ड हैं, या वे इस पर नहीं हैं';

  @override
  String get backupHoldsSettings => 'सेटिंग';

  @override
  String get backupHoldsAll => 'सभी';

  @override
  String get backupHoldsSounds => 'आपके साउंड';

  @override
  String get backupHoldsSoundsNote => 'EQ & FX में आपके अपने साउंड';

  @override
  String backupSoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count साउंड',
      one: '$count साउंड',
      zero: 'कोई नहीं',
    );
    return '$_temp0';
  }

  @override
  String get backupHoldsProgressions => 'आपके कॉर्ड प्रोग्रेशन';

  @override
  String backupProgressionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count प्रोग्रेशन',
      one: '$count प्रोग्रेशन',
      zero: 'कोई नहीं',
    );
    return '$_temp0';
  }

  @override
  String get backupMusicNotCopied =>
      'आपकी म्यूज़िक फ़ाइलें कॉपी नहीं होतीं। वे जहाँ हैं वहीं रहती हैं।';

  @override
  String backupBeforeRestoreTitle(String when) {
    return '$when · रीस्टोर से पहले';
  }

  @override
  String get backupRecentHeader => 'हाल के बैकअप';

  @override
  String backupRecentNone(String fileName) {
    return 'बैकअप यहाँ दिखेंगे, $fileName जैसे नाम से।';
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
    return 'आज, $time';
  }

  @override
  String backupWhenYesterday(String time) {
    return 'कल, $time';
  }

  @override
  String backupWhenDay(String date, String time) {
    return '$date, $time';
  }

  @override
  String backupWhenTodayInSentence(String time) {
    return 'आज, $time';
  }

  @override
  String backupWhenYesterdayInSentence(String time) {
    return 'कल, $time';
  }

  @override
  String get backupOpenRestoreSubtitle => 'कोई बैकअप चुनें और पहले देखें कि उसमें क्या है';

  @override
  String backupSavedSnack(String folder, String fileName) {
    return '$folder/$fileName में बैकअप हो गया';
  }

  @override
  String get backupNothingToSaveSnack =>
      'अभी बैकअप के लिए कुछ नहीं है। पहले कोई प्लेलिस्ट बनाएँ, पसंदीदा जोड़ें या किसी गाने को रेटिंग दें।';

  @override
  String get backupUnchangedSnack =>
      'पिछले बैकअप के बाद कुछ नहीं बदला, इसलिए नई फ़ाइल की ज़रूरत नहीं थी।';

  @override
  String backupFailedSnack(String folder) {
    return 'बैकअप नहीं हो सका। ऐप $folder में सेव नहीं कर पा रहा।';
  }

  @override
  String backupFolderShownSnack(String folder) {
    return '$folder के बैकअप दिख रहे हैं';
  }

  @override
  String backupFolderChangedSnack(String folder) {
    return 'नए बैकअप $folder में जाएँगे। पुराने जहाँ हैं वहीं रहेंगे।';
  }

  @override
  String backupFolderPickedSnack(String folder) {
    return 'बैकअप $folder में जाएँगे';
  }

  @override
  String get backupRestoreIntro =>
      'कोई बैकअप चुनें। कुछ भी बदलने से पहले आप देख लेंगे कि उसमें क्या है।';

  @override
  String backupRestoreInFolder(String folder) {
    return '$folder में';
  }

  @override
  String get backupChooseFile => 'बैकअप फ़ाइल चुनें…';

  @override
  String get backupChooseFileSubtitle => 'किसी और फ़ोल्डर से, या आपके पुराने फ़ोन का बैकअप';

  @override
  String backupRestoreNoneTitle(String folder) {
    return '$folder में कोई बैकअप नहीं';
  }

  @override
  String get backupRestoreNoneBody =>
      'आपके पुराने फ़ोन का बैकअप किसी और फ़ोल्डर में हो सकता है, जैसे Download।';

  @override
  String get backupRestoreNoFolderTitle => 'अभी कोई बैकअप फ़ोल्डर नहीं चुना';

  @override
  String get backupRestoreNoFolderBody =>
      'वह फ़ोल्डर चुनें जिसमें आपके बैकअप हैं, या कोई एक बैकअप फ़ाइल।';

  @override
  String backupRestoreListFailed(String folder) {
    return 'ऐप $folder नहीं खोल सकता';
  }

  @override
  String get backupChangeFolder => 'फ़ोल्डर बदलें';

  @override
  String get backupRestoreListFailedBody => 'इसके बजाय कोई बैकअप फ़ाइल चुनें।';

  @override
  String get backupRestoreConfirmTitle => 'यह बैकअप रीस्टोर करें?';

  @override
  String backupRestoreFileLine(String when, String fileName) {
    return '$when · $fileName';
  }

  @override
  String get backupRestoreWarningStrong =>
      'यह आपकी मौजूदा प्लेलिस्ट, पसंदीदा, रेटिंग, टैग सुधार और सेटिंग को बदल देगा।';

  @override
  String get backupRestoreWarningStrongWithSounds =>
      'यह आपकी मौजूदा प्लेलिस्ट, पसंदीदा, रेटिंग, टैग सुधार, सेटिंग और EQ & FX के अपने साउंड को बदल देगा।';

  @override
  String get backupRestoreWarningStrongWithProgressions =>
      'यह आपकी मौजूदा प्लेलिस्ट, पसंदीदा, रेटिंग, टैग सुधार, सेटिंग, EQ & FX के अपने साउंड और अपने कॉर्ड प्रोग्रेशन को बदल देगा।';

  @override
  String get backupRestoreWarningRest =>
      'आपकी म्यूज़िक फ़ाइलें नहीं छुई जातीं। ऐप पहले मौजूदा हालत का बैकअप लेता है, ताकि आप वापस जा सकें।';

  @override
  String get backupCancel => 'रद्द करें';

  @override
  String get backupRestoreAction => 'रीस्टोर करें';

  @override
  String get backupRestoring => 'रीस्टोर हो रहा है…';

  @override
  String get backupWrongNotBackupTitle => 'यह इस ऐप का बैकअप नहीं है';

  @override
  String backupWrongNotBackupBody(String fileName) {
    return '“$fileName” में ऐसी कोई प्लेलिस्ट या सेटिंग नहीं है जिसे यह ऐप पढ़ सके।';
  }

  @override
  String get backupWrongDamagedTitle => 'यह बैकअप खराब है';

  @override
  String backupWrongDamagedBody(String fileName) {
    return '“$fileName” खुल नहीं सकती। हो सकता है कॉपी करते समय यह अधूरी रह गई हो।';
  }

  @override
  String get backupWrongNewerTitle => 'यह बैकअप ऐप के नए वर्शन का है';

  @override
  String backupWrongNewerBody(String fileName) {
    return 'ऐप अपडेट करें, फिर “$fileName” दोबारा आज़माएँ।';
  }

  @override
  String get backupNothingChangedTitle => 'कुछ नहीं बदला गया';

  @override
  String get backupNothingChangedBody =>
      'आपकी प्लेलिस्ट, पसंदीदा, रेटिंग, नोट, टैग सुधार, सेटिंग, EQ & FX के अपने साउंड और अपने कॉर्ड प्रोग्रेशन पहले जैसे हैं।';

  @override
  String get backupChooseAnother => 'दूसरी चुनें';

  @override
  String get backupOk => 'ठीक है';

  @override
  String backupOpenFailedSnack(String fileName) {
    return '$fileName नहीं खुल सकी। फिर से कोशिश करें।';
  }

  @override
  String get backupRestoreFailedSnack => 'रीस्टोर नहीं हो सका। कुछ नहीं बदला गया।';

  @override
  String get backupDoneTitle => 'बैकअप रीस्टोर हो गया';

  @override
  String backupDoneFrom(String when, String fileName) {
    return '$when के बैकअप से · $fileName';
  }

  @override
  String get backupDoneWhatCameBack => 'क्या वापस आया';

  @override
  String get backupDoneMusicNotTouched => 'आपकी म्यूज़िक फ़ाइलें नहीं छुई गईं।';

  @override
  String get backupDoneFoldersNotInBackup =>
      'आपके चुने हुए म्यूज़िक फ़ोल्डर बैकअप में शामिल नहीं होते। आप इन्हें सेटिंग › म्यूज़िक फ़ोल्डर में देख सकते हैं।';

  @override
  String get backupUndoRestore => 'रीस्टोर अनडू करें';

  @override
  String get backupDone => 'हो गया';

  @override
  String get backupUndoFailedSnack => 'रीस्टोर अनडू नहीं हो सका';

  @override
  String get backupUndoneSnack => 'सब रीस्टोर से पहले जैसा हो गया';

  @override
  String get backupUndoneAnalysisStaysSnack => 'सब पहले जैसा हो गया। गानों का विश्लेषण बना रहेगा।';

  @override
  String get backupUndoneAnalysisAndChordsStaySnack =>
      'सब पहले जैसा हो गया। गानों का विश्लेषण और कॉर्ड बने रहेंगे।';

  @override
  String get backupUndoneChordsStaySnack => 'सब पहले जैसा हो गया। कॉर्ड बने रहेंगे।';

  @override
  String get backupMissingHeader => 'इस फ़ोन पर नहीं';

  @override
  String backupMissingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'बैकअप के $count गाने इस फ़ोन पर नहीं हैं। उनसे जुड़ा डेटा छोड़ दिया गया:',
      one: 'बैकअप का $count गाना इस फ़ोन पर नहीं है। उससे जुड़ा डेटा छोड़ दिया गया:',
    );
    return '$_temp0';
  }

  @override
  String get backupMissingPlaylistSongs => 'प्लेलिस्ट के गाने';

  @override
  String get backupMissingPlays => 'चलने की गिनती';

  @override
  String backupMissingSong(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String backupMissingShowAll(int count) {
    return 'सभी $count दिखाएँ';
  }

  @override
  String get tagEditorMenuItem => 'टैग बदलें';

  @override
  String get tagEditorEditAlbum => 'टैग बदलें';

  @override
  String tagEditorEditAlbumLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count गानों के टैग बदलें',
      one: 'इस $count गाने के टैग बदलें',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorTitleOne => 'टैग बदलें';

  @override
  String tagEditorTitleMany(int count) {
    return '$count गाने बदलें';
  }

  @override
  String get tagEditorSave => 'सेव करें';

  @override
  String tagEditorSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorPickedSongs => 'चुने हुए गाने';

  @override
  String tagEditorShowAllSongs(int count) {
    return 'सभी $count गाने दिखाएँ';
  }

  @override
  String get tagEditorShowFewer => 'कम दिखाएँ';

  @override
  String get tagEditorBackupNoteTitle => 'बैकअप रखा जाता है';

  @override
  String tagEditorBackupNoteBody(String folder) {
    return 'कोई फ़ाइल बदलने से पहले पुराने टैग $folder में कॉपी होते हैं। सेव के तुरंत बाद आप अनडू भी कर सकते हैं।';
  }

  @override
  String get tagEditorBackupNoteNoFolder =>
      'कोई फ़ाइल बदलने से पहले पुराने टैग आपके बैकअप फ़ोल्डर में कॉपी होते हैं। वह फ़ोल्डर आप सेव करते समय चुनते हैं। सेव के तुरंत बाद आप अनडू भी कर सकते हैं।';

  @override
  String get tagEditorTagsHeader => 'टैग';

  @override
  String get tagEditorFieldTitle => 'शीर्षक';

  @override
  String get tagEditorFieldArtist => 'कलाकार';

  @override
  String get tagEditorFieldAlbum => 'एल्बम';

  @override
  String get tagEditorFieldAlbumArtist => 'एल्बम कलाकार';

  @override
  String get tagEditorFieldGenre => 'शैली';

  @override
  String get tagEditorFieldYear => 'साल';

  @override
  String get tagEditorFieldTrackNumber => 'ट्रैक नंबर';

  @override
  String get tagEditorChanged => 'बदला गया';

  @override
  String tagEditorRevert(String field) {
    return '$field का बदलाव अनडू करें';
  }

  @override
  String tagEditorWas(String value) {
    return 'पहले था: “$value”';
  }

  @override
  String tagEditorForAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count गानों के लिए',
      two: 'दोनों गानों के लिए',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixed(String values, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'हर गाने में अलग: $values। सभी $count के लिए एक मान रखने को टाइप करें।',
      two: 'हर गाने में अलग: $values। दोनों के लिए एक मान रखने को टाइप करें।',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixedMore(String shown, int count) {
    return '$shown और $count और';
  }

  @override
  String tagEditorQuoted(String value) {
    return '“$value”';
  }

  @override
  String get tagEditorEmptyValue => '(खाली)';

  @override
  String tagEditorMixedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'हर गाना अपना शीर्षक रखता है। सभी $count को एक जैसा देने के लिए ही टाइप करें।',
      two: 'हर गाना अपना शीर्षक रखता है। दोनों को एक जैसा देने के लिए ही टाइप करें।',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepDifferent => 'अलग-अलग मान रखें';

  @override
  String get tagEditorNoYear => 'साल नहीं';

  @override
  String get tagEditorNoTrackNumber => 'ट्रैक नंबर नहीं';

  @override
  String get tagEditorTrackKeepsOwn => 'हर गाना अपना रखता है';

  @override
  String tagEditorTrackNow(String values) {
    return 'अभी: $values।';
  }

  @override
  String tagEditorTrackNowSomeWithout(String values, int count) {
    return 'अभी: $values ($count में नंबर नहीं)।';
  }

  @override
  String get tagEditorTrackAlone => 'ट्रैक नंबर बदलने के लिए उस गाने को अकेले बदलें।';

  @override
  String get tagEditorEmpty => 'खाली';

  @override
  String get tagEditorYearError => '4 अंकों का साल लिखें, जैसे 2016';

  @override
  String get tagEditorTrackNumberError => 'ट्रैक नंबर लिखें, जैसे 3 या 3/12';

  @override
  String tagEditorRemoveJunk(String part) {
    return 'शीर्षक से “$part” हटाएँ?';
  }

  @override
  String get tagEditorRemove => 'हटाएँ';

  @override
  String tagEditorSplitArtistsAsk(int count) {
    return 'ये $count कलाकार लगते हैं। इन्हें अलग करें, ताकि हर एक का अपना कलाकार पेज बने?';
  }

  @override
  String tagEditorSplitGenresAsk(int count) {
    return 'ये $count शैलियाँ लगती हैं। अलग करें?';
  }

  @override
  String get tagEditorSplitArtistsNote =>
      'यह सिर्फ़ सुझाव है: कुछ नामों में कॉमा, & या / होता है, जैसे AC/DC या Earth, Wind & Fire।';

  @override
  String get tagEditorSplitGenresNote =>
      'यह सिर्फ़ सुझाव है: कुछ शैलियों में / या & होता है, जैसे R&B या Drum & Bass।';

  @override
  String tagEditorSplitIntoArtists(int count) {
    return '$count कलाकारों में बाँटें';
  }

  @override
  String get tagEditorSplit => 'अलग करें';

  @override
  String tagEditorSplitEachArtistsAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों में एक नाम में एक से ज़्यादा कलाकार हैं, जैसे “$example”।',
      one: '$count गाने में एक नाम में एक से ज़्यादा कलाकार हैं, जैसे “$example”।',
    );
    return '$_temp0';
  }

  @override
  String tagEditorSplitEachGenresAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों में एक नाम में एक से ज़्यादा शैलियाँ हैं, जैसे “$example”।',
      one: '$count गाने में एक नाम में एक से ज़्यादा शैलियाँ हैं, जैसे “$example”।',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorSplitEach => 'हर एक को अलग करें';

  @override
  String tagEditorWillSplitArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों के कलाकार अलग किए जाएँगे।',
      one: '$count गाने के कलाकार अलग किए जाएँगे।',
    );
    return '$_temp0';
  }

  @override
  String tagEditorWillSplitGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों की शैलियाँ अलग की जाएँगी।',
      one: '$count गाने की शैलियाँ अलग की जाएँगी।',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorDontSplit => 'अलग न करें';

  @override
  String tagEditorArtistsLabel(int count) {
    return 'कलाकार · $count';
  }

  @override
  String tagEditorGenresLabel(int count) {
    return 'शैलियाँ · $count';
  }

  @override
  String tagEditorSavedAsArtists(int count) {
    return 'फ़ाइल में $count अलग कलाकारों के रूप में सेव होगा।';
  }

  @override
  String tagEditorSavedAsGenres(int count) {
    return 'फ़ाइल में $count अलग शैलियों के रूप में सेव होगा।';
  }

  @override
  String get tagEditorJoin => 'एक नाम में जोड़ें';

  @override
  String get tagEditorAiNote =>
      'AI टैग (स्टाइल, मूड, वाद्य, भाषा) यहाँ नहीं बदले जाते। अभी चल रहा है › गाने की जानकारी में किसी पर टैप करें और “गलत है?” इस्तेमाल करें।';

  @override
  String get tagEditorDiscardTitle => 'अपने बदलाव खारिज करें?';

  @override
  String tagEditorDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों के बदलाव सेव नहीं हुए हैं। फ़ाइलें जैसी हैं वैसी रहेंगी।',
      one: 'इस $count गाने के बदलाव सेव नहीं हुए हैं। फ़ाइलें जैसी हैं वैसी रहेंगी।',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepEditing => 'बदलना जारी रखें';

  @override
  String get tagEditorDiscard => 'खारिज करें';

  @override
  String tagEditorConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count फ़ाइलों में बदलाव सेव करें?',
      one: 'इस $count फ़ाइल में बदलाव सेव करें?',
    );
    return '$_temp0';
  }

  @override
  String tagEditorAlreadyMatch(String what, int count) {
    return '$what · $count पहले से मेल खाते हैं';
  }

  @override
  String tagEditorPickedSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चुने हुए गाने',
      one: '$count चुना हुआ गाना',
    );
    return '$_temp0';
  }

  @override
  String tagEditorLineLabel(String field, String songs) {
    return '$field · $songs';
  }

  @override
  String tagEditorSplitInto(int count, String names) {
    return '$count में बाँटा गया: $names';
  }

  @override
  String tagEditorJoinedBack(String name) {
    return 'फिर एक नाम में जोड़ा गया: $name';
  }

  @override
  String get tagEditorSplitSeparateArtists => 'अलग-अलग कलाकारों में बाँटा गया';

  @override
  String get tagEditorSplitSeparateGenres => 'अलग-अलग शैलियों में बाँटा गया';

  @override
  String get tagEditorRemoved => 'हटाया गया';

  @override
  String get tagEditorBackedUpFirst => 'पुराने टैग का पहले बैकअप लिया जाता है';

  @override
  String tagEditorBackedUpTo(String path) {
    return '$path में। आपके AI टैग सुधार नहीं बदलते।';
  }

  @override
  String get tagEditorCancel => 'रद्द करें';

  @override
  String tagEditorSaveFiles(int count) {
    return '$count फ़ाइलें सेव करें';
  }

  @override
  String get tagEditorSaving => 'सेव हो रहा है…';

  @override
  String tagEditorSavingProgress(int done, int total) {
    return '$total में से $done फ़ाइलें सेव हो रही हैं…';
  }

  @override
  String get tagEditorSavedOne => 'सेव हो गया। पुराने टैग का बैकअप ले लिया गया है।';

  @override
  String tagEditorSavedMany(int count) {
    return '$count फ़ाइलें सेव हुईं। पुराने टैग का बैकअप ले लिया गया है।';
  }

  @override
  String get tagEditorUndoneOne => 'अनडू हो गया। फ़ाइल में फिर पुराने टैग हैं।';

  @override
  String tagEditorUndoneMany(int count) {
    return 'अनडू हो गया। $count फ़ाइलों में फिर पुराने टैग हैं।';
  }

  @override
  String tagEditorUndonePartly(int left, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$total में से $done फ़ाइलों पर अनडू हुआ। बाकी में नए टैग रहेंगे।',
      one: '$total में से $done फ़ाइलों पर अनडू हुआ। बाकी $left में नए टैग रहेंगे।',
    );
    return '$_temp0';
  }

  @override
  String tagEditorUndoFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'अनडू नहीं हो सका। फ़ाइलों में नए टैग रहेंगे।',
      one: 'अनडू नहीं हो सका। $count फ़ाइल में नए टैग रहेंगे।',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultTitle(int saved, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $saved गाने सेव हुए',
      one: '$total में से $saved गाना सेव हुआ',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने बदले नहीं जा सके, इसलिए वैसे ही छोड़े गए।',
      one: '$count गाना बदला नहीं जा सका, इसलिए वैसा ही छोड़ा गया।',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorNothingChangedTitle => 'कोई गाना नहीं बदला';

  @override
  String tagEditorNothingChangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों में से कोई बदला नहीं जा सका। उन्हें वैसा ही छोड़ा गया।',
      one: 'यह $count गाना बदला नहीं जा सका। इसे वैसा ही छोड़ा गया।',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCouldntChangeHeader => 'बदले नहीं जा सके';

  @override
  String tagEditorResultBackupTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सेव हुए $count गानों के पुराने टैग का बैकअप है',
      one: 'सेव हुए $count गाने के पुराने टैग का बैकअप है',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultBackupBody(String path) {
    return '$path में। अनडू से वे वापस आ जाते हैं।';
  }

  @override
  String get tagEditorOk => 'ठीक है';

  @override
  String get tagEditorNoFolderTitle => 'पहले कोई बैकअप फ़ोल्डर चुनें';

  @override
  String get tagEditorNoFolderBody =>
      'कोई फ़ाइल बदलने से पहले पुराने टैग वहाँ कॉपी होते हैं, ताकि आप उन्हें वापस ला सकें।';

  @override
  String get tagEditorFolderFailedTitle => 'पुराने टैग का बैकअप नहीं हो सका';

  @override
  String get tagEditorFolderFailedBody =>
      'कुछ नहीं बदला गया। बैकअप फ़ोल्डर इस्तेमाल नहीं हो सकता। दूसरा फ़ोल्डर चुनें, फिर दोबारा सेव करें।';

  @override
  String get tagEditorChooseFolder => 'फ़ोल्डर चुनें';

  @override
  String tagEditorProblemFileType(String type) {
    return '$type फ़ाइल। ऐप इस तरह की फ़ाइल में टैग नहीं लिख सकता।';
  }

  @override
  String get tagEditorProblemStorage => 'SD कार्ड पर है, जिसे यह ऐप बदल नहीं सकता।';

  @override
  String get tagEditorProblemAndroidTooOld =>
      'यह फ़ोन Android 10 या उससे पुराने वर्शन पर चलता है। ऐप Android 11 से फ़ाइलें बदल सकता है।';

  @override
  String get tagEditorProblemSpace =>
      'इस फ़ाइल को सुरक्षित रूप से बदलने के लिए फ़ोन में काफ़ी खाली जगह नहीं है।';

  @override
  String get tagEditorProblemAccess => 'आपने ऐप को यह फ़ाइल बदलने की अनुमति नहीं दी।';

  @override
  String get tagEditorProblemNotFound =>
      'फ़ाइल अब नहीं है। हो सकता है इसे हटा या खिसका दिया गया हो।';

  @override
  String get tagEditorProblemRead => 'फ़ाइल के टैग पढ़े नहीं जा सके।';

  @override
  String get tagEditorProblemWrite => 'नए टैग लिखे नहीं जा सके।';

  @override
  String get tagEditorProblemVerify => 'नए टैग वापस पढ़ने पर उम्मीद के मुताबिक नहीं निकले।';

  @override
  String tagEditorProblemRestore(String path) {
    return 'लिखना विफल रहा, और पुरानी फ़ाइल वापस नहीं रखी जा सकी। पुराना गाना $path में है।';
  }

  @override
  String get tagEditorProblemRestoreKept =>
      'लिखना विफल रहा, और पुरानी फ़ाइल वापस नहीं रखी जा सकी। ऐप ने पुराना गाना रखा है और अगली बार खुलने पर उसे वापस रखने के लिए पूछेगा।';

  @override
  String get tagEditorProblemBrokenEarlier =>
      'यह गाना सेव करते समय ऐप बंद हो गया था, और गाना अभी वापस नहीं रखा गया है।';

  @override
  String get tagEditorFieldLyrics => 'लिरिक्स';

  @override
  String get tagEditorLyricsHeader => 'लिरिक्स';

  @override
  String get tagEditorNoLyrics => 'लिरिक्स नहीं हैं। यहाँ टाइप करें या पेस्ट करें।';

  @override
  String get tagEditorKeepEachLyrics => 'हर गाने के लिरिक्स रखें';

  @override
  String get tagEditorLyricsHelp => 'सादा टेक्स्ट, म्यूज़िक फ़ाइल के अंदर सेव होता है।';

  @override
  String get tagEditorLyricsFileWins =>
      'म्यूज़िक फ़ाइल के अंदर सेव होता है। Suzu इस टेक्स्ट की जगह इस गाने की .lrc फ़ाइल दिखाता है।';

  @override
  String get tagEditorTimedLyricsWin =>
      'म्यूज़िक फ़ाइल के अंदर सेव होता है। Suzu इस टेक्स्ट की जगह इस गाने के टाइमिंग वाले लिरिक्स दिखाता है।';

  @override
  String tagEditorLyricsMixed(int count, int total) {
    return '$total में से $count गानों में लिरिक्स हैं। सभी $total में बदलने के लिए टाइप करें।';
  }

  @override
  String tagEditorNewLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'नए लिरिक्स, $count पंक्तियाँ',
      one: 'नए लिरिक्स, $count पंक्ति',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCoverHeader => 'कवर';

  @override
  String get tagEditorFieldCover => 'कवर';

  @override
  String get tagEditorCoverInFile => 'फ़ाइल वाला कवर';

  @override
  String get tagEditorCoverInFileBody => 'गाने के अंदर सेव तस्वीर';

  @override
  String get tagEditorNoCoverInFile => 'फ़ाइल में कवर नहीं';

  @override
  String get tagEditorNoCoverInFileBody => 'ऐप डिफ़ॉल्ट कवर दिखाता है';

  @override
  String get tagEditorKeepEachCover => 'हर गाने का कवर रखें';

  @override
  String tagEditorCoverCount(int count, int total) {
    return '$total में से $count गानों में है';
  }

  @override
  String get tagEditorChooseImage => 'इमेज चुनें…';

  @override
  String get tagEditorChooseImageBody => 'आपकी फ़ोटो से';

  @override
  String get tagEditorImagePicked => 'आपकी फ़ोटो से चुनी गई';

  @override
  String get tagEditorRemoveCover => 'कवर हटाएँ';

  @override
  String get tagEditorRemoveCoverBody => 'इसकी जगह डिफ़ॉल्ट कवर दिखेगा';

  @override
  String get tagEditorNewCover => 'नई इमेज';

  @override
  String get tagEditorCoverRemoved => 'हटाया गया। डिफ़ॉल्ट कवर दिखेगा।';

  @override
  String get trimSongMenu => 'गाना ट्रिम करें';

  @override
  String get trimSongTitle => 'गाना ट्रिम करें';

  @override
  String get trimSongSave => 'सेव करें';

  @override
  String trimSongFacts(String artist, String length, String type) {
    return '$artist · $length · $type';
  }

  @override
  String get trimSongHint =>
      'रखने वाला हिस्सा चुनने के लिए दोनों हैंडल खींचें। ज़ूम करने के लिए पिंच करें।';

  @override
  String get trimSongReading => 'गाना पढ़ा जा रहा है…';

  @override
  String get trimSongWaveformFailed => 'इस गाने की आवाज़ पढ़ी नहीं जा सकी।';

  @override
  String get trimSongWaveformFailedBody => 'फ़ाइल खराब हो सकती है। गाना पहले की तरह चलता रहेगा।';

  @override
  String get trimSongTryAgain => 'फिर से कोशिश करें';

  @override
  String trimSongUnsupported(String type) {
    return '$type फ़ाइलों के लिए ट्रिम अभी उपलब्ध नहीं है।';
  }

  @override
  String trimSongUnsupportedFile(String type) {
    return 'यह $type फ़ाइल ट्रिम नहीं हो सकती।';
  }

  @override
  String get trimSongUnsupportedBody =>
      'ज़्यादातर MP3, WAV, M4A, FLAC, OGG और Opus गाने ट्रिम हो सकते हैं।';

  @override
  String get trimSongAndroidTooOld => 'गाने ट्रिम करने के लिए Android 11 या नया चाहिए।';

  @override
  String trimSongAndroidTooOldBody(String version) {
    return 'इस फ़ोन में Android $version है। गाना पहले की तरह चलता रहेगा।';
  }

  @override
  String get trimSongStartHandle => 'रखने वाले हिस्से की शुरुआत';

  @override
  String get trimSongEndHandle => 'रखने वाले हिस्से का अंत';

  @override
  String trimSongStartValue(String time) {
    return 'शुरुआत $time';
  }

  @override
  String trimSongEndValue(String time) {
    return 'अंत $time';
  }

  @override
  String get trimSongPlayFromView => 'दिख रहे हिस्से के बीच से चलाएँ';

  @override
  String trimSongKeptEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString सेकंड',
      one: '$secondsString सेकंड',
    );
    return 'रखा हिस्सा $_temp0 पहले खिसकाएँ';
  }

  @override
  String trimSongKeptLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString सेकंड',
      one: '$secondsString सेकंड',
    );
    return 'रखा हिस्सा $_temp0 बाद में खिसकाएँ';
  }

  @override
  String get trimSongZoomOut => 'ज़ूम आउट करें';

  @override
  String get trimSongZoomIn => 'ज़ूम इन करें';

  @override
  String get trimSongInView => 'दिख रहा गाने का हिस्सा';

  @override
  String trimSongRange(String start, String end) {
    return '$start से $end';
  }

  @override
  String get trimSongStart => 'शुरुआत';

  @override
  String get trimSongEnd => 'अंत';

  @override
  String get trimSongNewLength => 'नई अवधि';

  @override
  String trimSongOldLength(String length) {
    return 'पहले $length थी';
  }

  @override
  String get trimSongPlay => 'चलाएँ';

  @override
  String trimSongPlayLast(int seconds) {
    return 'आखिरी $seconds s चलाएँ';
  }

  @override
  String get trimSongStop => 'रोकें';

  @override
  String get trimSongTapTip => 'वहाँ से चलाने के लिए रखे हिस्से के अंदर टैप करें।';

  @override
  String get trimSongFineTune => 'बारीक समायोजन';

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
      other: '$secondsString सेकंड',
      one: '$secondsString सेकंड',
    );
    return 'शुरुआत $_temp0 पहले खिसकाएँ';
  }

  @override
  String trimSongStartLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString सेकंड',
      one: '$secondsString सेकंड',
    );
    return 'शुरुआत $_temp0 बाद में खिसकाएँ';
  }

  @override
  String trimSongEndEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString सेकंड',
      one: '$secondsString सेकंड',
    );
    return 'अंत $_temp0 पहले खिसकाएँ';
  }

  @override
  String trimSongEndLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString सेकंड',
      one: '$secondsString सेकंड',
    );
    return 'अंत $_temp0 बाद में खिसकाएँ';
  }

  @override
  String trimSongConfirmTitle(String title, String length) {
    return '“$title” को $length तक काटें?';
  }

  @override
  String get trimSongConfirmBody => 'काटे गए हिस्से फ़ाइल से हमेशा के लिए हट जाते हैं।';

  @override
  String get trimSongKeeps => 'रहेगा';

  @override
  String get trimSongLength => 'अवधि';

  @override
  String trimSongLengthChange(String oldLength, String newLength) {
    return '$oldLength → $newLength';
  }

  @override
  String get trimSongCancel => 'रद्द करें';

  @override
  String get trimSongConfirmCut => 'काटें और सेव करें';

  @override
  String get trimSongTrimming => 'ट्रिम हो रहा है…';

  @override
  String trimSongDone(String title, String oldLength, String newLength) {
    return '“$title” ट्रिम हुआ · $oldLength → $newLength';
  }

  @override
  String trimSongFailed(String title) {
    return '“$title” ट्रिम नहीं हो सका।';
  }

  @override
  String get trimSongFileUnchanged => 'फ़ाइल नहीं बदली गई।';

  @override
  String get trimSongNoSpace =>
      'इस गाने को सुरक्षित रूप से ट्रिम करने के लिए फ़ोन में काफ़ी खाली जगह नहीं है।';

  @override
  String trimSongRestoreFailed(String path) {
    return 'लिखना विफल रहा, और पुरानी फ़ाइल वापस नहीं रखी जा सकी। पुराना गाना $path में है।';
  }

  @override
  String get trimSongRestoreKept =>
      'लिखना विफल रहा, और पुरानी फ़ाइल वापस नहीं रखी जा सकी। ऐप ने पुराना गाना रखा है और अगली बार खुलने पर उसे वापस रखने के लिए पूछेगा।';

  @override
  String get trimSongBrokenEarlier =>
      'यह गाना सेव करते समय ऐप बंद हो गया था, और गाना अभी वापस नहीं रखा गया है।';

  @override
  String songRescueTitle(String title) {
    return '“$title” सेव करते समय ऐप बंद हो गया था';
  }

  @override
  String get songRescueBody => 'गाने की फ़ाइल अधूरी है। ऐप के पास पहले जैसा पूरा गाना अब भी है।';

  @override
  String get songRescuePutBack => 'गाना वापस रखें';

  @override
  String get songRescuePuttingBack => 'वापस रखा जा रहा है…';

  @override
  String get songRescueNotNow => 'अभी नहीं';

  @override
  String songRescueDone(String title) {
    return '“$title” पहले जैसा है';
  }

  @override
  String songRescueDoneOtherFile(String title, String path) {
    return '“$title” पहले जैसा है। उसकी जगह जो फ़ाइल थी, वह $path में है।';
  }

  @override
  String songRescueFailedTitle(String title) {
    return '“$title” वापस नहीं रखा जा सका';
  }

  @override
  String songRescueSavedTitle(String title) {
    return '“$title” दूसरे फ़ोल्डर में सेव है';
  }

  @override
  String songRescueCopyAt(String path) {
    return 'यह अपनी पुरानी जगह वापस नहीं जा सका। पूरा गाना $path में है।';
  }

  @override
  String get songRescueCopyKept => 'ऐप ने पुराना गाना रखा है और अगली बार खुलने पर फिर पूछेगा।';

  @override
  String songRescueOtherFileAt(String path) {
    return 'उसकी जगह जो फ़ाइल थी, वह $path में है।';
  }

  @override
  String get songRescueOk => 'ठीक है';

  @override
  String get trimSongOk => 'ठीक है';

  @override
  String get whatsNewTitle => 'नया क्या है';

  @override
  String whatsNewRowSubtitle(String version) {
    return 'वर्शन $version';
  }

  @override
  String get whatsNewPromiseTitle => 'हमारा वादा: कोई अपडेट कोई फ़ीचर नहीं हटाता';

  @override
  String get whatsNewPromiseBody =>
      'बड़े रीडिज़ाइन हमेशा आपकी पसंद होते हैं, और जब तक आप न बदलें, आपका मौजूदा लेआउट बना रहता है।';

  @override
  String whatsNewVersion(String version) {
    return 'वर्शन $version';
  }

  @override
  String get whatsNewFooter => 'हर वर्शन यहाँ है, क्या बदला उसके साथ।';

  @override
  String get settingsGroupCar => 'कार और Bluetooth';

  @override
  String get settingsBluetoothAutoPlay => 'Bluetooth कनेक्ट होने पर चलाना शुरू करें';

  @override
  String get batteryStillStopsTitle => 'अब भी रुकता है? चरण देखें';

  @override
  String get batteryStillStopsSubtitle =>
      'Xiaomi और कुछ दूसरे फ़ोन में अपना अलग बैटरी सेवर होता है';

  @override
  String get deleteFromPhone => 'फ़ोन से हटाएँ';

  @override
  String deleteConfirmTitleOne(String title) {
    return '“$title” हटाएँ?';
  }

  @override
  String deleteConfirmTitleMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने हटाएँ?',
      one: 'यह $count गाना हटाएँ?',
    );
    return '$_temp0';
  }

  @override
  String deleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ये फ़ोन के ट्रैश में जाएँगे। आप इन्हें अनडू कर सकते हैं।',
      one: 'यह फ़ोन के ट्रैश में जाएगा। आप इसे अनडू कर सकते हैं।',
    );
    return '$_temp0';
  }

  @override
  String get deleteConfirmCancel => 'रद्द करें';

  @override
  String get deleteUndoDeleted => 'हटाया गया';

  @override
  String deleteUndoQuotedTitle(String title) {
    return '“$title”';
  }

  @override
  String deleteUndoSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0';
  }

  @override
  String get deleteUndoInTrash => '30 दिन तक ट्रैश में';

  @override
  String deleteUndoStrip(String title) {
    return '“$title” हटाया गया';
  }

  @override
  String deleteUndoButtonLabel(String what) {
    return 'अनडू: $what वापस रखें';
  }

  @override
  String deleteAnnounceOne(String title) {
    return '“$title” फ़ोन के ट्रैश में गया। अनडू बटन उपलब्ध है।';
  }

  @override
  String deleteAnnounceMany(int count) {
    return '$count गाने फ़ोन के ट्रैश में गए। अनडू बटन उपलब्ध है।';
  }

  @override
  String deleteUndoClosedAnnounce(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'अनडू बंद हुआ। गाने फ़ोन के ट्रैश में रहेंगे।',
      one: 'अनडू बंद हुआ। $count गाना फ़ोन के ट्रैश में रहेगा।',
    );
    return '$_temp0';
  }

  @override
  String deleteRestoredOne(String title) {
    return '“$title” वापस लाया गया';
  }

  @override
  String deleteRestoredMany(int count) {
    return '$count गाने वापस लाए गए';
  }

  @override
  String get deleteNeedsAndroid11 => 'गाने हटाने के लिए Android 11 या नया चाहिए।';

  @override
  String selectionCount(int count) {
    return '$count चुने गए';
  }

  @override
  String get selectionNone => 'गाने चुनें';

  @override
  String get selectionClose => 'चयन बंद करें';

  @override
  String get selectionSelectAll => 'सभी चुनें';

  @override
  String selectionSelectAllLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इस सूची के सभी $count गाने चुनें',
      one: 'इस सूची का $count गाना चुनें',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeselectAll => 'सभी का चयन हटाएँ';

  @override
  String get selectionDeselectAllLabel => 'सभी गानों का चयन हटाएँ';

  @override
  String get selectionTopBarLabel => 'चुने हुए गाने';

  @override
  String get selectionActionsLabel => 'चुने हुए गानों के लिए कार्रवाइयाँ';

  @override
  String get selectionAddToPlaylist => 'प्लेलिस्ट में जोड़ें';

  @override
  String get selectionDelete => 'हटाएँ';

  @override
  String get selectionRemove => 'निकालें';

  @override
  String get selectionMore => 'और';

  @override
  String addManyTitle(int count) {
    return '$count गाने इनमें जोड़ें…';
  }

  @override
  String addManyNamesTwo(String first, String second) {
    return '$first, $second';
  }

  @override
  String addManyNamesMore(String first, String second, int more) {
    return '$first, $second और $more और';
  }

  @override
  String addManyNewHint(int count) {
    return 'नाम दें, फिर ये $count गाने सबसे पहले जुड़ेंगे';
  }

  @override
  String addManyAllIn(int count) {
    return 'सभी $count पहले से जुड़े';
  }

  @override
  String addManySomeIn(int inCount, int count) {
    return '$count में से $inCount पहले से जुड़े';
  }

  @override
  String addManyAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$name में $_temp0 जोड़े गए';
  }

  @override
  String addManyAddedSomeIn(int count, String name, int already) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$name में $_temp0 जोड़े गए · $already पहले से जुड़े';
  }

  @override
  String addManyNameSubtitle(int count) {
    return 'आपके चुने $count गाने सबसे पहले जुड़ेंगे।';
  }

  @override
  String get addToPlaylistPick => 'कोई प्लेलिस्ट चुनें';

  @override
  String addToPlaylistAddTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count प्लेलिस्ट में जोड़ें',
      one: '$count प्लेलिस्ट में जोड़ें',
    );
    return '$_temp0';
  }

  @override
  String addToPlaylistRemoveFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count प्लेलिस्ट से निकालें',
      one: '$count प्लेलिस्ट से निकालें',
    );
    return '$_temp0';
  }

  @override
  String get addToPlaylistSaveChanges => 'बदलाव सेव करें';

  @override
  String addToPlaylistAdded(String where) {
    return '$where में जोड़ा गया';
  }

  @override
  String addToPlaylistRemoved(String where) {
    return '$where से निकाला गया';
  }

  @override
  String addToPlaylistQuoted(String name) {
    return '“$name”';
  }

  @override
  String addToPlaylistTwo(String first, String second) {
    return '$first और $second';
  }

  @override
  String addToPlaylistCount(int count) {
    return '$count प्लेलिस्ट';
  }

  @override
  String playerSongFailedSkipped(String title) {
    return '“$title” नहीं चल सका, इसलिए छोड़ दिया गया।';
  }

  @override
  String playerSongFailed(String title) {
    return '“$title” नहीं चल सका।';
  }

  @override
  String get playerSongFailedNoTitleSkipped => 'एक गाना नहीं चल सका, इसलिए छोड़ दिया गया।';

  @override
  String get playerSongFailedNoTitle => 'यह गाना नहीं चल सका।';

  @override
  String get openedFileListName => 'खोली गई फ़ाइल';

  @override
  String openedFileFailed(String name) {
    return '“$name” नहीं खुल सकी।';
  }

  @override
  String get openedFileFailedNoName => 'यह फ़ाइल नहीं खुल सकी।';

  @override
  String get nowPlayingStyleUnsure => 'पक्का नहीं';

  @override
  String get lyricsWithChords => 'कॉर्ड के साथ';

  @override
  String get chordsTitle => 'कॉर्ड';

  @override
  String get chordsAnalysingFast => 'तेज़ कॉर्ड से गाने का विश्लेषण हो रहा है…';

  @override
  String get chordsAnalysingDetailed => 'विस्तृत कॉर्ड से गाने का विश्लेषण हो रहा है…';

  @override
  String get chordsAnalysingText =>
      'तेज़ कॉर्ड में कुछ सेकंड लगते हैं, बहुत लंबे गाने में कुछ मिनट। ये इस गाने के लिए सेव हो जाते हैं, इसलिए दोबारा करने की ज़रूरत नहीं। आप सुनना जारी रख सकते हैं।';

  @override
  String get chordsAnalysingDetailedText =>
      'विस्तृत कॉर्ड में लगभग गाने जितना समय लगता है। ये इस गाने के लिए सेव हो जाते हैं, इसलिए दोबारा करने की ज़रूरत नहीं। आप सुनना जारी रख सकते हैं।';

  @override
  String chordsPercent(int percent) {
    return '$percent%';
  }

  @override
  String chordsPercentAndTime(int percent, String timeLeft) {
    return '$percent% · $timeLeft';
  }

  @override
  String get chordsStop => 'रोकें';

  @override
  String get chordsUseFast => 'इस गाने के लिए तेज़ इस्तेमाल करें';

  @override
  String get chordsNotAnalysed => 'इस गाने का विश्लेषण अभी नहीं हुआ';

  @override
  String get chordsAnalyse => 'गाने का विश्लेषण करें';

  @override
  String get chordsNone => 'कोई कॉर्ड पहचाना नहीं गया';

  @override
  String get chordsNoneText => 'बोलचाल, ड्रम या शोर में ऐसा हो सकता है।';

  @override
  String get chordsFailed => 'इस गाने का विश्लेषण नहीं हो सका';

  @override
  String get chordsAiNote => 'AI ने पहचाने। कुछ कॉर्ड गलत हो सकते हैं।';

  @override
  String get chordsAiNoteShort => 'AI ने पहचाने, गलत हो सकते हैं।';

  @override
  String get chordsGetDetailed => 'विस्तृत कॉर्ड पाएँ';

  @override
  String get chordsDetailedFailed => 'विस्तृत कॉर्ड नहीं बन सके।';

  @override
  String get chordsDetailedWaiting => 'विस्तृत कॉर्ड किसी और गाने का इंतज़ार कर रहे हैं…';

  @override
  String chordsDetailedWorking(String progress) {
    return 'विस्तृत कॉर्ड… $progress';
  }

  @override
  String chordsFastWorking(String progress) {
    return 'तेज़ कॉर्ड… $progress';
  }

  @override
  String get chordsDetailedReady => 'विस्तृत कॉर्ड तैयार हैं';

  @override
  String get chordsShowDetailed => 'दिखाएँ';

  @override
  String get chordsModelFast => 'तेज़';

  @override
  String get chordsModelFastText =>
      'छोटा मॉडल, ChordMini BTC, इस्तेमाल करता है। बेसिक कॉर्ड (M, m, 7, sus, aug, dim)।';

  @override
  String get chordsModelDetailed => 'विस्तृत';

  @override
  String get chordsModelDetailedText =>
      'बड़ा मॉडल, Tsumugi Chords, इस्तेमाल करता है। और तरह के कॉर्ड जानता है, जैसे C/E, add और alt। हर गाने में कुछ मिनट लगते हैं।';

  @override
  String chordsModelChip(String model) {
    return '$model कॉर्ड। इस गाने के लिए बदलें';
  }

  @override
  String get chordsOfThisSong => 'इस गाने के कॉर्ड';

  @override
  String get chordProgression => 'कॉर्ड प्रोग्रेशन';

  @override
  String chordProgressionName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'axis': 'Axis प्रोग्रेशन',
      'fifties': '50s प्रोग्रेशन',
      'komuro': 'Komuro प्रोग्रेशन',
      'turnaround': 'Turnaround',
      'circleOfFifths': 'Circle of fifths',
      'twoFiveOne': 'Two-five-one',
      'threeChords': 'Three-chord trick',
      'royalRoad': 'Royal road',
      'justTheTwoOfUs': 'Just the Two of Us प्रोग्रेशन',
      'andalusian': 'Andalusian cadence',
      'canon': 'Pachelbel’s Canon',
      'mixolydian': 'Mixolydian vamp',
      'twelveBarBlues': '12-bar blues',
      'hopscotch': 'Hopscotch प्रोग्रेशन',
      'marioCadence': 'Mario cadence',
      'junjo': 'Junjo प्रोग्रेशन',
      'ragtime': 'Ragtime प्रोग्रेशन',
      'backdoor': 'Backdoor प्रोग्रेशन',
      'dameronTurnaround': 'Tadd Dameron turnaround',
      'coltraneChanges': 'Coltrane changes',
      'minorTwoFiveOne': 'Minor two-five-one',
      'aeolianShuttle': 'Aeolian shuttle',
      'lament': 'Lament',
      'extendedPlagal': 'Extended plagal प्रोग्रेशन',
      'minorBlues': 'Minor blues',
      'eightBarBlues': '8-bar blues',
      'sixteenBarBlues': '16-bar blues',
      'cityPopDescent': 'City pop descent',
      'stepwiseDescent': 'Stepwise descent',
      'plagalSigh': 'Plagal sigh',
      'creep': 'Creep प्रोग्रेशन',
      'lydianCadence': 'Lydian cadence',
      'chromaticDescent': 'Chromatic descent',
      'risingSun': 'Rising Sun प्रोग्रेशन',
      'folia': 'La Folia',
      'romanesca': 'Romanesca',
      'passamezzoAntico': 'Passamezzo antico',
      'neapolitanCadence': 'Neapolitan cadence',
      'tritoneTwoFiveOne': 'Tritone substitution',
      'tritoneTurnaround': 'Tritone turnaround',
      'aTrain': 'A Train प्रोग्रेशन',
      'minorTurnaround': 'माइनर टर्नअराउंड',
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
    return 'कॉर्ड प्रोग्रेशन: $numbers';
  }

  @override
  String get chordProgressionTwo => 'इस गाने में दो लूप दोहराए जाते हैं।';

  @override
  String chordProgressionDetectedWith(String model) {
    return 'सिर्फ़ $model कॉर्ड में मिला';
  }

  @override
  String get chordProgressionPlaying => 'अभी चल रहा है';

  @override
  String progressionPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count जगहें · चलाने के लिए किसी पर टैप करें',
      one: '$count जगह · चलाने के लिए टैप करें',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesOfSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count जगहें · यह गाना चलाने के लिए किसी पर टैप करें',
      one: '$count जगह · यह गाना चलाने के लिए टैप करें',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesSpoken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count जगहें',
      one: '$count जगह',
    );
    return 'गाने में कहाँ बजता है, $_temp0';
  }

  @override
  String progressionPlayingFrom(String time) {
    return '$time से चल रहा है';
  }

  @override
  String progressionPlayFrom(String time) {
    return '$time से चलाएँ';
  }

  @override
  String progressionPlaySongFrom(String time) {
    return 'यह गाना $time से चलाएँ';
  }

  @override
  String progressionPlayingSong(String title, String time) {
    return '‘$title’ $time से चल रहा है';
  }

  @override
  String get chordProgressionNoName => 'कोई नाम नहीं';

  @override
  String get progressionYours => 'आपका';

  @override
  String get progressionAll => 'सभी कॉर्ड प्रोग्रेशन';

  @override
  String chordProgressionText(String key, String note) {
    return 'हर संख्या $key स्केल का एक चरण है, इसलिए 1 यानी $note।';
  }

  @override
  String chordProgressionInKey(String progression, String key) {
    return '$progression ($key में)';
  }

  @override
  String chordProgressionOtherKey(String key) {
    return 'ये कॉर्ड गाने के अपने स्केल ($key) से बेहतर इस स्केल में बैठते हैं।';
  }

  @override
  String get chordProgressionNone => 'इस गाने में कोई दोहराने वाले कॉर्ड नहीं पहचाने गए।';

  @override
  String get chordProgressionNotAnalysed =>
      'इस गाने के कॉर्ड का विश्लेषण अभी नहीं हुआ है। विश्लेषण होने पर इसका कॉर्ड प्रोग्रेशन दिखेगा।';

  @override
  String get chordProgressionOpenChords => 'कॉर्ड खोलें';

  @override
  String progressionSongsWithChords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सिर्फ़ कॉर्ड वाले आपके $count गाने मेल खा सकते हैं।',
      one: 'सिर्फ़ कॉर्ड वाला आपका $count गाना मेल खा सकता है।',
    );
    return '$_temp0';
  }

  @override
  String progressionSongsWithChordsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'यहाँ सिर्फ़ कॉर्ड वाले $count गाने मेल खा सकते हैं।',
      one: 'यहाँ सिर्फ़ कॉर्ड वाला $count गाना मेल खा सकता है।',
    );
    return '$_temp0';
  }

  @override
  String get progressionNoChords =>
      'अभी किसी गाने में कॉर्ड नहीं हैं। कोई गाना चलाएँ और अभी चल रहा है स्क्रीन पर कॉर्ड खोलें। कॉर्ड तैयार होने पर उसके प्रोग्रेशन यहाँ दिखेंगे।';

  @override
  String get progressionNoChordsHere =>
      'इस प्लेलिस्ट के किसी गाने में अभी कॉर्ड नहीं हैं। कोई गाना चलाएँ और अभी चल रहा है स्क्रीन पर कॉर्ड खोलें। कॉर्ड तैयार होने पर उसके प्रोग्रेशन यहाँ दिखेंगे।';

  @override
  String progressionRuleSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सिर्फ़ कॉर्ड वाले आपके $count गाने',
      one: 'सिर्फ़ कॉर्ड वाला आपका $count गाना',
    );
    return 'जैसे 1-5-6-4 · Axis प्रोग्रेशन। $_temp0';
  }

  @override
  String get progressionNoChordsRule =>
      'अभी किसी गाने में कॉर्ड नहीं हैं। कोई गाना चलाएँ और अभी चल रहा है स्क्रीन पर कॉर्ड खोलें। कॉर्ड तैयार होने पर आप यह नियम इस्तेमाल कर सकते हैं।';

  @override
  String progressionRuleHint(String songs) {
    return '$songs हर संख्या स्केल का एक चरण है।';
  }

  @override
  String get progressionsAbout => 'कॉर्ड प्रोग्रेशन के बारे में';

  @override
  String get progressionCommonLoop => 'आम लूप';

  @override
  String get progressionAddOwn => 'अपना प्रोग्रेशन जोड़ें';

  @override
  String progressionEditOwn(String name) {
    return '$name बदलें';
  }

  @override
  String get progressionEditOwnAll => 'अपने प्रोग्रेशन जोड़ें या बदलें';

  @override
  String progressionNoneNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'कॉर्ड वाले $count गानों में कोई मशहूर प्रोग्रेशन नहीं।',
      one: 'कॉर्ड वाले $count गाने में कोई मशहूर प्रोग्रेशन नहीं।',
    );
    return '$_temp0';
  }

  @override
  String get progressionWorkingOut =>
      'Suzu अभी आपके गानों के कॉर्ड प्रोग्रेशन निकाल रहा है, इसलिए थोड़ी देर में और गाने मेल खा सकते हैं।';

  @override
  String progressionFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों',
      one: '$count गाने',
    );
    return 'Suzu $_temp0 के कॉर्ड प्रोग्रेशन नहीं निकाल सका, इसलिए यहाँ कुछ गाने छूट सकते हैं। अगली बार ऐप खोलने पर यह फिर कोशिश करेगा।';
  }

  @override
  String get progressionUnknownRule =>
      'Suzu का यह वर्शन नियमों का कॉर्ड प्रोग्रेशन नहीं जानता। Suzu अपडेट करें, या कोई दूसरा चुनें।';

  @override
  String get progressionDeletedRule =>
      'नियम का हर कॉर्ड प्रोग्रेशन हटा दिया गया है, इसलिए कोई गाना मेल नहीं खाता। कोई दूसरा चुनें।';

  @override
  String get progressionDeletedFilter =>
      'आपके चुने हर कॉर्ड प्रोग्रेशन को हटा दिया गया है, इसलिए कोई गाना मेल नहीं खाता।';

  @override
  String get progressionDeleted => 'हटाया गया प्रोग्रेशन';

  @override
  String progressionMajorStep(String step) {
    return 'मेजर $step';
  }

  @override
  String progressionMinorStep(String step) {
    return 'माइनर $step';
  }

  @override
  String get progressionUnknown => 'अज्ञात प्रोग्रेशन';

  @override
  String chordsWorkingOnSong(String progress) {
    return 'इस गाने पर काम हो रहा है… $progress';
  }

  @override
  String get chordsWaitingForSong => 'किसी और गाने का इंतज़ार…';

  @override
  String get chordsModelFailed => 'नहीं हो सका। फिर कोशिश के लिए टैप करें।';

  @override
  String get chordsForEverySong => 'हर गाने के लिए';

  @override
  String get chordsDetail => 'कॉर्ड का विस्तार';

  @override
  String get allChordsTitle => 'सभी गानों के कॉर्ड का विश्लेषण करें';

  @override
  String allChordsWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने बिना कॉर्ड के',
      one: '$count गाना बिना कॉर्ड के',
    );
    return '$_temp0';
  }

  @override
  String get allChordsNoSongs => 'आपकी लाइब्रेरी में अभी कोई गाना नहीं है';

  @override
  String get allChordsRunning => 'सभी गानों के कॉर्ड का विश्लेषण हो रहा है';

  @override
  String allChordsProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $done गाने',
      one: '$total में से $done गाना',
    );
    return '$_temp0';
  }

  @override
  String allChordsTimeLeft(String time) {
    return 'लगभग $time बाकी';
  }

  @override
  String get allChordsTimeLeftUnderAMinute => 'एक मिनट से कम बाकी';

  @override
  String get allChordsAfterAnalysis => 'गानों के विश्लेषण के बाद जारी होगा';

  @override
  String get allChordsStop => 'रोकें';

  @override
  String allChordsStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'रोका गया। $count गानों को कॉर्ड मिले।',
      one: 'रोका गया। $count गाने को कॉर्ड मिले।',
      zero: 'रोका गया। किसी गाने को कॉर्ड नहीं मिले।',
    );
    return '$_temp0';
  }

  @override
  String allChordsReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों के कॉर्ड तैयार',
      one: '$count गाने के कॉर्ड तैयार',
    );
    return '$_temp0';
  }

  @override
  String get allChordsEverySong => 'हर गाने में कॉर्ड हैं।';

  @override
  String allChordsEverySongExcept(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$length से लंबे $count गानों को छोड़कर हर गाने में कॉर्ड हैं।',
      one: '$length से लंबे $count गाने को छोड़कर हर गाने में कॉर्ड हैं।',
    );
    return '$_temp0';
  }

  @override
  String allChordsFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों का विश्लेषण नहीं हो सका।',
      one: '$count गाने का विश्लेषण नहीं हो सका।',
    );
    return '$_temp0';
  }

  @override
  String allChordsMissing(int count, String model) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों में अभी $model कॉर्ड नहीं हैं।',
      one: '$count गाने में अभी $model कॉर्ड नहीं हैं।',
    );
    return '$_temp0';
  }

  @override
  String allChordsHaveThem(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों में पहले से हैं।',
      one: '$count गाने में पहले से हैं।',
    );
    return '$_temp0';
  }

  @override
  String allChordsNoneMissing(String model) {
    return '$model से विश्लेषण के लिए कोई गाना नहीं बचा।';
  }

  @override
  String allChordsFastText(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'बेसिक कॉर्ड, जैसे माइनर, सेवेंथ और sus4। हर गाने में लगभग $seconds सेकंड।',
      one: 'बेसिक कॉर्ड, जैसे माइनर, सेवेंथ और sus4। हर गाने में लगभग $seconds सेकंड।',
    );
    return '$_temp0';
  }

  @override
  String get allChordsDetailedText =>
      'और तरह के कॉर्ड, जैसे C/E और add9। हर गाने में लगभग गाने जितना समय।';

  @override
  String allChordsAllSongs(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count गाने: लगभग $time',
      one: '$count गाना: लगभग $time',
    );
    return '$_temp0';
  }

  @override
  String allChordsAllSongsUnderAMinute(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count गाने: एक मिनट से कम',
      one: '$count गाना: एक मिनट से कम',
    );
    return '$_temp0';
  }

  @override
  String allChordsMinutes(int minutes) {
    return '$minutes मिनट';
  }

  @override
  String allChordsHours(int hours) {
    return '$hours घं';
  }

  @override
  String allChordsHoursMinutes(int hours, int minutes) {
    return '$hours घं $minutes मिनट';
  }

  @override
  String get allChordsBattery => 'बैटरी लगती है और बैकग्राउंड में चलता रहता है';

  @override
  String get allChordsBatteryText => 'आप सुनना जारी रख सकते हैं या ऐप बंद कर सकते हैं।';

  @override
  String get allChordsBatteryCharging =>
      'आपकी पसंद के अनुसार सिर्फ़ फ़ोन चार्ज होते समय। आप सुनना जारी रख सकते हैं या ऐप बंद कर सकते हैं।';

  @override
  String allChordsLeftOut(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$length से लंबे $count गाने छोड़े गए हैं',
      one: '$length से लंबा $count गाना छोड़ा गया है',
    );
    return '$_temp0';
  }

  @override
  String allChordsLeftOutText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इनमें से किसी का विश्लेषण करने के लिए उसे चलाएँ और कॉर्ड खोलें।',
      one: '$count गाने का विश्लेषण करने के लिए उसे चलाएँ और कॉर्ड खोलें।',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours घंटे',
      one: '$hours घंटा',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes मिनट',
      one: '$minutes मिनट',
    );
    return '$_temp0';
  }

  @override
  String allChordsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने पढ़े नहीं जा सकते और छोड़े गए हैं',
      one: '$count गाना पढ़ा नहीं जा सकता और छोड़ा गया है',
    );
    return '$_temp0';
  }

  @override
  String get allChordsUnreadableText =>
      'Suzu बता नहीं सकता कि ये कितने लंबे हैं, या इनका विश्लेषण करते समय ऐप बंद हो गया था।';

  @override
  String get allChordsCancel => 'रद्द करें';

  @override
  String allChordsStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों का विश्लेषण करें',
      one: '$count गाने का विश्लेषण करें',
      zero: 'विश्लेषण करें',
    );
    return '$_temp0';
  }

  @override
  String get chordsNext => 'अगला';

  @override
  String chordsInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बीट में',
      one: '$count बीट में',
    );
    return '$_temp0';
  }

  @override
  String chordsInTime(String time) {
    return '$time में';
  }

  @override
  String chordsNextInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'अगला $count बीट में',
      one: 'अगला $count बीट में',
    );
    return '$_temp0';
  }

  @override
  String chordsNextInTime(String time) {
    return 'अगला $time में';
  }

  @override
  String chordsBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बीट',
      one: '$count बीट',
    );
    return '$_temp0';
  }

  @override
  String get chordsSideBySide => 'कॉर्ड एक के बगल में एक';

  @override
  String get chordsAllBeats => 'सभी कॉर्ड, बीट दर बीट';

  @override
  String get chordsLast => 'आखिरी कॉर्ड';

  @override
  String get chordsNoMore => 'और कॉर्ड नहीं';

  @override
  String get chordsNoChord => 'कोई कॉर्ड नहीं';

  @override
  String chordsSpokenPart(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'flat': 'फ़्लैट',
      'sharp': 'शार्प',
      'major': 'मेजर',
      'minor': 'माइनर',
      'dim': 'डिमिनिश्ड',
      'aug': 'ऑगमेंटेड',
      'sus': 'सस',
      'add': 'ऐड',
      'over': 'ओवर',
      'n2': 'टू',
      'n4': 'फ़ोर',
      'n5': 'फ़ाइव',
      'n6': 'सिक्स',
      'n7': 'सेवन',
      'n9': 'नाइन',
      'n11': 'इलेवन',
      'n13': 'थर्टीन',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordsSpokenNowAndNext(String now, String next) {
    return '$now। अगला: $next';
  }

  @override
  String chordsSoundsLike(String chord) {
    return '$chord जैसा सुनाई देता है';
  }

  @override
  String chordsBassNote(String note) {
    return 'बेस नोट: $note';
  }

  @override
  String get chordsNow => 'अभी';

  @override
  String chordsJumpTo(String chord, String time) {
    return '$chord, $time पर। वहाँ जाएँ';
  }

  @override
  String get chordsComing => 'आने वाले कॉर्ड';

  @override
  String get chordsViewTitle => 'कॉर्ड व्यू';

  @override
  String chordsViewChip(String view) {
    return 'कॉर्ड व्यू: $view। बदलें';
  }

  @override
  String chordsWithCapo(String instrument, int fret) {
    return '$instrument · कैपो $fret';
  }

  @override
  String get chordsShapes => 'शेप';

  @override
  String get chordsOverview => 'सिर्फ़ कॉर्ड';

  @override
  String get chordsGroupsLabel => 'शेप के साथ या सिर्फ़ कॉर्ड';

  @override
  String get chordsGuitar => 'गिटार';

  @override
  String get chordsPiano => 'पियानो';

  @override
  String get chordsBass => 'बेस';

  @override
  String get chordsUkulele => 'यूकुलेले';

  @override
  String get chordsStyle => 'स्टाइल';

  @override
  String get chordsStyleBig => 'बड़ा कॉर्ड';

  @override
  String get chordsStyleCards => 'कार्ड';

  @override
  String get chordsStyleTable => 'तालिका';

  @override
  String get chordsBigLetters => 'बड़े अक्षर';

  @override
  String get chordsCapo => 'कैपो';

  @override
  String get chordsCapoText => 'कॉर्ड वे शेप दिखाते हैं जो आप पकड़ते हैं';

  @override
  String get chordsCapoOff => 'बंद';

  @override
  String chordsCapoFret(int fret) {
    return 'फ़्रेट $fret';
  }

  @override
  String get chordsCapoDown => 'कैपो एक फ़्रेट नीचे';

  @override
  String get chordsCapoUp => 'कैपो एक फ़्रेट ऊपर';

  @override
  String get chordsLeftHanded => 'बाएँ हाथ वाले';

  @override
  String get chordsLeftHandedText => 'शेप को उलटा करता है';

  @override
  String get chordsInTable => 'तालिका में';

  @override
  String get chordsInTableBoth => 'दोनों';

  @override
  String get chordsInTableNumbers => 'संख्याएँ';

  @override
  String get chordsNotation => 'लिखने का तरीका';

  @override
  String get chordsNotationFull => 'पूरा';

  @override
  String get chordsNotationJazz => 'जैज़';

  @override
  String chordsSpokenNumber(String number) {
    return 'संख्या $number';
  }

  @override
  String get progressionsPageTitle => 'कॉर्ड प्रोग्रेशन';

  @override
  String get progressionsPageNoChords =>
      'अभी किसी गाने में कॉर्ड नहीं हैं। कोई गाना चलाएँ और अभी चल रहा है स्क्रीन पर कॉर्ड खोलें।';

  @override
  String get progressionsPageStep => 'हर संख्या स्केल का एक चरण है।';

  @override
  String progressionsPageDetected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count जाने-पहचाने कॉर्ड प्रोग्रेशन मिले।',
      one: '$count जाना-पहचाना कॉर्ड प्रोग्रेशन मिला।',
      zero: 'अभी कोई जाना-पहचाना कॉर्ड प्रोग्रेशन नहीं मिला।',
    );
    return '$_temp0';
  }

  @override
  String get progressionsPageYours => 'आपके';

  @override
  String get progressionsPageAdd => 'अपना प्रोग्रेशन जोड़ें';

  @override
  String progressionsPageEdit(String name) {
    return '$name बदलें';
  }

  @override
  String progressionsPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'pop': 'पॉप',
      'japanesePop': 'जापानी पॉप',
      'kPop': 'के-पॉप',
      'cityPop': 'सिटी पॉप',
      'jazz': 'जैज़',
      'gospelSoul': 'गॉस्पेल और सोल',
      'bluesRock': 'ब्लूज़ और रॉक',
      'folkCountry': 'फ़ोक और कंट्री',
      'latinFlamenco': 'लैटिन और फ़्लेमेंको',
      'electronic': 'इलेक्ट्रॉनिक',
      'filmGames': 'फ़िल्म और गेम',
      'classical': 'क्लासिकल और बरोक',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get progressionsPageLoops => 'आम लूप';

  @override
  String get progressionsPageLoopsNote => 'कोई आम नाम नहीं, इसलिए सिर्फ़ संख्याएँ दिखती हैं।';

  @override
  String progressionsPageSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
      zero: 'अभी आपका कोई गाना नहीं',
    );
    return '$_temp0';
  }

  @override
  String progressionsPageInMinor(String numbers) {
    return 'माइनर स्केल में $numbers';
  }

  @override
  String get progressionsPageEndsMajor => 'मेजर कॉर्ड पर खत्म होता है।';

  @override
  String get progressionsPageEndsMinor => 'माइनर कॉर्ड पर खत्म होता है।';

  @override
  String progressionsPageBars(String bars, int last) {
    return 'कॉर्ड की लंबाई $bars और $last बार है।';
  }

  @override
  String get progressionsPageMajorThree => '3 एक मेजर कॉर्ड है।';

  @override
  String get progressionsPageMinorThree => '3 एक माइनर कॉर्ड है।';

  @override
  String progressionSongsLine(String detail, String songs) {
    return '$detail · $songs';
  }

  @override
  String get progressionSongsNone => 'आपके किसी गाने में यह कॉर्ड प्रोग्रेशन नहीं है';

  @override
  String get progressionSongsDeleted => 'आपने यह प्रोग्रेशन हटा दिया';

  @override
  String get progressionSongsNotYet => 'अभी कोई गाना नहीं';

  @override
  String get ownProgressionNew => 'नया प्रोग्रेशन';

  @override
  String get ownProgressionEdit => 'प्रोग्रेशन बदलें';

  @override
  String get ownProgressionName => 'नाम';

  @override
  String get ownProgressionNameHint => 'जैसे बारिश वाले दिन का लूप';

  @override
  String get ownProgressionLoop => 'लूप';

  @override
  String get ownProgressionLoopEmpty => 'आपका लूप यहाँ दिखेगा';

  @override
  String ownProgressionStart(int fewest, int most) {
    return 'लूप बनाने के लिए संख्याओं पर टैप करें। एक लूप में $fewest से $most चरण होते हैं।';
  }

  @override
  String ownProgressionMoreSteps(int count, int fewest, int most) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count और चरण जोड़ें।',
      one: '$count और चरण जोड़ें।',
    );
    return '$_temp0 लूप में $fewest से $most होते हैं।';
  }

  @override
  String get ownProgressionRepeats => 'दोहराए गए चरण एक बार ही गिने जाते हैं।';

  @override
  String ownProgressionKnown(String name) {
    return 'यह $name है। Suzu इसे पहले से जानता है, इसलिए इसवाले गाने उसी नाम से दिखते हैं।';
  }

  @override
  String ownProgressionKnownBars(String name) {
    return 'ये $name के कॉर्ड हैं, जिसे Suzu पहले से जानता है। गाने उस नाम से तभी दिखते हैं जब हर कॉर्ड भी $name जितना लंबा चले।';
  }

  @override
  String ownProgressionYoursAlready(String name) {
    return 'यह लूप आपके पास पहले से है: $name।';
  }

  @override
  String get ownProgressionNeedsName => 'सेव करने के लिए इसे नाम दें।';

  @override
  String get ownProgressionCounting => 'इस लूप वाले आपके गाने गिने जा रहे हैं…';

  @override
  String ownProgressionSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आपके $count गाने यह लूप दोहराते हैं।',
      one: 'आपका $count गाना यह लूप दोहराता है।',
      zero:
          'अभी आपका कोई गाना यह लूप नहीं दोहराता। Suzu कॉर्ड-विश्लेषण वाले हर गाने में इसे खोजता है।',
    );
    return '$_temp0';
  }

  @override
  String get ownProgressionReady => 'Suzu कॉर्ड-विश्लेषण वाले हर गाने में यह लूप खोजता है।';

  @override
  String ownProgressionStep(int number) {
    return 'चरण $number';
  }

  @override
  String ownProgressionStepSpoken(int number, String step) {
    return 'चरण $number, $step';
  }

  @override
  String ownProgressionRemoveStep(int number) {
    return 'चरण $number हटाएँ';
  }

  @override
  String get ownProgressionRemoveLast => 'आखिरी चरण हटाएँ';

  @override
  String get ownProgressionSignChoice => 'फ़्लैट या शार्प';

  @override
  String get ownProgressionFlat => 'फ़्लैट';

  @override
  String get ownProgressionNatural => 'न फ़्लैट, न शार्प';

  @override
  String get ownProgressionSharp => 'शार्प';

  @override
  String get ownProgressionKindChoice => 'मेजर या माइनर';

  @override
  String get ownProgressionMajor => 'मेजर';

  @override
  String get ownProgressionMinor => 'माइनर';

  @override
  String get ownProgressionEither => 'कोई भी';

  @override
  String get ownProgressionPickStep =>
      'किसी चरण को फ़्लैट, शार्प, मेजर या माइनर बनाने के लिए ऊपर उस पर टैप करें।';

  @override
  String ownProgressionFull(int most) {
    return 'ज़्यादा से ज़्यादा $most चरण।';
  }

  @override
  String get ownProgressionExplain =>
      'हर संख्या मेजर स्केल का एक चरण है, जैसा सूची में है। Suzu माइनर स्केल में और किसी भी शुरुआती कॉर्ड से भी यह लूप पहचानता है।';

  @override
  String get ownProgressionSave => 'सेव करें';

  @override
  String get ownProgressionSaveChanges => 'बदलाव सेव करें';

  @override
  String get ownProgressionDelete => 'प्रोग्रेशन हटाएँ';

  @override
  String ownProgressionSaved(String name) {
    return '“$name” सेव हुआ';
  }

  @override
  String ownProgressionChanged(String name) {
    return '“$name” के बदलाव सेव हुए';
  }

  @override
  String ownProgressionUndoNameTaken(String name) {
    return 'अनडू नहीं हो सका। अब किसी दूसरे प्रोग्रेशन का नाम “$name” है।';
  }

  @override
  String ownProgressionUndoLoopTaken(String name) {
    return 'अनडू नहीं हो सका। पुराने नंबर अब “$name” के हैं।';
  }

  @override
  String ownProgressionDeleted(String name) {
    return '“$name” हटाया गया';
  }

  @override
  String ownProgressionFailed(String name) {
    return '“$name” सेव नहीं हो सका। फिर से कोशिश करें।';
  }

  @override
  String ownProgressionDeleteFailed(String name) {
    return '“$name” हटाया नहीं जा सका। फिर से कोशिश करें।';
  }

  @override
  String get ownProgressionDiscardTitle => 'अपने बदलाव खारिज करें?';

  @override
  String get ownProgressionDiscardBody => 'प्रोग्रेशन अभी सेव नहीं हुआ है।';

  @override
  String get ownProgressionDiscardChangesBody => 'आपके बदलाव अभी सेव नहीं हुए हैं।';

  @override
  String get smartDiscardBody => 'स्मार्ट प्लेलिस्ट अभी सेव नहीं हुई है।';

  @override
  String get ownProgressionKeepEditing => 'बदलना जारी रखें';

  @override
  String get ownProgressionDiscard => 'खारिज करें';

  @override
  String get mapKindOther => 'अन्य म्यूज़िक';

  @override
  String get mapKindContemporaryClassical => 'समकालीन क्लासिकल';

  @override
  String get mapKindModernClassical => 'आधुनिक क्लासिकल';

  @override
  String get mapKindRomanticClassical => 'रोमांटिक क्लासिकल';

  @override
  String mapKindStyleOfGenre(String style, String genre) {
    return '$style ($genre)';
  }

  @override
  String get genreBrass => 'ब्रास और मार्च';

  @override
  String get genreChildren => 'बच्चों का म्यूज़िक';

  @override
  String get genreFolk => 'फ़ोक, वर्ल्ड और कंट्री';

  @override
  String get genreFunk => 'फ़ंक और सोल';

  @override
  String get genreHipHop => 'हिप हॉप';

  @override
  String get genreStage => 'फ़िल्म, गेम और स्टेज';

  @override
  String get genreBlues => 'ब्लूज़';

  @override
  String get genreClassical => 'क्लासिकल';

  @override
  String get genreElectronic => 'इलेक्ट्रॉनिक';

  @override
  String get genreJazz => 'जैज़';

  @override
  String get genreLatin => 'लैटिन';

  @override
  String get genreNonMusic => 'बातचीत और आवाज़ें';

  @override
  String get genrePop => 'पॉप';

  @override
  String get genreReggae => 'रेगे';

  @override
  String get genreRock => 'रॉक';

  @override
  String mapKindLineStyle(String genre) {
    return '$genre का हिस्सा';
  }

  @override
  String get mapKindLineGenre => 'इस तरह के आपके सभी गाने';

  @override
  String get mapKindLineGenreRest => 'इस तरह के आपके बाकी गाने';

  @override
  String get mapKindLineOther => 'बिना स्टाइल वाले गाने और आवाज़ें';

  @override
  String get mapListIntro =>
      'शब्दों में मैप: हर तरह का म्यूज़िक अपने गानों के साथ, सबसे बड़ा पहले। एक तरह के गाने एक जैसे सुनाई देते हैं।';

  @override
  String get mapListIntroNoKinds => 'आपका कोई गाना अभी मैप पर नहीं है। वजह यह है:';

  @override
  String get mapListWalkLine => 'मोहल्लों को क्रम से चुनें; उनके गाने एक के बाद एक चलेंगे';

  @override
  String mapListKindMeta(String songs, String line) {
    return '$songs · $line';
  }

  @override
  String mapListPlayKind(String kind) {
    return '$kind चलाएँ';
  }

  @override
  String mapListShowAll(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'सभी $countString गाने दिखाएँ';
  }

  @override
  String mapListShowAllLabel(int count, String kind) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'सभी $countString गाने दिखाएँ, $kind';
  }

  @override
  String get mapListShowFewer => 'कम दिखाएँ';

  @override
  String mapListShowFewerLabel(String kind) {
    return 'कम दिखाएँ, $kind';
  }

  @override
  String get mapListNotYet => 'अभी मैप पर नहीं';

  @override
  String get mapListNotYetLine => 'विश्लेषण होते ही ये जुड़ जाएँगे';

  @override
  String get mapListFailed => 'विश्लेषण नहीं हो सका';

  @override
  String mapListFailedTitle(String name, int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name · $countString';
  }

  @override
  String get mapListFailedLine =>
      'Suzu पढ़ नहीं सका कि ये गाने कैसे सुनाई देते हैं, इसलिए ये मैप पर नहीं आ सकते। बाकी हर जगह ये चलते हैं।';

  @override
  String mapListMixes(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'लंबे मिक्स मैप पर नहीं हैं ($countString): एक फ़ाइल के गाने इतने अलग सुनाई देते हैं कि उन्हें जगह नहीं दी जा सकती।';
  }

  @override
  String mapKindPlayingFrom(String kind) {
    return 'म्यूज़िक मैप · $kind';
  }

  @override
  String get mapWalkPlayingFrom => 'मैप पर आपकी सैर';

  @override
  String shuffleSnackFromMapWalk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाने',
    );
    return 'मैप पर आपकी सैर के $_temp0';
  }

  @override
  String get homeMapTitle => 'आपके म्यूज़िक का मैप';

  @override
  String get homeMapLine =>
      'आपका म्यूज़िक एक छोटे शहर के रूप में। सुनने के लिए किसी मोहल्ले पर टैप करें।';

  @override
  String get homeMapNotYetLine => 'गानों का विश्लेषण होने पर शुरू होगा';

  @override
  String get mapTitle => 'म्यूज़िक मैप';

  @override
  String mapSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString गाने',
      one: '$countString गाना',
    );
    return '$_temp0';
  }

  @override
  String mapSmallSign(String kind, int count) {
    return '$kind $count';
  }

  @override
  String mapTownLabel(String songs) {
    return '$songs का मैप।';
  }

  @override
  String mapTownLabelWithList(String songs) {
    return '$songs का मैप। इन्हीं गानों की सूची के लिए “सूची के रूप में दिखाएँ” इस्तेमाल करें।';
  }

  @override
  String mapVisitLabel(String kind, String songs) {
    return '$kind, $songs। यहाँ जाएँ';
  }

  @override
  String mapVisitLabelOnWalk(String kind, String songs, int count, String numbers) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'पड़ाव', one: 'पड़ाव');
    return '$kind, $songs, आपकी सैर का $_temp0 $numbers। यहाँ जाएँ';
  }

  @override
  String mapTownWalkLabel(String town, String songs, int count) {
    return '$town $songs की सैर, $count पड़ाव।';
  }

  @override
  String get mapTapHint => 'किसी मोहल्ले में जाने के लिए उस पर टैप करें';

  @override
  String get mapWalkButton => 'मोहल्लों के बीच सैर करें';

  @override
  String get mapDrawHint => 'एक मोहल्ले से अगले तक रेखा खींचें। आप किसी पर वापस भी जा सकते हैं।';

  @override
  String get mapDrawScrollHint => 'एक मोहल्ले से अगले तक रेखा खींचें। दो उंगलियों से स्क्रॉल करें।';

  @override
  String get mapDrawChooseFromList => 'सूची से चुनें';

  @override
  String get mapDrawTooFewStops => 'कम से कम दो मोहल्लों से गुज़रें';

  @override
  String get mapWalkIntro =>
      'जिस क्रम में जाना है, उसी क्रम में मोहल्लों पर टैप करें। बाद में किसी पर वापस भी जा सकते हैं।';

  @override
  String get mapWalkNoStops => 'अभी कोई पड़ाव नहीं। नीचे किसी मोहल्ले पर टैप करें।';

  @override
  String mapWalkStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पड़ाव।',
      one: '$count पड़ाव। शुरू करने के लिए एक और जोड़ें।',
      zero: '2 या ज़्यादा पड़ाव जोड़ें।',
    );
    return '$_temp0';
  }

  @override
  String mapWalkMostStops(int count) {
    return '$count पड़ाव। एक सैर में इससे ज़्यादा नहीं हो सकते।';
  }

  @override
  String get mapWalkStopsLabel => 'क्रम में पड़ाव';

  @override
  String mapWalkRemoveStop(int number, String kind) {
    return 'पड़ाव $number, $kind हटाएँ';
  }

  @override
  String get mapWalkPlacesLabel => 'मोहल्ले: पड़ाव जोड़ने के लिए टैप करें';

  @override
  String mapWalkAddStop(String kind, String songs) {
    return '$kind जोड़ें, $songs';
  }

  @override
  String mapWalkAddLastStop(String kind) {
    return '$kind जोड़ें (यह पहले से आखिरी पड़ाव है)';
  }

  @override
  String get mapWalkCancel => 'रद्द करें';

  @override
  String get mapWalkStart => 'सैर शुरू करें';

  @override
  String mapWalkCardTitle(String songs, int count) {
    return 'आपकी सैर के रास्ते में $songs · $count पड़ाव';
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
  String get mapWalkClear => 'सैर हटाएँ';

  @override
  String get mapWalkSave => 'प्लेलिस्ट के रूप में सेव करें';

  @override
  String mapWalkSaveSubtitle(String songs) {
    return 'आपकी सैर के रास्ते के $songs इसी क्रम में जुड़ेंगे।';
  }

  @override
  String mapWalkName(String from, String to) {
    return '$from से $to तक सैर';
  }

  @override
  String mapWalkNameBack(String from) {
    return '$from से सैर और वापसी';
  }

  @override
  String mapWalkNameNumbered(String name, int number) {
    return '$name $number';
  }

  @override
  String get mapWalkCleared => 'सैर हटा दी गई';

  @override
  String mapNewsTitle(String names) {
    return 'आपके शहर में नया: $names';
  }

  @override
  String mapNewsTwo(String first, String second) {
    return '$first और $second';
  }

  @override
  String mapNewsThree(String first, String second, String third) {
    return '$first, $second और $third';
  }

  @override
  String mapNewsMore(String first, String second, int count) {
    return '$first, $second और $count और';
  }

  @override
  String mapNewsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इन स्टाइल के इतने गाने हो गए हैं कि इनके अपने मोहल्ले बन सकें।',
      one: 'इस स्टाइल के इतने गाने हो गए हैं कि उसका अपना मोहल्ला बन सके।',
    );
    return '$_temp0';
  }

  @override
  String get mapNewsOk => 'ठीक है';

  @override
  String get mapShowAsList => 'सूची के रूप में दिखाएँ';

  @override
  String get mapShowAsMap => 'मैप के रूप में दिखाएँ';

  @override
  String mapSoFar(int onMap, int total) {
    final intl.NumberFormat onMapNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String onMapString = onMapNumberFormat.format(onMap);
    final intl.NumberFormat totalNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'अब तक $totalString में से $onMapString गाने मैप पर हैं।';
  }

  @override
  String get mapOthersJoin => 'बाकी विश्लेषण होते ही जुड़ जाएँगे।';

  @override
  String get mapAiOffTitle => 'मैप को गानों का विश्लेषण चाहिए';

  @override
  String get mapAiOffText =>
      'Suzu हर गाने को उसकी आवाज़ के हिसाब से जगह देता है। इसके लिए गानों का विश्लेषण और सुझाव चाहिए, जो बंद है।';

  @override
  String get mapAiOffButton => 'गानों का विश्लेषण चालू करें';

  @override
  String get mapNoSongsTitle => 'मैप के लिए अभी कोई गाना नहीं';

  @override
  String get mapNoSongsText =>
      'लंबे मिक्स और जिन गानों का विश्लेषण नहीं हो सका, वे मैप पर नहीं हैं। “सूची के रूप में दिखाएँ” में वजह लिखी है।';

  @override
  String get mapEmptyTitle => 'गानों का विश्लेषण होने पर आपका मैप शुरू होगा';

  @override
  String get mapEmptyText => 'हर गाना पूरा होते ही मैप पर आ जाता है।';

  @override
  String mapEmptyTextWithStatus(String status) {
    return '$status। हर गाना पूरा होते ही मैप पर आ जाता है।';
  }

  @override
  String mapPlaySong(String title, String artist) {
    return '$title, $artist चलाएँ';
  }

  @override
  String mapMoreSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'और $countString';
  }

  @override
  String mapMoreSongsLabel(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'और $countString: सभी गाने सूची के रूप में दिखाएँ';
  }

  @override
  String get mapBackToTown => 'पूरे शहर पर वापस';

  @override
  String get mapBackInTown => 'पूरे शहर पर वापस आ गए';

  @override
  String mapInsideLabel(String kind, String songs) {
    return '$kind: $songs, सबसे ज़्यादा चले पहले';
  }

  @override
  String get songFileMenu => 'गाने की फ़ाइल के रूप में सेव करें…';

  @override
  String get songFileTitle => 'गाने की फ़ाइल के रूप में सेव करें';

  @override
  String songFileSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get songFileEditedWord => 'बदला हुआ';

  @override
  String get songFileName => 'फ़ाइल का नाम';

  @override
  String get songFileNameEmpty => 'कोई फ़ाइल नाम लिखें।';

  @override
  String songFileNameSign(String sign) {
    return '“$sign”';
  }

  @override
  String songFileNameSignAnd(String signs, String sign) {
    return '$signs और $sign';
  }

  @override
  String songFileNameSigns(String signs) {
    return '$signs हटाएँ। फ़ाइल के नाम में / \\ : * ? \" < > | नहीं हो सकते';
  }

  @override
  String songFileNameTooLong(int count) {
    return 'फ़ाइल का नाम ज़्यादा से ज़्यादा $count अक्षरों का हो सकता है।';
  }

  @override
  String songFileNameTaken(String file, String folder) {
    return '$folder में “$file” नाम की फ़ाइल पहले से है।';
  }

  @override
  String songFileUseName(String name) {
    return '“$name” इस्तेमाल करें';
  }

  @override
  String get songFileInsideNote => 'जैसा आप अभी सुन रहे हैं। असली गाना जैसा है वैसा रहता है।';

  @override
  String songFileInsideChanged(String sound) {
    return '$sound, बदला हुआ';
  }

  @override
  String songFileInsideEffects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count इफ़ेक्ट',
      one: '$count इफ़ेक्ट',
    );
    return '$_temp0';
  }

  @override
  String songFileInsideSpeed(String speed) {
    return 'स्पीड $speed';
  }

  @override
  String songFileInsidePitch(String pitch) {
    return 'पिच $pitch';
  }

  @override
  String get songFileEqualizer => 'अपना इक्वलाइज़र भी जोड़ें';

  @override
  String get songFileEqualizerNote =>
      'आपकी इक्वलाइज़र सेटिंग नई गाने की फ़ाइल की आवाज़ में पक्की कर देता है। आपका असली गाना जैसा है वैसा रहता है।';

  @override
  String get songFileEqualizerOff => 'आपका इक्वलाइज़र बंद है, इसलिए जोड़ने के लिए कुछ नहीं है।';

  @override
  String songFileFolderLabel(String folder) {
    return 'फ़ोल्डर: $folder। दूसरा फ़ोल्डर चुनें';
  }

  @override
  String get songFileFolderInLibrary => 'आपकी लाइब्रेरी में बाकी गानों के साथ दिखेगा';

  @override
  String get songFileFolderOutside =>
      'Suzu इस फ़ोल्डर में नहीं खोजता, इसलिए फ़ाइल आपकी लाइब्रेरी में नहीं दिखेगी';

  @override
  String songFileSize(String size) {
    return 'लगभग $size';
  }

  @override
  String songFileSizeNote(String kind, String free) {
    return '$kind · $free खाली';
  }

  @override
  String songFileKind(String type, int kbps) {
    return '$type, $kbps kbps';
  }

  @override
  String songFileKindLossless(String type) {
    return '$type, लॉसलेस';
  }

  @override
  String get songFileCancel => 'रद्द करें';

  @override
  String get songFileSave => 'सेव करें';

  @override
  String get songFileSavingTitle => 'गाने की फ़ाइल सेव हो रही है';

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
      'आप इसे बंद कर सकते हैं या Suzu से बाहर जा सकते हैं। यह चलता रहेगा, और आपकी सूचनाएँ बताएँगी कि कितना हुआ।';

  @override
  String get songFileSavingNoteQuiet =>
      'आप इसे बंद कर सकते हैं या Suzu से बाहर जा सकते हैं। यह चलता रहेगा।';

  @override
  String get songFileGoesOn => 'सेव होना जारी है। आपकी सूचनाएँ बताती हैं कि कितना हुआ।';

  @override
  String get songFileGoesOnQuiet => 'सेव होना जारी है।';

  @override
  String songFileStopped(String file) {
    return '“$file” सेव करना रोका गया। कुछ भी पीछे नहीं छूटा।';
  }

  @override
  String get songFileSavedTitle => 'सेव हो गया';

  @override
  String songFileSavedName(String file) {
    return '“$file” सेव हो गई';
  }

  @override
  String songFileSavedInLibrary(String folder, String size) {
    return '$folder में · $size। यह अब बाकी गानों के साथ आपकी लाइब्रेरी में है।';
  }

  @override
  String songFileSavedOutside(String folder, String size) {
    return '$folder में · $size। Suzu उस फ़ोल्डर में नहीं खोजता, इसलिए यह आपकी लाइब्रेरी में नहीं है। इसे Files ऐप से खोलें।';
  }

  @override
  String get songFileSavedEffectsNote =>
      'आपके इफ़ेक्ट अब भी चालू हैं। “चलाएँ” दबाने पर वे बंद हो जाते हैं, ताकि आप फ़ाइल वैसी सुनें जैसी सेव हुई।';

  @override
  String get songFileSavedEffectsEqualizerNote =>
      'आपके इफ़ेक्ट और इक्वलाइज़र अब भी चालू हैं। “चलाएँ” दबाने पर वे बंद हो जाते हैं, ताकि आप फ़ाइल वैसी सुनें जैसी सेव हुई।';

  @override
  String get songFileSavedEqualizerNote =>
      'आपका इक्वलाइज़र अब भी चालू है। “चलाएँ” दबाने पर वह बंद हो जाता है, ताकि आप फ़ाइल वैसी सुनें जैसी सेव हुई।';

  @override
  String get songFileDone => 'हो गया';

  @override
  String songFileSavedMessage(String file) {
    return '“$file” सेव हुई';
  }

  @override
  String songFileSavedOutsideMessage(String file, String folder) {
    return '“$file” $folder में सेव हुई';
  }

  @override
  String get songFileEffectsOff => 'इफ़ेक्ट बंद, ताकि आप फ़ाइल वैसी सुनें जैसी सेव हुई';

  @override
  String get songFilePlayEffectsEqualizerOff =>
      'इफ़ेक्ट और इक्वलाइज़र बंद, ताकि आप फ़ाइल वैसी सुनें जैसी सेव हुई';

  @override
  String get songFilePlayEqualizerOff => 'इक्वलाइज़र बंद, ताकि आप फ़ाइल वैसी सुनें जैसी सेव हुई';

  @override
  String get songFilePlaySpeedPitchNormal =>
      'सामान्य स्पीड और पिच, ताकि आप फ़ाइल वैसी सुनें जैसी सेव हुई';

  @override
  String get songFilePlaySpeedPitchEqualizerOff =>
      'इक्वलाइज़र बंद, सामान्य स्पीड और पिच, ताकि आप फ़ाइल वैसी सुनें जैसी सेव हुई';

  @override
  String get songFileNoRoomTitle => 'काफ़ी जगह नहीं है';

  @override
  String songFileNoRoom(String size, String free) {
    return 'फ़ाइल को लगभग $size चाहिए, और आपके फ़ोन में $free खाली है। कुछ जगह खाली करें, फिर दोबारा कोशिश करें।';
  }

  @override
  String get songFileFailedTitle => 'फ़ाइल सेव नहीं हो सकी';

  @override
  String songFileFailed(String file, String title) {
    return '“$file” सेव करते समय कुछ गड़बड़ हुई। कुछ भी पीछे नहीं छूटा, और “$title” पहले जैसा है।';
  }

  @override
  String songFileFailedMessage(String file) {
    return '“$file” सेव नहीं हो सकी';
  }

  @override
  String get songFileTryAgain => 'फिर से कोशिश करें';

  @override
  String songFileMegabytes(String amount) {
    return '$amount MB';
  }

  @override
  String get songFileChooseFolder => 'फ़ोल्डर चुनें';

  @override
  String get songFileChooseFolderNote => 'इस फ़ोन पर, सेव करने से पहले कोई फ़ोल्डर चुनें।';

  @override
  String get songFileOtherSave =>
      'कोई और गाना सेव हो रहा है। वह पूरा होने पर आप इसे सेव कर सकते हैं।';

  @override
  String songFileKindNotSupported(String type) {
    return '$type गाने नई फ़ाइल के रूप में सेव नहीं हो सकते।';
  }

  @override
  String get songFileSongNotSupported => 'यह गाना नई फ़ाइल के रूप में सेव नहीं हो सकता।';

  @override
  String get songFileNameHidden => 'फ़ाइल का नाम डॉट से शुरू नहीं हो सकता।';

  @override
  String get songFileNameTooManyBytes => 'यह नाम फ़ाइल के लिए बहुत लंबा है। इसे छोटा करें।';

  @override
  String get songFileNoRoomLeft =>
      'फ़ाइल के लिए काफ़ी खाली जगह नहीं है। कुछ जगह खाली करें, फिर दोबारा कोशिश करें।';

  @override
  String songFileFolderGone(String folder) {
    return 'Suzu अब उस फ़ोल्डर का इस्तेमाल नहीं कर सकता, इसलिए कुछ सेव नहीं हुआ। फिर से कोशिश करें पर टैप करें, फिर $folder में सेव करें या कोई दूसरा फ़ोल्डर चुनें।';
  }

  @override
  String songFileSongUnreadable(String title) {
    return '“$title” पढ़ा नहीं जा सकता। देखें कि उसकी फ़ाइल अब भी आपके फ़ोन में है।';
  }

  @override
  String songFileInterrupted(String file) {
    return '“$file” सेव होने से पहले ऐप बंद हो गया। इसे फिर से सेव करें।';
  }

  @override
  String get songFileTooLarge =>
      'नई फ़ाइल इस स्टोरेज के लिए बहुत बड़ी होगी। किसी दूसरे स्टोरेज पर फ़ोल्डर चुनें।';

  @override
  String get songFileTooLongForM4a => 'यह गाना M4A के रूप में सेव करने के लिए बहुत लंबा है।';

  @override
  String songFileSavedFolderUnknown(String size) {
    return 'इसका आकार $size है। यह आपके चुने फ़ोल्डर में मिलेगी।';
  }

  @override
  String get songFileRowNote => 'इस साउंड के साथ नई फ़ाइल। गाना जैसा है वैसा रहता है।';

  @override
  String get songFileRowNothingSet => 'पहले कोई इफ़ेक्ट, स्पीड या पिच सेट करें।';

  @override
  String get songFileRowEffectsOff => 'इफ़ेक्ट बंद हैं। पहले उन्हें चालू करें।';

  @override
  String songFileJobTitle(String file) {
    return '“$file” सेव हो रही है';
  }

  @override
  String songFileJobPercent(int percent) {
    return '$percent% · इसे बंद करने पर भी चलता रहता है';
  }

  @override
  String get songFileJobNote => 'इसे बंद करने पर भी चलता रहता है';

  @override
  String get backupHoldsNotes => 'गानों पर नोट';

  @override
  String backupNotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count नोट',
      one: '$count नोट',
      zero: 'कोई नहीं',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreWarningStrongWithNotes =>
      'यह आपकी मौजूदा प्लेलिस्ट, पसंदीदा, रेटिंग, नोट, टैग सुधार, सेटिंग, EQ & FX के अपने साउंड और अपने कॉर्ड प्रोग्रेशन को बदल देगा।';

  @override
  String get backupResultsConfirmTitle => 'अपने कंप्यूटर के नतीजे जोड़ें?';

  @override
  String get backupResultsPromiseTitle => 'और कुछ नहीं बदलता';

  @override
  String get backupResultsPromiseBody =>
      'Suzu इन्हें उन गानों में जोड़ता है जिनमें ये अभी नहीं हैं। आपकी प्लेलिस्ट, पसंदीदा, रेटिंग, नोट, टैग सुधार, सेटिंग और म्यूज़िक फ़ाइलें जैसी हैं वैसी ही रहती हैं।';

  @override
  String get backupResultsAddAction => 'जोड़ें';

  @override
  String get backupResultsAdding => 'जोड़ा जा रहा है…';

  @override
  String backupResultsAddedBothSnack(int analysisCount, int chordsCount) {
    String _temp0 = intl.Intl.pluralLogic(
      analysisCount,
      locale: localeName,
      other: '$analysisCount गानों',
      one: '$analysisCount गाने',
    );
    String _temp1 = intl.Intl.pluralLogic(
      chordsCount,
      locale: localeName,
      other: '$chordsCount गानों',
      one: '$chordsCount गाने',
    );
    return '$_temp0 में गानों का विश्लेषण और $_temp1 में कॉर्ड जोड़े गए';
  }

  @override
  String backupResultsAddedAnalysisSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों',
      one: '$count गाने',
    );
    return '$_temp0 में गानों का विश्लेषण जोड़ा गया';
  }

  @override
  String backupResultsAddedChordsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों',
      one: '$count गाने',
    );
    return '$_temp0 में कॉर्ड जोड़े गए';
  }

  @override
  String get backupResultsNothingToAddSnack =>
      'जोड़ने के लिए कुछ नहीं। इस फ़ोन के किसी गाने को इन नतीजों की ज़रूरत नहीं है।';

  @override
  String get memoriesTitle => 'यादें';

  @override
  String get memoriesMonths => 'महीने, सबसे नया पहले। पुराने देखने के लिए स्वाइप करें';

  @override
  String get memoriesWeeks => 'हफ़्ते, सबसे नया पहले। पुराने देखने के लिए स्वाइप करें';

  @override
  String get memoriesThisWeek => 'इस हफ़्ते';

  @override
  String get memoriesLastWeek => 'पिछले हफ़्ते';

  @override
  String memoriesDates(String first, String last) {
    return '$first – $last';
  }

  @override
  String memoriesHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours घंटे',
      one: '$hours घंटा',
    );
    return '$_temp0';
  }

  @override
  String memoriesMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes मिनट',
      one: '$minutes मिनट',
    );
    return '$_temp0';
  }

  @override
  String memoriesSoFar(String time) {
    return 'अब तक · $time';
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
      other: 'सबसे ज़्यादा चला · $count बार',
      two: 'सबसे ज़्यादा चला · $count बार',
      one: 'सबसे ज़्यादा चला · $count बार',
    );
    return '$_temp0';
  }

  @override
  String memoriesPlayedOnDay(int count, String day, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$day को आपने $title $count बार चलाया।',
      two: '$day को आपने $title $count बार चलाया।',
      one: '$day को आपने $title $count बार चलाया।',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstHeard(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने पहली बार सुने',
      one: '$count गाना पहली बार सुना',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu के साथ आपका पहला हफ़्ता: $count गाने पहली बार सुने',
      one: 'Suzu के साथ आपका पहला हफ़्ता: $count गाना पहली बार सुना',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu के साथ आपका पहला महीना: $count गाने पहली बार सुने',
      one: 'Suzu के साथ आपका पहला महीना: $count गाना पहली बार सुना',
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
  String get memoriesSongsGone => 'तब आपने जो गाने चलाए थे, वे अब इस फ़ोन पर नहीं हैं।';

  @override
  String get memoriesYearAgo => 'एक साल पहले आज के दिन';

  @override
  String memoriesYearAgoPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'उस दिन आपने इसे $count बार चलाया।',
      two: 'उस दिन आपने इसे $count बार चलाया।',
      one: 'उस दिन आपने इसे $count बार चलाया।',
    );
    return '$_temp0';
  }

  @override
  String get memoriesEmptyTitle => 'आपकी यादें यहीं से शुरू होती हैं';

  @override
  String get memoriesEmptyText =>
      'जैसे-जैसे आप सुनते हैं, Suzu आपके लिए हर महीना संजोता है: सबसे ज़्यादा चला गाना, बार-बार सुना गया गाना और पहली बार सुने गए गाने।';

  @override
  String get memoriesWeeksNote => 'हर महीने के खत्म होने पर उसका अपना पेज बनता है।';

  @override
  String get songNoteAdd => 'नोट जोड़ें';

  @override
  String get songNoteChange => 'नोट बदलें';

  @override
  String get songNoteField => 'आपका नोट';

  @override
  String get songNoteHint => 'आप कहाँ थे, किसके साथ थे…';

  @override
  String get songNoteHelp => 'इसे सिर्फ़ आप देखते हैं। यह गाना फिर चलने पर यह हल्के से दिखता है।';

  @override
  String songNoteHelpWritten(String date) {
    return '$date को लिखा गया। शब्द बदलने पर भी यही तारीख रहती है।';
  }

  @override
  String songNoteCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get songNoteEmpty => 'पहले कुछ शब्द लिखें।';

  @override
  String get songNoteCancel => 'रद्द करें';

  @override
  String get songNoteSave => 'सेव करें';

  @override
  String get songNoteDelete => 'हटाएँ';

  @override
  String get songNoteSaved => 'नोट सेव किया गया';

  @override
  String get songNoteChanged => 'नोट बदला गया';

  @override
  String get songNoteDeleted => 'नोट हटाया गया';

  @override
  String get songNoteAddHint => 'इस गाने के बारे में कुछ शब्द। इसे सिर्फ़ आप देखते हैं।';

  @override
  String songNoteWithDate(String date) {
    return 'आपका नोट · $date';
  }

  @override
  String songNoteQuoted(String words) {
    return '“$words”';
  }

  @override
  String get songNoteCardChange => 'बदलें';

  @override
  String get songNoteDeleteLabel => 'नोट हटाएँ';

  @override
  String get yourNotesTitle => 'आपके नोट';

  @override
  String yourNotesPlay(String title, String words) {
    return '$title चलाएँ। आपका नोट: $words';
  }

  @override
  String yourNotesChange(String title) {
    return '$title पर नोट बदलें';
  }

  @override
  String get yourNotesAdd => 'चल रहे गाने पर नोट जोड़ें';

  @override
  String get yourNotesHint =>
      'आप कहाँ थे या किसके साथ थे, इस पर कुछ शब्द। इसे सिर्फ़ आप देखते हैं।';

  @override
  String songNotePlaying(String words, String date) {
    return 'आपका नोट: $words। $date को लिखा गया। इसे बदलें';
  }

  @override
  String get deskTitle => 'डेस्क पर Suzu';

  @override
  String get deskClose => '“डेस्क पर Suzu” बंद करें';

  @override
  String get deskNight => 'रात: अँधेरा और मद्धिम';

  @override
  String get deskChooseScene => 'दृश्य चुनें';

  @override
  String deskSceneOf(int n, int count) {
    return '$count में से दृश्य $n';
  }

  @override
  String get deskSwipeHint => 'दूसरे दृश्य के लिए बगल में स्वाइप करें';

  @override
  String get deskScenes => 'दृश्य';

  @override
  String get deskDimAtNight => 'रात में रोशनी कम करें';

  @override
  String deskDimAtNightHint(String from, String to) {
    return '$from से $to तक दृश्य अँधेरा और मद्धिम हो जाता है।';
  }

  @override
  String get deskStaysOnNote =>
      'यह खुला रहने तक स्क्रीन चालू रहती है, इसलिए चार्जर लगाना बेहतर है।';

  @override
  String get deskSceneRecord => 'रिकॉर्ड प्लेयर';

  @override
  String get deskSceneCassette => 'कैसेट डेक';

  @override
  String get deskSceneRadio => 'पुराना रेडियो';

  @override
  String get deskSceneComputer => 'कंप्यूटर, 1990 का दशक';

  @override
  String get deskSceneNeon => 'नियॉन रात';

  @override
  String get deskSceneCalm => 'शांत';

  @override
  String get deskPlaying => 'चल रहा है';

  @override
  String get deskPaused => 'रुका हुआ';

  @override
  String get deskRadioOffOn => 'बंद · चालू';

  @override
  String get deskRadioTune => 'ट्यून';

  @override
  String get deskStartStop => 'शुरू · बंद';

  @override
  String backupSizeGb(String gigabytes) {
    return '$gigabytes GB';
  }

  @override
  String get fullBackupSwitch => 'अपने गाने शामिल करें';

  @override
  String fullBackupSwitchSubtitle(String size) {
    return '“अभी बैकअप लें” से आपकी लाइब्रेरी का हर गाना भी उसके फ़ोल्डरों के साथ सेव होता है। लगभग $size। अपने-आप होने वाले बैकअप में गाने कभी शामिल नहीं होते।';
  }

  @override
  String get fullBackupMusicCopied =>
      'आपके गाने और उनकी लिरिक्स फ़ाइलें (.lrc) बैकअप में कॉपी होती हैं। आपके फ़ोन की फ़ाइलें जैसी हैं वैसी ही रहती हैं। रीस्टोर करने पर लिरिक्स फ़ाइलें सिर्फ़ Music और Download में वापस आती हैं।';

  @override
  String get fullBackupRunningTitle => 'आपके गानों का बैकअप हो रहा है';

  @override
  String fullBackupRunningBody(int done, int total, int percent) {
    return '$total में से $done गाने · $percent%। आप ऐप बंद कर सकते हैं।';
  }

  @override
  String fullBackupSavedSnack(int count, String folder, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गानों',
      one: '$count गाने',
    );
    return '$_temp0 के साथ $folder/$fileName में बैकअप हो गया';
  }

  @override
  String fullBackupLeftOutTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने उसमें नहीं हैं',
      one: '$count गाना उसमें नहीं है',
    );
    return 'बैकअप सेव हो गया, लेकिन $_temp0';
  }

  @override
  String fullBackupLeftOutBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu ये गाने नहीं पढ़ सका। इन्हें अपने फ़ोन से न हटाएँ।',
      one: 'Suzu यह गाना नहीं पढ़ सका। इसे अपने फ़ोन से न हटाएँ।',
    );
    return '$_temp0';
  }

  @override
  String get fullBackupNoRoomTitle => 'काफ़ी जगह नहीं है';

  @override
  String fullBackupNoRoomBody(String needed, String folder, String free) {
    return 'बैकअप को $needed चाहिए। $folder में $free खाली है। कुछ भी सेव नहीं हुआ।';
  }

  @override
  String fullBackupNoRoomUnknownBody(String needed, String folder) {
    return 'बैकअप को $needed चाहिए। $folder में इससे कम जगह खाली है। कुछ भी सेव नहीं हुआ।';
  }

  @override
  String get fullBackupCardLimitTitle => 'इस SD कार्ड पर इतनी बड़ी फ़ाइल नहीं रखी जा सकती';

  @override
  String fullBackupCardLimitBody(String needed) {
    return 'इसका फ़ॉर्मैट 4 GB तक की फ़ाइलें ही रख सकता है; इस बैकअप को $needed चाहिए। अपने फ़ोन पर कोई फ़ोल्डर चुनें।';
  }

  @override
  String get fullBackupFailedTitle => 'गानों वाला बैकअप नहीं हो सका';

  @override
  String get fullBackupFailedBody => 'आपके पहले के बैकअप और आपके गाने ठीक हैं।';

  @override
  String fullBackupFolderGoneBody(String folder) {
    return 'Suzu $folder में सेव नहीं कर पा रहा। हो सकता है फ़ोल्डर हटा दिया गया हो, या SD कार्ड निकाल लिया गया हो। आपके गाने ठीक हैं।';
  }

  @override
  String get fullBackupNoSongReadableBody =>
      'Suzu आपका कोई भी गाना नहीं पढ़ सका, इसलिए कुछ भी सेव नहीं हुआ। अगर गाने SD कार्ड पर हैं, तो देखें कि वह आपके फ़ोन में लगा है।';

  @override
  String get fullBackupCutOffTitle => 'गानों वाला बैकअप बीच में रुक गया';

  @override
  String get fullBackupCutOffBody => 'इसे दोबारा बनाएँ।';

  @override
  String get fullBackupCutOffSnack => 'गानों वाला बैकअप बीच में रुक गया। इसे दोबारा बनाएँ।';

  @override
  String get fullBackupStoppedSnack => 'बैकअप रोक दिया गया। कुछ भी सेव नहीं हुआ।';

  @override
  String get fullBackupNoSongsSnack => 'अभी बैकअप के लिए कोई गाना नहीं है। आपकी लाइब्रेरी खाली है।';

  @override
  String get fullBackupShow => 'दिखाएँ';

  @override
  String fullBackupRowTitle(String when) {
    return '$when · गानों के साथ';
  }

  @override
  String songRestoreConfirmSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने',
      one: '$count गाना',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmAdded(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने आपके फ़ोन में जुड़ेंगे ($size)।',
      one: '$count गाना आपके फ़ोन में जुड़ेगा ($size)।',
      zero: 'आपके फ़ोन में कोई गाना नहीं जुड़ेगा।',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने पहले से यहाँ हैं।',
      one: '$count गाना पहले से यहाँ है।',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmInTheWay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count गानों की जगह पर कोई और फ़ाइल है। वे फ़ाइलें वहीं रहेंगी, और ये गाने छोड़ दिए जाएँगे।',
      one: '$count गाने की जगह पर कोई और फ़ाइल है। वह फ़ाइल वहीं रहेगी, और गाना छोड़ दिया जाएगा।',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmToMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count गाने Music फ़ोल्डर में जाएँगे, क्योंकि Android ऐप को उनके पुराने फ़ोल्डर में लिखने नहीं देता।',
      one:
          '$count गाना Music फ़ोल्डर में जाएगा, क्योंकि Android ऐप को उसके पुराने फ़ोल्डर में लिखने नहीं देता।',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNotRestorable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने रीस्टोर नहीं हो सकते: वे खराब हैं, या गाने नहीं हैं।',
      one: '$count गाना रीस्टोर नहीं हो सकता: वह खराब है, या गाना नहीं है।',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNeverInBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count और गाने बैकअप में नहीं हैं: बैकअप बनाते समय Suzu उन्हें नहीं पढ़ सका था।',
      one: '$count और गाना बैकअप में नहीं है: बैकअप बनाते समय Suzu उसे नहीं पढ़ सका था।',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreConfirmDamagedParts =>
      'इस बैकअप का एक हिस्सा खराब है, इसलिए हो सकता है इसमें मौजूद गानों का विश्लेषण या कॉर्ड वापस न आएँ।';

  @override
  String get songRestoreWarningRest =>
      'आपकी कोई भी म्यूज़िक फ़ाइल बदली या हटाई नहीं जाती। ऐप पहले मौजूदा हालत का बैकअप लेता है, ताकि आप वापस जा सकें।';

  @override
  String get songRestoreOldAndroidBody =>
      'यह Android वर्शन Suzu को गाने जोड़ने नहीं देता। पहले फ़ाइल को अपने Music फ़ोल्डर में अनज़िप करें, फिर यहाँ रीस्टोर करें।';

  @override
  String get songRestoreCloudTitle => 'पहले यह फ़ाइल अपने फ़ोन में सेव करें';

  @override
  String get songRestoreCloudBody => 'Suzu गानों वाला बैकअप सीधे क्लाउड ऐप से नहीं पढ़ सकता।';

  @override
  String get songRestoreAccessTitle => 'Suzu को पहले म्यूज़िक ऐक्सेस चाहिए';

  @override
  String get songRestoreAccessBody =>
      'तब वह देख सकेगा कि इस बैकअप के कौन-से गाने पहले से आपके फ़ोन पर हैं।';

  @override
  String get songRestoreNoRoomTitle => 'गानों के लिए काफ़ी जगह नहीं है';

  @override
  String songRestoreNoRoomBody(String needed, String free) {
    return 'गानों को $needed चाहिए; आपके फ़ोन में $free खाली है।';
  }

  @override
  String songRestoreNoRoomUnknownBody(String needed) {
    return 'गानों को $needed चाहिए; आपके फ़ोन में इससे कम जगह खाली है।';
  }

  @override
  String get songRestoreWithoutSongs => 'गानों के बिना रीस्टोर करें';

  @override
  String get songRestoreBusySnack =>
      'बैकअप या रीस्टोर अभी चल रहा है। पूरा होने पर फिर से कोशिश करें।';

  @override
  String get songRestoreRunningTitle => 'आपके गाने वापस लाए जा रहे हैं';

  @override
  String songRestoreRunningBody(int done, int total) {
    return '$total में से $done';
  }

  @override
  String get songRestoreCheckingBody => 'Suzu देख रहा है कि कौन-से गाने यहाँ हैं।';

  @override
  String get songRestoreRunningNote =>
      'आप इसे बंद कर सकते हैं या ऐप से बाहर जा सकते हैं। Suzu काम जारी रखता है।';

  @override
  String get songRestoreFinishingTitle => 'आपकी प्लेलिस्ट रीस्टोर हो रही हैं…';

  @override
  String get songRestoreFinishingNote => 'इसमें एक मिनट लग सकता है। Suzu को खुला रखें।';

  @override
  String get songRestoreStoppedSnack =>
      'रीस्टोर रोक दिया गया। अब तक जोड़े गए गाने आपके फ़ोन में रहेंगे।';

  @override
  String get songRestoreStoppedNothingSnack => 'रीस्टोर रोक दिया गया। कुछ नहीं बदला गया।';

  @override
  String get songRestoreFileGoneTitle => 'Suzu अब बैकअप नहीं पढ़ पा रहा';

  @override
  String get songRestoreFileGoneBody =>
      'हो सकता है उसे कहीं और ले जाया गया हो या हटा दिया गया हो, या SD कार्ड निकाल लिया गया हो।';

  @override
  String get songRestoreCutOffTitle => 'रीस्टोर बीच में रुक गया';

  @override
  String get songRestoreCutOffBody => 'सभी गाने वापस आने से पहले Android ने Suzu बंद कर दिया।';

  @override
  String get songRestoreFailedTitle => 'Suzu सभी गाने वापस नहीं ला सका';

  @override
  String get songRestoreFailedBody => 'गाने कॉपी करते समय कुछ गड़बड़ हो गई।';

  @override
  String get songRestoreFilledUpBody => 'आपका फ़ोन अब भर गया है। पहले कुछ जगह खाली करें।';

  @override
  String songRestoreAddedStay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count गाने जोड़े गए और वे आपके फ़ोन में रहेंगे।',
      one: '$count गाना जोड़ा गया और वह आपके फ़ोन में रहेगा।',
    );
    return '$_temp0';
  }

  @override
  String get songRestorePlaylistsSafeTitle => 'आपकी प्लेलिस्ट नहीं बदली गईं';

  @override
  String get songRestoreAgainBody =>
      'आगे बढ़ने के लिए यह बैकअप दोबारा रीस्टोर करें। जो गाने पहले से यहाँ हैं, वे छोड़ दिए जाते हैं।';

  @override
  String get songRestoreWaitTitle => 'आपके गाने वापस आ गए हैं। प्लेलिस्ट भी रीस्टोर करें?';

  @override
  String songRestoreWaitFrom(String when) {
    return '$when के बैकअप से';
  }

  @override
  String get songRestoreNotNow => 'अभी नहीं';

  @override
  String get songRestoreNotNowNote =>
      '“अभी नहीं” चुनने पर भी आप बाद में बैकअप दोबारा खोल सकते हैं।';

  @override
  String songRestoreMissingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu को रीस्टोर किए गए गानों में से $count गाने अभी नहीं मिल रहे',
      one: 'Suzu को रीस्टोर किए गए गानों में से $count गाना अभी नहीं मिल रहा',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreMissingBody => 'आपकी प्लेलिस्ट नहीं बदली गईं।';

  @override
  String get songRestoreMissingNote =>
      'Android को नए गाने सूची में दिखाने में थोड़ा और समय लग सकता है। अगर आपने उन्हें हटा दिया है, तो “फिर भी रीस्टोर करें” पर टैप करें।';

  @override
  String get songRestoreAnyway => 'फिर भी रीस्टोर करें';

  @override
  String get songRestoreNotFinishedTitle => 'आपके गाने वापस आ गए हैं। आपकी प्लेलिस्ट नहीं बदली गईं';

  @override
  String get songRestoreNoAccessReason =>
      'Suzu को आपका म्यूज़िक देखने की अनुमति नहीं है। आगे बढ़ने के लिए म्यूज़िक ऐक्सेस की अनुमति दें।';

  @override
  String get songRestoreScanReason => 'Suzu आपके फ़ोन के म्यूज़िक की जाँच नहीं कर सका।';

  @override
  String get songRestoreUnreadableReason =>
      'Suzu अपनी रखी हुई प्लेलिस्ट नहीं पढ़ सका। अगर दोबारा कोशिश करने से काम न बने, तो बैकअप फिर से खोलें। जो गाने पहले से यहाँ हैं, वे छोड़ दिए जाते हैं।';

  @override
  String get songRestoreNotSavedReason =>
      'Suzu प्लेलिस्ट सेव नहीं कर सका। हो सकता है आपका फ़ोन भर गया हो।';

  @override
  String get songRestoreStillThereNote =>
      'प्लेलिस्ट तैयार रखी जाती हैं। जब आप “बैकअप से रीस्टोर करें” खोलेंगे, तो Suzu फिर पूछेगा।';

  @override
  String get songRestoreLater => 'बाद में';

  @override
  String songRestoreDoneFrom(String when) {
    return '$when के बैकअप से';
  }

  @override
  String get songRestoreSongsRow => 'गाने';

  @override
  String songRestoreSongsAdded(int count, int here) {
    return '$count जोड़े गए, $here पहले से यहाँ';
  }

  @override
  String get songRestoreFilesNotChanged => 'आपकी कोई भी म्यूज़िक फ़ाइल नहीं बदली गई।';

  @override
  String get songRestoreLeftOutHeader => 'छोड़े गए';

  @override
  String get songRestoreReasonDamaged => 'यह बैकअप में खराब है';

  @override
  String get songRestoreReasonNeverInBackup => 'बैकअप बनाते समय Suzu इसे नहीं पढ़ सका था';

  @override
  String get songRestoreReasonNoSong => 'यह गाना नहीं है';

  @override
  String get songRestoreReasonNotSupported => 'Suzu का यह वर्शन इसे रीस्टोर नहीं कर सकता';

  @override
  String get songRestoreReasonInTheWay => 'इसकी जगह पर कोई और फ़ाइल है';

  @override
  String get songRestoreReasonWriteFailed => 'Android ने इसे सेव नहीं किया';

  @override
  String get songRestoreReasonNotFound => 'Suzu को यह आपके फ़ोन पर नहीं मिला';

  @override
  String get songRestoreFoldersHeader => 'चालू किए गए फ़ोल्डर';

  @override
  String songRestoreFoldersBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'रीस्टोर किए गए गाने इन फ़ोल्डरों में हैं, इसलिए Suzu अब इनका म्यूज़िक दिखाता है।',
      one: 'रीस्टोर किए गए गाने इस फ़ोल्डर में हैं, इसलिए Suzu अब इसका म्यूज़िक दिखाता है।',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreFolderWasOff => 'आपने यह फ़ोल्डर बंद किया था। यह फिर से चालू है।';

  @override
  String get songRestoreMovedHeader => 'अब Music फ़ोल्डर में';

  @override
  String songRestoreMovedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Android ऐप को इन गानों के पुराने फ़ोल्डर में लिखने नहीं देता।',
      one: 'Android ऐप को इस गाने के पुराने फ़ोल्डर में लिखने नहीं देता।',
    );
    return '$_temp0';
  }

  @override
  String songRestoreHiddenNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count गाने आपके फ़ोन में हैं, लेकिन लाइब्रेरी में नहीं: Android उनके फ़ोल्डर को म्यूज़िक नहीं मानता (जैसे Ringtones)।',
      one:
          '$count गाना आपके फ़ोन में है, लेकिन लाइब्रेरी में नहीं: Android उसके फ़ोल्डर को म्यूज़िक नहीं मानता (जैसे Ringtones)।',
    );
    return '$_temp0';
  }

  @override
  String songRestoreFolderOffNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count गाने ऐसे फ़ोल्डरों में हैं जिन्हें आपने बंद किया था, इसलिए वे आपकी लाइब्रेरी में नहीं हैं। आप इसे सेटिंग › म्यूज़िक फ़ोल्डर में बदल सकते हैं।',
      one:
          '$count गाना ऐसे फ़ोल्डर में है जिसे आपने बंद किया था, इसलिए वह आपकी लाइब्रेरी में नहीं है। आप इसे सेटिंग › म्यूज़िक फ़ोल्डर में बदल सकते हैं।',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreUndoneSnack => 'सब पहले जैसा हो गया। जोड़े गए गाने आपके फ़ोन में रहेंगे।';

  @override
  String chordProgressionKeyUnsure(String key) {
    return 'वही कॉर्ड दोहराए जाते हैं, लेकिन सभी गाने के स्केल $key में नहीं बैठते। हो सकता है स्केल गलत हो, इसलिए संख्याएँ भी गलत हो सकती हैं।';
  }

  @override
  String progressionsPageAlso(String numbers) {
    return '$numbers भी';
  }

  @override
  String get playbackKeepQueue => 'कतार याद रखें';

  @override
  String get playbackKeepQueueSubtitle =>
      'Suzu बंद करने या फ़ोन रीस्टार्ट करने पर अगली बार आपका गाना और कतार वहीं मिलेंगे, रुके हुए।';

  @override
  String get speedPitchPitchDown => 'पिच घटाएँ';

  @override
  String get speedPitchPitchUp => 'पिच बढ़ाएँ';

  @override
  String get chordProgressionOnlyThisSongs =>
      'इस गाने का अपना लूप। यह कॉर्ड प्रोग्रेशन की सूची में नहीं है।';

  @override
  String get progressionsPageAllGenres => 'सभी';

  @override
  String get progressionsPageGenres => 'शैलियाँ';
}
