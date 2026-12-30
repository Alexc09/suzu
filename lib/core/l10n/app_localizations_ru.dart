// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Suzu';

  @override
  String get navHome => 'Главная';

  @override
  String get navLibrary => 'Медиатека';

  @override
  String get navPlaylists => 'Плейлисты';

  @override
  String get navSearch => 'Поиск';

  @override
  String get topBarSettings => 'Настройки';

  @override
  String get topBarMenuStats => 'Статистика';

  @override
  String get topBarMore => 'Ещё';

  @override
  String get topBarRescanStarted => 'Проверяем папки с музыкой…';

  @override
  String get back => 'Назад';

  @override
  String get close => 'Закрыть';

  @override
  String get moreOptions => 'Ещё';

  @override
  String get pageSettings => 'Настройки';

  @override
  String get pageStats => 'Ваша статистика';

  @override
  String get unknownArtist => 'Неизвестный исполнитель';

  @override
  String get unknownAlbum => 'Неизвестный альбом';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
      zero: 'Нет песен',
    );
    return '$_temp0';
  }

  @override
  String mixMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount песни',
      many: '$songCount песен',
      few: '$songCount песни',
      one: '$songCount песня',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount с пением',
      many: '$singingCount с пением',
      few: '$singingCount с пением',
      one: '$singingCount с пением',
      zero: 'без пения',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get mixMoodCalm => 'Спокойный';

  @override
  String get mixMoodEnergetic => 'Энергичный';

  @override
  String get mixOnHome => 'На главной';

  @override
  String aiTagSure(String styles) {
    return 'Похоже на: $styles';
  }

  @override
  String aiTagMaybe(String styles) {
    return 'Возможно, $styles';
  }

  @override
  String get aiTagUnsure => 'Стиль: неясен';

  @override
  String aiTagFixedByYou(String styles) {
    return 'Похоже на: $styles. Исправлено вами';
  }

  @override
  String songMoreFor(String title) {
    return 'Ещё для «$title»';
  }

  @override
  String get songNowPlaying => 'Сейчас играет';

  @override
  String get miniPlayerOpen => 'Открыть «Сейчас играет»';

  @override
  String get play => 'Играть';

  @override
  String get pause => 'Пауза';

  @override
  String get next => 'Следующая песня';

  @override
  String get previous => 'Предыдущая песня';

  @override
  String get undoFailed => 'Не удалось отменить.';

  @override
  String get undoTryAgain => 'Повторить';

  @override
  String get saveFailed => 'Не удалось сохранить. Ничего не изменено.';

  @override
  String get soundSaveFailed =>
      'Не удалось сохранить. Suzu может забыть это изменение после закрытия.';

  @override
  String get undo => 'Отменить';

  @override
  String get loading => 'Загрузка';

  @override
  String get sheetDragHandle => 'Потяните вниз, чтобы закрыть';

  @override
  String get libraryTabSongs => 'Песни';

  @override
  String get libraryTabAlbums => 'Альбомы';

  @override
  String get libraryTabArtists => 'Исполнители';

  @override
  String get libraryTabFolders => 'Папки';

  @override
  String get libraryTabStyles => 'Стили';

  @override
  String librarySongsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$shown из $total песен',
      many: '$shown из $total песен',
      few: '$shown из $total песен',
      one: '$shown из $total песни',
    );
    return '$_temp0';
  }

  @override
  String librarySortButtonLabel(String choice) {
    return 'Сортировка: $choice. Изменить';
  }

  @override
  String librarySortChoice(String key, String direction) {
    return '$key · $direction';
  }

  @override
  String get librarySortSheetTitle => 'Сортировка песен';

  @override
  String get librarySortTitle => 'Название';

  @override
  String get librarySortTitleHint => 'Название песни';

  @override
  String get librarySortArtist => 'Исполнитель';

  @override
  String get librarySortArtistHint => 'Песни без исполнителя идут в конце';

  @override
  String get librarySortAlbum => 'Альбом';

  @override
  String get librarySortAlbumHint => 'Песни без альбома идут в конце';

  @override
  String get librarySortDateAdded => 'Дата добавления';

  @override
  String get librarySortDateAddedHint => 'Когда файл попал на телефон';

  @override
  String get librarySortYear => 'Год выпуска';

  @override
  String librarySortYearHint(int withYear, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total песен',
      many: '$total песен',
      few: '$total песен',
      one: '$total песни',
    );
    return 'Год в тегах есть у $withYear из $_temp0. Остальные идут в конце.';
  }

  @override
  String get librarySortLength => 'Длительность';

  @override
  String get librarySortLengthHint => 'Сколько длится каждая песня';

  @override
  String get librarySortOrder => 'Порядок';

  @override
  String get librarySortAToZ => 'От А до Я';

  @override
  String get librarySortZToA => 'От Я до А';

  @override
  String get librarySortOldestFirst => 'Сначала старые';

  @override
  String get librarySortNewestFirst => 'Сначала новые';

  @override
  String get librarySortShortestFirst => 'Сначала короткие';

  @override
  String get librarySortLongestFirst => 'Сначала длинные';

  @override
  String get libraryDone => 'Готово';

  @override
  String get libraryNoYear => 'Без года';

  @override
  String get libraryFilter => 'Фильтр';

  @override
  String libraryFilterOn(int count) {
    return 'Фильтр, включено: $count';
  }

  @override
  String libraryFilterRemove(String name) {
    return 'Убрать фильтр «$name»';
  }

  @override
  String get libraryFilterClearAll => 'Сбросить всё';

  @override
  String get libraryFiltersCleared => 'Фильтры сброшены';

  @override
  String get libraryFilterEmptyTitle => 'Под эти фильтры не подходит ни одна песня';

  @override
  String get libraryFilterEmptyText => 'Уберите фильтр выше или сбросьте все.';

  @override
  String get libraryFilterClearFilters => 'Сбросить фильтры';

  @override
  String get libraryFilterSheetTitle => 'Фильтр песен';

  @override
  String get libraryFilterSheetSubtitle =>
      'Внутри группы песня может подходить под любой из выбранных вариантов. Между группами — должна подходить под все.';

  @override
  String get libraryFilterAnalysingNote =>
      'Стиль, настроение, темп и другие теги есть только у уже проанализированных песен. Остальные добавятся, когда анализ завершится.';

  @override
  String get libraryFilterName => 'Название';

  @override
  String get libraryFilterNameHint => 'Название или исполнитель';

  @override
  String get libraryFilterNameLabel => 'Название или исполнитель содержит';

  @override
  String libraryFilterNameChip(String name) {
    return '«$name»';
  }

  @override
  String get libraryFilterAnyTime => 'Любое время';

  @override
  String get libraryFilterThisYear => 'В этом году';

  @override
  String get libraryFilterLastYear => 'В прошлом году';

  @override
  String libraryFilterYearAndOlder(String year) {
    return '$year и раньше';
  }

  @override
  String get libraryFilterAddedThisYear => 'Добавлены в этом году';

  @override
  String get libraryFilterAddedLastYear => 'Добавлены в прошлом году';

  @override
  String libraryFilterAddedYear(String year) {
    return 'Добавлены в $year году';
  }

  @override
  String libraryFilterAddedYearAndOlder(String year) {
    return 'Добавлены в $year году и раньше';
  }

  @override
  String get libraryFilterRating => 'Оценка';

  @override
  String get libraryFilterRatingGroup => 'Оценка, не ниже';

  @override
  String get libraryFilterRatingAny => 'Любая оценка';

  @override
  String libraryFilterStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars звезды и выше',
      many: '$stars звёзд и выше',
      few: '$stars звезды и выше',
      one: '$stars звезда и выше',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterFiveStars => '5 звёзд';

  @override
  String libraryFilterRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
      zero: 'нет песен',
    );
    return ' · $_temp0';
  }

  @override
  String get libraryFilterRatingNone =>
      'Здесь пока нет песен с оценкой. Поставьте песне звёзды в «О песне».';

  @override
  String get libraryFilterStyle => 'Стиль';

  @override
  String get libraryFilterFindStyle => 'Найти стиль';

  @override
  String libraryFilterStyleNote(int shown, int total) {
    return 'Показано $shown самых больших из $total стилей. Остальные найдутся по названию.';
  }

  @override
  String get libraryFilterKeepTyping => 'Печатайте дальше, чтобы увидеть больше.';

  @override
  String libraryFilterNoStyle(String query) {
    return 'Нет стиля с «$query» в названии.';
  }

  @override
  String get libraryFilterLanguage => 'Язык пения';

  @override
  String get libraryFilterVoice => 'Голос';

  @override
  String get libraryFilterVocals => 'Вокал';

  @override
  String get libraryFilterInstrumental => 'Инструментал';

  @override
  String moodName(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'Спокойное',
      'happy': 'Радостное',
      'sad': 'Грустное',
      'aggressive': 'Агрессивное',
      'party': 'Вечеринка',
      'other': 'Акустика',
    });
    return '$_temp0';
  }

  @override
  String moodNameLower(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'спокойное',
      'happy': 'радостное',
      'sad': 'грустное',
      'aggressive': 'агрессивное',
      'party': 'вечеринка',
      'other': 'акустика',
    });
    return '$_temp0';
  }

  @override
  String get libraryFilterMood => 'Настроение';

  @override
  String get libraryFilterTempo => 'Темп';

  @override
  String get libraryTempoAny => 'Любой темп';

  @override
  String libraryTempoUnder(int bpm) {
    return 'Ниже $bpm BPM';
  }

  @override
  String libraryTempoAndUp(int bpm) {
    return '$bpm BPM и выше';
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
  String get libraryTempoSlow => 'Медленный';

  @override
  String get libraryTempoMedium => 'Средний';

  @override
  String get libraryTempoFast => 'Быстрый';

  @override
  String libraryTempoPresetUnder(int bpm) {
    return 'ниже $bpm';
  }

  @override
  String libraryTempoPresetRange(int low, int high) {
    return '$low–$high';
  }

  @override
  String libraryTempoPresetAndUp(int bpm) {
    return '$bpm и выше';
  }

  @override
  String libraryFilterShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Показать все $count песни',
      many: 'Показать все $count песен',
      few: 'Показать все $count песни',
      one: 'Показать все песни: $count',
    );
    return '$_temp0';
  }

  @override
  String libraryFilterShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Показать $count песни',
      many: 'Показать $count песен',
      few: 'Показать $count песни',
      one: 'Показать $count песню',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterNoMatch => 'Нет подходящих песен';

  @override
  String libraryFolderSummary(int folders, int songs) {
    String _temp0 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders папки',
      many: '$folders папок',
      few: '$folders папки',
      one: '$folders папка',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs песни',
      many: '$songs песен',
      few: '$songs песни',
      one: '$songs песня',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get libraryMusicRoot => '(Корень музыки)';

  @override
  String get libraryPlayNext => 'Играть следующей';

  @override
  String get libraryAddToEndOfQueue => 'Добавить в конец очереди';

  @override
  String get libraryAddToPlaylist => 'Добавить в плейлист…';

  @override
  String get libraryGoToAlbum => 'Перейти к альбому';

  @override
  String get libraryGoToArtist => 'Перейти к исполнителю';

  @override
  String get libraryLoadError => 'Не удалось загрузить песни.';

  @override
  String get libraryTryAgain => 'Повторить';

  @override
  String get stylesAnalysingText =>
      'Числа показывают уже проанализированные песни. Они растут по мере анализа.';

  @override
  String stylesAnalysisPausedText(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: 'Готово песен: $done из $total. Числа показывают уже проанализированные песни.',
      many: 'Готово песен: $done из $total. Числа показывают уже проанализированные песни.',
      few: 'Готово песен: $done из $total. Числа показывают уже проанализированные песни.',
      one: 'Готово песен: $done из $total. Числа показывают уже проанализированные песни.',
      zero: 'Числа показывают уже проанализированные песни.',
    );
    return '$_temp0';
  }

  @override
  String get stylesAnalysisNotRunningText =>
      'Анализ не идёт, поэтому в числах только эти песни. Запустите его в «Настройки › ИИ-функции».';

  @override
  String stylesSongsSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пока $count песни',
      many: 'Пока $count песен',
      few: 'Пока $count песни',
      one: 'Пока $count песня',
    );
    return '$_temp0';
  }

  @override
  String get stylesPinned => 'Закреплённые';

  @override
  String get stylesPickLabels => 'Выбрать метки';

  @override
  String get stylesNothingPinned =>
      'Ничего не закреплено. Нажмите «Выбрать метки» и отметьте стили, которые вам важны.';

  @override
  String stylesLabelMeta(String group, String songs) {
    return '$group · $songs';
  }

  @override
  String get stylesLanguageSung => 'Язык пения';

  @override
  String get stylesMoreStyles => 'Другие стили';

  @override
  String stylesStyleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count стиля',
      many: '$count стилей',
      few: '$count стиля',
      one: '$count стиль',
    );
    return '$_temp0';
  }

  @override
  String stylesShowAll(int count) {
    return 'Показать все стили по группам: $count';
  }

  @override
  String get stylesShowFewer => 'Показать меньше';

  @override
  String get stylesLanguagesSung => 'Языки пения';

  @override
  String stylesLanguageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count языка',
      many: '$count языков',
      few: '$count языка',
      one: '$count язык',
    );
    return '$_temp0';
  }

  @override
  String get stylesHiddenByYou => 'Скрытые вами';

  @override
  String get stylesShowAgain => 'Показать снова';

  @override
  String stylesShowsAgain(String label) {
    return '«$label» снова виден в разделе «Стили»';
  }

  @override
  String get stylesBeforeTitle => 'Стили появятся после анализа';

  @override
  String stylesBeforeText(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'готово 0 из $total песен',
      many: 'готово 0 из $total песен',
      few: 'готово 0 из $total песен',
      one: 'готово 0 из $total песни',
    );
    return 'Приложение один раз прослушивает каждую песню прямо на телефоне и относит её к стилям, например J-pop или Ambient. Анализ ещё не начат: $_temp0.';
  }

  @override
  String get stylesBeforeStartedText =>
      'Приложение один раз прослушивает каждую песню прямо на телефоне и относит её к стилям, например J-pop или Ambient. Первые скоро появятся здесь.';

  @override
  String get stylesBeforeCheck => 'Песни, альбомы, исполнители и папки работают как обычно.';

  @override
  String get stylesMoveUp => 'Переместить вверх';

  @override
  String get stylesMoveDown => 'Переместить вниз';

  @override
  String stylesDragHandle(String label) {
    return 'Переместить «$label»';
  }

  @override
  String get stylesPickerSubtitle =>
      'Закреплённые метки показаны первыми на вкладке «Стили». В списке только метки, которые есть у ваших песен.';

  @override
  String get stylesPickerSearch => 'Введите стиль или язык, например K-pop';

  @override
  String get stylesPickerFieldLabel => 'Поиск стилей и языков';

  @override
  String get stylesPickerMostSongs => 'Больше всего песен';

  @override
  String stylesPickerLabelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count метки',
      many: '$count меток',
      few: '$count метки',
      one: '$count метка',
    );
    return '$_temp0';
  }

  @override
  String get stylesPickerNoMatchTitle => 'Пока нет песен с такой меткой';

  @override
  String get stylesPickerNoMatchText =>
      'В списке только стили и языки, которые есть у ваших песен.';

  @override
  String get stylesPin => 'Закрепить';

  @override
  String get stylesPinToStyles => 'Закрепить в «Стили»';

  @override
  String get stylesUnpinFromStyles => 'Открепить из «Стили»';

  @override
  String get stylesHideLabel => 'Скрыть эту метку';

  @override
  String stylesHidden(String label) {
    return '«$label» скрыт из раздела «Стили»';
  }

  @override
  String stylesTip(String label) {
    return 'Не та песня? Нажмите ⋮ рядом с ней, затем «Не $label».';
  }

  @override
  String stylesNotLabel(String label) {
    return 'Не $label';
  }

  @override
  String stylesRemovedFrom(String label) {
    return 'Убрано из «$label»';
  }

  @override
  String get stylesRemovedByYou => 'Убрано вами';

  @override
  String stylesYouSaidNot(String label) {
    return 'Вы сказали: не $label';
  }

  @override
  String get stylesPutBack => 'Вернуть';

  @override
  String stylesPutBackIn(String label) {
    return 'Вернуть в «$label»';
  }

  @override
  String get stylesChangesStay => 'Ваши изменения сохраняются. Новый анализ их не отменит.';

  @override
  String get stylesNotStartedTitle => 'Идёт анализ…';

  @override
  String get stylesNotStartedText => 'Песни появятся здесь, когда приложение их прослушает.';

  @override
  String get stylesEmptyText => 'Вы убрали все песни. Верните любую ниже.';

  @override
  String get stylesSortTitle => 'Сортировка стилей';

  @override
  String get stylesSortSubtitle => 'Для «Другие стили» на вкладке «Стили»';

  @override
  String get stylesSortMost => 'Больше всего песен';

  @override
  String get stylesSortMostHint => 'Сначала самые большие стили';

  @override
  String get stylesSortFewest => 'Меньше всего песен';

  @override
  String get stylesSortFewestHint => 'Сначала самые маленькие стили';

  @override
  String get stylesSortAToZ => 'От А до Я';

  @override
  String get stylesSortAToZHint => 'По названию';

  @override
  String get stylesSortFamily => 'По семействам стилей';

  @override
  String get stylesSortFamilyHint => 'Группами, например поп или классика';

  @override
  String stylesSortButtonLabel(String order) {
    return 'Сортировка стилей: $order. Изменить';
  }

  @override
  String stylesShowAllPlain(int count) {
    return 'Показать все стили: $count';
  }

  @override
  String get stylesHoldToHide => 'Удерживайте язык, чтобы скрыть его.';

  @override
  String stylesHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '«$label» скрыт. Остаются $count песни.',
      many: '«$label» скрыт. Остаются $count песен.',
      few: '«$label» скрыт. Остаются $count песни.',
      one: '«$label» скрыт. Остаётся $count песня.',
      zero: '«$label» скрыт.',
    );
    return '$_temp0';
  }

  @override
  String get stylesEmptyNow => 'Здесь нет песен';

  @override
  String get stylesEmptyYet => 'Здесь пока нет песен';

  @override
  String get mixesAllTitle => 'Все миксы по звучанию';

  @override
  String mixesInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Все ваши песни ($count), сгруппированные на телефоне по звучанию. Каждая песня — в одном миксе.',
      many:
          'Все ваши песни ($count), сгруппированные на телефоне по звучанию. Каждая песня — в одном миксе.',
      few:
          'Все ваши песни ($count), сгруппированные на телефоне по звучанию. Каждая песня — в одном миксе.',
      one:
          'Все ваши песни ($count), сгруппированные на телефоне по звучанию. Каждая песня — в одном миксе.',
    );
    return '$_temp0';
  }

  @override
  String get mixesOnHomeNow => 'Сейчас на главной';

  @override
  String get mixesMore => 'Ещё миксы';

  @override
  String get mixesHiddenFromHome => 'Скрытые с главной';

  @override
  String get mixesShowOnHome => 'Снова показывать на главной';

  @override
  String mixesShowOnHomeLabel(String title) {
    return 'Снова показывать «$title» на главной';
  }

  @override
  String mixesShowsOnHomeAgain(String title) {
    return '«$title» снова может появляться на главной';
  }

  @override
  String get mixesFootnote =>
      'Главная меняет их в зависимости от того, что вы слушали недавно, и от времени суток. Поздно ночью сначала идут спокойные миксы.';

  @override
  String mixesNamesTitle(String names) {
    return '$names и другие';
  }

  @override
  String mixesFullTitle(String mood, String names) {
    return '$mood · $names и другие';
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
    return 'Похоже на $styles';
  }

  @override
  String mixesGuessLanguage(String language) {
    return 'Язык: в основном $language';
  }

  @override
  String mixesGuessStylesAndLanguage(String styles, String language) {
    return 'Похоже на $styles · язык: в основном $language';
  }

  @override
  String mixesPageMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount песни',
      many: '$songCount песен',
      few: '$songCount песни',
      one: '$songCount песня',
    );
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount с пением',
      many: '$singingCount с пением',
      few: '$singingCount с пением',
      one: '$singingCount с пением',
      zero: 'без пения',
    );
    return '$_temp0 · $_temp1 · подобраны по звучанию';
  }

  @override
  String get mixesSoundsLike => 'Похоже на';

  @override
  String get mixesPlay => 'Играть';

  @override
  String get mixesPlayNext => 'Играть следующим';

  @override
  String get mixesAddToEnd => 'Добавить в конец очереди';

  @override
  String get mixesAddedToEnd => 'Добавлено в конец очереди';

  @override
  String get mixesSongIsPlaying => 'Эта песня сейчас играет';

  @override
  String get mixesEmptyTitle => 'Пока нет миксов по звучанию';

  @override
  String get mixesEmptyMessage => 'Миксы по звучанию появятся здесь после анализа песен.';

  @override
  String get mixesLoadError => 'Не удалось загрузить миксы по звучанию';

  @override
  String get mixesTryAgain => 'Повторить';

  @override
  String get mixesOneTitle => 'Микс по звучанию';

  @override
  String get libraryScanFindingSongs => 'Ищем песни…';

  @override
  String get libraryScanSavingChanges => 'Обновляем медиатеку…';

  @override
  String libraryScanSongsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Найдено $count песни',
      many: 'Найдено $count песен',
      few: 'Найдены $count песни',
      one: 'Найдена $count песня',
      zero: 'Песни не найдены',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNewSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавлено $count новой песни',
      many: 'Добавлено $count новых песен',
      few: 'Добавлены $count новые песни',
      one: 'Добавлена $count новая песня',
      zero: 'Новых песен не найдено',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNoChanges(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Без изменений. $_temp0. Проверено в $time.';
  }

  @override
  String libraryScanChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Медиатека обновлена. Теперь $_temp0.';
  }

  @override
  String get libraryScanFailed => 'Не удалось проверить музыку. Повторите попытку.';

  @override
  String get libraryScanAccessLostTitle => 'Доступ к музыке отключён';

  @override
  String get libraryScanAccessLostMessage =>
      'Android отключил его, обычно после обновления системы. Пока доступа нет, приложение не может играть и искать песни.';

  @override
  String get libraryScanTurnBackOn => 'Включить снова';

  @override
  String get libraryScanTryAgain => 'Повторить';

  @override
  String get libraryScanRescan => 'Пересканировать медиатеку';

  @override
  String get libraryScanRescanToApply => 'Пересканировать с этими папками';

  @override
  String libraryScanFolderRoot(String folder) {
    return 'Песни прямо в «$folder»';
  }

  @override
  String get libraryScanFolderSeparator => ' › ';

  @override
  String libraryScanFolderSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0';
  }

  @override
  String libraryScanFolderSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 · пропущено';
  }

  @override
  String libraryScanShowAllFolders(int count) {
    return 'Показать все папки: $count';
  }

  @override
  String libraryScanFoldersHeader(int count) {
    return 'Папки · $count';
  }

  @override
  String get libraryScanNoFoldersTitle => 'Музыка не найдена';

  @override
  String get libraryScanNoFoldersMessage =>
      'На этом телефоне пока нет песен. Скопируйте музыку в папку Music или Download и повторите попытку.';

  @override
  String get libraryScanFoldersFailed => 'Не удалось получить список папок.';

  @override
  String get libraryScanFoldersPageTitle => 'Папки с музыкой';

  @override
  String libraryScanSummaryLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'песни в медиатеке',
      many: 'песен в медиатеке',
      few: 'песни в медиатеке',
      one: 'песня в медиатеке',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummaryAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Из всех $count папок. Снимите отметку с папки, чтобы убрать её песни.',
      many: 'Из всех $count папок. Снимите отметку с папки, чтобы убрать её песни.',
      few: 'Из всех $count папок. Снимите отметку с папки, чтобы убрать её песни.',
      one: 'Из всех папок ($count). Снимите отметку с папки, чтобы убрать её песни.',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummarySkipped(int folderCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: '$folderCount папки',
      many: '$folderCount папок',
      few: '$folderCount папки',
      one: '$folderCount папка',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount песнями',
      many: '$songCount песнями',
      few: '$songCount песнями',
      one: '$songCount песней',
    );
    String _temp2 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: 'Их песни не попадают',
      many: 'Их песни не попадают',
      few: 'Их песни не попадают',
      one: 'Песни из них ($folderCount) не попадают',
    );
    return 'Пропущено: $_temp0 с $_temp1. $_temp2 в приложение, но не удаляются.';
  }

  @override
  String get libraryScanTickAll => 'Отметить все папки';

  @override
  String get libraryScanNoFolderTicked => 'Отметьте хотя бы одну папку.';

  @override
  String libraryScanSongsAfterRescan(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 после сканирования с этими папками.';
  }

  @override
  String get libraryScanLeaveTitle => 'Пересканировать с этими папками?';

  @override
  String libraryScanLeaveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 после сканирования. «Сбросить» оставит медиатеку как есть.';
  }

  @override
  String get libraryScanLeaveRescan => 'Пересканировать';

  @override
  String get libraryScanLeaveDiscard => 'Сбросить';

  @override
  String get musicPlacesHeader => 'Где искать музыку';

  @override
  String musicPlacesInternalSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Внутренняя память · $_temp0';
  }

  @override
  String get musicPlacesInternalNone => 'Внутренняя память · песни не найдены';

  @override
  String get musicPlacesNoneYet => 'Песни пока не найдены';

  @override
  String musicPlacesStop(String name) {
    return 'Не искать в «$name»';
  }

  @override
  String get musicPlacesAdd => 'Добавить папку';

  @override
  String get musicPlacesAddHint => 'Например, папка на SD-карте';

  @override
  String musicPlacesAddBack(String name) {
    return 'Вернуть $name';
  }

  @override
  String musicPlacesBackSnack(String name) {
    return 'Снова ищем в «$name».';
  }

  @override
  String musicPlacesStoppedAnnounce(String name) {
    return 'Поиск в «$name» прекращён. Доступна кнопка «Отменить».';
  }

  @override
  String musicPlacesUndoLabel(String name) {
    return 'Отменить: искать в «$name»';
  }

  @override
  String get musicPlacesDownloadOff =>
      'Папки Download нет в списке, а выбор папок Android не позволяет её указать. Верните её здесь или выберите другую папку.';

  @override
  String get musicPlacesMusicOffLine =>
      'Папки Music нет в списке. Верните её здесь или выберите другую папку.';

  @override
  String get musicPlacesBothOff =>
      'Папок Music и Download нет в списке, а выбор папок Android не позволяет указать Download. Верните их здесь или выберите другую папку.';

  @override
  String get musicPlacesChooseFolder => 'Выбрать папку';

  @override
  String get musicPlacesMusicOff =>
      'Приложение сейчас не ищет в Music, поэтому её песен здесь нет. Они не удалены.';

  @override
  String get musicPlacesNoSongs =>
      'Там, где приложение ищет, песен нет. Добавьте папку с вашей музыкой.';

  @override
  String musicPlacesAddedSnack(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Найдено $count песни.',
      many: 'Найдено $count песен.',
      few: 'Найдены $count песни.',
      one: 'Найдена $count песня.',
      zero: 'Новых песен не найдено.',
    );
    return 'Теперь ищем и в «$name». $_temp0';
  }

  @override
  String musicPlacesAddedSnackFirstStart(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Там найдено $count песни.',
      many: 'Там найдено $count песен.',
      few: 'Там найдены $count песни.',
      one: 'Там найдена $count песня.',
      zero: 'Песен там не найдено.',
    );
    return 'Теперь ищем и в «$name». $_temp0';
  }

  @override
  String musicPlacesStoppedSnack(String name) {
    return 'Больше не ищем в «$name»';
  }

  @override
  String musicPlacesAlready(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Приложение уже ищет в «$name» и нашло там $count песни.',
      many: 'Приложение уже ищет в «$name» и нашло там $count песен.',
      few: 'Приложение уже ищет в «$name» и нашло там $count песни.',
      one: 'Приложение уже ищет в «$name» и нашло там $count песню.',
      zero: 'Приложение уже ищет в «$name», но песен там не нашло.',
    );
    return '$_temp0';
  }

  @override
  String get musicPlacesNotSupported =>
      'Эту папку использовать нельзя. Выберите папку в памяти телефона или на SD-карте.';

  @override
  String get musicPlacesPickAgain => 'Выбрать другую';

  @override
  String get musicPlacesOtherHeader => 'Другие места';

  @override
  String get musicPlacesOtherAdd => 'Добавить папку';

  @override
  String onboardingStepOf(int step, int count) {
    return 'Шаг $step из $count';
  }

  @override
  String get onboardingWelcomeTitle => 'Ваша музыка на вашем телефоне';

  @override
  String get onboardingGetStarted => 'Начать';

  @override
  String get onboardingPermissionTitle => 'Разрешите доступ к музыке';

  @override
  String get onboardingAllowAccess => 'Разрешить доступ';

  @override
  String get onboardingDeniedTitle => 'Доступ к музыке отключён';

  @override
  String get onboardingOpenAppSettings => 'Открыть настройки приложения';

  @override
  String get onboardingTryAgain => 'Повторить';

  @override
  String get onboardingFoldersTitle => 'Выберите папки с музыкой';

  @override
  String get onboardingContinue => 'Продолжить';

  @override
  String get onboardingAnalysisTitle => 'Анализ песен';

  @override
  String get onboardingAnalysisQuestion => 'Когда его запускать?';

  @override
  String get onboardingAnalysisStartNow => 'Запустить сейчас';

  @override
  String get onboardingAnalysisStartNowHint => 'Идёт в фоне. Быстрее всего во время зарядки.';

  @override
  String get onboardingAnalysisWhileCharging => 'Только во время зарядки';

  @override
  String get onboardingAnalysisWhileChargingHint => 'Бережёт заряд, но занимает больше времени.';

  @override
  String get onboardingAnalysisNotNow => 'Не сейчас';

  @override
  String get onboardingAnalysisNotNowHint => 'Можно запустить позже в «Настройки › ИИ-функции».';

  @override
  String get onboardingAnalysisNotificationsNote =>
      'После «Готово» Android спросит, можно ли приложению присылать уведомления: там виден ход анализа.';

  @override
  String get onboardingDone => 'Готово';

  @override
  String get settingsGroupLibrary => 'Медиатека';

  @override
  String get settingsMusicFolders => 'Папки с музыкой';

  @override
  String get settingsMusicFoldersSubtitle => 'Выберите, какие папки сканировать';

  @override
  String get settingsRescan => 'Пересканировать медиатеку';

  @override
  String get settingsRescanRunning => 'Проверяем музыку…';

  @override
  String get settingsRescanAccessLost => 'Доступ к музыке отключён. Нажмите, чтобы включить.';

  @override
  String get settingsRescanFailed => 'Не удалось проверить музыку. Нажмите, чтобы повторить.';

  @override
  String get settingsDeleteWithoutAsking => 'Удалять без подтверждения';

  @override
  String get settingsDeleteWithoutAskingOffSubtitle =>
      'Выкл. Android спрашивает перед каждым удалением и отменой. Разрешите это приложению в «Управлении мультимедиа» (Samsung: «Управление медиафайлами»).';

  @override
  String get settingsDeleteWithoutAskingSuzuAsksSubtitle =>
      'Выкл. Suzu спрашивает перед каждым удалением.';

  @override
  String get settingsDeleteWithoutAskingOnSubtitle =>
      'Песни попадают в корзину телефона без запроса. «Отменить» всё равно вернёт их.';

  @override
  String get settingsDeleteWithoutAskingOpenFailed =>
      'Не удалось открыть настройки. Откройте «Настройки» и найдите «Управление мультимедиа» или «Управление медиафайлами».';

  @override
  String get settingsDeleteWithoutAskingTurnedOn =>
      'Удаление без подтверждения включено. Удалённые песни всё равно попадают в корзину телефона.';

  @override
  String get settingsGroupAi => 'ИИ-функции';

  @override
  String get settingsAiSwitch => 'Анализ песен и подсказки';

  @override
  String get settingsAiOnSubtitle => 'Теги, подсказки и миксы по звучанию показываются.';

  @override
  String get settingsAiOffSubtitle => 'Выкл. Теги, подсказки и миксы по звучанию скрыты.';

  @override
  String get settingsAiOnPhone => 'Анализ идёт на вашем телефоне. Ничего не отправляется.';

  @override
  String get settingsAiOffSnack =>
      'ИИ-функции выключены. Теги, подсказки и миксы по звучанию скрыты.';

  @override
  String get settingsAiOnSnack => 'ИИ-функции включены';

  @override
  String get settingsGroupLook => 'Вид';

  @override
  String get settingsTheme => 'Тема';

  @override
  String get settingsThemeLight => 'Светлая';

  @override
  String get settingsThemeDark => 'Тёмная';

  @override
  String get settingsThemeSystem => 'Как в системе';

  @override
  String get settingsThemeCandy => 'Конфета';

  @override
  String get settingsThemeSky => 'Небо';

  @override
  String get settingsThemeCloud => 'Облако';

  @override
  String get settingsThemeFox => 'Лиса';

  @override
  String get settingsColoursFollowSong => 'Цвета под песню';

  @override
  String get settingsColoursFollowSongNote => 'Фон и кнопки берут цвета из обложки играющей песни.';

  @override
  String get settingsColoursFollowSongNotePastel =>
      'Кнопки и «Сейчас играет» берут цвета из обложки играющей песни.';

  @override
  String get settingsColoursFollowSongNoteOff => 'Выкл. Цвета одинаковы для всех песен.';

  @override
  String get allFeaturesTitle => 'Все возможности';

  @override
  String get allFeaturesRowSubtitle => 'Что умеет Suzu';

  @override
  String allFeaturesIntro(int count) {
    return 'Что умеет Suzu: возможностей — $count.';
  }

  @override
  String get featureGroupUnderstands => 'Понимает вашу музыку';

  @override
  String get featureGroupSound => 'Звук';

  @override
  String get featureGroupPlayAlong => 'Подыгрывайте';

  @override
  String get featureGroupLibrary => 'Ваша медиатека';

  @override
  String get featureGroupPhone => 'Вокруг телефона';

  @override
  String get featureSongAnalysisName => 'Анализ песен';

  @override
  String get featureSongAnalysisLine =>
      'ИИ на телефоне определяет стиль, настроение, темп, тональность и язык каждой песни.';

  @override
  String get featureSearchName => 'Поиск по ощущению';

  @override
  String get featureSearchLine => 'Поиск по настроению, стилю, языку, голосу и инструменту.';

  @override
  String get featureSmartPlaylistsName => 'Умные плейлисты';

  @override
  String get featureSmartPlaylistsLine =>
      'Задайте правила один раз — подходящие песни добавятся сами.';

  @override
  String get featureSoundMixesName => 'Миксы по звучанию';

  @override
  String get featureSoundMixesLine =>
      'На главной медиатека собрана в миксы из похоже звучащих песен.';

  @override
  String get featureMusicMapName => 'Музыкальная карта';

  @override
  String get featureMusicMapLine =>
      'Ваша музыка как маленький городок, где у каждого вида музыки свой район.';

  @override
  String get featureMoreLikeThisName => 'Похожие песни';

  @override
  String get featureMoreLikeThisLine => 'Песни из медиатеки, близкие по звучанию к играющей.';

  @override
  String get featureShuffleSimilarityName => 'Перемешать по похожести';

  @override
  String get featureShuffleSimilarityLine =>
      'Каждая следующая песня похожа по звучанию на предыдущую.';

  @override
  String get featureEqualizerName => 'Эквалайзер';

  @override
  String get featureEqualizerLine => 'Простой или расширенный, с 8850 коррекциями для наушников.';

  @override
  String get featureLoudnessName => 'Выравнивание громкости';

  @override
  String get featureLoudnessLine =>
      'Все песни играют примерно с одной громкостью: тихо, обычно или громко.';

  @override
  String get featureEffectsName => 'EQ & FX';

  @override
  String get featureEffectsLine => 'Одиннадцать эффектов и готовые звуки. Сохраняйте свои.';

  @override
  String get featureSongFileLine =>
      'Новый файл с вашими эффектами, скоростью и высотой тона. Оригинал не меняется.';

  @override
  String get featureSpeedPitchName => 'Скорость и высота тона';

  @override
  String get featureSpeedPitchLine =>
      'Скорость от половинной до двойной и шесть полутонов вверх или вниз.';

  @override
  String get featureChordsName => 'Аккорды';

  @override
  String get featureChordsLine => 'Аккорды по ходу песни для гитары, пианино, баса и укулеле.';

  @override
  String get featureProgressionsName => 'Последовательности аккордов';

  @override
  String get featureProgressionsLine =>
      'Повторяющиеся аккорды с названиями. Переходите прямо к ним и смотрите, в каких песнях они есть.';

  @override
  String get featureLyricsName => 'Караоке-тексты';

  @override
  String get featureLyricsLine => 'Текст идёт за песней строка за строкой или слово за словом.';

  @override
  String get featureTrimName => 'Обрезка песни';

  @override
  String get featureTrimLine => 'Отрежьте тишину или шум в начале или конце песни.';

  @override
  String get featureEditTagsName => 'Изменить теги';

  @override
  String get featureEditTagsLine =>
      'Название, исполнитель, альбом, обложка, текст и другое — с отменой.';

  @override
  String get featureStatsName => 'Ваша статистика';

  @override
  String get featureStatsLine => 'Сколько, когда и кого вы слушали. Считается на телефоне.';

  @override
  String get featureFavouritesName => 'Избранное и оценки';

  @override
  String get featureFavouritesLine =>
      'Сердечко и от 1 до 5 звёзд. Оба подходят для правил плейлистов.';

  @override
  String get featurePlaylistFilesName => 'Импорт и экспорт плейлистов';

  @override
  String get featurePlaylistFilesLine =>
      'Импорт M3U и M3U8; экспорт файлом или zip-архивом с песнями.';

  @override
  String get featureBackupName => 'Резервная копия';

  @override
  String get featureBackupLine => 'Плейлисты, настройки и анализ песен — в выбранную вами папку.';

  @override
  String get featureDeleteName => 'Удаление с отменой';

  @override
  String get featureDeleteLine => 'Удалённые песни сначала попадают в корзину телефона.';

  @override
  String get featureCarName => 'Android Auto';

  @override
  String get featureCarLine => 'Ваши плейлисты, миксы, папки и исполнители в машине.';

  @override
  String get featureWidgetsName => 'Виджеты';

  @override
  String get featureWidgetsLine =>
      'Два виджета на главном экране: воспроизведение и переключение, а на большом ещё и «Нравится».';

  @override
  String get featureSleepTimerName => 'Таймер сна';

  @override
  String get featureSleepTimerLine =>
      'Плавно затихает через несколько минут или останавливается в конце песни.';

  @override
  String get featureThemesName => 'Темы';

  @override
  String get featureThemesLine => 'Светлая, тёмная, чёрная AMOLED и четыре пастельные темы.';

  @override
  String get featureLanguagesName => 'Одиннадцать языков';

  @override
  String get featureLanguagesLine => 'Выберите язык приложения в настройках.';

  @override
  String get featureTourLabel => 'Что умеет Suzu';

  @override
  String get featureTourSkip => 'Пропустить';

  @override
  String get featureTourNext => 'Далее';

  @override
  String get featureTourDone => 'Хорошо, начнём';

  @override
  String get featureTourSeeAll => 'Все возможности';

  @override
  String featureTourDot(int number, int count, String title) {
    return '$number из $count: $title';
  }

  @override
  String get featureTourAnalysisTitle => 'Suzu понимает ваши песни';

  @override
  String get featureTourAnalysisText =>
      'ИИ на телефоне один раз прослушивает каждую песню и отмечает стиль, настроение, темп, тональность и язык пения.';

  @override
  String get featureTourMapTitle => 'Ваша музыка как маленький городок';

  @override
  String get featureTourMapText =>
      'Каждый район — это один из ваших стилей. Загляните в любой или нарисуйте прогулку, и Suzu сыграет песни по пути.';

  @override
  String get featureTourMapCaption => 'Песни играют в порядке вашей прогулки';

  @override
  String get featureTourSmartTitle => 'Плейлисты, которые обновляются сами';

  @override
  String get featureTourSmartText =>
      'Задайте правила один раз, например настроение и темп. Новые подходящие песни добавятся сами.';

  @override
  String get featureTourEffectsTitle => 'Любая песня зазвучит по-вашему';

  @override
  String get featureTourEffectsText =>
      'В EQ & FX есть одиннадцать эффектов и готовые звуки. Сохраняйте свои звуки или саму песню новым файлом.';

  @override
  String get featureTourChordsTitle => 'Подыгрывайте по аккордам';

  @override
  String get featureTourChordsText =>
      'Смотрите аккорды по ходу песни для гитары, пианино, баса или укулеле. Suzu назовёт повторяющиеся аккорды, а касание перенесёт к ним.';

  @override
  String get featureTourSimilarTitle => 'Похожие песни';

  @override
  String get featureTourSimilarText =>
      'Включайте песни, похожие на любимую, или перемешивайте так, чтобы каждая плавно вела к следующей.';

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
  String get featureTourSampleStyle => 'Дрим-поп';

  @override
  String get featureTourSampleSound => 'Ночная дорога';

  @override
  String featureTourRuleMood(String mood) {
    return 'Настроение: $mood';
  }

  @override
  String featureTourRuleTempo(String tempo) {
    return 'Темп ниже $tempo';
  }

  @override
  String get featureTourJoinCaption => 'Новые подходящие песни добавляются сами';

  @override
  String featureTourInstruments(String guitar, String piano, String bass, String ukulele) {
    return '$guitar · $piano · $bass · $ukulele';
  }

  @override
  String featureTourMoreLike(String title) {
    return 'Похожие на «$title»';
  }

  @override
  String get featureTourShuffleCaption =>
      'Перемешать по похожести: каждая следующая песня похожа на предыдущую';

  @override
  String get settingsGroupAbout => 'О приложении';

  @override
  String get settingsAbout => 'О приложении и благодарности';

  @override
  String get settingsAboutSubtitle => 'Что нового, лицензии';

  @override
  String get settingsEssentiaCredit =>
      'Анализ музыки: Essentia (MTG, Universitat Pompeu Fabra), CC BY-NC-SA 4.0';

  @override
  String settingsVersion(String version) {
    return 'Версия $version';
  }

  @override
  String get settingsOpenSourceTitle => 'Открытый код (GPL-3.0)';

  @override
  String get settingsCreditsHeader => 'Благодарности';

  @override
  String get settingsCreditEssentiaModels => 'Модели Essentia';

  @override
  String get settingsCreditEssentiaModelsText =>
      'Стиль, вокал, настроение, танцевальность, вечеринка, акустика, электроника и инструменты. CC BY-NC-SA 4.0';

  @override
  String get settingsCreditEssentiaLibrary => 'Библиотека Essentia';

  @override
  String get settingsCreditEssentiaLibraryText => 'Темп и тональность. AGPL-3.0';

  @override
  String get settingsCreditWhisper => 'Whisper';

  @override
  String get settingsCreditWhisperText =>
      'Язык пения: модель «base» от OpenAI, запущенная через whisper.cpp. MIT';

  @override
  String get settingsCreditChordMini => 'ChordMini';

  @override
  String get settingsCreditChordMiniText => 'Аккорды: модель BTC от Jonggwon Park и других. MIT';

  @override
  String get settingsCreditTsumugi => 'Tsumugi Chords';

  @override
  String get settingsCreditTsumugiText => 'Подробные аккорды. CC BY-NC 4.0';

  @override
  String get settingsFontsHeader => 'Шрифты и значки';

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
  String get settingsAllLicences => 'Все лицензии открытого кода';

  @override
  String get settingsOpenSourceRowSubtitle => 'Посмотреть код';

  @override
  String get aboutSourceSheetTitle => 'Бесплатно и с открытым кодом';

  @override
  String get aboutSourceSheetSubtitle => 'GNU General Public License 3.0 (GPL-3.0)';

  @override
  String get aboutSourceFactRead => 'Код может прочитать каждый';

  @override
  String get aboutSourceFactReadText =>
      'Поэтому любой может проверить, что приложение делает с вашей музыкой и данными.';

  @override
  String get aboutSourceFactShare => 'Любой может изменять и распространять';

  @override
  String get aboutSourceFactShareText =>
      'Изменённые версии должны оставаться открытыми под той же лицензией.';

  @override
  String get aboutSourceClose => 'Закрыть';

  @override
  String get aboutSourceOpenCode => 'Открыть код';

  @override
  String get aboutPrivacyPolicy => 'Политика конфиденциальности';

  @override
  String get aboutPrivacyPolicySubtitle => 'Что Suzu читает, хранит и отправляет';

  @override
  String aboutSourceNotOpened(String address) {
    return 'Ни одно приложение не смогло открыть $address';
  }

  @override
  String aboutWhatsNewHeader(String version) {
    return 'Что нового в $version';
  }

  @override
  String get aboutWhatsNewSeeAll => 'Все изменения';

  @override
  String get aboutCreditAutoEq => 'AutoEq';

  @override
  String get aboutCreditAutoEqText =>
      'Коррекция наушников от Jaakko Pasanen по измерениям oratory1990 и crinacle. MIT';

  @override
  String get settingsReanalyse => 'Проанализировать заново';

  @override
  String get settingsReanalyseSubtitle => 'Прослушать все песни ещё раз';

  @override
  String get settingsReanalyseTitle => 'Проанализировать медиатеку заново?';

  @override
  String settingsReanalyseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Приложение снова прослушает все $count песни и заново определит стиль, язык, настроение, инструменты, темп и тональность.',
      many:
          'Приложение снова прослушает все $count песен и заново определит стиль, язык, настроение, инструменты, темп и тональность.',
      few:
          'Приложение снова прослушает все $count песни и заново определит стиль, язык, настроение, инструменты, темп и тональность.',
      one:
          'Приложение снова прослушает песни ($count) и заново определит стиль, язык, настроение, инструменты, темп и тональность.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseFactTime => 'Это займёт время';

  @override
  String get settingsReanalyseFactTimeText =>
      'Прослушивается каждая песня, поэтому большая медиатека займёт больше времени';

  @override
  String get settingsReanalyseFactBackground => 'Идёт в фоне';

  @override
  String get settingsReanalyseFactBackgroundText => 'Можно продолжать слушать.';

  @override
  String get settingsReanalyseFactBackgroundCharging =>
      'Только во время зарядки, как вы выбрали. Можно продолжать слушать.';

  @override
  String get settingsReanalyseFactFixes => 'Ваши исправления сохранятся';

  @override
  String settingsReanalyseFactFixesText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count песни с изменёнными тегами сохранят ваш ответ. Новый анализ никогда не перезаписывает исправления.',
      many:
          '$count песен с изменёнными тегами сохранят ваш ответ. Новый анализ никогда не перезаписывает исправления.',
      few:
          '$count песни с изменёнными тегами сохранят ваш ответ. Новый анализ никогда не перезаписывает исправления.',
      one:
          '$count песня с изменёнными тегами сохранит ваш ответ. Новый анализ никогда не перезаписывает исправления.',
      zero: 'Изменённые вами теги никогда не перезаписываются.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseCancel => 'Отмена';

  @override
  String get settingsReanalyseConfirm => 'Проанализировать';

  @override
  String get settingsReanalyseStarted => 'Повторный анализ начат. Он идёт в фоне.';

  @override
  String get settingsReanalyseStop => 'Отмена';

  @override
  String get settingsReanalyseStopped =>
      'Повторный анализ остановлен. Песни, до которых он не дошёл, сохраняют свои теги.';

  @override
  String get settingsThemeAmoled => 'Чёрная AMOLED';

  @override
  String get settingsThemeSheetSubtitle => 'Меняет цвета всего приложения.';

  @override
  String get settingsThemeDone => 'Готово';

  @override
  String get settingsThemeSystemNoteNowDark =>
      'Светлая или тёмная, как в телефоне. Сейчас: тёмная.';

  @override
  String get settingsThemeSystemNoteNowLight =>
      'Светлая или тёмная, как в телефоне. Сейчас: светлая.';

  @override
  String get settingsThemeSystemNowDark => 'Как в системе · сейчас тёмная';

  @override
  String get settingsThemeSystemNowLight => 'Как в системе · сейчас светлая';

  @override
  String get settingsAppLanguage => 'Язык приложения';

  @override
  String settingsAppLanguagePhone(String language) {
    return 'Язык телефона ($language)';
  }

  @override
  String get appLanguageOwnName => 'Русский';

  @override
  String get appLanguagePhoneTitle => 'Язык телефона';

  @override
  String appLanguagePhoneNote(String language) {
    return '$language, из настроек телефона';
  }

  @override
  String get appLanguageSearchHint => 'Найти язык';

  @override
  String appLanguageNoMatch(String query) {
    return 'Нет языка по запросу «$query»';
  }

  @override
  String get appLanguageNoMatchHint => 'Попробуйте название на английском, например German.';

  @override
  String get settingsCreditInstruments => 'Модель инструментов';

  @override
  String get settingsCreditInstrumentsText =>
      'Обучена на наборе данных MTG-Jamendo (Pablo Alonso, MTG). CC BY-NC-SA 4.0';

  @override
  String get settingsLibrariesHeader => 'Библиотеки';

  @override
  String get settingsLicenceMit => 'MIT License';

  @override
  String get settingsLicenceBsd3 => 'BSD 3-Clause License';

  @override
  String get settingsLicencePublicDomain => 'Общественное достояние';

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
    return 'Новый плейлист $number';
  }

  @override
  String get homeRecentlyPlayed => 'Недавно прослушанное';

  @override
  String get homeRecentEmpty => 'Здесь будут песни, которые вы слушаете.';

  @override
  String get homeFavourites => 'Избранное';

  @override
  String get homeFavouritesEmpty => 'Нажмите на сердечко у любой песни, чтобы она осталась здесь.';

  @override
  String get homeMostPlayed => 'Чаще всего в этом месяце';

  @override
  String get homeMostPlayedEmpty =>
      'Самые частые песни появятся здесь через несколько дней прослушивания.';

  @override
  String get homeMostPlayedNoHistory =>
      'Самые частые песни появятся здесь, когда вы начнёте слушать.';

  @override
  String homePlayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count прослушивания',
      many: '$count прослушиваний',
      few: '$count прослушивания',
      one: '$count прослушивание',
    );
    return '$_temp0';
  }

  @override
  String homePlaySong(String title) {
    return 'Играть «$title»';
  }

  @override
  String get homeMoreLikeTitle => 'Похожее на то, что вы слушали';

  @override
  String homeMoreLikeSubtitle(String title) {
    return 'Близко по звучанию к «$title»';
  }

  @override
  String homeMixTitle(String mood, String names) {
    return '$mood · $names и другие';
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
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 · подобраны по звучанию';
  }

  @override
  String get homeMixWhyLibrary => 'Подобрано по звучанию из вашей медиатеки.';

  @override
  String homeMixWhyRecent(String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'это утро',
      'afternoon': 'этот день',
      'other': 'этот вечер',
    });
    return 'Звучит близко к вашим последним песням — на $_temp0.';
  }

  @override
  String get homeMixWhyLateNight => 'Спокойные миксы на позднюю ночь, по мотивам последних песен.';

  @override
  String homeSeeAllMixes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Посмотреть все $count микса',
      many: 'Посмотреть все $count миксов',
      few: 'Посмотреть все $count микса',
      one: 'Посмотреть все миксы: $count',
    );
    return '$_temp0';
  }

  @override
  String get homeHideRow => 'Скрыть этот ряд';

  @override
  String homeMixHidden(String title) {
    return 'Ряд «$title» скрыт. На главную он не вернётся.';
  }

  @override
  String homeRowHidden(String title) {
    return 'Ряд «$title» скрыт';
  }

  @override
  String homeCollapseRow(String title) {
    return 'Свернуть «$title»';
  }

  @override
  String homeExpandRow(String title) {
    return 'Развернуть «$title»';
  }

  @override
  String homeRowMoreFor(String title) {
    return 'Ещё для «$title»';
  }

  @override
  String get homeAccessLostTitle => 'Доступ к музыке отключён';

  @override
  String get homeAccessLostMessage =>
      'Android отключил его, обычно после обновления системы. Пока доступа нет, приложение не может играть и искать песни.';

  @override
  String get homeAccessTurnOn => 'Включить снова';

  @override
  String get homeNoMusicTitle => 'На телефоне не найдено музыки';

  @override
  String get homeNoMusicMessage =>
      'Приложение искало в папках Music и Download. Положите песни туда или выберите папку с вашей музыкой.';

  @override
  String get homeChooseFolder => 'Выбрать папку с музыкой';

  @override
  String get homeScanAgain => 'Сканировать снова';

  @override
  String get homeLoadError => 'Не удалось загрузить главную';

  @override
  String get homeTryAgain => 'Повторить';

  @override
  String homeMixWhyRecentStyle(String style, String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'это утро',
      'afternoon': 'этот день',
      'other': 'этот вечер',
    });
    return 'Звучит близко к вашим последним песням в стиле $style — на $_temp0.';
  }

  @override
  String homeMixWhyLateNightStyle(String style) {
    return 'Спокойные миксы на позднюю ночь, после ваших песен в стиле $style.';
  }

  @override
  String get homeYourLibrary => 'Ваша медиатека';

  @override
  String get homeTileShuffleAll => 'Всё вперемешку';

  @override
  String get homeTileFavouritesHint => 'Ваши сердечки';

  @override
  String get homeTileFolders => 'Папки';

  @override
  String homeTileFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count папки',
      many: '$count папок',
      few: '$count папки',
      one: '$count папка',
    );
    return '$_temp0';
  }

  @override
  String homeTileProgressionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count в ваших песнях',
      many: '$count в ваших песнях',
      few: '$count в ваших песнях',
      one: '$count в ваших песнях',
      zero: 'Пока нет',
    );
    return '$_temp0';
  }

  @override
  String get playlistsExportAll => 'Экспортировать все плейлисты';

  @override
  String get playlistsNew => 'Новый плейлист';

  @override
  String get playlistsFavourites => 'Избранное';

  @override
  String get playlistsFavouritesHint => 'Понравившиеся · нажмите на сердечко у любой песни';

  @override
  String get playlistsNone => 'Плейлистов пока нет. Нажмите «Новый плейлист», чтобы создать.';

  @override
  String playlistsRowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
      zero: 'Пока нет песен',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsAndLength(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 · $length';
  }

  @override
  String playlistsMinutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String playlistsHoursMinutes(int hours, int minutes) {
    return '$hours ч $minutes мин';
  }

  @override
  String playlistsPlay(String name) {
    return 'Играть «$name»';
  }

  @override
  String playlistsPlaying(String name) {
    return 'Играет «$name»';
  }

  @override
  String playlistsNoSongsIn(String name) {
    return 'В «$name» пока нет песен';
  }

  @override
  String get playlistsOpenMenu => 'Открыть меню';

  @override
  String get playlistsAddSongs => 'Добавить песни';

  @override
  String addSongsTitle(String name) {
    return 'Добавить песни в «$name»';
  }

  @override
  String addSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Сейчас в нём $_temp0';
  }

  @override
  String get addSongsSearch => 'Поиск по вашим песням';

  @override
  String addSongsAlreadyIn(String artist) {
    return '$artist · уже есть';
  }

  @override
  String addSongsNone(String query) {
    return 'Нет песен по запросу «$query».';
  }

  @override
  String addSongsMore(int shown, int count) {
    return 'Показано $shown из $count песен. Введите запрос, чтобы найти другие.';
  }

  @override
  String addSongsDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'В «$name» добавлено: $_temp0';
  }

  @override
  String get addSongsPick => 'Выберите песни';

  @override
  String addSongsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавить $count песни',
      many: 'Добавить $count песен',
      few: 'Добавить $count песни',
      one: 'Добавить $count песню',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Здесь $count песни',
      many: 'Здесь $count песен',
      few: 'Здесь $count песни',
      one: 'Здесь $count песня',
    );
    return '$_temp0';
  }

  @override
  String playlistsCountAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 · уже есть';
  }

  @override
  String get playlistsRename => 'Переименовать';

  @override
  String get playlistsReorder => 'Изменить порядок';

  @override
  String get playlistsSelectSongs => 'Выбрать песни';

  @override
  String get playlistsShuffleOptions => 'Параметры перемешивания';

  @override
  String get playlistsSortMyOrder => 'Мой порядок';

  @override
  String get playlistsSortMyOrderHint =>
      'Удерживайте песню и перетаскивайте, чтобы изменить порядок';

  @override
  String playlistsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total песен',
      many: '$total песен',
      few: '$total песен',
      one: '$total песни',
    );
    return '$shown из $_temp0';
  }

  @override
  String smartShownOfSoFar(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total песен',
      many: '$total песен',
      few: '$total песен',
      one: '$total песни',
    );
    return 'Пока $shown из $_temp0';
  }

  @override
  String playlistsCountAndLength(String count, String length) {
    return '$count · $length';
  }

  @override
  String get smartNote => 'Собран по вашим правилам. Обновляется сам.';

  @override
  String get smartNoteAiTags =>
      'Собран по вашим правилам. Использует ИИ-теги с вашими исправлениями и обновляется при изменении тегов.';

  @override
  String get playlistsExport => 'Экспорт';

  @override
  String get playlistsDelete => 'Удалить';

  @override
  String playlistsCreated(String name) {
    return 'Создан плейлист «$name»';
  }

  @override
  String get playlistsOpen => 'Открыть';

  @override
  String playlistsDeleted(String name) {
    return 'Плейлист «$name» удалён';
  }

  @override
  String playlistsRenamed(String name) {
    return 'Переименован в «$name»';
  }

  @override
  String playlistsUndoNameTaken(String name) {
    return 'Не удалось отменить. Имя «$name» теперь у другого плейлиста.';
  }

  @override
  String playlistsRemoved(String title) {
    return 'Убрано: «$title»';
  }

  @override
  String get playlistsDone => 'Готово';

  @override
  String get playlistsOrderSaved => 'Новый порядок сохранён';

  @override
  String playlistsSortedBy(String sort) {
    return 'Песни отсортированы: $sort';
  }

  @override
  String get playlistsFilterIsOn => 'Включён фильтр';

  @override
  String get playlistsUseMyOrder => 'Мой порядок';

  @override
  String playlistsDragMode(String songs, String name) {
    return 'Режим перетаскивания. $songs в «$name». «Готово» вверху справа.';
  }

  @override
  String playlistsSongAt(String title, int place, int total) {
    return '$title, позиция $place из $total';
  }

  @override
  String playlistsSongPlace(int place, int total) {
    return 'Позиция $place из $total';
  }

  @override
  String get playlistsMoveSongs => 'Переместить песни';

  @override
  String get playlistsOrderUp => 'Переместить вверх';

  @override
  String get playlistsOrderDown => 'Переместить вниз';

  @override
  String get playlistsRemoveFromPlaylist => 'Убрать из плейлиста';

  @override
  String get playlistsEmptyTitle => 'Пока нет песен';

  @override
  String get playlistsEmptyText => 'Откройте ⋮ › «Добавить в плейлист» у любой песни.';

  @override
  String get playlistsGoToSongs => 'К вашим песням';

  @override
  String get playlistsFavouritesEmptyTitle => 'Пока нет избранного';

  @override
  String get playlistsFavouritesEmptyText =>
      'Нажмите на сердечко у любой песни, чтобы она осталась здесь.';

  @override
  String get playlistsLoadFailed => 'Не удалось загрузить плейлисты';

  @override
  String get playlistsTryAgain => 'Повторить';

  @override
  String get playlistsNameNewTitle => 'Новый плейлист';

  @override
  String get playlistsNameRenameTitle => 'Переименовать плейлист';

  @override
  String get playlistsNameNewSubtitle =>
      'Он будет пустым. Добавляйте песни через ⋮ › «Добавить в плейлист» у любой песни.';

  @override
  String playlistsNameWithSongSubtitle(String title) {
    return 'Первой добавится песня «$title».';
  }

  @override
  String get playlistsNameField => 'Название';

  @override
  String get playlistsNameEmpty => 'Сначала введите название.';

  @override
  String playlistsNameTaken(String name) {
    return 'Плейлист «$name» у вас уже есть.';
  }

  @override
  String get playlistsCancel => 'Отмена';

  @override
  String get playlistsCreate => 'Создать';

  @override
  String get playlistsAddTitle => 'Добавить в плейлист';

  @override
  String get playlistsAddNewHint => 'Придумайте название — эта песня добавится первой';

  @override
  String playlistsRemovedSongsFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Из «$name» убрано: $_temp0';
  }

  @override
  String get smartSectionTitle => 'Умные плейлисты';

  @override
  String get smartSectionSubtitle => 'Собраны по вашим правилам.';

  @override
  String get smartNew => 'Новый умный плейлист';

  @override
  String get smartNewHint => 'Выберите правила, например «Язык — японский»';

  @override
  String get smartNewHintAiOff => 'Выберите правила, например «Оценка — 4 звезды и выше»';

  @override
  String get smartNeedsAi => 'Нужны ИИ-функции. Они выключены в настройках.';

  @override
  String get smartNeedsAiTitle => 'Этому плейлисту нужны ИИ-функции';

  @override
  String smartNewNumbered(int number) {
    return 'Новый умный плейлист $number';
  }

  @override
  String smartCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
      zero: 'Нет подходящих песен',
    );
    return '$_temp0';
  }

  @override
  String smartCardCountSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пока $count песни',
      many: 'Пока $count песен',
      few: 'Пока $count песни',
      one: 'Пока $count песня',
      zero: 'Пока нет подходящих песен',
    );
    return '$_temp0';
  }

  @override
  String get smartRulesJoin => ' · ';

  @override
  String get smartValuesAnd => ' и ';

  @override
  String get smartValuesOr => ' или ';

  @override
  String smartFieldName(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Стиль',
      'mood': 'Настроение',
      'energy': 'Энергия',
      'instrument': 'Инструмент',
      'bpm': 'Темп (BPM)',
      'key': 'Тональность',
      'vocals': 'Вокал',
      'language': 'Язык',
      'artist': 'Исполнитель',
      'album': 'Альбом',
      'folder': 'Папка',
      'progression': 'Последовательность аккордов',
      'year': 'Год выпуска',
      'length': 'Длительность',
      'plays': 'Число прослушиваний',
      'liked': 'Избранное',
      'other': 'Оценка',
    });
    return '$_temp0';
  }

  @override
  String smartFieldWord(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Стиль',
      'mood': 'Настроение',
      'energy': 'Энергия',
      'instrument': 'Инструмент',
      'bpm': 'BPM',
      'key': 'Тональность',
      'vocals': 'Вокал',
      'language': 'Язык',
      'artist': 'Исполнитель',
      'album': 'Альбом',
      'folder': 'Папка',
      'progression': 'Аккорды',
      'year': 'Год',
      'length': 'Длительность',
      'plays': 'Прослушано',
      'liked': 'Избранное',
      'other': 'Оценка',
    });
    return '$_temp0';
  }

  @override
  String smartOpWord(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'is': '—',
      'isNot': '— не',
      'has': 'содержит',
      'hasNo': 'не содержит',
      'isIn': 'в',
      'isNotIn': 'не в',
      'below': 'ниже',
      'orMore': 'не меньше',
      'between': 'между',
      'before': 'до',
      'from': 'с',
      'moreThan': 'больше',
      'longerThan': 'Дольше',
      'shorterThan': 'Короче',
      'other': 'меньше',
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
      'style': 'Например, K-pop или Baroque',
      'mood': 'Спокойное, радостное, грустное, агрессивное, вечеринка, акустика',
      'energy': 'Спокойная, ровная или энергичная',
      'instrument': 'Пианино, синтезатор, ударные, гитара, скрипка',
      'bpm': 'Например, ниже 100 или 120 и выше',
      'key': 'Например, C major',
      'vocals': 'С пением или инструментал',
      'language': 'Язык пения, например японский',
      'artist': 'Один или несколько исполнителей',
      'album': 'Один или несколько альбомов',
      'folder': 'Где лежат файлы',
      'progression': 'Например, 1-5-6-4 · Прогрессия Axis',
      'year': 'Например, с 2015',
      'length': 'Например, короче 5:00',
      'plays': 'Например, больше 10 раз',
      'liked': 'Понравилась или нет',
      'other': 'Например, 4 звезды и выше',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValue(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'Спокойная',
      'steady': 'Ровная',
      'other': 'Энергичная',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValueLower(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'спокойная',
      'steady': 'ровная',
      'other': 'энергичная',
    });
    return '$_temp0';
  }

  @override
  String get smartVocalsYes => 'Да, есть пение';

  @override
  String get smartVocalsNo => 'Нет, инструментал';

  @override
  String get smartLikedYes => 'Нравится';

  @override
  String get smartLikedNo => 'Не отмечено';

  @override
  String get smartYes => 'да';

  @override
  String get smartNo => 'нет';

  @override
  String smartRatingValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 звёзд',
      'fourOrMore': '4 звезды и выше',
      'threeOrMore': '3 звезды и выше',
      'twoOrMore': '2 звезды и выше',
      'rated': 'С оценкой',
      'other': 'Без оценки',
    });
    return '$_temp0';
  }

  @override
  String smartRatingRuleValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 звёзд',
      'fourOrMore': '4 звезды и выше',
      'threeOrMore': '3 звезды и выше',
      'twoOrMore': '2 звезды и выше',
      'rated': 'любая',
      'other': 'нет',
    });
    return '$_temp0';
  }

  @override
  String get smartTopFolder => 'Music (верхняя папка)';

  @override
  String smartTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count раза',
      many: '$count раз',
      few: '$count раз',
      one: '$count раза',
    );
    return '$_temp0';
  }

  @override
  String smartBetweenValue(int from, int to) {
    return '$from и $to';
  }

  @override
  String smartOrMoreValue(int number) {
    return '$number или больше';
  }

  @override
  String smartLengthRange(String from, String to) {
    return 'от $from до $to';
  }

  @override
  String get smartLengthAny => 'Любая длительность';

  @override
  String smartLengthAndMore(String time) {
    return '$time+';
  }

  @override
  String get smartLengthNoShortest => 'Без минимальной длительности';

  @override
  String get smartLengthNoLongest => 'Без максимальной длительности';

  @override
  String smartSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours часа',
      many: '$hours часов',
      few: '$hours часа',
      one: '$hours час',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes минуты',
      many: '$minutes минут',
      few: '$minutes минуты',
      one: '$minutes минута',
    );
    return '$_temp0';
  }

  @override
  String smartSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds секунды',
      many: '$seconds секунд',
      few: '$seconds секунды',
      one: '$seconds секунда',
    );
    return '$_temp0';
  }

  @override
  String get smartEditRules => 'Изменить правила';

  @override
  String get smartRename => 'Переименовать';

  @override
  String get smartDelete => 'Удалить';

  @override
  String get smartEmptyTitle => 'Сейчас нет подходящих песен';

  @override
  String get smartEmptyText => 'Измените правила, чтобы подходило больше песен.';

  @override
  String get smartAnalysisRunning =>
      'Анализ ещё идёт, так что позже подходящих песен может стать больше.';

  @override
  String get smartBuilderEditTitle => 'Изменить правила';

  @override
  String get smartAiOffNote =>
      'ИИ-функции выключены, поэтому правила про стиль, настроение, инструменты, темп, тональность, вокал и язык нельзя добавить или изменить.';

  @override
  String get smartRulesHeading => 'Песни, подходящие под все правила';

  @override
  String get smartAiTag => 'ИИ-тег';

  @override
  String get smartRuleOff => 'Нельзя изменить, пока ИИ-функции выключены';

  @override
  String smartChangeRule(String rule) {
    return 'Изменить правило: $rule';
  }

  @override
  String smartRemoveRule(String rule) {
    return 'Убрать правило: $rule';
  }

  @override
  String smartRuleRemoved(String rule) {
    return 'Правило «$rule» убрано';
  }

  @override
  String smartNoRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Правил пока нет, поэтому подходят все $count песни. Добавьте правило, чтобы сузить выбор.',
      many:
          'Правил пока нет, поэтому подходят все $count песен. Добавьте правило, чтобы сузить выбор.',
      few:
          'Правил пока нет, поэтому подходят все $count песни. Добавьте правило, чтобы сузить выбор.',
      one: 'Правил пока нет, поэтому подходит $count песня. Добавьте правило, чтобы сузить выбор.',
      zero: 'Правил пока нет. Добавьте правило, чтобы отобрать песни.',
    );
    return '$_temp0';
  }

  @override
  String get smartAddRule => 'Добавить правило';

  @override
  String get smartNone => 'Нет';

  @override
  String smartPreviewMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'песни подходят',
      many: 'песен подходят',
      few: 'песни подходят',
      one: 'песня подходит',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'песни пока подходят',
      many: 'песен пока подходят',
      few: 'песни пока подходят',
      one: 'песня пока подходит',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '…и ещё $count песни',
      many: '…и ещё $count песен',
      few: '…и ещё $count песни',
      one: '…и ещё $count песня',
    );
    return '$_temp0';
  }

  @override
  String get smartNoMatchTitle => 'Нет подходящих песен';

  @override
  String get smartNoMatchText => 'Уберите правило или выберите в нём больше значений.';

  @override
  String get smartNoMusicTitle => 'В медиатеке пока нет музыки';

  @override
  String get smartNoMusicText =>
      'Подходящие под правила песни появятся здесь, когда приложение найдёт музыку.';

  @override
  String get smartNoMatchTextSoFar =>
      'Анализ ещё идёт, так что позже подходящих песен может стать больше. Уберите правило или выберите в нём больше значений.';

  @override
  String get smartSave => 'Сохранить';

  @override
  String get smartSaveChanges => 'Сохранить изменения';

  @override
  String get smartNeedRule => 'Сначала добавьте хотя бы одно правило';

  @override
  String smartSavedNew(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Плейлист «$name» сохранён · $_temp0';
  }

  @override
  String smartSaved(String name) {
    return 'Плейлист «$name» сохранён';
  }

  @override
  String get smartOpen => 'Открыть';

  @override
  String get smartAddRuleSubtitle => 'Песни должны подходить под все правила.';

  @override
  String get smartGroupAi => 'ИИ-теги';

  @override
  String get smartGroupChords => 'По аккордам';

  @override
  String get smartGroupFiles => 'Файлы и прослушивания';

  @override
  String get smartAiOffGroupNote =>
      'ИИ-функции выключены. Включите их в настройках, чтобы использовать эти правила.';

  @override
  String get smartFieldInUse => 'Уже есть · нажмите, чтобы изменить';

  @override
  String get smartFieldOffAi => 'Недоступно, пока ИИ-функции выключены';

  @override
  String get smartFromFiles => 'Из ваших музыкальных файлов.';

  @override
  String smartHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'mood': 'У песни может быть несколько настроений, например радостное и вечеринка.',
      'energy': 'По танцевальности и настроению, по шкале от спокойной до энергичной.',
      'language': 'Язык пения. Показывается, только если ИИ уверен.',
      'folder': 'Песни из подпапок тоже учитываются.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String smartHintBpm(int mediumFrom, int fastFrom) {
    return 'Удары в минуту. Медленно — меньше $mediumFrom, быстро — от $fastFrom.';
  }

  @override
  String smartYearHint(int withYear, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песен. Остальные никогда не подойдут.',
      many: '$count песен. Остальные никогда не подойдут.',
      few: '$count песен. Остальные никогда не подойдут.',
      one: '$count песни. Остальные никогда не подойдут.',
    );
    return 'Год в тегах есть у $withYear из $_temp0';
  }

  @override
  String get smartNoPlays => 'Истории прослушиваний пока нет. Счёт идёт с первого воспроизведения.';

  @override
  String smartSearchValues(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Поиск стилей',
      'key': 'Поиск тональностей',
      'language': 'Поиск языков',
      'artist': 'Поиск исполнителей',
      'album': 'Поиск альбомов',
      'other': 'Поиск папок',
    });
    return '$_temp0';
  }

  @override
  String smartMoreValues(int count) {
    return 'Ещё $count. Введите запрос, чтобы найти.';
  }

  @override
  String smartNoValues(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'ai': 'В ваших песнях пока ничего не обнаружено.',
      'other': 'В ваших песнях пока ничего нет.',
    });
    return '$_temp0';
  }

  @override
  String smartNothingCalled(String query) {
    return 'Ничего под названием «$query».';
  }

  @override
  String smartValueSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0';
  }

  @override
  String smartValueGroupSongs(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$group · $_temp0';
  }

  @override
  String smartNumberLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'bpm': 'BPM', 'plays': 'Раз', 'other': 'Год'});
    return '$_temp0';
  }

  @override
  String get smartFrom => 'От';

  @override
  String get smartTo => 'До';

  @override
  String get smartAnd => 'и';

  @override
  String smartLiveMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'песни подходят под это правило',
      many: 'песен подходят под это правило',
      few: 'песни подходят под это правило',
      one: 'песня подходит под это правило',
    );
    return '$_temp0';
  }

  @override
  String smartLiveMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'песни пока подходят под это правило',
      many: 'песен пока подходят под это правило',
      few: 'песни пока подходят под это правило',
      one: 'песня пока подходит под это правило',
    );
    return '$_temp0';
  }

  @override
  String get smartPickOneToCount => 'Выберите хотя бы одно, чтобы увидеть, сколько песен подходит';

  @override
  String get smartPickNumberToCount => 'Выберите число, чтобы увидеть, сколько песен подходит';

  @override
  String get smartPickLengthToCount =>
      'Передвиньте ползунок, чтобы увидеть, сколько песен подходит';

  @override
  String get smartCancel => 'Отмена';

  @override
  String get smartAddRuleButton => 'Добавить правило';

  @override
  String get smartDone => 'Готово';

  @override
  String get smartSongsWith => 'Песни, где есть';

  @override
  String get smartAnyOfThese => 'Любое из этих';

  @override
  String get smartAllOfThese => 'Все эти';

  @override
  String get smartHowItMatches => 'Как сравнивать';

  @override
  String get exportPlaylistTitle => 'Экспорт плейлиста';

  @override
  String get exportAllTitle => 'Экспорт всех плейлистов';

  @override
  String exportPlaylistSubtitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '«$name» · $_temp0';
  }

  @override
  String exportAllSubtitle(int playlistCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount плейлиста',
      many: '$playlistCount плейлистов',
      few: '$playlistCount плейлиста',
      one: '$playlistCount плейлист',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount песни',
      many: '$songCount песен',
      few: '$songCount песни',
      one: '$songCount песня',
    );
    return '$_temp0, $_temp1. Отдельный файл на каждый плейлист.';
  }

  @override
  String get exportWhoOpens => 'Кто откроет файл?';

  @override
  String get exportForPhone => 'Для другого приложения на этом телефоне';

  @override
  String get exportForPhoneHint => 'Указывает полный путь к каждой песне на телефоне';

  @override
  String get exportForComputer => 'Для компьютера';

  @override
  String get exportForComputerHint => 'Работает, если скопировать всю папку Music';

  @override
  String get exportFileLooks => 'Как выглядит файл';

  @override
  String get exportFirstFile => 'Первый файл';

  @override
  String exportMoreSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '…и ещё $_temp0';
  }

  @override
  String get exportFileNameSeparator => ' · ';

  @override
  String get exportSaveTo => 'Сохранить в';

  @override
  String get exportChange => 'Изменить';

  @override
  String exportChangeFolder(String folder) {
    return 'Изменить папку, сейчас $folder';
  }

  @override
  String get exportUtf8Note =>
      'Сохраняется как текст M3U8, поэтому японские и корейские названия не искажаются.';

  @override
  String get exportShare => 'Поделиться';

  @override
  String get exportSave => 'Сохранить';

  @override
  String exportSaved(String name, int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Плейлист «$name» экспортирован ($_temp0) в папку «$folder»';
  }

  @override
  String exportSavedAll(int playlistCount, int songCount, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount плейлиста',
      many: '$playlistCount плейлистов',
      few: '$playlistCount плейлиста',
      one: '$playlistCount плейлист',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songCount,
      locale: localeName,
      other: '$songCount песни',
      many: '$songCount песен',
      few: '$songCount песни',
      one: '$songCount песня',
    );
    return 'Экспортировано: $_temp0 ($_temp1) в папку «$folder»';
  }

  @override
  String get exportFailed => 'Не удалось сохранить файл. Повторите попытку.';

  @override
  String get exportLoadFailed => 'Не удалось загрузить песни для экспорта.';

  @override
  String get exportNothing => 'Нет песен для экспорта.';

  @override
  String get exportFallbackFileName => 'Плейлист';

  @override
  String exportSnapshotNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Сохраняются песни, которые в нём сейчас: $_temp0. Позже файл не изменится.';
  }

  @override
  String get exportSnapshotNoteAll =>
      'Умные плейлисты сохраняют песни, которые в них сейчас. Позже файлы не изменятся.';

  @override
  String exportChoiceTitle(String name) {
    return 'Экспорт «$name»';
  }

  @override
  String exportChoiceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0. Что сохранить?';
  }

  @override
  String get exportChoiceFile => 'Только файл плейлиста';

  @override
  String get exportChoiceFileHint => 'Небольшой файл .m3u8. Песни остаются на месте.';

  @override
  String get exportChoiceZip => 'Плейлист и его песни';

  @override
  String exportChoiceZipHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файлами песен',
      many: '$count файлами песен',
      few: '$count файлами песен',
      one: '$count файлом песни',
    );
    return 'Один .zip с файлом плейлиста и $_temp0';
  }

  @override
  String exportChoiceZipHintSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файлами песен',
      many: '$count файлами песен',
      few: '$count файлами песен',
      one: '$count файлом песни',
    );
    return 'Один .zip с файлом плейлиста и $_temp0 · $size';
  }

  @override
  String exportChoiceSnapshot(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Сохраняются песни, которые в нём сейчас: $_temp0.';
  }

  @override
  String exportMegabytes(int count) {
    return '$count МБ';
  }

  @override
  String exportGigabytes(String amount) {
    return '$amount ГБ';
  }

  @override
  String exportZipTitle(String file) {
    return 'Сохранить «$file»';
  }

  @override
  String exportZipSubtitle(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файла',
      many: '$count файлов',
      few: '$count файла',
      one: '$count файл',
    );
    return '$_temp0 · $size';
  }

  @override
  String get exportZipInside => 'Внутри .zip';

  @override
  String exportZipMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файла песен',
      many: '$count файлов песен',
      few: '$count файла песен',
      one: '$count файл песни',
    );
    return '…и ещё $_temp0';
  }

  @override
  String get exportZipNote =>
      'Файл плейлиста указывает на песни рядом с ним, поэтому работает, куда бы ни распаковали .zip.';

  @override
  String get exportZipDownload => 'Download';

  @override
  String get exportCancel => 'Отмена';

  @override
  String exportZipSaving(String done, String total) {
    return 'Сохранение… $done из $total';
  }

  @override
  String exportZipSaved(String file, String folder) {
    return 'Файл «$file» сохранён в папку «$folder»';
  }

  @override
  String get exportZipStopped => 'Экспорт остановлен. Ничего не сохранено.';

  @override
  String exportZipLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файла песен не читаются, поэтому пропущены.',
      many: '$count файлов песен не читаются, поэтому пропущены.',
      few: '$count файла песен не читаются, поэтому пропущены.',
      one: '$count файл песни не читается, поэтому пропущен.',
    );
    return '$_temp0';
  }

  @override
  String exportZipNoSpace(String size) {
    return 'Не хватает места для $size. Ничего не сохранено.';
  }

  @override
  String exportZipTooLarge(String size) {
    return 'Это хранилище не может вместить файл размером $size. Ничего не сохранено.';
  }

  @override
  String exportZipSongUnreadable(String file) {
    return 'Не удалось прочитать «$file». Ничего не сохранено.';
  }

  @override
  String get exportZipFolderGone => 'Не удалось сохранить в эту папку. Ничего не сохранено.';

  @override
  String get exportZipFailed => 'Не удалось сохранить .zip. Ничего не сохранено.';

  @override
  String exportZipInterrupted(String file) {
    return 'Приложение закрылось до того, как сохранился файл «$file». Экспортируйте снова.';
  }

  @override
  String get searchFieldLabel => 'Поиск песен, исполнителей, альбомов, плейлистов и текстов';

  @override
  String get searchFieldHint => 'Песни, исполнители, альбомы, тексты';

  @override
  String get searchClearField => 'Очистить поиск';

  @override
  String get searchRecent => 'Недавние запросы';

  @override
  String get searchClear => 'Очистить';

  @override
  String get searchRecentEmpty => 'Здесь будут ваши запросы. Они остаются только на этом телефоне.';

  @override
  String searchRemoveRecent(String query) {
    return 'Убрать «$query» из недавних запросов';
  }

  @override
  String get searchRecentCleared => 'Недавние запросы очищены';

  @override
  String get searchBrowseBy => 'Обзор по';

  @override
  String get searchBrowseStyles => 'Стили';

  @override
  String get searchBrowseLanguages => 'Языки пения';

  @override
  String searchChipLabel(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$label, $_temp0';
  }

  @override
  String get searchGroupSongs => 'Песни';

  @override
  String get searchGroupArtists => 'Исполнители';

  @override
  String get searchGroupAlbums => 'Альбомы';

  @override
  String get searchGroupPlaylists => 'Плейлисты';

  @override
  String get searchSeeAll => 'Показать все';

  @override
  String get searchShowLess => 'Показать меньше';

  @override
  String searchArtistAndAlbum(String artist, String album) {
    return '$artist · $album';
  }

  @override
  String searchNoResults(String query) {
    return 'Нет результатов по запросу «$query»';
  }

  @override
  String get searchNoResultsHint =>
      'Проверьте написание или попробуйте меньше слов, имя исполнителя или строку из текста песни.';

  @override
  String get searchClearSearch => 'Очистить поиск';

  @override
  String get searchLoadFailed => 'Не удалось загрузить медиатеку для поиска';

  @override
  String searchArtistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Исполнитель · $_temp0';
  }

  @override
  String searchAlbumRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Альбом · $_temp0';
  }

  @override
  String searchFavouritesRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
      zero: 'Песни с сердечком',
    );
    return 'Плейлист · $_temp0';
  }

  @override
  String searchPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
      zero: 'Пока нет песен',
    );
    return 'Плейлист · $_temp0';
  }

  @override
  String searchSmartPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Умный плейлист · $_temp0';
  }

  @override
  String searchSoundMixRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Микс по звучанию · $_temp0';
  }

  @override
  String get searchBrowseNoteAnalysing => 'Учтены только уже проанализированные песни.';

  @override
  String get searchBrowseHoldHint => 'Удерживайте язык, чтобы скрыть его.';

  @override
  String searchHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Остаются $count песни',
      many: 'Остаются $count песен',
      few: 'Остаются $count песни',
      one: 'Остаётся $count песня',
    );
    return '«$label» скрыт. $_temp0.';
  }

  @override
  String get searchVocals => 'Вокал';

  @override
  String get searchInstrumental => 'Инструментал';

  @override
  String get searchClearBlocks => 'Сбросить всё';

  @override
  String searchJoin(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {'and': 'и', 'other': 'или'});
    return '$_temp0';
  }

  @override
  String searchJoinLabel(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {
      'and': 'Объединено через «и». Изменить на «или»',
      'other': 'Объединено через «или». Изменить на «и»',
    });
    return '$_temp0';
  }

  @override
  String searchBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'стиль',
      'language': 'язык',
      'voice': 'голос',
      'mood': 'настроение',
      'other': 'инструмент',
    });
    return '$_temp0';
  }

  @override
  String searchRemoveBlock(String label, String kind) {
    return 'Убрать $label ($kind) из поиска';
  }

  @override
  String searchPhraseLanguage(String language) {
    return 'на языке: $language';
  }

  @override
  String get searchPhraseVocals => 'с вокалом';

  @override
  String get searchPhraseInstrumental => 'инструментал';

  @override
  String searchPhraseMood(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'спокойные',
      'happy': 'радостные',
      'sad': 'грустные',
      'aggressive': 'агрессивные',
      'party': 'для вечеринки',
      'other': 'акустические',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseMoodFeel(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'расслабленным настроением',
      'happy': 'радостным настроением',
      'sad': 'грустным настроением',
      'aggressive': 'агрессивным настроением',
      'party': 'настроением вечеринки',
      'other': 'акустическим звучанием',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseWithFeel(String feel) {
    return 'с $feel';
  }

  @override
  String searchPhraseInstrument(String instrument) {
    return 'с инструментом: $instrument';
  }

  @override
  String searchWordsOr(String left, String right) {
    return '$left или $right';
  }

  @override
  String searchWordsAnd(String left, String right) {
    return '$left и $right';
  }

  @override
  String searchWordsGroup(String words) {
    return '($words)';
  }

  @override
  String searchWordsEitherThenAll(String either, String rest) {
    return '$either, а также $rest';
  }

  @override
  String searchSentenceThatAre(String words) {
    return 'Песни: $words';
  }

  @override
  String searchSentence(String words) {
    return 'Песни $words';
  }

  @override
  String searchSentenceWithText(String sentence, String text) {
    return '$sentence, где есть «$text»';
  }

  @override
  String searchSentenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '· $_temp0';
  }

  @override
  String searchPlayingFromText(String text) {
    return 'Поиск «$text»';
  }

  @override
  String searchPlayingFromBlocks(String blocks) {
    return 'Поиск: $blocks';
  }

  @override
  String searchPlayingFromTextAndBlocks(String text, String blocks) {
    return 'Поиск «$text» · $blocks';
  }

  @override
  String searchOpenLabelPage(String label) {
    return 'Открыть страницу «$label»';
  }

  @override
  String get searchAddToSearch => 'Добавить в поиск:';

  @override
  String searchSuggestionMeta(String kind, int count) {
    return '· $kind · $count';
  }

  @override
  String searchSuggestionLabel(String label, String kind, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Добавить в поиск: $label, $kind, $_temp0';
  }

  @override
  String searchBlocksNoMatch(String blocks) {
    return 'Нет песен по запросу $blocks';
  }

  @override
  String searchBlocksNoMatchWithText(String blocks, String text) {
    return 'Нет песен по запросу $blocks и «$text»';
  }

  @override
  String get searchBlocksNoMatchHintMany =>
      'Уберите один из блоков выше или объедините их через «или».';

  @override
  String get searchBlocksNoMatchHintOne => 'Попробуйте другое слово или уберите блок выше.';

  @override
  String get searchSwitchToOr => 'Переключить на «или»';

  @override
  String searchFilterName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'voice': 'Голос',
      'style': 'Стиль',
      'language': 'Язык',
      'mood': 'Настроение',
      'other': 'Инструменты',
    });
    return '$_temp0';
  }

  @override
  String searchFilterPicked(String name, int count) {
    return '$name, выбрано: $count';
  }

  @override
  String get searchPickerFindStyle => 'Найти стиль';

  @override
  String get searchPickerFindInstrument => 'Найти инструмент';

  @override
  String get searchPickerHint => 'Нажмите, чтобы добавить. Нажмите на выбранное, чтобы убрать.';

  @override
  String get searchPickerFieldLabel => 'Найти метку для добавления';

  @override
  String searchPickerStylesCapped(int shown, int total) {
    return 'Показано $shown самых больших из $total стилей. Остальные найдутся по названию.';
  }

  @override
  String get searchPickerKeepTyping => 'Печатайте дальше, чтобы увидеть больше.';

  @override
  String searchPickerNone(String query) {
    return 'Нет метки, начинающейся с «$query»';
  }

  @override
  String get searchPickerNoneHint => 'В списке только метки, которые есть у ваших песен.';

  @override
  String get searchPickerNotAnalysed => 'Метки появятся здесь после анализа песен.';

  @override
  String searchPickerShowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песню',
    );
    return 'Показать $_temp0';
  }

  @override
  String get searchPickerDone => 'Готово';

  @override
  String get nowPlayingPlayingFrom => 'Источник';

  @override
  String get nowPlayingClose => 'Закрыть «Сейчас играет»';

  @override
  String get nowPlayingNothing => 'Ничего не играет';

  @override
  String get nowPlayingAddFavourite => 'Добавить в избранное';

  @override
  String get nowPlayingRemoveFavourite => 'Убрать из избранного';

  @override
  String get nowPlayingAddedToFavourites => 'Добавлено в избранное';

  @override
  String get nowPlayingRemovedFromFavourites => 'Убрано из избранного';

  @override
  String get nowPlayingRepeatOff => 'Повтор выключен';

  @override
  String get nowPlayingRepeatAll => 'Повторять всё';

  @override
  String get nowPlayingRepeatOne => 'Повторять эту песню';

  @override
  String get aiTagOpenHint => 'открыть «О песне»';

  @override
  String get nowPlayingSeek => 'Позиция в песне';

  @override
  String nowPlayingSeekValue(String position, String duration) {
    return '$position из $duration';
  }

  @override
  String get nowPlayingMoreLikeThis => 'Похожие песни';

  @override
  String get nowPlayingSongInfo => 'О песне';

  @override
  String get nowPlayingQueue => 'Очередь';

  @override
  String nowPlayingMoreLikeSubtitle(String title) {
    return 'Песни из медиатеки, близкие по звучанию к «$title».';
  }

  @override
  String get nowPlayingVeryClose => 'Очень похоже';

  @override
  String get nowPlayingCloseMatch => 'Похоже';

  @override
  String get nowPlayingLooselySimilar => 'Отдалённо похоже';

  @override
  String get nowPlayingMoreLikeNone =>
      'Пока в медиатеке нет других песен, близких по звучанию к этой.';

  @override
  String get nowPlayingMoreLikeError => 'Не удалось найти похожие песни. Попробуйте позже.';

  @override
  String get nowPlayingPlayTheseNext => 'Играть их следующими';

  @override
  String nowPlayingUpNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Далее: $_temp0, похожие на эту';
  }

  @override
  String nowPlayingPlaySong(String title) {
    return 'Играть «$title»';
  }

  @override
  String nowPlayingSongInfoSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get nowPlayingRatingLabel => 'Ваша оценка · необязательно';

  @override
  String nowPlayingRateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars звезды',
      many: '$stars звёзд',
      few: '$stars звезды',
      one: '$stars звезда',
    );
    return '$_temp0';
  }

  @override
  String get nowPlayingRatingNote => 'Оценки можно использовать как фильтр в плейлистах.';

  @override
  String get nowPlayingRatingNoteRated =>
      'Нажмите на ту же звезду, чтобы сбросить. Оценки можно использовать как фильтр в плейлистах.';

  @override
  String get nowPlayingTagsLabel => 'Теги';

  @override
  String get nowPlayingNotAnalysed => 'Ещё не проанализирована';

  @override
  String get nowPlayingCantAnalyse => 'Не удаётся проанализировать';

  @override
  String get nowPlayingStyleLabel => 'Стиль';

  @override
  String get nowPlayingVoiceLabel => 'Голос';

  @override
  String get nowPlayingLanguageLabel => 'Язык';

  @override
  String get nowPlayingTempoLabel => 'Темп';

  @override
  String get nowPlayingKeyLabel => 'Тональность';

  @override
  String get nowPlayingMoodLabel => 'Настроение';

  @override
  String get nowPlayingEnergyLabel => 'Энергия';

  @override
  String get nowPlayingHintSure => 'Почти уверен';

  @override
  String get nowPlayingHintMaybe => 'Не уверен, грубая догадка';

  @override
  String get nowPlayingHintUnsure => 'Слишком неуверенно, чтобы назвать';

  @override
  String get nowPlayingFixedByYou => 'Исправлено вами';

  @override
  String get nowPlayingVocals => 'Вокал';

  @override
  String get nowPlayingInstrumental => 'Инструментал';

  @override
  String get nowPlayingLanguageUnsure => 'Неясно';

  @override
  String nowPlayingLanguageMaybe(String language) {
    return 'Возможно, $language, но уверенности мало';
  }

  @override
  String get nowPlayingNoSinging => 'Без пения';

  @override
  String nowPlayingTempo(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'медленный',
      'medium': 'средний',
      'other': 'быстрый',
    });
    return '$bpm BPM ($_temp0)';
  }

  @override
  String get nowPlayingEnergyCalm => 'Спокойная';

  @override
  String get nowPlayingEnergyEnergetic => 'Энергичная';

  @override
  String get nowPlayingFile => 'Файл';

  @override
  String get nowPlayingLength => 'Длительность';

  @override
  String get nowPlayingMenuLabel => 'Ещё';

  @override
  String get nowPlayingAdd => 'Добавить';

  @override
  String get nowPlayingAddLabel => 'Добавить в плейлист';

  @override
  String get sleepTimerTitle => 'Таймер сна';

  @override
  String get sleepTimerMenuOn => 'Таймер сна · вкл.';

  @override
  String get sleepTimerSubtitle => 'Музыка плавно затихнет и остановится.';

  @override
  String sleepTimerMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes минуты',
      many: '$minutes минут',
      few: '$minutes минуты',
      one: '$minutes минута',
    );
    return '$_temp0';
  }

  @override
  String get sleepTimerOneHour => '1 час';

  @override
  String get sleepTimerEndOfSong => 'До конца этой песни';

  @override
  String get sleepTimerTurnOff => 'Выключить таймер';

  @override
  String sleepTimerStopsIn(String time) {
    return 'Музыка остановится через $time';
  }

  @override
  String get sleepTimerStopsAfterSong => 'Музыка остановится после этой песни';

  @override
  String get sleepTimerCancel => 'Отмена';

  @override
  String get sleepTimerOff => 'Таймер сна выключен';

  @override
  String libraryJoined(String first, String second) {
    return '$first · $second';
  }

  @override
  String libraryChipCount(String label, int count) {
    return '$label  $count';
  }

  @override
  String get queueTitle => 'Очередь';

  @override
  String get queueClose => 'Закрыть очередь';

  @override
  String get queueNowPlaying => 'СЕЙЧАС ИГРАЕТ';

  @override
  String queuePlayingFrom(String listName) {
    return 'Источник: $listName';
  }

  @override
  String get queueAddedByYou => 'Добавлено вами';

  @override
  String queueAddedByYouCount(String songs) {
    return '$songs · дальше по очереди';
  }

  @override
  String get queueUpNext => 'Далее';

  @override
  String queueThenFrom(String listName) {
    return 'Затем: $listName';
  }

  @override
  String queueMoreSongs(int hidden) {
    String _temp0 = intl.Intl.pluralLogic(
      hidden,
      locale: localeName,
      other: 'Ещё $hidden песни',
      many: 'Ещё $hidden песен',
      few: 'Ещё $hidden песни',
      one: 'Ещё $hidden песня',
    );
    return '$_temp0';
  }

  @override
  String queueShowMore(int count) {
    return 'Показать ещё $count';
  }

  @override
  String get queuePlayNext => 'Играть следующей';

  @override
  String get queueRemove => 'Убрать';

  @override
  String queueRemoved(String title) {
    return 'Убрано: «$title»';
  }

  @override
  String queuePlaysNext(String title) {
    return 'Следующей сыграет «$title»';
  }

  @override
  String queuePlaysNextCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни сыграют следующими',
      many: '$count песен сыграют следующими',
      few: '$count песни сыграют следующими',
      one: '$count песня сыграет следующей',
    );
    return '$_temp0';
  }

  @override
  String queueDragHandle(String title) {
    return 'Переместить «$title». Удерживайте и перетащите.';
  }

  @override
  String get queueEmptyTitle => 'Дальше ничего нет';

  @override
  String get queueEmptyMessage => 'Когда эта песня закончится, музыка остановится.';

  @override
  String get queuePlayMoreLikeThis => 'Играть похожее';

  @override
  String queueHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни до этой',
      many: '$count песен до этой',
      few: '$count песни до этой',
      one: '$count песня до этой',
    );
    return '$_temp0';
  }

  @override
  String get queueNoHistory => 'Нет песен до этой';

  @override
  String queueHistoryShowingLast(int shown, int total) {
    return 'Показаны последние $shown из $total';
  }

  @override
  String queuePlaySong(String title) {
    return 'Играть «$title»';
  }

  @override
  String get queueClear => 'Очистить';

  @override
  String queueCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Убраны $count добавленные вами песни',
      many: 'Убрано $count добавленных вами песен',
      few: 'Убраны $count добавленные вами песни',
      one: 'Убрана добавленная вами песня ($count)',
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
      'calm': 'Спокойная',
      'steady': 'Ровная',
      'other': 'Энергичная',
    });
    return '$_temp0';
  }

  @override
  String tagFixTitle(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Не тот стиль?',
      'language': 'Не тот язык?',
      'vocals': 'С пением или без?',
      'bpm': 'Не тот темп?',
      'longFile': 'Микс или одно произведение?',
      'other': 'Не та тональность?',
    });
    return '$_temp0';
  }

  @override
  String tagFixSongLine(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get tagFixBackToSongInfo => 'Назад к «О песне»';

  @override
  String get aiTagMix => 'Микс из многих песен';

  @override
  String aiTagMixStyle(String style) {
    return 'Микс · $style';
  }

  @override
  String get songInfoLongFileLabel => 'Длинный файл';

  @override
  String get songInfoLongFileMix => 'Микс из многих песен';

  @override
  String get songInfoLongFileMixHint => 'Темп и тональность меняются от песни к песне';

  @override
  String get songInfoLongFileOnePiece => 'Одно произведение';

  @override
  String get songInfoLongFileOnePieceHint => 'Одна песня со своим темпом и тональностью';

  @override
  String songInfoAppSaid(String value) {
    return 'Приложение сказало: $value';
  }

  @override
  String get songInfoMixValue => 'Микс';

  @override
  String get songInfoMixChanges => 'Меняется от песни к песне';

  @override
  String get songInfoMixBlend => 'Среднее по всему миксу';

  @override
  String get songInfoMixBlendRough => 'Среднее по всему миксу, грубая догадка';

  @override
  String get songInfoMixLanguage => 'По одной части микса';

  @override
  String get tagFixAppGuessed => 'Приложение предположило';

  @override
  String tagFixLongMixNote(int minutes, String word) {
    return 'Дольше $minutes минут, и в названии есть «$word».';
  }

  @override
  String tagFixLongOnePieceNote(int minutes) {
    return 'Дольше $minutes минут, но в названии нет слов вроде «mix».';
  }

  @override
  String get tagFixThisIsMix => 'Это микс';

  @override
  String get tagFixThisIsMixDetail =>
      'Много песен в одном файле. Вместо темпа и тональности — «Микс», и он не попадает в фильтры по темпу и тональности.';

  @override
  String get tagFixThisIsOnePiece => 'Это одно произведение';

  @override
  String get tagFixThisIsOnePieceDetail =>
      'Одна длинная песня или произведение. Показываются её темп и тональность.';

  @override
  String get tagFixMarkedMix => 'Отмечено как микс';

  @override
  String get tagFixMarkedOnePiece => 'Отмечено как одно произведение';

  @override
  String get tagFixBackToApp => 'Вернуть догадку приложения';

  @override
  String get tagFixMixGuess => 'Микс (меняется от песни к песне)';

  @override
  String tagFixMixHeardTempo(int minutes, int bpm) {
    return 'В средней части ($minutes мин) услышано $bpm BPM.';
  }

  @override
  String tagFixMixHeardKey(int minutes, String key) {
    return 'В средней части ($minutes мин) услышано $key.';
  }

  @override
  String get tagFixAiGuessed => 'ИИ предположил';

  @override
  String get tagFixPickRight => 'Выберите правильный ответ';

  @override
  String tagFixStyleGuessNote(int percent) {
    return 'Песни показаны под каждой догадкой от $percent%.';
  }

  @override
  String tagFixPercent(int percent) {
    return '$percent%';
  }

  @override
  String tagFixLanguageSure(int percent) {
    return 'уверенность $percent%';
  }

  @override
  String tagFixLanguageTooUnsure(int percent) {
    return 'уверенность $percent%, слишком мало для показа';
  }

  @override
  String get tagFixNoSinging => 'Без пения';

  @override
  String get tagFixUnknown => 'Неизвестно';

  @override
  String get tagFixHasSinging => 'Есть пение';

  @override
  String get tagFixInstrumental => 'Инструментал';

  @override
  String tagFixTempoGuess(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'медленный',
      'medium': 'средний',
      'other': 'быстрый',
    });
    return 'Темп $bpm BPM ($_temp0)';
  }

  @override
  String tagFixKeyGuess(String key) {
    return 'Тональность: $key';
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
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'мажор', 'other': 'минор'});
    return '$note $_temp0';
  }

  @override
  String tagFixSearchHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Введите стиль, например K-pop',
      'other': 'Введите язык, например корейский',
    });
    return '$_temp0';
  }

  @override
  String tagFixSearchLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Поиск стилей',
      'other': 'Поиск языков',
    });
    return '$_temp0';
  }

  @override
  String tagFixAiGuessPercent(int percent) {
    return 'Догадка ИИ, $percent%';
  }

  @override
  String get tagFixTheAisGuess => 'Догадка ИИ';

  @override
  String get tagFixTheAppsGuess => 'Догадка приложения';

  @override
  String get tagFixKeepTyping => 'Печатайте дальше, чтобы увидеть больше.';

  @override
  String tagFixNoMatch(String field, String typed) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Ничего не начинается с «$typed». ИИ знает только фиксированный список стилей.',
      'other': 'Ничего не начинается с «$typed». ИИ знает только фиксированный список языков.',
    });
    return '$_temp0';
  }

  @override
  String get tagFixNoSingingChoice => 'В ней нет пения';

  @override
  String get tagFixNoSingingChoiceDetail => 'Отмечает как инструментал и убирает язык';

  @override
  String tagFixAlsoRemovesLanguage(String language) {
    return 'Язык ($language) тоже убирается';
  }

  @override
  String get tagFixTempoSlower => 'Медленнее на 1 BPM';

  @override
  String get tagFixTempoFaster => 'Быстрее на 1 BPM';

  @override
  String get tagFixTempoField => 'Темп в BPM';

  @override
  String get tagFixBpm => 'BPM';

  @override
  String get tagFixTempoHelp => 'Темп часто угадывается вдвое медленнее или быстрее настоящего.';

  @override
  String tagFixHalfTempo(int bpm) {
    return 'Вдвое меньше: $bpm BPM';
  }

  @override
  String tagFixDoubleTempo(int bpm) {
    return 'Вдвое больше: $bpm BPM';
  }

  @override
  String get tagFixSaveTempo => 'Сохранить темп';

  @override
  String get tagFixSaveKey => 'Сохранить тональность';

  @override
  String get tagFixKeyNote => 'Тоника';

  @override
  String tagFixScale(String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'Мажор', 'other': 'Минор'});
    return '$_temp0';
  }

  @override
  String get tagFixNone => 'Ничего из этого / не ставить тег';

  @override
  String tagFixNoneDetail(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Песня не попадёт ни в один стиль',
      'language': 'Язык не показывается',
      'vocals': 'Голос не показывается',
      'bpm': 'Темп не показывается',
      'other': 'Тональность не показывается',
    });
    return '$_temp0';
  }

  @override
  String get tagFixStaysInApp =>
      'Исправление остаётся в приложении. В файл музыки оно не записывается.';

  @override
  String tagFixStyleSet(String style) {
    return 'Стиль: $style';
  }

  @override
  String tagFixLanguageSet(String language) {
    return 'Язык: $language';
  }

  @override
  String tagFixMoodSet(String mood) {
    return 'Настроение: $mood';
  }

  @override
  String tagFixTempoSet(int bpm) {
    return 'Темп: $bpm BPM';
  }

  @override
  String tagFixKeySet(String key) {
    return 'Тональность: $key';
  }

  @override
  String tagFixTagRemoved(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Тег стиля убран',
      'language': 'Язык убран',
      'vocals': 'Тег голоса убран',
      'bpm': 'Тег темпа убран',
      'other': 'Тег тональности убран',
    });
    return '$_temp0';
  }

  @override
  String get tagFixMarkedInstrumental => 'Отмечено как инструментал';

  @override
  String get tagFixMarkedInstrumentalLanguageToo => 'Отмечено как инструментал. Язык тоже убран.';

  @override
  String get tagFixMarkedSinging => 'Отмечено, что есть пение';

  @override
  String tagFixAiSaid(String value) {
    return 'ИИ сказал: $value';
  }

  @override
  String get tagFixBackToAi => 'Вернуть догадку ИИ';

  @override
  String get tagFixLoadError => 'Не удалось загрузить теги песни.';

  @override
  String get tagFixSimilarTitle => 'Исправить и похожие песни?';

  @override
  String tagFixSimilarLanguage(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ещё $count похожие по звучанию песни помечены как $language. $language будет убран из них.',
      many:
          'Ещё $count похожих по звучанию песен помечены как $language. $language будет убран из них.',
      few:
          'Ещё $count похожие по звучанию песни помечены как $language. $language будет убран из них.',
      one: 'Ещё $count похожая по звучанию песня помечена как $language. $language будет убран.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarVoice(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ещё $count похожие по звучанию песни помечены как $language. Они станут инструменталом, а $language уберётся.',
      many:
          'Ещё $count похожих по звучанию песен помечены как $language. Они станут инструменталом, а $language уберётся.',
      few:
          'Ещё $count похожие по звучанию песни помечены как $language. Они станут инструменталом, а $language уберётся.',
      one:
          'Ещё $count похожая по звучанию песня помечена как $language. Она станет инструменталом, а $language уберётся.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarStyle(int count, String style) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ещё $count похожие по звучанию песни из той же папки помечены как $style. Теги стиля будут убраны.',
      many:
          'Ещё $count похожих по звучанию песен из той же папки помечены как $style. Теги стиля будут убраны.',
      few:
          'Ещё $count похожие по звучанию песни из той же папки помечены как $style. Теги стиля будут убраны.',
      one:
          'Ещё $count похожая по звучанию песня из той же папки помечена как $style. Тег стиля будет убран.',
    );
    return '$_temp0';
  }

  @override
  String tagFixTaggedLanguage(String language, int percent) {
    return 'Помечено: $language, уверенность $percent%';
  }

  @override
  String tagFixTaggedStyle(String style) {
    return 'Помечено: $style';
  }

  @override
  String get tagFixSimilarNote =>
      'Это лишь предложение по звучанию песен. Снимите отметку с тех, где всё верно.';

  @override
  String get tagFixNotNow => 'Не сейчас';

  @override
  String tagFixFixSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Исправить $count песни',
      many: 'Исправить $count песен',
      few: 'Исправить $count песни',
      one: 'Исправить $count песню',
      zero: 'Ничего не исправлять',
    );
    return '$_temp0';
  }

  @override
  String tagFixFixedMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Исправлено ещё $count песни',
      many: 'Исправлено ещё $count песен',
      few: 'Исправлены ещё $count песни',
      one: 'Исправлена ещё $count песня',
    );
    return '$_temp0';
  }

  @override
  String get queueAddedByYouBadge => 'Вы добавили';

  @override
  String get languageEn => 'Английский';

  @override
  String get languageZh => 'Китайский';

  @override
  String get languageDe => 'Немецкий';

  @override
  String get languageEs => 'Испанский';

  @override
  String get languageRu => 'Русский';

  @override
  String get languageKo => 'Корейский';

  @override
  String get languageFr => 'Французский';

  @override
  String get languageJa => 'Японский';

  @override
  String get languagePt => 'Португальский';

  @override
  String get languageTr => 'Турецкий';

  @override
  String get languagePl => 'Польский';

  @override
  String get languageCa => 'Каталанский';

  @override
  String get languageNl => 'Нидерландский';

  @override
  String get languageAr => 'Арабский';

  @override
  String get languageSv => 'Шведский';

  @override
  String get languageIt => 'Итальянский';

  @override
  String get languageId => 'Индонезийский';

  @override
  String get languageHi => 'Хинди';

  @override
  String get languageFi => 'Финский';

  @override
  String get languageVi => 'Вьетнамский';

  @override
  String get languageHe => 'Иврит';

  @override
  String get languageUk => 'Украинский';

  @override
  String get languageEl => 'Греческий';

  @override
  String get languageMs => 'Малайский';

  @override
  String get languageCs => 'Чешский';

  @override
  String get languageRo => 'Румынский';

  @override
  String get languageDa => 'Датский';

  @override
  String get languageHu => 'Венгерский';

  @override
  String get languageTa => 'Тамильский';

  @override
  String get languageNo => 'Норвежский';

  @override
  String get languageTh => 'Тайский';

  @override
  String get languageUr => 'Урду';

  @override
  String get languageHr => 'Хорватский';

  @override
  String get languageBg => 'Болгарский';

  @override
  String get languageLt => 'Литовский';

  @override
  String get languageLa => 'Латинский';

  @override
  String get languageMi => 'Маори';

  @override
  String get languageMl => 'Малаялам';

  @override
  String get languageCy => 'Валлийский';

  @override
  String get languageSk => 'Словацкий';

  @override
  String get languageTe => 'Телугу';

  @override
  String get languageFa => 'Персидский';

  @override
  String get languageLv => 'Латышский';

  @override
  String get languageBn => 'Бенгальский';

  @override
  String get languageSr => 'Сербский';

  @override
  String get languageAz => 'Азербайджанский';

  @override
  String get languageSl => 'Словенский';

  @override
  String get languageKn => 'Каннада';

  @override
  String get languageEt => 'Эстонский';

  @override
  String get languageMk => 'Македонский';

  @override
  String get languageBr => 'Бретонский';

  @override
  String get languageEu => 'Баскский';

  @override
  String get languageIs => 'Исландский';

  @override
  String get languageHy => 'Армянский';

  @override
  String get languageNe => 'Непальский';

  @override
  String get languageMn => 'Монгольский';

  @override
  String get languageBs => 'Боснийский';

  @override
  String get languageKk => 'Казахский';

  @override
  String get languageSq => 'Албанский';

  @override
  String get languageSw => 'Суахили';

  @override
  String get languageGl => 'Галисийский';

  @override
  String get languageMr => 'Маратхи';

  @override
  String get languagePa => 'Панджаби';

  @override
  String get languageSi => 'Сингальский';

  @override
  String get languageKm => 'Кхмерский';

  @override
  String get languageSn => 'Шона';

  @override
  String get languageYo => 'Йоруба';

  @override
  String get languageSo => 'Сомалийский';

  @override
  String get languageAf => 'Африкаанс';

  @override
  String get languageOc => 'Окситанский';

  @override
  String get languageKa => 'Грузинский';

  @override
  String get languageBe => 'Белорусский';

  @override
  String get languageTg => 'Таджикский';

  @override
  String get languageSd => 'Синдхи';

  @override
  String get languageGu => 'Гуджарати';

  @override
  String get languageAm => 'Амхарский';

  @override
  String get languageYi => 'Идиш';

  @override
  String get languageLo => 'Лаосский';

  @override
  String get languageUz => 'Узбекский';

  @override
  String get languageFo => 'Фарерский';

  @override
  String get languageHt => 'Гаитянский креольский';

  @override
  String get languagePs => 'Пушту';

  @override
  String get languageTk => 'Туркменский';

  @override
  String get languageNn => 'Нюнорск';

  @override
  String get languageMt => 'Мальтийский';

  @override
  String get languageSa => 'Санскрит';

  @override
  String get languageLb => 'Люксембургский';

  @override
  String get languageMy => 'Бирманский';

  @override
  String get languageBo => 'Тибетский';

  @override
  String get languageTl => 'Тагальский';

  @override
  String get languageMg => 'Малагасийский';

  @override
  String get languageAs => 'Ассамский';

  @override
  String get languageTt => 'Татарский';

  @override
  String get languageHaw => 'Гавайский';

  @override
  String get languageLn => 'Лингала';

  @override
  String get languageHa => 'Хауса';

  @override
  String get languageBa => 'Башкирский';

  @override
  String get languageJw => 'Яванский';

  @override
  String get languageSu => 'Сунданский';

  @override
  String get languageYue => 'Кантонский';

  @override
  String languageCodeFallback(String code) {
    return 'Код языка: $code';
  }

  @override
  String instrumentTagName(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'Пианино',
      'synth': 'Синтезатор',
      'drums': 'Ударные',
      'guitar': 'Гитара',
      'other': 'Скрипка',
    });
    return '$_temp0';
  }

  @override
  String instrumentTagNameLower(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'пианино',
      'synth': 'синтезатор',
      'drums': 'ударные',
      'guitar': 'гитара',
      'other': 'скрипка',
    });
    return '$_temp0';
  }

  @override
  String instrumentNoTag(String instrument) {
    return 'Нет: $instrument';
  }

  @override
  String tagKindName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'Стиль',
      'language': 'Язык',
      'mood': 'Настроение',
      'other': 'Инструмент',
    });
    return '$_temp0';
  }

  @override
  String get appSongInfoWrong => 'Неверно?';

  @override
  String get appSongInfoChange => 'Изменить';

  @override
  String get shuffleTitle => 'Перемешать';

  @override
  String get shuffleScopeWholeLibrary => 'Вся медиатека';

  @override
  String get shuffleKindOff => 'Выкл.';

  @override
  String get shuffleKindOffDetail => 'Песни играют по порядку списка';

  @override
  String get shuffleKindRandom => 'Перемешать';

  @override
  String get shuffleKindRandomDetail => 'Случайный порядок';

  @override
  String get shuffleKindSimilarity => 'Перемешать по похожести';

  @override
  String get shuffleKindSimilarityDetail =>
      'Каждая следующая песня похожа на предыдущую. Подбор тот же, что в «Похожие песни».';

  @override
  String shuffleButtonTooltip(String kind) {
    return 'Перемешивание: $kind';
  }

  @override
  String get onboardingWelcomeBody =>
      'Бесплатный плеер для ваших песен. Работает без интернета и понимает вашу музыку.';

  @override
  String get onboardingAccessBody =>
      'Android попросит доступ к «Музыка и аудио», чтобы приложение могло находить и играть песни на этом телефоне.';

  @override
  String get onboardingAccessFactOnlyAudio => 'Только музыка и аудиофайлы';

  @override
  String get onboardingAccessFactOnlyAudioHint => 'Не фото, видео и другие файлы.';

  @override
  String get onboardingAccessFactFilesKept => 'Ваши файлы остаются как есть';

  @override
  String get onboardingAccessFactFilesKeptHint =>
      'Приложение меняет или удаляет файл, только когда вы просите.';

  @override
  String get onboardingAccessFactNothingSent => 'Ничего никуда не отправляется';

  @override
  String get onboardingAccessFactNothingSentHint => 'Ваша музыка остаётся на этом телефоне.';

  @override
  String get onboardingDeniedBody =>
      'Без этого приложение не найдёт ни одной песни. Нажмите «Повторить» и выберите «Разрешить».';

  @override
  String get onboardingDeniedNote =>
      'Android спрашивает не больше двух раз. Потом доступ к музыке можно включить только в настройках телефона.';

  @override
  String get onboardingBlockedTitle => 'Включите доступ к музыке в настройках';

  @override
  String get onboardingBlockedBody =>
      'Android больше не спросит. Доступ всё равно можно включить в настройках телефона для этого приложения.';

  @override
  String onboardingBlockedStepOpen(String button) {
    return 'Нажмите $button.';
  }

  @override
  String onboardingBlockedStepPermissions(String permissions, String musicAndAudio) {
    return 'Нажмите $permissions, затем $musicAndAudio.';
  }

  @override
  String onboardingBlockedStepAllow(String allow) {
    return 'Выберите $allow и вернитесь. Приложение само пойдёт дальше.';
  }

  @override
  String get onboardingAndroidPermissions => 'Разрешения';

  @override
  String get onboardingAndroidMusicAndAudio => 'Музыка и аудио';

  @override
  String get onboardingAndroidAllow => 'Разрешить';

  @override
  String get onboardingFoldersBody =>
      'Снимите отметку с папок, которые не нужны в медиатеке, например с аудиокнигами или рингтонами. Они не попадут в песни и миксы.';

  @override
  String onboardingFoldersSummary(String songs, String folders) {
    return '$songs в $folders';
  }

  @override
  String onboardingFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count папках',
      many: '$count папках',
      few: '$count папках',
      one: '$count папке',
    );
    return '$_temp0';
  }

  @override
  String onboardingFoldersSummarySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пропущены $count папки. Их песни не попадают в приложение, но не удаляются.',
      many: 'Пропущено $count папок. Их песни не попадают в приложение, но не удаляются.',
      few: 'Пропущены $count папки. Их песни не попадают в приложение, но не удаляются.',
      one: 'Пропущена $count папка. Её песни не попадают в приложение, но не удаляются.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersSummaryAllTicked => 'Все отмечены';

  @override
  String onboardingFoldersLookLikeNotMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count папки похожи на аудиокниги или рингтоны, поэтому отметка с них снята.',
      many: '$count папок похожи на аудиокниги или рингтоны, поэтому отметка с них снята.',
      few: '$count папки похожи на аудиокниги или рингтоны, поэтому отметка с них снята.',
      one: '$count папка похожа на аудиокниги или рингтоны, поэтому отметка с неё снята.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersNoneLookLikeNotMusic =>
      'Ни одна из ваших папок не похожа на аудиокниги или рингтоны.';

  @override
  String onboardingFolderLooksLike(String kind) {
    return 'похоже на $kind';
  }

  @override
  String onboardingFolderRowHint(String songs, String looksLike) {
    return '$songs · $looksLike';
  }

  @override
  String get onboardingAnalysisBody =>
      'Приложение один раз прослушивает каждую песню и отмечает стиль, настроение и темп. На этом работают «Похожие песни» и миксы на главной.';

  @override
  String get onboardingAnalysisFactOnPhone => 'На этом телефоне';

  @override
  String get onboardingAnalysisFactOnPhoneHint =>
      'Ничего не покидает телефон, работает без интернета.';

  @override
  String get onboardingAnalysisFactBackground => 'В фоне';

  @override
  String get onboardingAnalysisFactBackgroundHint => 'Приложением можно пользоваться дальше.';

  @override
  String get onboardingAnalysisFactCharging => 'Быстрее всего во время зарядки';

  @override
  String shuffleSheetStartList(String list) {
    return '$list: начать в новом порядке.';
  }

  @override
  String get shuffleSheetStartLibrary => 'Перемешать всю медиатеку.';

  @override
  String shuffleSheetPlayingFrom(String list) {
    return 'Источник: $list. Меняет то, что будет дальше.';
  }

  @override
  String shuffleSimilarityPartial(int analysed, int total) {
    return 'Пока проанализировано $analysed из $total песен. Остальные сыграют после них в случайном порядке.';
  }

  @override
  String get shuffleSimilarityAiOff => 'Нужны ИИ-функции. Они выключены в настройках.';

  @override
  String get shuffleSimilarityNoSongsAnalysed =>
      'Нужен анализ песен. Ни одна песня ещё не проанализирована. Запустите его в настройках.';

  @override
  String get shuffleSimilarityAnalysing =>
      'Нужен анализ песен. Анализ уже начался; это заработает, когда будет готова первая порция песен.';

  @override
  String get shuffleSimilarityNoneInList => 'Ни одна из этих песен ещё не проанализирована.';

  @override
  String shuffleCoversList(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$list: перемешает $count песни',
      many: '$list: перемешает $count песен',
      few: '$list: перемешает $count песни',
      one: '$list: перемешает песни ($count)',
    );
    return '$_temp0';
  }

  @override
  String shuffleCoversLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Перемешивает все $count песни',
      many: 'Перемешивает все $count песен',
      few: 'Перемешивает все $count песни',
      one: 'Перемешивает все песни: $count',
    );
    return '$_temp0';
  }

  @override
  String get shuffleDone => 'Готово';

  @override
  String get shuffleOn => 'Перемешивание включено';

  @override
  String get shuffleSimilarityOn => 'Перемешивание по похожести включено';

  @override
  String get shuffleOffSnack => 'Перемешивание выключено · снова по порядку списка';

  @override
  String get shuffleOptions => 'Параметры';

  @override
  String shuffleSnackFromPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 из плейлиста «$name»';
  }

  @override
  String shuffleSnackFromSmartPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 из умного плейлиста «$name»';
  }

  @override
  String shuffleSnackFromMix(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 из микса «$name»';
  }

  @override
  String shuffleSnackFromAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 из альбома «$name»';
  }

  @override
  String shuffleSnackByArtist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 исполнителя $name';
  }

  @override
  String shuffleSnackFromFolder(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 из папки «$name»';
  }

  @override
  String shuffleSnackFromStyle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 в стиле «$name»';
  }

  @override
  String shuffleSnackFromLanguage(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 на языке: $name';
  }

  @override
  String shuffleSnackFromFavourites(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 из избранного';
  }

  @override
  String shuffleSnackFromSearch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 из результатов поиска';
  }

  @override
  String shuffleSnackFromRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 из недавно прослушанного';
  }

  @override
  String shuffleSnackFromMostPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 из самых частых';
  }

  @override
  String shuffleSnackFromOther(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 из «$name»';
  }

  @override
  String shuffleSnackFromMood(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 с меткой «$name»';
  }

  @override
  String shuffleSnackFromInstrument(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 с инструментом «$name»';
  }

  @override
  String shuffleSnackFromProgression(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 с последовательностью аккордов «$name»';
  }

  @override
  String shuffleSnackFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 из вашей медиатеки';
  }

  @override
  String shuffleSnackWholeLibrary(int count) {
    return 'все песни медиатеки ($count)';
  }

  @override
  String shuffleSnackRandom(String what) {
    return 'Вперемешку: $what';
  }

  @override
  String shuffleSnackSimilarity(String what) {
    return 'Вперемешку по похожести · $what';
  }

  @override
  String shuffleSnackTapAgain(String message) {
    return '$message · Нажмите ещё раз, чтобы перемешать по похожести';
  }

  @override
  String get shuffleSnackSimilarityExplained =>
      'Перемешать по похожести · Каждая следующая песня похожа на предыдущую.';

  @override
  String shuffleSnackSimilarityExplainedPartial(int analysed, int total) {
    return 'Перемешать по похожести · Каждая следующая песня похожа на предыдущую. Проанализировано $analysed из $total; остальные сыграют после них.';
  }

  @override
  String get shuffleTapHintTurnOn => 'включить перемешивание';

  @override
  String get shuffleTapHintNext => 'изменить перемешивание';

  @override
  String get shuffleTapHintTurnOff => 'выключить перемешивание';

  @override
  String get shuffleMoreWays => 'Другие способы перемешать';

  @override
  String get shuffleRowOff => 'Перемешивание выключено';

  @override
  String get shuffleRowOn => 'Перемешивание включено';

  @override
  String get shuffleRowSimilarityOn => 'Перемешивание по похожести включено';

  @override
  String get shuffleRowSimilarityDetail => 'Каждая следующая песня похожа на предыдущую';

  @override
  String shuffleUpNextShuffled(String songs) {
    return '$songs · вперемешку';
  }

  @override
  String shuffleUpNextShuffledBySimilarity(String songs) {
    return '$songs · вперемешку по похожести';
  }

  @override
  String get shuffleWholeLibrary => 'Перемешать всю медиатеку';

  @override
  String shuffleEmptyQueueHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '«Перемешать всю медиатеку» сыграет все $count песни в случайном порядке.',
      many: '«Перемешать всю медиатеку» сыграет все $count песен в случайном порядке.',
      few: '«Перемешать всю медиатеку» сыграет все $count песни в случайном порядке.',
      one: '«Перемешать всю медиатеку» сыграет все песни ($count) в случайном порядке.',
    );
    return '$_temp0';
  }

  @override
  String get shuffleEmptyQueueMoreLikeThisHint =>
      '«Играть похожее» добавит песни, близкие по звучанию к этой.';

  @override
  String get shuffleAiOffFallback =>
      'ИИ-функции выключены, поэтому вместо перемешивания по похожести — обычное';

  @override
  String tagFamilyFixTitle(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Не то настроение?',
      'other': 'Не тот инструмент?',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyShown => 'Показано';

  @override
  String get tagFamilyNotShown => 'Не показано';

  @override
  String tagFamilyMoodRule(int percent) {
    return 'Настроение показывается, когда ИИ уверен хотя бы на $percent%. Самое сильное из первых четырёх показывается всегда. Если песня и грустная, и спокойная, показывается только «Грустное».';
  }

  @override
  String get tagFamilyTurnOnMoods => 'Включите все подходящие настроения';

  @override
  String get tagFixSaveMood => 'Сохранить настроение';

  @override
  String tagFamilyInstrumentRule(int rank, int percent) {
    return 'Инструмент показывается, если он в топ-$rank у ИИ и уверенность не меньше $percent%.';
  }

  @override
  String tagFamilyRemovesTag(String tag) {
    return 'Убирает $tag из этой песни';
  }

  @override
  String get tagFamilyAddMissing => 'Добавить недостающее';

  @override
  String tagFamilyAiSure(int percent) {
    return 'ИИ: уверенность $percent%';
  }

  @override
  String tagFamilyNoneDetail(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Настроение не показывается',
      'other': 'Инструменты не показываются',
    });
    return '$_temp0';
  }

  @override
  String tagFamilyRemoved(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Теги настроения убраны',
      'other': 'Теги инструментов убраны',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyNone => 'Нет';

  @override
  String get songInfoInstrumentsLabel => 'Инструменты';

  @override
  String songInfoTagChipLabel(String tag) {
    return '$tag. Неверно? Изменить';
  }

  @override
  String get songInfoAddInstrument => 'Добавить инструмент';

  @override
  String get stylesMoodsAndInstruments => 'Настроения и инструменты';

  @override
  String get songInfoMoodSeparator => ' · ';

  @override
  String get songInfoInstrumentsWrongLabel => 'Инструменты определены неверно? Изменить';

  @override
  String get songInfoNotTagged => 'Без тега';

  @override
  String get songInfoNoStyle => 'Без стиля';

  @override
  String get songInfoNoLanguage => 'Без языка';

  @override
  String get songInfoLanguageNotShown => 'Не показывается';

  @override
  String songInfoLanguageHiddenHint(String language) {
    return 'Вы скрыли язык: $language. Вернуть можно в «Медиатека › Стили».';
  }

  @override
  String get songInfoLanguageRemovedHint => 'Убрано, когда вы отметили песню как инструментал';

  @override
  String songInfoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String songInfoRowWrongLabel(String label) {
    return '$label: неверно? Изменить';
  }

  @override
  String get songInfoLoudnessLabel => 'Громкость';

  @override
  String songInfoLoudnessValue(String loudness) {
    return '$loudness LUFS';
  }

  @override
  String get songInfoLoudnessNotMeasured => 'Ещё не измерена';

  @override
  String get songInfoLoudnessCantMeasure => 'Не удаётся измерить';

  @override
  String get songInfoLoudnessFromTag => 'Из тега ReplayGain в файле';

  @override
  String songInfoLoudnessDbLouder(String db) {
    return 'на $db дБ громче';
  }

  @override
  String songInfoLoudnessDbQuieter(String db) {
    return 'на $db дБ тише';
  }

  @override
  String songInfoLoudnessTarget(String target, String name) {
    return 'вашей цели $target LUFS ($name)';
  }

  @override
  String songInfoLoudnessTargetUnnamed(String target) {
    return 'вашей цели $target LUFS';
  }

  @override
  String songInfoLoudnessReaches(String change, String output, String target) {
    return 'Выравнивание громкости делает её $change на выходе «$output», чтобы дойти до $target.';
  }

  @override
  String songInfoLoudnessMostAdded(String change, String output, String missing, String target) {
    return 'Выравнивание громкости делает её $change на выходе «$output» — больше Suzu не добавляет. До $target она остаётся $missing.';
  }

  @override
  String songInfoLoudnessMostTaken(String change, String output, String missing, String target) {
    return 'Выравнивание громкости делает её $change на выходе «$output» — больше Suzu не убавляет. Относительно $target она остаётся $missing.';
  }

  @override
  String songInfoLoudnessOnTarget(String target) {
    return 'Уже на уровне $target, поэтому выравнивание громкости её не меняет.';
  }

  @override
  String songInfoLoudnessOff(String output) {
    return 'Выравнивание громкости для «$output» выключено, поэтому эта песня не меняется.';
  }

  @override
  String get songInfoLoudnessNextStart =>
      'Это начнёт действовать при следующем воспроизведении песни.';

  @override
  String songInfoLoudnessUnknownUnchanged(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'Возможно, в песне нет звука, она слишком короткая или повреждена, поэтому',
      'other': 'Suzu измерит её при анализе. До этого',
    });
    return '$_temp0 выравнивание громкости её не меняет.';
  }

  @override
  String songInfoLoudnessUnknownChanged(String why, String change, String loudness) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'Возможно, в песне нет звука, она слишком короткая или повреждена, поэтому',
      'other': 'Suzu измерит её при анализе. До этого',
    });
    return '$_temp0 выравнивание громкости делает её $change, как если бы её громкость была $loudness LUFS.';
  }

  @override
  String songInfoLoudnessUnknownOff(String why, String output) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'Возможно, в песне нет звука, она слишком короткая или повреждена.',
      'other': 'Suzu измерит её при анализе.',
    });
    return '$_temp0 Выравнивание громкости для «$output» выключено, поэтому эта песня не меняется.';
  }

  @override
  String get songInfoLoudnessSoftening =>
      '«Приглушать громкие места» тоже убавляет громкие фрагменты.';

  @override
  String get songInfoLoudnessUnit => 'LUFS — единица средней воспринимаемой громкости песни.';

  @override
  String get songInfoLoudnessScaleQuieter => 'Тише';

  @override
  String get songInfoLoudnessScaleLouder => 'Громче';

  @override
  String get songInfoLoudnessKeyFile => 'Файл';

  @override
  String get songInfoLoudnessKeyAfter => 'После выравнивания';

  @override
  String get songInfoLoudnessKeyTarget => 'Ваша цель';

  @override
  String get songInfoLoudnessSettings => 'Настройки выравнивания громкости';

  @override
  String tagFixFamilyTagRemoved(String tag) {
    return '$tag: убрано';
  }

  @override
  String tagFixFamilyTagAdded(String tag) {
    return '$tag: добавлено';
  }

  @override
  String tagFixAiGuessAlsoRemovesLanguage(String language) {
    return 'Догадка ИИ. Язык ($language) тоже убирается';
  }

  @override
  String stylesTagChipLabel(String label, String kind, String songs) {
    return '$label, $kind, $songs';
  }

  @override
  String get libraryFilterInstruments => 'Инструменты';

  @override
  String analysisRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Проанализировано $done из $total песен',
      many: 'Проанализировано $done из $total песен',
      few: 'Проанализировано $done из $total песен',
      one: 'Проанализировано $done из $total песни',
    );
    return '$_temp0';
  }

  @override
  String analysisStarting(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Начинается анализ $total песен',
      many: 'Начинается анализ $total песен',
      few: 'Начинается анализ $total песен',
      one: 'Начинается анализ песен: $total',
    );
    return '$_temp0';
  }

  @override
  String get analysisTimeLeftNotKnown => 'Считаем оставшееся время';

  @override
  String get analysisTimeLeftUnderAMinute => 'Осталось меньше минуты';

  @override
  String analysisTimeLeftMinutes(int minutes) {
    return 'Осталось около $minutes мин';
  }

  @override
  String analysisTimeLeftHours(int hours) {
    return 'Осталось около $hours ч';
  }

  @override
  String analysisTimeLeftHoursMinutes(int hours, int minutes) {
    return 'Осталось около $hours ч $minutes мин';
  }

  @override
  String get analysisWaitingForCharging => 'Пауза · ждём зарядки';

  @override
  String analysisSongsDone(int done, int total) {
    return 'Готово песен: $done из $total';
  }

  @override
  String analysisSongsAnalysed(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Проанализировано $done из $total песен',
      many: 'Проанализировано $done из $total песен',
      few: 'Проанализировано $done из $total песен',
      one: 'Проанализировано $done из $total песни',
    );
    return '$_temp0';
  }

  @override
  String get analysisStartNow => 'Начать сейчас';

  @override
  String get analysisStartedNowSnack => 'Анализируем сейчас, не дожидаясь зарядки';

  @override
  String settingsAiAllAnalysed(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Проанализированы все $total песни',
      many: 'Проанализированы все $total песен',
      few: 'Проанализированы все $total песни',
      one: 'Проанализированы все песни: $total',
    );
    return '$_temp0';
  }

  @override
  String settingsAiNotRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: 'Проанализировано песен: $done из $total · анализ не идёт',
      many: 'Проанализировано песен: $done из $total · анализ не идёт',
      few: 'Проанализировано песен: $done из $total · анализ не идёт',
      one: 'Проанализировано песен: $done из $total · анализ не идёт',
      zero: 'Не запущен',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStart => 'Запустить анализ песен';

  @override
  String settingsAnalysisStartSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни ещё не проанализированы. При настройке вы выбрали «Не сейчас».',
      many: '$count песен ещё не проанализированы. При настройке вы выбрали «Не сейчас».',
      few: '$count песни ещё не проанализированы. При настройке вы выбрали «Не сейчас».',
      one: '$count песня ещё не проанализирована. При настройке вы выбрали «Не сейчас».',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStartButton => 'Запустить';

  @override
  String get settingsAnalysisStartsWhenCharging =>
      'Анализ песен начнётся, когда телефон встанет на зарядку';

  @override
  String get settingsAnalysisStarted => 'Анализ песен запущен';

  @override
  String get settingsAnalysisChargingOnly => 'Анализировать только во время зарядки';

  @override
  String get settingsAnalysisPause => 'Приостановить анализ песен';

  @override
  String get settingsAnalysisPauseButton => 'Пауза';

  @override
  String get settingsAnalysisPaused => 'Анализ песен приостановлен';

  @override
  String settingsAnalysisNotAnalysedYet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни ещё не проанализированы.',
      many: '$count песен ещё не проанализированы.',
      few: '$count песни ещё не проанализированы.',
      one: '$count песня ещё не проанализирована.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisResume => 'Продолжить';

  @override
  String onboardingDoneAnalysingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Всё готово. Анализируем $count песни в фоне.',
      many: 'Всё готово. Анализируем $count песен в фоне.',
      few: 'Всё готово. Анализируем $count песни в фоне.',
      one: 'Всё готово. Анализируем песни ($count) в фоне.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingDoneAnalysing => 'Всё готово. Анализируем песни в фоне.';

  @override
  String get onboardingDoneWhenCharging =>
      'Всё готово. Анализ начнётся, когда телефон встанет на зарядку.';

  @override
  String get onboardingDoneNotNow =>
      'Всё готово. Анализ песен можно запустить в любое время в настройках.';

  @override
  String get speedPitchTitle => 'Скорость и высота тона';

  @override
  String get speedPitchSubtitle => 'Для этой песни и следующих, пока не сбросите.';

  @override
  String speedPitchSetBySound(String what, String sound) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': 'Эту скорость задаёт «$sound». Изменение здесь поменяет ваши эффекты.',
      'pitch': 'Эту высоту задаёт «$sound». Изменение здесь поменяет ваши эффекты.',
      'other': 'Эти скорость и высоту задаёт «$sound». Изменение здесь поменяет ваши эффекты.',
    });
    return '$_temp0';
  }

  @override
  String speedPitchSetByEffects(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': 'Эту скорость задают ваши эффекты. Изменение здесь поменяет их.',
      'pitch': 'Эту высоту задают ваши эффекты. Изменение здесь поменяет их.',
      'other': 'Эти скорость и высоту задают ваши эффекты. Изменение здесь поменяет их.',
    });
    return '$_temp0';
  }

  @override
  String get speedPitchSpeed => 'Скорость';

  @override
  String get speedPitchPitch => 'Высота тона';

  @override
  String get speedPitchReset => 'Сбросить';

  @override
  String get speedPitchResetSpeed => 'Сбросить скорость';

  @override
  String get speedPitchResetPitch => 'Сбросить высоту тона';

  @override
  String get speedPitchFollowsSpeed => 'Высота следует за скоростью';

  @override
  String get speedPitchFollowsSpeedHint => 'Как на пластинке: медленнее — ниже, быстрее — выше.';

  @override
  String get speedPitchFooter =>
      'Высота тона сдвигает тональность вверх или вниз, не меняя скорость.';

  @override
  String speedPitchSpeedValue(String speed) {
    return '$speed×';
  }

  @override
  String speedPitchPitchValue(String semitones) {
    return '$semitones полут.';
  }

  @override
  String speedPitchBadgeLabel(String value) {
    return 'Изменены скорость и высота тона: $value. Открыть «Скорость и высота тона»';
  }

  @override
  String get settingsGroupPlayback => 'Воспроизведение';

  @override
  String get settingsBatteryHelper => 'Музыка останавливается в фоне?';

  @override
  String get settingsBatteryHelperSubtitle =>
      'Помощник по батарее: шаги для Samsung, Xiaomi, Pixel';

  @override
  String get playbackRowTitle => 'Воспроизведение';

  @override
  String get playbackRowSubtitle => 'Без пауз, переходы, стартовая страница';

  @override
  String get playbackPageTitle => 'Воспроизведение';

  @override
  String get playbackGroupBetweenSongs => 'Между песнями';

  @override
  String get playbackGapless => 'Воспроизведение без пауз';

  @override
  String get playbackGaplessSubtitle =>
      'Без тишины между треками слитного альбома, например концертной записи';

  @override
  String get playbackSongFade => 'Плавный переход между песнями';

  @override
  String get playbackSongFadeOff => 'Выкл.';

  @override
  String get playbackSongFadeShort => 'Короткий';

  @override
  String get playbackSongFadeLong => 'Долгий';

  @override
  String get playbackSongFadeOffSubtitle => 'Песни играют одна за другой.';

  @override
  String get playbackSongFadeShortSubtitle =>
      'Конец каждой песни затихает, а следующая нарастает, за 2 секунды.';

  @override
  String get playbackSongFadeLongSubtitle =>
      'Конец каждой песни затихает, а следующая нарастает, за 6 секунд.';

  @override
  String get playbackFadeOnPause => 'Плавно при паузе и пуске';

  @override
  String get playbackFadeOnPauseSubtitle =>
      'Громкость плавно убывает и нарастает вместо резкой остановки';

  @override
  String get playbackGroupStartStop => 'Запуск и остановка';

  @override
  String get playbackStartPage => 'Открывать приложение на странице';

  @override
  String get playbackStartHome => 'Главная';

  @override
  String get playbackStartLibrary => 'Медиатека';

  @override
  String get playbackStartLast => 'Последняя';

  @override
  String playbackStartSnack(String page) {
    return 'В следующий раз приложение откроется на странице «$page»';
  }

  @override
  String get playbackStartLastSnack =>
      'В следующий раз приложение откроется на странице, где вы остановились';

  @override
  String get playbackResumeAfterCall => 'Продолжать после звонка';

  @override
  String get playbackResumeAfterCallSubtitle =>
      'Музыка ставится на паузу на время звонка и играет снова после него';

  @override
  String get playbackHeadphones => 'Играть при подключении наушников';

  @override
  String get playbackHeadphonesSubtitle => 'Проводные и USB-наушники';

  @override
  String get playbackGroupAdvanced => 'Дополнительно';

  @override
  String get playbackSkipSilence => 'Пропуск тишины';

  @override
  String get playbackSkipSilenceSubtitle => 'Пропускает долгие тихие места в начале и конце песен';

  @override
  String get batteryHelperTitle => 'Помощник по батарее';

  @override
  String get batteryHelperIntro =>
      'Некоторые телефоны закрывают приложения в фоне, чтобы беречь заряд, и музыка останавливается при выключенном экране. Эти шаги позволят приложению продолжать играть.';

  @override
  String get batteryUseOptimisedTitle => 'Расход батареи: оптимизирован';

  @override
  String get batteryUseOptimisedBody => 'Android может через некоторое время остановить музыку.';

  @override
  String get batteryUseUnrestrictedTitle => 'Расход батареи: без ограничений';

  @override
  String get batteryUseUnrestrictedBody => 'Android не остановит музыку.';

  @override
  String get batteryUseRestrictedTitle => 'Расход батареи: ограничен';

  @override
  String get batteryUseRestrictedBody =>
      'Android останавливает музыку, когда приложение в фоне. Выберите «Без ограничений».';

  @override
  String get batteryUseUnknownTitle => 'Не удалось проверить расход батареи на этом телефоне';

  @override
  String get batteryUseUnknownBody =>
      'Если музыка останавливается при выключенном экране, выполните шаги ниже.';

  @override
  String get batteryOpenSettings => 'Открыть настройки батареи';

  @override
  String get batteryOpenSettingsFailed =>
      'Не удалось открыть настройки батареи. Откройте «Настройки», затем «Приложения».';

  @override
  String get batteryStepsHeader => 'Шаги для вашего телефона';

  @override
  String get batteryPhoneBrand => 'Марка телефона';

  @override
  String get batteryBrandSamsung => 'Samsung';

  @override
  String get batteryBrandXiaomi => 'Xiaomi';

  @override
  String get batteryBrandPixel => 'Pixel';

  @override
  String get batteryBrandOther => 'Другой';

  @override
  String batteryStepsSamsung(String app) {
    return 'Откройте «Настройки › Приложения › $app › Батарея».\nВыберите «Без ограничений».\nОткройте «Настройки › Батарея › Ограничения фоновой работы».\nПроверьте, что $app нет в списках «Спящие приложения» и «Глубоко спящие приложения». Можно добавить его в «Никогда не спящие приложения».';
  }

  @override
  String batteryStepsXiaomi(String app) {
    return 'Откройте «Настройки › Приложения › Управление приложениями › $app».\nВключите «Автозапуск».\nНажмите «Экономия батареи» и выберите «Нет ограничений».\nОткройте недавние приложения, удерживайте $app и нажмите на замок. Тогда очистка недавних не закроет его.';
  }

  @override
  String batteryStepsPixel(String app) {
    return 'Откройте «Настройки › Приложения › $app › Расход батареи приложением».\nВыберите «Без ограничений».';
  }

  @override
  String batteryStepsOther(String app) {
    return 'Откройте «Настройки › Приложения › $app».\nНайдите «Батарея» и выберите «Без ограничений», «Нет ограничений» или «Не оптимизировать».';
  }

  @override
  String get batteryNotePixel =>
      'Телефоны Pixel редко останавливают музыку. Делайте это, только если такое случается.';

  @override
  String get batteryNoteOther => 'На dontkillmyapp.com есть инструкции для большинства марок.';

  @override
  String get batteryCheckHeader => 'Проверьте, что всё работает';

  @override
  String get batteryCheckLockTitle => 'Включите песню и заблокируйте телефон';

  @override
  String get batteryCheckLockBody => 'Подождите 10 минут. Если музыка всё ещё играет, всё готово.';

  @override
  String get batteryCheckSaverTitle => 'Экономия батареи всё равно может её остановить';

  @override
  String get batteryCheckSaverBody =>
      'При включённом режиме экономии батареи некоторые телефоны останавливают все фоновые приложения.';

  @override
  String get batteryCredit =>
      'Шаги составлены по dontkillmyapp.com. Названия меню различаются у разных моделей и версий Android.';

  @override
  String get statsListening => 'Прослушивание';

  @override
  String get statsListeningTime => 'Время прослушивания';

  @override
  String statsWeekAgo(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks недели назад',
      many: '$weeks недель назад',
      few: '$weeks недели назад',
      one: '$weeks неделю назад',
      zero: 'Эта неделя',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours ч $minutes мин';
  }

  @override
  String statsMinutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String statsHours(int hours) {
    return '$hours ч';
  }

  @override
  String statsChartValue(String name, String time) {
    return '$name: $time';
  }

  @override
  String statsTotalWeeks(int weeks, String biggest) {
    return 'За последние $weeks нед. $biggest';
  }

  @override
  String statsBiggestWeek(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'Самая насыщенная неделя была $weeks недели назад.',
      many: 'Самая насыщенная неделя была $weeks недель назад.',
      few: 'Самая насыщенная неделя была $weeks недели назад.',
      one: 'Самая насыщенная неделя была $weeks неделю назад.',
      zero: 'Эта неделя — самая насыщенная.',
    );
    return '$_temp0';
  }

  @override
  String statsPerDay(String time) {
    return 'Это около $time в день за последние 7 дней.';
  }

  @override
  String get statsDaysChart => 'Время прослушивания по дням';

  @override
  String get statsTimeOfDay => 'Время суток';

  @override
  String statsBusiestHour(String time) {
    return 'самый активный час, $time';
  }

  @override
  String get statsHoursChart => 'Время прослушивания по часам суток';

  @override
  String statsUntil(String time, String end) {
    return '$time до $end';
  }

  @override
  String statsHourRange(String start, String end) {
    return 'с $start до $end';
  }

  @override
  String get statsMornings => 'Чаще всего вы слушаете по утрам.';

  @override
  String get statsAfternoons => 'Чаще всего вы слушаете днём.';

  @override
  String get statsEvenings => 'Чаще всего вы слушаете по вечерам.';

  @override
  String get statsLateNights => 'Чаще всего вы слушаете поздно ночью.';

  @override
  String get statsDayOfWeek => 'День недели';

  @override
  String statsInWeeks(String time, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks недели',
      many: '$weeks недель',
      few: '$weeks недели',
      one: '$weeks неделю',
    );
    return '$time за $_temp0';
  }

  @override
  String get statsWeekdaysChart => 'Время прослушивания по дням недели';

  @override
  String statsWeekdayShare(String day, int percent) {
    return '$day: $percent% всего прослушивания.';
  }

  @override
  String get statsTopSong => 'Главная песня';

  @override
  String statsTopSongPlays(int count, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Вы включали её $count раза',
      many: 'Вы включали её $count раз',
      few: 'Вы включали её $count раза',
      one: 'Вы включали её $count раз',
    );
    return '$_temp0 за $weeks нед.';
  }

  @override
  String get statsTopArtist => 'Главный исполнитель';

  @override
  String statsTopArtistPlays(String plays) {
    return '$plays.';
  }

  @override
  String statsTopArtistLead(String plays, int more, String artist) {
    return '$plays, на $more больше, чем $artist.';
  }

  @override
  String statsTopArtistTie(String plays, String artist) {
    return '$plays, столько же, сколько $artist.';
  }

  @override
  String get statsChooseCard => 'Выберите карточку';

  @override
  String statsCardOf(int number, int count) {
    return 'Карточка $number из $count';
  }

  @override
  String get statsListeningEmptyTitle => 'Самое частое, топ исполнителей, время по неделям';

  @override
  String get statsListeningEmptyText => 'Счёт начнётся с первого воспроизведения.';

  @override
  String get statsLoadError => 'Не удалось загрузить статистику прослушивания';

  @override
  String get statsYourLibrary => 'Ваша медиатека';

  @override
  String statsSongsOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'песни на этом телефоне',
      many: 'песен на этом телефоне',
      few: 'песни на этом телефоне',
      one: 'песня на этом телефоне',
    );
    return '$_temp0';
  }

  @override
  String get statsVocalsTitle => 'Вокал и инструментал';

  @override
  String get statsWithVocals => 'с вокалом';

  @override
  String get statsInstrumental => 'инструментал';

  @override
  String statsVocalsSplit(int vocals, int instrumental) {
    return '$vocals с вокалом, $instrumental инструментальных';
  }

  @override
  String get statsSoFar => 'Пока';

  @override
  String get statsTopStyles => 'Главные стили';

  @override
  String get statsMoods => 'Настроения';

  @override
  String get statsTopLanguages => 'Главные языки пения';

  @override
  String get statsNoneAnalysed => 'Пока ни одна песня не проанализирована.';

  @override
  String get statsNoneDetected => 'В ваших песнях ничего не обнаружено.';

  @override
  String searchShowingResultsFor(String words) {
    return 'Результаты для $words';
  }

  @override
  String get searchGroupLyrics => 'Тексты песен';

  @override
  String get searchLyricsSearching => 'Ищем в текстах…';

  @override
  String get searchLyricsNone => 'В текстах на этом телефоне ничего не найдено';

  @override
  String searchLyricLine(String line) {
    return '«$line»';
  }

  @override
  String searchLyricSongAndTime(String title, String time) {
    return '$title · $time';
  }

  @override
  String get nowPlayingShowLyrics => 'Показать текст';

  @override
  String get nowPlayingShowCover => 'Показать обложку';

  @override
  String get nowPlayingLyrics => 'Текст';

  @override
  String get lyricsKaraoke => 'Караоке';

  @override
  String get lyricsTranslation => 'Перевод';

  @override
  String get lyricsNone => 'Для этой песни нет текста';

  @override
  String get lyricsOnlineNote =>
      'Ищет текст на LRCLIB, если у песни его нет. Это единственная функция, которой нужен интернет.';

  @override
  String get lyricsTurnOnOnline => 'Включить поиск текстов онлайн';

  @override
  String get lyricsOnlineOnSnack =>
      'Тексты онлайн включены. Интернет нужен только для поиска текстов.';

  @override
  String get lyricsSearchesNote =>
      'Поиск на LRCLIB по названию, исполнителю, альбому и длительности.';

  @override
  String get lyricsFindOnline => 'Найти текст в интернете';

  @override
  String get lyricsSearching => 'Ищем на LRCLIB…';

  @override
  String get lyricsNotOnLrclib => 'На LRCLIB нет текста этой песни';

  @override
  String get lyricsInstrumentalOnLrclib => 'На LRCLIB эта песня отмечена как инструментал';

  @override
  String get lyricsSearchAgain => 'Искать снова';

  @override
  String get lyricsNoInternet => 'Нет подключения к интернету. Оно нужно для поиска текстов';

  @override
  String get lyricsUnreachable => 'Не удалось связаться с LRCLIB. Попробуйте позже';

  @override
  String get lyricsTryAgain => 'Повторить';

  @override
  String get lyricsFromLrclib => 'Текст с LRCLIB';

  @override
  String get lyricsFromLrclibUntimed => 'Текст с LRCLIB · без разметки по времени';

  @override
  String get lyricsWrong => 'Не тот текст';

  @override
  String get lyricsRemoved => 'Текст убран';

  @override
  String lyricsInstrumentalGap(String time) {
    return 'Инструментальный фрагмент, $time';
  }

  @override
  String get settingsGroupLyrics => 'Тексты песен';

  @override
  String get settingsLyricsOnline => 'Искать тексты в интернете';

  @override
  String get settingsLyricsOnlineOff => 'Выкл.';

  @override
  String get settingsLyricsTranslation => 'Показывать перевод';

  @override
  String get settingsLyricsTranslationSubtitle =>
      'Вторая строка под каждой строкой текста, если она есть в файле текста';

  @override
  String get settingsLyricsKaraoke => 'Караоке (слово за словом)';

  @override
  String get settingsLyricsKaraokeSubtitle =>
      'Подсвечивает каждое слово по ходу пения, если в файле есть разметка по словам';

  @override
  String get settingsLyricsFiles => 'Читать файлы текстов';

  @override
  String get settingsLyricsFilesSubtitle =>
      'Один раз выберите папку с музыкой, чтобы читать файлы .lrc рядом с песнями';

  @override
  String get settingsCreditLrclib => 'Тексты песен с LRCLIB';

  @override
  String get settingsCreditLrclibText =>
      'Только при включённой настройке «Искать тексты в интернете»';

  @override
  String get effectsTitle => 'EQ & FX';

  @override
  String get effectsSettingsSubtitle => 'Эквалайзер, эффекты и наушники';

  @override
  String effectsEqualizerSummary(String preset, String output) {
    return '$preset · $output';
  }

  @override
  String effectsPresetWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String get effectsBarTitle => 'Эффекты';

  @override
  String get effectsOff => 'Выкл.';

  @override
  String get effectsAllOff => 'Выкл. Вы слышите оригинал.';

  @override
  String effectsCountOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Включено $count эффекта',
      many: 'Включено $count эффектов',
      few: 'Включены $count эффекта',
      one: 'Включён $count эффект',
    );
    return '$_temp0';
  }

  @override
  String get effectsHint => 'Нажмите на плитку, чтобы включить. Тяните вбок, чтобы задать силу.';

  @override
  String get effectsYourSounds => 'Ваши звуки';

  @override
  String get effectsEditSounds => 'Изменить';

  @override
  String get effectsEditSoundsDone => 'Готово';

  @override
  String effectsChangedSound(String sound) {
    return '$sound, изменён';
  }

  @override
  String get effectsSave => 'Сохранить';

  @override
  String get effectsSaveLabel => 'Сохранить как свой звук';

  @override
  String effectsSavedLabel(String sound) {
    return 'Сохранено как $sound';
  }

  @override
  String get effectsSaveSound => 'Сохранить звук';

  @override
  String get effectsCopySound => 'Копировать звук';

  @override
  String get effectsCopy => 'Копировать';

  @override
  String effectsCopyLabel(String sound) {
    return 'Скопировать «$sound» как свой звук';
  }

  @override
  String effectsCopyTitle(String sound) {
    return 'Копия «$sound»';
  }

  @override
  String get effectsSaveChangesTitle => 'Сохраните изменения';

  @override
  String get effectsSaveNewTitle => 'Сохранить как свой звук';

  @override
  String effectsCopyNote(String sound) {
    return '«$sound» останется как есть. Копию можно менять, переименовывать и удалять.';
  }

  @override
  String effectsSaveNewNote(String sound) {
    return '«$sound» останется как есть. Ваши изменения станут новым звуком.';
  }

  @override
  String get effectsAddSound => 'Добавить свой звук';

  @override
  String get effectsMakeSoundTitle => 'Создайте свой звук';

  @override
  String get effectsMakeSoundNote =>
      'Задайте ниже скорость, высоту тона или эффект. Всё, что вы зададите, появится здесь и будет готово к сохранению.';

  @override
  String get effectsNothingYet => 'Пока ничего';

  @override
  String get effectsNothingSet => 'Сначала задайте скорость, высоту тона или эффект.';

  @override
  String effectsSaveInto(String sound) {
    return 'Сохранить в «$sound»';
  }

  @override
  String effectsSaveIntoHint(String sound) {
    return 'Заменит то, что было в «$sound».';
  }

  @override
  String get effectsSaveAsNew => 'Сохранить как новый звук';

  @override
  String effectsSaveAsNewHint(String sound) {
    return '«$sound» останется прежним.';
  }

  @override
  String get effectsSoundName => 'Название';

  @override
  String effectsNameCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get effectsNameEmpty => 'Сначала введите название.';

  @override
  String effectsNameTaken(String sound) {
    return 'Звук «$sound» у вас уже есть.';
  }

  @override
  String effectsNameReadyMade(String sound) {
    return '«$sound» — готовый звук. Выберите другое название.';
  }

  @override
  String effectsNameLongest(int most) {
    return 'Название — не больше $most символов.';
  }

  @override
  String get effectsMySound => 'Мой звук';

  @override
  String effectsMyCopy(String sound) {
    return '$sound (мой)';
  }

  @override
  String effectsNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get effectsInThisSound => 'В этом звуке';

  @override
  String get effectsKnobOn => 'вкл.';

  @override
  String get effectsKnobOff => 'выкл.';

  @override
  String get effectsEqualizerNotSaved => 'Эквалайзер не сохраняется. У каждого выхода он свой.';

  @override
  String get effectsCancel => 'Отмена';

  @override
  String get effectsSaveCopy => 'Сохранить копию';

  @override
  String effectsSoundSaved(String sound) {
    return 'Звук «$sound» сохранён';
  }

  @override
  String effectsChangesSaved(String sound) {
    return 'Изменения в «$sound» сохранены';
  }

  @override
  String effectsChangesCleared(String sound) {
    return 'Изменения в «$sound» сброшены';
  }

  @override
  String get effectsOwnCleared => 'Ваши эффекты сброшены';

  @override
  String get effectsRename => 'Переименовать';

  @override
  String effectsRenameLabel(String sound) {
    return 'Переименовать «$sound»';
  }

  @override
  String effectsDeleteLabel(String sound) {
    return 'Удалить «$sound»';
  }

  @override
  String effectsSoundRenamed(String sound) {
    return 'Звук переименован в «$sound»';
  }

  @override
  String effectsSoundDeleted(String sound) {
    return 'Звук «$sound» удалён';
  }

  @override
  String effectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count эффекта',
      many: '$count эффектов',
      few: '$count эффекта',
      one: '$count эффект',
    );
    return '$_temp0';
  }

  @override
  String get effectsReadyMade => 'Готовые';

  @override
  String get effectsSlowedReverb => 'Замедление + реверб';

  @override
  String get effectsSingAlong => 'Подпевать';

  @override
  String get effectsNightcore => 'Nightcore';

  @override
  String get effectsVaporwave => 'Vaporwave';

  @override
  String get effectsOldRadio => 'Старое радио';

  @override
  String get effectsDreamy => 'Мечтательный';

  @override
  String get effectsCathedral => 'Собор';

  @override
  String effectsSpeedOn(String speed) {
    return 'Скорость $speed';
  }

  @override
  String effectsPitchOn(String pitch) {
    return 'Высота тона $pitch';
  }

  @override
  String effectsOwnSpeedPlaying(String speed) {
    return 'Играет с вашей скоростью $speed. Передвиньте ползунок, чтобы она стала частью звука.';
  }

  @override
  String effectsOwnPitchPlaying(String pitch) {
    return 'Играет с вашей высотой тона $pitch. Передвиньте ползунок, чтобы она стала частью звука.';
  }

  @override
  String effectsOwnSpeedPitchPlaying(String speed, String pitch) {
    return 'Играет с вашей скоростью $speed и высотой тона $pitch. Передвиньте ползунок, чтобы они стали частью звука.';
  }

  @override
  String get effectsSetSpeedFirst => 'Сначала задайте скорость.';

  @override
  String get effectsReverb => 'Реверберация';

  @override
  String get effectsDelay => 'Задержка';

  @override
  String get effectsChorus => 'Хорус';

  @override
  String get effectsFlanger => 'Фленджер';

  @override
  String get effectsLofi => 'Lo-fi';

  @override
  String get effectsLowerVocals => 'Приглушить вокал';

  @override
  String get effectsStereoWidth => 'Ширина стерео';

  @override
  String get effectsCompressor => 'Компрессор';

  @override
  String get effectsEightD => '8D';

  @override
  String get effectsFilter => 'Фильтр';

  @override
  String get effectsPhaser => 'Фейзер';

  @override
  String get effectsRoomLabel => 'Тип помещения';

  @override
  String get effectsSmallRoom => 'Комната';

  @override
  String get effectsStage => 'Сцена';

  @override
  String get effectsHall => 'Зал';

  @override
  String effectsPercent(int amount) {
    return '$amount%';
  }

  @override
  String effectsWider(int amount) {
    return 'шире на $amount%';
  }

  @override
  String effectsNarrower(int amount) {
    return 'уже на $amount%';
  }

  @override
  String get effectsOriginalWidth => 'Оригинал';

  @override
  String get effectsTileOnHint => 'включить';

  @override
  String get effectsTileOffHint => 'выключить';

  @override
  String effectsOwnSettings(String amount) {
    return '$amount, свои настройки';
  }

  @override
  String get effectsMono =>
      'Эта песня в моно. Ширина стерео её не изменит, а «Приглушить вокал» подействует слабо.';

  @override
  String get effectsStay => 'Эффекты действуют на все песни и все выходы, пока вы их не выключите.';

  @override
  String get effectsBadge => 'FX';

  @override
  String effectsBadgeLabel(String names) {
    return 'Включены эффекты: $names. Открыть эффекты';
  }

  @override
  String effectsSettingsOf(String effect) {
    return 'Настройки: $effect';
  }

  @override
  String effectsSettingsChanged(String effect) {
    return 'Настройки: $effect, изменены';
  }

  @override
  String get effectsStandardSound => 'Стандартный звук';

  @override
  String get effectsReverbSettingsNote => 'У комнаты, сцены и зала свои начальные настройки.';

  @override
  String effectsSetBy(String sound) {
    return 'Задано звуком «$sound».';
  }

  @override
  String get effectsLofiSettingsNote => 'Значение на плитке меняет всё это вместе.';

  @override
  String get effectsDecay => 'Затухание';

  @override
  String get effectsDecayHint =>
      'Как долго затихает реверберация: пространство кажется меньше или больше.';

  @override
  String get effectsPreDelay => 'Предзадержка';

  @override
  String get effectsPreDelayHint => 'Задерживает начало реверберации, чтобы оригинал звучал чётче.';

  @override
  String get effectsHighCut => 'Срез верхов';

  @override
  String get effectsSize => 'Размер';

  @override
  String get effectsTime => 'Время';

  @override
  String get effectsTimeHint => 'Время между эхо в долях, в такт BPM песни.';

  @override
  String get effectsFeedback => 'Обратная связь';

  @override
  String get effectsPingPong => 'Пинг-понг';

  @override
  String get effectsPingPongHint => 'Чередует эхо между левым и правым каналами.';

  @override
  String get effectsTone => 'Тон';

  @override
  String get effectsRate => 'Частота';

  @override
  String get effectsDepth => 'Глубина';

  @override
  String get effectsLowPass => 'Фильтр НЧ';

  @override
  String get effectsWowFlutter => 'Плавание звука';

  @override
  String get effectsDrive => 'Перегруз';

  @override
  String get effectsCrackle => 'Треск пластинки';

  @override
  String get effectsCrackleHint => 'Добавляет случайные щелчки и потрескивания.';

  @override
  String get effectsLowPassHint => 'Срезает высокие частоты, звук темнее и глуше.';

  @override
  String get effectsWowFlutterHint => 'Колеблет высоту тона, и ноты слегка «плывут».';

  @override
  String get effectsDriveHint => 'Добавляет гармонические искажения: звук теплее и грубее.';

  @override
  String get effectsHissHint => 'Добавляет постоянный высокочастотный шум под музыку.';

  @override
  String get effectsHighCutHint => 'Срезает высокие частоты реверберации.';

  @override
  String get effectsSizeHint =>
      'Задаёт размер помещения: отражения расходятся дальше друг от друга.';

  @override
  String get effectsFeedbackHint => 'Возвращает эхо на вход, и повторов становится больше.';

  @override
  String get effectsToneHint => 'Фильтрует эхо, от тёмного к яркому.';

  @override
  String get effectsChorusRateHint => 'Скорость модуляции высоты тона.';

  @override
  String get effectsChorusDepthHint => 'Сила модуляции высоты тона: копия расстраивается сильнее.';

  @override
  String get effectsFlangerRateHint => 'Скорость развёртки.';

  @override
  String get effectsFlangerDepthHint => 'Диапазон развёртки.';

  @override
  String get effectsFlangerFeedbackHint =>
      'Возвращает развёртку на вход, и звук становится более металлическим.';

  @override
  String get effectsCutHint => 'Насколько приглушается центр, в дБ.';

  @override
  String get effectsHiss => 'Шипение ленты';

  @override
  String get effectsBand => 'Полоса';

  @override
  String get effectsBandHint =>
      'Диапазон частот, вырезаемый из центра. Узкая сохраняет больше инструментов, широкая убирает больше голоса.';

  @override
  String get effectsBandNarrow => 'Узкая';

  @override
  String get effectsBandNormal => 'Обычная';

  @override
  String get effectsBandWide => 'Широкая';

  @override
  String get effectsCut => 'Ослабление';

  @override
  String get effectsMonoBass => 'Моно-бас';

  @override
  String get effectsMonoBassHint => 'Оставляет частоты ниже этой в моно, чтобы бас был плотным.';

  @override
  String get effectsThreshold => 'Порог';

  @override
  String get effectsThresholdHint =>
      'Уровень, выше которого громкие места приглушаются: чем ниже порог, тем ровнее песня.';

  @override
  String get effectsRatio => 'Степень сжатия';

  @override
  String get effectsRatioHint =>
      'Насколько сильно приглушаются громкие места. При 4:1 превышение порога на 4 дБ даёт 1 дБ.';

  @override
  String effectsRatioValue(String value) {
    return '$value:1';
  }

  @override
  String get effectsAttack => 'Атака';

  @override
  String get effectsAttackHint =>
      'Как быстро приглушается громкий звук: медленная атака пропускает удары барабанов.';

  @override
  String get effectsRelease => 'Восстановление';

  @override
  String get effectsReleaseHint => 'Как быстро компрессор отпускает после громкого звука.';

  @override
  String get effectsCompressorSettingsNote =>
      'Значение на плитке смешивает эффект с оригиналом. Компенсация усиления автоматическая, поэтому громкость остаётся примерно той же.';

  @override
  String get effectsEightDRateHint =>
      'Скорость вращения вокруг головы. При 0.1 Гц один оборот занимает 10 с.';

  @override
  String get effectsEightDSync => 'В такт';

  @override
  String get effectsEightDSyncHint =>
      'Округляет частоту так, чтобы каждый оборот длился целое число тактов песни.';

  @override
  String get effectsEightDSettingsNote =>
      'Значение на плитке задаёт, как далеко вокруг головы движется звук. Лучше всего в наушниках.';

  @override
  String get effectsFilterType => 'Тип';

  @override
  String get effectsFilterTypeHint =>
      'ФНЧ срезает верхи, ФВЧ — низы, полосовой оставляет только середину.';

  @override
  String get effectsHighPass => 'ФВЧ';

  @override
  String get effectsBandPass => 'Полосовой';

  @override
  String get effectsResonance => 'Резонанс';

  @override
  String get effectsResonanceHint => 'Усиливает частоты у среза, и фильтр звучит резче.';

  @override
  String get effectsFilterSettingsNote =>
      'Значение на плитке двигает срез: больше — срезается сильнее.';

  @override
  String effectsAbove(String frequency) {
    return 'Выше $frequency';
  }

  @override
  String effectsFrequencyRange(String low, String high) {
    return '$low–$high';
  }

  @override
  String get effectsPhaserRateHint => 'Скорость развёртки.';

  @override
  String get effectsPhaserDepthHint => 'Диапазон развёртки.';

  @override
  String get effectsPhaserFeedbackHint => 'Возвращает развёртку на вход, и «вихрь» звенит сильнее.';

  @override
  String get effectsStages => 'Ступени';

  @override
  String get effectsStagesHint =>
      'Число провалов в развёртке: чем больше ступеней, тем глубже «вихрь».';

  @override
  String get effectsBeatQuarter => '¼ доли';

  @override
  String get effectsBeatHalf => '½ доли';

  @override
  String get effectsBeatThreeQuarters => '¾ доли';

  @override
  String get effectsBeatOne => '1 доля';

  @override
  String effectsSeconds(String value) {
    return '$value с';
  }

  @override
  String effectsMilliseconds(String value) {
    return '$value мс';
  }

  @override
  String effectsBelow(String frequency) {
    return 'Ниже $frequency';
  }

  @override
  String get effectsNone => 'Нет';

  @override
  String get effectsEndDark => 'Тёмный';

  @override
  String get effectsEndBright => 'Яркий';

  @override
  String get effectsEndSmall => 'Малый';

  @override
  String get effectsEndBig => 'Большой';

  @override
  String get effectsEndOneEcho => 'Одно эхо';

  @override
  String get effectsEndManyEchoes => 'Много эхо';

  @override
  String get effectsEndSlow => 'Медленно';

  @override
  String get effectsEndFast => 'Быстро';

  @override
  String get effectsEndLight => 'Легко';

  @override
  String get effectsEndDeep => 'Глубоко';

  @override
  String get effectsEndSoft => 'Мягко';

  @override
  String get effectsEndMetallic => 'Металл';

  @override
  String get effectsEndClear => 'Чисто';

  @override
  String get effectsEndDull => 'Глухо';

  @override
  String get effectsEndSteady => 'Ровно';

  @override
  String get effectsEndWobbly => 'Плывёт';

  @override
  String get effectsEndClean => 'Чисто';

  @override
  String get effectsEndWarm => 'Тепло';

  @override
  String get effectsEndALot => 'Много';

  @override
  String get effectsEndGentle => 'Мягко';

  @override
  String get effectsEndHard => 'Жёстко';

  @override
  String get effectsEndSmooth => 'Гладко';

  @override
  String get effectsEndRinging => 'Звонко';

  @override
  String get effectsEndSharp => 'Резко';

  @override
  String get soundTitle => 'Эквалайзер';

  @override
  String soundPlayingOn(String output) {
    return 'Сейчас играет на: $output';
  }

  @override
  String get soundOutputPhone => 'Динамик телефона';

  @override
  String get soundOutputWired => 'Проводные';

  @override
  String get soundOutputUsb => 'USB';

  @override
  String get soundOutputsLabel => 'Выход для настройки';

  @override
  String get soundChipPlayingNow => 'Сейчас играет';

  @override
  String get soundChipNotPlaying => 'Использует свои настройки при подключении';

  @override
  String get soundChipOptions => 'Показать параметры';

  @override
  String get soundNoteApplies => 'Изменения применяются сразу.';

  @override
  String soundNoteNewDevice(String output) {
    return '«$output» здесь впервые, поэтому начинает с ровного звука. Изменения применяются сразу.';
  }

  @override
  String soundNoteNotConnected(String output) {
    return '«$output» не подключён. При подключении используются его настройки.';
  }

  @override
  String soundNoteNotConnectedBluetooth(String output) {
    return '«$output» (Bluetooth) не подключён. При подключении используются его настройки.';
  }

  @override
  String get soundViewLabel => 'Вид эквалайзера';

  @override
  String get soundViewSimple => 'Простой';

  @override
  String get soundViewAdvanced => 'Расширенный';

  @override
  String get soundEqualizer => 'Эквалайзер';

  @override
  String soundEqOn(String preset) {
    return 'Вкл. · $preset';
  }

  @override
  String soundEqOnWithAutoEq(String preset) {
    return 'Вкл. · $preset + AutoEq';
  }

  @override
  String get soundEqOff => 'Выкл. · звук без изменений';

  @override
  String get soundPresetsLabel => 'Пресеты';

  @override
  String get soundPresetFlat => 'Ровный';

  @override
  String get soundPresetBass => 'Усиление баса';

  @override
  String get soundPresetVocal => 'Вокал';

  @override
  String get soundPresetTreble => 'Усиление верхов';

  @override
  String get soundPresetClassical => 'Классика';

  @override
  String get soundPresetNight => 'Поздняя ночь';

  @override
  String get soundPresetCustom => 'Свой';

  @override
  String soundPresetReplacedCustom(String preset) {
    return 'Пресет «$preset» заменил ваши точки «Свой».';
  }

  @override
  String get soundSourceResponse => 'АЧХ';

  @override
  String soundSourceParametric(int count, int max) {
    return 'Параметрический · точек: $count из $max';
  }

  @override
  String soundAutoEqChip(String model, String source) {
    return 'AutoEq · $model ($source)';
  }

  @override
  String get soundAutoEqRemove => 'Убрать';

  @override
  String get soundBass => 'Бас';

  @override
  String get soundTreble => 'Верха';

  @override
  String get soundPreamp => 'Предусиление';

  @override
  String get soundPreampAuto => 'Авто';

  @override
  String soundDbValue(String value) {
    return '$value дБ';
  }

  @override
  String get soundPreampCaption =>
      'Предусиление убавляет весь звук, чтобы было куда усиливать. «Авто» задаёт его само.';

  @override
  String soundPointHint(int max) {
    return 'Коснитесь графика, чтобы добавить точку (не больше $max). Перетащите точку, чтобы сдвинуть. Сведите или разведите пальцы, чтобы сделать её шире или уже.';
  }

  @override
  String soundPointSummary(String frequency, String gain, String q) {
    return '$frequency · $gain · Q $q';
  }

  @override
  String soundPointLabel(int number, String summary) {
    return 'Точка $number: $summary';
  }

  @override
  String soundRemovePoint(int number) {
    return 'Удалить точку $number';
  }

  @override
  String get soundWidth => 'Ширина (Q)';

  @override
  String get soundWidthWide => 'Широко';

  @override
  String get soundWidthNarrow => 'Узко';

  @override
  String soundHertz(String value) {
    return '$value Гц';
  }

  @override
  String soundKilohertz(String value) {
    return '$value кГц';
  }

  @override
  String get soundAxisHertz => 'Гц';

  @override
  String soundAxisKilohertz(String value) {
    return '${value}k';
  }

  @override
  String get soundAxisZero => '0 дБ';

  @override
  String get soundDistortsAbove => 'Выше — искажения';

  @override
  String get soundHeadroom => 'Запас';

  @override
  String soundPointTooltip(String frequency, String gain) {
    return '$frequency · $gain';
  }

  @override
  String soundPinchWider(String q) {
    return 'Q $q · шире';
  }

  @override
  String soundPinchNarrower(String q) {
    return 'Q $q · уже';
  }

  @override
  String get soundReleaseToRemove => 'Отпустите, чтобы удалить';

  @override
  String soundMaxPoints(int max) {
    return 'Не больше $max точек. Удалите одну, чтобы добавить другую.';
  }

  @override
  String get soundPointRemoved => 'Точка удалена';

  @override
  String get soundClipTitle => 'Некоторые песни могут искажаться.';

  @override
  String soundClipBody(String amount) {
    return 'Лимитер поймает пики, или убавьте предусиление на $amount дБ.';
  }

  @override
  String get soundLowerPreamp => 'Убавить';

  @override
  String soundPreampLowered(String value) {
    return 'Предусиление убавлено до $value дБ';
  }

  @override
  String get soundFindHeadphones => 'Найдите свои наушники';

  @override
  String get soundFindHeadphonesSubtitle =>
      'AutoEq исправляет звук вашей модели. Работает без интернета.';

  @override
  String get soundAutoEqSpeakerNote => 'Только для наушников, не для динамика телефона.';

  @override
  String get soundHeadphoneCorrection => 'Коррекция наушников';

  @override
  String get soundCorrectionRemoved => 'Коррекция наушников убрана';

  @override
  String soundAutoEqOn(String output, String model) {
    return 'AutoEq включён для «$output»: $model';
  }

  @override
  String get soundLevelling => 'Выравнивание громкости';

  @override
  String get soundLevellingSubtitle => 'Тихие и громкие песни играют с похожей громкостью';

  @override
  String get soundTarget => 'Цель';

  @override
  String get soundTargetLabel => 'Целевая громкость';

  @override
  String get soundTargetQuiet => 'Тихо';

  @override
  String get soundTargetNormal => 'Обычно';

  @override
  String get soundTargetLoud => 'Громко';

  @override
  String get soundTargetCaption => 'LUFS — единица средней воспринимаемой громкости песни.';

  @override
  String get soundSoftening => 'Приглушать громкие места';

  @override
  String get soundSofteningSubtitle => 'Также выравнивает громкие фрагменты внутри песни';

  @override
  String get soundFooter => 'Изменения хранятся отдельно для каждого выхода.';

  @override
  String get soundResetOutput => 'Сбросить этот выход';

  @override
  String soundResetDone(String output) {
    return '«$output» снова со стандартным звуком';
  }

  @override
  String get soundForgetHint => 'Удерживайте Bluetooth-устройство, чтобы забыть его.';

  @override
  String get soundForgetDevice => 'Забыть это устройство';

  @override
  String soundForgot(String output) {
    return 'Устройство «$output» и его настройки звука забыты';
  }

  @override
  String soundForgetRefused(String output) {
    return '«$output» сейчас играет, поэтому забыть его нельзя.';
  }

  @override
  String soundNewDevice(String output) {
    return '«$output» подключён. Он начинает с ровного звука и своих настроек.';
  }

  @override
  String get soundCopySettings => 'Копировать настройки';

  @override
  String soundCopyTitle(String output) {
    return 'Копировать настройки в «$output»';
  }

  @override
  String get soundCopySubtitle =>
      'Эквалайзер, коррекция наушников и выравнивание громкости. Потом их можно изменить.';

  @override
  String get soundCopyEqOff => 'Эквалайзер выключен';

  @override
  String soundCopyWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String soundCopyWithLevelling(String sound, String target) {
    return '$sound · выравнивание: $target';
  }

  @override
  String soundCopied(String from, String to) {
    return 'Настройки «$from» скопированы в «$to»';
  }

  @override
  String get soundSettingsLevelling => 'Выравнивание громкости';

  @override
  String get soundSettingsLevellingSubtitle => 'Тихие и громкие песни играют с похожей громкостью';

  @override
  String get soundSettingsGroup => 'Звук';

  @override
  String autoEqSubtitle(String output) {
    return 'Исправляет звук наушников для «$output». Измерения из проекта AutoEq.';
  }

  @override
  String get autoEqSearchHint => 'Модель наушников, например HD 600';

  @override
  String get autoEqSearchLabel => 'Поиск моделей наушников';

  @override
  String get autoEqPopular => 'Популярные модели';

  @override
  String get autoEqResults => 'Результаты';

  @override
  String autoEqRowSubtitle(String fit, String source, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фильтра',
      many: '$count фильтров',
      few: '$count фильтра',
      one: '$count фильтр',
    );
    return '$fit · измерено: $source · $_temp0';
  }

  @override
  String get autoEqFitOverEar => 'Полноразмерные';

  @override
  String get autoEqFitInEar => 'Внутриканальные';

  @override
  String get autoEqFitEarbud => 'Вкладыши';

  @override
  String get autoEqApplied => 'Вкл.';

  @override
  String autoEqNoMatch(String query) {
    return 'Нет наушников по запросу «$query»';
  }

  @override
  String get autoEqNoMatchHint => 'Проверьте написание или поищите по бренду.';

  @override
  String autoEqShowingFirst(int count) {
    return 'Показаны первые $count. Введите больше, чтобы сузить список.';
  }

  @override
  String get autoEqLoading => 'Загружаем модели наушников';

  @override
  String get autoEqLoadFailed => 'Не удалось загрузить список наушников';

  @override
  String get autoEqCredit =>
      'AutoEq, автор Jaakko Pasanen (лицензия MIT). Измерения oratory1990, crinacle и других обозревателей.';

  @override
  String get playlistImportMenu => 'Импортировать плейлист';

  @override
  String playlistImportedTitle(String name) {
    return 'Импортирован «$name»';
  }

  @override
  String playlistImportSummaryMissing(int found, int total, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total песен',
      many: '$total песен',
      few: '$total песен',
      one: '$total песни',
    );
    String _temp1 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '$missing песен нет',
      many: '$missing песен нет',
      few: '$missing песен нет',
      one: '$missing песни нет',
    );
    return 'Найдено $found из $_temp0. $_temp1 на этом телефоне.';
  }

  @override
  String playlistImportSummaryAllFound(int found, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total песен',
      many: '$total песен',
      few: '$total песен',
      one: '$total песни',
    );
    String _temp1 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Все они есть',
      many: 'Все они есть',
      few: 'Все они есть',
      one: 'Все они есть ($total)',
    );
    return 'Найдено $found из $_temp0. $_temp1 на этом телефоне.';
  }

  @override
  String playlistImportNameClash(String baseName, String name) {
    return 'Плейлист «$baseName» у вас уже есть, поэтому этот называется «$name».';
  }

  @override
  String get playlistImportRename => 'Переименовать';

  @override
  String get playlistImportMissingHeader => 'Нет на этом телефоне';

  @override
  String playlistImportMissingNoteMade(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: 'Они не попали в плейлист. Скопируйте их',
      many: 'Они не попали в плейлист. Скопируйте их',
      few: 'Они не попали в плейлист. Скопируйте их',
      one: 'В плейлист не попали песни ($missing). Скопируйте их',
    );
    return '$_temp0 в папку Music и импортируйте файл ещё раз.';
  }

  @override
  String playlistImportMissingNoteNothing(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: 'их',
      many: 'их',
      few: 'их',
      one: 'недостающие песни ($missing)',
    );
    return 'Скопируйте $_temp0 в папку Music и импортируйте файл ещё раз.';
  }

  @override
  String get playlistImportNothingTitle => 'Ничего не импортировано';

  @override
  String playlistImportNothingSummary(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Ни одной из $total песен в «$name» нет на этом телефоне.',
      many: 'Ни одной из $total песен в «$name» нет на этом телефоне.',
      few: 'Ни одной из $total песен в «$name» нет на этом телефоне.',
      one: 'Ни одной песни из «$name» ($total) нет на этом телефоне.',
    );
    return '$_temp0';
  }

  @override
  String playlistImportUnreadableTitle(String fileName) {
    return 'Не удалось прочитать «$fileName»';
  }

  @override
  String get playlistImportUnreadableSummary =>
      'Файл может быть повреждён или пуст. Плейлист не создан.';

  @override
  String get playlistImportDone => 'Готово';

  @override
  String get playlistImportOpen => 'Открыть плейлист';

  @override
  String get playlistImportOk => 'ОК';

  @override
  String playlistImportNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get playlistImportFallbackName => 'Плейлист';

  @override
  String get playlistImportFailed => 'Не удалось импортировать плейлист.';

  @override
  String get playlistImportTryAgain => 'Повторить';

  @override
  String get backupSettingsGroup => 'Резервная копия';

  @override
  String get backupSettingsRowTitle => 'Копия плейлистов и настроек';

  @override
  String get backupSettingsRowSubtitle => 'В папку, которую вы видите';

  @override
  String get backupSettingsRowFailed =>
      'Последнее копирование не удалось. Нажмите, чтобы исправить.';

  @override
  String get backupRestoreRowTitle => 'Восстановить из копии';

  @override
  String get backupPageTitle => 'Резервная копия';

  @override
  String get backupStatusSafeTitle => 'Ваши плейлисты и настройки сохранены в копии';

  @override
  String get backupStatusOffTitle => 'Автоматическое копирование выключено';

  @override
  String backupStatusLastBody(String when, String folder) {
    return 'Последняя копия: $when. Файлы лежат в папке «$folder», их видит любой файловый менеджер.';
  }

  @override
  String get backupStatusNoneTitle => 'Копий пока нет';

  @override
  String get backupStatusNoneAutoBody =>
      'Первую приложение сделает само, когда у вас появится плейлист, избранная песня или оценка.';

  @override
  String get backupStatusNoneNoFolderBody =>
      'Сначала выберите папку на телефоне. Туда будут сохраняться копии.';

  @override
  String get backupStatusNoneOffBody =>
      'Автоматическое копирование выключено. Сделайте копию сейчас, чтобы сохранить плейлисты и настройки.';

  @override
  String get backupStatusFailedTitle => 'Последнее копирование не удалось';

  @override
  String backupStatusFailedBody(String folder) {
    return 'Не удалось сделать копию. Приложение не может сохранить в папку «$folder». Возможно, папку удалили или вынули SD-карту. Плейлисты и настройки на телефоне в порядке.';
  }

  @override
  String get backupChooseFolder => 'Выбрать папку';

  @override
  String get backupTryAgain => 'Повторить';

  @override
  String get backupNow => 'Сделать копию сейчас';

  @override
  String get backupNowBusy => 'Копируем…';

  @override
  String get backupAutoHeader => 'Автоматическое копирование';

  @override
  String get backupAutoSwitch => 'Копировать автоматически';

  @override
  String backupAutoDailySubtitle(int count) {
    return 'Раз в день, даже когда приложение закрыто. Хранятся последние копии: $count.';
  }

  @override
  String backupAutoWeeklySubtitle(int count) {
    return 'Раз в неделю, даже когда приложение закрыто. Хранятся последние копии: $count.';
  }

  @override
  String get backupAutoOffSubtitle => 'Выкл. Нажмите «Сделать копию сейчас», чтобы создать копию.';

  @override
  String get backupAutoNoFolderSubtitle => 'Начнётся, когда выберете папку';

  @override
  String get backupAutoOffNoFolderSubtitle => 'Выкл.';

  @override
  String get backupHowOften => 'Как часто';

  @override
  String get backupEveryDay => 'Каждый день';

  @override
  String get backupEveryWeek => 'Каждую неделю';

  @override
  String get backupFolderSubtitle => 'Папка для копий';

  @override
  String get backupFolderCantSave => 'Сюда нельзя сохранить';

  @override
  String get backupFolderNone => 'Папка ещё не выбрана';

  @override
  String get backupFolderChange => 'Изменить';

  @override
  String get backupFolderChoose => 'Выбрать';

  @override
  String get backupHoldsHeader => 'Что входит в копию';

  @override
  String get backupHoldsPlaylists => 'Плейлисты';

  @override
  String get backupHoldsFavourites => 'Избранное';

  @override
  String get backupHoldsRatings => 'Оценки';

  @override
  String get backupHoldsTagFixes => 'Исправления тегов';

  @override
  String get backupHoldsAnalysis => 'Анализ песен';

  @override
  String backupAnalysisSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0';
  }

  @override
  String get backupAnalysisNone => 'Пока нет';

  @override
  String get backupAnalysisAddedNote =>
      'Добавится к песням, ещё не проанализированным на этом телефоне';

  @override
  String get backupAnalysisSomeNote =>
      'Остальные уже проанализированы, изменены или их нет на телефоне';

  @override
  String get backupAnalysisZeroNote =>
      'Песни уже проанализированы, изменены или их нет на телефоне';

  @override
  String get backupHoldsChords => 'Аккорды';

  @override
  String backupChordsSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0';
  }

  @override
  String get backupChordsNone => 'Пока нет';

  @override
  String get backupChordsAddedNote =>
      'Добавятся к песням, у которых на этом телефоне ещё нет аккордов';

  @override
  String get backupChordsSomeNote => 'У остальных уже есть аккорды на телефоне или их нет на нём';

  @override
  String get backupChordsZeroNote => 'У этих песен уже есть аккорды на телефоне или их нет на нём';

  @override
  String get backupHoldsSettings => 'Настройки';

  @override
  String get backupHoldsAll => 'Все';

  @override
  String get backupHoldsSounds => 'Ваши звуки';

  @override
  String get backupHoldsSoundsNote => 'Ваши звуки в EQ & FX';

  @override
  String backupSoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count звука',
      many: '$count звуков',
      few: '$count звука',
      one: '$count звук',
      zero: 'Нет',
    );
    return '$_temp0';
  }

  @override
  String get backupHoldsProgressions => 'Ваши последовательности аккордов';

  @override
  String backupProgressionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count последовательности',
      many: '$count последовательностей',
      few: '$count последовательности',
      one: '$count последовательность',
      zero: 'Нет',
    );
    return '$_temp0';
  }

  @override
  String get backupMusicNotCopied => 'Музыкальные файлы не копируются. Они остаются на месте.';

  @override
  String backupBeforeRestoreTitle(String when) {
    return '$when · Перед восстановлением';
  }

  @override
  String get backupRecentHeader => 'Последние копии';

  @override
  String backupRecentNone(String fileName) {
    return 'Здесь будут копии с названиями вроде $fileName.';
  }

  @override
  String backupFileDetails(String fileName, String size) {
    return '$fileName · $size';
  }

  @override
  String backupSizeKb(int kilobytes) {
    return '$kilobytes КБ';
  }

  @override
  String backupSizeMb(String megabytes) {
    return '$megabytes МБ';
  }

  @override
  String backupWhenToday(String time) {
    return 'Сегодня, $time';
  }

  @override
  String backupWhenYesterday(String time) {
    return 'Вчера, $time';
  }

  @override
  String backupWhenDay(String date, String time) {
    return '$date, $time';
  }

  @override
  String backupWhenTodayInSentence(String time) {
    return 'сегодня, $time';
  }

  @override
  String backupWhenYesterdayInSentence(String time) {
    return 'вчера, $time';
  }

  @override
  String get backupOpenRestoreSubtitle => 'Выберите копию и сначала посмотрите, что в ней';

  @override
  String backupSavedSnack(String folder, String fileName) {
    return 'Копия сохранена: $folder/$fileName';
  }

  @override
  String get backupNothingToSaveSnack =>
      'Копировать пока нечего. Сначала создайте плейлист, добавьте песню в избранное или оцените.';

  @override
  String get backupUnchangedSnack => 'С прошлой копии ничего не изменилось, новый файл не нужен.';

  @override
  String backupFailedSnack(String folder) {
    return 'Не удалось сделать копию. Приложение не может сохранить в папку «$folder».';
  }

  @override
  String backupFolderShownSnack(String folder) {
    return 'Показаны копии из $folder';
  }

  @override
  String backupFolderChangedSnack(String folder) {
    return 'Новые копии будут в папке «$folder». Старые останутся на месте.';
  }

  @override
  String backupFolderPickedSnack(String folder) {
    return 'Копии сохраняются в папку «$folder»';
  }

  @override
  String get backupRestoreIntro =>
      'Выберите копию. Вы увидите, что в ней, до того как что-то изменится.';

  @override
  String backupRestoreInFolder(String folder) {
    return 'В $folder';
  }

  @override
  String get backupChooseFile => 'Выбрать файл копии…';

  @override
  String get backupChooseFileSubtitle => 'Из другой папки или копия со старого телефона';

  @override
  String backupRestoreNoneTitle(String folder) {
    return 'В $folder нет копий';
  }

  @override
  String get backupRestoreNoneBody =>
      'Копия со старого телефона может быть в другой папке, например Download.';

  @override
  String get backupRestoreNoFolderTitle => 'Папка для копий ещё не выбрана';

  @override
  String get backupRestoreNoFolderBody => 'Выберите папку с копиями или один файл копии.';

  @override
  String backupRestoreListFailed(String folder) {
    return 'Приложение не может открыть $folder';
  }

  @override
  String get backupChangeFolder => 'Изменить папку';

  @override
  String get backupRestoreListFailedBody => 'Выберите вместо этого файл копии.';

  @override
  String get backupRestoreConfirmTitle => 'Восстановить эту копию?';

  @override
  String backupRestoreFileLine(String when, String fileName) {
    return '$when · $fileName';
  }

  @override
  String get backupRestoreWarningStrong =>
      'Это заменит ваши нынешние плейлисты, избранное, оценки, исправления тегов и настройки.';

  @override
  String get backupRestoreWarningStrongWithSounds =>
      'Это заменит ваши нынешние плейлисты, избранное, оценки, исправления тегов, настройки и свои звуки в EQ & FX.';

  @override
  String get backupRestoreWarningStrongWithProgressions =>
      'Это заменит ваши нынешние плейлисты, избранное, оценки, исправления тегов, настройки, свои звуки в EQ & FX и свои последовательности аккордов.';

  @override
  String get backupRestoreWarningRest =>
      'Музыкальные файлы не затрагиваются. Сначала приложение сохранит копию текущего состояния, чтобы можно было вернуться.';

  @override
  String get backupCancel => 'Отмена';

  @override
  String get backupRestoreAction => 'Восстановить';

  @override
  String get backupRestoring => 'Восстанавливаем…';

  @override
  String get backupWrongNotBackupTitle => 'Это не копия из этого приложения';

  @override
  String backupWrongNotBackupBody(String fileName) {
    return 'В «$fileName» нет плейлистов и настроек, которые приложение может прочитать.';
  }

  @override
  String get backupWrongDamagedTitle => 'Копия повреждена';

  @override
  String backupWrongDamagedBody(String fileName) {
    return '«$fileName» не открывается. Возможно, файл обрезался при копировании.';
  }

  @override
  String get backupWrongNewerTitle => 'Копия сделана в более новой версии приложения';

  @override
  String backupWrongNewerBody(String fileName) {
    return 'Обновите приложение и снова попробуйте «$fileName».';
  }

  @override
  String get backupNothingChangedTitle => 'Ничего не изменено';

  @override
  String get backupNothingChangedBody =>
      'Плейлисты, избранное, оценки, заметки, исправления тегов, настройки, свои звуки в EQ & FX и свои последовательности аккордов остались как были.';

  @override
  String get backupChooseAnother => 'Выбрать другой';

  @override
  String get backupOk => 'ОК';

  @override
  String backupOpenFailedSnack(String fileName) {
    return 'Не удалось открыть $fileName. Повторите попытку.';
  }

  @override
  String get backupRestoreFailedSnack => 'Не удалось восстановить. Ничего не изменено.';

  @override
  String get backupDoneTitle => 'Копия восстановлена';

  @override
  String backupDoneFrom(String when, String fileName) {
    return 'Из копии: $when · $fileName';
  }

  @override
  String get backupDoneWhatCameBack => 'Что вернулось';

  @override
  String get backupDoneMusicNotTouched => 'Музыкальные файлы не затрагивались.';

  @override
  String get backupDoneFoldersNotInBackup =>
      'Ваш выбор папок с музыкой не сохраняется в копии. Проверить его можно здесь: Настройки › Папки с музыкой.';

  @override
  String get backupUndoRestore => 'Отменить восстановление';

  @override
  String get backupDone => 'Готово';

  @override
  String get backupUndoFailedSnack => 'Не удалось отменить восстановление';

  @override
  String get backupUndoneSnack => 'Всё как до восстановления';

  @override
  String get backupUndoneAnalysisStaysSnack => 'Всё как раньше. Анализ песен остаётся.';

  @override
  String get backupUndoneAnalysisAndChordsStaySnack =>
      'Всё как раньше. Анализ песен и аккорды остаются.';

  @override
  String get backupUndoneChordsStaySnack => 'Всё как раньше. Аккорды остаются.';

  @override
  String get backupMissingHeader => 'Нет на этом телефоне';

  @override
  String backupMissingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песен из копии нет на этом телефоне. То, что к ним относится, пропущено:',
      many: '$count песен из копии нет на этом телефоне. То, что к ним относится, пропущено:',
      few: '$count песен из копии нет на этом телефоне. То, что к ним относится, пропущено:',
      one: '$count песни из копии нет на этом телефоне. То, что к ней относится, пропущено:',
    );
    return '$_temp0';
  }

  @override
  String get backupMissingPlaylistSongs => 'Песни в плейлистах';

  @override
  String get backupMissingPlays => 'Прослушивания';

  @override
  String backupMissingSong(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String backupMissingShowAll(int count) {
    return 'Показать все: $count';
  }

  @override
  String get tagEditorMenuItem => 'Изменить теги';

  @override
  String get tagEditorEditAlbum => 'Изменить теги';

  @override
  String tagEditorEditAlbumLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Изменить теги всех $count песен',
      many: 'Изменить теги всех $count песен',
      few: 'Изменить теги всех $count песен',
      one: 'Изменить теги всех песен: $count',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorTitleOne => 'Изменить теги';

  @override
  String tagEditorTitleMany(int count) {
    return 'Изменить песни: $count';
  }

  @override
  String get tagEditorSave => 'Сохранить';

  @override
  String tagEditorSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorPickedSongs => 'Выбранные песни';

  @override
  String tagEditorShowAllSongs(int count) {
    return 'Показать все песни: $count';
  }

  @override
  String get tagEditorShowFewer => 'Показать меньше';

  @override
  String get tagEditorBackupNoteTitle => 'Копия сохраняется';

  @override
  String tagEditorBackupNoteBody(String folder) {
    return 'Перед изменением файлов старые теги копируются в папку «$folder». Отменить можно и сразу после сохранения.';
  }

  @override
  String get tagEditorBackupNoteNoFolder =>
      'Перед изменением файлов старые теги копируются в вашу папку для копий. Папку вы выберете при сохранении. Отменить можно и сразу после сохранения.';

  @override
  String get tagEditorTagsHeader => 'Теги';

  @override
  String get tagEditorFieldTitle => 'Название';

  @override
  String get tagEditorFieldArtist => 'Исполнитель';

  @override
  String get tagEditorFieldAlbum => 'Альбом';

  @override
  String get tagEditorFieldAlbumArtist => 'Исполнитель альбома';

  @override
  String get tagEditorFieldGenre => 'Жанр';

  @override
  String get tagEditorFieldYear => 'Год';

  @override
  String get tagEditorFieldTrackNumber => 'Номер трека';

  @override
  String get tagEditorChanged => 'Изменено';

  @override
  String tagEditorRevert(String field) {
    return 'Отменить изменение: $field';
  }

  @override
  String tagEditorWas(String value) {
    return 'Было: «$value»';
  }

  @override
  String tagEditorForAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Для всех $count песен',
      many: 'Для всех $count песен',
      few: 'Для всех $count песен',
      one: 'Для всех песен: $count',
      two: 'Для обеих песен',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixed(String values, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'У песен разные значения: $values. Введите одно значение для всех $count.',
      many: 'У песен разные значения: $values. Введите одно значение для всех $count.',
      few: 'У песен разные значения: $values. Введите одно значение для всех $count.',
      one: 'У песен разные значения: $values. Введите одно значение для всех ($count).',
      two: 'У каждой песни своё: $values. Введите одно значение для обеих.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixedMore(String shown, int count) {
    return '$shown и ещё $count';
  }

  @override
  String tagEditorQuoted(String value) {
    return '«$value»';
  }

  @override
  String get tagEditorEmptyValue => '(пусто)';

  @override
  String tagEditorMixedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'У каждой песни своё название. Введите текст, только чтобы дать всем $count одинаковое.',
      many:
          'У каждой песни своё название. Введите текст, только чтобы дать всем $count одинаковое.',
      few: 'У каждой песни своё название. Введите текст, только чтобы дать всем $count одинаковое.',
      one:
          'У каждой песни своё название. Введите текст, только чтобы дать всем ($count) одинаковое.',
      two: 'У каждой песни своё название. Введите текст, только чтобы дать обеим одинаковое.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepDifferent => 'Оставить разные значения';

  @override
  String get tagEditorNoYear => 'Без года';

  @override
  String get tagEditorNoTrackNumber => 'Без номера трека';

  @override
  String get tagEditorTrackKeepsOwn => 'У каждой песни свой';

  @override
  String tagEditorTrackNow(String values) {
    return 'Сейчас: $values.';
  }

  @override
  String tagEditorTrackNowSomeWithout(String values, int count) {
    return 'Сейчас: $values (без номера: $count).';
  }

  @override
  String get tagEditorTrackAlone => 'Чтобы изменить номер трека, редактируйте песню отдельно.';

  @override
  String get tagEditorEmpty => 'Пусто';

  @override
  String get tagEditorYearError => 'Введите год из 4 цифр, например 2016';

  @override
  String get tagEditorTrackNumberError => 'Введите номер трека, например 3 или 3/12';

  @override
  String tagEditorRemoveJunk(String part) {
    return 'Убрать «$part» из названия?';
  }

  @override
  String get tagEditorRemove => 'Убрать';

  @override
  String tagEditorSplitArtistsAsk(int count) {
    return 'Похоже, здесь исполнителей: $count. Разделить, чтобы у каждого была своя страница?';
  }

  @override
  String tagEditorSplitGenresAsk(int count) {
    return 'Похоже, здесь жанров: $count. Разделить?';
  }

  @override
  String get tagEditorSplitArtistsNote =>
      'Это только предложение: в некоторых именах есть запятая, & или /, например AC/DC или Earth, Wind & Fire.';

  @override
  String get tagEditorSplitGenresNote =>
      'Это только предложение: в некоторых жанрах есть / или &, например R&B или Drum & Bass.';

  @override
  String tagEditorSplitIntoArtists(int count) {
    return 'Разделить на исполнителей: $count';
  }

  @override
  String get tagEditorSplit => 'Разделить';

  @override
  String tagEditorSplitEachArtistsAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'У $count песен в одном имени несколько исполнителей, например «$example».',
      many: 'У $count песен в одном имени несколько исполнителей, например «$example».',
      few: 'У $count песен в одном имени несколько исполнителей, например «$example».',
      one: 'У песен ($count) в одном имени несколько исполнителей, например «$example».',
    );
    return '$_temp0';
  }

  @override
  String tagEditorSplitEachGenresAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'У $count песен в одном названии несколько жанров, например «$example».',
      many: 'У $count песен в одном названии несколько жанров, например «$example».',
      few: 'У $count песен в одном названии несколько жанров, например «$example».',
      one: 'У песен ($count) в одном названии несколько жанров, например «$example».',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorSplitEach => 'Разделить у каждой';

  @override
  String tagEditorWillSplitArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Исполнители разделятся у $count песен.',
      many: 'Исполнители разделятся у $count песен.',
      few: 'Исполнители разделятся у $count песен.',
      one: 'Исполнители разделятся у песен: $count.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorWillSplitGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Жанры разделятся у $count песен.',
      many: 'Жанры разделятся у $count песен.',
      few: 'Жанры разделятся у $count песен.',
      one: 'Жанры разделятся у песен: $count.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorDontSplit => 'Не разделять';

  @override
  String tagEditorArtistsLabel(int count) {
    return 'Исполнители · $count';
  }

  @override
  String tagEditorGenresLabel(int count) {
    return 'Жанры · $count';
  }

  @override
  String tagEditorSavedAsArtists(int count) {
    return 'В файле сохранятся отдельные исполнители: $count.';
  }

  @override
  String tagEditorSavedAsGenres(int count) {
    return 'В файле сохранятся отдельные жанры: $count.';
  }

  @override
  String get tagEditorJoin => 'Объединить в одно';

  @override
  String get tagEditorAiNote =>
      'ИИ-теги (стиль, настроение, инструменты, язык) здесь не редактируются. Нажмите на тег в «Сейчас играет › О песне» и выберите «Неверно?».';

  @override
  String get tagEditorDiscardTitle => 'Отменить изменения?';

  @override
  String tagEditorDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Изменения в $count песнях не сохранены. Файлы останутся как есть.',
      many: 'Изменения в $count песнях не сохранены. Файлы останутся как есть.',
      few: 'Изменения в $count песнях не сохранены. Файлы останутся как есть.',
      one: 'Изменения в песнях ($count) не сохранены. Файлы останутся как есть.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepEditing => 'Продолжить правку';

  @override
  String get tagEditorDiscard => 'Сбросить';

  @override
  String tagEditorConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Сохранить изменения в $count файлах?',
      many: 'Сохранить изменения в $count файлах?',
      few: 'Сохранить изменения в $count файлах?',
      one: 'Сохранить изменения в файлах ($count)?',
    );
    return '$_temp0';
  }

  @override
  String tagEditorAlreadyMatch(String what, int count) {
    return '$what · уже совпадают: $count';
  }

  @override
  String tagEditorPickedSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count выбранные песни',
      many: '$count выбранных песен',
      few: '$count выбранные песни',
      one: '$count выбранная песня',
    );
    return '$_temp0';
  }

  @override
  String tagEditorLineLabel(String field, String songs) {
    return '$field · $songs';
  }

  @override
  String tagEditorSplitInto(int count, String names) {
    return 'Разделить на $count: $names';
  }

  @override
  String tagEditorJoinedBack(String name) {
    return 'Объединено в одно: $name';
  }

  @override
  String get tagEditorSplitSeparateArtists => 'Разделить на отдельных исполнителей';

  @override
  String get tagEditorSplitSeparateGenres => 'Разделить на отдельные жанры';

  @override
  String get tagEditorRemoved => 'Удалено';

  @override
  String get tagEditorBackedUpFirst => 'Сначала сохраняется копия старых тегов';

  @override
  String tagEditorBackedUpTo(String path) {
    return 'В $path. Ваши исправления ИИ-тегов не меняются.';
  }

  @override
  String get tagEditorCancel => 'Отмена';

  @override
  String tagEditorSaveFiles(int count) {
    return 'Сохранить файлы: $count';
  }

  @override
  String get tagEditorSaving => 'Сохранение…';

  @override
  String tagEditorSavingProgress(int done, int total) {
    return 'Сохранение файлов: $done из $total…';
  }

  @override
  String get tagEditorSavedOne => 'Сохранено. Копия старых тегов есть.';

  @override
  String tagEditorSavedMany(int count) {
    return 'Сохранено файлов: $count. Копия старых тегов есть.';
  }

  @override
  String get tagEditorUndoneOne => 'Отменено. У файла снова старые теги.';

  @override
  String tagEditorUndoneMany(int count) {
    return 'Отменено. Старые теги вернулись в файлы: $count.';
  }

  @override
  String tagEditorUndonePartly(int left, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'Отменено в $done из $total файлов. Остальные $left сохраняют новые теги.',
      many: 'Отменено в $done из $total файлов. Остальные $left сохраняют новые теги.',
      few: 'Отменено в $done из $total файлов. Остальные $left сохраняют новые теги.',
      one: 'Отменено в $done из $total файлов. Остальные ($left) сохраняют новые теги.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorUndoFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не удалось отменить. Файлы сохраняют новые теги.',
      many: 'Не удалось отменить. Файлы сохраняют новые теги.',
      few: 'Не удалось отменить. Файлы сохраняют новые теги.',
      one: 'Не удалось отменить. Файлы ($count) сохраняют новые теги.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultTitle(int saved, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total песен',
      many: '$total песен',
      few: '$total песен',
      one: '$total песни',
    );
    return 'Сохранено $saved из $_temp0';
  }

  @override
  String tagEditorResultSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не удалось изменить: $count. Эти файлы остались как были.',
      many: 'Не удалось изменить: $count. Эти файлы остались как были.',
      few: 'Не удалось изменить: $count. Эти файлы остались как были.',
      one: 'Не удалось изменить: $count. Эти файлы остались как были.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorNothingChangedTitle => 'Ни одна песня не изменена';

  @override
  String tagEditorNothingChangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не удалось изменить ни одну из $count песен. Они остались как были.',
      many: 'Не удалось изменить ни одну из $count песен. Они остались как были.',
      few: 'Не удалось изменить ни одну из $count песен. Они остались как были.',
      one: 'Не удалось изменить песни ($count). Они остались как были.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCouldntChangeHeader => 'Не удалось изменить';

  @override
  String tagEditorResultBackupTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Старые теги $count сохранённых песен есть в копии',
      many: 'Старые теги $count сохранённых песен есть в копии',
      few: 'Старые теги $count сохранённых песен есть в копии',
      one: 'Старые теги сохранённых песен ($count) есть в копии',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultBackupBody(String path) {
    return 'В $path. «Отменить» вернёт их.';
  }

  @override
  String get tagEditorOk => 'ОК';

  @override
  String get tagEditorNoFolderTitle => 'Сначала выберите папку для копий';

  @override
  String get tagEditorNoFolderBody =>
      'Старые теги копируются туда до изменения файлов, чтобы их можно было вернуть.';

  @override
  String get tagEditorFolderFailedTitle => 'Не удалось сохранить копию старых тегов';

  @override
  String get tagEditorFolderFailedBody =>
      'Ничего не изменено. Папку для копий использовать нельзя. Выберите другую и сохраните снова.';

  @override
  String get tagEditorChooseFolder => 'Выбрать папку';

  @override
  String tagEditorProblemFileType(String type) {
    return 'Файл $type. Приложение не может записывать теги в файлы этого типа.';
  }

  @override
  String get tagEditorProblemStorage => 'На SD-карте, которую это приложение не может изменять.';

  @override
  String get tagEditorProblemAndroidTooOld =>
      'На телефоне Android 10 или старше. Приложение может изменять файлы начиная с Android 11.';

  @override
  String get tagEditorProblemSpace =>
      'На телефоне не хватает места, чтобы безопасно изменить этот файл.';

  @override
  String get tagEditorProblemAccess => 'Вы не разрешили приложению изменить этот файл.';

  @override
  String get tagEditorProblemNotFound => 'Файла нет. Возможно, его переместили или удалили.';

  @override
  String get tagEditorProblemRead => 'Не удалось прочитать теги файла.';

  @override
  String get tagEditorProblemWrite => 'Не удалось записать новые теги.';

  @override
  String get tagEditorProblemVerify => 'Новые теги прочитались не так, как ожидалось.';

  @override
  String tagEditorProblemRestore(String path) {
    return 'Запись не удалась, и старый файл вернуть не получилось. Старая песня лежит в $path.';
  }

  @override
  String get tagEditorProblemRestoreKept =>
      'Запись не удалась, и старый файл вернуть не получилось. Приложение сохранило старую песню и предложит вернуть её при следующем запуске.';

  @override
  String get tagEditorProblemBrokenEarlier =>
      'Приложение закрылось во время сохранения этой песни, и она ещё не возвращена.';

  @override
  String get tagEditorFieldLyrics => 'Текст';

  @override
  String get tagEditorLyricsHeader => 'Текст песни';

  @override
  String get tagEditorNoLyrics => 'Текста нет. Введите или вставьте его здесь.';

  @override
  String get tagEditorKeepEachLyrics => 'Оставить текст каждой песни';

  @override
  String get tagEditorLyricsHelp => 'Простой текст, сохраняется внутри музыкального файла.';

  @override
  String get tagEditorLyricsFileWins =>
      'Сохраняется внутри файла. Вместо этого текста Suzu показывает файл .lrc этой песни.';

  @override
  String get tagEditorTimedLyricsWin =>
      'Сохраняется внутри файла. Вместо этого текста Suzu показывает текст этой песни с разметкой по времени.';

  @override
  String tagEditorLyricsMixed(int count, int total) {
    return 'Текст есть у $count из $total песен. Введите, чтобы заменить у всех $total.';
  }

  @override
  String tagEditorNewLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Новый текст, $count строки',
      many: 'Новый текст, $count строк',
      few: 'Новый текст, $count строки',
      one: 'Новый текст, $count строка',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCoverHeader => 'Обложка';

  @override
  String get tagEditorFieldCover => 'Обложка';

  @override
  String get tagEditorCoverInFile => 'Обложка из файла';

  @override
  String get tagEditorCoverInFileBody => 'Картинка, сохранённая внутри песни';

  @override
  String get tagEditorNoCoverInFile => 'В файле нет обложки';

  @override
  String get tagEditorNoCoverInFileBody => 'Приложение показывает обложку по умолчанию';

  @override
  String get tagEditorKeepEachCover => 'Оставить обложку каждой песни';

  @override
  String tagEditorCoverCount(int count, int total) {
    return 'Есть у $count из $total песен';
  }

  @override
  String get tagEditorChooseImage => 'Выбрать картинку…';

  @override
  String get tagEditorChooseImageBody => 'Из ваших фото';

  @override
  String get tagEditorImagePicked => 'Выбрано из ваших фото';

  @override
  String get tagEditorRemoveCover => 'Убрать обложку';

  @override
  String get tagEditorRemoveCoverBody => 'Вместо неё будет обложка по умолчанию';

  @override
  String get tagEditorNewCover => 'Новая картинка';

  @override
  String get tagEditorCoverRemoved => 'Убрана. Видна обложка по умолчанию.';

  @override
  String get trimSongMenu => 'Обрезать песню';

  @override
  String get trimSongTitle => 'Обрезка песни';

  @override
  String get trimSongSave => 'Сохранить';

  @override
  String trimSongFacts(String artist, String length, String type) {
    return '$artist · $length · $type';
  }

  @override
  String get trimSongHint =>
      'Перетащите два маркера, чтобы выбрать, что оставить. Разведите пальцы для увеличения.';

  @override
  String get trimSongReading => 'Читаем песню…';

  @override
  String get trimSongWaveformFailed => 'Не удалось прочитать звук этой песни.';

  @override
  String get trimSongWaveformFailedBody => 'Возможно, файл повреждён. Песня играет, как и раньше.';

  @override
  String get trimSongTryAgain => 'Повторить';

  @override
  String trimSongUnsupported(String type) {
    return 'Обрезка файлов $type пока недоступна.';
  }

  @override
  String trimSongUnsupportedFile(String type) {
    return 'Этот файл $type нельзя обрезать.';
  }

  @override
  String get trimSongUnsupportedBody =>
      'Большинство песен MP3, WAV, M4A, FLAC, OGG и Opus можно обрезать.';

  @override
  String get trimSongAndroidTooOld => 'Для обрезки песен нужен Android 11 или новее.';

  @override
  String trimSongAndroidTooOldBody(String version) {
    return 'На этом телефоне Android $version. Песня играет, как и раньше.';
  }

  @override
  String get trimSongStartHandle => 'Начало фрагмента, который останется';

  @override
  String get trimSongEndHandle => 'Конец фрагмента, который останется';

  @override
  String trimSongStartValue(String time) {
    return 'Начало: $time';
  }

  @override
  String trimSongEndValue(String time) {
    return 'Конец: $time';
  }

  @override
  String get trimSongPlayFromView => 'Играть с середины видимой части';

  @override
  String trimSongKeptEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString секунды',
      many: '$secondsString секунд',
      few: '$secondsString секунды',
      one: '$secondsString секунду',
    );
    return 'Сдвинуть оставляемую часть на $_temp0 раньше';
  }

  @override
  String trimSongKeptLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString секунды',
      many: '$secondsString секунд',
      few: '$secondsString секунды',
      one: '$secondsString секунду',
    );
    return 'Сдвинуть оставляемую часть на $_temp0 позже';
  }

  @override
  String get trimSongZoomOut => 'Отдалить';

  @override
  String get trimSongZoomIn => 'Приблизить';

  @override
  String get trimSongInView => 'Видимая часть песни';

  @override
  String trimSongRange(String start, String end) {
    return 'С $start до $end';
  }

  @override
  String get trimSongStart => 'Начало';

  @override
  String get trimSongEnd => 'Конец';

  @override
  String get trimSongNewLength => 'Новая длительность';

  @override
  String trimSongOldLength(String length) {
    return 'было $length';
  }

  @override
  String get trimSongPlay => 'Играть';

  @override
  String trimSongPlayLast(int seconds) {
    return 'Играть последние $seconds с';
  }

  @override
  String get trimSongStop => 'Стоп';

  @override
  String get trimSongTapTip => 'Нажмите внутри оставляемой части, чтобы играть с этого места.';

  @override
  String get trimSongFineTune => 'Точная настройка';

  @override
  String trimSongStepBack(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '−$secondsString с';
  }

  @override
  String trimSongStepForward(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '+$secondsString с';
  }

  @override
  String trimSongStartEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString секунды',
      many: '$secondsString секунд',
      few: '$secondsString секунды',
      one: '$secondsString секунду',
    );
    return 'Сдвинуть начало на $_temp0 раньше';
  }

  @override
  String trimSongStartLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString секунды',
      many: '$secondsString секунд',
      few: '$secondsString секунды',
      one: '$secondsString секунду',
    );
    return 'Сдвинуть начало на $_temp0 позже';
  }

  @override
  String trimSongEndEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString секунды',
      many: '$secondsString секунд',
      few: '$secondsString секунды',
      one: '$secondsString секунду',
    );
    return 'Сдвинуть конец на $_temp0 раньше';
  }

  @override
  String trimSongEndLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString секунды',
      many: '$secondsString секунд',
      few: '$secondsString секунды',
      one: '$secondsString секунду',
    );
    return 'Сдвинуть конец на $_temp0 позже';
  }

  @override
  String trimSongConfirmTitle(String title, String length) {
    return 'Обрезать «$title» до $length?';
  }

  @override
  String get trimSongConfirmBody => 'Отрезанные части удаляются из файла навсегда.';

  @override
  String get trimSongKeeps => 'Останется';

  @override
  String get trimSongLength => 'Длительность';

  @override
  String trimSongLengthChange(String oldLength, String newLength) {
    return '$oldLength → $newLength';
  }

  @override
  String get trimSongCancel => 'Отмена';

  @override
  String get trimSongConfirmCut => 'Обрезать и сохранить';

  @override
  String get trimSongTrimming => 'Обрезаем…';

  @override
  String trimSongDone(String title, String oldLength, String newLength) {
    return 'Обрезано: «$title» · $oldLength → $newLength';
  }

  @override
  String trimSongFailed(String title) {
    return 'Не удалось обрезать «$title».';
  }

  @override
  String get trimSongFileUnchanged => 'Файл не изменён.';

  @override
  String get trimSongNoSpace => 'На телефоне не хватает места, чтобы безопасно обрезать эту песню.';

  @override
  String trimSongRestoreFailed(String path) {
    return 'Запись не удалась, и старый файл вернуть не получилось. Старая песня лежит в $path.';
  }

  @override
  String get trimSongRestoreKept =>
      'Запись не удалась, и старый файл вернуть не получилось. Приложение сохранило старую песню и предложит вернуть её при следующем запуске.';

  @override
  String get trimSongBrokenEarlier =>
      'Приложение закрылось во время сохранения этой песни, и она ещё не возвращена.';

  @override
  String songRescueTitle(String title) {
    return 'Приложение закрылось при сохранении «$title»';
  }

  @override
  String get songRescueBody =>
      'Файл песни обрезан. У приложения остаётся вся песня, какой она была раньше.';

  @override
  String get songRescuePutBack => 'Вернуть песню';

  @override
  String get songRescuePuttingBack => 'Возвращаем…';

  @override
  String get songRescueNotNow => 'Не сейчас';

  @override
  String songRescueDone(String title) {
    return '«$title» снова как раньше';
  }

  @override
  String songRescueDoneOtherFile(String title, String path) {
    return '«$title» снова как раньше. Файл, который был на её месте, лежит в $path.';
  }

  @override
  String songRescueFailedTitle(String title) {
    return 'Не удалось вернуть «$title»';
  }

  @override
  String songRescueSavedTitle(String title) {
    return 'Песня «$title» сохранена в другой папке';
  }

  @override
  String songRescueCopyAt(String path) {
    return 'Вернуть её на прежнее место не получилось. Вся песня лежит в $path.';
  }

  @override
  String get songRescueCopyKept =>
      'Приложение сохраняет старую песню и спросит снова при следующем запуске.';

  @override
  String songRescueOtherFileAt(String path) {
    return 'Файл, который был на её месте, лежит в $path.';
  }

  @override
  String get songRescueOk => 'ОК';

  @override
  String get trimSongOk => 'ОК';

  @override
  String get whatsNewTitle => 'Что нового';

  @override
  String whatsNewRowSubtitle(String version) {
    return 'Версия $version';
  }

  @override
  String get whatsNewPromiseTitle => 'Наше обещание: ни одно обновление не убирает функции';

  @override
  String get whatsNewPromiseBody =>
      'Большие изменения дизайна всегда по вашему выбору, а нынешний вид остаётся, пока вы не переключите.';

  @override
  String whatsNewVersion(String version) {
    return 'Версия $version';
  }

  @override
  String get whatsNewFooter => 'Здесь перечислена каждая версия и что в ней изменилось.';

  @override
  String get settingsGroupCar => 'Машина и Bluetooth';

  @override
  String get settingsBluetoothAutoPlay => 'Начинать играть при подключении Bluetooth';

  @override
  String get batteryStillStopsTitle => 'Всё ещё останавливается? Смотрите шаги';

  @override
  String get batteryStillStopsSubtitle =>
      'У Xiaomi и некоторых других телефонов своя экономия батареи';

  @override
  String get deleteFromPhone => 'Удалить с телефона';

  @override
  String deleteConfirmTitleOne(String title) {
    return 'Удалить «$title»?';
  }

  @override
  String deleteConfirmTitleMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалить $count песни?',
      many: 'Удалить $count песен?',
      few: 'Удалить $count песни?',
      one: 'Удалить $count песню?',
    );
    return '$_temp0';
  }

  @override
  String deleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Они попадут в корзину телефона. Это можно отменить.',
      many: 'Они попадут в корзину телефона. Это можно отменить.',
      few: 'Они попадут в корзину телефона. Это можно отменить.',
      one: 'Песни ($count) попадут в корзину телефона. Это можно отменить.',
    );
    return '$_temp0';
  }

  @override
  String get deleteConfirmCancel => 'Отмена';

  @override
  String get deleteUndoDeleted => 'Удалено';

  @override
  String deleteUndoQuotedTitle(String title) {
    return '«$title»';
  }

  @override
  String deleteUndoSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0';
  }

  @override
  String get deleteUndoInTrash => 'В корзине 30 дней';

  @override
  String deleteUndoStrip(String title) {
    return 'Удалено: «$title»';
  }

  @override
  String deleteUndoButtonLabel(String what) {
    return 'Отменить: вернуть $what';
  }

  @override
  String deleteAnnounceOne(String title) {
    return 'Песня «$title» перемещена в корзину телефона. Доступна кнопка «Отменить».';
  }

  @override
  String deleteAnnounceMany(int count) {
    return 'Песен в корзину телефона перемещено: $count. Доступна кнопка «Отменить».';
  }

  @override
  String deleteUndoClosedAnnounce(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Отмена закрыта. Песни остаются в корзине телефона.',
      many: 'Отмена закрыта. Песни остаются в корзине телефона.',
      few: 'Отмена закрыта. Песни остаются в корзине телефона.',
      one: 'Отмена закрыта. Песни ($count) остаются в корзине телефона.',
    );
    return '$_temp0';
  }

  @override
  String deleteRestoredOne(String title) {
    return 'Восстановлено: «$title»';
  }

  @override
  String deleteRestoredMany(int count) {
    return 'Восстановлено песен: $count';
  }

  @override
  String get deleteNeedsAndroid11 => 'Для удаления песен нужен Android 11 или новее.';

  @override
  String selectionCount(int count) {
    return 'Выбрано: $count';
  }

  @override
  String get selectionNone => 'Выберите песни';

  @override
  String get selectionClose => 'Закрыть выбор';

  @override
  String get selectionSelectAll => 'Выбрать все';

  @override
  String selectionSelectAllLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выбрать все $count песни в этом списке',
      many: 'Выбрать все $count песен в этом списке',
      few: 'Выбрать все $count песни в этом списке',
      one: 'Выбрать все песни в этом списке: $count',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeselectAll => 'Снять выбор';

  @override
  String get selectionDeselectAllLabel => 'Снять выбор со всех песен';

  @override
  String get selectionTopBarLabel => 'Выбранные песни';

  @override
  String get selectionActionsLabel => 'Действия с выбранными песнями';

  @override
  String get selectionAddToPlaylist => 'Добавить в плейлист';

  @override
  String get selectionDelete => 'Удалить';

  @override
  String get selectionRemove => 'Убрать';

  @override
  String get selectionMore => 'Ещё';

  @override
  String addManyTitle(int count) {
    return 'Добавить песни ($count) в…';
  }

  @override
  String addManyNamesTwo(String first, String second) {
    return '$first, $second';
  }

  @override
  String addManyNamesMore(String first, String second, int more) {
    return '$first, $second и ещё $more';
  }

  @override
  String addManyNewHint(int count) {
    return 'Придумайте название — эти песни ($count) добавятся первыми';
  }

  @override
  String addManyAllIn(int count) {
    return 'Все $count уже есть';
  }

  @override
  String addManySomeIn(int inCount, int count) {
    return 'Уже есть $inCount из $count';
  }

  @override
  String addManyAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'В $name добавлено: $_temp0';
  }

  @override
  String addManyAddedSomeIn(int count, String name, int already) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'В $name добавлено: $_temp0 · уже было: $already';
  }

  @override
  String addManyNameSubtitle(int count) {
    return 'Первыми добавятся выбранные песни ($count).';
  }

  @override
  String get addToPlaylistPick => 'Выберите плейлист';

  @override
  String addToPlaylistAddTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count плейлиста',
      many: '$count плейлистов',
      few: '$count плейлиста',
      one: '$count плейлист',
    );
    return 'Добавить в $_temp0';
  }

  @override
  String addToPlaylistRemoveFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count плейлистов',
      many: '$count плейлистов',
      few: '$count плейлистов',
      one: '$count плейлиста',
    );
    return 'Убрать из $_temp0';
  }

  @override
  String get addToPlaylistSaveChanges => 'Сохранить изменения';

  @override
  String addToPlaylistAdded(String where) {
    return 'Добавлено в $where';
  }

  @override
  String addToPlaylistRemoved(String where) {
    return '$where: песня убрана';
  }

  @override
  String addToPlaylistQuoted(String name) {
    return '«$name»';
  }

  @override
  String addToPlaylistTwo(String first, String second) {
    return '$first и $second';
  }

  @override
  String addToPlaylistCount(int count) {
    return 'плейлисты ($count)';
  }

  @override
  String playerSongFailedSkipped(String title) {
    return 'Не удалось воспроизвести песню «$title», поэтому она пропущена.';
  }

  @override
  String playerSongFailed(String title) {
    return 'Не удалось воспроизвести «$title».';
  }

  @override
  String get playerSongFailedNoTitleSkipped => 'Не удалось воспроизвести песню, она пропущена.';

  @override
  String get playerSongFailedNoTitle => 'Не удалось воспроизвести эту песню.';

  @override
  String get openedFileListName => 'Открытый файл';

  @override
  String openedFileFailed(String name) {
    return 'Не удалось открыть «$name».';
  }

  @override
  String get openedFileFailedNoName => 'Не удалось открыть этот файл.';

  @override
  String get nowPlayingStyleUnsure => 'Неясно';

  @override
  String get lyricsWithChords => 'С аккордами';

  @override
  String get chordsTitle => 'Аккорды';

  @override
  String get chordsAnalysingFast => 'Анализируем аккорды песни: «Быстрые»…';

  @override
  String get chordsAnalysingDetailed => 'Анализируем аккорды песни: «Подробные»…';

  @override
  String get chordsAnalysingText =>
      'Быстрые аккорды занимают несколько секунд, а для очень длинной песни — несколько минут. Они сохраняются для этой песни, повторять не придётся. Можно продолжать слушать.';

  @override
  String get chordsAnalysingDetailedText =>
      'Подробные аккорды занимают примерно столько же, сколько сама песня. Они сохраняются для этой песни, повторять не придётся. Можно продолжать слушать.';

  @override
  String chordsPercent(int percent) {
    return '$percent%';
  }

  @override
  String chordsPercentAndTime(int percent, String timeLeft) {
    return '$percent% · $timeLeft';
  }

  @override
  String get chordsStop => 'Стоп';

  @override
  String get chordsUseFast => 'Взять «Быстрые» для этой песни';

  @override
  String get chordsNotAnalysed => 'Эта песня ещё не проанализирована';

  @override
  String get chordsAnalyse => 'Проанализировать песню';

  @override
  String get chordsNone => 'Аккорды не обнаружены';

  @override
  String get chordsNoneText => 'Так бывает с речью, ударными или шумом.';

  @override
  String get chordsFailed => 'Не удалось проанализировать песню';

  @override
  String get chordsAiNote => 'Определено ИИ. Некоторые аккорды могут быть неверными.';

  @override
  String get chordsAiNoteShort => 'Определено ИИ, возможны ошибки.';

  @override
  String get chordsGetDetailed => 'Получить подробные';

  @override
  String get chordsDetailedFailed => 'Подробные аккорды не получились.';

  @override
  String get chordsDetailedWaiting => 'Подробные аккорды ждут другую песню…';

  @override
  String chordsDetailedWorking(String progress) {
    return 'Подробные аккорды… $progress';
  }

  @override
  String chordsFastWorking(String progress) {
    return 'Быстрые аккорды… $progress';
  }

  @override
  String get chordsDetailedReady => 'Подробные аккорды готовы';

  @override
  String get chordsShowDetailed => 'Показать';

  @override
  String get chordsModelFast => 'Быстрые';

  @override
  String get chordsModelFastText =>
      'Использует небольшую модель ChordMini BTC. Базовые аккорды (M, m, 7, sus, aug, dim).';

  @override
  String get chordsModelDetailed => 'Подробные';

  @override
  String get chordsModelDetailedText =>
      'Использует большую модель Tsumugi Chords. Знает больше типов аккордов, например C/E, add и alt. Несколько минут на песню.';

  @override
  String chordsModelChip(String model) {
    return 'Аккорды «$model». Изменить для этой песни';
  }

  @override
  String get chordsOfThisSong => 'Аккорды этой песни';

  @override
  String get chordProgression => 'Последовательность аккордов';

  @override
  String chordProgressionName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'axis': 'Прогрессия Axis',
      'fifties': 'Прогрессия 50-х',
      'komuro': 'Прогрессия Комуро',
      'turnaround': 'Тёрнэраунд',
      'circleOfFifths': 'Квинтовый круг',
      'twoFiveOne': 'Два-пять-один',
      'threeChords': 'Три аккорда',
      'royalRoad': 'Royal road',
      'justTheTwoOfUs': 'Прогрессия Just the Two of Us',
      'andalusian': 'Андалузская каденция',
      'canon': 'Канон Пахельбеля',
      'mixolydian': 'Миксолидийский вамп',
      'twelveBarBlues': '12-тактовый блюз',
      'hopscotch': 'Прогрессия Hopscotch',
      'marioCadence': 'Каденция Марио',
      'junjo': 'Прогрессия Junjo',
      'ragtime': 'Рэгтайм-прогрессия',
      'backdoor': 'Бэкдор-прогрессия',
      'dameronTurnaround': 'Тёрнэраунд Тэдда Дамерона',
      'coltraneChanges': 'Колтрейновские замены',
      'minorTwoFiveOne': 'Минорный два-пять-один',
      'aeolianShuttle': 'Эолийское чередование',
      'lament': 'Ламенто',
      'extendedPlagal': 'Расширенная плагальная прогрессия',
      'minorBlues': 'Минорный блюз',
      'eightBarBlues': '8-тактовый блюз',
      'sixteenBarBlues': '16-тактовый блюз',
      'cityPopDescent': 'Сити-поп: ход вниз',
      'stepwiseDescent': 'Поступенный ход вниз',
      'plagalSigh': 'Плагальный вздох',
      'creep': 'Прогрессия Creep',
      'lydianCadence': 'Лидийская каденция',
      'chromaticDescent': 'Хроматический ход вниз',
      'risingSun': 'Прогрессия Rising Sun',
      'folia': 'Фолия',
      'romanesca': 'Романеска',
      'passamezzoAntico': 'Пассамеццо антико',
      'neapolitanCadence': 'Неаполитанская каденция',
      'tritoneTwoFiveOne': 'Тритоновая замена',
      'tritoneTurnaround': 'Тритоновый тёрнэраунд',
      'aTrain': 'Прогрессия A Train',
      'minorTurnaround': 'Минорный тёрнэраунд',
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
    return 'Последовательность аккордов: $numbers';
  }

  @override
  String get chordProgressionTwo => 'В этой песне повторяются два цикла.';

  @override
  String chordProgressionDetectedWith(String model) {
    return 'Обнаружена только в аккордах «$model»';
  }

  @override
  String get chordProgressionPlaying => 'Играет сейчас';

  @override
  String progressionPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count места · нажмите на одно, чтобы сыграть',
      many: '$count мест · нажмите на одно, чтобы сыграть',
      few: '$count места · нажмите на одно, чтобы сыграть',
      one: '$count место · нажмите, чтобы сыграть',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesOfSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count места · нажмите на одно, чтобы сыграть эту песню',
      many: '$count мест · нажмите на одно, чтобы сыграть эту песню',
      few: '$count места · нажмите на одно, чтобы сыграть эту песню',
      one: '$count место · нажмите, чтобы сыграть эту песню',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesSpoken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count места',
      many: '$count мест',
      few: '$count места',
      one: '$count место',
    );
    return 'Где звучит в песне, $_temp0';
  }

  @override
  String progressionPlayingFrom(String time) {
    return 'Играет с $time';
  }

  @override
  String progressionPlayFrom(String time) {
    return 'Играть с $time';
  }

  @override
  String progressionPlaySongFrom(String time) {
    return 'Играть эту песню с $time';
  }

  @override
  String progressionPlayingSong(String title, String time) {
    return 'Играет «$title» с $time';
  }

  @override
  String get chordProgressionNoName => 'Без названия';

  @override
  String get progressionYours => 'Ваша';

  @override
  String get progressionAll => 'Все последовательности аккордов';

  @override
  String chordProgressionText(String key, String note) {
    return 'Каждое число — ступень гаммы $key, так что 1 — это $note.';
  }

  @override
  String chordProgressionInKey(String progression, String key) {
    return '$progression ($key)';
  }

  @override
  String chordProgressionOtherKey(String key) {
    return 'Аккорды лучше подходят к этой тональности, чем к тональности песни ($key).';
  }

  @override
  String get chordProgressionNone => 'В этой песне не обнаружено повторяющихся аккордов.';

  @override
  String get chordProgressionNotAnalysed =>
      'Аккорды этой песни ещё не проанализированы. Последовательность появится после анализа.';

  @override
  String get chordProgressionOpenChords => 'Открыть «Аккорды»';

  @override
  String progressionSongsWithChords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Подойти могут только ваши $count песни с аккордами.',
      many: 'Подойти могут только ваши $count песен с аккордами.',
      few: 'Подойти могут только ваши $count песни с аккордами.',
      one: 'Подойти могут только ваши песни с аккордами ($count).',
    );
    return '$_temp0';
  }

  @override
  String progressionSongsWithChordsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Подойти могут только $count здешние песни с аккордами.',
      many: 'Подойти могут только $count здешних песен с аккордами.',
      few: 'Подойти могут только $count здешние песни с аккордами.',
      one: 'Подойти могут только здешние песни с аккордами ($count).',
    );
    return '$_temp0';
  }

  @override
  String get progressionNoChords =>
      'Аккордов пока нет ни у одной песни. Включите песню и откройте «Аккорды» в «Сейчас играет». Когда аккорды будут готовы, их последовательности появятся здесь.';

  @override
  String get progressionNoChordsHere =>
      'В этом плейлисте пока нет песен с аккордами. Включите песню и откройте «Аккорды» в «Сейчас играет». Когда аккорды будут готовы, их последовательности появятся здесь.';

  @override
  String progressionRuleSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Только ваши $count песни с аккордами',
      many: 'Только ваши $count песен с аккордами',
      few: 'Только ваши $count песни с аккордами',
      one: 'Только ваши песни с аккордами ($count)',
    );
    return 'Например, 1-5-6-4 · Прогрессия Axis. $_temp0';
  }

  @override
  String get progressionNoChordsRule =>
      'Аккордов пока нет ни у одной песни. Включите песню и откройте «Аккорды» в «Сейчас играет». Когда аккорды будут готовы, это правило можно будет использовать.';

  @override
  String progressionRuleHint(String songs) {
    return '$songs Каждое число — ступень гаммы.';
  }

  @override
  String get progressionsAbout => 'О последовательностях аккордов';

  @override
  String get progressionCommonLoop => 'Частый цикл';

  @override
  String get progressionAddOwn => 'Добавить свою последовательность';

  @override
  String progressionEditOwn(String name) {
    return 'Изменить «$name»';
  }

  @override
  String get progressionEditOwnAll => 'Добавить или изменить свои последовательности';

  @override
  String progressionNoneNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'В $count песнях с аккордами нет известных последовательностей.',
      many: 'В $count песнях с аккордами нет известных последовательностей.',
      few: 'В $count песнях с аккордами нет известных последовательностей.',
      one: 'В песнях с аккордами ($count) нет известных последовательностей.',
    );
    return '$_temp0';
  }

  @override
  String get progressionWorkingOut =>
      'Suzu всё ещё определяет последовательности аккордов ваших песен, поэтому скоро подходящих может стать больше.';

  @override
  String progressionFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песен',
      many: '$count песен',
      few: '$count песен',
      one: '$count песни',
    );
    return 'Suzu не удалось определить последовательности аккордов у $_temp0, поэтому здесь могут быть не все песни. Приложение попробует снова при следующем открытии.';
  }

  @override
  String get progressionUnknownRule =>
      'Эта версия Suzu не знает последовательность аккордов из правил. Обновите Suzu или выберите другую.';

  @override
  String get progressionDeletedRule =>
      'Все последовательности аккордов из этого правила удалены, поэтому подходящих песен нет. Выберите другую.';

  @override
  String get progressionDeletedFilter =>
      'Все выбранные вами последовательности аккордов удалены, поэтому подходящих песен нет.';

  @override
  String get progressionDeleted => 'Удалённая последовательность';

  @override
  String progressionMajorStep(String step) {
    return 'мажорная $step';
  }

  @override
  String progressionMinorStep(String step) {
    return 'минорная $step';
  }

  @override
  String get progressionUnknown => 'Неизвестная последовательность';

  @override
  String chordsWorkingOnSong(String progress) {
    return 'Работаем над этой песней… $progress';
  }

  @override
  String get chordsWaitingForSong => 'Ждём другую песню…';

  @override
  String get chordsModelFailed => 'Не получилось. Нажмите, чтобы повторить.';

  @override
  String get chordsForEverySong => 'Для всех песен';

  @override
  String get chordsDetail => 'Подробность аккордов';

  @override
  String get allChordsTitle => 'Анализ аккордов всех песен';

  @override
  String allChordsWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни без аккордов',
      many: '$count песен без аккордов',
      few: '$count песни без аккордов',
      one: '$count песня без аккордов',
    );
    return '$_temp0';
  }

  @override
  String get allChordsNoSongs => 'В медиатеке пока нет песен';

  @override
  String get allChordsRunning => 'Анализируем аккорды всех песен';

  @override
  String allChordsProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done из $total песен',
      many: '$done из $total песен',
      few: '$done из $total песен',
      one: '$done из $total песни',
    );
    return '$_temp0';
  }

  @override
  String allChordsTimeLeft(String time) {
    return 'осталось около $time';
  }

  @override
  String get allChordsTimeLeftUnderAMinute => 'осталось меньше минуты';

  @override
  String get allChordsAfterAnalysis => 'Продолжится после анализа песен';

  @override
  String get allChordsStop => 'Стоп';

  @override
  String allChordsStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Остановлено. Аккорды получили $count песни.',
      many: 'Остановлено. Аккорды получили $count песен.',
      few: 'Остановлено. Аккорды получили $count песни.',
      one: 'Остановлено. Аккорды получила $count песня.',
      zero: 'Остановлено. Аккорды не получила ни одна песня.',
    );
    return '$_temp0';
  }

  @override
  String allChordsReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Аккорды готовы для $count песен',
      many: 'Аккорды готовы для $count песен',
      few: 'Аккорды готовы для $count песен',
      one: 'Аккорды готовы для $count песни',
    );
    return '$_temp0';
  }

  @override
  String get allChordsEverySong => 'У всех песен есть аккорды.';

  @override
  String allChordsEverySongExcept(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Аккорды есть у всех песен, кроме $count длиннее $length.',
      many: 'Аккорды есть у всех песен, кроме $count длиннее $length.',
      few: 'Аккорды есть у всех песен, кроме $count длиннее $length.',
      one: 'Аккорды есть у всех песен, кроме песен длиннее $length: $count.',
    );
    return '$_temp0';
  }

  @override
  String allChordsFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни не удалось проанализировать.',
      many: '$count песен не удалось проанализировать.',
      few: '$count песни не удалось проанализировать.',
      one: '$count песню не удалось проанализировать.',
    );
    return '$_temp0';
  }

  @override
  String allChordsMissing(int count, String model) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'У $count песен ещё нет аккордов «$model».',
      many: 'У $count песен ещё нет аккордов «$model».',
      few: 'У $count песен ещё нет аккордов «$model».',
      one: 'У $count песни ещё нет аккордов «$model».',
    );
    return '$_temp0';
  }

  @override
  String allChordsHaveThem(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'У $count песен они уже есть.',
      many: 'У $count песен они уже есть.',
      few: 'У $count песен они уже есть.',
      one: 'У $count песни они уже есть.',
    );
    return '$_temp0';
  }

  @override
  String allChordsNoneMissing(String model) {
    return 'Не осталось песен для анализа моделью «$model».';
  }

  @override
  String allChordsFastText(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Базовые аккорды, например минор, септаккорд и sus4. Около $seconds секунд на песню.',
      many: 'Базовые аккорды, например минор, септаккорд и sus4. Около $seconds секунд на песню.',
      few: 'Базовые аккорды, например минор, септаккорд и sus4. Около $seconds секунд на песню.',
      one: 'Базовые аккорды, например минор, септаккорд и sus4. Около $seconds секунды на песню.',
    );
    return '$_temp0';
  }

  @override
  String get allChordsDetailedText =>
      'Больше типов аккордов, например C/E и add9. Примерно столько же, сколько сама песня.';

  @override
  String allChordsAllSongs(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Все $count песни: около $time',
      many: 'Все $count песен: около $time',
      few: 'Все $count песни: около $time',
      one: '$count песня: около $time',
    );
    return '$_temp0';
  }

  @override
  String allChordsAllSongsUnderAMinute(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Все $count песни: меньше минуты',
      many: 'Все $count песен: меньше минуты',
      few: 'Все $count песни: меньше минуты',
      one: '$count песня: меньше минуты',
    );
    return '$_temp0';
  }

  @override
  String allChordsMinutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String allChordsHours(int hours) {
    return '$hours ч';
  }

  @override
  String allChordsHoursMinutes(int hours, int minutes) {
    return '$hours ч $minutes мин';
  }

  @override
  String get allChordsBattery => 'Расходует заряд и продолжается в фоне';

  @override
  String get allChordsBatteryText => 'Можно продолжать слушать или закрыть приложение.';

  @override
  String get allChordsBatteryCharging =>
      'Только во время зарядки, как вы выбрали. Можно продолжать слушать или закрыть приложение.';

  @override
  String allChordsLeftOut(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пропущены $count песни длиннее $length',
      many: 'Пропущено $count песен длиннее $length',
      few: 'Пропущены $count песни длиннее $length',
      one: 'Пропущена $count песня длиннее $length',
    );
    return '$_temp0';
  }

  @override
  String allChordsLeftOutText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Чтобы проанализировать одну из них, включите её и откройте «Аккорды».',
      many: 'Чтобы проанализировать одну из них, включите её и откройте «Аккорды».',
      few: 'Чтобы проанализировать одну из них, включите её и откройте «Аккорды».',
      one: 'Чтобы проанализировать такую песню ($count), включите её и откройте «Аккорды».',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours часа',
      many: '$hours часов',
      few: '$hours часа',
      one: '$hours час',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes минуты',
      many: '$minutes минут',
      few: '$minutes минуты',
      one: '$minutes минута',
    );
    return '$_temp0';
  }

  @override
  String allChordsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни не читаются и пропущены',
      many: '$count песен не читаются и пропущены',
      few: '$count песни не читаются и пропущены',
      one: '$count песня не читается и пропущена',
    );
    return '$_temp0';
  }

  @override
  String get allChordsUnreadableText =>
      'Suzu не может определить их длительность, или приложение закрылось во время их анализа.';

  @override
  String get allChordsCancel => 'Отмена';

  @override
  String allChordsStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Анализировать $count песни',
      many: 'Анализировать $count песен',
      few: 'Анализировать $count песни',
      one: 'Анализировать $count песню',
      zero: 'Анализировать',
    );
    return '$_temp0';
  }

  @override
  String get chordsNext => 'Далее';

  @override
  String chordsInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'через $count доли',
      many: 'через $count долей',
      few: 'через $count доли',
      one: 'через $count долю',
    );
    return '$_temp0';
  }

  @override
  String chordsInTime(String time) {
    return 'через $time';
  }

  @override
  String chordsNextInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Следующий через $count доли',
      many: 'Следующий через $count долей',
      few: 'Следующий через $count доли',
      one: 'Следующий через $count долю',
    );
    return '$_temp0';
  }

  @override
  String chordsNextInTime(String time) {
    return 'Следующий через $time';
  }

  @override
  String chordsBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count доли',
      many: '$count долей',
      few: '$count доли',
      one: '$count доля',
    );
    return '$_temp0';
  }

  @override
  String get chordsSideBySide => 'Аккорды в ряд';

  @override
  String get chordsAllBeats => 'Все аккорды по долям';

  @override
  String get chordsLast => 'Последний аккорд';

  @override
  String get chordsNoMore => 'Аккордов больше нет';

  @override
  String get chordsNoChord => 'Без аккорда';

  @override
  String chordsSpokenPart(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'flat': 'бемоль',
      'sharp': 'диез',
      'major': 'мажор',
      'minor': 'минор',
      'dim': 'уменьшённый',
      'aug': 'увеличенный',
      'sus': 'сус',
      'add': 'с добавленной',
      'over': 'с басом',
      'n2': 'два',
      'n4': 'четыре',
      'n5': 'пять',
      'n6': 'шесть',
      'n7': 'семь',
      'n9': 'девять',
      'n11': 'одиннадцать',
      'n13': 'тринадцать',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordsSpokenNowAndNext(String now, String next) {
    return '$now. Далее: $next';
  }

  @override
  String chordsSoundsLike(String chord) {
    return 'звучит как $chord';
  }

  @override
  String chordsBassNote(String note) {
    return 'Басовая нота: $note';
  }

  @override
  String get chordsNow => 'Сейчас';

  @override
  String chordsJumpTo(String chord, String time) {
    return '$chord, на $time. Перейти туда';
  }

  @override
  String get chordsComing => 'Следующие аккорды';

  @override
  String get chordsViewTitle => 'Вид аккордов';

  @override
  String chordsViewChip(String view) {
    return 'Вид аккордов: $view. Изменить';
  }

  @override
  String chordsWithCapo(String instrument, int fret) {
    return '$instrument · каподастр $fret';
  }

  @override
  String get chordsShapes => 'Аппликатуры';

  @override
  String get chordsOverview => 'Обзор';

  @override
  String get chordsGroupsLabel => 'С аппликатурами или только аккорды';

  @override
  String get chordsGuitar => 'Гитара';

  @override
  String get chordsPiano => 'Пианино';

  @override
  String get chordsBass => 'Бас';

  @override
  String get chordsUkulele => 'Укулеле';

  @override
  String get chordsStyle => 'Стиль';

  @override
  String get chordsStyleBig => 'Крупный аккорд';

  @override
  String get chordsStyleCards => 'Карточки';

  @override
  String get chordsStyleTable => 'Таблица';

  @override
  String get chordsBigLetters => 'Крупные буквы';

  @override
  String get chordsCapo => 'Каподастр';

  @override
  String get chordsCapoText => 'Аккорды показаны так, как вы их берёте';

  @override
  String get chordsCapoOff => 'Выкл.';

  @override
  String chordsCapoFret(int fret) {
    return 'Лад $fret';
  }

  @override
  String get chordsCapoDown => 'Каподастр на лад ниже';

  @override
  String get chordsCapoUp => 'Каподастр на лад выше';

  @override
  String get chordsLeftHanded => 'Для левшей';

  @override
  String get chordsLeftHandedText => 'Зеркально отражает аппликатуры';

  @override
  String get chordsInTable => 'В таблице';

  @override
  String get chordsInTableBoth => 'Оба';

  @override
  String get chordsInTableNumbers => 'Ступени';

  @override
  String get chordsNotation => 'Запись аккордов';

  @override
  String get chordsNotationFull => 'Полная';

  @override
  String get chordsNotationJazz => 'Джазовая';

  @override
  String chordsSpokenNumber(String number) {
    return 'ступень $number';
  }

  @override
  String get progressionsPageTitle => 'Последовательности аккордов';

  @override
  String get progressionsPageNoChords =>
      'Аккордов пока нет ни у одной песни. Включите песню и откройте «Аккорды» в «Сейчас играет».';

  @override
  String get progressionsPageStep => 'Каждое число — ступень гаммы.';

  @override
  String progressionsPageDetected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Обнаружены $count известные последовательности.',
      many: 'Обнаружено $count известных последовательностей.',
      few: 'Обнаружены $count известные последовательности.',
      one: 'Обнаружена $count известная последовательность.',
      zero: 'Известные последовательности пока не обнаружены.',
    );
    return '$_temp0';
  }

  @override
  String get progressionsPageYours => 'Ваши';

  @override
  String get progressionsPageAdd => 'Добавить свою последовательность';

  @override
  String progressionsPageEdit(String name) {
    return 'Изменить «$name»';
  }

  @override
  String progressionsPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'pop': 'Поп',
      'japanesePop': 'Японский поп',
      'kPop': 'K-pop',
      'cityPop': 'Сити-поп',
      'jazz': 'Джаз',
      'gospelSoul': 'Госпел и соул',
      'bluesRock': 'Блюз и рок',
      'folkCountry': 'Фолк и кантри',
      'latinFlamenco': 'Латино и фламенко',
      'electronic': 'Электронная',
      'filmGames': 'Кино и игры',
      'classical': 'Классика и барокко',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get progressionsPageLoops => 'Частые циклы';

  @override
  String get progressionsPageLoopsNote => 'Без привычного названия, поэтому показаны только числа.';

  @override
  String progressionsPageSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
      zero: 'Пока ни в одной вашей песне',
    );
    return '$_temp0';
  }

  @override
  String progressionsPageInMinor(String numbers) {
    return 'В миноре $numbers';
  }

  @override
  String get progressionsPageEndsMajor => 'Заканчивается мажорным аккордом.';

  @override
  String get progressionsPageEndsMinor => 'Заканчивается минорным аккордом.';

  @override
  String progressionsPageBars(String bars, int last) {
    return 'Длительность аккордов в тактах: $bars и $last.';
  }

  @override
  String get progressionsPageMajorThree => '3 — мажорный аккорд.';

  @override
  String get progressionsPageMinorThree => '3 — минорный аккорд.';

  @override
  String progressionSongsLine(String detail, String songs) {
    return '$detail · $songs';
  }

  @override
  String get progressionSongsNone => 'Ни в одной вашей песне нет этой последовательности';

  @override
  String get progressionSongsDeleted => 'Вы удалили эту последовательность';

  @override
  String get progressionSongsNotYet => 'Пока нет песен';

  @override
  String get ownProgressionNew => 'Новая последовательность';

  @override
  String get ownProgressionEdit => 'Изменить последовательность';

  @override
  String get ownProgressionName => 'Название';

  @override
  String get ownProgressionNameHint => 'Например, «Дождливый день»';

  @override
  String get ownProgressionLoop => 'Цикл';

  @override
  String get ownProgressionLoopEmpty => 'Здесь появится ваш цикл';

  @override
  String ownProgressionStart(int fewest, int most) {
    return 'Нажимайте на числа, чтобы составить цикл. В цикле от $fewest до $most ступеней.';
  }

  @override
  String ownProgressionMoreSteps(int count, int fewest, int most) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавьте ещё $count ступени.',
      many: 'Добавьте ещё $count ступеней.',
      few: 'Добавьте ещё $count ступени.',
      one: 'Добавьте ещё $count ступень.',
    );
    return '$_temp0 В цикле от $fewest до $most.';
  }

  @override
  String get ownProgressionRepeats => 'Повторяющиеся ступени считаются один раз.';

  @override
  String ownProgressionKnown(String name) {
    return 'Это «$name». Suzu уже знает эту последовательность, поэтому такие песни показаны под этим названием.';
  }

  @override
  String ownProgressionKnownBars(String name) {
    return 'Это аккорды последовательности $name, которую Suzu уже знает. Песни показываются под этим названием, когда каждый аккорд ещё и длится столько же, сколько в $name.';
  }

  @override
  String ownProgressionYoursAlready(String name) {
    return 'У вас уже есть этот цикл: $name.';
  }

  @override
  String get ownProgressionNeedsName => 'Дайте название, чтобы сохранить.';

  @override
  String get ownProgressionCounting => 'Считаем ваши песни с этим циклом…';

  @override
  String ownProgressionSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Этот цикл повторяется в $count ваших песнях.',
      many: 'Этот цикл повторяется в $count ваших песнях.',
      few: 'Этот цикл повторяется в $count ваших песнях.',
      one: 'Этот цикл повторяется в ваших песнях: $count.',
      zero:
          'Пока этот цикл не повторяется ни в одной песне. Suzu ищет его во всех песнях с проанализированными аккордами.',
    );
    return '$_temp0';
  }

  @override
  String get ownProgressionReady =>
      'Suzu ищет этот цикл во всех песнях с проанализированными аккордами.';

  @override
  String ownProgressionStep(int number) {
    return 'Ступень $number';
  }

  @override
  String ownProgressionStepSpoken(int number, String step) {
    return 'Ступень $number, $step';
  }

  @override
  String ownProgressionRemoveStep(int number) {
    return 'Удалить ступень $number';
  }

  @override
  String get ownProgressionRemoveLast => 'Удалить последнюю ступень';

  @override
  String get ownProgressionSignChoice => 'Бемоль или диез';

  @override
  String get ownProgressionFlat => 'Бемоль';

  @override
  String get ownProgressionNatural => 'Ни бемоль, ни диез';

  @override
  String get ownProgressionSharp => 'Диез';

  @override
  String get ownProgressionKindChoice => 'Мажор или минор';

  @override
  String get ownProgressionMajor => 'Мажор';

  @override
  String get ownProgressionMinor => 'Минор';

  @override
  String get ownProgressionEither => 'Любой';

  @override
  String get ownProgressionPickStep =>
      'Нажмите на ступень выше, чтобы сделать её бемольной, диезной, мажорной или минорной.';

  @override
  String ownProgressionFull(int most) {
    return 'Не больше $most ступеней.';
  }

  @override
  String get ownProgressionExplain =>
      'Каждое число — ступень мажорной гаммы, как в списке. Suzu находит цикл и в миноре, и с любого начального аккорда.';

  @override
  String get ownProgressionSave => 'Сохранить';

  @override
  String get ownProgressionSaveChanges => 'Сохранить изменения';

  @override
  String get ownProgressionDelete => 'Удалить последовательность';

  @override
  String ownProgressionSaved(String name) {
    return 'Последовательность «$name» сохранена';
  }

  @override
  String ownProgressionChanged(String name) {
    return 'Изменения в «$name» сохранены';
  }

  @override
  String ownProgressionUndoNameTaken(String name) {
    return 'Не удалось отменить. Имя «$name» теперь у другой последовательности.';
  }

  @override
  String ownProgressionUndoLoopTaken(String name) {
    return 'Не удалось отменить. Прежние числа теперь у «$name».';
  }

  @override
  String ownProgressionDeleted(String name) {
    return 'Последовательность «$name» удалена';
  }

  @override
  String ownProgressionFailed(String name) {
    return 'Не удалось сохранить «$name». Повторите попытку.';
  }

  @override
  String ownProgressionDeleteFailed(String name) {
    return 'Не удалось удалить «$name». Повторите попытку.';
  }

  @override
  String get ownProgressionDiscardTitle => 'Отменить изменения?';

  @override
  String get ownProgressionDiscardBody => 'Последовательность ещё не сохранена.';

  @override
  String get ownProgressionDiscardChangesBody => 'Изменения ещё не сохранены.';

  @override
  String get smartDiscardBody => 'Умный плейлист ещё не сохранён.';

  @override
  String get ownProgressionKeepEditing => 'Продолжить правку';

  @override
  String get ownProgressionDiscard => 'Сбросить';

  @override
  String get mapKindOther => 'Другая музыка';

  @override
  String get mapKindContemporaryClassical => 'Современная классика';

  @override
  String get mapKindModernClassical => 'Модернизм';

  @override
  String get mapKindRomanticClassical => 'Романтизм';

  @override
  String mapKindStyleOfGenre(String style, String genre) {
    return '$style ($genre)';
  }

  @override
  String get genreBrass => 'Духовая музыка и марши';

  @override
  String get genreChildren => 'Детская музыка';

  @override
  String get genreFolk => 'Фолк, этника и кантри';

  @override
  String get genreFunk => 'Фанк и соул';

  @override
  String get genreHipHop => 'Хип-хоп';

  @override
  String get genreStage => 'Кино, игры и сцена';

  @override
  String get genreBlues => 'Блюз';

  @override
  String get genreClassical => 'Классика';

  @override
  String get genreElectronic => 'Электроника';

  @override
  String get genreJazz => 'Джаз';

  @override
  String get genreLatin => 'Латина';

  @override
  String get genreNonMusic => 'Речь и звуки';

  @override
  String get genrePop => 'Поп';

  @override
  String get genreReggae => 'Регги';

  @override
  String get genreRock => 'Рок';

  @override
  String mapKindLineStyle(String genre) {
    return 'Часть жанра «$genre»';
  }

  @override
  String get mapKindLineGenre => 'Все ваши песни этого вида';

  @override
  String get mapKindLineGenreRest => 'Остальные ваши песни этого вида';

  @override
  String get mapKindLineOther => 'Песни и звуки без стиля';

  @override
  String get mapListIntro =>
      'Карта словами: каждый вид музыки с песнями, от самых больших. Песни одного вида звучат похоже.';

  @override
  String get mapListIntroNoKinds => 'Пока ни одной вашей песни нет на карте. Вот почему:';

  @override
  String get mapListWalkLine => 'Выберите районы по порядку; их песни сыграют одна за другой';

  @override
  String mapListKindMeta(String songs, String line) {
    return '$songs · $line';
  }

  @override
  String mapListPlayKind(String kind) {
    return 'Играть: $kind';
  }

  @override
  String mapListShowAll(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Показать все песни: $countString';
  }

  @override
  String mapListShowAllLabel(int count, String kind) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Показать все песни: $countString, $kind';
  }

  @override
  String get mapListShowFewer => 'Показать меньше';

  @override
  String mapListShowFewerLabel(String kind) {
    return 'Показать меньше, $kind';
  }

  @override
  String get mapListNotYet => 'Пока не на карте';

  @override
  String get mapListNotYetLine => 'Появятся, как только будут проанализированы';

  @override
  String get mapListFailed => 'Не удалось проанализировать';

  @override
  String mapListFailedTitle(String name, int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name · $countString';
  }

  @override
  String get mapListFailedLine =>
      'Suzu не удалось разобрать, как звучат эти песни, поэтому их нет на карте. Везде в других местах они играют.';

  @override
  String mapListMixes(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Длинные миксы не на карте ($countString): песни в одном файле звучат слишком по-разному, чтобы их разместить.';
  }

  @override
  String mapKindPlayingFrom(String kind) {
    return 'Музыкальная карта · $kind';
  }

  @override
  String get mapWalkPlayingFrom => 'Ваша прогулка по карте';

  @override
  String shuffleSnackFromMapWalk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0 из вашей прогулки по карте';
  }

  @override
  String get homeMapTitle => 'Карта вашей музыки';

  @override
  String get homeMapLine => 'Ваша музыка как городок. Нажмите на район, чтобы его послушать.';

  @override
  String get homeMapNotYetLine => 'Появится после анализа песен';

  @override
  String get mapTitle => 'Музыкальная карта';

  @override
  String mapSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString песни',
      many: '$countString песен',
      few: '$countString песни',
      one: '$countString песня',
    );
    return '$_temp0';
  }

  @override
  String mapSmallSign(String kind, int count) {
    return '$kind $count';
  }

  @override
  String mapTownLabel(String songs) {
    return 'Карта: $songs.';
  }

  @override
  String mapTownLabelWithList(String songs) {
    return 'Карта: $songs. Список тех же песен — «Показать списком».';
  }

  @override
  String mapVisitLabel(String kind, String songs) {
    return '$kind, $songs. Заглянуть';
  }

  @override
  String mapVisitLabelOnWalk(String kind, String songs, int count, String numbers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'остановки',
      many: 'остановки',
      few: 'остановки',
      one: 'остановка',
    );
    return '$kind, $songs, $_temp0 $numbers вашей прогулки. Заглянуть';
  }

  @override
  String mapTownWalkLabel(String town, String songs, int count) {
    return '$town Прогулка: $songs, остановок: $count.';
  }

  @override
  String get mapTapHint => 'Нажмите на район, чтобы заглянуть';

  @override
  String get mapWalkButton => 'Прогулка по районам';

  @override
  String get mapDrawHint => 'Проведите линию от района к району. В один можно вернуться.';

  @override
  String get mapDrawScrollHint =>
      'Проведите линию от района к району. Прокручивайте двумя пальцами.';

  @override
  String get mapDrawChooseFromList => 'Выбрать из списка';

  @override
  String get mapDrawTooFewStops => 'Пройдите хотя бы два района';

  @override
  String get mapWalkIntro =>
      'Нажимайте на районы в порядке посещения. Позже в район можно вернуться.';

  @override
  String get mapWalkNoStops => 'Остановок пока нет. Нажмите на район ниже.';

  @override
  String mapWalkStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count остановки.',
      many: '$count остановок.',
      few: '$count остановки.',
      one: 'Остановок: $count. Добавьте ещё одну, чтобы начать.',
      zero: 'Добавьте 2 остановки или больше.',
    );
    return '$_temp0';
  }

  @override
  String mapWalkMostStops(int count) {
    return 'Остановок: $count. Больше в прогулке быть не может.';
  }

  @override
  String get mapWalkStopsLabel => 'Остановки по порядку';

  @override
  String mapWalkRemoveStop(int number, String kind) {
    return 'Убрать остановку $number, $kind';
  }

  @override
  String get mapWalkPlacesLabel => 'Районы: нажмите, чтобы добавить остановку';

  @override
  String mapWalkAddStop(String kind, String songs) {
    return 'Добавить $kind, $songs';
  }

  @override
  String mapWalkAddLastStop(String kind) {
    return 'Добавить $kind (это уже последняя остановка)';
  }

  @override
  String get mapWalkCancel => 'Отмена';

  @override
  String get mapWalkStart => 'Начать прогулку';

  @override
  String mapWalkCardTitle(String songs, int count) {
    return '$songs по пути прогулки · остановок: $count';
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
  String get mapWalkClear => 'Убрать прогулку';

  @override
  String get mapWalkSave => 'Сохранить как плейлист';

  @override
  String mapWalkSaveSubtitle(String songs) {
    return 'Песни вашей прогулки ($songs) добавятся в том же порядке.';
  }

  @override
  String mapWalkName(String from, String to) {
    return 'Прогулка от «$from» до «$to»';
  }

  @override
  String mapWalkNameBack(String from) {
    return 'Прогулка от «$from» и обратно';
  }

  @override
  String mapWalkNameNumbered(String name, int number) {
    return '$name $number';
  }

  @override
  String get mapWalkCleared => 'Прогулка убрана';

  @override
  String mapNewsTitle(String names) {
    return 'Новое в вашем городе: $names';
  }

  @override
  String mapNewsTwo(String first, String second) {
    return '$first и $second';
  }

  @override
  String mapNewsThree(String first, String second, String third) {
    return '$first, $second и $third';
  }

  @override
  String mapNewsMore(String first, String second, int count) {
    return '$first, $second и ещё $count';
  }

  @override
  String mapNewsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Песен этих стилей набралось достаточно для своих районов.',
      many: 'Песен этих стилей набралось достаточно для своих районов.',
      few: 'Песен этих стилей набралось достаточно для своих районов.',
      one: 'Песен этого стиля набралось достаточно для своего района.',
    );
    return '$_temp0';
  }

  @override
  String get mapNewsOk => 'ОК';

  @override
  String get mapShowAsList => 'Показать списком';

  @override
  String get mapShowAsMap => 'Показать картой';

  @override
  String mapSoFar(int onMap, int total) {
    final intl.NumberFormat onMapNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String onMapString = onMapNumberFormat.format(onMap);
    final intl.NumberFormat totalNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Пока на карте $onMapString из $totalString песен.';
  }

  @override
  String get mapOthersJoin => 'Остальные добавятся, как только будут проанализированы.';

  @override
  String get mapAiOffTitle => 'Карте нужен анализ песен';

  @override
  String get mapAiOffText =>
      'Suzu расставляет песни по их звучанию. Для этого нужен «Анализ песен и подсказки», а он выключен.';

  @override
  String get mapAiOffButton => 'Включить анализ песен';

  @override
  String get mapNoSongsTitle => 'Пока нет песен для карты';

  @override
  String get mapNoSongsText =>
      'Длинные миксы и песни, которые не удалось проанализировать, не попадают на карту. «Показать списком» объяснит почему.';

  @override
  String get mapEmptyTitle => 'Карта появится после анализа песен';

  @override
  String get mapEmptyText => 'Песни появляются на карте по мере готовности.';

  @override
  String mapEmptyTextWithStatus(String status) {
    return '$status. Песни появляются на карте по мере готовности.';
  }

  @override
  String mapPlaySong(String title, String artist) {
    return 'Играть «$title», $artist';
  }

  @override
  String mapMoreSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'и ещё $countString';
  }

  @override
  String mapMoreSongsLabel(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'И ещё $countString: показать все песни списком';
  }

  @override
  String get mapBackToTown => 'Назад ко всему городу';

  @override
  String get mapBackInTown => 'Снова весь город';

  @override
  String mapInsideLabel(String kind, String songs) {
    return '$kind: $songs, сначала самые частые';
  }

  @override
  String get songFileMenu => 'Сохранить как файл песни…';

  @override
  String get songFileTitle => 'Сохранить как файл песни';

  @override
  String songFileSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get songFileEditedWord => 'Изменено';

  @override
  String get songFileName => 'Имя файла';

  @override
  String get songFileNameEmpty => 'Введите имя файла.';

  @override
  String songFileNameSign(String sign) {
    return '«$sign»';
  }

  @override
  String songFileNameSignAnd(String signs, String sign) {
    return '$signs и $sign';
  }

  @override
  String songFileNameSigns(String signs) {
    return 'Уберите $signs. В именах файлов не может быть / \\ : * ? \" < > |';
  }

  @override
  String songFileNameTooLong(int count) {
    return 'Имя файла — не больше $count символов.';
  }

  @override
  String songFileNameTaken(String file, String folder) {
    return 'Файл «$file» уже есть в папке «$folder».';
  }

  @override
  String songFileUseName(String name) {
    return 'Использовать «$name»';
  }

  @override
  String get songFileInsideNote => 'Так, как вы слышите сейчас. Сама песня не меняется.';

  @override
  String songFileInsideChanged(String sound) {
    return '$sound, изменён';
  }

  @override
  String songFileInsideEffects(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count эффекта',
      many: '$count эффектов',
      few: '$count эффекта',
      one: '$count эффект',
    );
    return '$_temp0';
  }

  @override
  String songFileInsideSpeed(String speed) {
    return 'скорость $speed';
  }

  @override
  String songFileInsidePitch(String pitch) {
    return 'высота тона $pitch';
  }

  @override
  String get songFileEqualizer => 'Добавить и эквалайзер';

  @override
  String get songFileEqualizerNote =>
      'Вшивает настройки эквалайзера в звук нового файла. Оригинальная песня не меняется.';

  @override
  String get songFileEqualizerOff => 'Эквалайзер выключен, так что добавлять нечего.';

  @override
  String songFileFolderLabel(String folder) {
    return 'Папка: $folder. Выбрать другую папку';
  }

  @override
  String get songFileFolderInLibrary => 'Появится в медиатеке рядом с другими песнями';

  @override
  String get songFileFolderOutside =>
      'Suzu не ищет в этой папке, поэтому файл не появится в медиатеке';

  @override
  String songFileSize(String size) {
    return 'Около $size';
  }

  @override
  String songFileSizeNote(String kind, String free) {
    return '$kind · свободно $free';
  }

  @override
  String songFileKind(String type, int kbps) {
    return '$type, $kbps кбит/с';
  }

  @override
  String songFileKindLossless(String type) {
    return '$type, без потерь';
  }

  @override
  String get songFileCancel => 'Отмена';

  @override
  String get songFileSave => 'Сохранить';

  @override
  String get songFileSavingTitle => 'Сохраняем файл песни';

  @override
  String songFileSavingName(String file) {
    return '«$file»';
  }

  @override
  String songFilePercent(int percent) {
    return '$percent%';
  }

  @override
  String get songFileSavingNote =>
      'Можно закрыть это окно или выйти из Suzu. Сохранение продолжится, а уведомления покажут ход.';

  @override
  String get songFileSavingNoteQuiet =>
      'Можно закрыть это окно или выйти из Suzu. Сохранение продолжится.';

  @override
  String get songFileGoesOn => 'Сохранение продолжается. Ход виден в уведомлениях.';

  @override
  String get songFileGoesOnQuiet => 'Сохранение продолжается.';

  @override
  String songFileStopped(String file) {
    return 'Сохранение «$file» остановлено. Ничего не осталось.';
  }

  @override
  String get songFileSavedTitle => 'Сохранено';

  @override
  String songFileSavedName(String file) {
    return 'Файл «$file» сохранён';
  }

  @override
  String songFileSavedInLibrary(String folder, String size) {
    return 'В $folder · $size. Он уже в медиатеке вместе с другими песнями.';
  }

  @override
  String songFileSavedOutside(String folder, String size) {
    return 'В $folder · $size. Suzu не ищет в этой папке, поэтому его нет в медиатеке. Откройте его в приложении «Файлы».';
  }

  @override
  String get songFileSavedEffectsNote =>
      'Эффекты ещё включены. «Играть» выключит их, чтобы вы услышали файл таким, каким он сохранён.';

  @override
  String get songFileSavedEffectsEqualizerNote =>
      'Эффекты и эквалайзер ещё включены. «Играть» выключит их, чтобы вы услышали файл таким, каким он сохранён.';

  @override
  String get songFileSavedEqualizerNote =>
      'Эквалайзер ещё включён. «Играть» выключит его, чтобы вы услышали файл таким, каким он сохранён.';

  @override
  String get songFileDone => 'Готово';

  @override
  String songFileSavedMessage(String file) {
    return 'Файл «$file» сохранён';
  }

  @override
  String songFileSavedOutsideMessage(String file, String folder) {
    return 'Файл «$file» сохранён в папку «$folder»';
  }

  @override
  String get songFileEffectsOff =>
      'Эффекты выключены, чтобы вы услышали файл таким, каким он сохранён';

  @override
  String get songFilePlayEffectsEqualizerOff =>
      'Эффекты и эквалайзер выключены, чтобы вы услышали файл таким, каким он сохранён';

  @override
  String get songFilePlayEqualizerOff =>
      'Эквалайзер выключен, чтобы вы услышали файл таким, каким он сохранён';

  @override
  String get songFilePlaySpeedPitchNormal =>
      'Обычные скорость и высота тона, чтобы вы услышали файл таким, каким он сохранён';

  @override
  String get songFilePlaySpeedPitchEqualizerOff =>
      'Эквалайзер выключен, скорость и высота тона обычные, чтобы вы услышали файл таким, каким он сохранён';

  @override
  String get songFileNoRoomTitle => 'Не хватает места';

  @override
  String songFileNoRoom(String size, String free) {
    return 'Файлу нужно около $size, а на телефоне свободно $free. Освободите место и повторите.';
  }

  @override
  String get songFileFailedTitle => 'Не удалось сохранить файл';

  @override
  String songFileFailed(String file, String title) {
    return 'Что-то пошло не так при сохранении «$file». Ничего не осталось, а песня «$title» не изменилась.';
  }

  @override
  String songFileFailedMessage(String file) {
    return 'Не удалось сохранить «$file»';
  }

  @override
  String get songFileTryAgain => 'Повторить';

  @override
  String songFileMegabytes(String amount) {
    return '$amount МБ';
  }

  @override
  String get songFileChooseFolder => 'Выбрать папку';

  @override
  String get songFileChooseFolderNote =>
      'На этом телефоне сначала выберите папку, потом сохраняйте.';

  @override
  String get songFileOtherSave =>
      'Сохраняется другая песня. Эту можно будет сохранить, когда та будет готова.';

  @override
  String songFileKindNotSupported(String type) {
    return 'Песни $type нельзя сохранить как новый файл.';
  }

  @override
  String get songFileSongNotSupported => 'Эту песню нельзя сохранить как новый файл.';

  @override
  String get songFileNameHidden => 'Имя файла не может начинаться с точки.';

  @override
  String get songFileNameTooManyBytes => 'Имя слишком длинное для файла. Сократите его.';

  @override
  String get songFileNoRoomLeft =>
      'Для файла не хватает свободного места. Освободите место и повторите.';

  @override
  String songFileFolderGone(String folder) {
    return 'Suzu больше не может использовать эту папку, поэтому ничего не сохранено. Нажмите «Повторить», затем сохраните в папку «$folder» или выберите другую папку.';
  }

  @override
  String songFileSongUnreadable(String title) {
    return '«$title» не читается. Проверьте, что файл всё ещё на телефоне.';
  }

  @override
  String songFileInterrupted(String file) {
    return 'Приложение закрылось до того, как сохранился файл «$file». Сохраните снова.';
  }

  @override
  String get songFileTooLarge =>
      'Новый файл слишком велик для этого хранилища. Выберите папку в другом хранилище.';

  @override
  String get songFileTooLongForM4a => 'Песня слишком длинная, чтобы сохранить её в M4A.';

  @override
  String songFileSavedFolderUnknown(String size) {
    return 'Размер: $size. Файл в выбранной вами папке.';
  }

  @override
  String get songFileRowNote => 'Новый файл с этим звуком. Песня остаётся как есть.';

  @override
  String get songFileRowNothingSet => 'Сначала задайте эффект, скорость или высоту тона.';

  @override
  String get songFileRowEffectsOff => 'Эффекты выключены. Сначала включите их.';

  @override
  String songFileJobTitle(String file) {
    return 'Сохранение «$file»';
  }

  @override
  String songFileJobPercent(int percent) {
    return '$percent% · продолжится, если закрыть окно';
  }

  @override
  String get songFileJobNote => 'Продолжится, если закрыть это окно';

  @override
  String get backupHoldsNotes => 'Заметки к песням';

  @override
  String backupNotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заметки',
      many: '$count заметок',
      few: '$count заметки',
      one: '$count заметка',
      zero: 'Нет',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreWarningStrongWithNotes =>
      'Это заменит ваши нынешние плейлисты, избранное, оценки, заметки, исправления тегов, настройки, свои звуки в EQ & FX и свои последовательности аккордов.';

  @override
  String get backupResultsConfirmTitle => 'Добавить результаты с компьютера?';

  @override
  String get backupResultsPromiseTitle => 'Больше ничего не изменится';

  @override
  String get backupResultsPromiseBody =>
      'Suzu добавит их к песням, у которых их ещё нет. Плейлисты, избранное, оценки, заметки, исправления тегов, настройки и музыкальные файлы останутся как есть.';

  @override
  String get backupResultsAddAction => 'Добавить';

  @override
  String get backupResultsAdding => 'Добавление…';

  @override
  String backupResultsAddedBothSnack(int analysisCount, int chordsCount) {
    String _temp0 = intl.Intl.pluralLogic(
      analysisCount,
      locale: localeName,
      other: '$analysisCount песен',
      many: '$analysisCount песен',
      few: '$analysisCount песен',
      one: '$analysisCount песни',
    );
    String _temp1 = intl.Intl.pluralLogic(
      chordsCount,
      locale: localeName,
      other: '$chordsCount песен',
      many: '$chordsCount песен',
      few: '$chordsCount песен',
      one: '$chordsCount песни',
    );
    return 'Анализ добавлен для $_temp0, аккорды — для $_temp1';
  }

  @override
  String backupResultsAddedAnalysisSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песен',
      many: '$count песен',
      few: '$count песен',
      one: '$count песни',
    );
    return 'Анализ добавлен для $_temp0';
  }

  @override
  String backupResultsAddedChordsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песен',
      many: '$count песен',
      few: '$count песен',
      one: '$count песни',
    );
    return 'Аккорды добавлены для $_temp0';
  }

  @override
  String get backupResultsNothingToAddSnack =>
      'Добавлять нечего. Ни одной песне на этом телефоне эти результаты не нужны.';

  @override
  String get memoriesTitle => 'Воспоминания';

  @override
  String get memoriesMonths => 'Месяцы, сначала новые. Проведите, чтобы увидеть более ранние';

  @override
  String get memoriesWeeks => 'Недели, сначала новые. Проведите, чтобы увидеть более ранние';

  @override
  String get memoriesThisWeek => 'Эта неделя';

  @override
  String get memoriesLastWeek => 'Прошлая неделя';

  @override
  String memoriesDates(String first, String last) {
    return '$first – $last';
  }

  @override
  String memoriesHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours часа',
      many: '$hours часов',
      few: '$hours часа',
      one: '$hours час',
    );
    return '$_temp0';
  }

  @override
  String memoriesMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes минуты',
      many: '$minutes минут',
      few: '$minutes минуты',
      one: '$minutes минута',
    );
    return '$_temp0';
  }

  @override
  String memoriesSoFar(String time) {
    return 'Пока · $time';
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
      other: 'Чаще всего · $count раза',
      many: 'Чаще всего · $count раз',
      few: 'Чаще всего · $count раза',
      two: 'Чаще всего · дважды',
      one: 'Чаще всего · $count раз',
    );
    return '$_temp0';
  }

  @override
  String memoriesPlayedOnDay(int count, String day, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$day: вы включали $title $count раза.',
      many: '$day: вы включали $title $count раз.',
      few: '$day: вы включали $title $count раза.',
      two: '$day: вы включали $title дважды.',
      one: '$day: вы включали $title $count раз.',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstHeard(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни услышаны впервые',
      many: '$count песен услышано впервые',
      few: '$count песни услышаны впервые',
      one: '$count песня услышана впервые',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ваша первая неделя с Suzu: $count песни услышаны впервые',
      many: 'Ваша первая неделя с Suzu: $count песен услышано впервые',
      few: 'Ваша первая неделя с Suzu: $count песни услышаны впервые',
      one: 'Ваша первая неделя с Suzu: $count песня услышана впервые',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ваш первый месяц с Suzu: $count песни услышаны впервые',
      many: 'Ваш первый месяц с Suzu: $count песен услышано впервые',
      few: 'Ваш первый месяц с Suzu: $count песни услышаны впервые',
      one: 'Ваш первый месяц с Suzu: $count песня услышана впервые',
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
  String get memoriesSongsGone => 'Песен, которые вы тогда слушали, больше нет на этом телефоне.';

  @override
  String get memoriesYearAgo => 'Год назад в этот день';

  @override
  String memoriesYearAgoPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'В тот день вы включали её $count раза.',
      many: 'В тот день вы включали её $count раз.',
      few: 'В тот день вы включали её $count раза.',
      two: 'В тот день вы включали её дважды.',
      one: 'В тот день вы включали её $count раз.',
    );
    return '$_temp0';
  }

  @override
  String get memoriesEmptyTitle => 'Здесь начинаются ваши воспоминания';

  @override
  String get memoriesEmptyText =>
      'Пока вы слушаете, Suzu сохраняет для вас каждый месяц: песню, которую вы включали чаще всего, ту, что слушали снова и снова, и песни, услышанные впервые.';

  @override
  String get memoriesWeeksNote => 'Когда месяц заканчивается, у него появляется своя страница.';

  @override
  String get songNoteAdd => 'Добавить заметку';

  @override
  String get songNoteChange => 'Изменить заметку';

  @override
  String get songNoteField => 'Ваша заметка';

  @override
  String get songNoteHint => 'Где вы были, с кем вы были…';

  @override
  String get songNoteHelp =>
      'Видите только вы. Она ненавязчиво появится, когда эта песня заиграет снова.';

  @override
  String songNoteHelpWritten(String date) {
    return 'Если изменить текст, дата заметки ($date) не изменится.';
  }

  @override
  String songNoteCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get songNoteEmpty => 'Сначала напишите пару слов.';

  @override
  String get songNoteCancel => 'Отмена';

  @override
  String get songNoteSave => 'Сохранить';

  @override
  String get songNoteDelete => 'Удалить';

  @override
  String get songNoteSaved => 'Заметка сохранена';

  @override
  String get songNoteChanged => 'Заметка изменена';

  @override
  String get songNoteDeleted => 'Заметка удалена';

  @override
  String get songNoteAddHint => 'Пара слов об этой песне. Видите только вы.';

  @override
  String songNoteWithDate(String date) {
    return 'Ваша заметка · $date';
  }

  @override
  String songNoteQuoted(String words) {
    return '«$words»';
  }

  @override
  String get songNoteCardChange => 'Изменить';

  @override
  String get songNoteDeleteLabel => 'Удалить заметку';

  @override
  String get yourNotesTitle => 'Ваши заметки';

  @override
  String yourNotesPlay(String title, String words) {
    return 'Включить $title. Ваша заметка: $words';
  }

  @override
  String yourNotesChange(String title) {
    return 'Изменить заметку к песне $title';
  }

  @override
  String get yourNotesAdd => 'Добавить заметку к играющей песне';

  @override
  String get yourNotesHint => 'Пара слов о том, где вы были или с кем. Видите только вы.';

  @override
  String songNotePlaying(String words, String date) {
    return 'Ваша заметка: $words. Написано $date. Изменить';
  }

  @override
  String get deskTitle => 'Suzu на вашем столе';

  @override
  String get deskClose => 'Закрыть «Suzu на вашем столе»';

  @override
  String get deskNight => 'Ночь: темно и приглушённо';

  @override
  String get deskChooseScene => 'Выбрать сцену';

  @override
  String deskSceneOf(int n, int count) {
    return 'Сцена $n из $count';
  }

  @override
  String get deskSwipeHint => 'Проведите в сторону, чтобы сменить сцену';

  @override
  String get deskScenes => 'Сцены';

  @override
  String get deskDimAtNight => 'Приглушать ночью';

  @override
  String deskDimAtNightHint(String from, String to) {
    return 'С $from до $to сцена становится тёмной и приглушённой.';
  }

  @override
  String get deskStaysOnNote =>
      'Пока это открыто, экран не гаснет, поэтому лучше подключить зарядку.';

  @override
  String get deskSceneRecord => 'Проигрыватель';

  @override
  String get deskSceneCassette => 'Кассетная дека';

  @override
  String get deskSceneRadio => 'Старое радио';

  @override
  String get deskSceneComputer => 'Компьютер 90-х';

  @override
  String get deskSceneNeon => 'Неоновая ночь';

  @override
  String get deskSceneCalm => 'Спокойствие';

  @override
  String get deskPlaying => 'Играет';

  @override
  String get deskPaused => 'Пауза';

  @override
  String get deskRadioOffOn => 'ВЫКЛ · ВКЛ';

  @override
  String get deskRadioTune => 'НАСТРОЙКА';

  @override
  String get deskStartStop => 'Пуск · Стоп';

  @override
  String backupSizeGb(String gigabytes) {
    return '$gigabytes ГБ';
  }

  @override
  String get fullBackupSwitch => 'Включить ваши песни';

  @override
  String fullBackupSwitchSubtitle(String size) {
    return '«Сделать копию сейчас» сохранит и все песни из медиатеки, в их папках. Около $size. В автоматические копии песни никогда не входят.';
  }

  @override
  String get fullBackupMusicCopied =>
      'Ваши песни и файлы с их текстами (.lrc) копируются в резервную копию. Файлы на телефоне остаются как есть. При восстановлении файлы с текстами возвращаются только в папки Music и Download.';

  @override
  String get fullBackupRunningTitle => 'Копируем ваши песни';

  @override
  String fullBackupRunningBody(int done, int total, int percent) {
    return 'Песни: $done из $total · $percent%. Приложение можно закрыть.';
  }

  @override
  String fullBackupSavedSnack(int count, String folder, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return 'Копия сохранена в $folder/$fileName, в ней $_temp0';
  }

  @override
  String fullBackupLeftOutTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песен',
      one: '$count песни',
    );
    return 'Копия сохранена, но в ней нет $_temp0';
  }

  @override
  String fullBackupLeftOutBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu не удалось прочитать эти песни. Не удаляйте их с телефона.',
      many: 'Suzu не удалось прочитать эти песни. Не удаляйте их с телефона.',
      few: 'Suzu не удалось прочитать эти песни. Не удаляйте их с телефона.',
      one: 'Suzu не удалось прочитать $count песню. Не удаляйте её с телефона.',
    );
    return '$_temp0';
  }

  @override
  String get fullBackupNoRoomTitle => 'Не хватает места';

  @override
  String fullBackupNoRoomBody(String needed, String folder, String free) {
    return 'Копии нужно $needed. В папке «$folder» свободно $free. Ничего не сохранено.';
  }

  @override
  String fullBackupNoRoomUnknownBody(String needed, String folder) {
    return 'Копии нужно $needed. В папке «$folder» свободно меньше. Ничего не сохранено.';
  }

  @override
  String get fullBackupCardLimitTitle => 'На эту SD-карту не поместится такой большой файл';

  @override
  String fullBackupCardLimitBody(String needed) {
    return 'Её формат допускает файлы до 4 ГБ, а этой копии нужно $needed. Выберите папку на телефоне.';
  }

  @override
  String get fullBackupFailedTitle => 'Не удалось сделать копию с песнями';

  @override
  String get fullBackupFailedBody => 'Прежние копии и ваши песни в порядке.';

  @override
  String fullBackupFolderGoneBody(String folder) {
    return 'Suzu не может сохранить в папку «$folder». Возможно, папку удалили или вынули SD-карту. Ваши песни в порядке.';
  }

  @override
  String get fullBackupNoSongReadableBody =>
      'Suzu не удалось прочитать ни одной вашей песни, поэтому ничего не сохранено. Если они на SD-карте, проверьте, что она в телефоне.';

  @override
  String get fullBackupCutOffTitle => 'Копирование с песнями прервалось';

  @override
  String get fullBackupCutOffBody => 'Сделайте копию заново.';

  @override
  String get fullBackupCutOffSnack => 'Копирование с песнями прервалось. Сделайте копию заново.';

  @override
  String get fullBackupStoppedSnack => 'Копирование остановлено. Ничего не сохранено.';

  @override
  String get fullBackupNoSongsSnack => 'Копировать пока нечего: в медиатеке нет песен.';

  @override
  String get fullBackupShow => 'Показать';

  @override
  String fullBackupRowTitle(String when) {
    return '$when · С песнями';
  }

  @override
  String songRestoreConfirmSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни',
      many: '$count песен',
      few: '$count песни',
      one: '$count песня',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmAdded(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count добавятся на телефон ($size).',
      many: '$count добавятся на телефон ($size).',
      few: '$count добавятся на телефон ($size).',
      one: '$count добавится на телефон ($size).',
      zero: 'На телефон не добавится ни одной песни.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count уже есть на телефоне.',
      many: '$count уже есть на телефоне.',
      few: '$count уже есть на телефоне.',
      one: '$count уже есть на телефоне.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmInTheWay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'На месте $count песен лежат другие файлы. Эти файлы останутся, а песни будут пропущены.',
      many:
          'На месте $count песен лежат другие файлы. Эти файлы останутся, а песни будут пропущены.',
      few:
          'На месте $count песен лежат другие файлы. Эти файлы останутся, а песни будут пропущены.',
      one: 'На месте $count песни лежит другой файл. Этот файл останется, а песня будет пропущена.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmToMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count попадут в папку Music, потому что Android не даёт приложениям записывать в их прежнюю папку.',
      many:
          '$count попадут в папку Music, потому что Android не даёт приложениям записывать в их прежнюю папку.',
      few:
          '$count попадут в папку Music, потому что Android не даёт приложениям записывать в их прежнюю папку.',
      one:
          '$count попадёт в папку Music, потому что Android не даёт приложениям записывать в её прежнюю папку.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNotRestorable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count нельзя восстановить: файлы повреждены или это не песни.',
      many: '$count нельзя восстановить: файлы повреждены или это не песни.',
      few: '$count нельзя восстановить: файлы повреждены или это не песни.',
      one: '$count нельзя восстановить: файл повреждён или это не песня.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNeverInBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'В копии нет ещё $count песни: Suzu не удалось прочитать их, когда делалась копия.',
      many: 'В копии нет ещё $count песен: Suzu не удалось прочитать их, когда делалась копия.',
      few: 'В копии нет ещё $count песен: Suzu не удалось прочитать их, когда делалась копия.',
      one: 'В копии нет ещё $count песни: Suzu не удалось прочитать её, когда делалась копия.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreConfirmDamagedParts =>
      'Часть этой копии повреждена, поэтому анализ песен или аккорды из неё могут не вернуться.';

  @override
  String get songRestoreWarningRest =>
      'Ни один ваш музыкальный файл не изменяется и не удаляется. Сначала приложение сохранит копию текущего состояния, чтобы можно было вернуться.';

  @override
  String get songRestoreOldAndroidBody =>
      'Эта версия Android не позволяет Suzu добавлять песни. Сначала распакуйте файл в папку Music, а затем восстановите его здесь.';

  @override
  String get songRestoreCloudTitle => 'Сначала сохраните этот файл на телефон';

  @override
  String get songRestoreCloudBody =>
      'Suzu не может читать копию с песнями прямо из облачного приложения.';

  @override
  String get songRestoreAccessTitle => 'Сначала Suzu нужен доступ к музыке';

  @override
  String get songRestoreAccessBody =>
      'Тогда приложение увидит, какие песни из этой копии уже есть на телефоне.';

  @override
  String get songRestoreNoRoomTitle => 'Для песен не хватает места';

  @override
  String songRestoreNoRoomBody(String needed, String free) {
    return 'Им нужно $needed, а на телефоне свободно $free.';
  }

  @override
  String songRestoreNoRoomUnknownBody(String needed) {
    return 'Им нужно $needed, а на телефоне свободно меньше.';
  }

  @override
  String get songRestoreWithoutSongs => 'Восстановить без песен';

  @override
  String get songRestoreBusySnack =>
      'Копирование или восстановление ещё идёт. Повторите попытку, когда оно закончится.';

  @override
  String get songRestoreRunningTitle => 'Возвращаем ваши песни';

  @override
  String songRestoreRunningBody(int done, int total) {
    return '$done из $total';
  }

  @override
  String get songRestoreCheckingBody => 'Suzu проверяет, какие песни уже есть.';

  @override
  String get songRestoreRunningNote =>
      'Можно закрыть это окно или выйти из приложения. Suzu продолжит.';

  @override
  String get songRestoreFinishingTitle => 'Восстанавливаем плейлисты…';

  @override
  String get songRestoreFinishingNote => 'Это может занять минуту. Не закрывайте Suzu.';

  @override
  String get songRestoreStoppedSnack =>
      'Восстановление остановлено. Уже добавленные песни остаются на телефоне.';

  @override
  String get songRestoreStoppedNothingSnack => 'Восстановление остановлено. Ничего не изменено.';

  @override
  String get songRestoreFileGoneTitle => 'Suzu больше не может читать копию';

  @override
  String get songRestoreFileGoneBody =>
      'Возможно, её переместили или удалили либо вынули SD-карту.';

  @override
  String get songRestoreCutOffTitle => 'Восстановление прервалось';

  @override
  String get songRestoreCutOffBody => 'Android закрыл Suzu до того, как вернулись все песни.';

  @override
  String get songRestoreFailedTitle => 'Suzu не удалось вернуть все песни';

  @override
  String get songRestoreFailedBody => 'Что-то пошло не так при копировании песен.';

  @override
  String get songRestoreFilledUpBody => 'Память телефона заполнена. Сначала освободите место.';

  @override
  String songRestoreAddedStay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count песни добавлены и остаются на телефоне.',
      many: '$count песен добавлено, они остаются на телефоне.',
      few: '$count песни добавлены и остаются на телефоне.',
      one: '$count песня добавлена и остаётся на телефоне.',
    );
    return '$_temp0';
  }

  @override
  String get songRestorePlaylistsSafeTitle => 'Ваши плейлисты не изменены';

  @override
  String get songRestoreAgainBody =>
      'Чтобы продолжить, восстановите эту копию ещё раз. Песни, которые уже есть, будут пропущены.';

  @override
  String get songRestoreWaitTitle => 'Ваши песни вернулись. Восстановить и плейлисты?';

  @override
  String songRestoreWaitFrom(String when) {
    return 'Из копии: $when';
  }

  @override
  String get songRestoreNotNow => 'Не сейчас';

  @override
  String get songRestoreNotNowNote =>
      'Если нажать «Не сейчас», копию всё равно можно будет открыть позже.';

  @override
  String songRestoreMissingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu пока не находит $count из восстановленных песен',
      many: 'Suzu пока не находит $count из восстановленных песен',
      few: 'Suzu пока не находит $count из восстановленных песен',
      one: 'Suzu пока не находит $count из восстановленных песен',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreMissingBody => 'Ваши плейлисты не изменены.';

  @override
  String get songRestoreMissingNote =>
      'Возможно, Android нужно чуть больше времени, чтобы увидеть новые песни. Если вы их удалили, нажмите «Всё равно восстановить».';

  @override
  String get songRestoreAnyway => 'Всё равно восстановить';

  @override
  String get songRestoreNotFinishedTitle => 'Ваши песни вернулись. Ваши плейлисты не изменены';

  @override
  String get songRestoreNoAccessReason =>
      'У Suzu нет разрешения видеть вашу музыку. Чтобы продолжить, разрешите доступ к музыке.';

  @override
  String get songRestoreScanReason => 'Suzu не удалось проверить музыку на телефоне.';

  @override
  String get songRestoreUnreadableReason =>
      'Suzu не удалось прочитать сохранённые плейлисты. Если повторная попытка не поможет, откройте копию ещё раз. Песни, которые уже есть, будут пропущены.';

  @override
  String get songRestoreNotSavedReason =>
      'Suzu не удалось их сохранить. Возможно, память телефона заполнена.';

  @override
  String get songRestoreStillThereNote =>
      'Плейлисты будут ждать. Suzu спросит снова, когда вы откроете «Восстановить из копии».';

  @override
  String get songRestoreLater => 'Позже';

  @override
  String songRestoreDoneFrom(String when) {
    return 'Копия: $when';
  }

  @override
  String get songRestoreSongsRow => 'Песни';

  @override
  String songRestoreSongsAdded(int count, int here) {
    return 'Добавлено: $count, уже были: $here';
  }

  @override
  String get songRestoreFilesNotChanged => 'Ни один ваш музыкальный файл не изменён.';

  @override
  String get songRestoreLeftOutHeader => 'Пропущено';

  @override
  String get songRestoreReasonDamaged => 'Она повреждена в копии';

  @override
  String get songRestoreReasonNeverInBackup => 'Suzu не удалось прочитать её, когда делалась копия';

  @override
  String get songRestoreReasonNoSong => 'Это не песня';

  @override
  String get songRestoreReasonNotSupported => 'Эта версия Suzu не может её восстановить';

  @override
  String get songRestoreReasonInTheWay => 'На её месте другой файл';

  @override
  String get songRestoreReasonWriteFailed => 'Android не сохранил её';

  @override
  String get songRestoreReasonNotFound => 'Suzu не удалось найти её на телефоне';

  @override
  String get songRestoreFoldersHeader => 'Включённые папки';

  @override
  String songRestoreFoldersBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Восстановленные песни лежат в этих папках, поэтому Suzu теперь показывает музыку из них.',
      many:
          'Восстановленные песни лежат в этих папках, поэтому Suzu теперь показывает музыку из них.',
      few:
          'Восстановленные песни лежат в этих папках, поэтому Suzu теперь показывает музыку из них.',
      one:
          'Восстановленные песни лежат в $count папке, поэтому Suzu теперь показывает музыку из неё.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreFolderWasOff => 'Вы выключали эту папку. Теперь она снова включена.';

  @override
  String get songRestoreMovedHeader => 'Теперь в папке Music';

  @override
  String songRestoreMovedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Android не даёт приложениям записывать в прежнюю папку этих песен.',
      many: 'Android не даёт приложениям записывать в прежнюю папку этих песен.',
      few: 'Android не даёт приложениям записывать в прежнюю папку этих песен.',
      one: 'Android не даёт приложениям записывать в прежнюю папку $count песни.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreHiddenNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count песни есть на телефоне, но не в медиатеке: Android не считает их папку музыкальной (например, Ringtones).',
      many:
          '$count песен есть на телефоне, но не в медиатеке: Android не считает их папку музыкальной (например, Ringtones).',
      few:
          '$count песни есть на телефоне, но не в медиатеке: Android не считает их папку музыкальной (например, Ringtones).',
      one:
          '$count песня есть на телефоне, но не в медиатеке: Android не считает её папку музыкальной (например, Ringtones).',
    );
    return '$_temp0';
  }

  @override
  String songRestoreFolderOffNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count песни лежат в папках, которые вы выключили, поэтому их нет в медиатеке. Это можно изменить здесь: Настройки › Папки с музыкой.',
      many:
          '$count песен лежат в папках, которые вы выключили, поэтому их нет в медиатеке. Это можно изменить здесь: Настройки › Папки с музыкой.',
      few:
          '$count песни лежат в папках, которые вы выключили, поэтому их нет в медиатеке. Это можно изменить здесь: Настройки › Папки с музыкой.',
      one:
          '$count песня лежит в папке, которую вы выключили, поэтому её нет в медиатеке. Это можно изменить здесь: Настройки › Папки с музыкой.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreUndoneSnack => 'Всё как раньше. Добавленные песни остаются на телефоне.';

  @override
  String chordProgressionKeyUnsure(String key) {
    return 'Одни и те же аккорды повторяются, но не все они подходят к тональности песни, $key. Возможно, тональность неверна, и числа тоже.';
  }

  @override
  String progressionsPageAlso(String numbers) {
    return 'Ещё $numbers';
  }

  @override
  String get playbackKeepQueue => 'Сохранять очередь';

  @override
  String get playbackKeepQueueSubtitle =>
      'Если закрыть Suzu или перезапустить телефон, песня и очередь будут на месте в следующий раз, на паузе.';

  @override
  String get speedPitchPitchDown => 'Понизить тон';

  @override
  String get speedPitchPitchUp => 'Повысить тон';

  @override
  String get chordProgressionOnlyThisSongs =>
      'Собственный цикл этой песни. Его нет в списке последовательностей аккордов.';

  @override
  String get progressionsPageAllGenres => 'Все';

  @override
  String get progressionsPageGenres => 'Жанры';
}
