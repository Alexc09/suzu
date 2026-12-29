// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'Suzu';

  @override
  String get navHome => '홈';

  @override
  String get navLibrary => '라이브러리';

  @override
  String get navPlaylists => '재생목록';

  @override
  String get navSearch => '검색';

  @override
  String get topBarSettings => '설정';

  @override
  String get topBarMenuStats => '통계';

  @override
  String get topBarMore => '옵션 더보기';

  @override
  String get topBarRescanStarted => '음악 폴더를 확인하는 중…';

  @override
  String get back => '뒤로';

  @override
  String get close => '닫기';

  @override
  String get moreOptions => '옵션 더보기';

  @override
  String get pageSettings => '설정';

  @override
  String get pageStats => '내 통계';

  @override
  String get unknownArtist => '알 수 없는 아티스트';

  @override
  String get unknownAlbum => '알 수 없는 앨범';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0';
  }

  @override
  String mixMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount곡');
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount곡에 노래',
      zero: '노래 있는 곡 없음',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get mixMoodCalm => '차분한';

  @override
  String get mixMoodEnergetic => '활기찬';

  @override
  String get mixOnHome => '홈에 표시';

  @override
  String aiTagSure(String styles) {
    return '이런 느낌: $styles';
  }

  @override
  String aiTagMaybe(String styles) {
    return '아마도 $styles';
  }

  @override
  String get aiTagUnsure => '스타일: 불확실';

  @override
  String aiTagFixedByYou(String styles) {
    return '이런 느낌: $styles. 직접 수정함';
  }

  @override
  String songMoreFor(String title) {
    return '$title 더보기';
  }

  @override
  String get songNowPlaying => '재생 중';

  @override
  String get miniPlayerOpen => '지금 재생 중 열기';

  @override
  String get play => '재생';

  @override
  String get pause => '일시정지';

  @override
  String get next => '다음';

  @override
  String get previous => '이전';

  @override
  String get undoFailed => '실행취소하지 못했어요.';

  @override
  String get undoTryAgain => '다시 시도';

  @override
  String get saveFailed => '저장하지 못했어요. 바뀐 것이 없어요.';

  @override
  String get soundSaveFailed => '저장하지 못했어요. Suzu를 닫으면 이 변경이 사라질 수 있어요.';

  @override
  String get undo => '실행취소';

  @override
  String get loading => '로드 중';

  @override
  String get sheetDragHandle => '아래로 끌어 닫기';

  @override
  String get libraryTabSongs => '곡';

  @override
  String get libraryTabAlbums => '앨범';

  @override
  String get libraryTabArtists => '아티스트';

  @override
  String get libraryTabFolders => '폴더';

  @override
  String get libraryTabStyles => '스타일';

  @override
  String librarySongsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total곡 중 $shown곡');
    return '$_temp0';
  }

  @override
  String librarySortButtonLabel(String choice) {
    return '정렬: $choice. 변경';
  }

  @override
  String librarySortChoice(String key, String direction) {
    return '$key · $direction';
  }

  @override
  String get librarySortSheetTitle => '곡 정렬';

  @override
  String get librarySortTitle => '제목';

  @override
  String get librarySortTitleHint => '곡 이름';

  @override
  String get librarySortArtist => '아티스트';

  @override
  String get librarySortArtistHint => '아티스트가 없는 곡은 맨 뒤로';

  @override
  String get librarySortAlbum => '앨범';

  @override
  String get librarySortAlbumHint => '앨범이 없는 곡은 맨 뒤로';

  @override
  String get librarySortDateAdded => '추가한 날짜';

  @override
  String get librarySortDateAddedHint => '파일이 휴대전화에 들어온 때';

  @override
  String get librarySortYear => '발매 연도';

  @override
  String librarySortYearHint(int withYear, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total곡 중 $withYear곡');
    return '$_temp0의 태그에 연도가 있어요. 나머지는 맨 뒤로 가요.';
  }

  @override
  String get librarySortLength => '길이';

  @override
  String get librarySortLengthHint => '곡의 길이';

  @override
  String get librarySortOrder => '순서';

  @override
  String get librarySortAToZ => 'A → Z';

  @override
  String get librarySortZToA => 'Z → A';

  @override
  String get librarySortOldestFirst => '오래된 순';

  @override
  String get librarySortNewestFirst => '최신 순';

  @override
  String get librarySortShortestFirst => '짧은 순';

  @override
  String get librarySortLongestFirst => '긴 순';

  @override
  String get libraryDone => '완료';

  @override
  String get libraryNoYear => '연도 없음';

  @override
  String get libraryFilter => '필터';

  @override
  String libraryFilterOn(int count) {
    return '필터, $count개 적용';
  }

  @override
  String libraryFilterRemove(String name) {
    return '$name 필터 삭제';
  }

  @override
  String get libraryFilterClearAll => '모두 지우기';

  @override
  String get libraryFiltersCleared => '필터를 지웠어요';

  @override
  String get libraryFilterEmptyTitle => '필터에 맞는 곡이 없어요';

  @override
  String get libraryFilterEmptyText => '위에서 필터를 삭제하거나 모두 지우세요.';

  @override
  String get libraryFilterClearFilters => '필터 지우기';

  @override
  String get libraryFilterSheetTitle => '곡 필터';

  @override
  String get libraryFilterSheetSubtitle => '같은 묶음에서는 고른 것 중 하나만 맞아도 돼요. 다른 묶음끼리는 모두 맞아야 해요.';

  @override
  String get libraryFilterAnalysingNote =>
      '지금까지 분석한 곡에만 스타일, 분위기, 템포 같은 태그가 있어요. 나머지는 분석이 끝나면 포함돼요.';

  @override
  String get libraryFilterName => '이름';

  @override
  String get libraryFilterNameHint => '제목 또는 아티스트';

  @override
  String get libraryFilterNameLabel => '제목 또는 아티스트에 포함';

  @override
  String libraryFilterNameChip(String name) {
    return '“$name”';
  }

  @override
  String get libraryFilterAnyTime => '전체 기간';

  @override
  String get libraryFilterThisYear => '올해';

  @override
  String get libraryFilterLastYear => '작년';

  @override
  String libraryFilterYearAndOlder(String year) {
    return '$year년 이전';
  }

  @override
  String get libraryFilterAddedThisYear => '올해 추가';

  @override
  String get libraryFilterAddedLastYear => '작년 추가';

  @override
  String libraryFilterAddedYear(String year) {
    return '$year년 추가';
  }

  @override
  String libraryFilterAddedYearAndOlder(String year) {
    return '$year년 이전 추가';
  }

  @override
  String get libraryFilterRating => '평점';

  @override
  String get libraryFilterRatingGroup => '평점, 최소';

  @override
  String get libraryFilterRatingAny => '모든 평점';

  @override
  String libraryFilterStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(stars, locale: localeName, other: '별 $stars개 이상');
    return '$_temp0';
  }

  @override
  String get libraryFilterFiveStars => '별 5개';

  @override
  String libraryFilterRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡',
      zero: '곡 없음',
    );
    return ' · $_temp0';
  }

  @override
  String get libraryFilterRatingNone => '아직 평점을 준 곡이 없어요. 곡 정보에서 별점을 주세요.';

  @override
  String get libraryFilterStyle => '스타일';

  @override
  String get libraryFilterFindStyle => '스타일 찾기';

  @override
  String libraryFilterStyleNote(int shown, int total) {
    return '$total개 스타일 중 가장 많은 $shown개를 표시 중이에요. 나머지는 입력해서 찾으세요.';
  }

  @override
  String get libraryFilterKeepTyping => '더 보려면 계속 입력하세요.';

  @override
  String libraryFilterNoStyle(String query) {
    return '이름에 “$query”이(가) 들어간 스타일이 없어요.';
  }

  @override
  String get libraryFilterLanguage => '노래 언어';

  @override
  String get libraryFilterVoice => '보컬 유무';

  @override
  String get libraryFilterVocals => '보컬';

  @override
  String get libraryFilterInstrumental => '연주곡';

  @override
  String moodName(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': '편안한',
      'happy': '행복한',
      'sad': '슬픈',
      'aggressive': '격렬한',
      'party': '파티',
      'other': '어쿠스틱',
    });
    return '$_temp0';
  }

  @override
  String moodNameLower(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': '편안함',
      'happy': '행복함',
      'sad': '슬픔',
      'aggressive': '격렬함',
      'party': '파티',
      'other': '어쿠스틱',
    });
    return '$_temp0';
  }

  @override
  String get libraryFilterMood => '분위기';

  @override
  String get libraryFilterTempo => '템포';

  @override
  String get libraryTempoAny => '모든 템포';

  @override
  String libraryTempoUnder(int bpm) {
    return '$bpm BPM 미만';
  }

  @override
  String libraryTempoAndUp(int bpm) {
    return '$bpm BPM 이상';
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
  String get libraryTempoSlow => '느림';

  @override
  String get libraryTempoMedium => '보통';

  @override
  String get libraryTempoFast => '빠름';

  @override
  String libraryTempoPresetUnder(int bpm) {
    return '$bpm 미만';
  }

  @override
  String libraryTempoPresetRange(int low, int high) {
    return '$low–$high';
  }

  @override
  String libraryTempoPresetAndUp(int bpm) {
    return '$bpm 이상';
  }

  @override
  String libraryFilterShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡 모두 보기');
    return '$_temp0';
  }

  @override
  String libraryFilterShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡 보기');
    return '$_temp0';
  }

  @override
  String get libraryFilterNoMatch => '맞는 곡이 없어요';

  @override
  String libraryFolderSummary(int folders, int songs) {
    String _temp0 = intl.Intl.pluralLogic(folders, locale: localeName, other: '폴더 $folders개');
    String _temp1 = intl.Intl.pluralLogic(songs, locale: localeName, other: '$songs곡');
    return '$_temp0 · $_temp1';
  }

  @override
  String get libraryMusicRoot => '(음악 최상위 폴더)';

  @override
  String get libraryPlayNext => '다음에 재생';

  @override
  String get libraryAddToEndOfQueue => '대기열 끝에 추가';

  @override
  String get libraryAddToPlaylist => '재생목록에 추가…';

  @override
  String get libraryGoToAlbum => '앨범으로 이동';

  @override
  String get libraryGoToArtist => '아티스트로 이동';

  @override
  String get libraryLoadError => '곡을 불러오지 못했어요.';

  @override
  String get libraryTryAgain => '다시 시도';

  @override
  String get stylesAnalysingText => '지금까지 분석한 곡의 수예요. 분석이 진행되면 늘어나요.';

  @override
  String stylesAnalysisPausedText(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$total곡 중 $done곡 완료. 지금까지 분석한 곡의 수예요.',
      zero: '지금까지 분석한 곡의 수예요.',
    );
    return '$_temp0';
  }

  @override
  String get stylesAnalysisNotRunningText => '분석이 실행 중이 아니라서 이 곡들만 셌어요. 설정 › AI 기능에서 시작하세요.';

  @override
  String stylesSongsSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '지금까지 $count곡');
    return '$_temp0';
  }

  @override
  String get stylesPinned => '고정됨';

  @override
  String get stylesPickLabels => '라벨 고르기';

  @override
  String get stylesNothingPinned => '고정한 항목이 없어요. ‘라벨 고르기’를 눌러 관심 있는 스타일을 고르세요.';

  @override
  String stylesLabelMeta(String group, String songs) {
    return '$group · $songs';
  }

  @override
  String get stylesLanguageSung => '노래 언어';

  @override
  String get stylesMoreStyles => '다른 스타일';

  @override
  String stylesStyleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '스타일 $count개');
    return '$_temp0';
  }

  @override
  String stylesShowAll(int count) {
    return '스타일 $count개 모두 보기(묶음별)';
  }

  @override
  String get stylesShowFewer => '간략히 보기';

  @override
  String get stylesLanguagesSung => '노래 언어';

  @override
  String stylesLanguageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '언어 $count개');
    return '$_temp0';
  }

  @override
  String get stylesHiddenByYou => '직접 숨김';

  @override
  String get stylesShowAgain => '다시 표시';

  @override
  String stylesShowsAgain(String label) {
    return '$label이(가) 스타일에 다시 표시돼요';
  }

  @override
  String get stylesBeforeTitle => '분석 후에 스타일이 나타나요';

  @override
  String stylesBeforeText(int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total곡 중 0곡');
    return '앱이 휴대전화에서 각 곡을 한 번씩 듣고 J-pop, Ambient 같은 스타일로 분류해요. 아직 시작하지 않았어요. 지금까지 $_temp0.';
  }

  @override
  String get stylesBeforeStartedText =>
      '앱이 휴대전화에서 각 곡을 한 번씩 듣고 J-pop, Ambient 같은 스타일로 분류해요. 첫 결과가 곧 여기에 나타나요.';

  @override
  String get stylesBeforeCheck => '곡, 앨범, 아티스트, 폴더는 평소처럼 쓸 수 있어요.';

  @override
  String get stylesMoveUp => '위로 이동';

  @override
  String get stylesMoveDown => '아래로 이동';

  @override
  String stylesDragHandle(String label) {
    return '$label 순서 변경';
  }

  @override
  String get stylesPickerSubtitle => '고정한 라벨은 스타일 탭 맨 앞에 나와요. 내 곡에 있는 라벨만 표시돼요.';

  @override
  String get stylesPickerSearch => 'K-pop처럼 스타일이나 언어를 입력하세요';

  @override
  String get stylesPickerFieldLabel => '스타일 및 언어 검색';

  @override
  String get stylesPickerMostSongs => '곡 많은 순';

  @override
  String stylesPickerLabelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '라벨 $count개');
    return '$_temp0';
  }

  @override
  String get stylesPickerNoMatchTitle => '이 라벨이 붙은 곡이 아직 없어요';

  @override
  String get stylesPickerNoMatchText => '내 곡에 있는 스타일과 언어만 표시돼요.';

  @override
  String get stylesPin => '고정';

  @override
  String get stylesPinToStyles => '스타일에 고정';

  @override
  String get stylesUnpinFromStyles => '스타일에서 고정 해제';

  @override
  String get stylesHideLabel => '이 라벨 숨기기';

  @override
  String stylesHidden(String label) {
    return '$label을(를) 스타일에서 숨겼어요';
  }

  @override
  String stylesTip(String label) {
    return '여기 맞지 않는 곡인가요? 곡 옆의 ⋮를 누른 다음 ‘$label 아님’을 누르세요.';
  }

  @override
  String stylesNotLabel(String label) {
    return '$label 아님';
  }

  @override
  String stylesRemovedFrom(String label) {
    return '$label에서 삭제했어요';
  }

  @override
  String get stylesRemovedByYou => '직접 삭제함';

  @override
  String stylesYouSaidNot(String label) {
    return '내가 지정: $label 아님';
  }

  @override
  String get stylesPutBack => '다시 넣기';

  @override
  String stylesPutBackIn(String label) {
    return '$label에 다시 넣기';
  }

  @override
  String get stylesChangesStay => '변경한 내용은 유지돼요. 새로 분석해도 되돌리지 않아요.';

  @override
  String get stylesNotStartedTitle => '분석 중…';

  @override
  String get stylesNotStartedText => '앱이 곡을 듣고 나면 여기에 나타나요.';

  @override
  String get stylesEmptyText => '모두 빼냈어요. 아래에서 다시 넣을 수 있어요.';

  @override
  String get stylesSortTitle => '스타일 정렬';

  @override
  String get stylesSortSubtitle => '스타일 탭의 ‘다른 스타일’용';

  @override
  String get stylesSortMost => '곡 많은 순';

  @override
  String get stylesSortMostHint => '큰 스타일부터';

  @override
  String get stylesSortFewest => '곡 적은 순';

  @override
  String get stylesSortFewestHint => '작은 스타일부터';

  @override
  String get stylesSortAToZ => 'A → Z';

  @override
  String get stylesSortAToZHint => '이름순';

  @override
  String get stylesSortFamily => '스타일 계열별';

  @override
  String get stylesSortFamilyHint => 'Pop, Classical처럼 묶어서';

  @override
  String stylesSortButtonLabel(String order) {
    return '스타일 정렬: $order. 변경';
  }

  @override
  String stylesShowAllPlain(int count) {
    return '스타일 $count개 모두 보기';
  }

  @override
  String get stylesHoldToHide => '언어를 길게 누르면 숨겨져요.';

  @override
  String stylesHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‘$label’을(를) 숨겼어요. $count곡은 그대로 있어요.',
      zero: '‘$label’을(를) 숨겼어요.',
    );
    return '$_temp0';
  }

  @override
  String get stylesEmptyNow => '여기에 곡이 없어요';

  @override
  String get stylesEmptyYet => '아직 곡이 없어요';

  @override
  String get mixesAllTitle => '모든 사운드 믹스';

  @override
  String mixesInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '곡 $count개');
    return '$_temp0를 휴대전화에서 소리가 비슷한 것끼리 묶었어요. 한 곡은 한 믹스에만 들어가요.';
  }

  @override
  String get mixesOnHomeNow => '지금 홈에 있음';

  @override
  String get mixesMore => '믹스 더보기';

  @override
  String get mixesHiddenFromHome => '홈에서 숨김';

  @override
  String get mixesShowOnHome => '홈에 다시 표시';

  @override
  String mixesShowOnHomeLabel(String title) {
    return '$title을(를) 홈에 다시 표시';
  }

  @override
  String mixesShowsOnHomeAgain(String title) {
    return '‘$title’이(가) 다시 홈에 나올 수 있어요';
  }

  @override
  String get mixesFootnote => '홈은 최근에 들은 곡과 시간대에 따라 믹스를 바꿔요. 늦은 밤에는 차분한 믹스가 먼저 나와요.';

  @override
  String mixesNamesTitle(String names) {
    return '$names 외';
  }

  @override
  String mixesFullTitle(String mood, String names) {
    return '$mood · $names 외';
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
    return '$styles 느낌';
  }

  @override
  String mixesGuessLanguage(String language) {
    return '주로 $language';
  }

  @override
  String mixesGuessStylesAndLanguage(String styles, String language) {
    return '$styles 느낌 · 주로 $language';
  }

  @override
  String mixesPageMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount곡');
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount곡에 노래',
      zero: '노래 있는 곡 없음',
    );
    return '$_temp0 · $_temp1 · 소리로 선곡';
  }

  @override
  String get mixesSoundsLike => '비슷한 느낌';

  @override
  String get mixesPlay => '재생';

  @override
  String get mixesPlayNext => '다음에 재생';

  @override
  String get mixesAddToEnd => '대기열 끝에 추가';

  @override
  String get mixesAddedToEnd => '대기열 끝에 추가했어요';

  @override
  String get mixesSongIsPlaying => '지금 재생 중인 곡이에요';

  @override
  String get mixesEmptyTitle => '아직 사운드 믹스가 없어요';

  @override
  String get mixesEmptyMessage => '곡을 분석하면 사운드 믹스가 여기에 나타나요.';

  @override
  String get mixesLoadError => '사운드 믹스를 불러오지 못했어요';

  @override
  String get mixesTryAgain => '다시 시도';

  @override
  String get mixesOneTitle => '사운드 믹스';

  @override
  String get libraryScanFindingSongs => '곡을 찾는 중…';

  @override
  String get libraryScanSavingChanges => '라이브러리 업데이트 중…';

  @override
  String libraryScanSongsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡 찾음',
      zero: '곡을 찾지 못함',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNewSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '새로운 곡 $count곡 추가됨',
      zero: '새로운 곡을 찾지 못함',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNoChanges(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '변경 사항이 없어요. $_temp0. $time에 확인했어요.';
  }

  @override
  String libraryScanChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '라이브러리를 업데이트했어요. 현재 $_temp0.';
  }

  @override
  String get libraryScanFailed => '음악을 확인하지 못했어요. 다시 시도하세요.';

  @override
  String get libraryScanAccessLostTitle => '음악 액세스 권한이 꺼졌어요';

  @override
  String get libraryScanAccessLostMessage =>
      '보통 시스템 업데이트 후에 Android가 꺼요. 다시 켜기 전에는 곡을 재생하거나 찾을 수 없어요.';

  @override
  String get libraryScanTurnBackOn => '다시 켜기';

  @override
  String get libraryScanTryAgain => '다시 시도';

  @override
  String get libraryScanRescan => '라이브러리 다시 스캔';

  @override
  String get libraryScanRescanToApply => '이 폴더로 다시 스캔';

  @override
  String libraryScanFolderRoot(String folder) {
    return '$folder 바로 아래의 곡';
  }

  @override
  String get libraryScanFolderSeparator => ' › ';

  @override
  String libraryScanFolderSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0';
  }

  @override
  String libraryScanFolderSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0 · 건너뜀';
  }

  @override
  String libraryScanShowAllFolders(int count) {
    return '폴더 $count개 모두 보기';
  }

  @override
  String libraryScanFoldersHeader(int count) {
    return '폴더 · $count';
  }

  @override
  String get libraryScanNoFoldersTitle => '음악이 없어요';

  @override
  String get libraryScanNoFoldersMessage =>
      '아직 휴대전화에 곡이 없어요. Music 또는 Download 폴더에 음악을 복사한 다음 다시 시도하세요.';

  @override
  String get libraryScanFoldersFailed => '폴더 목록을 불러오지 못했어요.';

  @override
  String get libraryScanFoldersPageTitle => '음악 폴더';

  @override
  String libraryScanSummaryLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '곡이 라이브러리에 있어요');
    return '$_temp0';
  }

  @override
  String libraryScanSummaryAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '폴더 $count개 모두에서 가져왔어요. 폴더 선택을 해제하면 그 곡은 빠져요.',
      one: '폴더 1개에서 가져왔어요.',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummarySkipped(int folderCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: '폴더 $folderCount개',
    );
    String _temp1 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount곡');
    String _temp2 = intl.Intl.pluralLogic(folderCount, locale: localeName, other: '이 곡들');
    return '건너뜀: $_temp0의 $_temp1. $_temp2은 앱에서 빠지지만 삭제되지는 않아요.';
  }

  @override
  String get libraryScanTickAll => '모든 폴더 선택';

  @override
  String get libraryScanNoFolderTicked => '폴더를 하나 이상 선택하세요.';

  @override
  String libraryScanSongsAfterRescan(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '이 폴더로 다시 스캔하면 $_temp0이 돼요.';
  }

  @override
  String get libraryScanLeaveTitle => '이 폴더로 다시 스캔할까요?';

  @override
  String libraryScanLeaveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '다시 스캔하면 $_temp0이 돼요. ‘버리기’를 누르면 라이브러리가 그대로 유지돼요.';
  }

  @override
  String get libraryScanLeaveRescan => '다시 스캔';

  @override
  String get libraryScanLeaveDiscard => '버리기';

  @override
  String get musicPlacesHeader => '음악을 찾는 위치';

  @override
  String musicPlacesInternalSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '내부 저장공간 · $_temp0';
  }

  @override
  String get musicPlacesInternalNone => '내부 저장공간 · 곡 없음';

  @override
  String get musicPlacesNoneYet => '아직 찾은 곡 없음';

  @override
  String musicPlacesStop(String name) {
    return '$name에서 찾기 중지';
  }

  @override
  String get musicPlacesAdd => '폴더 추가';

  @override
  String get musicPlacesAddHint => '예: SD 카드의 폴더';

  @override
  String musicPlacesAddBack(String name) {
    return '$name 다시 추가';
  }

  @override
  String musicPlacesBackSnack(String name) {
    return '$name에서 다시 찾아요.';
  }

  @override
  String musicPlacesStoppedAnnounce(String name) {
    return '$name에서 찾기를 중지했어요. 실행취소 버튼을 사용할 수 있어요.';
  }

  @override
  String musicPlacesUndoLabel(String name) {
    return '실행취소: $name에서 다시 찾기';
  }

  @override
  String get musicPlacesDownloadOff =>
      'Download가 목록에서 빠져 있고 Android의 폴더 선택기에서는 고를 수 없어요. 여기에서 다시 추가하거나 다른 폴더를 고르세요.';

  @override
  String get musicPlacesMusicOffLine => 'Music이 목록에서 빠져 있어요. 여기에서 다시 추가하거나 다른 폴더를 고르세요.';

  @override
  String get musicPlacesBothOff =>
      'Music과 Download가 목록에서 빠져 있고 Android의 폴더 선택기에서는 Download를 고를 수 없어요. 여기에서 다시 추가하거나 다른 폴더를 고르세요.';

  @override
  String get musicPlacesChooseFolder => '폴더 선택';

  @override
  String get musicPlacesMusicOff => '지금 앱이 Music을 찾지 않아서 그 곡들은 빠져 있어요. 삭제되지는 않았어요.';

  @override
  String get musicPlacesNoSongs => '앱이 찾는 위치에서 곡을 찾지 못했어요. 음악이 있는 폴더를 추가하세요.';

  @override
  String musicPlacesAddedSnack(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡을 찾았어요.',
      zero: '새 곡이 없어요.',
    );
    return '이제 $name에서도 찾아요. $_temp0';
  }

  @override
  String musicPlacesAddedSnackFirstStart(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '그곳에서 $count곡을 찾았어요.',
      zero: '그곳에서 곡을 찾지 못했어요.',
    );
    return '이제 $name에서도 찾아요. $_temp0';
  }

  @override
  String musicPlacesStoppedSnack(String name) {
    return '$name에서 찾기를 중지했어요';
  }

  @override
  String musicPlacesAlready(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '앱이 이미 $name에서 찾고 있고 $count곡을 찾았어요.',
      zero: '앱이 이미 $name에서 찾고 있지만 곡이 없어요.',
    );
    return '$_temp0';
  }

  @override
  String get musicPlacesNotSupported => '이 폴더는 쓸 수 없어요. 휴대전화 저장공간이나 SD 카드의 폴더를 선택하세요.';

  @override
  String get musicPlacesPickAgain => '다시 선택';

  @override
  String get musicPlacesOtherHeader => '기타 위치';

  @override
  String get musicPlacesOtherAdd => '폴더 추가';

  @override
  String onboardingStepOf(int step, int count) {
    return '$step/$count단계';
  }

  @override
  String get onboardingWelcomeTitle => '내 음악을 내 휴대전화에서';

  @override
  String get onboardingGetStarted => '시작하기';

  @override
  String get onboardingPermissionTitle => '음악 액세스 허용';

  @override
  String get onboardingAllowAccess => '액세스 허용';

  @override
  String get onboardingDeniedTitle => '음악 액세스가 꺼져 있어요';

  @override
  String get onboardingOpenAppSettings => '앱 설정 열기';

  @override
  String get onboardingTryAgain => '다시 시도';

  @override
  String get onboardingFoldersTitle => '음악 폴더 선택';

  @override
  String get onboardingContinue => '계속';

  @override
  String get onboardingAnalysisTitle => '곡 분석';

  @override
  String get onboardingAnalysisQuestion => '언제 실행할까요?';

  @override
  String get onboardingAnalysisStartNow => '지금 시작';

  @override
  String get onboardingAnalysisStartNowHint => '백그라운드에서 실행돼요. 충전 중에 가장 빨라요.';

  @override
  String get onboardingAnalysisWhileCharging => '충전 중에만';

  @override
  String get onboardingAnalysisWhileChargingHint => '배터리를 아끼지만 더 오래 걸려요.';

  @override
  String get onboardingAnalysisNotNow => '나중에';

  @override
  String get onboardingAnalysisNotNowHint => '나중에 설정 › AI 기능에서 시작할 수 있어요.';

  @override
  String get onboardingAnalysisNotificationsNote =>
      '‘완료’를 누르면 Android가 앱이 알림을 보내도 되는지 물어요. 분석 진행 상황이 알림에 표시돼요.';

  @override
  String get onboardingDone => '완료';

  @override
  String get settingsGroupLibrary => '라이브러리';

  @override
  String get settingsMusicFolders => '음악 폴더';

  @override
  String get settingsMusicFoldersSubtitle => '스캔할 폴더 선택';

  @override
  String get settingsRescan => '라이브러리 다시 스캔';

  @override
  String get settingsRescanRunning => '음악을 확인하는 중…';

  @override
  String get settingsRescanAccessLost => '음악 액세스가 꺼져 있어요. 눌러서 다시 켜세요.';

  @override
  String get settingsRescanFailed => '음악을 확인하지 못했어요. 눌러서 다시 시도하세요.';

  @override
  String get settingsDeleteWithoutAsking => '묻지 않고 삭제';

  @override
  String get settingsDeleteWithoutAskingOffSubtitle =>
      '꺼짐. Android가 삭제와 실행취소 때마다 물어요. ‘미디어 관리 앱’(삼성: 미디어 관리)에서 이 앱을 허용하세요.';

  @override
  String get settingsDeleteWithoutAskingSuzuAsksSubtitle => '꺼짐. Suzu가 삭제할 때마다 물어요.';

  @override
  String get settingsDeleteWithoutAskingOnSubtitle => '곡이 팝업 없이 휴대전화의 휴지통으로 이동해요. 실행취소로 되돌릴 수 있어요.';

  @override
  String get settingsDeleteWithoutAskingOpenFailed => '설정을 열지 못했어요. 설정 앱을 열고 ‘미디어 관리’를 검색하세요.';

  @override
  String get settingsDeleteWithoutAskingTurnedOn =>
      '‘묻지 않고 삭제’가 켜졌어요. 삭제한 곡은 여전히 휴대전화의 휴지통으로 이동해요.';

  @override
  String get settingsGroupAi => 'AI 기능';

  @override
  String get settingsAiSwitch => '곡 분석 및 추천';

  @override
  String get settingsAiOnSubtitle => '태그, 추천, 사운드 믹스를 표시해요.';

  @override
  String get settingsAiOffSubtitle => '꺼짐. 태그, 추천, 사운드 믹스를 숨겨요.';

  @override
  String get settingsAiOnPhone => '분석은 휴대전화에서 이루어져요. 아무것도 외부로 보내지 않아요.';

  @override
  String get settingsAiOffSnack => 'AI 기능 꺼짐. 태그, 추천, 사운드 믹스를 숨겼어요.';

  @override
  String get settingsAiOnSnack => 'AI 기능 켜짐';

  @override
  String get settingsGroupLook => '화면';

  @override
  String get settingsTheme => '테마';

  @override
  String get settingsThemeLight => '라이트';

  @override
  String get settingsThemeDark => '다크';

  @override
  String get settingsThemeSystem => '시스템 설정 따르기';

  @override
  String get settingsThemeCandy => '캔디';

  @override
  String get settingsThemeSky => '스카이';

  @override
  String get settingsThemeCloud => '클라우드';

  @override
  String get settingsThemeFox => '폭스';

  @override
  String get settingsColoursFollowSong => '곡에 맞춰 색상 변경';

  @override
  String get settingsColoursFollowSongNote => '배경과 버튼이 재생 중인 곡의 커버 색을 따라요.';

  @override
  String get settingsColoursFollowSongNotePastel => '버튼과 지금 재생 중 화면이 재생 중인 곡의 커버 색을 따라요.';

  @override
  String get settingsColoursFollowSongNoteOff => '꺼짐. 모든 곡에서 색이 같아요.';

  @override
  String get allFeaturesTitle => '모든 기능';

  @override
  String get allFeaturesRowSubtitle => 'Suzu로 할 수 있는 일';

  @override
  String allFeaturesIntro(int count) {
    return 'Suzu로 할 수 있는 일, 기능 $count가지.';
  }

  @override
  String get featureGroupUnderstands => '음악을 이해해요';

  @override
  String get featureGroupSound => '사운드';

  @override
  String get featureGroupPlayAlong => '함께 연주하기';

  @override
  String get featureGroupLibrary => '내 라이브러리';

  @override
  String get featureGroupPhone => '휴대전화 곳곳에서';

  @override
  String get featureSongAnalysisName => '곡 분석';

  @override
  String get featureSongAnalysisLine => '휴대전화의 AI가 곡마다 스타일, 분위기, 템포, 키, 언어를 태그해요.';

  @override
  String get featureSearchName => '느낌으로 검색';

  @override
  String get featureSearchLine => '분위기, 스타일, 언어, 보컬, 악기로 검색해요.';

  @override
  String get featureSmartPlaylistsName => '스마트 재생목록';

  @override
  String get featureSmartPlaylistsLine => '규칙을 한 번 정하면 맞는 곡이 알아서 들어와요.';

  @override
  String get featureSoundMixesName => '사운드 믹스';

  @override
  String get featureSoundMixesLine => '홈에서 비슷한 소리의 곡을 믹스로 묶어 줘요.';

  @override
  String get featureMusicMapName => '음악 지도';

  @override
  String get featureMusicMapLine => '내 음악을 작은 마을로, 음악 종류마다 동네가 하나씩 있어요.';

  @override
  String get featureMoreLikeThisName => '비슷한 곡';

  @override
  String get featureMoreLikeThisLine => '지금 재생 중인 곡과 비슷한 소리의 라이브러리 곡이에요.';

  @override
  String get featureShuffleSimilarityName => '비슷한 곡 셔플';

  @override
  String get featureShuffleSimilarityLine => '다음 곡이 앞 곡과 비슷한 소리로 이어져요.';

  @override
  String get featureEqualizerName => '이퀄라이저';

  @override
  String get featureEqualizerLine => '간단 또는 고급 모드, 헤드폰 보정 8,850개 내장.';

  @override
  String get featureLoudnessName => '음량 평준화';

  @override
  String get featureLoudnessLine => '모든 곡이 비슷한 음량으로 재생돼요: 조용하게, 보통, 크게.';

  @override
  String get featureEffectsName => 'EQ & FX';

  @override
  String get featureEffectsLine => '효과 11가지와 바로 쓰는 사운드. 내 사운드도 저장해요.';

  @override
  String get featureSongFileLine => '효과, 속도, 음정을 담은 새 파일이에요. 원래 곡은 그대로 있어요.';

  @override
  String get featureSpeedPitchName => '속도와 음정';

  @override
  String get featureSpeedPitchLine => '0.5배부터 2배속까지, 음정은 반음 6개까지 위아래로.';

  @override
  String get featureChordsName => '코드';

  @override
  String get featureChordsLine => '곡이 재생되는 대로 기타, 피아노, 베이스, 우쿨렐레 코드를 보여 줘요.';

  @override
  String get featureProgressionsName => '코드 진행';

  @override
  String get featureProgressionsLine => '반복되는 코드를 이름으로 보여 줘요. 그곳으로 바로 이동하고, 같은 진행을 쓰는 곡도 볼 수 있어요.';

  @override
  String get featureLyricsName => '노래방 가사';

  @override
  String get featureLyricsLine => '가사가 곡을 따라 한 줄씩 또는 단어씩 흘러가요.';

  @override
  String get featureTrimName => '곡 자르기';

  @override
  String get featureTrimLine => '곡 앞뒤의 조용한 부분이나 잡음을 잘라 내요.';

  @override
  String get featureEditTagsName => '태그 편집';

  @override
  String get featureEditTagsLine => '제목, 아티스트, 앨범, 커버, 가사 등을 편집하고 실행취소할 수 있어요.';

  @override
  String get featureStatsName => '내 통계';

  @override
  String get featureStatsLine => '얼마나, 언제, 누구의 음악을 들었는지 휴대전화에서 집계해요.';

  @override
  String get featureFavouritesName => '즐겨찾기와 평점';

  @override
  String get featureFavouritesLine => '하트와 별 1~5개. 둘 다 재생목록 규칙으로 쓸 수 있어요.';

  @override
  String get featurePlaylistFilesName => '재생목록 가져오기 및 내보내기';

  @override
  String get featurePlaylistFilesLine => 'M3U, M3U8 가져오기, 단독 또는 곡을 담은 zip으로 내보내기.';

  @override
  String get featureBackupName => '백업';

  @override
  String get featureBackupLine => '재생목록, 설정, 곡 분석을 선택한 폴더에 저장해요.';

  @override
  String get featureDeleteName => '실행취소가 되는 삭제';

  @override
  String get featureDeleteLine => '삭제한 곡은 먼저 휴대전화의 휴지통으로 가요.';

  @override
  String get featureCarName => 'Android Auto';

  @override
  String get featureCarLine => '차에서 재생목록, 사운드 믹스, 폴더, 아티스트를 이용해요.';

  @override
  String get featureWidgetsName => '위젯';

  @override
  String get featureWidgetsLine => '홈 화면 위젯 2개: 재생과 건너뛰기, 큰 위젯에는 좋아요.';

  @override
  String get featureSleepTimerName => '취침 타이머';

  @override
  String get featureSleepTimerLine => '몇 분 후 서서히 꺼지거나 곡이 끝나면 멈춰요.';

  @override
  String get featureThemesName => '테마';

  @override
  String get featureThemesLine => '라이트, 다크, AMOLED 블랙과 파스텔 테마 4가지.';

  @override
  String get featureLanguagesName => '11개 언어';

  @override
  String get featureLanguagesLine => '설정에서 앱 언어를 고르세요.';

  @override
  String get featureTourLabel => 'Suzu로 할 수 있는 일';

  @override
  String get featureTourSkip => '건너뛰기';

  @override
  String get featureTourNext => '다음';

  @override
  String get featureTourDone => '좋아요, 시작';

  @override
  String get featureTourSeeAll => '모든 기능 보기';

  @override
  String featureTourDot(int number, int count, String title) {
    return '$number/$count: $title';
  }

  @override
  String get featureTourAnalysisTitle => 'Suzu는 음악을 이해해요';

  @override
  String get featureTourAnalysisText => '휴대전화의 AI가 곡마다 한 번씩 듣고 스타일, 분위기, 템포, 키, 노래 언어를 태그해요.';

  @override
  String get featureTourMapTitle => '내 음악이 작은 마을로';

  @override
  String get featureTourMapText => '동네마다 내 스타일이 하나씩 있어요. 동네에 들르거나 산책길을 그리면 Suzu가 길을 따라 곡을 재생해요.';

  @override
  String get featureTourMapCaption => '산책하는 순서대로 곡이 재생돼요';

  @override
  String get featureTourSmartTitle => '알아서 최신으로 유지되는 재생목록';

  @override
  String get featureTourSmartText => '분위기와 템포 같은 규칙을 한 번 정하면 맞는 새 곡이 알아서 들어와요.';

  @override
  String get featureTourEffectsTitle => '어떤 곡이든 내 취향의 소리로';

  @override
  String get featureTourEffectsText =>
      'EQ & FX에는 효과 11가지와 바로 쓰는 사운드가 있어요. 나만의 사운드를 저장하거나 곡을 새 파일로 저장하세요.';

  @override
  String get featureTourChordsTitle => '코드를 보며 함께 연주';

  @override
  String get featureTourChordsText =>
      '곡이 재생되는 대로 기타, 피아노, 베이스, 우쿨렐레 코드를 보여 줘요. 반복되는 코드 진행의 이름도 알려 주고, 탭하면 그곳으로 이동해요.';

  @override
  String get featureTourSimilarTitle => '비슷한 곡';

  @override
  String get featureTourSimilarText => '좋아하는 곡과 비슷한 곡을 재생하거나, 곡이 자연스럽게 이어지게 셔플하세요.';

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
  String get featureTourSampleSound => '밤 드라이브';

  @override
  String featureTourRuleMood(String mood) {
    return '분위기: $mood';
  }

  @override
  String featureTourRuleTempo(String tempo) {
    return '템포 $tempo 미만';
  }

  @override
  String get featureTourJoinCaption => '맞는 새 곡이 알아서 들어와요';

  @override
  String featureTourInstruments(String guitar, String piano, String bass, String ukulele) {
    return '$guitar · $piano · $bass · $ukulele';
  }

  @override
  String featureTourMoreLike(String title) {
    return '$title과(와) 비슷한 곡';
  }

  @override
  String get featureTourShuffleCaption => '비슷한 곡 셔플: 다음 곡이 앞 곡과 비슷한 소리로 이어져요';

  @override
  String get settingsGroupAbout => '정보';

  @override
  String get settingsAbout => '정보 및 크레딧';

  @override
  String get settingsAboutSubtitle => '새로운 기능, 라이선스';

  @override
  String get settingsEssentiaCredit =>
      '음악 분석: Essentia (MTG, Universitat Pompeu Fabra), CC BY-NC-SA 4.0';

  @override
  String settingsVersion(String version) {
    return '버전 $version';
  }

  @override
  String get settingsOpenSourceTitle => '오픈 소스 (GPL-3.0)';

  @override
  String get settingsCreditsHeader => '크레딧';

  @override
  String get settingsCreditEssentiaModels => 'Essentia 모델';

  @override
  String get settingsCreditEssentiaModelsText =>
      '스타일, 노래, 분위기, 댄서빌리티, 파티, 어쿠스틱, 일렉트로닉, 악기. CC BY-NC-SA 4.0';

  @override
  String get settingsCreditEssentiaLibrary => 'Essentia 라이브러리';

  @override
  String get settingsCreditEssentiaLibraryText => '템포와 키. AGPL-3.0';

  @override
  String get settingsCreditWhisper => 'Whisper';

  @override
  String get settingsCreditWhisperText => '노래 언어: whisper.cpp로 실행하는 OpenAI의 “base” 모델. MIT';

  @override
  String get settingsCreditChordMini => 'ChordMini';

  @override
  String get settingsCreditChordMiniText => '코드: Jonggwon Park 등의 BTC 모델. MIT';

  @override
  String get settingsCreditTsumugi => 'Tsumugi Chords';

  @override
  String get settingsCreditTsumugiText => '상세 코드. CC BY-NC 4.0';

  @override
  String get settingsFontsHeader => '글꼴과 아이콘';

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
  String get settingsAllLicences => '모든 오픈 소스 라이선스';

  @override
  String get settingsOpenSourceRowSubtitle => '코드 보기';

  @override
  String get aboutSourceSheetTitle => '무료 오픈 소스';

  @override
  String get aboutSourceSheetSubtitle => 'GNU General Public License 3.0 (GPL-3.0)';

  @override
  String get aboutSourceFactRead => '누구나 코드를 볼 수 있어요';

  @override
  String get aboutSourceFactReadText => '앱이 내 음악과 데이터로 무엇을 하는지 누구나 확인할 수 있어요.';

  @override
  String get aboutSourceFactShare => '누구나 수정하고 공유할 수 있어요';

  @override
  String get aboutSourceFactShareText => '수정한 버전도 같은 라이선스로 공개해야 해요.';

  @override
  String get aboutSourceClose => '닫기';

  @override
  String get aboutSourceOpenCode => '코드 열기';

  @override
  String get aboutPrivacyPolicy => '개인정보 처리방침';

  @override
  String get aboutPrivacyPolicySubtitle => 'Suzu가 읽고, 저장하고, 보내는 것';

  @override
  String aboutSourceNotOpened(String address) {
    return '$address을(를) 열 수 있는 앱이 없어요';
  }

  @override
  String aboutWhatsNewHeader(String version) {
    return '$version의 새로운 기능';
  }

  @override
  String get aboutWhatsNewSeeAll => '새로운 기능 모두 보기';

  @override
  String get aboutCreditAutoEq => 'AutoEq';

  @override
  String get aboutCreditAutoEqText =>
      'Jaakko Pasanen의 헤드폰 보정, oratory1990과 crinacle의 헤드폰 측정값 사용. MIT';

  @override
  String get settingsReanalyse => '라이브러리 다시 분석';

  @override
  String get settingsReanalyseSubtitle => '모든 곡을 다시 듣기';

  @override
  String get settingsReanalyseTitle => '라이브러리를 다시 분석할까요?';

  @override
  String settingsReanalyseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '앱이 $count곡 모두 다시 듣고 스타일, 언어, 분위기, 악기, 템포, 키를 새로 추측해요.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseFactTime => '시간이 좀 걸려요';

  @override
  String get settingsReanalyseFactTimeText => '곡마다 듣기 때문에 라이브러리가 클수록 오래 걸려요';

  @override
  String get settingsReanalyseFactBackground => '백그라운드에서 실행돼요';

  @override
  String get settingsReanalyseFactBackgroundText => '계속 음악을 들을 수 있어요.';

  @override
  String get settingsReanalyseFactBackgroundCharging =>
      '선택한 대로 휴대전화를 충전할 때만 실행돼요. 계속 음악을 들을 수 있어요.';

  @override
  String get settingsReanalyseFactFixes => '직접 고친 내용은 유지돼요';

  @override
  String settingsReanalyseFactFixesText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '직접 태그를 바꾼 $count곡은 내 답을 유지해요. 새로 분석해도 고친 내용을 덮어쓰지 않아요.',
      zero: '직접 바꾼 태그는 절대 덮어쓰지 않아요.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseCancel => '취소';

  @override
  String get settingsReanalyseConfirm => '다시 분석';

  @override
  String get settingsReanalyseStarted => '다시 분석을 시작했어요. 백그라운드에서 실행돼요.';

  @override
  String get settingsReanalyseStop => '취소';

  @override
  String get settingsReanalyseStopped => '다시 분석을 중지했어요. 아직 처리하지 않은 곡은 기존 태그를 유지해요.';

  @override
  String get settingsThemeAmoled => 'AMOLED 블랙';

  @override
  String get settingsThemeSheetSubtitle => '앱 전체의 색상이 바뀌어요.';

  @override
  String get settingsThemeDone => '완료';

  @override
  String get settingsThemeSystemNoteNowDark => '휴대전화에 맞춰 라이트 또는 다크. 현재: 다크.';

  @override
  String get settingsThemeSystemNoteNowLight => '휴대전화에 맞춰 라이트 또는 다크. 현재: 라이트.';

  @override
  String get settingsThemeSystemNowDark => '시스템 설정 따르기 · 현재 다크';

  @override
  String get settingsThemeSystemNowLight => '시스템 설정 따르기 · 현재 라이트';

  @override
  String get settingsAppLanguage => '앱 언어';

  @override
  String settingsAppLanguagePhone(String language) {
    return '휴대전화 언어($language)';
  }

  @override
  String get appLanguageOwnName => '한국어';

  @override
  String get appLanguagePhoneTitle => '휴대전화 언어';

  @override
  String appLanguagePhoneNote(String language) {
    return '$language, 휴대전화 설정 기준';
  }

  @override
  String get appLanguageSearchHint => '언어 찾기';

  @override
  String appLanguageNoMatch(String query) {
    return '“$query”에 맞는 언어가 없어요';
  }

  @override
  String get appLanguageNoMatchHint => 'German처럼 영어 이름으로 검색해 보세요.';

  @override
  String get settingsCreditInstruments => '악기 모델';

  @override
  String get settingsCreditInstrumentsText =>
      'Pablo Alonso(MTG)가 MTG-Jamendo 데이터셋으로 학습시킨 모델. CC BY-NC-SA 4.0';

  @override
  String get settingsLibrariesHeader => '라이브러리';

  @override
  String get settingsLicenceMit => 'MIT License';

  @override
  String get settingsLicenceBsd3 => 'BSD 3-Clause License';

  @override
  String get settingsLicencePublicDomain => '퍼블릭 도메인';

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
    return '새 재생목록 $number';
  }

  @override
  String get homeRecentlyPlayed => '최근 재생';

  @override
  String get homeRecentEmpty => '재생한 곡이 여기에 나타나요.';

  @override
  String get homeFavourites => '즐겨찾기';

  @override
  String get homeFavouritesEmpty => '곡의 하트를 누르면 여기에 담겨요.';

  @override
  String get homeMostPlayed => '이번 달에 가장 많이 들은 곡';

  @override
  String get homeMostPlayedEmpty => '며칠 듣고 나면 자주 들은 곡이 여기에 나타나요.';

  @override
  String get homeMostPlayedNoHistory => '듣기 시작하면 자주 들은 곡이 여기에 나타나요.';

  @override
  String homePlayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count회 재생');
    return '$_temp0';
  }

  @override
  String homePlaySong(String title) {
    return '$title 재생';
  }

  @override
  String get homeMoreLikeTitle => '들은 곡과 비슷한 음악';

  @override
  String homeMoreLikeSubtitle(String title) {
    return '$title과(와) 비슷한 소리';
  }

  @override
  String homeMixTitle(String mood, String names) {
    return '$mood · $names 외';
  }

  @override
  String homeMixTitleAllNamed(String mood, String names) {
    return '$mood · $names';
  }

  @override
  String homeMixSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0 · 소리로 선곡';
  }

  @override
  String get homeMixWhyLibrary => '라이브러리에서 소리로 골랐어요.';

  @override
  String homeMixWhyRecent(String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': '오늘 아침',
      'afternoon': '오늘 오후',
      'other': '오늘 저녁',
    });
    return '최근에 들은 곡과 비슷한 소리, $_temp0에 어울려요.';
  }

  @override
  String get homeMixWhyLateNight => '최근에 들은 곡에 이어 늦은 밤을 위한 차분한 믹스예요.';

  @override
  String homeSeeAllMixes(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '믹스 $count개 모두 보기');
    return '$_temp0';
  }

  @override
  String get homeHideRow => '이 줄 숨기기';

  @override
  String homeMixHidden(String title) {
    return '‘$title’을(를) 숨겼어요. 홈에 다시 나오지 않아요.';
  }

  @override
  String homeRowHidden(String title) {
    return '‘$title’ 숨김';
  }

  @override
  String homeCollapseRow(String title) {
    return '$title 접기';
  }

  @override
  String homeExpandRow(String title) {
    return '$title 펼치기';
  }

  @override
  String homeRowMoreFor(String title) {
    return '$title 더보기';
  }

  @override
  String get homeAccessLostTitle => '음악 액세스 권한이 꺼졌어요';

  @override
  String get homeAccessLostMessage => '보통 시스템 업데이트 후에 Android가 꺼요. 다시 켜기 전에는 곡을 재생하거나 찾을 수 없어요.';

  @override
  String get homeAccessTurnOn => '다시 켜기';

  @override
  String get homeNoMusicTitle => '이 휴대전화에서 음악을 찾지 못했어요';

  @override
  String get homeNoMusicMessage => '앱이 Music과 Download를 확인했어요. 거기에 곡을 넣거나 음악이 있는 폴더를 선택하세요.';

  @override
  String get homeChooseFolder => '음악 폴더 선택';

  @override
  String get homeScanAgain => '다시 스캔';

  @override
  String get homeLoadError => '홈을 불러오지 못했어요';

  @override
  String get homeTryAgain => '다시 시도';

  @override
  String homeMixWhyRecentStyle(String style, String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': '오늘 아침',
      'afternoon': '오늘 오후',
      'other': '오늘 저녁',
    });
    return '최근에 들은 $style 곡과 비슷한 소리, $_temp0에 어울려요.';
  }

  @override
  String homeMixWhyLateNightStyle(String style) {
    return '최근에 들은 $style 곡에 이어 늦은 밤을 위한 차분한 믹스예요.';
  }

  @override
  String get homeYourLibrary => '내 라이브러리';

  @override
  String get homeTileShuffleAll => '전체 셔플';

  @override
  String get homeTileFavouritesHint => '하트 누른 곡';

  @override
  String get homeTileFolders => '폴더';

  @override
  String homeTileFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '폴더 $count개');
    return '$_temp0';
  }

  @override
  String homeTileProgressionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '내 곡에 $count개',
      zero: '아직 없음',
    );
    return '$_temp0';
  }

  @override
  String get playlistsExportAll => '모든 재생목록 내보내기';

  @override
  String get playlistsNew => '새 재생목록';

  @override
  String get playlistsFavourites => '즐겨찾기';

  @override
  String get playlistsFavouritesHint => '좋아하는 곡 · 곡의 하트를 누르세요';

  @override
  String get playlistsNone => '아직 재생목록이 없어요. ‘새 재생목록’을 눌러 만드세요.';

  @override
  String playlistsRowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡',
      zero: '아직 곡 없음',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsAndLength(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0 · $length';
  }

  @override
  String playlistsMinutes(int minutes) {
    return '$minutes분';
  }

  @override
  String playlistsHoursMinutes(int hours, int minutes) {
    return '$hours시간 $minutes분';
  }

  @override
  String playlistsPlay(String name) {
    return '$name 재생';
  }

  @override
  String playlistsPlaying(String name) {
    return '‘$name’ 재생 중';
  }

  @override
  String playlistsNoSongsIn(String name) {
    return '‘$name’에 아직 곡이 없어요';
  }

  @override
  String get playlistsOpenMenu => '메뉴 열기';

  @override
  String get playlistsAddSongs => '곡 추가';

  @override
  String addSongsTitle(String name) {
    return '‘$name’에 곡 추가';
  }

  @override
  String addSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '지금 $count곡');
    return '$_temp0';
  }

  @override
  String get addSongsSearch => '내 곡 검색';

  @override
  String addSongsAlreadyIn(String artist) {
    return '$artist · 이미 있음';
  }

  @override
  String addSongsNone(String query) {
    return '“$query”에 맞는 곡이 없어요.';
  }

  @override
  String addSongsMore(int shown, int count) {
    return '$count곡 중 $shown곡을 표시 중이에요. 더 찾으려면 입력하세요.';
  }

  @override
  String addSongsDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '‘$name’에 $_temp0을 추가했어요';
  }

  @override
  String get addSongsPick => '추가할 곡 선택';

  @override
  String addSongsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡 추가');
    return '$_temp0';
  }

  @override
  String playlistsSongsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '여기에 $count곡');
    return '$_temp0';
  }

  @override
  String playlistsCountAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0 · 이미 있음';
  }

  @override
  String get playlistsRename => '이름 바꾸기';

  @override
  String get playlistsReorder => '순서 변경';

  @override
  String get playlistsSelectSongs => '곡 선택';

  @override
  String get playlistsShuffleOptions => '셔플 옵션';

  @override
  String get playlistsSortMyOrder => '내 순서';

  @override
  String get playlistsSortMyOrderHint => '곡을 길게 눌러 끌면 순서가 바뀌어요';

  @override
  String playlistsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total곡');
    return '$_temp0 중 $shown곡';
  }

  @override
  String smartShownOfSoFar(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total곡');
    return '지금까지 $_temp0 중 $shown곡';
  }

  @override
  String playlistsCountAndLength(String count, String length) {
    return '$count · $length';
  }

  @override
  String get smartNote => '내가 정한 규칙으로 만들어요. 알아서 업데이트돼요.';

  @override
  String get smartNoteAiTags => '내가 정한 규칙으로 만들어요. 직접 고친 내용을 반영한 AI 태그를 쓰며, 태그가 바뀌면 알아서 업데이트돼요.';

  @override
  String get playlistsExport => '내보내기';

  @override
  String get playlistsDelete => '삭제';

  @override
  String playlistsCreated(String name) {
    return '‘$name’을(를) 만들었어요';
  }

  @override
  String get playlistsOpen => '열기';

  @override
  String playlistsDeleted(String name) {
    return '재생목록 ‘$name’을(를) 삭제했어요';
  }

  @override
  String playlistsRenamed(String name) {
    return '‘$name’(으)로 이름을 바꿨어요';
  }

  @override
  String playlistsUndoNameTaken(String name) {
    return '실행취소할 수 없어요. 이제 다른 재생목록의 이름이 ‘$name’이에요.';
  }

  @override
  String playlistsRemoved(String title) {
    return '‘$title’ 삭제함';
  }

  @override
  String get playlistsDone => '완료';

  @override
  String get playlistsOrderSaved => '새 순서를 저장했어요';

  @override
  String playlistsSortedBy(String sort) {
    return '곡이 $sort순으로 정렬돼 있어요';
  }

  @override
  String get playlistsFilterIsOn => '필터가 켜져 있어요';

  @override
  String get playlistsUseMyOrder => '내 순서 사용';

  @override
  String playlistsDragMode(String songs, String name) {
    return '드래그 모드. $name의 $songs. 완료는 오른쪽 위에 있어요.';
  }

  @override
  String playlistsSongAt(String title, int place, int total) {
    return '$title, $total개 중 $place번째';
  }

  @override
  String playlistsSongPlace(int place, int total) {
    return '$total개 중 $place번째';
  }

  @override
  String get playlistsMoveSongs => '곡 이동';

  @override
  String get playlistsOrderUp => '위로 이동';

  @override
  String get playlistsOrderDown => '아래로 이동';

  @override
  String get playlistsRemoveFromPlaylist => '재생목록에서 삭제';

  @override
  String get playlistsEmptyTitle => '아직 곡이 없어요';

  @override
  String get playlistsEmptyText => '곡에서 ⋮ › 재생목록에 추가를 사용하세요.';

  @override
  String get playlistsGoToSongs => '내 곡으로 이동';

  @override
  String get playlistsFavouritesEmptyTitle => '아직 즐겨찾기가 없어요';

  @override
  String get playlistsFavouritesEmptyText => '곡의 하트를 누르면 여기에 담겨요.';

  @override
  String get playlistsLoadFailed => '재생목록을 불러오지 못했어요';

  @override
  String get playlistsTryAgain => '다시 시도';

  @override
  String get playlistsNameNewTitle => '새 재생목록';

  @override
  String get playlistsNameRenameTitle => '재생목록 이름 바꾸기';

  @override
  String get playlistsNameNewSubtitle => '처음에는 비어 있어요. 곡에서 ⋮ › 재생목록에 추가로 곡을 넣으세요.';

  @override
  String playlistsNameWithSongSubtitle(String title) {
    return '‘$title’이(가) 먼저 들어가요.';
  }

  @override
  String get playlistsNameField => '이름';

  @override
  String get playlistsNameEmpty => '먼저 이름을 입력하세요.';

  @override
  String playlistsNameTaken(String name) {
    return '‘$name’ 재생목록이 이미 있어요.';
  }

  @override
  String get playlistsCancel => '취소';

  @override
  String get playlistsCreate => '만들기';

  @override
  String get playlistsAddTitle => '재생목록에 추가';

  @override
  String get playlistsAddNewHint => '이름을 정하면 이 곡이 먼저 들어가요';

  @override
  String playlistsRemovedSongsFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '‘$name’에서 $_temp0을 삭제했어요';
  }

  @override
  String get smartSectionTitle => '스마트 재생목록';

  @override
  String get smartSectionSubtitle => '내가 정한 규칙으로 만들어요.';

  @override
  String get smartNew => '새 스마트 재생목록';

  @override
  String get smartNewHint => '‘언어: 일본어’ 같은 규칙을 고르세요';

  @override
  String get smartNewHintAiOff => '‘평점: 별 4개 이상’ 같은 규칙을 고르세요';

  @override
  String get smartNeedsAi => 'AI 기능이 필요해요. 설정에서 꺼져 있어요.';

  @override
  String get smartNeedsAiTitle => '이 재생목록에는 AI 기능이 필요해요';

  @override
  String smartNewNumbered(int number) {
    return '새 스마트 재생목록 $number';
  }

  @override
  String smartCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡',
      zero: '맞는 곡 없음',
    );
    return '$_temp0';
  }

  @override
  String smartCardCountSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '지금까지 $count곡',
      zero: '지금까지 맞는 곡 없음',
    );
    return '$_temp0';
  }

  @override
  String get smartRulesJoin => ' · ';

  @override
  String get smartValuesAnd => ' 및 ';

  @override
  String get smartValuesOr => ' 또는 ';

  @override
  String smartFieldName(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '스타일',
      'mood': '분위기',
      'energy': '에너지',
      'instrument': '악기',
      'bpm': '템포(BPM)',
      'key': '키',
      'vocals': '보컬',
      'language': '언어',
      'artist': '아티스트',
      'album': '앨범',
      'folder': '폴더',
      'progression': '코드 진행',
      'year': '발매 연도',
      'length': '길이',
      'plays': '재생 횟수',
      'liked': '즐겨찾기',
      'other': '평점',
    });
    return '$_temp0';
  }

  @override
  String smartFieldWord(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '스타일',
      'mood': '분위기',
      'energy': '에너지',
      'instrument': '악기',
      'bpm': 'BPM',
      'key': '키',
      'vocals': '보컬',
      'language': '언어',
      'artist': '아티스트',
      'album': '앨범',
      'folder': '폴더',
      'progression': '코드 진행',
      'year': '연도',
      'length': '길이',
      'plays': '재생',
      'liked': '즐겨찾기',
      'other': '평점',
    });
    return '$_temp0';
  }

  @override
  String smartOpWord(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'is': '일치',
      'isNot': '제외',
      'has': '포함',
      'hasNo': '미포함',
      'isIn': '해당',
      'isNotIn': '해당 안 됨',
      'below': '미만',
      'orMore': '이상',
      'between': '범위',
      'before': '이전',
      'from': '이후',
      'moreThan': '초과',
      'longerThan': '초과',
      'shorterThan': '미만',
      'other': '미만',
    });
    return '$_temp0';
  }

  @override
  String smartOpChip(String field, String op) {
    return '$field $op';
  }

  @override
  String smartRule(String name, String op, String value) {
    return '$name: $value $op';
  }

  @override
  String smartRuleWithoutName(String op, String value) {
    return '$value $op';
  }

  @override
  String smartRuleWithoutOp(String name, String value) {
    return '$name: $value';
  }

  @override
  String smartFieldSub(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'K-pop, Baroque 등',
      'mood': '편안함, 행복함, 슬픔, 격렬함, 파티, 어쿠스틱',
      'energy': '차분함, 안정적, 활기참',
      'instrument': '피아노, 신스, 드럼, 기타, 바이올린',
      'bpm': '100 미만, 120 이상 등',
      'key': 'C 장조 등',
      'vocals': '노래 있음 또는 연주곡',
      'language': '일본어 같은 노래 언어',
      'artist': '아티스트 한 명 이상',
      'album': '앨범 한 개 이상',
      'folder': '파일이 있는 위치',
      'progression': '1-5-6-4 · Axis 진행 등',
      'year': '2015년 이후 등',
      'length': '5:00 미만 등',
      'plays': '10회 초과 등',
      'liked': '좋아요 여부',
      'other': '별 4개 이상 등',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValue(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {'calm': '차분함', 'steady': '안정적', 'other': '활기참'});
    return '$_temp0';
  }

  @override
  String smartEnergyValueLower(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {'calm': '차분함', 'steady': '안정적', 'other': '활기참'});
    return '$_temp0';
  }

  @override
  String get smartVocalsYes => '예, 노래 있음';

  @override
  String get smartVocalsNo => '아니요, 연주곡';

  @override
  String get smartLikedYes => '좋아요 함';

  @override
  String get smartLikedNo => '좋아요 안 함';

  @override
  String get smartYes => '예';

  @override
  String get smartNo => '아니요';

  @override
  String smartRatingValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '별 5개',
      'fourOrMore': '별 4개 이상',
      'threeOrMore': '별 3개 이상',
      'twoOrMore': '별 2개 이상',
      'rated': '평점 있음',
      'other': '평점 없음',
    });
    return '$_temp0';
  }

  @override
  String smartRatingRuleValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '별 5개',
      'fourOrMore': '별 4개 이상',
      'threeOrMore': '별 3개 이상',
      'twoOrMore': '별 2개 이상',
      'rated': '있음',
      'other': '없음',
    });
    return '$_temp0';
  }

  @override
  String get smartTopFolder => 'Music (최상위 폴더)';

  @override
  String smartTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count회');
    return '$_temp0';
  }

  @override
  String smartBetweenValue(int from, int to) {
    return '$from~$to';
  }

  @override
  String smartOrMoreValue(int number) {
    return '$number 이상';
  }

  @override
  String smartLengthRange(String from, String to) {
    return '$from~$to';
  }

  @override
  String get smartLengthAny => '모든 길이';

  @override
  String smartLengthAndMore(String time) {
    return '$time+';
  }

  @override
  String get smartLengthNoShortest => '최소 길이 없음';

  @override
  String get smartLengthNoLongest => '최대 길이 없음';

  @override
  String smartSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours시간');
    return '$_temp0';
  }

  @override
  String smartSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes분');
    return '$_temp0';
  }

  @override
  String smartSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$seconds초');
    return '$_temp0';
  }

  @override
  String get smartEditRules => '규칙 편집';

  @override
  String get smartRename => '이름 바꾸기';

  @override
  String get smartDelete => '삭제';

  @override
  String get smartEmptyTitle => '지금은 맞는 곡이 없어요';

  @override
  String get smartEmptyText => '곡이 더 들어오도록 규칙을 바꾸세요.';

  @override
  String get smartAnalysisRunning => '아직 분석 중이라 나중에 더 많은 곡이 맞을 수 있어요.';

  @override
  String get smartBuilderEditTitle => '규칙 편집';

  @override
  String get smartAiOffNote => 'AI 기능이 꺼져 있어 스타일, 분위기, 악기, 템포, 키, 보컬, 언어 규칙은 추가하거나 바꿀 수 없어요.';

  @override
  String get smartRulesHeading => '모든 규칙에 맞는 곡';

  @override
  String get smartAiTag => 'AI 태그';

  @override
  String get smartRuleOff => 'AI 기능이 꺼져 있으면 바꿀 수 없어요';

  @override
  String smartChangeRule(String rule) {
    return '규칙 변경: $rule';
  }

  @override
  String smartRemoveRule(String rule) {
    return '규칙 삭제: $rule';
  }

  @override
  String smartRuleRemoved(String rule) {
    return '‘$rule’ 삭제함';
  }

  @override
  String smartNoRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '아직 규칙이 없어 $count곡 모두 맞아요. 규칙을 추가해 좁혀 보세요.',
      zero: '아직 규칙이 없어요. 규칙을 추가해 곡을 고르세요.',
    );
    return '$_temp0';
  }

  @override
  String get smartAddRule => '규칙 추가';

  @override
  String get smartNone => '0';

  @override
  String smartPreviewMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '곡이 맞아요');
    return '$_temp0';
  }

  @override
  String smartPreviewMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '곡이 지금까지 맞아요');
    return '$_temp0';
  }

  @override
  String smartPreviewMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '…외 $count곡');
    return '$_temp0';
  }

  @override
  String get smartNoMatchTitle => '맞는 곡이 없어요';

  @override
  String get smartNoMatchText => '규칙을 삭제하거나 한 규칙에서 값을 더 고르세요.';

  @override
  String get smartNoMusicTitle => '라이브러리에 아직 음악이 없어요';

  @override
  String get smartNoMusicText => '앱이 음악을 찾으면 규칙에 맞는 곡이 여기에 나타나요.';

  @override
  String get smartNoMatchTextSoFar => '아직 분석 중이라 나중에 더 많은 곡이 맞을 수 있어요. 규칙을 삭제하거나 한 규칙에서 값을 더 고르세요.';

  @override
  String get smartSave => '저장';

  @override
  String get smartSaveChanges => '변경사항 저장';

  @override
  String get smartNeedRule => '먼저 규칙을 하나 이상 추가하세요';

  @override
  String smartSavedNew(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '‘$name’ 저장함 · $_temp0';
  }

  @override
  String smartSaved(String name) {
    return '‘$name’ 저장함';
  }

  @override
  String get smartOpen => '열기';

  @override
  String get smartAddRuleSubtitle => '곡이 모든 규칙에 맞아야 해요.';

  @override
  String get smartGroupAi => 'AI 태그';

  @override
  String get smartGroupChords => '코드 기반';

  @override
  String get smartGroupFiles => '내 파일과 청취 기록';

  @override
  String get smartAiOffGroupNote => 'AI 기능이 꺼져 있어요. 이 규칙을 쓰려면 설정에서 켜세요.';

  @override
  String get smartFieldInUse => '사용 중 · 눌러서 변경';

  @override
  String get smartFieldOffAi => 'AI 기능이 꺼져 있으면 사용할 수 없음';

  @override
  String get smartFromFiles => '음악 파일에서 가져왔어요.';

  @override
  String smartHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'mood': '한 곡에 행복함과 파티처럼 여러 분위기가 있을 수 있어요.',
      'energy': '댄서빌리티와 분위기를 바탕으로 차분함에서 활기참까지 매겨요.',
      'language': '노래 언어예요. AI가 확신할 때만 표시돼요.',
      'folder': '하위 폴더의 곡도 포함돼요.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String smartHintBpm(int mediumFrom, int fastFrom) {
    return '분당 박자 수예요. $mediumFrom 미만이면 느림, $fastFrom 이상이면 빠름이에요.';
  }

  @override
  String smartYearHint(int withYear, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡 중 $withYear곡');
    return '$_temp0의 태그에 연도가 있어요. 나머지는 절대 맞지 않아요.';
  }

  @override
  String get smartNoPlays => '아직 재생 기록이 없어요. 처음 재생할 때부터 집계해요.';

  @override
  String smartSearchValues(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '스타일 검색',
      'key': '키 검색',
      'language': '언어 검색',
      'artist': '아티스트 검색',
      'album': '앨범 검색',
      'other': '폴더 검색',
    });
    return '$_temp0';
  }

  @override
  String smartMoreValues(int count) {
    return '$count개 더 있어요. 입력해서 찾으세요.';
  }

  @override
  String smartNoValues(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'ai': '아직 내 곡에서 감지된 것이 없어요.',
      'other': '아직 내 곡에 없어요.',
    });
    return '$_temp0';
  }

  @override
  String smartNothingCalled(String query) {
    return '“$query”(이)라는 항목이 없어요.';
  }

  @override
  String smartValueSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0';
  }

  @override
  String smartValueGroupSongs(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$group · $_temp0';
  }

  @override
  String smartNumberLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'bpm': 'BPM', 'plays': '횟수', 'other': '연도'});
    return '$_temp0';
  }

  @override
  String get smartFrom => '시작';

  @override
  String get smartTo => '끝';

  @override
  String get smartAnd => '~';

  @override
  String smartLiveMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '곡이 이 규칙에 맞아요');
    return '$_temp0';
  }

  @override
  String smartLiveMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '곡이 지금까지 이 규칙에 맞아요');
    return '$_temp0';
  }

  @override
  String get smartPickOneToCount => '하나 이상 고르면 맞는 곡 수를 볼 수 있어요';

  @override
  String get smartPickNumberToCount => '숫자를 고르면 맞는 곡 수를 볼 수 있어요';

  @override
  String get smartPickLengthToCount => '손잡이를 움직이면 맞는 곡 수를 볼 수 있어요';

  @override
  String get smartCancel => '취소';

  @override
  String get smartAddRuleButton => '규칙 추가';

  @override
  String get smartDone => '완료';

  @override
  String get smartSongsWith => '곡의 분위기';

  @override
  String get smartAnyOfThese => '다음 중 하나';

  @override
  String get smartAllOfThese => '다음 모두';

  @override
  String get smartHowItMatches => '일치 방식';

  @override
  String get exportPlaylistTitle => '재생목록 내보내기';

  @override
  String get exportAllTitle => '모든 재생목록 내보내기';

  @override
  String exportPlaylistSubtitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '‘$name’ · $_temp0';
  }

  @override
  String exportAllSubtitle(int playlistCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '재생목록 $playlistCount개',
    );
    String _temp1 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount곡');
    return '$_temp0, $_temp1. 재생목록마다 파일 하나씩.';
  }

  @override
  String get exportWhoOpens => '누가 파일을 열까요?';

  @override
  String get exportForPhone => '이 휴대전화의 다른 앱용';

  @override
  String get exportForPhoneHint => '각 곡의 휴대전화 내 전체 경로를 적어요';

  @override
  String get exportForComputer => '컴퓨터용';

  @override
  String get exportForComputerHint => 'Music 폴더를 통째로 복사하면 작동해요';

  @override
  String get exportFileLooks => '파일 모양';

  @override
  String get exportFirstFile => '첫 번째 파일';

  @override
  String exportMoreSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '…외 $_temp0';
  }

  @override
  String get exportFileNameSeparator => ' · ';

  @override
  String get exportSaveTo => '저장 위치';

  @override
  String get exportChange => '변경';

  @override
  String exportChangeFolder(String folder) {
    return '폴더 변경, 현재 $folder';
  }

  @override
  String get exportUtf8Note => 'M3U8 텍스트로 저장해서 일본어와 한국어 곡 이름이 깨지지 않아요.';

  @override
  String get exportShare => '공유';

  @override
  String get exportSave => '저장';

  @override
  String exportSaved(String name, int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '‘$name’($_temp0)을(를) $folder에 내보냈어요';
  }

  @override
  String exportSavedAll(int playlistCount, int songCount, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '재생목록 $playlistCount개',
    );
    String _temp1 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount곡');
    return '$_temp0($_temp1)를 $folder에 내보냈어요';
  }

  @override
  String get exportFailed => '파일을 저장하지 못했어요. 다시 시도하세요.';

  @override
  String get exportLoadFailed => '내보낼 곡을 불러오지 못했어요.';

  @override
  String get exportNothing => '내보낼 곡이 없어요.';

  @override
  String get exportFallbackFileName => '재생목록';

  @override
  String exportSnapshotNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '지금 담긴 $_temp0을 저장해요. 파일은 나중에 바뀌지 않아요.';
  }

  @override
  String get exportSnapshotNoteAll => '스마트 재생목록은 지금 담긴 곡을 저장해요. 파일은 나중에 바뀌지 않아요.';

  @override
  String exportChoiceTitle(String name) {
    return '‘$name’ 내보내기';
  }

  @override
  String exportChoiceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0. 무엇을 저장할까요?';
  }

  @override
  String get exportChoiceFile => '재생목록 파일만';

  @override
  String get exportChoiceFileHint => '작은 .m3u8 파일이에요. 곡은 제자리에 그대로 있어요.';

  @override
  String get exportChoiceZip => '재생목록과 곡';

  @override
  String exportChoiceZipHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '곡 파일 $count개');
    return '재생목록 파일과 $_temp0를 담은 .zip 하나';
  }

  @override
  String exportChoiceZipHintSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '곡 파일 $count개');
    return '재생목록 파일과 $_temp0를 담은 .zip 하나 · $size';
  }

  @override
  String exportChoiceSnapshot(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '지금 담긴 $_temp0을 저장해요.';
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
    return '‘$file’ 저장';
  }

  @override
  String exportZipSubtitle(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '파일 $count개');
    return '$_temp0 · $size';
  }

  @override
  String get exportZipInside => '.zip 안의 파일';

  @override
  String exportZipMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '곡 파일 $count개');
    return '…외 $_temp0';
  }

  @override
  String get exportZipNote => '재생목록 파일이 옆에 있는 곡을 가리키므로 .zip을 어디에 풀어도 작동해요.';

  @override
  String get exportZipDownload => 'Download';

  @override
  String get exportCancel => '취소';

  @override
  String exportZipSaving(String done, String total) {
    return '저장 중… $total 중 $done';
  }

  @override
  String exportZipSaved(String file, String folder) {
    return '‘$file’을(를) $folder에 저장했어요';
  }

  @override
  String get exportZipStopped => '내보내기를 중지했어요. 저장된 것이 없어요.';

  @override
  String exportZipLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '곡 파일 $count개를 읽을 수 없어 제외해요.',
    );
    return '$_temp0';
  }

  @override
  String exportZipNoSpace(String size) {
    return '$size만큼의 공간이 부족해요. 저장된 것이 없어요.';
  }

  @override
  String exportZipTooLarge(String size) {
    return '이 저장공간은 $size 크기의 파일을 담을 수 없어요. 저장된 것이 없어요.';
  }

  @override
  String exportZipSongUnreadable(String file) {
    return '‘$file’을(를) 읽지 못했어요. 저장된 것이 없어요.';
  }

  @override
  String get exportZipFolderGone => '이 폴더에 저장하지 못했어요. 저장된 것이 없어요.';

  @override
  String get exportZipFailed => '.zip을 저장하지 못했어요. 저장된 것이 없어요.';

  @override
  String exportZipInterrupted(String file) {
    return '‘$file’ 저장이 끝나기 전에 앱이 종료됐어요. 다시 내보내세요.';
  }

  @override
  String get searchFieldLabel => '곡, 아티스트, 앨범, 재생목록, 가사 검색';

  @override
  String get searchFieldHint => '곡, 아티스트, 앨범, 가사';

  @override
  String get searchClearField => '검색어 지우기';

  @override
  String get searchRecent => '최근 검색';

  @override
  String get searchClear => '지우기';

  @override
  String get searchRecentEmpty => '검색한 내용이 여기에 나타나요. 이 휴대전화에만 남아요.';

  @override
  String searchRemoveRecent(String query) {
    return '최근 검색에서 $query 삭제';
  }

  @override
  String get searchRecentCleared => '최근 검색을 지웠어요';

  @override
  String get searchBrowseBy => '둘러보기';

  @override
  String get searchBrowseStyles => '스타일';

  @override
  String get searchBrowseLanguages => '노래 언어';

  @override
  String searchChipLabel(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$label, $_temp0';
  }

  @override
  String get searchGroupSongs => '곡';

  @override
  String get searchGroupArtists => '아티스트';

  @override
  String get searchGroupAlbums => '앨범';

  @override
  String get searchGroupPlaylists => '재생목록';

  @override
  String get searchSeeAll => '모두 보기';

  @override
  String get searchShowLess => '간략히 보기';

  @override
  String searchArtistAndAlbum(String artist, String album) {
    return '$artist · $album';
  }

  @override
  String searchNoResults(String query) {
    return '“$query”에 대한 결과가 없어요';
  }

  @override
  String get searchNoResultsHint => '맞춤법을 확인하거나, 단어를 줄이거나, 아티스트 이름이나 가사 한 줄로 검색해 보세요.';

  @override
  String get searchClearSearch => '검색어 지우기';

  @override
  String get searchLoadFailed => '검색할 라이브러리를 불러오지 못했어요';

  @override
  String searchArtistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '아티스트 · $_temp0';
  }

  @override
  String searchAlbumRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '앨범 · $_temp0';
  }

  @override
  String searchFavouritesRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡',
      zero: '하트 누른 곡',
    );
    return '재생목록 · $_temp0';
  }

  @override
  String searchPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡',
      zero: '아직 곡 없음',
    );
    return '재생목록 · $_temp0';
  }

  @override
  String searchSmartPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '스마트 재생목록 · $_temp0';
  }

  @override
  String searchSoundMixRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '사운드 믹스 · $_temp0';
  }

  @override
  String get searchBrowseNoteAnalysing => '지금까지 분석한 곡만 셌어요.';

  @override
  String get searchBrowseHoldHint => '언어를 길게 누르면 숨겨져요.';

  @override
  String searchHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '‘$label’을(를) 숨겼어요. $_temp0은 그대로 있어요.';
  }

  @override
  String get searchVocals => '보컬';

  @override
  String get searchInstrumental => '연주곡';

  @override
  String get searchClearBlocks => '모두 지우기';

  @override
  String searchJoin(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {'and': '및', 'other': '또는'});
    return '$_temp0';
  }

  @override
  String searchJoinLabel(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {
      'and': '‘및’으로 연결됨. ‘또는’으로 바꾸기',
      'other': '‘또는’으로 연결됨. ‘및’으로 바꾸기',
    });
    return '$_temp0';
  }

  @override
  String searchBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': '스타일',
      'language': '언어',
      'voice': '보컬 유무',
      'mood': '분위기',
      'other': '악기',
    });
    return '$_temp0';
  }

  @override
  String searchRemoveBlock(String label, String kind) {
    return '검색에서 $label($kind) 삭제';
  }

  @override
  String searchPhraseLanguage(String language) {
    return '$language로 부른';
  }

  @override
  String get searchPhraseVocals => '보컬이 있는';

  @override
  String get searchPhraseInstrumental => '연주만 있는';

  @override
  String searchPhraseMood(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': '편안한',
      'happy': '행복한',
      'sad': '슬픈',
      'aggressive': '격렬한',
      'party': '파티에 어울리는',
      'other': '어쿠스틱',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseMoodFeel(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': '편안한 느낌',
      'happy': '행복한 느낌',
      'sad': '슬픈 느낌',
      'aggressive': '격렬한 느낌',
      'party': '파티 느낌',
      'other': '어쿠스틱 느낌',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseWithFeel(String feel) {
    return '$feel의';
  }

  @override
  String searchPhraseInstrument(String instrument) {
    return '$instrument 연주가 있는';
  }

  @override
  String searchWordsOr(String left, String right) {
    return '$left 또는 $right';
  }

  @override
  String searchWordsAnd(String left, String right) {
    return '$left, $right';
  }

  @override
  String searchWordsGroup(String words) {
    return '($words)';
  }

  @override
  String searchWordsEitherThenAll(String either, String rest) {
    return '$either, 그리고 $rest';
  }

  @override
  String searchSentenceThatAre(String words) {
    return '$words 곡';
  }

  @override
  String searchSentence(String words) {
    return '$words 곡';
  }

  @override
  String searchSentenceWithText(String sentence, String text) {
    return '$sentence 중 “$text” 일치';
  }

  @override
  String searchSentenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '· $_temp0';
  }

  @override
  String searchPlayingFromText(String text) {
    return '“$text” 검색';
  }

  @override
  String searchPlayingFromBlocks(String blocks) {
    return '검색: $blocks';
  }

  @override
  String searchPlayingFromTextAndBlocks(String text, String blocks) {
    return '“$text” 검색 · $blocks';
  }

  @override
  String searchOpenLabelPage(String label) {
    return '$label 페이지 열기';
  }

  @override
  String get searchAddToSearch => '검색에 추가:';

  @override
  String searchSuggestionMeta(String kind, int count) {
    return '· $kind · $count';
  }

  @override
  String searchSuggestionLabel(String label, String kind, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '검색에 $label, $kind, $_temp0 추가';
  }

  @override
  String searchBlocksNoMatch(String blocks) {
    return '$blocks에 맞는 곡이 없어요';
  }

  @override
  String searchBlocksNoMatchWithText(String blocks, String text) {
    return '$blocks 및 “$text”에 맞는 곡이 없어요';
  }

  @override
  String get searchBlocksNoMatchHintMany => '위의 블록을 삭제하거나 ‘또는’으로 연결하세요.';

  @override
  String get searchBlocksNoMatchHintOne => '다른 단어를 입력하거나 위의 블록을 삭제해 보세요.';

  @override
  String get searchSwitchToOr => '‘또는’으로 바꾸기';

  @override
  String searchFilterName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'voice': '보컬 유무',
      'style': '스타일',
      'language': '언어',
      'mood': '분위기',
      'other': '악기',
    });
    return '$_temp0';
  }

  @override
  String searchFilterPicked(String name, int count) {
    return '$name, $count개 선택됨';
  }

  @override
  String get searchPickerFindStyle => '스타일 찾기';

  @override
  String get searchPickerFindInstrument => '악기 찾기';

  @override
  String get searchPickerHint => '눌러서 추가하세요. 고른 항목을 누르면 빠져요.';

  @override
  String get searchPickerFieldLabel => '추가할 라벨 찾기';

  @override
  String searchPickerStylesCapped(int shown, int total) {
    return '$total개 스타일 중 가장 많은 $shown개를 표시 중이에요. 나머지는 입력해서 찾으세요.';
  }

  @override
  String get searchPickerKeepTyping => '더 보려면 계속 입력하세요.';

  @override
  String searchPickerNone(String query) {
    return '“$query”(으)로 시작하는 라벨이 없어요';
  }

  @override
  String get searchPickerNoneHint => '내 곡에 있는 라벨만 표시돼요.';

  @override
  String get searchPickerNotAnalysed => '곡을 분석하면 라벨이 여기에 나타나요.';

  @override
  String searchPickerShowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡 보기');
    return '$_temp0';
  }

  @override
  String get searchPickerDone => '완료';

  @override
  String get nowPlayingPlayingFrom => '재생 위치';

  @override
  String get nowPlayingClose => '지금 재생 중 닫기';

  @override
  String get nowPlayingNothing => '재생 중인 곡이 없어요';

  @override
  String get nowPlayingAddFavourite => '즐겨찾기에 추가';

  @override
  String get nowPlayingRemoveFavourite => '즐겨찾기에서 삭제';

  @override
  String get nowPlayingAddedToFavourites => '즐겨찾기에 추가했어요';

  @override
  String get nowPlayingRemovedFromFavourites => '즐겨찾기에서 삭제했어요';

  @override
  String get nowPlayingRepeatOff => '반복 끔';

  @override
  String get nowPlayingRepeatAll => '전체 반복';

  @override
  String get nowPlayingRepeatOne => '이 곡 반복';

  @override
  String get aiTagOpenHint => '곡 정보 열기';

  @override
  String get nowPlayingSeek => '곡 내 위치';

  @override
  String nowPlayingSeekValue(String position, String duration) {
    return '$duration 중 $position';
  }

  @override
  String get nowPlayingMoreLikeThis => '비슷한 곡';

  @override
  String get nowPlayingSongInfo => '곡 정보';

  @override
  String get nowPlayingQueue => '대기열';

  @override
  String nowPlayingMoreLikeSubtitle(String title) {
    return '$title과(와) 비슷한 소리의 라이브러리 곡이에요.';
  }

  @override
  String get nowPlayingVeryClose => '매우 비슷함';

  @override
  String get nowPlayingCloseMatch => '비슷함';

  @override
  String get nowPlayingLooselySimilar => '약간 비슷함';

  @override
  String get nowPlayingMoreLikeNone => '이 곡과 비슷한 소리의 곡이 라이브러리에 아직 없어요.';

  @override
  String get nowPlayingMoreLikeError => '비슷한 곡을 찾지 못했어요. 나중에 다시 시도하세요.';

  @override
  String get nowPlayingPlayTheseNext => '이 곡들을 다음에 재생';

  @override
  String nowPlayingUpNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '다음 곡: 이런 소리의 $_temp0';
  }

  @override
  String nowPlayingPlaySong(String title) {
    return '$title 재생';
  }

  @override
  String nowPlayingSongInfoSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get nowPlayingRatingLabel => '내 평점 · 선택 사항';

  @override
  String nowPlayingRateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(stars, locale: localeName, other: '별 $stars개');
    return '$_temp0';
  }

  @override
  String get nowPlayingRatingNote => '평점은 재생목록의 필터로 쓸 수 있어요.';

  @override
  String get nowPlayingRatingNoteRated => '같은 별을 다시 누르면 지워져요. 평점은 재생목록의 필터로 쓸 수 있어요.';

  @override
  String get nowPlayingTagsLabel => '태그';

  @override
  String get nowPlayingNotAnalysed => '아직 분석 안 됨';

  @override
  String get nowPlayingCantAnalyse => '분석할 수 없음';

  @override
  String get nowPlayingStyleLabel => '스타일';

  @override
  String get nowPlayingVoiceLabel => '보컬 유무';

  @override
  String get nowPlayingLanguageLabel => '언어';

  @override
  String get nowPlayingTempoLabel => '템포';

  @override
  String get nowPlayingKeyLabel => '키';

  @override
  String get nowPlayingMoodLabel => '분위기';

  @override
  String get nowPlayingEnergyLabel => '에너지';

  @override
  String get nowPlayingHintSure => '꽤 확실함';

  @override
  String get nowPlayingHintMaybe => '확실하지 않음, 대략적인 추측';

  @override
  String get nowPlayingHintUnsure => '너무 불확실해 이름을 정할 수 없음';

  @override
  String get nowPlayingFixedByYou => '직접 수정함';

  @override
  String get nowPlayingVocals => '보컬';

  @override
  String get nowPlayingInstrumental => '연주곡';

  @override
  String get nowPlayingLanguageUnsure => '불확실';

  @override
  String nowPlayingLanguageMaybe(String language) {
    return '아마도 $language, 너무 불확실해 표시하지 않음';
  }

  @override
  String get nowPlayingNoSinging => '노래 없음';

  @override
  String nowPlayingTempo(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {'slow': '느림', 'medium': '보통', 'other': '빠름'});
    return '$bpm BPM ($_temp0)';
  }

  @override
  String get nowPlayingEnergyCalm => '차분함';

  @override
  String get nowPlayingEnergyEnergetic => '활기참';

  @override
  String get nowPlayingFile => '파일';

  @override
  String get nowPlayingLength => '길이';

  @override
  String get nowPlayingMenuLabel => '옵션 더보기';

  @override
  String get nowPlayingAdd => '추가';

  @override
  String get nowPlayingAddLabel => '재생목록에 추가';

  @override
  String get sleepTimerTitle => '취침 타이머';

  @override
  String get sleepTimerMenuOn => '취침 타이머 · 켜짐';

  @override
  String get sleepTimerSubtitle => '음악이 서서히 작아지며 멈춰요.';

  @override
  String sleepTimerMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes분');
    return '$_temp0';
  }

  @override
  String get sleepTimerOneHour => '1시간';

  @override
  String get sleepTimerEndOfSong => '이 곡이 끝날 때';

  @override
  String get sleepTimerTurnOff => '타이머 끄기';

  @override
  String sleepTimerStopsIn(String time) {
    return '$time 후 음악이 멈춰요';
  }

  @override
  String get sleepTimerStopsAfterSong => '이 곡이 끝나면 음악이 멈춰요';

  @override
  String get sleepTimerCancel => '취소';

  @override
  String get sleepTimerOff => '취침 타이머 끔';

  @override
  String libraryJoined(String first, String second) {
    return '$first · $second';
  }

  @override
  String libraryChipCount(String label, int count) {
    return '$label  $count';
  }

  @override
  String get queueTitle => '대기열';

  @override
  String get queueClose => '대기열 닫기';

  @override
  String get queueNowPlaying => '지금 재생 중';

  @override
  String queuePlayingFrom(String listName) {
    return '$listName에서 재생 중';
  }

  @override
  String get queueAddedByYou => '내가 추가한 곡';

  @override
  String queueAddedByYouCount(String songs) {
    return '$songs · 다음에 재생';
  }

  @override
  String get queueUpNext => '다음 곡';

  @override
  String queueThenFrom(String listName) {
    return '그다음은 $listName에서';
  }

  @override
  String queueMoreSongs(int hidden) {
    String _temp0 = intl.Intl.pluralLogic(hidden, locale: localeName, other: '$hidden곡 더 있음');
    return '$_temp0';
  }

  @override
  String queueShowMore(int count) {
    return '$count곡 더 보기';
  }

  @override
  String get queuePlayNext => '다음에 재생';

  @override
  String get queueRemove => '삭제';

  @override
  String queueRemoved(String title) {
    return '‘$title’ 삭제함';
  }

  @override
  String queuePlaysNext(String title) {
    return '‘$title’을(를) 다음에 재생해요';
  }

  @override
  String queuePlaysNextCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡을 다음에 재생해요');
    return '$_temp0';
  }

  @override
  String queueDragHandle(String title) {
    return '$title 순서 변경. 길게 눌러 끌어서 옮기세요.';
  }

  @override
  String get queueEmptyTitle => '다음 곡이 없어요';

  @override
  String get queueEmptyMessage => '이 곡이 끝나면 음악이 멈춰요.';

  @override
  String get queuePlayMoreLikeThis => '이런 곡 더 재생';

  @override
  String queueHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '이전 곡 $count개');
    return '$_temp0';
  }

  @override
  String get queueNoHistory => '이전 곡이 없어요';

  @override
  String queueHistoryShowingLast(int shown, int total) {
    return '$total개 중 마지막 $shown개 표시';
  }

  @override
  String queuePlaySong(String title) {
    return '$title 재생';
  }

  @override
  String get queueClear => '지우기';

  @override
  String queueCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '내가 추가한 $count곡을 지웠어요');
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
    String _temp0 = intl.Intl.selectLogic(word, {'calm': '차분함', 'steady': '안정적', 'other': '활기참'});
    return '$_temp0';
  }

  @override
  String tagFixTitle(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '스타일이 틀렸나요?',
      'language': '언어가 틀렸나요?',
      'vocals': '노래가 있나요, 연주곡인가요?',
      'bpm': '템포가 틀렸나요?',
      'longFile': '믹스인가요, 한 곡인가요?',
      'other': '키가 틀렸나요?',
    });
    return '$_temp0';
  }

  @override
  String tagFixSongLine(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get tagFixBackToSongInfo => '곡 정보로 돌아가기';

  @override
  String get aiTagMix => '여러 곡을 이은 믹스';

  @override
  String aiTagMixStyle(String style) {
    return '믹스 · $style';
  }

  @override
  String get songInfoLongFileLabel => '긴 파일';

  @override
  String get songInfoLongFileMix => '여러 곡을 이은 믹스';

  @override
  String get songInfoLongFileMixHint => '곡마다 템포와 키가 달라요';

  @override
  String get songInfoLongFileOnePiece => '한 곡';

  @override
  String get songInfoLongFileOnePieceHint => '자체 템포와 키가 있는 한 곡';

  @override
  String songInfoAppSaid(String value) {
    return '앱의 판단: $value';
  }

  @override
  String get songInfoMixValue => '믹스';

  @override
  String get songInfoMixChanges => '곡마다 바뀜';

  @override
  String get songInfoMixBlend => '믹스 전체를 섞은 값';

  @override
  String get songInfoMixBlendRough => '믹스 전체를 섞은 값, 대략적인 추측';

  @override
  String get songInfoMixLanguage => '믹스의 한 부분에서';

  @override
  String get tagFixAppGuessed => '앱의 추측';

  @override
  String tagFixLongMixNote(int minutes, String word) {
    return '$minutes분이 넘고 이름에 “$word”이(가) 있어요.';
  }

  @override
  String tagFixLongOnePieceNote(int minutes) {
    return '$minutes분이 넘지만 이름에 “mix” 같은 단어가 없어요.';
  }

  @override
  String get tagFixThisIsMix => '이건 믹스예요';

  @override
  String get tagFixThisIsMixDetail => '한 파일에 여러 곡이 있어요. 템포와 키는 ‘믹스’로 표시되고 템포와 키 필터에서 빠져요.';

  @override
  String get tagFixThisIsOnePiece => '이건 한 곡이에요';

  @override
  String get tagFixThisIsOnePieceDetail => '긴 곡이나 작품 하나예요. 자체 템포와 키를 표시해요.';

  @override
  String get tagFixMarkedMix => '믹스로 표시함';

  @override
  String get tagFixMarkedOnePiece => '한 곡으로 표시함';

  @override
  String get tagFixBackToApp => '앱의 추측으로 되돌리기';

  @override
  String get tagFixMixGuess => '믹스(곡마다 바뀜)';

  @override
  String tagFixMixHeardTempo(int minutes, int bpm) {
    return '가운데 $minutes분에서 $bpm BPM으로 들었어요.';
  }

  @override
  String tagFixMixHeardKey(int minutes, String key) {
    return '가운데 $minutes분에서 $key로 들었어요.';
  }

  @override
  String get tagFixAiGuessed => 'AI의 추측';

  @override
  String get tagFixPickRight => '맞는 답을 고르세요';

  @override
  String tagFixStyleGuessNote(int percent) {
    return '$percent% 이상인 추측마다 곡이 표시돼요.';
  }

  @override
  String tagFixPercent(int percent) {
    return '$percent%';
  }

  @override
  String tagFixLanguageSure(int percent) {
    return '$percent% 확실';
  }

  @override
  String tagFixLanguageTooUnsure(int percent) {
    return '$percent% 확실, 너무 불확실해 표시하지 않음';
  }

  @override
  String get tagFixNoSinging => '노래 없음';

  @override
  String get tagFixUnknown => '알 수 없음';

  @override
  String get tagFixHasSinging => '노래 있음';

  @override
  String get tagFixInstrumental => '연주곡';

  @override
  String tagFixTempoGuess(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {'slow': '느림', 'medium': '보통', 'other': '빠름'});
    return '템포 $bpm BPM ($_temp0)';
  }

  @override
  String tagFixKeyGuess(String key) {
    return '키: $key';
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
    String _temp0 = intl.Intl.selectLogic(scale, {'major': '장조', 'other': '단조'});
    return '$note $_temp0';
  }

  @override
  String tagFixSearchHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'K-pop처럼 스타일을 입력하세요',
      'other': 'Korean처럼 언어를 입력하세요',
    });
    return '$_temp0';
  }

  @override
  String tagFixSearchLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'style': '스타일 검색', 'other': '언어 검색'});
    return '$_temp0';
  }

  @override
  String tagFixAiGuessPercent(int percent) {
    return 'AI의 추측, $percent%';
  }

  @override
  String get tagFixTheAisGuess => 'AI의 추측';

  @override
  String get tagFixTheAppsGuess => '앱의 추측';

  @override
  String get tagFixKeepTyping => '더 보려면 계속 입력하세요.';

  @override
  String tagFixNoMatch(String field, String typed) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '“$typed”(으)로 시작하는 항목이 없어요. AI는 정해진 스타일 목록만 알아요.',
      'other': '“$typed”(으)로 시작하는 항목이 없어요. AI는 정해진 언어 목록만 알아요.',
    });
    return '$_temp0';
  }

  @override
  String get tagFixNoSingingChoice => '노래가 없어요';

  @override
  String get tagFixNoSingingChoiceDetail => '연주곡으로 표시하고 언어를 삭제해요';

  @override
  String tagFixAlsoRemovesLanguage(String language) {
    return '언어($language)도 삭제해요';
  }

  @override
  String get tagFixTempoSlower => '1 BPM 느리게';

  @override
  String get tagFixTempoFaster => '1 BPM 빠르게';

  @override
  String get tagFixTempoField => '템포(BPM)';

  @override
  String get tagFixBpm => 'BPM';

  @override
  String get tagFixTempoHelp => '템포 추측은 실제 속도의 절반이나 두 배인 경우가 많아요.';

  @override
  String tagFixHalfTempo(int bpm) {
    return '절반: $bpm BPM';
  }

  @override
  String tagFixDoubleTempo(int bpm) {
    return '두 배: $bpm BPM';
  }

  @override
  String get tagFixSaveTempo => '템포 저장';

  @override
  String get tagFixSaveKey => '키 저장';

  @override
  String get tagFixKeyNote => '으뜸음';

  @override
  String tagFixScale(String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': '장조', 'other': '단조'});
    return '$_temp0';
  }

  @override
  String get tagFixNone => '해당 없음 / 태그 안 함';

  @override
  String tagFixNoneDetail(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '곡이 어떤 스타일에도 표시되지 않아요',
      'language': '언어가 표시되지 않아요',
      'vocals': '보컬 유무가 표시되지 않아요',
      'bpm': '템포가 표시되지 않아요',
      'other': '키가 표시되지 않아요',
    });
    return '$_temp0';
  }

  @override
  String get tagFixStaysInApp => '수정한 내용은 이 앱에만 남아요. 음악 파일에는 기록되지 않아요.';

  @override
  String tagFixStyleSet(String style) {
    return '스타일을 $style(으)로 설정했어요';
  }

  @override
  String tagFixLanguageSet(String language) {
    return '언어를 $language(으)로 설정했어요';
  }

  @override
  String tagFixMoodSet(String mood) {
    return '분위기를 $mood(으)로 설정했어요';
  }

  @override
  String tagFixTempoSet(int bpm) {
    return '템포를 $bpm BPM으로 설정했어요';
  }

  @override
  String tagFixKeySet(String key) {
    return '키를 $key(으)로 설정했어요';
  }

  @override
  String tagFixTagRemoved(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '스타일 태그를 삭제했어요',
      'language': '언어를 삭제했어요',
      'vocals': '보컬 유무 태그를 삭제했어요',
      'bpm': '템포 태그를 삭제했어요',
      'other': '키 태그를 삭제했어요',
    });
    return '$_temp0';
  }

  @override
  String get tagFixMarkedInstrumental => '연주곡으로 표시함';

  @override
  String get tagFixMarkedInstrumentalLanguageToo => '연주곡으로 표시했어요. 언어도 삭제했어요.';

  @override
  String get tagFixMarkedSinging => '노래 있음으로 표시함';

  @override
  String tagFixAiSaid(String value) {
    return 'AI의 판단: $value';
  }

  @override
  String get tagFixBackToAi => 'AI의 추측으로 되돌리기';

  @override
  String get tagFixLoadError => '이 곡의 태그를 불러오지 못했어요.';

  @override
  String get tagFixSimilarTitle => '비슷한 곡도 고칠까요?';

  @override
  String tagFixSimilarLanguage(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '소리가 비슷한 $count곡에도 $language 태그가 있어요. 그 곡들에서 $language을(를) 삭제해요.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarVoice(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '소리가 비슷한 $count곡에도 $language 태그가 있어요. 그 곡들을 연주곡으로 표시하고 $language을(를) 삭제해요.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarStyle(int count, String style) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '소리가 비슷하고 같은 폴더에 있는 $count곡에도 $style 태그가 있어요. 그 곡들의 스타일 태그를 삭제해요.',
    );
    return '$_temp0';
  }

  @override
  String tagFixTaggedLanguage(String language, int percent) {
    return '$language 태그, $percent% 확실';
  }

  @override
  String tagFixTaggedStyle(String style) {
    return '$style 태그';
  }

  @override
  String get tagFixSimilarNote => '곡의 소리를 바탕으로 한 제안일 뿐이에요. 맞는 곡은 선택을 해제하세요.';

  @override
  String get tagFixNotNow => '나중에';

  @override
  String tagFixFixSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡 수정',
      zero: '수정 안 함',
    );
    return '$_temp0';
  }

  @override
  String tagFixFixedMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡 더 수정했어요');
    return '$_temp0';
  }

  @override
  String get queueAddedByYouBadge => '내가 추가';

  @override
  String get languageEn => '영어';

  @override
  String get languageZh => '중국어';

  @override
  String get languageDe => '독일어';

  @override
  String get languageEs => '스페인어';

  @override
  String get languageRu => '러시아어';

  @override
  String get languageKo => '한국어';

  @override
  String get languageFr => '프랑스어';

  @override
  String get languageJa => '일본어';

  @override
  String get languagePt => '포르투갈어';

  @override
  String get languageTr => '튀르키예어';

  @override
  String get languagePl => '폴란드어';

  @override
  String get languageCa => '카탈루냐어';

  @override
  String get languageNl => '네덜란드어';

  @override
  String get languageAr => '아랍어';

  @override
  String get languageSv => '스웨덴어';

  @override
  String get languageIt => '이탈리아어';

  @override
  String get languageId => '인도네시아어';

  @override
  String get languageHi => '힌디어';

  @override
  String get languageFi => '핀란드어';

  @override
  String get languageVi => '베트남어';

  @override
  String get languageHe => '히브리어';

  @override
  String get languageUk => '우크라이나어';

  @override
  String get languageEl => '그리스어';

  @override
  String get languageMs => '말레이어';

  @override
  String get languageCs => '체코어';

  @override
  String get languageRo => '루마니아어';

  @override
  String get languageDa => '덴마크어';

  @override
  String get languageHu => '헝가리어';

  @override
  String get languageTa => '타밀어';

  @override
  String get languageNo => '노르웨이어';

  @override
  String get languageTh => '태국어';

  @override
  String get languageUr => '우르두어';

  @override
  String get languageHr => '크로아티아어';

  @override
  String get languageBg => '불가리아어';

  @override
  String get languageLt => '리투아니아어';

  @override
  String get languageLa => '라틴어';

  @override
  String get languageMi => '마오리어';

  @override
  String get languageMl => '말라얄람어';

  @override
  String get languageCy => '웨일스어';

  @override
  String get languageSk => '슬로바키아어';

  @override
  String get languageTe => '텔루구어';

  @override
  String get languageFa => '페르시아어';

  @override
  String get languageLv => '라트비아어';

  @override
  String get languageBn => '벵골어';

  @override
  String get languageSr => '세르비아어';

  @override
  String get languageAz => '아제르바이잔어';

  @override
  String get languageSl => '슬로베니아어';

  @override
  String get languageKn => '칸나다어';

  @override
  String get languageEt => '에스토니아어';

  @override
  String get languageMk => '마케도니아어';

  @override
  String get languageBr => '브르타뉴어';

  @override
  String get languageEu => '바스크어';

  @override
  String get languageIs => '아이슬란드어';

  @override
  String get languageHy => '아르메니아어';

  @override
  String get languageNe => '네팔어';

  @override
  String get languageMn => '몽골어';

  @override
  String get languageBs => '보스니아어';

  @override
  String get languageKk => '카자흐어';

  @override
  String get languageSq => '알바니아어';

  @override
  String get languageSw => '스와힐리어';

  @override
  String get languageGl => '갈리시아어';

  @override
  String get languageMr => '마라티어';

  @override
  String get languagePa => '펀자브어';

  @override
  String get languageSi => '신할라어';

  @override
  String get languageKm => '크메르어';

  @override
  String get languageSn => '쇼나어';

  @override
  String get languageYo => '요루바어';

  @override
  String get languageSo => '소말리아어';

  @override
  String get languageAf => '아프리칸스어';

  @override
  String get languageOc => '오크어';

  @override
  String get languageKa => '조지아어';

  @override
  String get languageBe => '벨라루스어';

  @override
  String get languageTg => '타지크어';

  @override
  String get languageSd => '신드어';

  @override
  String get languageGu => '구자라트어';

  @override
  String get languageAm => '암하라어';

  @override
  String get languageYi => '이디시어';

  @override
  String get languageLo => '라오어';

  @override
  String get languageUz => '우즈베크어';

  @override
  String get languageFo => '페로어';

  @override
  String get languageHt => '아이티 크리올어';

  @override
  String get languagePs => '파슈토어';

  @override
  String get languageTk => '투르크멘어';

  @override
  String get languageNn => '뉘노르스크';

  @override
  String get languageMt => '몰타어';

  @override
  String get languageSa => '산스크리트어';

  @override
  String get languageLb => '룩셈부르크어';

  @override
  String get languageMy => '미얀마어';

  @override
  String get languageBo => '티베트어';

  @override
  String get languageTl => '타갈로그어';

  @override
  String get languageMg => '말라가시어';

  @override
  String get languageAs => '아삼어';

  @override
  String get languageTt => '타타르어';

  @override
  String get languageHaw => '하와이어';

  @override
  String get languageLn => '링갈라어';

  @override
  String get languageHa => '하우사어';

  @override
  String get languageBa => '바시키르어';

  @override
  String get languageJw => '자바어';

  @override
  String get languageSu => '순다어';

  @override
  String get languageYue => '광둥어';

  @override
  String languageCodeFallback(String code) {
    return '언어 코드 $code';
  }

  @override
  String instrumentTagName(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': '피아노',
      'synth': '신스',
      'drums': '드럼',
      'guitar': '기타',
      'other': '바이올린',
    });
    return '$_temp0';
  }

  @override
  String instrumentTagNameLower(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': '피아노',
      'synth': '신스',
      'drums': '드럼',
      'guitar': '기타',
      'other': '바이올린',
    });
    return '$_temp0';
  }

  @override
  String instrumentNoTag(String instrument) {
    return '$instrument 없음';
  }

  @override
  String tagKindName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': '스타일',
      'language': '언어',
      'mood': '분위기',
      'other': '악기',
    });
    return '$_temp0';
  }

  @override
  String get appSongInfoWrong => '틀렸나요?';

  @override
  String get appSongInfoChange => '변경';

  @override
  String get shuffleTitle => '셔플';

  @override
  String get shuffleScopeWholeLibrary => '전체 라이브러리';

  @override
  String get shuffleKindOff => '끔';

  @override
  String get shuffleKindOffDetail => '곡이 목록 순서대로 재생돼요';

  @override
  String get shuffleKindRandom => '셔플';

  @override
  String get shuffleKindRandomDetail => '무작위 순서';

  @override
  String get shuffleKindSimilarity => '비슷한 곡 셔플';

  @override
  String get shuffleKindSimilarityDetail => '다음 곡이 앞 곡과 비슷한 소리로 이어져요. ‘비슷한 곡’과 같은 방식이에요.';

  @override
  String shuffleButtonTooltip(String kind) {
    return '셔플: $kind';
  }

  @override
  String get onboardingWelcomeBody => '내가 가진 곡을 위한 무료 플레이어예요. 오프라인에서 작동하고 음악을 이해해요.';

  @override
  String get onboardingAccessBody => '이 휴대전화의 곡을 찾아 재생할 수 있도록 Android가 “음악 및 오디오” 권한을 물어요.';

  @override
  String get onboardingAccessFactOnlyAudio => '음악과 오디오 파일만';

  @override
  String get onboardingAccessFactOnlyAudioHint => '사진, 동영상, 다른 파일은 아니에요.';

  @override
  String get onboardingAccessFactFilesKept => '파일은 그대로 유지돼요';

  @override
  String get onboardingAccessFactFilesKeptHint => '앱은 요청할 때만 파일을 바꾸거나 삭제해요.';

  @override
  String get onboardingAccessFactNothingSent => '아무것도 어디에도 보내지 않아요';

  @override
  String get onboardingAccessFactNothingSentHint => '음악은 이 휴대전화에 남아요.';

  @override
  String get onboardingDeniedBody => '권한이 없으면 앱이 곡을 찾을 수 없어요. ‘다시 시도’를 누르고 ‘허용’을 선택하세요.';

  @override
  String get onboardingDeniedNote => 'Android는 최대 두 번만 물어요. 그 후에는 휴대전화 설정에서만 음악 액세스를 켤 수 있어요.';

  @override
  String get onboardingBlockedTitle => '설정에서 음악 액세스를 켜세요';

  @override
  String get onboardingBlockedBody => 'Android가 다시 묻지 않아요. 휴대전화 설정의 이 앱 화면에서 켤 수 있어요.';

  @override
  String onboardingBlockedStepOpen(String button) {
    return '$button을(를) 누르세요.';
  }

  @override
  String onboardingBlockedStepPermissions(String permissions, String musicAndAudio) {
    return '$permissions을 누른 다음 $musicAndAudio를 누르세요.';
  }

  @override
  String onboardingBlockedStepAllow(String allow) {
    return '$allow을(를) 선택한 다음 돌아오세요. 앱이 알아서 넘어가요.';
  }

  @override
  String get onboardingAndroidPermissions => '권한';

  @override
  String get onboardingAndroidMusicAndAudio => '음악 및 오디오';

  @override
  String get onboardingAndroidAllow => '허용';

  @override
  String get onboardingFoldersBody => '오디오북이나 벨소리처럼 라이브러리에 원하지 않는 폴더는 선택 해제하세요. 곡과 믹스에서 빠져요.';

  @override
  String onboardingFoldersSummary(String songs, String folders) {
    return '$folders에 $songs';
  }

  @override
  String onboardingFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '폴더 $count개');
    return '$_temp0';
  }

  @override
  String onboardingFoldersSummarySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '폴더 $count개를 건너뛰었어요. 그 곡은 앱에서 빠지지만 삭제되지는 않아요.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersSummaryAllTicked => '모두 선택됨';

  @override
  String onboardingFoldersLookLikeNotMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '폴더 $count개가 오디오북이나 벨소리처럼 보여서 선택 해제된 상태로 시작해요.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersNoneLookLikeNotMusic => '오디오북이나 벨소리로 보이는 폴더는 없어요.';

  @override
  String onboardingFolderLooksLike(String kind) {
    return '$kind(으)로 보임';
  }

  @override
  String onboardingFolderRowHint(String songs, String looksLike) {
    return '$songs · $looksLike';
  }

  @override
  String get onboardingAnalysisBody =>
      '앱이 곡마다 한 번씩 듣고 스타일, 분위기, 템포를 태그해요. ‘비슷한 곡’과 홈의 믹스가 이걸로 작동해요.';

  @override
  String get onboardingAnalysisFactOnPhone => '이 휴대전화에서';

  @override
  String get onboardingAnalysisFactOnPhoneHint => '아무것도 휴대전화를 벗어나지 않고 오프라인에서 작동해요.';

  @override
  String get onboardingAnalysisFactBackground => '백그라운드에서';

  @override
  String get onboardingAnalysisFactBackgroundHint => '앱을 계속 쓰세요.';

  @override
  String get onboardingAnalysisFactCharging => '충전 중에 가장 빠름';

  @override
  String shuffleSheetStartList(String list) {
    return '$list을(를) 새 순서로 시작해요.';
  }

  @override
  String get shuffleSheetStartLibrary => '전체 라이브러리를 섞어요.';

  @override
  String shuffleSheetPlayingFrom(String list) {
    return '$list에서 재생 중. 다음에 나올 곡이 바뀌어요.';
  }

  @override
  String shuffleSimilarityPartial(int analysed, int total) {
    return '지금까지 $total곡 중 $analysed곡을 분석했어요. 나머지는 그 뒤에 무작위로 재생돼요.';
  }

  @override
  String get shuffleSimilarityAiOff => 'AI 기능이 필요해요. 설정에서 꺼져 있어요.';

  @override
  String get shuffleSimilarityNoSongsAnalysed => '곡 분석이 필요해요. 아직 분석한 곡이 없어요. 설정에서 시작하세요.';

  @override
  String get shuffleSimilarityAnalysing => '곡 분석이 필요해요. 분석을 시작했어요. 첫 묶음이 끝나면 쓸 수 있어요.';

  @override
  String get shuffleSimilarityNoneInList => '이 곡들 중 아직 분석한 곡이 없어요.';

  @override
  String shuffleCoversList(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$list의 $count곡을 섞어요');
    return '$_temp0';
  }

  @override
  String shuffleCoversLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡 모두 섞어요');
    return '$_temp0';
  }

  @override
  String get shuffleDone => '완료';

  @override
  String get shuffleOn => '셔플 켜짐';

  @override
  String get shuffleSimilarityOn => '비슷한 곡 셔플 켜짐';

  @override
  String get shuffleOffSnack => '셔플 끔 · 목록 순서로 돌아가요';

  @override
  String get shuffleOptions => '옵션';

  @override
  String shuffleSnackFromPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '재생목록 ‘$name’의 $_temp0';
  }

  @override
  String shuffleSnackFromSmartPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '스마트 재생목록 ‘$name’의 $_temp0';
  }

  @override
  String shuffleSnackFromMix(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '믹스 ‘$name’의 $_temp0';
  }

  @override
  String shuffleSnackFromAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '앨범 ‘$name’의 $_temp0';
  }

  @override
  String shuffleSnackByArtist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$name의 $_temp0';
  }

  @override
  String shuffleSnackFromFolder(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '폴더 ‘$name’의 $_temp0';
  }

  @override
  String shuffleSnackFromStyle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '‘$name’ 스타일 $_temp0';
  }

  @override
  String shuffleSnackFromLanguage(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$name(으)로 부른 $_temp0';
  }

  @override
  String shuffleSnackFromFavourites(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '즐겨찾기의 $_temp0';
  }

  @override
  String shuffleSnackFromSearch(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '검색 결과의 $_temp0';
  }

  @override
  String shuffleSnackFromRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '최근 재생의 $_temp0';
  }

  @override
  String shuffleSnackFromMostPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '많이 들은 곡의 $_temp0';
  }

  @override
  String shuffleSnackFromOther(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '‘$name’의 $_temp0';
  }

  @override
  String shuffleSnackFromMood(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '‘$name’ 태그가 있는 $_temp0';
  }

  @override
  String shuffleSnackFromInstrument(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$name 연주가 있는 $_temp0';
  }

  @override
  String shuffleSnackFromProgression(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '코드 진행 ‘$name’의 $_temp0';
  }

  @override
  String shuffleSnackFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '라이브러리의 $_temp0';
  }

  @override
  String shuffleSnackWholeLibrary(int count) {
    return '라이브러리의 $count곡 전부';
  }

  @override
  String shuffleSnackRandom(String what) {
    return '$what 셔플 중';
  }

  @override
  String shuffleSnackSimilarity(String what) {
    return '비슷한 곡 셔플 중 · $what';
  }

  @override
  String shuffleSnackTapAgain(String message) {
    return '$message · 다시 누르면 비슷한 곡 셔플';
  }

  @override
  String get shuffleSnackSimilarityExplained => '비슷한 곡 셔플 · 다음 곡이 앞 곡과 비슷한 소리로 이어져요.';

  @override
  String shuffleSnackSimilarityExplainedPartial(int analysed, int total) {
    return '비슷한 곡 셔플 · 다음 곡이 앞 곡과 비슷한 소리로 이어져요. $total곡 중 $analysed곡을 분석했고, 나머지는 그 뒤에 재생돼요.';
  }

  @override
  String get shuffleTapHintTurnOn => '셔플 켜기';

  @override
  String get shuffleTapHintNext => '셔플 변경';

  @override
  String get shuffleTapHintTurnOff => '셔플 끄기';

  @override
  String get shuffleMoreWays => '다른 셔플 방법';

  @override
  String get shuffleRowOff => '셔플 꺼짐';

  @override
  String get shuffleRowOn => '셔플 켜짐';

  @override
  String get shuffleRowSimilarityOn => '비슷한 곡 셔플 켜짐';

  @override
  String get shuffleRowSimilarityDetail => '다음 곡이 앞 곡과 비슷한 소리로 이어져요';

  @override
  String shuffleUpNextShuffled(String songs) {
    return '$songs · 셔플됨';
  }

  @override
  String shuffleUpNextShuffledBySimilarity(String songs) {
    return '$songs · 비슷한 곡 순으로 셔플됨';
  }

  @override
  String get shuffleWholeLibrary => '전체 라이브러리 셔플';

  @override
  String shuffleEmptyQueueHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '전체 라이브러리 셔플은 $count곡 모두를 무작위 순서로 재생해요.',
    );
    return '$_temp0';
  }

  @override
  String get shuffleEmptyQueueMoreLikeThisHint => '‘비슷한 곡’은 이 곡과 소리가 비슷한 곡을 추가해요.';

  @override
  String get shuffleAiOffFallback => 'AI 기능이 꺼져 비슷한 곡 셔플이 일반 셔플로 바뀌었어요';

  @override
  String tagFamilyFixTitle(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {'mood': '분위기가 틀렸나요?', 'other': '악기가 틀렸나요?'});
    return '$_temp0';
  }

  @override
  String get tagFamilyShown => '표시됨';

  @override
  String get tagFamilyNotShown => '표시 안 됨';

  @override
  String tagFamilyMoodRule(int percent) {
    return 'AI가 $percent% 이상 확신하면 분위기를 표시해요. 앞의 네 가지 중 가장 강한 것은 항상 표시돼요. 슬픔과 편안함이 모두 해당하면 슬픔만 표시해요.';
  }

  @override
  String get tagFamilyTurnOnMoods => '맞는 분위기를 모두 켜세요';

  @override
  String get tagFixSaveMood => '분위기 저장';

  @override
  String tagFamilyInstrumentRule(int rank, int percent) {
    return '악기는 AI가 가장 많이 듣는 $rank개 안에 들고 $percent% 이상일 때 표시돼요.';
  }

  @override
  String tagFamilyRemovesTag(String tag) {
    return '이 곡에서 $tag을(를) 삭제해요';
  }

  @override
  String get tagFamilyAddMissing => '빠진 항목 추가';

  @override
  String tagFamilyAiSure(int percent) {
    return 'AI: $percent% 확실';
  }

  @override
  String tagFamilyNoneDetail(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': '분위기가 표시되지 않아요',
      'other': '악기가 표시되지 않아요',
    });
    return '$_temp0';
  }

  @override
  String tagFamilyRemoved(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': '분위기 태그를 삭제했어요',
      'other': '악기 태그를 삭제했어요',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyNone => '없음';

  @override
  String get songInfoInstrumentsLabel => '악기';

  @override
  String songInfoTagChipLabel(String tag) {
    return '$tag. 틀렸나요? 변경하기';
  }

  @override
  String get songInfoAddInstrument => '악기 추가';

  @override
  String get stylesMoodsAndInstruments => '분위기와 악기';

  @override
  String get songInfoMoodSeparator => ' · ';

  @override
  String get songInfoInstrumentsWrongLabel => '악기가 틀렸나요? 변경하기';

  @override
  String get songInfoNotTagged => '태그 없음';

  @override
  String get songInfoNoStyle => '스타일 없음';

  @override
  String get songInfoNoLanguage => '언어 없음';

  @override
  String get songInfoLanguageNotShown => '표시 안 됨';

  @override
  String songInfoLanguageHiddenHint(String language) {
    return '$language을(를) 숨겼어요. 라이브러리 › 스타일에서 다시 표시할 수 있어요.';
  }

  @override
  String get songInfoLanguageRemovedHint => '연주곡으로 표시해 삭제됨';

  @override
  String songInfoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String songInfoRowWrongLabel(String label) {
    return '$label이(가) 틀렸나요? 변경하기';
  }

  @override
  String get songInfoLoudnessLabel => '음량';

  @override
  String songInfoLoudnessValue(String loudness) {
    return '$loudness LUFS';
  }

  @override
  String get songInfoLoudnessNotMeasured => '아직 측정 안 됨';

  @override
  String get songInfoLoudnessCantMeasure => '측정할 수 없음';

  @override
  String get songInfoLoudnessFromTag => '파일의 ReplayGain 태그 기준';

  @override
  String songInfoLoudnessDbLouder(String db) {
    return '$db dB 더 크게';
  }

  @override
  String songInfoLoudnessDbQuieter(String db) {
    return '$db dB 더 작게';
  }

  @override
  String songInfoLoudnessTarget(String target, String name) {
    return '목표 $target LUFS($name)';
  }

  @override
  String songInfoLoudnessTargetUnnamed(String target) {
    return '목표 $target LUFS';
  }

  @override
  String songInfoLoudnessReaches(String change, String output, String target) {
    return '음량 평준화가 $output에서 $target에 맞춰 $change 조절해요.';
  }

  @override
  String songInfoLoudnessMostAdded(String change, String output, String missing, String target) {
    return '음량 평준화가 $output에서 $change 조절해요. Suzu가 올리는 최대치예요. $target보다 $missing 들려요.';
  }

  @override
  String songInfoLoudnessMostTaken(String change, String output, String missing, String target) {
    return '음량 평준화가 $output에서 $change 조절해요. Suzu가 낮추는 최대치예요. $target보다 $missing 들려요.';
  }

  @override
  String songInfoLoudnessOnTarget(String target) {
    return '이미 $target이라 음량 평준화가 그대로 둬요.';
  }

  @override
  String songInfoLoudnessOff(String output) {
    return '$output에서는 음량 평준화가 꺼져 있어 이 곡은 바뀌지 않아요.';
  }

  @override
  String get songInfoLoudnessNextStart => '다음에 이 곡을 재생할 때부터 적용돼요.';

  @override
  String songInfoLoudnessUnknownUnchanged(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': '곡이 무음이거나 너무 짧거나 손상되었을 수 있어',
      'other': 'Suzu는 곡을 분석할 때 측정해요. 그전까지는',
    });
    return '$_temp0 음량 평준화가 그대로 둬요.';
  }

  @override
  String songInfoLoudnessUnknownChanged(String why, String change, String loudness) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': '곡이 무음이거나 너무 짧거나 손상되었을 수 있어',
      'other': 'Suzu는 곡을 분석할 때 측정해요. 그전까지는',
    });
    return '$_temp0 $loudness LUFS로 간주해 음량 평준화가 $change 조절해요.';
  }

  @override
  String songInfoLoudnessUnknownOff(String why, String output) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': '곡이 무음이거나 너무 짧거나 손상되었을 수 있어요.',
      'other': 'Suzu는 곡을 분석할 때 측정해요.',
    });
    return '$_temp0 $output에서는 음량 평준화가 꺼져 있어 이 곡은 바뀌지 않아요.';
  }

  @override
  String get songInfoLoudnessSoftening => '‘큰 소리 부드럽게’도 곡에서 소리가 큰 부분을 낮춰요.';

  @override
  String get songInfoLoudnessUnit => 'LUFS는 곡이 평균적으로 얼마나 크게 들리는지 나타내는 단위예요.';

  @override
  String get songInfoLoudnessScaleQuieter => '작게';

  @override
  String get songInfoLoudnessScaleLouder => '크게';

  @override
  String get songInfoLoudnessKeyFile => '파일';

  @override
  String get songInfoLoudnessKeyAfter => '평준화 후';

  @override
  String get songInfoLoudnessKeyTarget => '내 목표';

  @override
  String get songInfoLoudnessSettings => '음량 평준화 설정';

  @override
  String tagFixFamilyTagRemoved(String tag) {
    return '$tag 삭제함';
  }

  @override
  String tagFixFamilyTagAdded(String tag) {
    return '$tag 추가함';
  }

  @override
  String tagFixAiGuessAlsoRemovesLanguage(String language) {
    return 'AI의 추측. 언어($language)도 삭제해요';
  }

  @override
  String stylesTagChipLabel(String label, String kind, String songs) {
    return '$label, $kind, $songs';
  }

  @override
  String get libraryFilterInstruments => '악기';

  @override
  String analysisRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total곡 중 $done곡 분석 완료',
    );
    return '$_temp0';
  }

  @override
  String analysisStarting(int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total곡 분석을 시작하는 중');
    return '$_temp0';
  }

  @override
  String get analysisTimeLeftNotKnown => '남은 시간 계산 중';

  @override
  String get analysisTimeLeftUnderAMinute => '1분 미만 남음';

  @override
  String analysisTimeLeftMinutes(int minutes) {
    return '약 $minutes분 남음';
  }

  @override
  String analysisTimeLeftHours(int hours) {
    return '약 $hours시간 남음';
  }

  @override
  String analysisTimeLeftHoursMinutes(int hours, int minutes) {
    return '약 $hours시간 $minutes분 남음';
  }

  @override
  String get analysisWaitingForCharging => '일시중지 · 충전 대기 중';

  @override
  String analysisSongsDone(int done, int total) {
    return '$total곡 중 $done곡 완료';
  }

  @override
  String analysisSongsAnalysed(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total곡 중 $done곡 분석 완료',
    );
    return '$_temp0';
  }

  @override
  String get analysisStartNow => '지금 시작';

  @override
  String get analysisStartedNowSnack => '충전을 기다리지 않고 지금 분석 중';

  @override
  String settingsAiAllAnalysed(int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total곡 모두 분석 완료');
    return '$_temp0';
  }

  @override
  String settingsAiNotRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$total곡 중 $done곡 분석 · 실행 중 아님',
      zero: '시작 안 함',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStart => '곡 분석 시작';

  @override
  String settingsAnalysisStartSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '아직 분석하지 않은 곡이 $count곡 있어요. 설정할 때 ‘나중에’를 골랐어요.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStartButton => '시작';

  @override
  String get settingsAnalysisStartsWhenCharging => '휴대전화를 충전하면 곡 분석을 시작해요';

  @override
  String get settingsAnalysisStarted => '곡 분석을 시작했어요';

  @override
  String get settingsAnalysisChargingOnly => '충전 중에만 분석';

  @override
  String get settingsAnalysisPause => '곡 분석 일시중지';

  @override
  String get settingsAnalysisPauseButton => '일시중지';

  @override
  String get settingsAnalysisPaused => '곡 분석이 일시중지됐어요';

  @override
  String settingsAnalysisNotAnalysedYet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '아직 분석하지 않은 곡이 $count곡 있어요.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisResume => '다시 시작';

  @override
  String onboardingDoneAnalysingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '준비 완료. 백그라운드에서 $count곡을 분석해요.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingDoneAnalysing => '준비 완료. 백그라운드에서 곡을 분석해요.';

  @override
  String get onboardingDoneWhenCharging => '준비 완료. 휴대전화를 충전하면 분석을 시작해요.';

  @override
  String get onboardingDoneNotNow => '준비 완료. 설정에서 언제든 곡 분석을 시작하세요.';

  @override
  String get speedPitchTitle => '속도와 음정';

  @override
  String get speedPitchSubtitle => '초기화할 때까지 이 곡과 이후 곡에 적용돼요.';

  @override
  String speedPitchSetBySound(String what, String sound) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': '‘$sound’이(가) 이 속도를 정해요. 여기서 바꾸면 효과가 바뀌어요.',
      'pitch': '‘$sound’이(가) 이 음정을 정해요. 여기서 바꾸면 효과가 바뀌어요.',
      'other': '‘$sound’이(가) 이 속도와 음정을 정해요. 여기서 바꾸면 효과가 바뀌어요.',
    });
    return '$_temp0';
  }

  @override
  String speedPitchSetByEffects(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': '효과가 이 속도를 정해요. 여기서 바꾸면 효과가 바뀌어요.',
      'pitch': '효과가 이 음정을 정해요. 여기서 바꾸면 효과가 바뀌어요.',
      'other': '효과가 이 속도와 음정을 정해요. 여기서 바꾸면 효과가 바뀌어요.',
    });
    return '$_temp0';
  }

  @override
  String get speedPitchSpeed => '속도';

  @override
  String get speedPitchPitch => '음정';

  @override
  String get speedPitchReset => '초기화';

  @override
  String get speedPitchResetSpeed => '속도 초기화';

  @override
  String get speedPitchResetPitch => '음정 초기화';

  @override
  String get speedPitchFollowsSpeed => '음정이 속도를 따라감';

  @override
  String get speedPitchFollowsSpeedHint => '레코드처럼 느리면 낮게, 빠르면 높게 들려요.';

  @override
  String get speedPitchFooter => '음정은 속도를 바꾸지 않고 키를 올리거나 내려요.';

  @override
  String speedPitchSpeedValue(String speed) {
    return '$speed×';
  }

  @override
  String speedPitchPitchValue(String semitones) {
    return '$semitones 반음';
  }

  @override
  String speedPitchBadgeLabel(String value) {
    return '속도와 음정 변경됨: $value. 속도와 음정 열기';
  }

  @override
  String get settingsGroupPlayback => '재생';

  @override
  String get settingsBatteryHelper => '백그라운드에서 음악이 멈추나요?';

  @override
  String get settingsBatteryHelperSubtitle => '배터리 도우미: Samsung, Xiaomi, Pixel 설정 방법';

  @override
  String get playbackRowTitle => '재생';

  @override
  String get playbackRowSubtitle => '갭리스, 페이드, 시작 화면';

  @override
  String get playbackPageTitle => '재생';

  @override
  String get playbackGroupBetweenSongs => '곡 사이';

  @override
  String get playbackGapless => '갭리스 재생';

  @override
  String get playbackGaplessSubtitle => '라이브 앨범처럼 이어지는 앨범에서 트랙 사이에 무음이 없어요';

  @override
  String get playbackSongFade => '곡 사이 페이드';

  @override
  String get playbackSongFadeOff => '끔';

  @override
  String get playbackSongFadeShort => '짧게';

  @override
  String get playbackSongFadeLong => '길게';

  @override
  String get playbackSongFadeOffSubtitle => '곡이 차례대로 이어져 재생돼요.';

  @override
  String get playbackSongFadeShortSubtitle => '곡 끝이 서서히 작아지고 다음 곡이 서서히 커져요. 2초 동안이에요.';

  @override
  String get playbackSongFadeLongSubtitle => '곡 끝이 서서히 작아지고 다음 곡이 서서히 커져요. 6초 동안이에요.';

  @override
  String get playbackFadeOnPause => '일시정지·재생 시 페이드';

  @override
  String get playbackFadeOnPauseSubtitle => '뚝 끊지 않고 음량을 부드럽게 줄이고 키워요';

  @override
  String get playbackGroupStartStop => '시작과 정지';

  @override
  String get playbackStartPage => '앱 시작 화면';

  @override
  String get playbackStartHome => '홈';

  @override
  String get playbackStartLibrary => '라이브러리';

  @override
  String get playbackStartLast => '마지막 화면';

  @override
  String playbackStartSnack(String page) {
    return '다음부터 앱이 $page에서 열려요';
  }

  @override
  String get playbackStartLastSnack => '다음부터 앱이 마지막으로 본 화면에서 열려요';

  @override
  String get playbackResumeAfterCall => '통화 후 이어서 재생';

  @override
  String get playbackResumeAfterCallSubtitle => '통화 중에는 음악이 멈추고 끝나면 다시 재생돼요';

  @override
  String get playbackHeadphones => '헤드폰 연결 시 재생';

  @override
  String get playbackHeadphonesSubtitle => '유선 및 USB 헤드폰';

  @override
  String get playbackGroupAdvanced => '고급';

  @override
  String get playbackSkipSilence => '무음 건너뛰기';

  @override
  String get playbackSkipSilenceSubtitle => '곡 앞뒤의 긴 조용한 부분을 건너뛰어요';

  @override
  String get batteryHelperTitle => '배터리 도우미';

  @override
  String get batteryHelperIntro =>
      '일부 휴대전화는 배터리를 아끼려고 백그라운드의 앱을 닫아서 화면이 꺼지면 음악이 멈춰요. 아래 단계를 따르면 계속 재생돼요.';

  @override
  String get batteryUseOptimisedTitle => '배터리 사용: 최적화';

  @override
  String get batteryUseOptimisedBody => 'Android가 잠시 후 음악을 멈출 수 있어요.';

  @override
  String get batteryUseUnrestrictedTitle => '배터리 사용: 제한 없음';

  @override
  String get batteryUseUnrestrictedBody => 'Android가 음악을 멈추지 않아요.';

  @override
  String get batteryUseRestrictedTitle => '배터리 사용: 제한됨';

  @override
  String get batteryUseRestrictedBody => '앱이 백그라운드에 있으면 Android가 음악을 멈춰요. “제한 없음”을 선택하세요.';

  @override
  String get batteryUseUnknownTitle => '이 휴대전화의 배터리 사용 설정을 확인하지 못했어요';

  @override
  String get batteryUseUnknownBody => '화면이 꺼질 때 음악이 멈추면 아래 단계를 따르세요.';

  @override
  String get batteryOpenSettings => '배터리 설정 열기';

  @override
  String get batteryOpenSettingsFailed => '배터리 설정을 열지 못했어요. 설정 앱을 열고 ‘애플리케이션’으로 이동하세요.';

  @override
  String get batteryStepsHeader => '내 휴대전화 설정 방법';

  @override
  String get batteryPhoneBrand => '휴대전화 브랜드';

  @override
  String get batteryBrandSamsung => 'Samsung';

  @override
  String get batteryBrandXiaomi => 'Xiaomi';

  @override
  String get batteryBrandPixel => 'Pixel';

  @override
  String get batteryBrandOther => '기타';

  @override
  String batteryStepsSamsung(String app) {
    return '설정 › 애플리케이션 › $app › 배터리를 여세요.\n“제한 없음”을 선택하세요.\n설정 › 배터리 › 백그라운드 사용 제한을 여세요.\n$app이(가) “절전 상태 앱”이나 “초절전 상태 앱”에 없는지 확인하세요. “절전 상태로 전환하지 않는 앱”에 추가할 수 있어요.';
  }

  @override
  String batteryStepsXiaomi(String app) {
    return '설정 › 애플리케이션 › 앱 관리 › $app을(를) 여세요.\n“자동 시작”을 켜세요.\n“배터리 세이버”를 누르고 “제한 없음”을 선택하세요.\n최근 앱 화면에서 $app을(를) 길게 누르고 자물쇠를 누르세요. 그러면 최근 앱을 지워도 계속 실행돼요.';
  }

  @override
  String batteryStepsPixel(String app) {
    return '설정 › 애플리케이션 › $app › 앱 배터리 사용량을 여세요.\n“제한 없음”을 선택하세요.';
  }

  @override
  String batteryStepsOther(String app) {
    return '설정 › 애플리케이션 › $app을(를) 여세요.\n“배터리”를 찾아 “제한 없음” 또는 “최적화하지 않음”을 선택하세요.';
  }

  @override
  String get batteryNotePixel => 'Pixel 휴대전화는 음악이 거의 끊기지 않아요. 끊길 때만 하세요.';

  @override
  String get batteryNoteOther => 'dontkillmyapp.com에 대부분의 브랜드별 방법이 있어요.';

  @override
  String get batteryCheckHeader => '작동하는지 확인하기';

  @override
  String get batteryCheckLockTitle => '곡을 재생하고 휴대전화를 잠그세요';

  @override
  String get batteryCheckLockBody => '10분 동안 그대로 두세요. 음악이 계속 나오면 완료예요.';

  @override
  String get batteryCheckSaverTitle => '절전 모드에서는 그래도 멈출 수 있어요';

  @override
  String get batteryCheckSaverBody => '절전 모드가 켜지면 일부 휴대전화는 백그라운드 앱을 모두 중지해요.';

  @override
  String get batteryCredit => '설명은 dontkillmyapp.com을 따랐어요. 메뉴 이름은 기종과 Android 버전에 따라 달라요.';

  @override
  String get statsListening => '청취';

  @override
  String get statsListeningTime => '청취 시간';

  @override
  String statsWeekAgo(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks주 전',
      one: '지난주',
      zero: '이번 주',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours시간 $minutes분';
  }

  @override
  String statsMinutes(int minutes) {
    return '$minutes분';
  }

  @override
  String statsHours(int hours) {
    return '$hours시간';
  }

  @override
  String statsChartValue(String name, String time) {
    return '$name: $time';
  }

  @override
  String statsTotalWeeks(int weeks, String biggest) {
    return '지난 $weeks주 동안. $biggest';
  }

  @override
  String statsBiggestWeek(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '가장 많이 들은 주는 $weeks주 전이에요.',
      one: '지난주에 가장 많이 들었어요.',
      zero: '이번 주에 가장 많이 들었어요.',
    );
    return '$_temp0';
  }

  @override
  String statsPerDay(String time) {
    return '지난 7일 동안 하루 평균 약 $time이에요.';
  }

  @override
  String get statsDaysChart => '하루별 재생 시간';

  @override
  String get statsTimeOfDay => '시간대';

  @override
  String statsBusiestHour(String time) {
    return '가장 많이 들은 시각, $time';
  }

  @override
  String get statsHoursChart => '시간별 재생 시간';

  @override
  String statsUntil(String time, String end) {
    return '$end까지 $time';
  }

  @override
  String statsHourRange(String start, String end) {
    return '$start~$end';
  }

  @override
  String get statsMornings => '오전에 가장 많이 들어요.';

  @override
  String get statsAfternoons => '오후에 가장 많이 들어요.';

  @override
  String get statsEvenings => '저녁에 가장 많이 들어요.';

  @override
  String get statsLateNights => '늦은 밤에 가장 많이 들어요.';

  @override
  String get statsDayOfWeek => '요일';

  @override
  String statsInWeeks(String time, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks주 동안',
      one: '지난 7일 동안',
    );
    return '$_temp0 $time';
  }

  @override
  String get statsWeekdaysChart => '요일별 재생 시간';

  @override
  String statsWeekdayShare(String day, int percent) {
    return '$day이(가) 전체 청취의 $percent%를 차지해요.';
  }

  @override
  String get statsTopSong => '가장 많이 들은 곡';

  @override
  String statsTopSongPlays(int count, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count번 재생했어요');
    return '$weeks주 동안 $_temp0.';
  }

  @override
  String get statsTopArtist => '가장 많이 들은 아티스트';

  @override
  String statsTopArtistPlays(String plays) {
    return '$plays.';
  }

  @override
  String statsTopArtistLead(String plays, int more, String artist) {
    return '$plays, $artist보다 $more 많아요.';
  }

  @override
  String statsTopArtistTie(String plays, String artist) {
    return '$plays, $artist와(과) 같아요.';
  }

  @override
  String get statsChooseCard => '카드 선택';

  @override
  String statsCardOf(int number, int count) {
    return '$count개 중 $number번 카드';
  }

  @override
  String get statsListeningEmptyTitle => '많이 들은 곡, 인기 아티스트, 주간 시간';

  @override
  String get statsListeningEmptyText => '처음 재생할 때부터 집계해요.';

  @override
  String get statsLoadError => '청취 통계를 불러오지 못했어요';

  @override
  String get statsYourLibrary => '내 라이브러리';

  @override
  String statsSongsOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '이 휴대전화의 곡');
    return '$_temp0';
  }

  @override
  String get statsVocalsTitle => '보컬곡과 연주곡';

  @override
  String get statsWithVocals => '보컬 있음';

  @override
  String get statsInstrumental => '연주곡';

  @override
  String statsVocalsSplit(int vocals, int instrumental) {
    return '보컬 있는 곡 $vocals개, 연주곡 $instrumental개';
  }

  @override
  String get statsSoFar => '지금까지';

  @override
  String get statsTopStyles => '많이 나온 스타일';

  @override
  String get statsMoods => '분위기';

  @override
  String get statsTopLanguages => '많은 노래 언어';

  @override
  String get statsNoneAnalysed => '아직 분석한 곡이 없어요.';

  @override
  String get statsNoneDetected => '내 곡에서 감지된 것이 없어요.';

  @override
  String searchShowingResultsFor(String words) {
    return '$words의 검색 결과';
  }

  @override
  String get searchGroupLyrics => '가사';

  @override
  String get searchLyricsSearching => '가사 검색 중…';

  @override
  String get searchLyricsNone => '이 휴대전화에 일치하는 가사가 없어요';

  @override
  String searchLyricLine(String line) {
    return '“$line”';
  }

  @override
  String searchLyricSongAndTime(String title, String time) {
    return '$title · $time';
  }

  @override
  String get nowPlayingShowLyrics => '가사 보기';

  @override
  String get nowPlayingShowCover => '커버 보기';

  @override
  String get nowPlayingLyrics => '가사';

  @override
  String get lyricsKaraoke => '노래방';

  @override
  String get lyricsTranslation => '번역';

  @override
  String get lyricsNone => '이 곡의 가사가 없어요';

  @override
  String get lyricsOnlineNote => '곡에 가사가 없으면 LRCLIB에서 가사를 찾아요. 인터넷을 쓰는 유일한 기능이에요.';

  @override
  String get lyricsTurnOnOnline => '온라인 가사 켜기';

  @override
  String get lyricsOnlineOnSnack => '온라인 가사 켜짐. 가사를 찾을 때만 인터넷을 써요.';

  @override
  String get lyricsSearchesNote => '제목, 아티스트, 앨범, 길이로 LRCLIB에서 검색해요.';

  @override
  String get lyricsFindOnline => '온라인에서 가사 찾기';

  @override
  String get lyricsSearching => 'LRCLIB에서 검색 중…';

  @override
  String get lyricsNotOnLrclib => 'LRCLIB에 이 곡의 가사가 없어요';

  @override
  String get lyricsInstrumentalOnLrclib => 'LRCLIB에 이 곡은 연주곡으로 등록돼 있어요';

  @override
  String get lyricsSearchAgain => '다시 검색';

  @override
  String get lyricsNoInternet => '인터넷에 연결돼 있지 않아요. 가사 검색에는 인터넷이 필요해요';

  @override
  String get lyricsUnreachable => 'LRCLIB에 연결하지 못했어요. 나중에 다시 시도하세요';

  @override
  String get lyricsTryAgain => '다시 시도';

  @override
  String get lyricsFromLrclib => 'LRCLIB 가사';

  @override
  String get lyricsFromLrclibUntimed => 'LRCLIB 가사 · 시간 정보 없음';

  @override
  String get lyricsWrong => '잘못된 가사';

  @override
  String get lyricsRemoved => '가사를 삭제했어요';

  @override
  String lyricsInstrumentalGap(String time) {
    return '간주, $time';
  }

  @override
  String get settingsGroupLyrics => '가사';

  @override
  String get settingsLyricsOnline => '온라인에서 가사 찾기';

  @override
  String get settingsLyricsOnlineOff => '끔';

  @override
  String get settingsLyricsTranslation => '번역 보기';

  @override
  String get settingsLyricsTranslationSubtitle => '가사 파일에 번역이 있으면 각 가사 줄 아래에 한 줄 더 표시해요';

  @override
  String get settingsLyricsKaraoke => '노래방(단어별)';

  @override
  String get settingsLyricsKaraokeSubtitle => '가사 파일에 단어별 시간 정보가 있으면 부르는 단어마다 강조해요';

  @override
  String get settingsLyricsFiles => '가사 파일 읽기';

  @override
  String get settingsLyricsFilesSubtitle => '곡 옆의 .lrc 파일을 읽을 수 있도록 음악 폴더를 한 번 선택하세요';

  @override
  String get settingsCreditLrclib => 'LRCLIB 가사';

  @override
  String get settingsCreditLrclibText => '“온라인에서 가사 찾기”가 켜져 있을 때만';

  @override
  String get effectsTitle => 'EQ & FX';

  @override
  String get effectsSettingsSubtitle => '이퀄라이저, 효과, 헤드폰';

  @override
  String effectsEqualizerSummary(String preset, String output) {
    return '$preset · $output';
  }

  @override
  String effectsPresetWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String get effectsBarTitle => '효과';

  @override
  String get effectsOff => '끔';

  @override
  String get effectsAllOff => '끔. 원래 소리가 나요.';

  @override
  String effectsCountOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '효과 $count개 켜짐');
    return '$_temp0';
  }

  @override
  String get effectsHint => '타일을 눌러 켜세요. 옆으로 끌어 세기를 조절하세요.';

  @override
  String get effectsYourSounds => '내 사운드';

  @override
  String get effectsEditSounds => '편집';

  @override
  String get effectsEditSoundsDone => '완료';

  @override
  String effectsChangedSound(String sound) {
    return '$sound, 변경됨';
  }

  @override
  String get effectsSave => '저장';

  @override
  String get effectsSaveLabel => '내 사운드로 저장';

  @override
  String effectsSavedLabel(String sound) {
    return '$sound(으)로 저장됨';
  }

  @override
  String get effectsSaveSound => '사운드 저장';

  @override
  String get effectsCopySound => '사운드 복사';

  @override
  String get effectsCopy => '복사';

  @override
  String effectsCopyLabel(String sound) {
    return '$sound을(를) 내 사운드로 복사';
  }

  @override
  String effectsCopyTitle(String sound) {
    return '‘$sound’ 복사';
  }

  @override
  String get effectsSaveChangesTitle => '변경사항 저장';

  @override
  String get effectsSaveNewTitle => '내 사운드로 저장';

  @override
  String effectsCopyNote(String sound) {
    return '‘$sound’은(는) 그대로 남아요. 복사본은 바꾸거나 이름을 바꾸거나 삭제할 수 있어요.';
  }

  @override
  String effectsSaveNewNote(String sound) {
    return '‘$sound’은(는) 그대로 남아요. 변경사항은 새 사운드가 돼요.';
  }

  @override
  String get effectsAddSound => '내 사운드 추가';

  @override
  String get effectsMakeSoundTitle => '내 사운드 만들기';

  @override
  String get effectsMakeSoundNote => '아래에서 속도, 음정, 효과를 설정하세요. 설정한 것이 여기에 표시되고 저장할 수 있어요.';

  @override
  String get effectsNothingYet => '아직 없음';

  @override
  String get effectsNothingSet => '먼저 속도, 음정, 효과를 설정하세요.';

  @override
  String effectsSaveInto(String sound) {
    return '‘$sound’에 저장';
  }

  @override
  String effectsSaveIntoHint(String sound) {
    return '‘$sound’의 기존 내용을 바꿔요.';
  }

  @override
  String get effectsSaveAsNew => '새 사운드로 저장';

  @override
  String effectsSaveAsNewHint(String sound) {
    return '‘$sound’은(는) 그대로 남아요.';
  }

  @override
  String get effectsSoundName => '이름';

  @override
  String effectsNameCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get effectsNameEmpty => '먼저 이름을 입력하세요.';

  @override
  String effectsNameTaken(String sound) {
    return '‘$sound’ 사운드가 이미 있어요.';
  }

  @override
  String effectsNameReadyMade(String sound) {
    return '‘$sound’은(는) 기본 제공 사운드예요. 다른 이름을 고르세요.';
  }

  @override
  String effectsNameLongest(int most) {
    return '이름은 $most자까지 쓸 수 있어요.';
  }

  @override
  String get effectsMySound => '내 사운드';

  @override
  String effectsMyCopy(String sound) {
    return '내 $sound';
  }

  @override
  String effectsNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get effectsInThisSound => '이 사운드의 구성';

  @override
  String get effectsKnobOn => '켬';

  @override
  String get effectsKnobOff => '끔';

  @override
  String get effectsEqualizerNotSaved => '이퀄라이저는 저장되지 않아요. 출력 장치마다 따로 유지돼요.';

  @override
  String get effectsCancel => '취소';

  @override
  String get effectsSaveCopy => '복사본 저장';

  @override
  String effectsSoundSaved(String sound) {
    return '‘$sound’ 저장함';
  }

  @override
  String effectsChangesSaved(String sound) {
    return '‘$sound’의 변경사항을 저장했어요';
  }

  @override
  String effectsChangesCleared(String sound) {
    return '‘$sound’의 변경사항을 지웠어요';
  }

  @override
  String get effectsOwnCleared => '효과를 지웠어요';

  @override
  String get effectsRename => '이름 바꾸기';

  @override
  String effectsRenameLabel(String sound) {
    return '‘$sound’ 이름 바꾸기';
  }

  @override
  String effectsDeleteLabel(String sound) {
    return '‘$sound’ 삭제';
  }

  @override
  String effectsSoundRenamed(String sound) {
    return '‘$sound’(으)로 이름을 바꿨어요';
  }

  @override
  String effectsSoundDeleted(String sound) {
    return '‘$sound’ 삭제함';
  }

  @override
  String effectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '효과 $count개');
    return '$_temp0';
  }

  @override
  String get effectsReadyMade => '기본 제공';

  @override
  String get effectsSlowedReverb => '느리게 + 리버브';

  @override
  String get effectsSingAlong => '따라 부르기';

  @override
  String get effectsNightcore => '나이트코어';

  @override
  String get effectsVaporwave => '베이퍼웨이브';

  @override
  String get effectsOldRadio => '옛날 라디오';

  @override
  String get effectsDreamy => '몽환';

  @override
  String get effectsCathedral => '대성당';

  @override
  String effectsSpeedOn(String speed) {
    return '속도 $speed';
  }

  @override
  String effectsPitchOn(String pitch) {
    return '음정 $pitch';
  }

  @override
  String effectsOwnSpeedPlaying(String speed) {
    return '내 속도 $speed(으)로 재생 중이에요. 슬라이더를 움직이면 사운드에 포함돼요.';
  }

  @override
  String effectsOwnPitchPlaying(String pitch) {
    return '내 음정 $pitch(으)로 재생 중이에요. 슬라이더를 움직이면 사운드에 포함돼요.';
  }

  @override
  String effectsOwnSpeedPitchPlaying(String speed, String pitch) {
    return '내 속도 $speed, 음정 $pitch(으)로 재생 중이에요. 슬라이더를 움직이면 사운드에 포함돼요.';
  }

  @override
  String get effectsSetSpeedFirst => '먼저 속도를 설정하세요.';

  @override
  String get effectsReverb => '리버브';

  @override
  String get effectsDelay => '딜레이';

  @override
  String get effectsChorus => '코러스';

  @override
  String get effectsFlanger => '플랜저';

  @override
  String get effectsLofi => '로파이';

  @override
  String get effectsLowerVocals => '보컬 줄이기';

  @override
  String get effectsStereoWidth => '스테레오 폭';

  @override
  String get effectsCompressor => '컴프레서';

  @override
  String get effectsEightD => '8D';

  @override
  String get effectsFilter => '필터';

  @override
  String get effectsPhaser => '페이저';

  @override
  String get effectsRoomLabel => '공간 종류';

  @override
  String get effectsSmallRoom => '작은 방';

  @override
  String get effectsStage => '무대';

  @override
  String get effectsHall => '홀';

  @override
  String effectsPercent(int amount) {
    return '$amount%';
  }

  @override
  String effectsWider(int amount) {
    return '$amount% 넓게';
  }

  @override
  String effectsNarrower(int amount) {
    return '$amount% 좁게';
  }

  @override
  String get effectsOriginalWidth => '원본';

  @override
  String get effectsTileOnHint => '켜기';

  @override
  String get effectsTileOffHint => '끄기';

  @override
  String effectsOwnSettings(String amount) {
    return '$amount, 직접 설정';
  }

  @override
  String get effectsMono => '이 곡은 모노예요. 스테레오 폭은 바뀌지 않고 보컬 줄이기는 약하게만 작동해요.';

  @override
  String get effectsStay => '끄기 전까지 모든 곡과 모든 출력 장치에 효과가 유지돼요.';

  @override
  String get effectsBadge => 'FX';

  @override
  String effectsBadgeLabel(String names) {
    return '켜진 효과: $names. 효과 열기';
  }

  @override
  String effectsSettingsOf(String effect) {
    return '$effect 설정';
  }

  @override
  String effectsSettingsChanged(String effect) {
    return '$effect 설정, 변경됨';
  }

  @override
  String get effectsStandardSound => '기본 사운드';

  @override
  String get effectsReverbSettingsNote => '작은 방, 무대, 홀은 각각의 설정에서 시작해요.';

  @override
  String effectsSetBy(String sound) {
    return '$sound에서 설정했어요.';
  }

  @override
  String get effectsLofiSettingsNote => '타일의 양이 이 모두를 함께 움직여요.';

  @override
  String get effectsDecay => '감쇠 시간';

  @override
  String get effectsDecayHint => '리버브가 사라지는 데 걸리는 시간이에요. 공간이 작거나 크게 들려요.';

  @override
  String get effectsPreDelay => '프리딜레이';

  @override
  String get effectsPreDelayHint => '리버브 시작을 늦춰 원음이 더 또렷해져요.';

  @override
  String get effectsHighCut => '하이 컷';

  @override
  String get effectsSize => '크기';

  @override
  String get effectsTime => '시간';

  @override
  String get effectsTimeHint => '에코 사이의 시간(박자 단위)이며 곡의 BPM에 맞춰요.';

  @override
  String get effectsFeedback => '피드백';

  @override
  String get effectsPingPong => '핑퐁';

  @override
  String get effectsPingPongHint => '에코가 왼쪽과 오른쪽을 번갈아 가요.';

  @override
  String get effectsTone => '톤';

  @override
  String get effectsRate => '속도';

  @override
  String get effectsDepth => '깊이';

  @override
  String get effectsLowPass => '로우패스';

  @override
  String get effectsWowFlutter => '와우 & 플러터';

  @override
  String get effectsDrive => '드라이브';

  @override
  String get effectsCrackle => 'LP 잡음';

  @override
  String get effectsCrackleHint => '무작위로 딱딱 튀는 소리를 더해요.';

  @override
  String get effectsLowPassHint => '높은 주파수를 깎아 더 어둡고 먹먹하게 들려요.';

  @override
  String get effectsWowFlutterHint => '음정이 흔들려 음이 살짝 어긋나게 들려요.';

  @override
  String get effectsDriveHint => '배음 왜곡을 더해 더 따뜻하고 거칠게 들려요.';

  @override
  String get effectsHissHint => '음악 아래에 일정한 고음 잡음을 더해요.';

  @override
  String get effectsHighCutHint => '리버브의 높은 주파수를 깎아요.';

  @override
  String get effectsSizeHint => '공간 크기를 정해 반사음이 더 넓게 퍼져요.';

  @override
  String get effectsFeedbackHint => '각 에코를 다시 넣어 반복이 더 이어져요.';

  @override
  String get effectsToneHint => '에코를 어둡게에서 밝게 걸러요.';

  @override
  String get effectsChorusRateHint => '음정 변조의 속도예요.';

  @override
  String get effectsChorusDepthHint => '음정 변조의 양이에요. 복사음이 더 많이 어긋나요.';

  @override
  String get effectsFlangerRateHint => '스윕 속도예요.';

  @override
  String get effectsFlangerDepthHint => '스윕 범위예요.';

  @override
  String get effectsFlangerFeedbackHint => '스윕을 다시 넣어 더 금속성으로 울려요.';

  @override
  String get effectsCutHint => '가운데 소리를 줄이는 정도(dB)예요.';

  @override
  String get effectsHiss => '테이프 잡음';

  @override
  String get effectsBand => '대역';

  @override
  String get effectsBandHint => '가운데에서 잘라내는 주파수 범위예요. 좁게는 악기를 더 남기고, 넓게는 목소리를 더 지워요.';

  @override
  String get effectsBandNarrow => '좁게';

  @override
  String get effectsBandNormal => '보통';

  @override
  String get effectsBandWide => '넓게';

  @override
  String get effectsCut => '감소량';

  @override
  String get effectsMonoBass => '모노 베이스';

  @override
  String get effectsMonoBassHint => '이 주파수 아래를 모노로 유지해 저음이 단단해져요.';

  @override
  String get effectsThreshold => '임계값';

  @override
  String get effectsThresholdHint => '이 음량을 넘는 소리를 낮춰요. 임계값이 낮을수록 곡이 더 고르게 돼요.';

  @override
  String get effectsRatio => '비율';

  @override
  String get effectsRatioHint => '큰 소리를 얼마나 세게 낮출지예요. 4:1이면 임계값을 4 dB 넘는 소리가 1 dB로 나와요.';

  @override
  String effectsRatioValue(String value) {
    return '$value:1';
  }

  @override
  String get effectsAttack => '어택';

  @override
  String get effectsAttackHint => '큰 소리를 얼마나 빨리 낮출지예요. 어택이 느리면 드럼 타격이 살아요.';

  @override
  String get effectsRelease => '릴리스';

  @override
  String get effectsReleaseHint => '큰 소리 뒤에 얼마나 빨리 풀어 줄지예요.';

  @override
  String get effectsCompressorSettingsNote => '타일의 양은 원음과 섞는 비율이에요. 메이크업 게인은 자동이라 음량이 거의 같아요.';

  @override
  String get effectsEightDRateHint => '머리 주위를 도는 속도예요. 0.1 Hz면 한 바퀴에 10초가 걸려요.';

  @override
  String get effectsEightDSync => '박자에 맞추기';

  @override
  String get effectsEightDSyncHint => '속도를 맞춰 한 바퀴가 곡의 마디 단위가 되게 해요.';

  @override
  String get effectsEightDSettingsNote => '타일의 양은 소리가 머리 주위로 얼마나 멀리 움직일지 정해요. 헤드폰이 가장 좋아요.';

  @override
  String get effectsFilterType => '종류';

  @override
  String get effectsFilterTypeHint => '로우패스는 고음을, 하이패스는 저음을 깎고, 밴드패스는 중간만 남겨요.';

  @override
  String get effectsHighPass => '하이패스';

  @override
  String get effectsBandPass => '밴드패스';

  @override
  String get effectsResonance => '레조넌스';

  @override
  String get effectsResonanceHint => '차단 주파수 부근을 강조해 필터가 더 날카롭게 들려요.';

  @override
  String get effectsFilterSettingsNote => '타일의 양은 차단 주파수를 움직여요. 클수록 더 많이 깎아요.';

  @override
  String effectsAbove(String frequency) {
    return '$frequency 이상';
  }

  @override
  String effectsFrequencyRange(String low, String high) {
    return '$low–$high';
  }

  @override
  String get effectsPhaserRateHint => '스윕 속도예요.';

  @override
  String get effectsPhaserDepthHint => '스윕 범위예요.';

  @override
  String get effectsPhaserFeedbackHint => '스윕을 다시 넣어 소용돌이가 더 울려요.';

  @override
  String get effectsStages => '스테이지';

  @override
  String get effectsStagesHint => '스윕의 노치 수예요. 스테이지가 많을수록 더 깊게 소용돌이쳐요.';

  @override
  String get effectsBeatQuarter => '¼박';

  @override
  String get effectsBeatHalf => '½박';

  @override
  String get effectsBeatThreeQuarters => '¾박';

  @override
  String get effectsBeatOne => '1박';

  @override
  String effectsSeconds(String value) {
    return '$value초';
  }

  @override
  String effectsMilliseconds(String value) {
    return '$value ms';
  }

  @override
  String effectsBelow(String frequency) {
    return '$frequency 이하';
  }

  @override
  String get effectsNone => '없음';

  @override
  String get effectsEndDark => '어둡게';

  @override
  String get effectsEndBright => '밝게';

  @override
  String get effectsEndSmall => '작게';

  @override
  String get effectsEndBig => '크게';

  @override
  String get effectsEndOneEcho => '에코 1번';

  @override
  String get effectsEndManyEchoes => '에코 여러 번';

  @override
  String get effectsEndSlow => '느리게';

  @override
  String get effectsEndFast => '빠르게';

  @override
  String get effectsEndLight => '얕게';

  @override
  String get effectsEndDeep => '깊게';

  @override
  String get effectsEndSoft => '부드럽게';

  @override
  String get effectsEndMetallic => '금속성';

  @override
  String get effectsEndClear => '또렷하게';

  @override
  String get effectsEndDull => '먹먹하게';

  @override
  String get effectsEndSteady => '안정적';

  @override
  String get effectsEndWobbly => '흔들림';

  @override
  String get effectsEndClean => '깨끗하게';

  @override
  String get effectsEndWarm => '따뜻하게';

  @override
  String get effectsEndALot => '많이';

  @override
  String get effectsEndGentle => '약하게';

  @override
  String get effectsEndHard => '강하게';

  @override
  String get effectsEndSmooth => '부드럽게';

  @override
  String get effectsEndRinging => '울림';

  @override
  String get effectsEndSharp => '날카롭게';

  @override
  String get soundTitle => '이퀄라이저';

  @override
  String soundPlayingOn(String output) {
    return '재생 중인 출력: $output';
  }

  @override
  String get soundOutputPhone => '휴대전화 스피커';

  @override
  String get soundOutputWired => '유선';

  @override
  String get soundOutputUsb => 'USB';

  @override
  String get soundOutputsLabel => '편집할 출력 장치';

  @override
  String get soundChipPlayingNow => '지금 재생 중';

  @override
  String get soundChipNotPlaying => '연결하면 자체 설정을 써요';

  @override
  String get soundChipOptions => '옵션 표시';

  @override
  String get soundNoteApplies => '변경사항은 바로 적용돼요.';

  @override
  String soundNoteNewDevice(String output) {
    return '$output은(는) 처음이라 플랫으로 시작해요. 변경사항은 바로 적용돼요.';
  }

  @override
  String soundNoteNotConnected(String output) {
    return '$output이(가) 연결돼 있지 않아요. 연결하면 자체 설정을 써요.';
  }

  @override
  String soundNoteNotConnectedBluetooth(String output) {
    return '$output(Bluetooth)이(가) 연결돼 있지 않아요. 연결하면 자체 설정을 써요.';
  }

  @override
  String get soundViewLabel => '이퀄라이저 보기';

  @override
  String get soundViewSimple => '간단';

  @override
  String get soundViewAdvanced => '고급';

  @override
  String get soundEqualizer => '이퀄라이저';

  @override
  String soundEqOn(String preset) {
    return '켬 · $preset';
  }

  @override
  String soundEqOnWithAutoEq(String preset) {
    return '켬 · $preset + AutoEq';
  }

  @override
  String get soundEqOff => '끔 · 소리가 그대로 재생돼요';

  @override
  String get soundPresetsLabel => '프리셋';

  @override
  String get soundPresetFlat => '플랫';

  @override
  String get soundPresetBass => '저음 강화';

  @override
  String get soundPresetVocal => '보컬';

  @override
  String get soundPresetTreble => '고음 강화';

  @override
  String get soundPresetClassical => '클래식';

  @override
  String get soundPresetNight => '늦은 밤';

  @override
  String get soundPresetCustom => '사용자 설정';

  @override
  String soundPresetReplacedCustom(String preset) {
    return '$preset이(가) 내 사용자 설정 점을 대체했어요.';
  }

  @override
  String get soundSourceResponse => '주파수 응답';

  @override
  String soundSourceParametric(int count, int max) {
    return '파라메트릭 · 점 $max개 중 $count개';
  }

  @override
  String soundAutoEqChip(String model, String source) {
    return 'AutoEq · $model ($source)';
  }

  @override
  String get soundAutoEqRemove => '삭제';

  @override
  String get soundBass => '저음';

  @override
  String get soundTreble => '고음';

  @override
  String get soundPreamp => '프리앰프';

  @override
  String get soundPreampAuto => '자동';

  @override
  String soundDbValue(String value) {
    return '$value dB';
  }

  @override
  String get soundPreampCaption => '프리앰프는 강조할 여유가 생기도록 전체 소리를 낮춰요. 자동이 알아서 설정해요.';

  @override
  String soundPointHint(int max) {
    return '그래프를 눌러 점을 추가하세요(최대 $max개). 점을 끌어 옮기고, 두 손가락으로 벌리거나 오므려 폭을 조절하세요.';
  }

  @override
  String soundPointSummary(String frequency, String gain, String q) {
    return '$frequency · $gain · Q $q';
  }

  @override
  String soundPointLabel(int number, String summary) {
    return '점 $number: $summary';
  }

  @override
  String soundRemovePoint(int number) {
    return '점 $number 삭제';
  }

  @override
  String get soundWidth => '폭 (Q)';

  @override
  String get soundWidthWide => '넓게';

  @override
  String get soundWidthNarrow => '좁게';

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
  String get soundDistortsAbove => '이 위는 왜곡';

  @override
  String get soundHeadroom => '헤드룸';

  @override
  String soundPointTooltip(String frequency, String gain) {
    return '$frequency · $gain';
  }

  @override
  String soundPinchWider(String q) {
    return 'Q $q · 더 넓게';
  }

  @override
  String soundPinchNarrower(String q) {
    return 'Q $q · 더 좁게';
  }

  @override
  String get soundReleaseToRemove => '놓으면 삭제';

  @override
  String soundMaxPoints(int max) {
    return '점은 최대 $max개예요. 하나를 삭제하고 추가하세요.';
  }

  @override
  String get soundPointRemoved => '점을 삭제했어요';

  @override
  String get soundClipTitle => '일부 곡은 소리가 왜곡될 수 있어요.';

  @override
  String soundClipBody(String amount) {
    return '리미터가 피크를 잡아 주며, 프리앰프를 $amount dB 낮춰도 돼요.';
  }

  @override
  String get soundLowerPreamp => '프리앰프 낮추기';

  @override
  String soundPreampLowered(String value) {
    return '프리앰프를 $value dB로 낮췄어요';
  }

  @override
  String get soundFindHeadphones => '내 헤드폰 찾기';

  @override
  String get soundFindHeadphonesSubtitle => 'AutoEq가 내 모델의 소리를 보정해요. 오프라인에서 작동해요.';

  @override
  String get soundAutoEqSpeakerNote => '헤드폰 전용이에요. 휴대전화 스피커에는 안 돼요.';

  @override
  String get soundHeadphoneCorrection => '헤드폰 보정';

  @override
  String get soundCorrectionRemoved => '헤드폰 보정을 삭제했어요';

  @override
  String soundAutoEqOn(String output, String model) {
    return '$output에 AutoEq 켬: $model';
  }

  @override
  String get soundLevelling => '음량 평준화';

  @override
  String get soundLevellingSubtitle => '작은 곡과 큰 곡을 비슷한 음량으로 재생해요';

  @override
  String get soundTarget => '목표';

  @override
  String get soundTargetLabel => '목표 음량';

  @override
  String get soundTargetQuiet => '조용하게';

  @override
  String get soundTargetNormal => '보통';

  @override
  String get soundTargetLoud => '크게';

  @override
  String get soundTargetCaption => 'LUFS는 곡이 평균적으로 얼마나 크게 들리는지 나타내는 단위예요.';

  @override
  String get soundSoftening => '큰 소리 부드럽게';

  @override
  String get soundSofteningSubtitle => '곡 안에서 소리가 큰 부분도 고르게 해요';

  @override
  String get soundFooter => '변경사항은 출력 장치마다 따로 저장돼요.';

  @override
  String get soundResetOutput => '이 출력 장치 초기화';

  @override
  String soundResetDone(String output) {
    return '$output을(를) 기본 소리로 되돌렸어요';
  }

  @override
  String get soundForgetHint => 'Bluetooth 기기를 길게 누르면 지울 수 있어요.';

  @override
  String get soundForgetDevice => '이 기기 지우기';

  @override
  String soundForgot(String output) {
    return '$output과(와) 소리 설정을 지웠어요';
  }

  @override
  String soundForgetRefused(String output) {
    return '$output에서 재생 중이라 지울 수 없어요.';
  }

  @override
  String soundNewDevice(String output) {
    return '$output 연결됨. 자체 설정으로 플랫부터 시작해요.';
  }

  @override
  String get soundCopySettings => '설정 복사';

  @override
  String soundCopyTitle(String output) {
    return '$output에 설정 복사';
  }

  @override
  String get soundCopySubtitle => '이퀄라이저, 헤드폰 보정, 음량 평준화예요. 나중에 바꿀 수 있어요.';

  @override
  String get soundCopyEqOff => '이퀄라이저 끔';

  @override
  String soundCopyWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String soundCopyWithLevelling(String sound, String target) {
    return '$sound · 평준화 $target';
  }

  @override
  String soundCopied(String from, String to) {
    return '$from의 설정을 $to에 복사했어요';
  }

  @override
  String get soundSettingsLevelling => '음량 평준화';

  @override
  String get soundSettingsLevellingSubtitle => '작은 곡과 큰 곡을 비슷한 음량으로 재생해요';

  @override
  String get soundSettingsGroup => '사운드';

  @override
  String autoEqSubtitle(String output) {
    return '$output의 헤드폰 소리를 보정해요. 측정값은 AutoEq 프로젝트에서 가져왔어요.';
  }

  @override
  String get autoEqSearchHint => '헤드폰 모델, 예: HD 600';

  @override
  String get autoEqSearchLabel => '헤드폰 모델 검색';

  @override
  String get autoEqPopular => '인기 모델';

  @override
  String get autoEqResults => '결과';

  @override
  String autoEqRowSubtitle(String fit, String source, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '필터 $count개');
    return '$fit · 측정: $source · $_temp0';
  }

  @override
  String get autoEqFitOverEar => '오버이어';

  @override
  String get autoEqFitInEar => '인이어';

  @override
  String get autoEqFitEarbud => '이어버드';

  @override
  String get autoEqApplied => '켬';

  @override
  String autoEqNoMatch(String query) {
    return '“$query”에 맞는 헤드폰이 없어요';
  }

  @override
  String get autoEqNoMatchHint => '맞춤법을 확인하거나 브랜드로 검색해 보세요.';

  @override
  String autoEqShowingFirst(int count) {
    return '처음 $count개를 표시해요. 더 입력하면 좁혀져요.';
  }

  @override
  String get autoEqLoading => '헤드폰 모델을 불러오는 중';

  @override
  String get autoEqLoadFailed => '헤드폰 목록을 불러오지 못했어요';

  @override
  String get autoEqCredit => 'Jaakko Pasanen의 AutoEq(MIT 라이선스). 측정: oratory1990, crinacle 외 리뷰어.';

  @override
  String get playlistImportMenu => '재생목록 가져오기';

  @override
  String playlistImportedTitle(String name) {
    return '‘$name’ 가져옴';
  }

  @override
  String playlistImportSummaryMissing(int found, int total, int missing) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total곡');
    String _temp1 = intl.Intl.pluralLogic(missing, locale: localeName, other: '$missing곡');
    return '$_temp0 중 $found곡을 찾았어요. $_temp1은 이 휴대전화에 없어요.';
  }

  @override
  String playlistImportSummaryAllFound(int found, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total곡');
    String _temp1 = intl.Intl.pluralLogic(total, locale: localeName, other: '모두', one: '그 곡은');
    return '$_temp0 중 $found곡을 찾았어요. $_temp1 이 휴대전화에 있어요.';
  }

  @override
  String playlistImportNameClash(String baseName, String name) {
    return '‘$baseName’ 재생목록이 이미 있어서 이름을 ‘$name’(으)로 했어요.';
  }

  @override
  String get playlistImportRename => '이름 바꾸기';

  @override
  String get playlistImportMissingHeader => '이 휴대전화에 없음';

  @override
  String playlistImportMissingNoteMade(int missing) {
    String _temp0 = intl.Intl.pluralLogic(missing, locale: localeName, other: '이 곡들은', one: '이 곡은');
    return '$_temp0 재생목록에서 빠져요. Music 폴더에 복사한 다음 파일을 다시 가져오세요.';
  }

  @override
  String playlistImportMissingNoteNothing(int missing) {
    String _temp0 = intl.Intl.pluralLogic(missing, locale: localeName, other: '그 곡들을', one: '그 곡을');
    return '$_temp0 Music 폴더에 복사한 다음 파일을 다시 가져오세요.';
  }

  @override
  String get playlistImportNothingTitle => '가져온 곡 없음';

  @override
  String playlistImportNothingSummary(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '‘$name’의 $total곡 중 이 휴대전화에 있는 곡이 없어요.',
      one: '‘$name’의 유일한 곡이 이 휴대전화에 없어요.',
    );
    return '$_temp0';
  }

  @override
  String playlistImportUnreadableTitle(String fileName) {
    return '‘$fileName’을(를) 읽지 못했어요';
  }

  @override
  String get playlistImportUnreadableSummary => '파일이 손상됐거나 비어 있을 수 있어요. 재생목록을 만들지 않았어요.';

  @override
  String get playlistImportDone => '완료';

  @override
  String get playlistImportOpen => '재생목록 열기';

  @override
  String get playlistImportOk => '확인';

  @override
  String playlistImportNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get playlistImportFallbackName => '재생목록';

  @override
  String get playlistImportFailed => '재생목록을 가져오지 못했어요.';

  @override
  String get playlistImportTryAgain => '다시 시도';

  @override
  String get backupSettingsGroup => '백업';

  @override
  String get backupSettingsRowTitle => '재생목록과 설정 백업';

  @override
  String get backupSettingsRowSubtitle => '볼 수 있는 폴더에 저장';

  @override
  String get backupSettingsRowFailed => '마지막 백업에 실패했어요. 눌러서 해결하세요.';

  @override
  String get backupRestoreRowTitle => '백업에서 복원';

  @override
  String get backupPageTitle => '백업';

  @override
  String get backupStatusSafeTitle => '재생목록과 설정이 백업돼 있어요';

  @override
  String get backupStatusOffTitle => '자동 백업이 꺼져 있어요';

  @override
  String backupStatusLastBody(String when, String folder) {
    return '마지막 백업: $when. 파일은 $folder에 있어 어떤 파일 관리자에서도 볼 수 있어요.';
  }

  @override
  String get backupStatusNoneTitle => '아직 백업이 없어요';

  @override
  String get backupStatusNoneAutoBody => '재생목록, 즐겨찾기, 평점이 생기면 앱이 첫 백업을 알아서 만들어요.';

  @override
  String get backupStatusNoneNoFolderBody => '먼저 이 휴대전화의 폴더를 선택하세요. 백업이 거기에 저장돼요.';

  @override
  String get backupStatusNoneOffBody => '자동 백업이 꺼져 있어요. 지금 백업해 재생목록과 설정을 지키세요.';

  @override
  String get backupStatusFailedTitle => '마지막 백업에 실패했어요';

  @override
  String backupStatusFailedBody(String folder) {
    return '백업하지 못했어요. 앱이 $folder에 저장할 수 없어요. 폴더가 삭제됐거나 SD 카드를 뺐을 수 있어요. 이 휴대전화의 재생목록과 설정은 괜찮아요.';
  }

  @override
  String get backupChooseFolder => '폴더 선택';

  @override
  String get backupTryAgain => '다시 시도';

  @override
  String get backupNow => '지금 백업';

  @override
  String get backupNowBusy => '백업 중…';

  @override
  String get backupAutoHeader => '자동 백업';

  @override
  String get backupAutoSwitch => '자동으로 백업';

  @override
  String backupAutoDailySubtitle(int count) {
    return '하루에 한 번, 앱이 닫혀 있어도 백업해요. 최근 $count개를 보관해요.';
  }

  @override
  String backupAutoWeeklySubtitle(int count) {
    return '일주일에 한 번, 앱이 닫혀 있어도 백업해요. 최근 $count개를 보관해요.';
  }

  @override
  String get backupAutoOffSubtitle => '꺼짐. ‘지금 백업’으로 만드세요.';

  @override
  String get backupAutoNoFolderSubtitle => '폴더를 선택하면 시작해요';

  @override
  String get backupAutoOffNoFolderSubtitle => '끔';

  @override
  String get backupHowOften => '주기';

  @override
  String get backupEveryDay => '매일';

  @override
  String get backupEveryWeek => '매주';

  @override
  String get backupFolderSubtitle => '백업 폴더';

  @override
  String get backupFolderCantSave => '여기에 저장할 수 없음';

  @override
  String get backupFolderNone => '아직 선택한 폴더 없음';

  @override
  String get backupFolderChange => '변경';

  @override
  String get backupFolderChoose => '선택';

  @override
  String get backupHoldsHeader => '백업에 담기는 것';

  @override
  String get backupHoldsPlaylists => '재생목록';

  @override
  String get backupHoldsFavourites => '즐겨찾기';

  @override
  String get backupHoldsRatings => '평점';

  @override
  String get backupHoldsTagFixes => '태그 수정';

  @override
  String get backupHoldsAnalysis => '곡 분석';

  @override
  String backupAnalysisSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0';
  }

  @override
  String get backupAnalysisNone => '아직 없음';

  @override
  String get backupAnalysisAddedNote => '이 휴대전화에서 아직 분석하지 않은 곡에 추가돼요';

  @override
  String get backupAnalysisSomeNote => '나머지는 이미 분석됐거나 바뀌었거나 이 휴대전화에 없어요';

  @override
  String get backupAnalysisZeroNote => '그 곡들은 이미 분석됐거나 바뀌었거나 이 휴대전화에 없어요';

  @override
  String get backupHoldsChords => '코드';

  @override
  String backupChordsSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0';
  }

  @override
  String get backupChordsNone => '아직 없음';

  @override
  String get backupChordsAddedNote => '이 휴대전화에서 아직 코드가 없는 곡에 추가돼요';

  @override
  String get backupChordsSomeNote => '나머지는 이 휴대전화에 이미 코드가 있거나 곡이 없어요';

  @override
  String get backupChordsZeroNote => '이 곡들은 이 휴대전화에 이미 코드가 있거나 곡이 없어요';

  @override
  String get backupHoldsSettings => '설정';

  @override
  String get backupHoldsAll => '전체';

  @override
  String get backupHoldsSounds => '내 사운드';

  @override
  String get backupHoldsSoundsNote => 'EQ & FX의 내 사운드';

  @override
  String backupSoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '사운드 $count개',
      zero: '없음',
    );
    return '$_temp0';
  }

  @override
  String get backupHoldsProgressions => '내 코드 진행';

  @override
  String backupProgressionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '진행 $count개',
      zero: '없음',
    );
    return '$_temp0';
  }

  @override
  String get backupMusicNotCopied => '음악 파일은 복사하지 않아요. 제자리에 그대로 있어요.';

  @override
  String backupBeforeRestoreTitle(String when) {
    return '$when · 복원 전';
  }

  @override
  String get backupRecentHeader => '최근 백업';

  @override
  String backupRecentNone(String fileName) {
    return '백업은 $fileName 같은 이름으로 여기에 표시돼요.';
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
    return '오늘 $time';
  }

  @override
  String backupWhenYesterday(String time) {
    return '어제 $time';
  }

  @override
  String backupWhenDay(String date, String time) {
    return '$date $time';
  }

  @override
  String backupWhenTodayInSentence(String time) {
    return '오늘 $time';
  }

  @override
  String backupWhenYesterdayInSentence(String time) {
    return '어제 $time';
  }

  @override
  String get backupOpenRestoreSubtitle => '백업을 골라 내용을 먼저 확인하세요';

  @override
  String backupSavedSnack(String folder, String fileName) {
    return '$folder/$fileName에 백업했어요';
  }

  @override
  String get backupNothingToSaveSnack => '백업할 것이 아직 없어요. 먼저 재생목록을 만들거나, 즐겨찾기를 추가하거나, 평점을 주세요.';

  @override
  String get backupUnchangedSnack => '지난 백업 이후 바뀐 것이 없어 새 파일을 만들지 않았어요.';

  @override
  String backupFailedSnack(String folder) {
    return '백업하지 못했어요. 앱이 $folder에 저장할 수 없어요.';
  }

  @override
  String backupFolderShownSnack(String folder) {
    return '$folder의 백업을 표시해요';
  }

  @override
  String backupFolderChangedSnack(String folder) {
    return '새 백업은 $folder에 저장돼요. 이전 백업은 그대로 있어요.';
  }

  @override
  String backupFolderPickedSnack(String folder) {
    return '백업은 $folder에 저장돼요';
  }

  @override
  String get backupRestoreIntro => '백업을 선택하세요. 바뀌기 전에 내용을 확인해요.';

  @override
  String backupRestoreInFolder(String folder) {
    return '$folder에 있음';
  }

  @override
  String get backupChooseFile => '백업 파일 선택…';

  @override
  String get backupChooseFileSubtitle => '다른 폴더나 이전 휴대전화의 백업';

  @override
  String backupRestoreNoneTitle(String folder) {
    return '$folder에 백업이 없어요';
  }

  @override
  String get backupRestoreNoneBody => '이전 휴대전화의 백업은 Download 같은 다른 폴더에 있을 수 있어요.';

  @override
  String get backupRestoreNoFolderTitle => '아직 선택한 백업 폴더 없음';

  @override
  String get backupRestoreNoFolderBody => '백업이 있는 폴더나 백업 파일 하나를 선택하세요.';

  @override
  String backupRestoreListFailed(String folder) {
    return '앱이 $folder을(를) 열 수 없어요';
  }

  @override
  String get backupChangeFolder => '폴더 변경';

  @override
  String get backupRestoreListFailedBody => '대신 백업 파일을 선택하세요.';

  @override
  String get backupRestoreConfirmTitle => '이 백업을 복원할까요?';

  @override
  String backupRestoreFileLine(String when, String fileName) {
    return '$when · $fileName';
  }

  @override
  String get backupRestoreWarningStrong => '현재 재생목록, 즐겨찾기, 평점, 태그 수정, 설정이 교체돼요.';

  @override
  String get backupRestoreWarningStrongWithSounds =>
      '현재 재생목록, 즐겨찾기, 평점, 태그 수정, 설정, EQ & FX의 내 사운드가 교체돼요.';

  @override
  String get backupRestoreWarningStrongWithProgressions =>
      '현재 재생목록, 즐겨찾기, 평점, 태그 수정, 설정, EQ & FX의 내 사운드, 내 코드 진행이 교체돼요.';

  @override
  String get backupRestoreWarningRest => '음악 파일은 건드리지 않아요. 앱이 먼저 지금 상태를 백업하므로 되돌릴 수 있어요.';

  @override
  String get backupCancel => '취소';

  @override
  String get backupRestoreAction => '복원';

  @override
  String get backupRestoring => '복원 중…';

  @override
  String get backupWrongNotBackupTitle => '이 앱의 백업이 아니에요';

  @override
  String backupWrongNotBackupBody(String fileName) {
    return '“$fileName”에는 이 앱이 읽을 수 있는 재생목록이나 설정이 없어요.';
  }

  @override
  String get backupWrongDamagedTitle => '백업이 손상됐어요';

  @override
  String backupWrongDamagedBody(String fileName) {
    return '“$fileName”을(를) 열 수 없어요. 복사하다가 잘렸을 수 있어요.';
  }

  @override
  String get backupWrongNewerTitle => '더 새 버전의 앱에서 만든 백업이에요';

  @override
  String backupWrongNewerBody(String fileName) {
    return '앱을 업데이트한 다음 “$fileName”을(를) 다시 시도하세요.';
  }

  @override
  String get backupNothingChangedTitle => '아무것도 바뀌지 않았어요';

  @override
  String get backupNothingChangedBody =>
      '재생목록, 즐겨찾기, 평점, 메모, 태그 수정, 설정, EQ & FX의 내 사운드, 내 코드 진행은 그대로예요.';

  @override
  String get backupChooseAnother => '다른 파일 선택';

  @override
  String get backupOk => '확인';

  @override
  String backupOpenFailedSnack(String fileName) {
    return '$fileName을(를) 열지 못했어요. 다시 시도하세요.';
  }

  @override
  String get backupRestoreFailedSnack => '복원하지 못했어요. 바뀐 것이 없어요.';

  @override
  String get backupDoneTitle => '백업을 복원했어요';

  @override
  String backupDoneFrom(String when, String fileName) {
    return '$when 백업 · $fileName';
  }

  @override
  String get backupDoneWhatCameBack => '복원된 항목';

  @override
  String get backupDoneMusicNotTouched => '음악 파일은 건드리지 않았어요.';

  @override
  String get backupDoneFoldersNotInBackup => '선택한 음악 폴더는 백업에 들어 있지 않아요. 설정 › 음악 폴더에서 확인할 수 있어요.';

  @override
  String get backupUndoRestore => '복원 실행취소';

  @override
  String get backupDone => '완료';

  @override
  String get backupUndoFailedSnack => '복원을 실행취소하지 못했어요';

  @override
  String get backupUndoneSnack => '복원 전 상태로 되돌렸어요';

  @override
  String get backupUndoneAnalysisStaysSnack => '이전 상태로 되돌렸어요. 곡 분석은 유지돼요.';

  @override
  String get backupUndoneAnalysisAndChordsStaySnack => '이전 상태로 되돌렸어요. 곡 분석과 코드는 유지돼요.';

  @override
  String get backupUndoneChordsStaySnack => '이전 상태로 되돌렸어요. 코드는 유지돼요.';

  @override
  String get backupMissingHeader => '이 휴대전화에 없음';

  @override
  String backupMissingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '백업의 $count곡이 이 휴대전화에 없어요. 그 곡에 속한 내용은 제외했어요.',
    );
    return '$_temp0';
  }

  @override
  String get backupMissingPlaylistSongs => '재생목록의 곡';

  @override
  String get backupMissingPlays => '재생 기록';

  @override
  String backupMissingSong(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String backupMissingShowAll(int count) {
    return '$count개 모두 보기';
  }

  @override
  String get tagEditorMenuItem => '태그 편집';

  @override
  String get tagEditorEditAlbum => '태그 편집';

  @override
  String tagEditorEditAlbumLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡 전체 태그 편집',
      one: '이 곡의 태그 편집',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorTitleOne => '태그 편집';

  @override
  String tagEditorTitleMany(int count) {
    return '$count곡 편집';
  }

  @override
  String get tagEditorSave => '저장';

  @override
  String tagEditorSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0';
  }

  @override
  String get tagEditorPickedSongs => '선택한 곡';

  @override
  String tagEditorShowAllSongs(int count) {
    return '$count곡 모두 보기';
  }

  @override
  String get tagEditorShowFewer => '간략히 보기';

  @override
  String get tagEditorBackupNoteTitle => '백업을 남겨요';

  @override
  String tagEditorBackupNoteBody(String folder) {
    return '파일이 바뀌기 전에 기존 태그를 $folder에 복사해요. 저장 직후에 실행취소할 수도 있어요.';
  }

  @override
  String get tagEditorBackupNoteNoFolder =>
      '파일이 바뀌기 전에 기존 태그를 백업 폴더에 복사해요. 폴더는 저장할 때 선택해요. 저장 직후에 실행취소할 수도 있어요.';

  @override
  String get tagEditorTagsHeader => '태그';

  @override
  String get tagEditorFieldTitle => '제목';

  @override
  String get tagEditorFieldArtist => '아티스트';

  @override
  String get tagEditorFieldAlbum => '앨범';

  @override
  String get tagEditorFieldAlbumArtist => '앨범 아티스트';

  @override
  String get tagEditorFieldGenre => '장르';

  @override
  String get tagEditorFieldYear => '연도';

  @override
  String get tagEditorFieldTrackNumber => '트랙 번호';

  @override
  String get tagEditorChanged => '변경됨';

  @override
  String tagEditorRevert(String field) {
    return '$field 변경 실행취소';
  }

  @override
  String tagEditorWas(String value) {
    return '이전: “$value”';
  }

  @override
  String tagEditorForAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡 모두에 적용',
      two: '두 곡 모두에 적용',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixed(String values, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '곡마다 달라요: $values. 입력하면 $count곡에 같은 값이 적용돼요.',
      two: '곡마다 달라요: $values. 입력하면 두 곡에 같은 값이 적용돼요.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixedMore(String shown, int count) {
    return '$shown 외 $count개';
  }

  @override
  String tagEditorQuoted(String value) {
    return '“$value”';
  }

  @override
  String get tagEditorEmptyValue => '(비어 있음)';

  @override
  String tagEditorMixedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '곡마다 제목이 유지돼요. $count곡에 같은 제목을 줄 때만 입력하세요.',
      two: '곡마다 제목이 유지돼요. 두 곡에 같은 제목을 줄 때만 입력하세요.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepDifferent => '서로 다른 값 유지';

  @override
  String get tagEditorNoYear => '연도 없음';

  @override
  String get tagEditorNoTrackNumber => '트랙 번호 없음';

  @override
  String get tagEditorTrackKeepsOwn => '곡마다 유지';

  @override
  String tagEditorTrackNow(String values) {
    return '현재: $values.';
  }

  @override
  String tagEditorTrackNowSomeWithout(String values, int count) {
    return '현재: $values ($count곡은 없음).';
  }

  @override
  String get tagEditorTrackAlone => '트랙 번호를 바꾸려면 그 곡만 편집하세요.';

  @override
  String get tagEditorEmpty => '비어 있음';

  @override
  String get tagEditorYearError => '2016처럼 연도 4자리를 입력하세요';

  @override
  String get tagEditorTrackNumberError => '3 또는 3/12처럼 트랙 번호를 입력하세요';

  @override
  String tagEditorRemoveJunk(String part) {
    return '제목에서 “$part”을(를) 삭제할까요?';
  }

  @override
  String get tagEditorRemove => '삭제';

  @override
  String tagEditorSplitArtistsAsk(int count) {
    return '아티스트가 $count명인 것 같아요. 나눠서 각자의 아티스트 페이지를 만들까요?';
  }

  @override
  String tagEditorSplitGenresAsk(int count) {
    return '장르가 $count개인 것 같아요. 나눌까요?';
  }

  @override
  String get tagEditorSplitArtistsNote =>
      '제안일 뿐이에요. AC/DC, Earth, Wind & Fire처럼 이름에 쉼표, &, /가 있는 경우도 있어요.';

  @override
  String get tagEditorSplitGenresNote => '제안일 뿐이에요. R&B, Drum & Bass처럼 장르에 /나 &가 있는 경우도 있어요.';

  @override
  String tagEditorSplitIntoArtists(int count) {
    return '아티스트 $count명으로 나누기';
  }

  @override
  String get tagEditorSplit => '나누기';

  @override
  String tagEditorSplitEachArtistsAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡에 “$example”처럼 한 이름에 아티스트가 여럿 있어요.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorSplitEachGenresAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡에 “$example”처럼 한 이름에 장르가 여럿 있어요.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorSplitEach => '각각 나누기';

  @override
  String tagEditorWillSplitArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡의 아티스트를 나눠요.');
    return '$_temp0';
  }

  @override
  String tagEditorWillSplitGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡의 장르를 나눠요.');
    return '$_temp0';
  }

  @override
  String get tagEditorDontSplit => '나누지 않기';

  @override
  String tagEditorArtistsLabel(int count) {
    return '아티스트 · $count';
  }

  @override
  String tagEditorGenresLabel(int count) {
    return '장르 · $count';
  }

  @override
  String tagEditorSavedAsArtists(int count) {
    return '파일에 아티스트 $count명으로 따로 저장돼요.';
  }

  @override
  String tagEditorSavedAsGenres(int count) {
    return '파일에 장르 $count개로 따로 저장돼요.';
  }

  @override
  String get tagEditorJoin => '한 이름으로 합치기';

  @override
  String get tagEditorAiNote =>
      'AI 태그(스타일, 분위기, 악기, 언어)는 여기에서 편집하지 않아요. 지금 재생 중 › 곡 정보에서 태그를 누르고 “틀렸나요?”를 사용하세요.';

  @override
  String get tagEditorDiscardTitle => '변경사항을 버릴까요?';

  @override
  String tagEditorDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡의 변경사항이 저장되지 않았어요. 파일은 그대로 유지돼요.',
      one: '이 곡의 변경사항이 저장되지 않았어요. 파일은 그대로 유지돼요.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepEditing => '계속 편집';

  @override
  String get tagEditorDiscard => '버리기';

  @override
  String tagEditorConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '파일 $count개에 변경사항을 저장할까요?',
      one: '이 파일에 변경사항을 저장할까요?',
    );
    return '$_temp0';
  }

  @override
  String tagEditorAlreadyMatch(String what, int count) {
    return '$what · $count곡은 이미 일치';
  }

  @override
  String tagEditorPickedSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '선택한 곡 $count개');
    return '$_temp0';
  }

  @override
  String tagEditorLineLabel(String field, String songs) {
    return '$field · $songs';
  }

  @override
  String tagEditorSplitInto(int count, String names) {
    return '$count개로 나누기: $names';
  }

  @override
  String tagEditorJoinedBack(String name) {
    return '한 이름으로 합침: $name';
  }

  @override
  String get tagEditorSplitSeparateArtists => '아티스트 여러 명으로 나누기';

  @override
  String get tagEditorSplitSeparateGenres => '장르 여러 개로 나누기';

  @override
  String get tagEditorRemoved => '삭제됨';

  @override
  String get tagEditorBackedUpFirst => '기존 태그를 먼저 백업해요';

  @override
  String tagEditorBackedUpTo(String path) {
    return '$path에 저장돼요. AI 태그 수정은 바뀌지 않아요.';
  }

  @override
  String get tagEditorCancel => '취소';

  @override
  String tagEditorSaveFiles(int count) {
    return '파일 $count개 저장';
  }

  @override
  String get tagEditorSaving => '저장 중…';

  @override
  String tagEditorSavingProgress(int done, int total) {
    return '$total개 중 $done개 저장 중…';
  }

  @override
  String get tagEditorSavedOne => '저장했어요. 기존 태그를 백업했어요.';

  @override
  String tagEditorSavedMany(int count) {
    return '파일 $count개를 저장했어요. 기존 태그를 백업했어요.';
  }

  @override
  String get tagEditorUndoneOne => '실행취소했어요. 파일에 기존 태그가 돌아왔어요.';

  @override
  String tagEditorUndoneMany(int count) {
    return '실행취소했어요. 파일 $count개에 기존 태그가 돌아왔어요.';
  }

  @override
  String tagEditorUndonePartly(int left, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$total개 중 $done개 파일을 되돌렸어요. 나머지는 새 태그를 유지해요.',
      one: '$total개 중 $done개 파일을 되돌렸어요. 나머지 하나는 새 태그를 유지해요.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorUndoFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '실행취소하지 못했어요. 파일은 새 태그를 유지해요.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultTitle(int saved, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total곡');
    return '$_temp0 중 $saved곡 저장';
  }

  @override
  String tagEditorResultSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡은 바꿀 수 없어 그대로 뒀어요.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorNothingChangedTitle => '바뀐 곡이 없어요';

  @override
  String tagEditorNothingChangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡 모두 바꿀 수 없었어요. 그대로 뒀어요.',
      one: '이 곡은 바꿀 수 없었어요. 그대로 뒀어요.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCouldntChangeHeader => '바꿀 수 없음';

  @override
  String tagEditorResultBackupTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '저장한 $count곡의 기존 태그를 백업했어요',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultBackupBody(String path) {
    return '$path에 있어요. 실행취소하면 되돌아와요.';
  }

  @override
  String get tagEditorOk => '확인';

  @override
  String get tagEditorNoFolderTitle => '먼저 백업 폴더를 선택하세요';

  @override
  String get tagEditorNoFolderBody => '파일이 바뀌기 전에 기존 태그를 거기에 복사해 두어 되돌릴 수 있어요.';

  @override
  String get tagEditorFolderFailedTitle => '기존 태그를 백업하지 못했어요';

  @override
  String get tagEditorFolderFailedBody => '아무것도 바뀌지 않았어요. 백업 폴더를 쓸 수 없어요. 다른 폴더를 선택한 다음 다시 저장하세요.';

  @override
  String get tagEditorChooseFolder => '폴더 선택';

  @override
  String tagEditorProblemFileType(String type) {
    return '$type 파일이에요. 앱이 이 형식에는 태그를 쓸 수 없어요.';
  }

  @override
  String get tagEditorProblemStorage => 'SD 카드에 있는 파일이라 이 앱이 바꾸지 못할 수 있어요.';

  @override
  String get tagEditorProblemAndroidTooOld =>
      '이 휴대전화는 Android 10 이하예요. 앱은 Android 11부터 파일을 바꿀 수 있어요.';

  @override
  String get tagEditorProblemSpace => '파일을 안전하게 바꾸기에는 휴대전화 여유 공간이 부족해요.';

  @override
  String get tagEditorProblemAccess => '앱이 이 파일을 바꾸는 것을 허용하지 않았어요.';

  @override
  String get tagEditorProblemNotFound => '파일이 없어요. 이동했거나 삭제했을 수 있어요.';

  @override
  String get tagEditorProblemRead => '파일의 태그를 읽지 못했어요.';

  @override
  String get tagEditorProblemWrite => '새 태그를 쓰지 못했어요.';

  @override
  String get tagEditorProblemVerify => '새 태그가 예상대로 다시 읽히지 않았어요.';

  @override
  String tagEditorProblemRestore(String path) {
    return '쓰기에 실패했고 기존 파일을 되돌리지 못했어요. 기존 곡은 $path에 있어요.';
  }

  @override
  String get tagEditorProblemRestoreKept =>
      '쓰기에 실패했고 기존 파일을 되돌리지 못했어요. 앱이 기존 곡을 보관하며 다음에 열 때 되돌릴지 물어요.';

  @override
  String get tagEditorProblemBrokenEarlier => '이 곡을 저장하는 중에 앱이 종료됐고, 아직 곡이 되돌려지지 않았어요.';

  @override
  String get tagEditorFieldLyrics => '가사';

  @override
  String get tagEditorLyricsHeader => '가사';

  @override
  String get tagEditorNoLyrics => '가사가 없어요. 여기에 입력하거나 붙여 넣으세요.';

  @override
  String get tagEditorKeepEachLyrics => '곡마다 가사 유지';

  @override
  String get tagEditorLyricsHelp => '일반 텍스트로 음악 파일 안에 저장돼요.';

  @override
  String get tagEditorLyricsFileWins => '음악 파일 안에 저장돼요. Suzu는 이 텍스트 대신 곡의 .lrc 파일을 보여 줘요.';

  @override
  String get tagEditorTimedLyricsWin => '음악 파일 안에 저장돼요. Suzu는 이 텍스트 대신 곡의 시간 정보 가사를 보여 줘요.';

  @override
  String tagEditorLyricsMixed(int count, int total) {
    return '$total곡 중 $count곡에 가사가 있어요. 입력하면 $total곡 모두에서 교체돼요.';
  }

  @override
  String tagEditorNewLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '새 가사 $count줄');
    return '$_temp0';
  }

  @override
  String get tagEditorCoverHeader => '커버';

  @override
  String get tagEditorFieldCover => '커버';

  @override
  String get tagEditorCoverInFile => '파일의 커버';

  @override
  String get tagEditorCoverInFileBody => '곡 안에 저장된 그림';

  @override
  String get tagEditorNoCoverInFile => '파일에 커버 없음';

  @override
  String get tagEditorNoCoverInFileBody => '앱이 기본 커버를 보여 줘요';

  @override
  String get tagEditorKeepEachCover => '곡마다 커버 유지';

  @override
  String tagEditorCoverCount(int count, int total) {
    return '$total곡 중 $count곡에 있음';
  }

  @override
  String get tagEditorChooseImage => '이미지 선택…';

  @override
  String get tagEditorChooseImageBody => '내 사진에서';

  @override
  String get tagEditorImagePicked => '내 사진에서 선택함';

  @override
  String get tagEditorRemoveCover => '커버 삭제';

  @override
  String get tagEditorRemoveCoverBody => '대신 기본 커버가 표시돼요';

  @override
  String get tagEditorNewCover => '새 이미지';

  @override
  String get tagEditorCoverRemoved => '삭제됨. 기본 커버가 표시돼요.';

  @override
  String get trimSongMenu => '곡 자르기';

  @override
  String get trimSongTitle => '곡 자르기';

  @override
  String get trimSongSave => '저장';

  @override
  String trimSongFacts(String artist, String length, String type) {
    return '$artist · $length · $type';
  }

  @override
  String get trimSongHint => '두 손잡이를 끌어 남길 부분을 고르세요. 두 손가락으로 벌려 확대하세요.';

  @override
  String get trimSongReading => '곡을 읽는 중…';

  @override
  String get trimSongWaveformFailed => '이 곡의 소리를 읽지 못했어요.';

  @override
  String get trimSongWaveformFailedBody => '파일이 손상됐을 수 있어요. 곡은 전처럼 재생돼요.';

  @override
  String get trimSongTryAgain => '다시 시도';

  @override
  String trimSongUnsupported(String type) {
    return '$type 파일은 아직 자를 수 없어요.';
  }

  @override
  String trimSongUnsupportedFile(String type) {
    return '이 $type 파일은 자를 수 없어요.';
  }

  @override
  String get trimSongUnsupportedBody => '대부분의 MP3, WAV, M4A, FLAC, OGG, Opus 곡은 자를 수 있어요.';

  @override
  String get trimSongAndroidTooOld => '곡을 자르려면 Android 11 이상이 필요해요.';

  @override
  String trimSongAndroidTooOldBody(String version) {
    return '이 휴대전화는 Android $version 버전이에요. 곡은 전처럼 재생돼요.';
  }

  @override
  String get trimSongStartHandle => '남길 부분의 시작';

  @override
  String get trimSongEndHandle => '남길 부분의 끝';

  @override
  String trimSongStartValue(String time) {
    return '시작 $time';
  }

  @override
  String trimSongEndValue(String time) {
    return '끝 $time';
  }

  @override
  String get trimSongPlayFromView => '보이는 부분의 가운데부터 재생';

  @override
  String trimSongKeptEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$secondsString초');
    return '남길 부분을 $_temp0 앞으로 이동';
  }

  @override
  String trimSongKeptLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$secondsString초');
    return '남길 부분을 $_temp0 뒤로 이동';
  }

  @override
  String get trimSongZoomOut => '축소';

  @override
  String get trimSongZoomIn => '확대';

  @override
  String get trimSongInView => '보이는 곡 부분';

  @override
  String trimSongRange(String start, String end) {
    return '$start~$end';
  }

  @override
  String get trimSongStart => '시작';

  @override
  String get trimSongEnd => '끝';

  @override
  String get trimSongNewLength => '새 길이';

  @override
  String trimSongOldLength(String length) {
    return '이전 $length';
  }

  @override
  String get trimSongPlay => '재생';

  @override
  String trimSongPlayLast(int seconds) {
    return '마지막 $seconds초 재생';
  }

  @override
  String get trimSongStop => '정지';

  @override
  String get trimSongTapTip => '남길 부분 안을 누르면 거기부터 재생돼요.';

  @override
  String get trimSongFineTune => '미세 조정';

  @override
  String trimSongStepBack(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '−$secondsString초';
  }

  @override
  String trimSongStepForward(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '+$secondsString초';
  }

  @override
  String trimSongStartEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$secondsString초');
    return '시작을 $_temp0 앞으로 이동';
  }

  @override
  String trimSongStartLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$secondsString초');
    return '시작을 $_temp0 뒤로 이동';
  }

  @override
  String trimSongEndEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$secondsString초');
    return '끝을 $_temp0 앞으로 이동';
  }

  @override
  String trimSongEndLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$secondsString초');
    return '끝을 $_temp0 뒤로 이동';
  }

  @override
  String trimSongConfirmTitle(String title, String length) {
    return '“$title”을(를) $length로 자를까요?';
  }

  @override
  String get trimSongConfirmBody => '잘라낸 부분은 파일에서 영구히 삭제돼요.';

  @override
  String get trimSongKeeps => '남길 부분';

  @override
  String get trimSongLength => '길이';

  @override
  String trimSongLengthChange(String oldLength, String newLength) {
    return '$oldLength → $newLength';
  }

  @override
  String get trimSongCancel => '취소';

  @override
  String get trimSongConfirmCut => '자르고 저장';

  @override
  String get trimSongTrimming => '자르는 중…';

  @override
  String trimSongDone(String title, String oldLength, String newLength) {
    return '‘$title’ 자름 · $oldLength → $newLength';
  }

  @override
  String trimSongFailed(String title) {
    return '‘$title’을(를) 자르지 못했어요.';
  }

  @override
  String get trimSongFileUnchanged => '파일은 바뀌지 않았어요.';

  @override
  String get trimSongNoSpace => '이 곡을 안전하게 자르기에는 휴대전화 여유 공간이 부족해요.';

  @override
  String trimSongRestoreFailed(String path) {
    return '쓰기에 실패했고 기존 파일을 되돌리지 못했어요. 기존 곡은 $path에 있어요.';
  }

  @override
  String get trimSongRestoreKept => '쓰기에 실패했고 기존 파일을 되돌리지 못했어요. 앱이 기존 곡을 보관하며 다음에 열 때 되돌릴지 물어요.';

  @override
  String get trimSongBrokenEarlier => '이 곡을 저장하는 중에 앱이 종료됐고, 아직 곡이 되돌려지지 않았어요.';

  @override
  String songRescueTitle(String title) {
    return '‘$title’을(를) 저장하는 중에 앱이 종료됐어요';
  }

  @override
  String get songRescueBody => '곡 파일이 중간에 잘렸어요. 앱에 이전의 곡 전체가 남아 있어요.';

  @override
  String get songRescuePutBack => '곡 되돌리기';

  @override
  String get songRescuePuttingBack => '되돌리는 중…';

  @override
  String get songRescueNotNow => '나중에';

  @override
  String songRescueDone(String title) {
    return '‘$title’이(가) 이전 상태로 돌아왔어요';
  }

  @override
  String songRescueDoneOtherFile(String title, String path) {
    return '‘$title’이(가) 이전 상태로 돌아왔어요. 그 자리에 있던 파일은 $path에 있어요.';
  }

  @override
  String songRescueFailedTitle(String title) {
    return '‘$title’을(를) 되돌리지 못했어요';
  }

  @override
  String songRescueSavedTitle(String title) {
    return '‘$title’이(가) 다른 폴더에 저장됐어요';
  }

  @override
  String songRescueCopyAt(String path) {
    return '원래 위치로 되돌릴 수 없었어요. 곡 전체는 $path에 있어요.';
  }

  @override
  String get songRescueCopyKept => '앱이 기존 곡을 보관하며 다음에 열 때 다시 물어요.';

  @override
  String songRescueOtherFileAt(String path) {
    return '그 자리에 있던 파일은 $path에 있어요.';
  }

  @override
  String get songRescueOk => '확인';

  @override
  String get trimSongOk => '확인';

  @override
  String get whatsNewTitle => '새로운 기능';

  @override
  String whatsNewRowSubtitle(String version) {
    return '버전 $version';
  }

  @override
  String get whatsNewPromiseTitle => '약속: 업데이트로 기능을 없애지 않아요';

  @override
  String get whatsNewPromiseBody => '큰 디자인 변경은 항상 직접 선택하며, 바꾸기 전까지 지금의 화면이 유지돼요.';

  @override
  String whatsNewVersion(String version) {
    return '버전 $version';
  }

  @override
  String get whatsNewFooter => '모든 버전과 바뀐 점이 여기에 있어요.';

  @override
  String get settingsGroupCar => '자동차와 Bluetooth';

  @override
  String get settingsBluetoothAutoPlay => 'Bluetooth 연결 시 재생 시작';

  @override
  String get batteryStillStopsTitle => '여전히 멈추나요? 방법 보기';

  @override
  String get batteryStillStopsSubtitle => 'Xiaomi와 일부 휴대전화에는 자체 절전 기능이 있어요';

  @override
  String get deleteFromPhone => '휴대전화에서 삭제';

  @override
  String deleteConfirmTitleOne(String title) {
    return '‘$title’을(를) 삭제할까요?';
  }

  @override
  String deleteConfirmTitleMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡을 삭제할까요?',
      one: '이 곡을 삭제할까요?',
    );
    return '$_temp0';
  }

  @override
  String deleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '휴대전화의 휴지통으로 이동해요. 실행취소할 수 있어요.',
    );
    return '$_temp0';
  }

  @override
  String get deleteConfirmCancel => '취소';

  @override
  String get deleteUndoDeleted => '삭제됨';

  @override
  String deleteUndoQuotedTitle(String title) {
    return '“$title”';
  }

  @override
  String deleteUndoSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0';
  }

  @override
  String get deleteUndoInTrash => '휴지통에 30일 보관';

  @override
  String deleteUndoStrip(String title) {
    return '‘$title’ 삭제함';
  }

  @override
  String deleteUndoButtonLabel(String what) {
    return '실행취소: $what 되돌리기';
  }

  @override
  String deleteAnnounceOne(String title) {
    return '‘$title’을(를) 휴대전화 휴지통으로 옮겼어요. 실행취소 버튼을 사용할 수 있어요.';
  }

  @override
  String deleteAnnounceMany(int count) {
    return '$count곡을 휴대전화 휴지통으로 옮겼어요. 실행취소 버튼을 사용할 수 있어요.';
  }

  @override
  String deleteUndoClosedAnnounce(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '실행취소를 닫았어요. 곡들은 휴대전화 휴지통에 남아요.',
      one: '실행취소를 닫았어요. 곡은 휴대전화 휴지통에 남아요.',
    );
    return '$_temp0';
  }

  @override
  String deleteRestoredOne(String title) {
    return '‘$title’ 복원함';
  }

  @override
  String deleteRestoredMany(int count) {
    return '$count곡 복원함';
  }

  @override
  String get deleteNeedsAndroid11 => '곡을 삭제하려면 Android 11 이상이 필요해요.';

  @override
  String selectionCount(int count) {
    return '$count개 선택됨';
  }

  @override
  String get selectionNone => '곡 선택';

  @override
  String get selectionClose => '선택 닫기';

  @override
  String get selectionSelectAll => '모두 선택';

  @override
  String selectionSelectAllLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '이 목록의 $count곡 모두 선택');
    return '$_temp0';
  }

  @override
  String get selectionDeselectAll => '모두 선택 해제';

  @override
  String get selectionDeselectAllLabel => '모든 곡 선택 해제';

  @override
  String get selectionTopBarLabel => '선택한 곡';

  @override
  String get selectionActionsLabel => '선택한 곡 작업';

  @override
  String get selectionAddToPlaylist => '재생목록에 추가';

  @override
  String get selectionDelete => '삭제';

  @override
  String get selectionRemove => '빼기';

  @override
  String get selectionMore => '더보기';

  @override
  String addManyTitle(int count) {
    return '$count곡을 추가할 곳…';
  }

  @override
  String addManyNamesTwo(String first, String second) {
    return '$first, $second';
  }

  @override
  String addManyNamesMore(String first, String second, int more) {
    return '$first, $second 외 $more곡';
  }

  @override
  String addManyNewHint(int count) {
    return '이름을 정하면 이 $count곡이 먼저 들어가요';
  }

  @override
  String addManyAllIn(int count) {
    return '$count곡 모두 이미 있음';
  }

  @override
  String addManySomeIn(int inCount, int count) {
    return '$count곡 중 $inCount곡 이미 있음';
  }

  @override
  String addManyAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$name에 $_temp0을 추가했어요';
  }

  @override
  String addManyAddedSomeIn(int count, String name, int already) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$name에 $_temp0을 추가했어요 · $already곡은 이미 있음';
  }

  @override
  String addManyNameSubtitle(int count) {
    return '선택한 $count곡이 먼저 들어가요.';
  }

  @override
  String get addToPlaylistPick => '재생목록을 고르세요';

  @override
  String addToPlaylistAddTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '재생목록 $count개');
    return '$_temp0에 추가';
  }

  @override
  String addToPlaylistRemoveFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '재생목록 $count개');
    return '$_temp0에서 빼기';
  }

  @override
  String get addToPlaylistSaveChanges => '변경사항 저장';

  @override
  String addToPlaylistAdded(String where) {
    return '$where에 추가했어요';
  }

  @override
  String addToPlaylistRemoved(String where) {
    return '$where에서 뺐어요';
  }

  @override
  String addToPlaylistQuoted(String name) {
    return '‘$name’';
  }

  @override
  String addToPlaylistTwo(String first, String second) {
    return '$first 및 $second';
  }

  @override
  String addToPlaylistCount(int count) {
    return '재생목록 $count개';
  }

  @override
  String playerSongFailedSkipped(String title) {
    return '‘$title’을(를) 재생할 수 없어 건너뛰었어요.';
  }

  @override
  String playerSongFailed(String title) {
    return '‘$title’을(를) 재생할 수 없어요.';
  }

  @override
  String get playerSongFailedNoTitleSkipped => '곡을 재생할 수 없어 건너뛰었어요.';

  @override
  String get playerSongFailedNoTitle => '이 곡을 재생할 수 없어요.';

  @override
  String get openedFileListName => '연 파일';

  @override
  String openedFileFailed(String name) {
    return '‘$name’을(를) 열지 못했어요.';
  }

  @override
  String get openedFileFailedNoName => '이 파일을 열지 못했어요.';

  @override
  String get nowPlayingStyleUnsure => '불확실';

  @override
  String get lyricsWithChords => '코드 포함';

  @override
  String get chordsTitle => '코드';

  @override
  String get chordsAnalysingFast => '고속 코드로 곡을 분석하는 중…';

  @override
  String get chordsAnalysingDetailed => '상세 코드로 곡을 분석하는 중…';

  @override
  String get chordsAnalysingText =>
      '고속 코드는 몇 초, 아주 긴 곡은 몇 분이 걸려요. 이 곡에 저장되므로 다시 할 필요가 없어요. 계속 음악을 들을 수 있어요.';

  @override
  String get chordsAnalysingDetailedText =>
      '상세 코드는 곡 길이만큼 걸려요. 이 곡에 저장되므로 다시 할 필요가 없어요. 계속 음악을 들을 수 있어요.';

  @override
  String chordsPercent(int percent) {
    return '$percent%';
  }

  @override
  String chordsPercentAndTime(int percent, String timeLeft) {
    return '$percent% · $timeLeft';
  }

  @override
  String get chordsStop => '중지';

  @override
  String get chordsUseFast => '이 곡은 고속 코드 사용';

  @override
  String get chordsNotAnalysed => '이 곡은 아직 분석하지 않았어요';

  @override
  String get chordsAnalyse => '곡 분석하기';

  @override
  String get chordsNone => '감지된 코드 없음';

  @override
  String get chordsNoneText => '말소리, 드럼, 잡음이 있으면 이럴 수 있어요.';

  @override
  String get chordsFailed => '이 곡을 분석하지 못했어요';

  @override
  String get chordsAiNote => 'AI가 감지했어요. 일부 코드는 틀릴 수 있어요.';

  @override
  String get chordsAiNoteShort => 'AI가 감지했으며 틀릴 수 있어요.';

  @override
  String get chordsGetDetailed => '상세 코드 받기';

  @override
  String get chordsDetailedFailed => '상세 코드를 만들지 못했어요.';

  @override
  String get chordsDetailedWaiting => '상세 코드는 다른 곡을 기다리는 중…';

  @override
  String chordsDetailedWorking(String progress) {
    return '상세 코드… $progress';
  }

  @override
  String chordsFastWorking(String progress) {
    return '고속 코드… $progress';
  }

  @override
  String get chordsDetailedReady => '상세 코드가 준비됐어요';

  @override
  String get chordsShowDetailed => '보기';

  @override
  String get chordsModelFast => '고속';

  @override
  String get chordsModelFastText => '작은 모델 ChordMini BTC를 써요. 기본 코드(M, m, 7, sus, aug, dim).';

  @override
  String get chordsModelDetailed => '상세';

  @override
  String get chordsModelDetailedText =>
      '큰 모델 Tsumugi Chords를 써요. C/E, add, alt 같은 코드도 알아요. 곡마다 몇 분 걸려요.';

  @override
  String chordsModelChip(String model) {
    return '$model 코드. 이 곡에서 변경';
  }

  @override
  String get chordsOfThisSong => '이 곡의 코드';

  @override
  String get chordProgression => '코드 진행';

  @override
  String chordProgressionName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'axis': 'Axis 진행',
      'fifties': '50년대 진행',
      'komuro': '코무로 진행',
      'turnaround': '턴어라운드',
      'circleOfFifths': '5도권 진행',
      'twoFiveOne': '투파이브원',
      'threeChords': '쓰리 코드',
      'royalRoad': '왕도 진행',
      'justTheTwoOfUs': 'Just the Two of Us 진행',
      'andalusian': '안달루시아 종지',
      'canon': '캐논 진행',
      'mixolydian': '믹솔리디안 뱀프',
      'twelveBarBlues': '12마디 블루스',
      'hopscotch': 'Hopscotch 진행',
      'marioCadence': '마리오 종지',
      'junjo': 'Junjo 진행',
      'ragtime': '래그타임 진행',
      'backdoor': '백도어 진행',
      'dameronTurnaround': '태드 대머런 턴어라운드',
      'coltraneChanges': '콜트레인 체인지',
      'minorTwoFiveOne': '마이너 투파이브원',
      'aeolianShuttle': '에올리언 셔틀',
      'lament': '라멘트',
      'extendedPlagal': '확장 변격 진행',
      'minorBlues': '마이너 블루스',
      'eightBarBlues': '8마디 블루스',
      'sixteenBarBlues': '16마디 블루스',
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
    return '코드 진행: $numbers';
  }

  @override
  String get chordProgressionTwo => '이 곡에는 두 가지 반복 진행이 있어요.';

  @override
  String get chordProgressionPlaying => '재생 중';

  @override
  String progressionPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곳 · 누르면 재생');
    return '$_temp0';
  }

  @override
  String progressionPlacesOfSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곳 · 누르면 이 곡 재생');
    return '$_temp0';
  }

  @override
  String progressionPlacesSpoken(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곳');
    return '곡에서 나오는 위치, $_temp0';
  }

  @override
  String progressionPlayingFrom(String time) {
    return '$time부터 재생 중';
  }

  @override
  String progressionPlayFrom(String time) {
    return '$time부터 재생';
  }

  @override
  String progressionPlaySongFrom(String time) {
    return '이 곡을 $time부터 재생';
  }

  @override
  String progressionPlayingSong(String title, String time) {
    return '‘$title’을(를) $time부터 재생 중';
  }

  @override
  String get chordProgressionNoName => '이름 없음';

  @override
  String get progressionYours => '내 진행';

  @override
  String get progressionAll => '모든 코드 진행';

  @override
  String chordProgressionText(String key, String note) {
    return '각 숫자는 $key 음계의 도수이며 1은 $note 음이에요.';
  }

  @override
  String chordProgressionInKey(String progression, String key) {
    return '$progression ($key 기준)';
  }

  @override
  String chordProgressionOtherKey(String key) {
    return '코드가 곡의 키($key)보다 이 키에 더 잘 맞아요.';
  }

  @override
  String get chordProgressionNone => '이 곡에서 반복되는 코드가 감지되지 않았어요.';

  @override
  String chordProgressionOutsideKey(String key) {
    return '같은 코드가 반복되지만 Suzu가 감지한 키($key)에 모두 맞지는 않아 숫자를 붙이지 않았어요.';
  }

  @override
  String get chordProgressionNotAnalysed => '이 곡의 코드를 아직 분석하지 않았어요. 분석하면 코드 진행이 표시돼요.';

  @override
  String get chordProgressionOpenChords => '코드 열기';

  @override
  String progressionSongsWithChords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '코드가 있는 내 $count곡만 맞을 수 있어요.',
    );
    return '$_temp0';
  }

  @override
  String progressionSongsWithChordsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '여기서 코드가 있는 $count곡만 맞을 수 있어요.',
    );
    return '$_temp0';
  }

  @override
  String get progressionNoChords =>
      '아직 코드가 있는 곡이 없어요. 곡을 재생하고 지금 재생 중에서 코드를 여세요. 코드가 준비되면 진행이 여기에 나타나요.';

  @override
  String get progressionNoChordsHere =>
      '이 재생목록에 아직 코드가 있는 곡이 없어요. 곡을 재생하고 지금 재생 중에서 코드를 여세요. 코드가 준비되면 진행이 여기에 나타나요.';

  @override
  String progressionRuleSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '코드가 있는 내 $count곡만');
    return '1-5-6-4 · Axis 진행 등. $_temp0';
  }

  @override
  String get progressionNoChordsRule =>
      '아직 코드가 있는 곡이 없어요. 곡을 재생하고 지금 재생 중에서 코드를 여세요. 코드가 준비되면 이 규칙을 쓸 수 있어요.';

  @override
  String progressionRuleHint(String songs) {
    return '$songs 각 숫자는 음계의 도수예요.';
  }

  @override
  String get progressionsAbout => '코드 진행 안내';

  @override
  String get progressionCommonLoop => '흔한 팝 루프';

  @override
  String get progressionAddOwn => '내 진행 추가';

  @override
  String progressionEditOwn(String name) {
    return '$name 편집';
  }

  @override
  String get progressionEditOwnAll => '내 진행 추가 또는 편집';

  @override
  String progressionNoneNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '코드가 있는 $count곡에서 잘 알려진 진행이 없어요.',
    );
    return '$_temp0';
  }

  @override
  String get progressionWorkingOut => 'Suzu가 아직 곡의 코드 진행을 찾는 중이라 곧 더 많은 곡이 맞을 수 있어요.';

  @override
  String progressionFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return 'Suzu가 $_temp0의 코드 진행을 찾지 못해 여기에 빠진 곡이 있을 수 있어요. 다음에 앱을 열 때 다시 시도해요.';
  }

  @override
  String get progressionUnknownRule => '이 버전의 Suzu는 규칙의 코드 진행을 몰라요. Suzu를 업데이트하거나 다른 진행을 고르세요.';

  @override
  String get progressionDeletedRule => '규칙의 코드 진행이 모두 삭제돼 맞는 곡이 없어요. 다른 진행을 고르세요.';

  @override
  String get progressionDeletedFilter => '고른 코드 진행이 모두 삭제돼 맞는 곡이 없어요.';

  @override
  String get progressionDeleted => '삭제한 진행';

  @override
  String progressionMajorStep(String step) {
    return '장조 $step';
  }

  @override
  String progressionMinorStep(String step) {
    return '단조 $step';
  }

  @override
  String get progressionUnknown => '알 수 없는 진행';

  @override
  String chordsWorkingOnSong(String progress) {
    return '이 곡 작업 중… $progress';
  }

  @override
  String get chordsWaitingForSong => '다른 곡을 기다리는 중…';

  @override
  String get chordsModelFailed => '실패했어요. 눌러서 다시 시도하세요.';

  @override
  String get chordsForEverySong => '모든 곡에 적용';

  @override
  String get chordsDetail => '코드 상세 수준';

  @override
  String get allChordsTitle => '모든 곡의 코드 분석';

  @override
  String allChordsWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '코드 없는 곡 $count개');
    return '$_temp0';
  }

  @override
  String get allChordsNoSongs => '라이브러리에 아직 곡이 없어요';

  @override
  String get allChordsRunning => '모든 곡의 코드 분석 중';

  @override
  String allChordsProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total곡 중 $done곡');
    return '$_temp0';
  }

  @override
  String allChordsTimeLeft(String time) {
    return '약 $time 남음';
  }

  @override
  String get allChordsTimeLeftUnderAMinute => '1분 미만 남음';

  @override
  String get allChordsAfterAnalysis => '곡 분석이 끝난 뒤에 계속해요';

  @override
  String get allChordsStop => '중지';

  @override
  String allChordsStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '중지했어요. $count곡에 코드가 생겼어요.',
      zero: '중지했어요. 코드가 생긴 곡이 없어요.',
    );
    return '$_temp0';
  }

  @override
  String allChordsReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡의 코드 준비 완료');
    return '$_temp0';
  }

  @override
  String get allChordsEverySong => '모든 곡에 코드가 있어요.';

  @override
  String allChordsEverySongExcept(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$length 넘는 곡 $count개를 빼고 모든 곡에 코드가 있어요.',
      one: '$length 넘는 곡 1개를 빼고 모든 곡에 코드가 있어요.',
    );
    return '$_temp0';
  }

  @override
  String allChordsFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡은 분석할 수 없었어요.');
    return '$_temp0';
  }

  @override
  String allChordsMissing(int count, String model) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡에 아직 $model 코드가 없어요.',
    );
    return '$_temp0';
  }

  @override
  String allChordsHaveThem(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡에는 이미 있어요.');
    return '$_temp0';
  }

  @override
  String allChordsNoneMissing(String model) {
    return '$model(으)로 분석할 곡이 남지 않았어요.';
  }

  @override
  String allChordsFastText(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '마이너, 세븐, sus4 같은 기본 코드예요. 곡당 약 $seconds초.',
    );
    return '$_temp0';
  }

  @override
  String get allChordsDetailedText => 'C/E, add9처럼 더 많은 코드 유형이에요. 곡 길이만큼 걸려요.';

  @override
  String allChordsAllSongs(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '전체 $count곡: 약 $time',
      one: '1곡: 약 $time',
    );
    return '$_temp0';
  }

  @override
  String allChordsAllSongsUnderAMinute(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '전체 $count곡: 1분 미만',
      one: '1곡: 1분 미만',
    );
    return '$_temp0';
  }

  @override
  String allChordsMinutes(int minutes) {
    return '$minutes분';
  }

  @override
  String allChordsHours(int hours) {
    return '$hours시간';
  }

  @override
  String allChordsHoursMinutes(int hours, int minutes) {
    return '$hours시간 $minutes분';
  }

  @override
  String get allChordsBattery => '배터리를 쓰며 백그라운드에서 계속돼요';

  @override
  String get allChordsBatteryText => '계속 음악을 듣거나 앱을 닫아도 돼요.';

  @override
  String get allChordsBatteryCharging => '선택한 대로 휴대전화를 충전할 때만 실행돼요. 계속 음악을 듣거나 앱을 닫아도 돼요.';

  @override
  String allChordsLeftOut(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$length 넘는 곡 $count개는 제외돼요',
    );
    return '$_temp0';
  }

  @override
  String allChordsLeftOutText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '분석하려면 곡을 재생하고 코드를 여세요.',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours시간');
    return '$_temp0';
  }

  @override
  String allChordsLengthMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes분');
    return '$_temp0';
  }

  @override
  String allChordsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡은 읽을 수 없어 제외돼요',
    );
    return '$_temp0';
  }

  @override
  String get allChordsUnreadableText => 'Suzu가 길이를 알 수 없거나, 분석하는 중에 앱이 종료됐어요.';

  @override
  String allChordsOtherShown(String shown) {
    return '지금 곡에는 $shown 코드가 표시돼요';
  }

  @override
  String allChordsOtherShownText(String model) {
    return '모든 곳에서 새 코드를 보려면 설정 › 코드에서 $model을(를) 선택하세요.';
  }

  @override
  String get allChordsCancel => '취소';

  @override
  String allChordsStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡 분석',
      zero: '분석',
    );
    return '$_temp0';
  }

  @override
  String get chordsNext => '다음';

  @override
  String chordsInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count박 후');
    return '$_temp0';
  }

  @override
  String chordsInTime(String time) {
    return '$time 후';
  }

  @override
  String chordsNextInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '다음 코드까지 $count박');
    return '$_temp0';
  }

  @override
  String chordsNextInTime(String time) {
    return '다음 코드까지 $time';
  }

  @override
  String chordsBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count박');
    return '$_temp0';
  }

  @override
  String get chordsSideBySide => '나란히 놓인 코드';

  @override
  String get chordsAllBeats => '박자별 전체 코드';

  @override
  String get chordsLast => '마지막 코드';

  @override
  String get chordsNoMore => '남은 코드 없음';

  @override
  String get chordsNoChord => '코드 없음';

  @override
  String chordsSpokenPart(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'flat': '플랫',
      'sharp': '샵',
      'major': '메이저',
      'minor': '마이너',
      'dim': '디미니시드',
      'aug': '어그먼트',
      'sus': '서스',
      'add': '애드',
      'over': '온',
      'n2': '투',
      'n4': '포',
      'n5': '파이브',
      'n6': '식스',
      'n7': '세븐',
      'n9': '나인',
      'n11': '일레븐',
      'n13': '서틴',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordsSpokenNowAndNext(String now, String next) {
    return '$now. 다음: $next';
  }

  @override
  String chordsSoundsLike(String chord) {
    return '$chord(으)로 들려요';
  }

  @override
  String chordsBassNote(String note) {
    return '베이스 음: $note';
  }

  @override
  String get chordsNow => '지금';

  @override
  String chordsJumpTo(String chord, String time) {
    return '$chord, $time. 거기로 이동';
  }

  @override
  String get chordsComing => '다가오는 코드';

  @override
  String get chordsViewTitle => '코드 보기';

  @override
  String chordsViewChip(String view) {
    return '코드 보기: $view. 변경';
  }

  @override
  String chordsWithCapo(String instrument, int fret) {
    return '$instrument · 카포 $fret';
  }

  @override
  String get chordsShapes => '운지';

  @override
  String get chordsOverview => '개요';

  @override
  String get chordsGroupsLabel => '운지 포함 또는 코드만';

  @override
  String get chordsGuitar => '기타';

  @override
  String get chordsPiano => '피아노';

  @override
  String get chordsBass => '베이스';

  @override
  String get chordsUkulele => '우쿨렐레';

  @override
  String get chordsStyle => '스타일';

  @override
  String get chordsStyleBig => '큰 코드';

  @override
  String get chordsStyleCards => '카드';

  @override
  String get chordsStyleTable => '표';

  @override
  String get chordsBigLetters => '큰 글자';

  @override
  String get chordsCapo => '카포';

  @override
  String get chordsCapoText => '코드는 실제로 잡는 모양으로 표시돼요';

  @override
  String get chordsCapoOff => '끔';

  @override
  String chordsCapoFret(int fret) {
    return '$fret프렛';
  }

  @override
  String get chordsCapoDown => '카포 한 프렛 내리기';

  @override
  String get chordsCapoUp => '카포 한 프렛 올리기';

  @override
  String get chordsLeftHanded => '왼손잡이';

  @override
  String get chordsLeftHandedText => '운지를 좌우로 뒤집어요';

  @override
  String get progressionsPageTitle => '코드 진행';

  @override
  String get progressionsPageNoChords => '아직 코드가 있는 곡이 없어요. 곡을 재생하고 지금 재생 중에서 코드를 여세요.';

  @override
  String get progressionsPageStep => '각 숫자는 음계의 도수예요.';

  @override
  String progressionsPageDetected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '잘 알려진 코드 진행 $count개를 감지했어요.',
      zero: '아직 감지된 잘 알려진 코드 진행이 없어요.',
    );
    return '$_temp0';
  }

  @override
  String get progressionsPageYours => '내 진행';

  @override
  String get progressionsPageAdd => '내 진행 추가';

  @override
  String progressionsPageEdit(String name) {
    return '$name 편집';
  }

  @override
  String progressionsPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'pop': '팝',
      'japanesePop': '일본 팝',
      'jazz': '재즈',
      'gospelSoul': '가스펠과 소울',
      'bluesRock': '블루스와 록',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get progressionsPageLoops => '흔한 팝 루프';

  @override
  String get progressionsPageLoopsNote => '알려진 이름이 없어 숫자만 표시해요.';

  @override
  String progressionsPageSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡',
      zero: '아직 내 곡에 없음',
    );
    return '$_temp0';
  }

  @override
  String progressionsPageInMinor(String numbers) {
    return '단조에서는 $numbers';
  }

  @override
  String get progressionsPageEndsMajor => '메이저 코드로 끝나요.';

  @override
  String get progressionsPageEndsMinor => '마이너 코드로 끝나요.';

  @override
  String progressionsPageBars(String bars, int last) {
    return '코드 길이는 $bars, $last마디예요.';
  }

  @override
  String get progressionsPageMajorThree => '3은 메이저 코드예요.';

  @override
  String get progressionsPageMinorThree => '3은 마이너 코드예요.';

  @override
  String progressionSongsLine(String detail, String songs) {
    return '$detail · $songs';
  }

  @override
  String get progressionSongsNone => '이 코드 진행이 있는 내 곡이 없어요';

  @override
  String get progressionSongsDeleted => '이 진행을 삭제했어요';

  @override
  String get progressionSongsNotYet => '아직 곡이 없어요';

  @override
  String get ownProgressionNew => '새 진행';

  @override
  String get ownProgressionEdit => '진행 편집';

  @override
  String get ownProgressionName => '이름';

  @override
  String get ownProgressionNameHint => '예: 비 오는 날 루프';

  @override
  String get ownProgressionLoop => '루프';

  @override
  String get ownProgressionLoopEmpty => '내 루프가 여기에 표시돼요';

  @override
  String ownProgressionStart(int fewest, int most) {
    return '숫자를 눌러 루프를 만드세요. 루프는 $fewest~$most단계예요.';
  }

  @override
  String ownProgressionMoreSteps(int count, int fewest, int most) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count단계를 더 추가하세요.');
    return '$_temp0 루프는 $fewest~$most단계예요.';
  }

  @override
  String get ownProgressionRepeats => '반복되는 단계는 한 번만 계산해요.';

  @override
  String ownProgressionKnown(String name) {
    return '$name: Suzu가 이미 아는 진행이에요. 이 진행이 있는 곡은 그 이름으로 표시돼요.';
  }

  @override
  String ownProgressionKnownBars(String name) {
    return 'Suzu가 이미 아는 $name의 코드예요. 각 코드의 길이도 $name과(와) 같으면 그 이름으로 표시돼요.';
  }

  @override
  String ownProgressionYoursAlready(String name) {
    return '이미 있는 루프예요: $name.';
  }

  @override
  String get ownProgressionNeedsName => '이름을 지어야 저장할 수 있어요.';

  @override
  String get ownProgressionCounting => '이 루프가 있는 곡을 세는 중…';

  @override
  String ownProgressionSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count곡에서 이 루프가 반복돼요.',
      one: '1곡에서 이 루프가 반복돼요.',
      zero: '아직 이 루프가 반복되는 곡이 없어요. Suzu는 코드를 분석한 모든 곡에서 찾아요.',
    );
    return '$_temp0';
  }

  @override
  String get ownProgressionReady => 'Suzu는 코드를 분석한 모든 곡에서 이 루프를 찾아요.';

  @override
  String ownProgressionStep(int number) {
    return '$number단계';
  }

  @override
  String ownProgressionStepSpoken(int number, String step) {
    return '$number단계, $step';
  }

  @override
  String ownProgressionRemoveStep(int number) {
    return '$number단계 삭제';
  }

  @override
  String get ownProgressionRemoveLast => '마지막 단계 삭제';

  @override
  String get ownProgressionSignChoice => '플랫 또는 샵';

  @override
  String get ownProgressionFlat => '플랫';

  @override
  String get ownProgressionNatural => '플랫도 샵도 아님';

  @override
  String get ownProgressionSharp => '샵';

  @override
  String get ownProgressionKindChoice => '메이저 또는 마이너';

  @override
  String get ownProgressionMajor => '메이저';

  @override
  String get ownProgressionMinor => '마이너';

  @override
  String get ownProgressionEither => '둘 다';

  @override
  String get ownProgressionPickStep => '위의 단계를 눌러 플랫, 샵, 메이저, 마이너로 바꾸세요.';

  @override
  String ownProgressionFull(int most) {
    return '단계는 최대 $most개예요.';
  }

  @override
  String get ownProgressionExplain => '각 숫자는 목록처럼 장음계의 도수예요. Suzu는 단조나 어떤 시작 코드에서도 이 루프를 감지해요.';

  @override
  String get ownProgressionSave => '저장';

  @override
  String get ownProgressionSaveChanges => '변경사항 저장';

  @override
  String get ownProgressionDelete => '진행 삭제';

  @override
  String ownProgressionSaved(String name) {
    return '‘$name’ 저장함';
  }

  @override
  String ownProgressionChanged(String name) {
    return '‘$name’의 변경사항을 저장했어요';
  }

  @override
  String ownProgressionUndoNameTaken(String name) {
    return '실행취소할 수 없어요. 이제 다른 코드 진행의 이름이 ‘$name’이에요.';
  }

  @override
  String ownProgressionUndoLoopTaken(String name) {
    return '실행취소할 수 없어요. 이전 숫자는 이제 ‘$name’에서 쓰고 있어요.';
  }

  @override
  String ownProgressionDeleted(String name) {
    return '‘$name’ 삭제함';
  }

  @override
  String ownProgressionFailed(String name) {
    return '‘$name’을(를) 저장하지 못했어요. 다시 시도하세요.';
  }

  @override
  String ownProgressionDeleteFailed(String name) {
    return '‘$name’을(를) 삭제하지 못했어요. 다시 시도하세요.';
  }

  @override
  String get ownProgressionDiscardTitle => '변경사항을 버릴까요?';

  @override
  String get ownProgressionDiscardBody => '진행이 아직 저장되지 않았어요.';

  @override
  String get ownProgressionDiscardChangesBody => '변경사항이 아직 저장되지 않았어요.';

  @override
  String get smartDiscardBody => '스마트 재생목록이 아직 저장되지 않았어요.';

  @override
  String get ownProgressionKeepEditing => '계속 편집';

  @override
  String get ownProgressionDiscard => '버리기';

  @override
  String get mapKindOther => '기타 음악';

  @override
  String get mapKindContemporaryClassical => '현대 클래식';

  @override
  String get mapKindModernClassical => '근대 클래식';

  @override
  String get mapKindRomanticClassical => '낭만파 클래식';

  @override
  String mapKindStyleOfGenre(String style, String genre) {
    return '$style ($genre)';
  }

  @override
  String get genreBrass => '브라스와 행진곡';

  @override
  String get genreChildren => '동요';

  @override
  String get genreFolk => '포크·월드·컨트리';

  @override
  String get genreFunk => '펑크와 소울';

  @override
  String get genreHipHop => '힙합';

  @override
  String get genreStage => '영화·게임·무대';

  @override
  String get genreBlues => '블루스';

  @override
  String get genreClassical => '클래식';

  @override
  String get genreElectronic => '일렉트로닉';

  @override
  String get genreJazz => '재즈';

  @override
  String get genreLatin => '라틴';

  @override
  String get genreNonMusic => '음성·소리';

  @override
  String get genrePop => '팝';

  @override
  String get genreReggae => '레게';

  @override
  String get genreRock => '록';

  @override
  String mapKindLineStyle(String genre) {
    return '$genre의 일부';
  }

  @override
  String get mapKindLineGenre => '이 종류의 내 모든 곡';

  @override
  String get mapKindLineGenreRest => '이 종류의 나머지 곡';

  @override
  String get mapKindLineOther => '스타일이 없는 곡과 소리';

  @override
  String get mapListIntro => '글로 보는 지도: 음악 종류마다 곡이 있고, 많은 순이에요. 같은 종류의 곡은 소리가 비슷해요.';

  @override
  String get mapListIntroNoKinds => '아직 지도에 있는 곡이 없어요. 이유는 다음과 같아요.';

  @override
  String get mapListWalkLine => '동네를 순서대로 고르면 곡이 차례로 재생돼요';

  @override
  String mapListKindMeta(String songs, String line) {
    return '$songs · $line';
  }

  @override
  String mapListPlayKind(String kind) {
    return '$kind 재생';
  }

  @override
  String mapListShowAll(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString곡 모두 보기';
  }

  @override
  String mapListShowAllLabel(int count, String kind) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString곡 모두 보기, $kind';
  }

  @override
  String get mapListShowFewer => '간략히 보기';

  @override
  String mapListShowFewerLabel(String kind) {
    return '간략히 보기, $kind';
  }

  @override
  String get mapListNotYet => '아직 지도에 없음';

  @override
  String get mapListNotYetLine => '분석되면 바로 들어와요';

  @override
  String get mapListFailed => '분석할 수 없었음';

  @override
  String mapListFailedTitle(String name, int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name · $countString';
  }

  @override
  String get mapListFailedLine => 'Suzu가 이 곡들의 소리를 읽지 못해 지도에 넣을 수 없어요. 다른 곳에서는 그대로 재생돼요.';

  @override
  String mapListMixes(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '긴 믹스는 지도에 없어요($countString개). 한 파일 안의 곡들이 너무 달라 자리를 정할 수 없어요.';
  }

  @override
  String mapKindPlayingFrom(String kind) {
    return '음악 지도 · $kind';
  }

  @override
  String get mapWalkPlayingFrom => '지도 위 내 산책';

  @override
  String shuffleSnackFromMapWalk(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '지도 위 내 산책의 $_temp0';
  }

  @override
  String get homeMapTitle => '내 음악 지도';

  @override
  String get homeMapLine => '내 음악을 작은 마을로. 동네를 눌러 들어 보세요.';

  @override
  String get homeMapNotYetLine => '곡을 분석하면 시작돼요';

  @override
  String get mapTitle => '음악 지도';

  @override
  String mapSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countString곡');
    return '$_temp0';
  }

  @override
  String mapSmallSign(String kind, int count) {
    return '$kind $count';
  }

  @override
  String mapTownLabel(String songs) {
    return '$songs 지도.';
  }

  @override
  String mapTownLabelWithList(String songs) {
    return '$songs 지도. 같은 곡을 목록으로 보려면 ‘목록으로 보기’를 사용하세요.';
  }

  @override
  String mapVisitLabel(String kind, String songs) {
    return '$kind, $songs. 방문하기';
  }

  @override
  String mapVisitLabelOnWalk(String kind, String songs, int count, String numbers) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '정거장');
    return '$kind, $songs, 내 산책의 $_temp0 $numbers. 방문하기';
  }

  @override
  String mapTownWalkLabel(String town, String songs, int count) {
    return '$town $songs 산책, 정거장 $count곳.';
  }

  @override
  String get mapTapHint => '동네를 눌러 방문하세요';

  @override
  String get mapWalkButton => '동네 사이 산책';

  @override
  String get mapDrawHint => '동네에서 다음 동네로 선을 그으세요. 지나간 동네로 다시 갈 수 있어요.';

  @override
  String get mapDrawScrollHint => '동네에서 다음 동네로 선을 그으세요. 두 손가락으로 스크롤하세요.';

  @override
  String get mapDrawChooseFromList => '목록에서 선택';

  @override
  String get mapDrawTooFewStops => '동네를 두 곳 이상 지나가세요';

  @override
  String get mapWalkIntro => '방문할 순서대로 동네를 누르세요. 나중에 다시 갈 수도 있어요.';

  @override
  String get mapWalkNoStops => '아직 정거장이 없어요. 아래에서 동네를 누르세요.';

  @override
  String mapWalkStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '정거장 $count곳.',
      one: '정거장 1곳. 시작하려면 하나 더 추가하세요.',
      zero: '정거장을 2곳 이상 추가하세요.',
    );
    return '$_temp0';
  }

  @override
  String mapWalkMostStops(int count) {
    return '정거장 $count곳. 산책에 넣을 수 있는 최대예요.';
  }

  @override
  String get mapWalkStopsLabel => '순서대로 된 정거장';

  @override
  String mapWalkRemoveStop(int number, String kind) {
    return '$number번 정거장 삭제, $kind';
  }

  @override
  String get mapWalkPlacesLabel => '동네: 눌러서 정거장 추가';

  @override
  String mapWalkAddStop(String kind, String songs) {
    return '$kind 추가, $songs';
  }

  @override
  String mapWalkAddLastStop(String kind) {
    return '$kind 추가(이미 마지막 정거장이에요)';
  }

  @override
  String get mapWalkCancel => '취소';

  @override
  String get mapWalkStart => '산책 시작';

  @override
  String mapWalkCardTitle(String songs, int count) {
    return '산책 중 $songs · 정거장 $count곳';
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
  String get mapWalkClear => '산책 지우기';

  @override
  String get mapWalkSave => '재생목록으로 저장';

  @override
  String mapWalkSaveSubtitle(String songs) {
    return '산책 중의 $songs이 같은 순서로 들어가요.';
  }

  @override
  String mapWalkName(String from, String to) {
    return '$from에서 $to까지 산책';
  }

  @override
  String mapWalkNameBack(String from) {
    return '$from에서 갔다 오는 산책';
  }

  @override
  String mapWalkNameNumbered(String name, int number) {
    return '$name $number';
  }

  @override
  String get mapWalkCleared => '산책을 지웠어요';

  @override
  String mapNewsTitle(String names) {
    return '내 마을에 새로 생겼어요: $names';
  }

  @override
  String mapNewsTwo(String first, String second) {
    return '$first 및 $second';
  }

  @override
  String mapNewsThree(String first, String second, String third) {
    return '$first, $second 및 $third';
  }

  @override
  String mapNewsMore(String first, String second, int count) {
    return '$first, $second 외 $count개';
  }

  @override
  String mapNewsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 스타일들의 곡이 충분해 따로 동네가 생겼어요.',
      one: '이 스타일의 곡이 충분해 따로 동네가 생겼어요.',
    );
    return '$_temp0';
  }

  @override
  String get mapNewsOk => '확인';

  @override
  String get mapShowAsList => '목록으로 보기';

  @override
  String get mapShowAsMap => '지도로 보기';

  @override
  String mapSoFar(int onMap, int total) {
    final intl.NumberFormat onMapNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String onMapString = onMapNumberFormat.format(onMap);
    final intl.NumberFormat totalNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '지금까지 $totalString곡 중 $onMapString곡이 지도에 있어요.';
  }

  @override
  String get mapOthersJoin => '나머지는 분석되면 바로 들어와요.';

  @override
  String get mapAiOffTitle => '지도에는 곡 분석이 필요해요';

  @override
  String get mapAiOffText => 'Suzu는 곡의 소리에 따라 위치를 정해요. 그러려면 ‘곡 분석 및 추천’이 필요한데 꺼져 있어요.';

  @override
  String get mapAiOffButton => '곡 분석 켜기';

  @override
  String get mapNoSongsTitle => '지도에 넣을 곡이 아직 없어요';

  @override
  String get mapNoSongsText => '긴 믹스와 분석할 수 없었던 곡은 지도에 없어요. ‘목록으로 보기’에서 이유를 알 수 있어요.';

  @override
  String get mapEmptyTitle => '곡을 분석하면 지도가 시작돼요';

  @override
  String get mapEmptyText => '곡은 분석이 끝나는 대로 지도에 나타나요.';

  @override
  String mapEmptyTextWithStatus(String status) {
    return '$status. 곡은 분석이 끝나는 대로 지도에 나타나요.';
  }

  @override
  String mapPlaySong(String title, String artist) {
    return '$title, $artist 재생';
  }

  @override
  String mapMoreSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '외 $countString곡';
  }

  @override
  String mapMoreSongsLabel(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString곡 더: 모든 곡을 목록으로 보기';
  }

  @override
  String get mapBackToTown => '마을 전체로 돌아가기';

  @override
  String get mapBackInTown => '마을 전체로 돌아왔어요';

  @override
  String mapInsideLabel(String kind, String songs) {
    return '$kind: $songs, 많이 들은 순';
  }

  @override
  String get songFileMenu => '곡 파일로 저장…';

  @override
  String get songFileTitle => '곡 파일로 저장';

  @override
  String songFileSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get songFileEditedWord => '편집본';

  @override
  String get songFileName => '파일 이름';

  @override
  String get songFileNameEmpty => '파일 이름을 입력하세요.';

  @override
  String songFileNameSign(String sign) {
    return '“$sign”';
  }

  @override
  String songFileNameSignAnd(String signs, String sign) {
    return '$signs 및 $sign';
  }

  @override
  String songFileNameSigns(String signs) {
    return '$signs은(는) 빼세요. 파일 이름에는 / \\ : * ? \" < > | 를 쓸 수 없어요';
  }

  @override
  String songFileNameTooLong(int count) {
    return '파일 이름은 $count자까지 쓸 수 있어요.';
  }

  @override
  String songFileNameTaken(String file, String folder) {
    return '$folder에 ‘$file’ 파일이 이미 있어요.';
  }

  @override
  String songFileUseName(String name) {
    return '‘$name’ 사용';
  }

  @override
  String get songFileInsideNote => '지금 들리는 그대로예요. 원본 곡은 그대로 남아요.';

  @override
  String songFileInsideChanged(String sound) {
    return '$sound, 변경됨';
  }

  @override
  String songFileInsideEffects(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '효과 $count개');
    return '$_temp0';
  }

  @override
  String songFileInsideSpeed(String speed) {
    return '속도 $speed';
  }

  @override
  String songFileInsidePitch(String pitch) {
    return '음정 $pitch';
  }

  @override
  String get songFileEqualizer => '이퀄라이저도 적용';

  @override
  String get songFileEqualizerNote => '이퀄라이저 설정을 새 곡 파일의 소리에 적용해요. 원본 곡은 그대로예요.';

  @override
  String get songFileEqualizerOff => '이퀄라이저가 꺼져 있어 적용할 것이 없어요.';

  @override
  String songFileFolderLabel(String folder) {
    return '폴더: $folder. 다른 폴더 선택';
  }

  @override
  String get songFileFolderInLibrary => '다른 곡과 함께 라이브러리에 표시돼요';

  @override
  String get songFileFolderOutside => 'Suzu가 이 폴더를 찾지 않아 파일이 라이브러리에 표시되지 않아요';

  @override
  String songFileSize(String size) {
    return '약 $size';
  }

  @override
  String songFileSizeNote(String kind, String free) {
    return '$kind · $free 남음';
  }

  @override
  String songFileKind(String type, int kbps) {
    return '$type, $kbps kbps';
  }

  @override
  String songFileKindLossless(String type) {
    return '$type, 무손실';
  }

  @override
  String get songFileCancel => '취소';

  @override
  String get songFileSave => '저장';

  @override
  String get songFileSavingTitle => '곡 파일 저장 중';

  @override
  String songFileSavingName(String file) {
    return '“$file”';
  }

  @override
  String songFilePercent(int percent) {
    return '$percent%';
  }

  @override
  String get songFileSavingNote => '이 창을 닫거나 Suzu를 나가도 계속돼요. 진행 상황은 알림에 표시돼요.';

  @override
  String get songFileSavingNoteQuiet => '이 창을 닫거나 Suzu를 나가도 계속돼요.';

  @override
  String get songFileGoesOn => '저장은 계속돼요. 진행 상황은 알림에 표시돼요.';

  @override
  String get songFileGoesOnQuiet => '저장은 계속돼요.';

  @override
  String songFileStopped(String file) {
    return '‘$file’ 저장을 중지했어요. 남은 파일은 없어요.';
  }

  @override
  String get songFileSavedTitle => '저장함';

  @override
  String songFileSavedName(String file) {
    return '‘$file’을(를) 저장했어요';
  }

  @override
  String songFileSavedInLibrary(String folder, String size) {
    return '$folder · $size. 이제 다른 곡과 함께 라이브러리에 있어요.';
  }

  @override
  String songFileSavedOutside(String folder, String size) {
    return '$folder · $size. Suzu가 그 폴더를 찾지 않아 라이브러리에는 없어요. 파일 앱으로 여세요.';
  }

  @override
  String get songFileSavedEffectsNote => '효과가 아직 켜져 있어요. 재생하면 효과가 꺼져 저장한 그대로 들려요.';

  @override
  String get songFileSavedEffectsEqualizerNote => '효과와 이퀄라이저가 아직 켜져 있어요. 재생하면 꺼져 저장한 그대로 들려요.';

  @override
  String get songFileSavedEqualizerNote => '이퀄라이저가 아직 켜져 있어요. 재생하면 꺼져 저장한 그대로 들려요.';

  @override
  String get songFileDone => '완료';

  @override
  String songFileSavedMessage(String file) {
    return '‘$file’ 저장함';
  }

  @override
  String songFileSavedOutsideMessage(String file, String folder) {
    return '$folder에 ‘$file’ 저장함';
  }

  @override
  String get songFileEffectsOff => '저장한 그대로 들리도록 효과를 껐어요';

  @override
  String get songFilePlayEffectsEqualizerOff => '저장한 그대로 들리도록 효과와 이퀄라이저를 껐어요';

  @override
  String get songFilePlayEqualizerOff => '저장한 그대로 들리도록 이퀄라이저를 껐어요';

  @override
  String get songFilePlaySpeedPitchNormal => '저장한 그대로 들리도록 속도와 음정을 기본으로 했어요';

  @override
  String get songFilePlaySpeedPitchEqualizerOff => '저장한 그대로 들리도록 이퀄라이저를 끄고 속도와 음정을 기본으로 했어요';

  @override
  String get songFileNoRoomTitle => '공간이 부족해요';

  @override
  String songFileNoRoom(String size, String free) {
    return '파일에 약 $size가 필요한데 휴대전화 여유 공간은 $free예요. 공간을 비운 다음 다시 시도하세요.';
  }

  @override
  String get songFileFailedTitle => '파일을 저장하지 못했어요';

  @override
  String songFileFailed(String file, String title) {
    return '‘$file’을(를) 저장하는 중에 문제가 생겼어요. 남은 파일은 없고 ‘$title’은(는) 그대로예요.';
  }

  @override
  String songFileFailedMessage(String file) {
    return '‘$file’을(를) 저장하지 못했어요';
  }

  @override
  String get songFileTryAgain => '다시 시도';

  @override
  String songFileMegabytes(String amount) {
    return '$amount MB';
  }

  @override
  String get songFileChooseFolder => '폴더 선택';

  @override
  String get songFileChooseFolderNote => '이 휴대전화에서는 저장하기 전에 폴더를 선택하세요.';

  @override
  String get songFileOtherSave => '다른 곡을 저장 중이에요. 끝나면 이 곡을 저장할 수 있어요.';

  @override
  String songFileKindNotSupported(String type) {
    return '$type 곡은 새 파일로 저장할 수 없어요.';
  }

  @override
  String get songFileSongNotSupported => '이 곡은 새 파일로 저장할 수 없어요.';

  @override
  String get songFileNameHidden => '파일 이름은 점으로 시작할 수 없어요.';

  @override
  String get songFileNameTooManyBytes => '파일 이름이 너무 길어요. 더 짧게 하세요.';

  @override
  String get songFileNoRoomLeft => '파일을 담을 여유 공간이 부족해요. 공간을 비운 다음 다시 시도하세요.';

  @override
  String songFileFolderGone(String folder) {
    return 'Suzu가 그 폴더를 더 이상 쓸 수 없어 저장한 것이 없어요. ‘다시 시도’를 누른 다음 $folder에 저장하거나 다른 폴더를 선택하세요.';
  }

  @override
  String songFileSongUnreadable(String title) {
    return '‘$title’을(를) 읽을 수 없어요. 파일이 휴대전화에 남아 있는지 확인하세요.';
  }

  @override
  String songFileInterrupted(String file) {
    return '‘$file’ 저장이 끝나기 전에 앱이 종료됐어요. 다시 저장하세요.';
  }

  @override
  String get songFileTooLarge => '새 파일이 이 저장공간에는 너무 커요. 다른 저장공간의 폴더를 선택하세요.';

  @override
  String get songFileTooLongForM4a => '이 곡은 너무 길어 M4A로 저장할 수 없어요.';

  @override
  String songFileSavedFolderUnknown(String size) {
    return '$size예요. 선택한 폴더에서 찾을 수 있어요.';
  }

  @override
  String get songFileRowNote => '이 소리의 새 파일이에요. 곡은 그대로 남아요.';

  @override
  String get songFileRowNothingSet => '먼저 효과, 속도, 음정을 설정하세요.';

  @override
  String get songFileRowEffectsOff => '효과가 꺼져 있어요. 먼저 켜세요.';

  @override
  String songFileJobTitle(String file) {
    return '‘$file’ 저장 중';
  }

  @override
  String songFileJobPercent(int percent) {
    return '$percent% · 닫아도 계속돼요';
  }

  @override
  String get songFileJobNote => '닫아도 계속돼요';

  @override
  String get backupHoldsNotes => '곡 메모';

  @override
  String backupNotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '메모 $count개',
      zero: '없음',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreWarningStrongWithNotes =>
      '현재 재생목록, 즐겨찾기, 평점, 메모, 태그 수정, 설정, EQ & FX의 내 사운드, 내 코드 진행이 교체돼요.';

  @override
  String get backupResultsConfirmTitle => '컴퓨터에서 만든 결과를 추가할까요?';

  @override
  String get backupResultsPromiseTitle => '다른 것은 바뀌지 않아요';

  @override
  String get backupResultsPromiseBody =>
      'Suzu는 아직 이 결과가 없는 곡에 추가해요. 재생목록, 즐겨찾기, 평점, 메모, 태그 수정, 설정, 음악 파일은 그대로예요.';

  @override
  String get backupResultsAddAction => '추가';

  @override
  String get backupResultsAdding => '추가 중…';

  @override
  String backupResultsAddedBothSnack(int analysisCount, int chordsCount) {
    String _temp0 = intl.Intl.pluralLogic(
      analysisCount,
      locale: localeName,
      other: '$analysisCount곡',
    );
    String _temp1 = intl.Intl.pluralLogic(chordsCount, locale: localeName, other: '$chordsCount곡');
    return '$_temp0에 곡 분석을, $_temp1에 코드를 추가했어요';
  }

  @override
  String backupResultsAddedAnalysisSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0에 곡 분석을 추가했어요';
  }

  @override
  String backupResultsAddedChordsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count곡');
    return '$_temp0에 코드를 추가했어요';
  }

  @override
  String get backupResultsNothingToAddSnack => '추가할 것이 없어요. 이 휴대전화에는 이 결과가 필요한 곡이 없어요.';

  @override
  String get memoriesTitle => '추억';

  @override
  String get memoriesMonths => '월별, 최신순. 밀어서 이전 달 보기';

  @override
  String get memoriesWeeks => '주별, 최신순. 밀어서 이전 주 보기';

  @override
  String get memoriesThisWeek => '이번 주';

  @override
  String get memoriesLastWeek => '지난주';

  @override
  String memoriesDates(String first, String last) {
    return '$first – $last';
  }

  @override
  String memoriesHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours시간');
    return '$_temp0';
  }

  @override
  String memoriesMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes분');
    return '$_temp0';
  }

  @override
  String memoriesSoFar(String time) {
    return '지금까지 · $time';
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
      other: '가장 많이 들음 · $count번',
      two: '가장 많이 들음 · 두 번',
      one: '가장 많이 들음 · 한 번',
    );
    return '$_temp0';
  }

  @override
  String memoriesPlayedOnDay(int count, String day, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$day에 ‘$title’ 곡을 $count번 재생했어요.',
      two: '$day에 ‘$title’ 곡을 두 번 재생했어요.',
      one: '$day에 ‘$title’ 곡을 한 번 재생했어요.',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstHeard(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '처음 들은 곡 $count곡');
    return '$_temp0';
  }

  @override
  String memoriesFirstWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu와 함께한 첫 주: 처음 들은 곡 $count곡',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu와 함께한 첫 달: 처음 들은 곡 $count곡',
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
  String get memoriesSongsGone => '그때 재생한 곡은 이제 이 휴대전화에 없어요.';

  @override
  String get memoriesYearAgo => '1년 전 오늘';

  @override
  String memoriesYearAgoPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '그날 $count번 재생했어요.',
      two: '그날 두 번 재생했어요.',
      one: '그날 한 번 재생했어요.',
    );
    return '$_temp0';
  }

  @override
  String get memoriesEmptyTitle => '여기서부터 추억이 시작돼요';

  @override
  String get memoriesEmptyText => '음악을 들으면 Suzu가 달마다 기록해 둬요. 가장 많이 들은 곡, 자꾸 다시 들은 곡, 처음 들은 곡이에요.';

  @override
  String get memoriesWeeksNote => '한 달이 끝나면 그달의 페이지가 생겨요.';

  @override
  String get songNoteAdd => '메모 추가';

  @override
  String get songNoteChange => '메모 변경';

  @override
  String get songNoteField => '내 메모';

  @override
  String get songNoteHint => '어디에 있었는지, 누구와 있었는지…';

  @override
  String get songNoteHelp => '나만 볼 수 있어요. 이 곡이 다시 나올 때 살며시 보여요.';

  @override
  String songNoteHelpWritten(String date) {
    return '$date 작성. 내용을 바꿔도 이 날짜는 그대로예요.';
  }

  @override
  String songNoteCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get songNoteEmpty => '먼저 몇 글자 입력하세요.';

  @override
  String get songNoteCancel => '취소';

  @override
  String get songNoteSave => '저장';

  @override
  String get songNoteDelete => '삭제';

  @override
  String get songNoteSaved => '메모를 저장했어요';

  @override
  String get songNoteChanged => '메모를 변경했어요';

  @override
  String get songNoteDeleted => '메모를 삭제했어요';

  @override
  String get songNoteAddHint => '이 곡에 대한 짧은 이야기. 나만 볼 수 있어요.';

  @override
  String songNoteWithDate(String date) {
    return '내 메모 · $date';
  }

  @override
  String songNoteQuoted(String words) {
    return '“$words”';
  }

  @override
  String get songNoteCardChange => '변경';

  @override
  String get songNoteDeleteLabel => '메모 삭제';

  @override
  String get yourNotesTitle => '내 메모';

  @override
  String yourNotesPlay(String title, String words) {
    return '$title 재생. 내 메모: $words';
  }

  @override
  String yourNotesChange(String title) {
    return '$title 메모 변경';
  }

  @override
  String get yourNotesAdd => '재생 중인 곡에 메모 추가';

  @override
  String get yourNotesHint => '어디에 있었는지, 누구와 있었는지 짧게 적어 보세요. 나만 볼 수 있어요.';

  @override
  String songNotePlaying(String words, String date) {
    return '내 메모: $words. $date 작성. 변경하기';
  }

  @override
  String get deskTitle => '책상 위의 Suzu';

  @override
  String get deskClose => '‘책상 위의 Suzu’ 닫기';

  @override
  String get deskNight => '밤: 어둡고 은은하게';

  @override
  String get deskChooseScene => '장면 선택';

  @override
  String deskSceneOf(int n, int count) {
    return '장면 $count개 중 $n번째';
  }

  @override
  String get deskSwipeHint => '옆으로 밀면 다른 장면이 나와요';

  @override
  String get deskScenes => '장면';

  @override
  String get deskDimAtNight => '밤에는 어둡게';

  @override
  String deskDimAtNightHint(String from, String to) {
    return '$from부터 $to까지 장면이 어둡고 은은해져요.';
  }

  @override
  String get deskStaysOnNote => '이 화면이 열려 있는 동안 화면이 꺼지지 않으니 충전기를 연결하는 것이 좋아요.';

  @override
  String get deskSceneRecord => '레코드 플레이어';

  @override
  String get deskSceneCassette => '카세트 데크';

  @override
  String get deskSceneRadio => '옛날 라디오';

  @override
  String get deskSceneComputer => '1990년대 컴퓨터';

  @override
  String get deskSceneNeon => '네온의 밤';

  @override
  String get deskSceneCalm => '잔잔함';

  @override
  String get deskPlaying => '재생 중';

  @override
  String get deskPaused => '일시정지';

  @override
  String get deskRadioOffOn => '끔 · 켬';

  @override
  String get deskRadioTune => '선국';

  @override
  String get deskStartStop => '시작 · 정지';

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
      'Your songs are copied into the backup. The files on your phone stay as they are.';

  @override
  String get fullBackupRunningTitle => 'Backing up your songs';

  @override
  String fullBackupRunningBody(int done, int total, int percent) {
    return '$done of $total songs · $percent %. You can close the app.';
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
}
