// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'Suzu';

  @override
  String get navHome => 'ホーム';

  @override
  String get navLibrary => 'ライブラリ';

  @override
  String get navPlaylists => 'プレイリスト';

  @override
  String get navSearch => '検索';

  @override
  String get topBarSettings => '設定';

  @override
  String get topBarMenuStats => '統計';

  @override
  String get topBarMore => 'その他のオプション';

  @override
  String get topBarRescanStarted => '音楽フォルダを確認しています…';

  @override
  String get back => '戻る';

  @override
  String get close => '閉じる';

  @override
  String get moreOptions => 'その他のオプション';

  @override
  String get pageSettings => '設定';

  @override
  String get pageStats => 'あなたの統計';

  @override
  String get unknownArtist => '不明なアーティスト';

  @override
  String get unknownAlbum => '不明なアルバム';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲', zero: '曲なし');
    return '$_temp0';
  }

  @override
  String mixMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount曲');
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '歌あり$singingCount曲',
      zero: '歌なし',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get mixMoodCalm => '穏やか';

  @override
  String get mixMoodEnergetic => 'エネルギッシュ';

  @override
  String get mixOnHome => 'ホームに表示中';

  @override
  String aiTagSure(String styles) {
    return '$stylesのような曲';
  }

  @override
  String aiTagMaybe(String styles) {
    return '$stylesかも';
  }

  @override
  String get aiTagUnsure => 'スタイル：不明';

  @override
  String aiTagFixedByYou(String styles) {
    return '$stylesのような曲。あなたが修正しました';
  }

  @override
  String songMoreFor(String title) {
    return '$titleのその他の操作';
  }

  @override
  String get songNowPlaying => '再生中';

  @override
  String get miniPlayerOpen => '再生中の画面を開く';

  @override
  String get play => '再生';

  @override
  String get pause => '一時停止';

  @override
  String get next => '次へ';

  @override
  String get previous => '前へ';

  @override
  String get undoFailed => '元に戻せませんでした。';

  @override
  String get undoTryAgain => '再試行';

  @override
  String get saveFailed => '保存できませんでした。何も変更されていません。';

  @override
  String get soundSaveFailed => '保存できませんでした。Suzuを閉じると、この変更は失われることがあります。';

  @override
  String get undo => '元に戻す';

  @override
  String get loading => '読み込み中';

  @override
  String get sheetDragHandle => '下にドラッグして閉じる';

  @override
  String get libraryTabSongs => '曲';

  @override
  String get libraryTabAlbums => 'アルバム';

  @override
  String get libraryTabArtists => 'アーティスト';

  @override
  String get libraryTabFolders => 'フォルダ';

  @override
  String get libraryTabStyles => 'スタイル';

  @override
  String librarySongsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total曲中$shown曲');
    return '$_temp0';
  }

  @override
  String librarySortButtonLabel(String choice) {
    return '並べ替え：$choice。変更';
  }

  @override
  String librarySortChoice(String key, String direction) {
    return '$key · $direction';
  }

  @override
  String get librarySortSheetTitle => '曲の並べ替え';

  @override
  String get librarySortTitle => 'タイトル';

  @override
  String get librarySortTitleHint => '曲名';

  @override
  String get librarySortArtist => 'アーティスト';

  @override
  String get librarySortArtistHint => 'アーティストがない曲は最後';

  @override
  String get librarySortAlbum => 'アルバム';

  @override
  String get librarySortAlbumHint => 'アルバムがない曲は最後';

  @override
  String get librarySortDateAdded => '追加日';

  @override
  String get librarySortDateAddedHint => 'ファイルがスマホに入った日';

  @override
  String get librarySortYear => 'リリース年';

  @override
  String librarySortYearHint(int withYear, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total曲中');
    return '$_temp0$withYear曲のタグに年があります。残りは最後に並びます。';
  }

  @override
  String get librarySortLength => '長さ';

  @override
  String get librarySortLengthHint => '各曲の再生時間';

  @override
  String get librarySortOrder => '順序';

  @override
  String get librarySortAToZ => 'A→Z';

  @override
  String get librarySortZToA => 'Z→A';

  @override
  String get librarySortOldestFirst => '古い順';

  @override
  String get librarySortNewestFirst => '新しい順';

  @override
  String get librarySortShortestFirst => '短い順';

  @override
  String get librarySortLongestFirst => '長い順';

  @override
  String get libraryDone => '完了';

  @override
  String get libraryNoYear => '年なし';

  @override
  String get libraryFilter => '絞り込み';

  @override
  String libraryFilterOn(int count) {
    return '絞り込み、$count件適用中';
  }

  @override
  String libraryFilterRemove(String name) {
    return '絞り込み$nameを解除';
  }

  @override
  String get libraryFilterClearAll => 'すべて解除';

  @override
  String get libraryFiltersCleared => '絞り込みを解除しました';

  @override
  String get libraryFilterEmptyTitle => '条件に合う曲がありません';

  @override
  String get libraryFilterEmptyText => '上の条件を外すか、すべて解除してください。';

  @override
  String get libraryFilterClearFilters => '絞り込みを解除';

  @override
  String get libraryFilterSheetTitle => '曲を絞り込む';

  @override
  String get libraryFilterSheetSubtitle => '同じグループ内は、選んだどれかに合えば表示されます。異なるグループは、すべてに合う必要があります。';

  @override
  String get libraryFilterAnalysingNote => 'スタイル、ムード、テンポなどのタグがあるのは解析済みの曲だけです。残りは解析が終わると加わります。';

  @override
  String get libraryFilterName => '名前';

  @override
  String get libraryFilterNameHint => 'タイトルまたはアーティスト';

  @override
  String get libraryFilterNameLabel => 'タイトルまたはアーティストに含まれる文字';

  @override
  String libraryFilterNameChip(String name) {
    return '「$name」';
  }

  @override
  String get libraryFilterAnyTime => '指定なし';

  @override
  String get libraryFilterThisYear => '今年';

  @override
  String get libraryFilterLastYear => '昨年';

  @override
  String libraryFilterYearAndOlder(String year) {
    return '$year年以前';
  }

  @override
  String get libraryFilterAddedThisYear => '今年追加';

  @override
  String get libraryFilterAddedLastYear => '昨年追加';

  @override
  String libraryFilterAddedYear(String year) {
    return '$year年に追加';
  }

  @override
  String libraryFilterAddedYearAndOlder(String year) {
    return '$year年以前に追加';
  }

  @override
  String get libraryFilterRating => '評価';

  @override
  String get libraryFilterRatingGroup => '評価の下限';

  @override
  String get libraryFilterRatingAny => '評価は問わない';

  @override
  String libraryFilterStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(stars, locale: localeName, other: '星$starsつ以上');
    return '$_temp0';
  }

  @override
  String get libraryFilterFiveStars => '星5つ';

  @override
  String libraryFilterRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲', zero: '曲なし');
    return ' · $_temp0';
  }

  @override
  String get libraryFilterRatingNone => '評価した曲はまだありません。「曲の情報」で星を付けてください。';

  @override
  String get libraryFilterStyle => 'スタイル';

  @override
  String get libraryFilterFindStyle => 'スタイルを検索';

  @override
  String libraryFilterStyleNote(int shown, int total) {
    return '$total件中、多い順に$shown件を表示しています。残りは入力して探してください。';
  }

  @override
  String get libraryFilterKeepTyping => '入力を続けると、さらに表示されます。';

  @override
  String libraryFilterNoStyle(String query) {
    return '名前に「$query」を含むスタイルはありません。';
  }

  @override
  String get libraryFilterLanguage => '歌の言語';

  @override
  String get libraryFilterVoice => 'ボーカル';

  @override
  String get libraryFilterVocals => '歌あり';

  @override
  String get libraryFilterInstrumental => 'インストゥルメンタル';

  @override
  String moodName(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'リラックス',
      'happy': 'ハッピー',
      'sad': '悲しい',
      'aggressive': '激しい',
      'party': 'パーティー',
      'other': 'アコースティック',
    });
    return '$_temp0';
  }

  @override
  String moodNameLower(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'リラックス',
      'happy': 'ハッピー',
      'sad': '悲しい',
      'aggressive': '激しい',
      'party': 'パーティー',
      'other': 'アコースティック',
    });
    return '$_temp0';
  }

  @override
  String get libraryFilterMood => 'ムード';

  @override
  String get libraryFilterTempo => 'テンポ';

  @override
  String get libraryTempoAny => '指定なし';

  @override
  String libraryTempoUnder(int bpm) {
    return '$bpm BPM未満';
  }

  @override
  String libraryTempoAndUp(int bpm) {
    return '$bpm BPM以上';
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
  String get libraryTempoSlow => '遅い';

  @override
  String get libraryTempoMedium => '普通';

  @override
  String get libraryTempoFast => '速い';

  @override
  String libraryTempoPresetUnder(int bpm) {
    return '$bpm未満';
  }

  @override
  String libraryTempoPresetRange(int low, int high) {
    return '$low–$high';
  }

  @override
  String libraryTempoPresetAndUp(int bpm) {
    return '$bpm以上';
  }

  @override
  String libraryFilterShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '全$count曲を表示');
    return '$_temp0';
  }

  @override
  String libraryFilterShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲を表示');
    return '$_temp0';
  }

  @override
  String get libraryFilterNoMatch => '一致する曲がありません';

  @override
  String libraryFolderSummary(int folders, int songs) {
    String _temp0 = intl.Intl.pluralLogic(folders, locale: localeName, other: '$foldersフォルダ');
    String _temp1 = intl.Intl.pluralLogic(songs, locale: localeName, other: '$songs曲');
    return '$_temp0 · $_temp1';
  }

  @override
  String get libraryMusicRoot => '（音楽のルート）';

  @override
  String get libraryPlayNext => '次に再生';

  @override
  String get libraryAddToEndOfQueue => 'キューの最後に追加';

  @override
  String get libraryAddToPlaylist => 'プレイリストに追加…';

  @override
  String get libraryGoToAlbum => 'アルバムに移動';

  @override
  String get libraryGoToArtist => 'アーティストに移動';

  @override
  String get libraryLoadError => '曲を読み込めませんでした。';

  @override
  String get libraryTryAgain => '再試行';

  @override
  String get stylesAnalysingText => '数は解析済みの曲のものです。解析が進むと増えます。';

  @override
  String stylesAnalysisPausedText(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$total曲中$done曲が完了。数は解析済みの曲のものです。',
      zero: '数は解析済みの曲のものです。',
    );
    return '$_temp0';
  }

  @override
  String get stylesAnalysisNotRunningText => '解析は実行されていないため、数はこれらの曲だけのものです。「設定」›「AI機能」で開始できます。';

  @override
  String stylesSongsSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '現時点で$count曲');
    return '$_temp0';
  }

  @override
  String get stylesPinned => 'ピン留め';

  @override
  String get stylesPickLabels => 'ラベルを選ぶ';

  @override
  String get stylesNothingPinned => 'ピン留めはありません。「ラベルを選ぶ」をタップして、気になるスタイルを選んでください。';

  @override
  String stylesLabelMeta(String group, String songs) {
    return '$group · $songs';
  }

  @override
  String get stylesLanguageSung => '歌の言語';

  @override
  String get stylesMoreStyles => 'その他のスタイル';

  @override
  String stylesStyleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countスタイル');
    return '$_temp0';
  }

  @override
  String stylesShowAll(int count) {
    return '全$countスタイルをグループ別に表示';
  }

  @override
  String get stylesShowFewer => '表示を減らす';

  @override
  String get stylesLanguagesSung => '歌われている言語';

  @override
  String stylesLanguageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count言語');
    return '$_temp0';
  }

  @override
  String get stylesHiddenByYou => '非表示にしたもの';

  @override
  String get stylesShowAgain => '再表示';

  @override
  String stylesShowsAgain(String label) {
    return '$labelを「スタイル」に再表示しました';
  }

  @override
  String get stylesBeforeTitle => '解析するとスタイルが表示されます';

  @override
  String stylesBeforeText(int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total曲中0曲');
    return 'アプリがスマホ上で各曲を一度ずつ聴き、J-popやアンビエントなどのスタイルに分けます。まだ開始していません：現時点で$_temp0です。';
  }

  @override
  String get stylesBeforeStartedText =>
      'アプリがスマホ上で各曲を一度ずつ聴き、J-popやアンビエントなどのスタイルに分けます。最初の結果はまもなくここに表示されます。';

  @override
  String get stylesBeforeCheck => '曲、アルバム、アーティスト、フォルダは通常どおり使えます。';

  @override
  String get stylesMoveUp => '上へ移動';

  @override
  String get stylesMoveDown => '下へ移動';

  @override
  String stylesDragHandle(String label) {
    return '$labelを並べ替え';
  }

  @override
  String get stylesPickerSubtitle => 'ピン留めしたラベルは「スタイル」タブの先頭に表示されます。曲に付いているラベルだけが一覧に出ます。';

  @override
  String get stylesPickerSearch => 'K-popなどのスタイルや言語を入力';

  @override
  String get stylesPickerFieldLabel => 'スタイルと言語を検索';

  @override
  String get stylesPickerMostSongs => '曲の多い順';

  @override
  String stylesPickerLabelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countラベル');
    return '$_temp0';
  }

  @override
  String get stylesPickerNoMatchTitle => 'このラベルの曲はまだありません';

  @override
  String get stylesPickerNoMatchText => '曲に付いているスタイルと言語だけが一覧に出ます。';

  @override
  String get stylesPin => 'ピン留め';

  @override
  String get stylesPinToStyles => '「スタイル」にピン留め';

  @override
  String get stylesUnpinFromStyles => '「スタイル」のピン留めを解除';

  @override
  String get stylesHideLabel => 'このラベルを非表示';

  @override
  String stylesHidden(String label) {
    return '$labelを「スタイル」で非表示にしました';
  }

  @override
  String stylesTip(String label) {
    return '違う曲がありますか？横の⋮をタップして「$labelではない」を選んでください。';
  }

  @override
  String stylesNotLabel(String label) {
    return '$labelではない';
  }

  @override
  String stylesRemovedFrom(String label) {
    return '$labelから外しました';
  }

  @override
  String get stylesRemovedByYou => 'あなたが外した曲';

  @override
  String stylesYouSaidNot(String label) {
    return 'あなたの指定：$labelではない';
  }

  @override
  String get stylesPutBack => '戻す';

  @override
  String stylesPutBackIn(String label) {
    return '$labelに戻す';
  }

  @override
  String get stylesChangesStay => '変更は保たれます。再解析しても取り消されません。';

  @override
  String get stylesNotStartedTitle => '解析中…';

  @override
  String get stylesNotStartedText => 'アプリが曲を聴き終えると、ここに表示されます。';

  @override
  String get stylesEmptyText => 'すべて外されています。下から戻せます。';

  @override
  String get stylesSortTitle => 'スタイルの並べ替え';

  @override
  String get stylesSortSubtitle => '「スタイル」タブの「その他のスタイル」用';

  @override
  String get stylesSortMost => '曲の多い順';

  @override
  String get stylesSortMostHint => '大きいスタイルから';

  @override
  String get stylesSortFewest => '曲の少ない順';

  @override
  String get stylesSortFewestHint => '小さいスタイルから';

  @override
  String get stylesSortAToZ => 'A→Z';

  @override
  String get stylesSortAToZHint => '名前順';

  @override
  String get stylesSortFamily => 'スタイル系統順';

  @override
  String get stylesSortFamilyHint => 'ポップやクラシックなどの系統ごと';

  @override
  String stylesSortButtonLabel(String order) {
    return 'スタイルの並べ替え：$order。変更';
  }

  @override
  String stylesShowAllPlain(int count) {
    return '全$countスタイルを表示';
  }

  @override
  String get stylesHoldToHide => '言語を長押しすると非表示にできます。';

  @override
  String stylesHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '「$label」を非表示にしました。$count曲は残ります。',
      zero: '「$label」を非表示にしました。',
    );
    return '$_temp0';
  }

  @override
  String get stylesEmptyNow => '曲はありません';

  @override
  String get stylesEmptyYet => 'まだ曲はありません';

  @override
  String get mixesAllTitle => 'すべてのサウンドミックス';

  @override
  String mixesInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0を、スマホ上で響きの近さでまとめました。どの曲も1つのミックスに入ります。';
  }

  @override
  String get mixesOnHomeNow => 'ホームに表示中';

  @override
  String get mixesMore => 'その他のミックス';

  @override
  String get mixesHiddenFromHome => 'ホームで非表示';

  @override
  String get mixesShowOnHome => 'ホームに再表示';

  @override
  String mixesShowOnHomeLabel(String title) {
    return '$titleをホームに再表示';
  }

  @override
  String mixesShowsOnHomeAgain(String title) {
    return '「$title」はホームに再び表示されるようになりました';
  }

  @override
  String get mixesFootnote => 'ホームは、最近再生した曲と時間帯に合わせて入れ替わります。深夜は穏やかなミックスが先に出ます。';

  @override
  String mixesNamesTitle(String names) {
    return '$names ほか';
  }

  @override
  String mixesFullTitle(String mood, String names) {
    return '$mood · $names ほか';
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
    return '$stylesのような曲';
  }

  @override
  String mixesGuessLanguage(String language) {
    return '主に$language';
  }

  @override
  String mixesGuessStylesAndLanguage(String styles, String language) {
    return '$stylesのような曲 · 主に$language';
  }

  @override
  String mixesPageMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount曲');
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '歌あり$singingCount曲',
      zero: '歌なし',
    );
    return '$_temp0 · $_temp1 · 響きで選曲';
  }

  @override
  String get mixesSoundsLike => 'こんな響き';

  @override
  String get mixesPlay => '再生';

  @override
  String get mixesPlayNext => '次に再生';

  @override
  String get mixesAddToEnd => 'キューの最後に追加';

  @override
  String get mixesAddedToEnd => 'キューの最後に追加しました';

  @override
  String get mixesSongIsPlaying => 'この曲は再生中です';

  @override
  String get mixesEmptyTitle => 'サウンドミックスはまだありません';

  @override
  String get mixesEmptyMessage => '曲の解析が終わると、サウンドミックスがここに表示されます。';

  @override
  String get mixesLoadError => 'サウンドミックスを読み込めませんでした';

  @override
  String get mixesTryAgain => '再試行';

  @override
  String get mixesOneTitle => 'サウンドミックス';

  @override
  String get libraryScanFindingSongs => '曲を探しています…';

  @override
  String get libraryScanSavingChanges => 'ライブラリを更新しています…';

  @override
  String libraryScanSongsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲見つかりました',
      zero: '曲が見つかりませんでした',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNewSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '新しい曲を$count曲追加しました',
      zero: '新しい曲は見つかりませんでした',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNoChanges(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '変更はありません。$_temp0。$timeに確認しました。';
  }

  @override
  String libraryScanChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'ライブラリを更新しました。現在$_temp0です。';
  }

  @override
  String get libraryScanFailed => '音楽を確認できませんでした。もう一度お試しください。';

  @override
  String get libraryScanAccessLostTitle => '音楽へのアクセスがオフになりました';

  @override
  String get libraryScanAccessLostMessage =>
      '通常はシステム更新の後に、Androidがオフにします。オンに戻すまで、アプリは曲の再生や検索ができません。';

  @override
  String get libraryScanTurnBackOn => 'オンに戻す';

  @override
  String get libraryScanTryAgain => '再試行';

  @override
  String get libraryScanRescan => 'ライブラリを再スキャン';

  @override
  String get libraryScanRescanToApply => 'このフォルダで再スキャン';

  @override
  String libraryScanFolderRoot(String folder) {
    return '$folder直下の曲';
  }

  @override
  String get libraryScanFolderSeparator => ' › ';

  @override
  String libraryScanFolderSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0';
  }

  @override
  String libraryScanFolderSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0 · スキップ';
  }

  @override
  String libraryScanShowAllFolders(int count) {
    return '全$countフォルダを表示';
  }

  @override
  String libraryScanFoldersHeader(int count) {
    return 'フォルダ · $count';
  }

  @override
  String get libraryScanNoFoldersTitle => '音楽が見つかりません';

  @override
  String get libraryScanNoFoldersMessage =>
      'このスマホにはまだ曲がありません。MusicフォルダかDownloadフォルダに音楽をコピーして、もう一度お試しください。';

  @override
  String get libraryScanFoldersFailed => 'フォルダを一覧表示できませんでした。';

  @override
  String get libraryScanFoldersPageTitle => '音楽フォルダ';

  @override
  String libraryScanSummaryLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '曲がライブラリにあります');
    return '$_temp0';
  }

  @override
  String libraryScanSummaryAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '全$countフォルダから。チェックを外したフォルダの曲は除外されます。',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummarySkipped(int folderCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: '$folderCountフォルダ',
    );
    String _temp1 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount曲');
    String _temp2 = intl.Intl.pluralLogic(folderCount, locale: localeName, other: 'これらの曲');
    return 'スキップ中：$_temp0（$_temp1）。$_temp2はアプリに表示されませんが、削除はされません。';
  }

  @override
  String get libraryScanTickAll => 'すべてのフォルダにチェック';

  @override
  String get libraryScanNoFolderTicked => 'フォルダを1つ以上選んでください。';

  @override
  String libraryScanSongsAfterRescan(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'このフォルダで再スキャンすると$_temp0になります。';
  }

  @override
  String get libraryScanLeaveTitle => 'このフォルダで再スキャンしますか？';

  @override
  String libraryScanLeaveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '再スキャン後は$_temp0になります。「破棄」するとライブラリはそのままです。';
  }

  @override
  String get libraryScanLeaveRescan => '再スキャン';

  @override
  String get libraryScanLeaveDiscard => '破棄';

  @override
  String get musicPlacesHeader => '音楽を探す場所';

  @override
  String musicPlacesInternalSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '内部ストレージ · $_temp0';
  }

  @override
  String get musicPlacesInternalNone => '内部ストレージ · 曲が見つかりません';

  @override
  String get musicPlacesNoneYet => 'まだ曲が見つかりません';

  @override
  String musicPlacesStop(String name) {
    return '$nameを検索対象から外す';
  }

  @override
  String get musicPlacesAdd => 'フォルダを追加';

  @override
  String get musicPlacesAddHint => 'SDカード内のフォルダなど';

  @override
  String musicPlacesAddBack(String name) {
    return '$nameを追加し直す';
  }

  @override
  String musicPlacesBackSnack(String name) {
    return '再び$nameを検索対象にしました。';
  }

  @override
  String musicPlacesStoppedAnnounce(String name) {
    return '$nameを検索対象から外しました。「元に戻す」ボタンが使えます。';
  }

  @override
  String musicPlacesUndoLabel(String name) {
    return '元に戻す：$nameを再び検索対象にする';
  }

  @override
  String get musicPlacesDownloadOff =>
      'Downloadはリストから外れていて、Androidのフォルダ選択では選べません。ここで追加し直すか、別のフォルダを選んでください。';

  @override
  String get musicPlacesMusicOffLine => 'Musicはリストから外れています。ここで追加し直すか、別のフォルダを選んでください。';

  @override
  String get musicPlacesBothOff =>
      'MusicとDownloadはリストから外れていて、Androidのフォルダ選択ではDownloadを選べません。ここで追加し直すか、別のフォルダを選んでください。';

  @override
  String get musicPlacesChooseFolder => 'フォルダを選ぶ';

  @override
  String get musicPlacesMusicOff => '現在アプリはMusicを検索していないため、その曲は除外されています。削除はされていません。';

  @override
  String get musicPlacesNoSongs => '検索した場所に曲が見つかりませんでした。音楽があるフォルダを追加してください。';

  @override
  String musicPlacesAddedSnack(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '新しい曲が$count曲見つかりました。',
      zero: '新しい曲は見つかりませんでした。',
    );
    return '$nameも検索対象にしました。$_temp0';
  }

  @override
  String musicPlacesAddedSnackFirstStart(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'そこで$count曲見つかりました。',
      zero: 'そこに曲は見つかりませんでした。',
    );
    return '$nameも検索対象にしました。$_temp0';
  }

  @override
  String musicPlacesStoppedSnack(String name) {
    return '$nameを検索対象から外しました';
  }

  @override
  String musicPlacesAlready(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'アプリはすでに$nameを検索していて、$count曲見つかっています。',
      zero: 'アプリはすでに$nameを検索していますが、曲は見つかっていません。',
    );
    return '$_temp0';
  }

  @override
  String get musicPlacesNotSupported => 'そのフォルダは使えません。スマホ本体かSDカードのフォルダを選んでください。';

  @override
  String get musicPlacesPickAgain => '選び直す';

  @override
  String get musicPlacesOtherHeader => 'その他の場所';

  @override
  String get musicPlacesOtherAdd => 'フォルダを追加';

  @override
  String onboardingStepOf(int step, int count) {
    return 'ステップ $step/$count';
  }

  @override
  String get onboardingWelcomeTitle => 'あなたの音楽を、あなたのスマホで';

  @override
  String get onboardingGetStarted => 'はじめる';

  @override
  String get onboardingPermissionTitle => '音楽へのアクセスを許可';

  @override
  String get onboardingAllowAccess => 'アクセスを許可';

  @override
  String get onboardingDeniedTitle => '音楽へのアクセスがオフです';

  @override
  String get onboardingOpenAppSettings => 'アプリの設定を開く';

  @override
  String get onboardingTryAgain => '再試行';

  @override
  String get onboardingFoldersTitle => '音楽フォルダを選ぶ';

  @override
  String get onboardingContinue => '続行';

  @override
  String get onboardingAnalysisTitle => '曲の解析';

  @override
  String get onboardingAnalysisQuestion => 'いつ実行しますか？';

  @override
  String get onboardingAnalysisStartNow => '今すぐ開始';

  @override
  String get onboardingAnalysisStartNowHint => 'バックグラウンドで実行します。充電中が最も速いです。';

  @override
  String get onboardingAnalysisWhileCharging => '充電中のみ';

  @override
  String get onboardingAnalysisWhileChargingHint => 'バッテリーを節約できますが、時間がかかります。';

  @override
  String get onboardingAnalysisNotNow => '後で';

  @override
  String get onboardingAnalysisNotNowHint => '後から「設定」›「AI機能」で開始できます。';

  @override
  String get onboardingAnalysisNotificationsNote =>
      '「完了」の後、Androidが通知の送信を許可するか確認します。解析の進行状況は通知に表示されます。';

  @override
  String get onboardingDone => '完了';

  @override
  String get settingsGroupLibrary => 'ライブラリ';

  @override
  String get settingsMusicFolders => '音楽フォルダ';

  @override
  String get settingsMusicFoldersSubtitle => 'スキャンするフォルダを選ぶ';

  @override
  String get settingsRescan => 'ライブラリを再スキャン';

  @override
  String get settingsRescanRunning => '音楽を確認しています…';

  @override
  String get settingsRescanAccessLost => '音楽へのアクセスがオフです。タップしてオンに戻してください。';

  @override
  String get settingsRescanFailed => '音楽を確認できませんでした。タップして再試行してください。';

  @override
  String get settingsDeleteWithoutAsking => '確認せずに削除';

  @override
  String get settingsDeleteWithoutAskingOffSubtitle =>
      'オフ。削除と「元に戻す」のたびにAndroidが確認します。「メディア管理」でこのアプリを許可してください（Samsungは「メディアの管理」）。';

  @override
  String get settingsDeleteWithoutAskingSuzuAsksSubtitle => 'オフ。削除のたびにSuzuが確認します。';

  @override
  String get settingsDeleteWithoutAskingOnSubtitle => '曲はポップアップなしでスマホのゴミ箱に移動します。「元に戻す」で戻せます。';

  @override
  String get settingsDeleteWithoutAskingOpenFailed =>
      '設定を開けませんでした。「設定」アプリで「メディア管理」または「メディアの管理」を検索してください。';

  @override
  String get settingsDeleteWithoutAskingTurnedOn => '「確認せずに削除」がオンになりました。削除した曲はスマホのゴミ箱に移動します。';

  @override
  String get settingsGroupAi => 'AI機能';

  @override
  String get settingsAiSwitch => '曲の解析とおすすめ';

  @override
  String get settingsAiOnSubtitle => 'タグ、おすすめ、サウンドミックスを表示します。';

  @override
  String get settingsAiOffSubtitle => 'オフ。タグ、おすすめ、サウンドミックスは非表示です。';

  @override
  String get settingsAiOnPhone => '解析はスマホ上で行います。データは外部に送信されません。';

  @override
  String get settingsAiOffSnack => 'AI機能をオフにしました。タグ、おすすめ、サウンドミックスは非表示です。';

  @override
  String get settingsAiOnSnack => 'AI機能をオンにしました';

  @override
  String get settingsGroupLook => '外観';

  @override
  String get settingsTheme => 'テーマ';

  @override
  String get settingsThemeLight => 'ライト';

  @override
  String get settingsThemeDark => 'ダーク';

  @override
  String get settingsThemeSystem => 'システムに合わせる';

  @override
  String get settingsThemeCandy => 'キャンディ';

  @override
  String get settingsThemeSky => 'スカイ';

  @override
  String get settingsThemeCloud => 'クラウド';

  @override
  String get settingsThemeFox => 'フォックス';

  @override
  String get settingsColoursFollowSong => '曲に合わせて色を変える';

  @override
  String get settingsColoursFollowSongNote => '背景とボタンの色を、再生中の曲のジャケットから取ります。';

  @override
  String get settingsColoursFollowSongNotePastel => 'ボタンと再生中の画面の色を、再生中の曲のジャケットから取ります。';

  @override
  String get settingsColoursFollowSongNoteOff => 'オフ。どの曲でも色は同じです。';

  @override
  String get allFeaturesTitle => '全機能';

  @override
  String get allFeaturesRowSubtitle => 'Suzuでできること';

  @override
  String allFeaturesIntro(int count) {
    return 'Suzuでできることを$count個の機能で紹介します。';
  }

  @override
  String get featureGroupUnderstands => '音楽を理解する';

  @override
  String get featureGroupSound => 'サウンド';

  @override
  String get featureGroupPlayAlong => '一緒に演奏';

  @override
  String get featureGroupLibrary => 'あなたのライブラリ';

  @override
  String get featureGroupPhone => 'スマホまわり';

  @override
  String get featureSongAnalysisName => '曲の解析';

  @override
  String get featureSongAnalysisLine => 'スマホ上のAIが、各曲のスタイル、ムード、テンポ、キー、言語をタグ付けします。';

  @override
  String get featureSearchName => '気分で検索';

  @override
  String get featureSearchLine => 'ムード、スタイル、言語、ボーカル、楽器で検索できます。';

  @override
  String get featureSmartPlaylistsName => 'スマートプレイリスト';

  @override
  String get featureSmartPlaylistsLine => '条件を一度決めれば、合う曲が自動で入ります。';

  @override
  String get featureSoundMixesName => 'サウンドミックス';

  @override
  String get featureSoundMixesLine => 'ホームが、響きの似た曲をミックスにまとめます。';

  @override
  String get featureMusicMapName => 'ミュージックマップ';

  @override
  String get featureMusicMapLine => 'あなたの音楽を小さな町に。音楽の種類ごとに街区があります。';

  @override
  String get featureMoreLikeThisName => '似た曲';

  @override
  String get featureMoreLikeThisLine => '再生中の曲に響きが近い、ライブラリの曲。';

  @override
  String get featureShuffleSimilarityName => '似た曲順シャッフル';

  @override
  String get featureShuffleSimilarityLine => '次の曲はいつも、前の曲に似た響きです。';

  @override
  String get featureEqualizerName => 'イコライザー';

  @override
  String get featureEqualizerLine => 'シンプルと詳細の2モード。8,850件のヘッドホン補正を内蔵。';

  @override
  String get featureLoudnessName => '音量の均一化';

  @override
  String get featureLoudnessLine => 'どの曲も同じくらいの音量で再生：小さめ、標準、大きめ。';

  @override
  String get featureEffectsName => 'EQ & FX';

  @override
  String get featureEffectsLine => '11種類のエフェクトとプリセット音。自分の音も保存できます。';

  @override
  String get featureSongFileLine => 'エフェクト、速度、ピッチを反映した新しいファイル。元の曲はそのままです。';

  @override
  String get featureSpeedPitchName => '速度とピッチ';

  @override
  String get featureSpeedPitchLine => '速度は0.5～2倍、ピッチは上下6半音。';

  @override
  String get featureChordsName => 'コード';

  @override
  String get featureChordsLine => '曲に合わせてコードを表示。ギター、ピアノ、ベース、ウクレレ対応。';

  @override
  String get featureProgressionsName => 'コード進行';

  @override
  String get featureProgressionsLine => 'くり返されるコードを名前で表示。その場所へ移動したり、同じ進行の曲を見たりできます。';

  @override
  String get featureLyricsName => 'カラオケ歌詞';

  @override
  String get featureLyricsLine => '歌詞が曲に合わせて、行ごと・単語ごとに進みます。';

  @override
  String get featureTrimName => '曲をトリミング';

  @override
  String get featureTrimLine => '曲の最初や最後の無音や雑音をカットします。';

  @override
  String get featureEditTagsName => 'タグを編集';

  @override
  String get featureEditTagsLine => 'タイトル、アーティスト、アルバム、ジャケット、歌詞などを編集。元に戻せます。';

  @override
  String get featureStatsName => 'あなたの統計';

  @override
  String get featureStatsLine => 'どのくらい、いつ、誰の曲を聴いたか。スマホ上で集計します。';

  @override
  String get featureFavouritesName => 'お気に入りと評価';

  @override
  String get featureFavouritesLine => 'ハートと星1～5。どちらもプレイリストの条件に使えます。';

  @override
  String get featurePlaylistFilesName => 'プレイリストの読み込みと書き出し';

  @override
  String get featurePlaylistFilesLine => 'M3UとM3U8を読み込み。書き出しは単体か、曲を含むzipで。';

  @override
  String get featureBackupName => 'バックアップ';

  @override
  String get featureBackupLine => 'プレイリスト、設定、曲の解析結果を、選んだフォルダに保存。';

  @override
  String get featureDeleteName => '削除して元に戻す';

  @override
  String get featureDeleteLine => '削除した曲は、まずスマホのゴミ箱に移動します。';

  @override
  String get featureCarName => 'Android Auto';

  @override
  String get featureCarLine => 'プレイリスト、サウンドミックス、フォルダ、アーティストを車内で。';

  @override
  String get featureWidgetsName => 'ウィジェット';

  @override
  String get featureWidgetsLine => 'ホーム画面ウィジェット2種類：再生とスキップ、大きい方は「いいね」も。';

  @override
  String get featureSleepTimerName => 'スリープタイマー';

  @override
  String get featureSleepTimerLine => '数分後にフェードアウト、または曲の終わりで停止します。';

  @override
  String get featureThemesName => 'テーマ';

  @override
  String get featureThemesLine => 'ライト、ダーク、AMOLEDブラック、4つのパステルテーマ。';

  @override
  String get featureLanguagesName => '11の言語';

  @override
  String get featureLanguagesLine => 'アプリの言語は設定で選べます。';

  @override
  String get featureTourLabel => 'Suzuでできること';

  @override
  String get featureTourSkip => 'スキップ';

  @override
  String get featureTourNext => '次へ';

  @override
  String get featureTourDone => 'OK、はじめる';

  @override
  String get featureTourSeeAll => '全機能を見る';

  @override
  String featureTourDot(int number, int count, String title) {
    return '$number/$count：$title';
  }

  @override
  String get featureTourAnalysisTitle => 'Suzuは曲を理解します';

  @override
  String get featureTourAnalysisText => 'スマホ上のAIが各曲を一度ずつ聴き、スタイル、ムード、テンポ、キー、歌の言語をタグ付けします。';

  @override
  String get featureTourMapTitle => 'あなたの音楽が小さな町に';

  @override
  String get featureTourMapText => '街区のひとつひとつが、あなたのスタイルです。訪ねてみたり、さんぽの道を描いたりすると、Suzuが道沿いの曲を再生します。';

  @override
  String get featureTourMapCaption => 'さんぽの順に曲が流れます';

  @override
  String get featureTourSmartTitle => '自動で最新になるプレイリスト';

  @override
  String get featureTourSmartText => 'ムードやテンポなどの条件を一度決めれば、合う新しい曲が自動で入ります。';

  @override
  String get featureTourEffectsTitle => 'どの曲も好みの音に';

  @override
  String get featureTourEffectsText =>
      'EQ & FXには11種類のエフェクトとプリセット音があります。自分の音を保存したり、曲を新しいファイルとして保存したりできます。';

  @override
  String get featureTourChordsTitle => 'コードに合わせて演奏';

  @override
  String get featureTourChordsText =>
      '曲に合わせてコードを表示。ギター、ピアノ、ベース、ウクレレ対応。くり返されるコード進行の名前もわかり、タップでそこへ移動できます。';

  @override
  String get featureTourSimilarTitle => '似た曲';

  @override
  String get featureTourSimilarText => '好きな曲に響きが近い曲を再生したり、曲がつながるようにシャッフルしたりできます。';

  @override
  String featureTourSampleSong(String song) {
    String _temp0 = intl.Intl.selectLogic(song, {
      'a': '紙のランタン',
      'b': '静かな港',
      'c': 'ブリキの傘',
      'd': '朝の路面電車',
      'e': '静かな軌道',
      'other': 'ガラスの庭',
    });
    return '$_temp0';
  }

  @override
  String featureTourSampleArtist(String song) {
    String _temp0 = intl.Intl.selectLogic(song, {'a': 'Mira Vale', 'other': 'The Low Tides'});
    return '$_temp0';
  }

  @override
  String get featureTourSampleStyle => 'ドリームポップ';

  @override
  String get featureTourSampleSound => '深夜のドライブ';

  @override
  String featureTourRuleMood(String mood) {
    return 'ムードが$mood';
  }

  @override
  String featureTourRuleTempo(String tempo) {
    return 'テンポが$tempo未満';
  }

  @override
  String get featureTourJoinCaption => '合う新しい曲は自動で入ります';

  @override
  String featureTourInstruments(String guitar, String piano, String bass, String ukulele) {
    return '$guitar · $piano · $bass · $ukulele';
  }

  @override
  String featureTourMoreLike(String title) {
    return '$titleに似た曲';
  }

  @override
  String get featureTourShuffleCaption => '似た曲順シャッフル：次の曲はいつも前の曲に似た響きです';

  @override
  String get settingsGroupAbout => 'アプリについて';

  @override
  String get settingsAbout => 'アプリ情報とクレジット';

  @override
  String get settingsAboutSubtitle => '新機能、ライセンス';

  @override
  String get settingsEssentiaCredit => '音楽解析：Essentia（MTG、ポンペウ・ファブラ大学）、CC BY-NC-SA 4.0';

  @override
  String settingsVersion(String version) {
    return 'バージョン $version';
  }

  @override
  String get settingsOpenSourceTitle => 'オープンソース（GPL-3.0）';

  @override
  String get settingsCreditsHeader => 'クレジット';

  @override
  String get settingsCreditEssentiaModels => 'Essentiaのモデル';

  @override
  String get settingsCreditEssentiaModelsText =>
      'スタイル、歌声、ムード、踊りやすさ、パーティー、アコースティック、エレクトロニック、楽器。CC BY-NC-SA 4.0';

  @override
  String get settingsCreditEssentiaLibrary => 'Essentiaライブラリ';

  @override
  String get settingsCreditEssentiaLibraryText => 'テンポとキー。AGPL-3.0';

  @override
  String get settingsCreditWhisper => 'Whisper';

  @override
  String get settingsCreditWhisperText => '歌の言語：OpenAIの「base」モデルをwhisper.cppで実行。MIT';

  @override
  String get settingsCreditChordMini => 'ChordMini';

  @override
  String get settingsCreditChordMiniText => 'コード：Jonggwon Parkらによる BTCモデル。MIT';

  @override
  String get settingsCreditTsumugi => 'Tsumugi Chords';

  @override
  String get settingsCreditTsumugiText => '詳細なコード。CC BY-NC 4.0';

  @override
  String get settingsFontsHeader => 'フォントとアイコン';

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
  String get settingsAllLicences => 'すべてのオープンソースライセンス';

  @override
  String get settingsOpenSourceRowSubtitle => 'コードを見る';

  @override
  String get aboutSourceSheetTitle => '無料でオープンソース';

  @override
  String get aboutSourceSheetSubtitle => 'GNU General Public License 3.0（GPL-3.0）';

  @override
  String get aboutSourceFactRead => '誰でもコードを読めます';

  @override
  String get aboutSourceFactReadText => 'アプリが音楽やデータをどう扱うか、誰でも確認できます。';

  @override
  String get aboutSourceFactShare => '誰でも改変して配布できます';

  @override
  String get aboutSourceFactShareText => '改変版も同じライセンスで公開し続ける必要があります。';

  @override
  String get aboutSourceClose => '閉じる';

  @override
  String get aboutSourceOpenCode => 'コードを開く';

  @override
  String get aboutPrivacyPolicy => 'プライバシーポリシー';

  @override
  String get aboutPrivacyPolicySubtitle => 'Suzuが読み取り、保存し、送信するもの';

  @override
  String aboutSourceNotOpened(String address) {
    return '$addressを開けるアプリがありません';
  }

  @override
  String aboutWhatsNewHeader(String version) {
    return '$versionの新機能';
  }

  @override
  String get aboutWhatsNewSeeAll => 'すべての新機能を見る';

  @override
  String get aboutCreditAutoEq => 'AutoEq';

  @override
  String get aboutCreditAutoEqText => 'ヘッドホン補正：Jaakko Pasanen。ヘッドホン測定：oratory1990、crinacle。MIT';

  @override
  String get settingsReanalyse => 'ライブラリを再解析';

  @override
  String get settingsReanalyseSubtitle => 'すべての曲をもう一度聴く';

  @override
  String get settingsReanalyseTitle => 'ライブラリを再解析しますか？';

  @override
  String settingsReanalyseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'アプリが$count曲すべてをもう一度聴き、スタイル、言語、ムード、楽器、テンポ、キーを推定し直します。',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseFactTime => '時間がかかります';

  @override
  String get settingsReanalyseFactTimeText => '1曲ずつ聴くため、ライブラリが大きいほど時間がかかります';

  @override
  String get settingsReanalyseFactBackground => 'バックグラウンドで実行';

  @override
  String get settingsReanalyseFactBackgroundText => 'そのまま音楽を聴けます。';

  @override
  String get settingsReanalyseFactBackgroundCharging => '選んだ設定どおり、充電中のみ実行します。そのまま音楽を聴けます。';

  @override
  String get settingsReanalyseFactFixes => '修正内容は残ります';

  @override
  String settingsReanalyseFactFixesText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'タグを変更した$count曲はあなたの内容が残ります。再解析で修正が上書きされることはありません。',
      zero: '変更したタグが上書きされることはありません。',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseCancel => 'キャンセル';

  @override
  String get settingsReanalyseConfirm => '再解析';

  @override
  String get settingsReanalyseStarted => '再解析を開始しました。バックグラウンドで実行します。';

  @override
  String get settingsReanalyseStop => 'キャンセル';

  @override
  String get settingsReanalyseStopped => '再解析を中止しました。未処理の曲のタグはそのままです。';

  @override
  String get settingsThemeAmoled => 'AMOLEDブラック';

  @override
  String get settingsThemeSheetSubtitle => 'アプリ全体の色が変わります。';

  @override
  String get settingsThemeDone => '完了';

  @override
  String get settingsThemeSystemNoteNowDark => 'スマホに合わせてライトかダークになります。現在：ダーク。';

  @override
  String get settingsThemeSystemNoteNowLight => 'スマホに合わせてライトかダークになります。現在：ライト。';

  @override
  String get settingsThemeSystemNowDark => 'システムに合わせる · 現在ダーク';

  @override
  String get settingsThemeSystemNowLight => 'システムに合わせる · 現在ライト';

  @override
  String get settingsAppLanguage => 'アプリの言語';

  @override
  String settingsAppLanguagePhone(String language) {
    return 'スマホの言語（$language）';
  }

  @override
  String get appLanguageOwnName => '日本語';

  @override
  String get appLanguagePhoneTitle => 'スマホの言語';

  @override
  String appLanguagePhoneNote(String language) {
    return '$language（スマホの設定より）';
  }

  @override
  String get appLanguageSearchHint => '言語を検索';

  @override
  String appLanguageNoMatch(String query) {
    return '「$query」に一致する言語はありません';
  }

  @override
  String get appLanguageNoMatchHint => 'Germanのように英語名で入力してみてください。';

  @override
  String get settingsCreditInstruments => '楽器モデル';

  @override
  String get settingsCreditInstrumentsText =>
      'Pablo Alonso（MTG）がMTG-Jamendoデータセットで学習。CC BY-NC-SA 4.0';

  @override
  String get settingsLibrariesHeader => 'ライブラリ';

  @override
  String get settingsLicenceMit => 'MIT License';

  @override
  String get settingsLicenceBsd3 => 'BSD 3-Clause License';

  @override
  String get settingsLicencePublicDomain => 'パブリックドメイン';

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
    return '$first$second';
  }

  @override
  String onboardingStepNumber(int number) {
    return '$number.';
  }

  @override
  String playlistsNewNumbered(int number) {
    return '新しいプレイリスト $number';
  }

  @override
  String get homeRecentlyPlayed => '最近再生した曲';

  @override
  String get homeRecentEmpty => '再生した曲がここに表示されます。';

  @override
  String get homeFavourites => 'お気に入り';

  @override
  String get homeFavouritesEmpty => '曲のハートをタップすると、ここに保存されます。';

  @override
  String get homeMostPlayed => '今月よく聴いた曲';

  @override
  String get homeMostPlayedEmpty => '数日聴くと、よく聴いた曲がここに表示されます。';

  @override
  String get homeMostPlayedNoHistory => '聴きはじめると、よく聴く曲がここに表示されます。';

  @override
  String homePlayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count回再生');
    return '$_temp0';
  }

  @override
  String homePlaySong(String title) {
    return '$titleを再生';
  }

  @override
  String get homeMoreLikeTitle => '再生した曲に似た曲';

  @override
  String homeMoreLikeSubtitle(String title) {
    return '$titleに近い響き';
  }

  @override
  String homeMixTitle(String mood, String names) {
    return '$mood · $names ほか';
  }

  @override
  String homeMixTitleAllNamed(String mood, String names) {
    return '$mood · $names';
  }

  @override
  String homeMixSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0 · 響きで選曲';
  }

  @override
  String get homeMixWhyLibrary => 'ライブラリから響きで選びました。';

  @override
  String homeMixWhyRecent(String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': '今朝',
      'afternoon': '今日の午後',
      'other': '今夜',
    });
    return '$_temp0は、最近聴いた曲に近いミックスです。';
  }

  @override
  String get homeMixWhyLateNight => '深夜向けに、最近聴いた曲に合わせた穏やかなミックスです。';

  @override
  String homeSeeAllMixes(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '全$countミックスを見る');
    return '$_temp0';
  }

  @override
  String get homeHideRow => 'この行を非表示';

  @override
  String homeMixHidden(String title) {
    return '「$title」を非表示にしました。ホームには戻りません。';
  }

  @override
  String homeRowHidden(String title) {
    return '「$title」を非表示にしました';
  }

  @override
  String homeCollapseRow(String title) {
    return '$titleを折りたたむ';
  }

  @override
  String homeExpandRow(String title) {
    return '$titleを展開';
  }

  @override
  String homeRowMoreFor(String title) {
    return '$titleのその他の操作';
  }

  @override
  String get homeAccessLostTitle => '音楽へのアクセスがオフになりました';

  @override
  String get homeAccessLostMessage => '通常はシステム更新の後に、Androidがオフにします。オンに戻すまで、アプリは曲の再生や検索ができません。';

  @override
  String get homeAccessTurnOn => 'オンに戻す';

  @override
  String get homeNoMusicTitle => 'このスマホに音楽が見つかりません';

  @override
  String get homeNoMusicMessage => 'MusicとDownloadを検索しました。そこに曲を入れるか、音楽があるフォルダを選んでください。';

  @override
  String get homeChooseFolder => '音楽フォルダを選ぶ';

  @override
  String get homeScanAgain => 'もう一度スキャン';

  @override
  String get homeLoadError => 'ホームを読み込めませんでした';

  @override
  String get homeTryAgain => '再試行';

  @override
  String homeMixWhyRecentStyle(String style, String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': '今朝',
      'afternoon': '今日の午後',
      'other': '今夜',
    });
    return '$_temp0は、最近聴いた$styleの曲に近いミックスです。';
  }

  @override
  String homeMixWhyLateNightStyle(String style) {
    return '深夜向けに、聴いた$styleの曲に合わせた穏やかなミックスです。';
  }

  @override
  String get homeYourLibrary => 'あなたのライブラリ';

  @override
  String get homeTileShuffleAll => '全曲シャッフル';

  @override
  String get homeTileFavouritesHint => 'あなたのハート';

  @override
  String get homeTileFolders => 'フォルダ';

  @override
  String homeTileFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countフォルダ');
    return '$_temp0';
  }

  @override
  String homeTileProgressionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ライブラリに$count種類',
      zero: 'まだありません',
    );
    return '$_temp0';
  }

  @override
  String get playlistsExportAll => '全プレイリストを書き出す';

  @override
  String get playlistsNew => '新しいプレイリスト';

  @override
  String get playlistsFavourites => 'お気に入り';

  @override
  String get playlistsFavouritesHint => 'いいねした曲 · 曲のハートをタップ';

  @override
  String get playlistsNone => 'プレイリストはまだありません。「新しいプレイリスト」をタップして作成してください。';

  @override
  String playlistsRowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲',
      zero: 'まだ曲がありません',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsAndLength(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0 · $length';
  }

  @override
  String playlistsMinutes(int minutes) {
    return '$minutes分';
  }

  @override
  String playlistsHoursMinutes(int hours, int minutes) {
    return '$hours時間$minutes分';
  }

  @override
  String playlistsPlay(String name) {
    return '$nameを再生';
  }

  @override
  String playlistsPlaying(String name) {
    return '「$name」を再生中';
  }

  @override
  String playlistsNoSongsIn(String name) {
    return '「$name」にはまだ曲がありません';
  }

  @override
  String get playlistsOpenMenu => 'メニューを開く';

  @override
  String get playlistsAddSongs => '曲を追加';

  @override
  String addSongsTitle(String name) {
    return '「$name」に曲を追加';
  }

  @override
  String addSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '現在$_temp0';
  }

  @override
  String get addSongsSearch => '曲を検索';

  @override
  String addSongsAlreadyIn(String artist) {
    return '$artist · 追加済み';
  }

  @override
  String addSongsNone(String query) {
    return '「$query」に一致する曲はありません。';
  }

  @override
  String addSongsMore(int shown, int count) {
    return '$count曲中$shown曲を表示中。入力して探してください。';
  }

  @override
  String addSongsDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '「$name」に$_temp0を追加しました';
  }

  @override
  String get addSongsPick => '追加する曲を選ぶ';

  @override
  String addSongsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲を追加');
    return '$_temp0';
  }

  @override
  String playlistsSongsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'ここに$count曲');
    return '$_temp0';
  }

  @override
  String playlistsCountAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0 · 追加済み';
  }

  @override
  String get playlistsRename => '名前を変更';

  @override
  String get playlistsReorder => '並べ替え';

  @override
  String get playlistsSelectSongs => '曲を選択';

  @override
  String get playlistsShuffleOptions => 'シャッフルの設定';

  @override
  String get playlistsSortMyOrder => 'カスタム順';

  @override
  String get playlistsSortMyOrderHint => '曲を長押ししてドラッグすると順序を変えられます';

  @override
  String playlistsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total曲中$shown曲');
    return '$_temp0';
  }

  @override
  String smartShownOfSoFar(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total曲中$shown曲');
    return '現時点で$_temp0';
  }

  @override
  String playlistsCountAndLength(String count, String length) {
    return '$count · $length';
  }

  @override
  String get smartNote => '設定した条件で作られ、自動で更新されます。';

  @override
  String get smartNoteAiTags => '設定した条件で作られます。修正内容を反映したAIタグを使い、タグが変わると自動で更新されます。';

  @override
  String get playlistsExport => '書き出し';

  @override
  String get playlistsDelete => '削除';

  @override
  String playlistsCreated(String name) {
    return '「$name」を作成しました';
  }

  @override
  String get playlistsOpen => '開く';

  @override
  String playlistsDeleted(String name) {
    return 'プレイリスト「$name」を削除しました';
  }

  @override
  String playlistsRenamed(String name) {
    return '「$name」に名前を変更しました';
  }

  @override
  String playlistsUndoNameTaken(String name) {
    return '元に戻せませんでした。別のプレイリストがすでに「$name」という名前です。';
  }

  @override
  String playlistsRemoved(String title) {
    return '「$title」を外しました';
  }

  @override
  String get playlistsDone => '完了';

  @override
  String get playlistsOrderSaved => '新しい順序を保存しました';

  @override
  String playlistsSortedBy(String sort) {
    return '$sort順に並んでいます';
  }

  @override
  String get playlistsFilterIsOn => '絞り込み中です';

  @override
  String get playlistsUseMyOrder => 'カスタム順を使う';

  @override
  String playlistsDragMode(String songs, String name) {
    return 'ドラッグモード。$nameに$songs。完了は右上です。';
  }

  @override
  String playlistsSongAt(String title, int place, int total) {
    return '$title、$total曲中$place番目';
  }

  @override
  String playlistsSongPlace(int place, int total) {
    return '$total曲中$place番目';
  }

  @override
  String get playlistsMoveSongs => '曲を移動';

  @override
  String get playlistsOrderUp => '上へ移動';

  @override
  String get playlistsOrderDown => '下へ移動';

  @override
  String get playlistsRemoveFromPlaylist => 'プレイリストから外す';

  @override
  String get playlistsEmptyTitle => 'まだ曲がありません';

  @override
  String get playlistsEmptyText => '曲の⋮ ›「プレイリストに追加」を使ってください。';

  @override
  String get playlistsGoToSongs => '曲一覧へ';

  @override
  String get playlistsFavouritesEmptyTitle => 'お気に入りはまだありません';

  @override
  String get playlistsFavouritesEmptyText => '曲のハートをタップすると、ここに保存されます。';

  @override
  String get playlistsLoadFailed => 'プレイリストを読み込めませんでした';

  @override
  String get playlistsTryAgain => '再試行';

  @override
  String get playlistsNameNewTitle => '新しいプレイリスト';

  @override
  String get playlistsNameRenameTitle => 'プレイリスト名を変更';

  @override
  String get playlistsNameNewSubtitle => '最初は空です。曲の⋮ ›「プレイリストに追加」で追加してください。';

  @override
  String playlistsNameWithSongSubtitle(String title) {
    return '最初に「$title」が入ります。';
  }

  @override
  String get playlistsNameField => '名前';

  @override
  String get playlistsNameEmpty => '先に名前を入力してください。';

  @override
  String playlistsNameTaken(String name) {
    return '「$name」という名前のプレイリストはすでにあります。';
  }

  @override
  String get playlistsCancel => 'キャンセル';

  @override
  String get playlistsCreate => '作成';

  @override
  String get playlistsAddTitle => 'プレイリストに追加';

  @override
  String get playlistsAddNewHint => '名前を付けると、この曲が最初に入ります';

  @override
  String playlistsRemovedSongsFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '「$name」から$_temp0を外しました';
  }

  @override
  String get smartSectionTitle => 'スマートプレイリスト';

  @override
  String get smartSectionSubtitle => '設定した条件で作られます。';

  @override
  String get smartNew => '新しいスマートプレイリスト';

  @override
  String get smartNewHint => '「言語が日本語」などの条件を選ぶ';

  @override
  String get smartNewHintAiOff => '「評価が星4つ以上」などの条件を選ぶ';

  @override
  String get smartNeedsAi => 'AI機能が必要です。設定でオフになっています。';

  @override
  String get smartNeedsAiTitle => 'このプレイリストにはAI機能が必要です';

  @override
  String smartNewNumbered(int number) {
    return '新しいスマートプレイリスト $number';
  }

  @override
  String smartCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲',
      zero: '一致する曲なし',
    );
    return '$_temp0';
  }

  @override
  String smartCardCountSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '現時点で$count曲',
      zero: '現時点で一致する曲なし',
    );
    return '$_temp0';
  }

  @override
  String get smartRulesJoin => ' · ';

  @override
  String get smartValuesAnd => ' かつ ';

  @override
  String get smartValuesOr => ' または ';

  @override
  String smartFieldName(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'スタイル',
      'mood': 'ムード',
      'energy': 'エネルギー',
      'instrument': '楽器',
      'bpm': 'テンポ（BPM）',
      'key': 'キー',
      'vocals': 'ボーカル',
      'language': '言語',
      'artist': 'アーティスト',
      'album': 'アルバム',
      'folder': 'フォルダ',
      'progression': 'コード進行',
      'year': 'リリース年',
      'length': '長さ',
      'plays': '再生回数',
      'liked': 'お気に入り',
      'other': '評価',
    });
    return '$_temp0';
  }

  @override
  String smartFieldWord(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'スタイル',
      'mood': 'ムード',
      'energy': 'エネルギー',
      'instrument': '楽器',
      'bpm': 'BPM',
      'key': 'キー',
      'vocals': 'ボーカル',
      'language': '言語',
      'artist': 'アーティスト',
      'album': 'アルバム',
      'folder': 'フォルダ',
      'progression': 'コード進行',
      'year': '年',
      'length': '長さ',
      'plays': '再生回数',
      'liked': 'お気に入り',
      'other': '評価',
    });
    return '$_temp0';
  }

  @override
  String smartOpWord(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'is': 'と一致',
      'isNot': '以外',
      'has': 'を含む',
      'hasNo': 'を含まない',
      'isIn': 'にある',
      'isNotIn': 'にない',
      'below': '未満',
      'orMore': '以上',
      'between': 'の範囲',
      'before': 'より前',
      'from': '以降',
      'moreThan': 'より多い',
      'longerThan': 'より長い',
      'shorterThan': 'より短い',
      'other': 'より少ない',
    });
    return '$_temp0';
  }

  @override
  String smartOpChip(String field, String op) {
    return '$field：～$op';
  }

  @override
  String smartRule(String name, String op, String value) {
    return '$name：$value$op';
  }

  @override
  String smartRuleWithoutName(String op, String value) {
    return '$value$op';
  }

  @override
  String smartRuleWithoutOp(String name, String value) {
    return '$name：$value';
  }

  @override
  String smartFieldSub(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'K-popやバロックなど',
      'mood': 'リラックス、ハッピー、悲しい、激しい、パーティー、アコースティック',
      'energy': '穏やか、安定、エネルギッシュ',
      'instrument': 'ピアノ、シンセ、ドラム、ギター、バイオリン',
      'bpm': '100未満、120以上など',
      'key': 'Cメジャーなど',
      'vocals': '歌あり、インストゥルメンタル',
      'language': '日本語などの歌の言語',
      'artist': '1人以上のアーティスト',
      'album': '1枚以上のアルバム',
      'folder': 'ファイルの場所',
      'progression': '1-5-6-4 · Axis進行など',
      'year': '2015年以降など',
      'length': '5:00より短いなど',
      'plays': '10回より多いなど',
      'liked': 'いいねの有無',
      'other': '星4つ以上など',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValue(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': '穏やか',
      'steady': '安定',
      'other': 'エネルギッシュ',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValueLower(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': '穏やか',
      'steady': '安定',
      'other': 'エネルギッシュ',
    });
    return '$_temp0';
  }

  @override
  String get smartVocalsYes => 'はい、歌あり';

  @override
  String get smartVocalsNo => 'いいえ、インスト';

  @override
  String get smartLikedYes => 'いいね済み';

  @override
  String get smartLikedNo => 'いいねなし';

  @override
  String get smartYes => 'はい';

  @override
  String get smartNo => 'いいえ';

  @override
  String smartRatingValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '星5つ',
      'fourOrMore': '星4つ以上',
      'threeOrMore': '星3つ以上',
      'twoOrMore': '星2つ以上',
      'rated': '評価あり',
      'other': '評価なし',
    });
    return '$_temp0';
  }

  @override
  String smartRatingRuleValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '星5つ',
      'fourOrMore': '星4つ以上',
      'threeOrMore': '星3つ以上',
      'twoOrMore': '星2つ以上',
      'rated': 'あり',
      'other': 'なし',
    });
    return '$_temp0';
  }

  @override
  String get smartTopFolder => 'Music（最上位フォルダ）';

  @override
  String smartTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count回');
    return '$_temp0';
  }

  @override
  String smartBetweenValue(int from, int to) {
    return '$from～$to';
  }

  @override
  String smartOrMoreValue(int number) {
    return '$number以上';
  }

  @override
  String smartLengthRange(String from, String to) {
    return '$from～$to';
  }

  @override
  String get smartLengthAny => '長さ指定なし';

  @override
  String smartLengthAndMore(String time) {
    return '$time以上';
  }

  @override
  String get smartLengthNoShortest => '最短の長さなし';

  @override
  String get smartLengthNoLongest => '最長の長さなし';

  @override
  String smartSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours時間');
    return '$_temp0';
  }

  @override
  String smartSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes分');
    return '$_temp0';
  }

  @override
  String smartSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$seconds秒');
    return '$_temp0';
  }

  @override
  String get smartEditRules => '条件を編集';

  @override
  String get smartRename => '名前を変更';

  @override
  String get smartDelete => '削除';

  @override
  String get smartEmptyTitle => '現在一致する曲がありません';

  @override
  String get smartEmptyText => '条件を変えると、入る曲が増えます。';

  @override
  String get smartAnalysisRunning => '解析中のため、後で一致する曲が増える可能性があります。';

  @override
  String get smartBuilderEditTitle => '条件を編集';

  @override
  String get smartAiOffNote => 'AI機能がオフのため、スタイル、ムード、楽器、テンポ、キー、ボーカル、言語の条件は追加・変更できません。';

  @override
  String get smartRulesHeading => 'すべての条件に合う曲';

  @override
  String get smartAiTag => 'AIタグ';

  @override
  String get smartRuleOff => 'AI機能がオフの間は変更できません';

  @override
  String smartChangeRule(String rule) {
    return '条件を変更：$rule';
  }

  @override
  String smartRemoveRule(String rule) {
    return '条件を削除：$rule';
  }

  @override
  String smartRuleRemoved(String rule) {
    return '「$rule」を削除しました';
  }

  @override
  String smartNoRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '条件がまだないため、$count曲すべてが一致します。条件を追加して絞り込んでください。',
      zero: '条件はまだありません。条件を追加して曲を選んでください。',
    );
    return '$_temp0';
  }

  @override
  String get smartAddRule => '条件を追加';

  @override
  String get smartNone => '0';

  @override
  String smartPreviewMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '曲が一致');
    return '$_temp0';
  }

  @override
  String smartPreviewMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '曲が一致（現時点）');
    return '$_temp0';
  }

  @override
  String smartPreviewMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '…ほか$count曲');
    return '$_temp0';
  }

  @override
  String get smartNoMatchTitle => '一致する曲がありません';

  @override
  String get smartNoMatchText => '条件を削除するか、条件の値を増やしてください。';

  @override
  String get smartNoMusicTitle => 'ライブラリにまだ音楽がありません';

  @override
  String get smartNoMusicText => 'アプリが音楽を見つけると、条件に合う曲がここに表示されます。';

  @override
  String get smartNoMatchTextSoFar => '解析中のため、後で一致する曲が増える可能性があります。条件を削除するか、条件の値を増やしてください。';

  @override
  String get smartSave => '保存';

  @override
  String get smartSaveChanges => '変更を保存';

  @override
  String get smartNeedRule => '先に条件を1つ以上追加してください';

  @override
  String smartSavedNew(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '「$name」を保存しました · $_temp0';
  }

  @override
  String smartSaved(String name) {
    return '「$name」を保存しました';
  }

  @override
  String get smartOpen => '開く';

  @override
  String get smartAddRuleSubtitle => '曲はすべての条件に合う必要があります。';

  @override
  String get smartGroupAi => 'AIタグ';

  @override
  String get smartGroupChords => 'コードから';

  @override
  String get smartGroupFiles => 'ファイルと再生履歴';

  @override
  String get smartAiOffGroupNote => 'AI機能はオフです。これらの条件を使うには設定でオンにしてください。';

  @override
  String get smartFieldInUse => '使用中 · タップで変更';

  @override
  String get smartFieldOffAi => 'AI機能がオフの間は使えません';

  @override
  String get smartFromFiles => '音楽ファイルの情報です。';

  @override
  String smartHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'mood': '1曲に複数のムードが付くことがあります（ハッピーとパーティーなど）。',
      'energy': '踊りやすさとムードから、穏やか～エネルギッシュの段階で判定します。',
      'language': '歌の言語。AIが確信できる場合のみ表示します。',
      'folder': 'サブフォルダの曲も含みます。',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String smartHintBpm(int mediumFrom, int fastFrom) {
    return '1分あたりの拍数。$mediumFrom未満は遅い、$fastFrom以上は速いです。';
  }

  @override
  String smartYearHint(int withYear, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲中$withYear曲のタグに年があります。残りは一致しません。',
    );
    return '$_temp0';
  }

  @override
  String get smartNoPlays => '再生履歴はまだありません。最初の再生から数えます。';

  @override
  String smartSearchValues(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'スタイルを検索',
      'key': 'キーを検索',
      'language': '言語を検索',
      'artist': 'アーティストを検索',
      'album': 'アルバムを検索',
      'other': 'フォルダを検索',
    });
    return '$_temp0';
  }

  @override
  String smartMoreValues(int count) {
    return 'あと$count件。入力して探してください。';
  }

  @override
  String smartNoValues(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'ai': '曲からはまだ検出されていません。',
      'other': '曲にはまだありません。',
    });
    return '$_temp0';
  }

  @override
  String smartNothingCalled(String query) {
    return '「$query」という項目はありません。';
  }

  @override
  String smartValueSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0';
  }

  @override
  String smartValueGroupSongs(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$group · $_temp0';
  }

  @override
  String smartNumberLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'bpm': 'BPM', 'plays': '回数', 'other': '年'});
    return '$_temp0';
  }

  @override
  String get smartFrom => '最小';

  @override
  String get smartTo => '最大';

  @override
  String get smartAnd => '～';

  @override
  String smartLiveMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '曲がこの条件に一致');
    return '$_temp0';
  }

  @override
  String smartLiveMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '曲がこの条件に一致（現時点）');
    return '$_temp0';
  }

  @override
  String get smartPickOneToCount => '1つ以上選ぶと、一致する曲数が表示されます';

  @override
  String get smartPickNumberToCount => '数値を選ぶと、一致する曲数が表示されます';

  @override
  String get smartPickLengthToCount => 'つまみを動かすと、一致する曲数が表示されます';

  @override
  String get smartCancel => 'キャンセル';

  @override
  String get smartAddRuleButton => '条件を追加';

  @override
  String get smartDone => '完了';

  @override
  String get smartSongsWith => '次を含む曲：';

  @override
  String get smartAnyOfThese => 'いずれか';

  @override
  String get smartAllOfThese => 'すべて';

  @override
  String get smartHowItMatches => '一致の方法';

  @override
  String get exportPlaylistTitle => 'プレイリストを書き出す';

  @override
  String get exportAllTitle => '全プレイリストを書き出す';

  @override
  String exportPlaylistSubtitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '「$name」· $_temp0';
  }

  @override
  String exportAllSubtitle(int playlistCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount個のプレイリスト',
    );
    String _temp1 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount曲');
    return '$_temp0、$_temp1。プレイリストごとに1ファイルです。';
  }

  @override
  String get exportWhoOpens => 'ファイルをどこで開きますか？';

  @override
  String get exportForPhone => 'このスマホの別のアプリ用';

  @override
  String get exportForPhoneHint => '各曲のスマホ内の完全な場所を記録します';

  @override
  String get exportForComputer => 'パソコン用';

  @override
  String get exportForComputerHint => 'Musicフォルダ全体をコピーすれば使えます';

  @override
  String get exportFileLooks => 'ファイルの内容';

  @override
  String get exportFirstFile => '最初のファイル';

  @override
  String exportMoreSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '…ほか$_temp0';
  }

  @override
  String get exportFileNameSeparator => ' · ';

  @override
  String get exportSaveTo => '保存先';

  @override
  String get exportChange => '変更';

  @override
  String exportChangeFolder(String folder) {
    return 'フォルダを変更（現在：$folder）';
  }

  @override
  String get exportUtf8Note => 'M3U8テキストで保存するので、日本語や韓国語の曲名も正しく表示されます。';

  @override
  String get exportShare => '共有';

  @override
  String get exportSave => '保存';

  @override
  String exportSaved(String name, int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '「$name」（$_temp0）を$folderに書き出しました';
  }

  @override
  String exportSavedAll(int playlistCount, int songCount, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount個のプレイリスト',
    );
    String _temp1 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount曲');
    return '$_temp0（$_temp1）を$folderに書き出しました';
  }

  @override
  String get exportFailed => 'ファイルを保存できませんでした。もう一度お試しください。';

  @override
  String get exportLoadFailed => '書き出す曲を読み込めませんでした。';

  @override
  String get exportNothing => '書き出す曲がありません。';

  @override
  String get exportFallbackFileName => 'プレイリスト';

  @override
  String exportSnapshotNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '現在の$_temp0を保存します。ファイルは後から変わりません。';
  }

  @override
  String get exportSnapshotNoteAll => 'スマートプレイリストは現在の曲を保存します。ファイルは後から変わりません。';

  @override
  String exportChoiceTitle(String name) {
    return '「$name」を書き出す';
  }

  @override
  String exportChoiceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0。何を保存しますか？';
  }

  @override
  String get exportChoiceFile => 'プレイリストファイルのみ';

  @override
  String get exportChoiceFileHint => '小さい.m3u8ファイルです。曲は今の場所のままです。';

  @override
  String get exportChoiceZip => 'プレイリストと曲';

  @override
  String exportChoiceZipHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count個の曲ファイル');
    return 'プレイリストファイルと$_temp0を1つの.zipに';
  }

  @override
  String exportChoiceZipHintSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count個の曲ファイル');
    return 'プレイリストファイルと$_temp0を1つの.zipに · $size';
  }

  @override
  String exportChoiceSnapshot(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '現在の$_temp0を保存します。';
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
    return '「$file」を保存';
  }

  @override
  String exportZipSubtitle(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countファイル');
    return '$_temp0 · $size';
  }

  @override
  String get exportZipInside => '.zipの中身';

  @override
  String exportZipMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count個の曲ファイル');
    return '…ほか$_temp0';
  }

  @override
  String get exportZipNote => 'プレイリストファイルは隣の曲を参照するため、.zipをどこに展開しても使えます。';

  @override
  String get exportZipDownload => 'Download';

  @override
  String get exportCancel => 'キャンセル';

  @override
  String exportZipSaving(String done, String total) {
    return '保存中… $done/$total';
  }

  @override
  String exportZipSaved(String file, String folder) {
    return '「$file」を$folderに保存しました';
  }

  @override
  String get exportZipStopped => '書き出しを中止しました。何も保存されていません。';

  @override
  String exportZipLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count個の曲ファイルは読み取れないため、含まれません。',
    );
    return '$_temp0';
  }

  @override
  String exportZipNoSpace(String size) {
    return '$sizeの空き容量が足りません。何も保存されていません。';
  }

  @override
  String exportZipTooLarge(String size) {
    return 'このストレージには$sizeのファイルを保存できません。何も保存されていません。';
  }

  @override
  String exportZipSongUnreadable(String file) {
    return '「$file」を読み取れませんでした。何も保存されていません。';
  }

  @override
  String get exportZipFolderGone => 'このフォルダに保存できませんでした。何も保存されていません。';

  @override
  String get exportZipFailed => '.zipを保存できませんでした。何も保存されていません。';

  @override
  String exportZipInterrupted(String file) {
    return '「$file」の保存前にアプリが終了しました。もう一度書き出してください。';
  }

  @override
  String get searchFieldLabel => '曲、アーティスト、アルバム、プレイリスト、歌詞を検索';

  @override
  String get searchFieldHint => '曲、アーティスト、アルバム、歌詞';

  @override
  String get searchClearField => '検索を消去';

  @override
  String get searchRecent => '最近の検索';

  @override
  String get searchClear => '消去';

  @override
  String get searchRecentEmpty => '検索した言葉がここに表示されます。このスマホ内に保存されます。';

  @override
  String searchRemoveRecent(String query) {
    return '最近の検索から$queryを削除';
  }

  @override
  String get searchRecentCleared => '最近の検索を消去しました';

  @override
  String get searchBrowseBy => 'カテゴリから探す';

  @override
  String get searchBrowseStyles => 'スタイル';

  @override
  String get searchBrowseLanguages => '歌の言語';

  @override
  String searchChipLabel(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$label、$_temp0';
  }

  @override
  String get searchGroupSongs => '曲';

  @override
  String get searchGroupArtists => 'アーティスト';

  @override
  String get searchGroupAlbums => 'アルバム';

  @override
  String get searchGroupPlaylists => 'プレイリスト';

  @override
  String get searchSeeAll => 'すべて表示';

  @override
  String get searchShowLess => '表示を減らす';

  @override
  String searchArtistAndAlbum(String artist, String album) {
    return '$artist · $album';
  }

  @override
  String searchNoResults(String query) {
    return '「$query」の検索結果はありません';
  }

  @override
  String get searchNoResultsHint => 'つづりを確認するか、言葉を減らす、アーティスト名や歌詞の一節で試してください。';

  @override
  String get searchClearSearch => '検索を消去';

  @override
  String get searchLoadFailed => '検索用のライブラリを読み込めませんでした';

  @override
  String searchArtistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'アーティスト · $_temp0';
  }

  @override
  String searchAlbumRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'アルバム · $_temp0';
  }

  @override
  String searchFavouritesRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲',
      zero: 'ハートを付けた曲',
    );
    return 'プレイリスト · $_temp0';
  }

  @override
  String searchPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲',
      zero: 'まだ曲がありません',
    );
    return 'プレイリスト · $_temp0';
  }

  @override
  String searchSmartPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'スマートプレイリスト · $_temp0';
  }

  @override
  String searchSoundMixRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'サウンドミックス · $_temp0';
  }

  @override
  String get searchBrowseNoteAnalysing => '数は解析済みの曲のものです。';

  @override
  String get searchBrowseHoldHint => '言語を長押しすると非表示にできます。';

  @override
  String searchHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲は残ります');
    return '「$label」を非表示にしました。$_temp0。';
  }

  @override
  String get searchVocals => 'ボーカル';

  @override
  String get searchInstrumental => 'インストゥルメンタル';

  @override
  String get searchClearBlocks => 'すべて消去';

  @override
  String searchJoin(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {'and': 'かつ', 'other': 'または'});
    return '$_temp0';
  }

  @override
  String searchJoinLabel(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {
      'and': '「かつ」で結合中。「または」に変更',
      'other': '「または」で結合中。「かつ」に変更',
    });
    return '$_temp0';
  }

  @override
  String searchBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'スタイル',
      'language': '言語',
      'voice': 'ボーカル',
      'mood': 'ムード',
      'other': '楽器',
    });
    return '$_temp0';
  }

  @override
  String searchRemoveBlock(String label, String kind) {
    return '$label（$kind）を検索から外す';
  }

  @override
  String searchPhraseLanguage(String language) {
    return '$languageボーカル';
  }

  @override
  String get searchPhraseVocals => 'ボーカルあり';

  @override
  String get searchPhraseInstrumental => 'インストゥルメンタル';

  @override
  String searchPhraseMood(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'リラックス系',
      'happy': 'ハッピー系',
      'sad': '悲しい系',
      'aggressive': '激しい系',
      'party': 'パーティー向き',
      'other': 'アコースティック',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseMoodFeel(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'リラックスした雰囲気',
      'happy': 'ハッピーな雰囲気',
      'sad': '悲しい雰囲気',
      'aggressive': '激しい雰囲気',
      'party': 'パーティーの雰囲気',
      'other': 'アコースティックな雰囲気',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseWithFeel(String feel) {
    return '$feel';
  }

  @override
  String searchPhraseInstrument(String instrument) {
    return '$instrumentあり';
  }

  @override
  String searchWordsOr(String left, String right) {
    return '$leftまたは$right';
  }

  @override
  String searchWordsAnd(String left, String right) {
    return '$leftかつ$right';
  }

  @override
  String searchWordsGroup(String words) {
    return '（$words）';
  }

  @override
  String searchWordsEitherThenAll(String either, String rest) {
    return '$either、かつ$rest';
  }

  @override
  String searchSentenceThatAre(String words) {
    return '$wordsの曲';
  }

  @override
  String searchSentence(String words) {
    return '$wordsの曲';
  }

  @override
  String searchSentenceWithText(String sentence, String text) {
    return '$sentenceで、「$text」に一致するもの';
  }

  @override
  String searchSentenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '· $_temp0';
  }

  @override
  String searchPlayingFromText(String text) {
    return '検索「$text」';
  }

  @override
  String searchPlayingFromBlocks(String blocks) {
    return '検索：$blocks';
  }

  @override
  String searchPlayingFromTextAndBlocks(String text, String blocks) {
    return '検索「$text」 · $blocks';
  }

  @override
  String searchOpenLabelPage(String label) {
    return '$labelのページを開く';
  }

  @override
  String get searchAddToSearch => '検索に追加：';

  @override
  String searchSuggestionMeta(String kind, int count) {
    return '· $kind · $count';
  }

  @override
  String searchSuggestionLabel(String label, String kind, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$label（$kind、$_temp0）を検索に追加';
  }

  @override
  String searchBlocksNoMatch(String blocks) {
    return '$blocksに一致する曲はありません';
  }

  @override
  String searchBlocksNoMatchWithText(String blocks, String text) {
    return '$blocksと「$text」に一致する曲はありません';
  }

  @override
  String get searchBlocksNoMatchHintMany => '上の条件を外すか、「または」で結合してください。';

  @override
  String get searchBlocksNoMatchHintOne => '別の言葉を試すか、上の条件を外してください。';

  @override
  String get searchSwitchToOr => '「または」に切り替え';

  @override
  String searchFilterName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'voice': 'ボーカル',
      'style': 'スタイル',
      'language': '言語',
      'mood': 'ムード',
      'other': '楽器',
    });
    return '$_temp0';
  }

  @override
  String searchFilterPicked(String name, int count) {
    return '$name、$count件選択中';
  }

  @override
  String get searchPickerFindStyle => 'スタイルを検索';

  @override
  String get searchPickerFindInstrument => '楽器を検索';

  @override
  String get searchPickerHint => 'タップで追加。選んだものをもう一度タップすると外れます。';

  @override
  String get searchPickerFieldLabel => '追加するラベルを検索';

  @override
  String searchPickerStylesCapped(int shown, int total) {
    return '$total件中、多い順に$shown件を表示しています。残りは入力して探してください。';
  }

  @override
  String get searchPickerKeepTyping => '入力を続けると、さらに表示されます。';

  @override
  String searchPickerNone(String query) {
    return '「$query」で始まるラベルはありません';
  }

  @override
  String get searchPickerNoneHint => '曲に付いているラベルだけが一覧に出ます。';

  @override
  String get searchPickerNotAnalysed => '曲の解析が終わると、ラベルがここに表示されます。';

  @override
  String searchPickerShowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲を表示');
    return '$_temp0';
  }

  @override
  String get searchPickerDone => '完了';

  @override
  String get nowPlayingPlayingFrom => '再生元';

  @override
  String get nowPlayingClose => '再生中の画面を閉じる';

  @override
  String get nowPlayingNothing => '何も再生していません';

  @override
  String get nowPlayingAddFavourite => 'お気に入りに追加';

  @override
  String get nowPlayingRemoveFavourite => 'お気に入りから削除';

  @override
  String get nowPlayingAddedToFavourites => 'お気に入りに追加しました';

  @override
  String get nowPlayingRemovedFromFavourites => 'お気に入りから削除しました';

  @override
  String get nowPlayingRepeatOff => 'リピートオフ';

  @override
  String get nowPlayingRepeatAll => '全曲リピート';

  @override
  String get nowPlayingRepeatOne => 'この曲をリピート';

  @override
  String get aiTagOpenHint => '「曲の情報」を開く';

  @override
  String get nowPlayingSeek => '曲の再生位置';

  @override
  String nowPlayingSeekValue(String position, String duration) {
    return '$duration中$position';
  }

  @override
  String get nowPlayingMoreLikeThis => '似た曲';

  @override
  String get nowPlayingSongInfo => '曲の情報';

  @override
  String get nowPlayingQueue => 'キュー';

  @override
  String nowPlayingMoreLikeSubtitle(String title) {
    return '$titleに響きが近い、ライブラリの曲。';
  }

  @override
  String get nowPlayingVeryClose => 'とてもよく似ています';

  @override
  String get nowPlayingCloseMatch => 'よく似ています';

  @override
  String get nowPlayingLooselySimilar => '少し似ています';

  @override
  String get nowPlayingMoreLikeNone => 'この曲に響きが近い曲は、ライブラリにまだありません。';

  @override
  String get nowPlayingMoreLikeError => '似た曲を見つけられませんでした。後でもう一度お試しください。';

  @override
  String get nowPlayingPlayTheseNext => 'これらを次に再生';

  @override
  String nowPlayingUpNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '次の曲：これに似た$_temp0';
  }

  @override
  String nowPlayingPlaySong(String title) {
    return '$titleを再生';
  }

  @override
  String nowPlayingSongInfoSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get nowPlayingRatingLabel => 'あなたの評価 · 任意';

  @override
  String nowPlayingRateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(stars, locale: localeName, other: '星$starsつ');
    return '$_temp0';
  }

  @override
  String get nowPlayingRatingNote => '評価はプレイリストの絞り込みに使えます。';

  @override
  String get nowPlayingRatingNoteRated => '同じ星をもう一度タップすると消えます。評価はプレイリストの絞り込みに使えます。';

  @override
  String get nowPlayingTagsLabel => 'タグ';

  @override
  String get nowPlayingNotAnalysed => 'まだ解析していません';

  @override
  String get nowPlayingCantAnalyse => '解析できません';

  @override
  String get nowPlayingStyleLabel => 'スタイル';

  @override
  String get nowPlayingVoiceLabel => 'ボーカル';

  @override
  String get nowPlayingLanguageLabel => '言語';

  @override
  String get nowPlayingTempoLabel => 'テンポ';

  @override
  String get nowPlayingKeyLabel => 'キー';

  @override
  String get nowPlayingMoodLabel => 'ムード';

  @override
  String get nowPlayingEnergyLabel => 'エネルギー';

  @override
  String get nowPlayingHintSure => 'ほぼ確実';

  @override
  String get nowPlayingHintMaybe => '不確か、大まかな推定';

  @override
  String get nowPlayingHintUnsure => '確信がなく判定できません';

  @override
  String get nowPlayingFixedByYou => 'あなたが修正しました';

  @override
  String get nowPlayingVocals => 'ボーカル';

  @override
  String get nowPlayingInstrumental => 'インストゥルメンタル';

  @override
  String get nowPlayingLanguageUnsure => '不明';

  @override
  String nowPlayingLanguageMaybe(String language) {
    return '$languageかもしれませんが、不確かで表示できません';
  }

  @override
  String get nowPlayingNoSinging => '歌なし';

  @override
  String nowPlayingTempo(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {'slow': '遅い', 'medium': '普通', 'other': '速い'});
    return '$bpm BPM（$_temp0）';
  }

  @override
  String get nowPlayingEnergyCalm => '穏やか';

  @override
  String get nowPlayingEnergyEnergetic => 'エネルギッシュ';

  @override
  String get nowPlayingFile => 'ファイル';

  @override
  String get nowPlayingLength => '長さ';

  @override
  String get nowPlayingMenuLabel => 'その他のオプション';

  @override
  String get nowPlayingAdd => '追加';

  @override
  String get nowPlayingAddLabel => 'プレイリストに追加';

  @override
  String get sleepTimerTitle => 'スリープタイマー';

  @override
  String get sleepTimerMenuOn => 'スリープタイマー · オン';

  @override
  String get sleepTimerSubtitle => '音楽がフェードアウトして停止します。';

  @override
  String sleepTimerMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes分');
    return '$_temp0';
  }

  @override
  String get sleepTimerOneHour => '1時間';

  @override
  String get sleepTimerEndOfSong => 'この曲の終わりまで';

  @override
  String get sleepTimerTurnOff => 'タイマーをオフにする';

  @override
  String sleepTimerStopsIn(String time) {
    return '$time後に停止します';
  }

  @override
  String get sleepTimerStopsAfterSong => 'この曲の後に停止します';

  @override
  String get sleepTimerCancel => 'キャンセル';

  @override
  String get sleepTimerOff => 'スリープタイマーをオフにしました';

  @override
  String libraryJoined(String first, String second) {
    return '$first · $second';
  }

  @override
  String libraryChipCount(String label, int count) {
    return '$label  $count';
  }

  @override
  String get queueTitle => 'キュー';

  @override
  String get queueClose => 'キューを閉じる';

  @override
  String get queueNowPlaying => '再生中';

  @override
  String queuePlayingFrom(String listName) {
    return '再生元：$listName';
  }

  @override
  String get queueAddedByYou => 'あなたが追加した曲';

  @override
  String queueAddedByYouCount(String songs) {
    return '$songs · 次に再生';
  }

  @override
  String get queueUpNext => '次の曲';

  @override
  String queueThenFrom(String listName) {
    return 'その後は$listNameから';
  }

  @override
  String queueMoreSongs(int hidden) {
    String _temp0 = intl.Intl.pluralLogic(hidden, locale: localeName, other: 'ほか$hidden曲');
    return '$_temp0';
  }

  @override
  String queueShowMore(int count) {
    return 'さらに$count曲を表示';
  }

  @override
  String get queuePlayNext => '次に再生';

  @override
  String get queueRemove => '外す';

  @override
  String queueRemoved(String title) {
    return '「$title」を外しました';
  }

  @override
  String queuePlaysNext(String title) {
    return '「$title」を次に再生します';
  }

  @override
  String queuePlaysNextCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲を次に再生します');
    return '$_temp0';
  }

  @override
  String queueDragHandle(String title) {
    return '$titleを並べ替え。長押ししてドラッグで移動します。';
  }

  @override
  String get queueEmptyTitle => '次の曲はありません';

  @override
  String get queueEmptyMessage => 'この曲が終わると、音楽が止まります。';

  @override
  String get queuePlayMoreLikeThis => '似た曲を続けて再生';

  @override
  String queueHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'この曲より前の$count曲');
    return '$_temp0';
  }

  @override
  String get queueNoHistory => 'この曲より前の曲はありません';

  @override
  String queueHistoryShowingLast(int shown, int total) {
    return '$total曲中、直近の$shown曲を表示';
  }

  @override
  String queuePlaySong(String title) {
    return '$titleを再生';
  }

  @override
  String get queueClear => '消去';

  @override
  String queueCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '追加した$count曲を消去しました');
    return '$_temp0';
  }

  @override
  String get homeMixNamesSeparator => '、';

  @override
  String get mixesNamesSeparator => '、';

  @override
  String get mixesStylesSeparator => '、';

  @override
  String get nowPlayingStyleSeparator => ' · ';

  @override
  String nowPlayingEnergyLevel(String word) {
    String _temp0 = intl.Intl.selectLogic(word, {
      'calm': '穏やか',
      'steady': '安定',
      'other': 'エネルギッシュ',
    });
    return '$_temp0';
  }

  @override
  String tagFixTitle(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'スタイルが違う？',
      'language': '言語が違う？',
      'vocals': '歌あり？インスト？',
      'bpm': 'テンポが違う？',
      'longFile': 'ミックス？1曲？',
      'other': 'キーが違う？',
    });
    return '$_temp0';
  }

  @override
  String tagFixSongLine(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get tagFixBackToSongInfo => '曲の情報に戻る';

  @override
  String get aiTagMix => '複数曲のミックス';

  @override
  String aiTagMixStyle(String style) {
    return 'ミックス · $style';
  }

  @override
  String get songInfoLongFileLabel => '長いファイル';

  @override
  String get songInfoLongFileMix => '複数曲のミックス';

  @override
  String get songInfoLongFileMixHint => 'テンポとキーは曲ごとに変わります';

  @override
  String get songInfoLongFileOnePiece => '1曲';

  @override
  String get songInfoLongFileOnePieceHint => 'テンポとキーが決まった1曲';

  @override
  String songInfoAppSaid(String value) {
    return 'アプリの判定：$value';
  }

  @override
  String get songInfoMixValue => 'ミックス';

  @override
  String get songInfoMixChanges => '曲ごとに変わります';

  @override
  String get songInfoMixBlend => 'ミックス全体の混合';

  @override
  String get songInfoMixBlendRough => 'ミックス全体の混合、大まかな推定';

  @override
  String get songInfoMixLanguage => 'ミックスの一部より';

  @override
  String get tagFixAppGuessed => 'アプリの推定';

  @override
  String tagFixLongMixNote(int minutes, String word) {
    return '$minutes分を超え、名前に「$word」が含まれています。';
  }

  @override
  String tagFixLongOnePieceNote(int minutes) {
    return '$minutes分を超えていますが、名前に「mix」などの言葉がありません。';
  }

  @override
  String get tagFixThisIsMix => 'これはミックス';

  @override
  String get tagFixThisIsMixDetail => '1ファイルに複数の曲があります。テンポとキーは「ミックス」と表示され、テンポとキーの絞り込みから除外されます。';

  @override
  String get tagFixThisIsOnePiece => 'これは1曲';

  @override
  String get tagFixThisIsOnePieceDetail => '長い1曲または1作品です。固有のテンポとキーを表示します。';

  @override
  String get tagFixMarkedMix => 'ミックスに設定しました';

  @override
  String get tagFixMarkedOnePiece => '1曲に設定しました';

  @override
  String get tagFixBackToApp => 'アプリの推定に戻す';

  @override
  String get tagFixMixGuess => 'ミックス（曲ごとに変化）';

  @override
  String tagFixMixHeardTempo(int minutes, int bpm) {
    return '中央の$minutes分では$bpm BPMと判定しました。';
  }

  @override
  String tagFixMixHeardKey(int minutes, String key) {
    return '中央の$minutes分では$keyと判定しました。';
  }

  @override
  String get tagFixAiGuessed => 'AIの推定';

  @override
  String get tagFixPickRight => '正しいものを選んでください';

  @override
  String tagFixStyleGuessNote(int percent) {
    return '$percent%以上の推定すべてに曲が表示されます。';
  }

  @override
  String tagFixPercent(int percent) {
    return '$percent%';
  }

  @override
  String tagFixLanguageSure(int percent) {
    return '確度$percent%';
  }

  @override
  String tagFixLanguageTooUnsure(int percent) {
    return '確度$percent%、不確かで表示しません';
  }

  @override
  String get tagFixNoSinging => '歌なし';

  @override
  String get tagFixUnknown => '不明';

  @override
  String get tagFixHasSinging => '歌あり';

  @override
  String get tagFixInstrumental => 'インストゥルメンタル';

  @override
  String tagFixTempoGuess(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {'slow': '遅い', 'medium': '普通', 'other': '速い'});
    return 'テンポ$bpm BPM（$_temp0）';
  }

  @override
  String tagFixKeyGuess(String key) {
    return 'キー：$key';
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
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'メジャー', 'other': 'マイナー'});
    return '$note $_temp0';
  }

  @override
  String tagFixSearchHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'K-popなどのスタイルを入力',
      'other': '韓国語などの言語を入力',
    });
    return '$_temp0';
  }

  @override
  String tagFixSearchLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'style': 'スタイルを検索', 'other': '言語を検索'});
    return '$_temp0';
  }

  @override
  String tagFixAiGuessPercent(int percent) {
    return 'AIの推定、$percent%';
  }

  @override
  String get tagFixTheAisGuess => 'AIの推定';

  @override
  String get tagFixTheAppsGuess => 'アプリの推定';

  @override
  String get tagFixKeepTyping => '入力を続けると、さらに表示されます。';

  @override
  String tagFixNoMatch(String field, String typed) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '「$typed」で始まるものはありません。AIが知っているスタイルは決まった一覧だけです。',
      'other': '「$typed」で始まるものはありません。AIが知っている言語は決まった一覧だけです。',
    });
    return '$_temp0';
  }

  @override
  String get tagFixNoSingingChoice => '歌はありません';

  @override
  String get tagFixNoSingingChoiceDetail => 'インストゥルメンタルにして、言語を削除します';

  @override
  String tagFixAlsoRemovesLanguage(String language) {
    return '言語（$language）も削除します';
  }

  @override
  String get tagFixTempoSlower => '1 BPM遅く';

  @override
  String get tagFixTempoFaster => '1 BPM速く';

  @override
  String get tagFixTempoField => 'テンポ（BPM）';

  @override
  String get tagFixBpm => 'BPM';

  @override
  String get tagFixTempoHelp => 'テンポの推定は、実際の速さの半分や2倍になることがよくあります。';

  @override
  String tagFixHalfTempo(int bpm) {
    return '半分：$bpm BPM';
  }

  @override
  String tagFixDoubleTempo(int bpm) {
    return '2倍：$bpm BPM';
  }

  @override
  String get tagFixSaveTempo => 'テンポを保存';

  @override
  String get tagFixSaveKey => 'キーを保存';

  @override
  String get tagFixKeyNote => 'キーの音名';

  @override
  String tagFixScale(String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'メジャー', 'other': 'マイナー'});
    return '$_temp0';
  }

  @override
  String get tagFixNone => 'どれでもない / タグを付けない';

  @override
  String tagFixNoneDetail(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'どのスタイルにも表示されません',
      'language': '言語は表示されません',
      'vocals': 'ボーカルは表示されません',
      'bpm': 'テンポは表示されません',
      'other': 'キーは表示されません',
    });
    return '$_temp0';
  }

  @override
  String get tagFixStaysInApp => '修正内容はこのアプリ内に保存されます。音楽ファイルには書き込まれません。';

  @override
  String tagFixStyleSet(String style) {
    return 'スタイルを$styleに設定しました';
  }

  @override
  String tagFixLanguageSet(String language) {
    return '言語を$languageに設定しました';
  }

  @override
  String tagFixMoodSet(String mood) {
    return 'ムードを$moodに設定しました';
  }

  @override
  String tagFixTempoSet(int bpm) {
    return 'テンポを$bpm BPMに設定しました';
  }

  @override
  String tagFixKeySet(String key) {
    return 'キーを$keyに設定しました';
  }

  @override
  String tagFixTagRemoved(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'スタイルのタグを削除しました',
      'language': '言語を削除しました',
      'vocals': 'ボーカルのタグを削除しました',
      'bpm': 'テンポのタグを削除しました',
      'other': 'キーのタグを削除しました',
    });
    return '$_temp0';
  }

  @override
  String get tagFixMarkedInstrumental => 'インストゥルメンタルにしました';

  @override
  String get tagFixMarkedInstrumentalLanguageToo => 'インストゥルメンタルにして、言語も削除しました。';

  @override
  String get tagFixMarkedSinging => '歌ありにしました';

  @override
  String tagFixAiSaid(String value) {
    return 'AIの判定：$value';
  }

  @override
  String get tagFixBackToAi => 'AIの推定に戻す';

  @override
  String get tagFixLoadError => 'この曲のタグを読み込めませんでした。';

  @override
  String get tagFixSimilarTitle => '似た曲も修正しますか？';

  @override
  String tagFixSimilarLanguage(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '響きが似た$count曲にも$languageのタグがあります。これらから$languageを削除します。',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarVoice(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '響きが似た$count曲にも$languageのタグがあります。これらをインストゥルメンタルにして、$languageを削除します。',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarStyle(int count, String style) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '響きが似ていて同じフォルダにある$count曲にも$styleのタグがあります。これらのスタイルタグを削除します。',
    );
    return '$_temp0';
  }

  @override
  String tagFixTaggedLanguage(String language, int percent) {
    return '$languageのタグ、確度$percent%';
  }

  @override
  String tagFixTaggedStyle(String style) {
    return '$styleのタグ';
  }

  @override
  String get tagFixSimilarNote => '曲の響きからの提案です。正しい曲はチェックを外してください。';

  @override
  String get tagFixNotNow => '今はしない';

  @override
  String tagFixFixSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲を修正',
      zero: '何も修正しない',
    );
    return '$_temp0';
  }

  @override
  String tagFixFixedMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'ほか$count曲を修正しました');
    return '$_temp0';
  }

  @override
  String get queueAddedByYouBadge => 'あなたが追加';

  @override
  String get languageEn => '英語';

  @override
  String get languageZh => '中国語';

  @override
  String get languageDe => 'ドイツ語';

  @override
  String get languageEs => 'スペイン語';

  @override
  String get languageRu => 'ロシア語';

  @override
  String get languageKo => '韓国語';

  @override
  String get languageFr => 'フランス語';

  @override
  String get languageJa => '日本語';

  @override
  String get languagePt => 'ポルトガル語';

  @override
  String get languageTr => 'トルコ語';

  @override
  String get languagePl => 'ポーランド語';

  @override
  String get languageCa => 'カタルーニャ語';

  @override
  String get languageNl => 'オランダ語';

  @override
  String get languageAr => 'アラビア語';

  @override
  String get languageSv => 'スウェーデン語';

  @override
  String get languageIt => 'イタリア語';

  @override
  String get languageId => 'インドネシア語';

  @override
  String get languageHi => 'ヒンディー語';

  @override
  String get languageFi => 'フィンランド語';

  @override
  String get languageVi => 'ベトナム語';

  @override
  String get languageHe => 'ヘブライ語';

  @override
  String get languageUk => 'ウクライナ語';

  @override
  String get languageEl => 'ギリシャ語';

  @override
  String get languageMs => 'マレー語';

  @override
  String get languageCs => 'チェコ語';

  @override
  String get languageRo => 'ルーマニア語';

  @override
  String get languageDa => 'デンマーク語';

  @override
  String get languageHu => 'ハンガリー語';

  @override
  String get languageTa => 'タミル語';

  @override
  String get languageNo => 'ノルウェー語';

  @override
  String get languageTh => 'タイ語';

  @override
  String get languageUr => 'ウルドゥー語';

  @override
  String get languageHr => 'クロアチア語';

  @override
  String get languageBg => 'ブルガリア語';

  @override
  String get languageLt => 'リトアニア語';

  @override
  String get languageLa => 'ラテン語';

  @override
  String get languageMi => 'マオリ語';

  @override
  String get languageMl => 'マラヤーラム語';

  @override
  String get languageCy => 'ウェールズ語';

  @override
  String get languageSk => 'スロバキア語';

  @override
  String get languageTe => 'テルグ語';

  @override
  String get languageFa => 'ペルシア語';

  @override
  String get languageLv => 'ラトビア語';

  @override
  String get languageBn => 'ベンガル語';

  @override
  String get languageSr => 'セルビア語';

  @override
  String get languageAz => 'アゼルバイジャン語';

  @override
  String get languageSl => 'スロベニア語';

  @override
  String get languageKn => 'カンナダ語';

  @override
  String get languageEt => 'エストニア語';

  @override
  String get languageMk => 'マケドニア語';

  @override
  String get languageBr => 'ブルトン語';

  @override
  String get languageEu => 'バスク語';

  @override
  String get languageIs => 'アイスランド語';

  @override
  String get languageHy => 'アルメニア語';

  @override
  String get languageNe => 'ネパール語';

  @override
  String get languageMn => 'モンゴル語';

  @override
  String get languageBs => 'ボスニア語';

  @override
  String get languageKk => 'カザフ語';

  @override
  String get languageSq => 'アルバニア語';

  @override
  String get languageSw => 'スワヒリ語';

  @override
  String get languageGl => 'ガリシア語';

  @override
  String get languageMr => 'マラーティー語';

  @override
  String get languagePa => 'パンジャブ語';

  @override
  String get languageSi => 'シンハラ語';

  @override
  String get languageKm => 'クメール語';

  @override
  String get languageSn => 'ショナ語';

  @override
  String get languageYo => 'ヨルバ語';

  @override
  String get languageSo => 'ソマリ語';

  @override
  String get languageAf => 'アフリカーンス語';

  @override
  String get languageOc => 'オック語';

  @override
  String get languageKa => 'ジョージア語';

  @override
  String get languageBe => 'ベラルーシ語';

  @override
  String get languageTg => 'タジク語';

  @override
  String get languageSd => 'シンド語';

  @override
  String get languageGu => 'グジャラート語';

  @override
  String get languageAm => 'アムハラ語';

  @override
  String get languageYi => 'イディッシュ語';

  @override
  String get languageLo => 'ラオ語';

  @override
  String get languageUz => 'ウズベク語';

  @override
  String get languageFo => 'フェロー語';

  @override
  String get languageHt => 'ハイチ・クレオール語';

  @override
  String get languagePs => 'パシュトー語';

  @override
  String get languageTk => 'トルクメン語';

  @override
  String get languageNn => 'ニーノシュク';

  @override
  String get languageMt => 'マルタ語';

  @override
  String get languageSa => 'サンスクリット語';

  @override
  String get languageLb => 'ルクセンブルク語';

  @override
  String get languageMy => 'ミャンマー語';

  @override
  String get languageBo => 'チベット語';

  @override
  String get languageTl => 'タガログ語';

  @override
  String get languageMg => 'マダガスカル語';

  @override
  String get languageAs => 'アッサム語';

  @override
  String get languageTt => 'タタール語';

  @override
  String get languageHaw => 'ハワイ語';

  @override
  String get languageLn => 'リンガラ語';

  @override
  String get languageHa => 'ハウサ語';

  @override
  String get languageBa => 'バシキール語';

  @override
  String get languageJw => 'ジャワ語';

  @override
  String get languageSu => 'スンダ語';

  @override
  String get languageYue => '広東語';

  @override
  String languageCodeFallback(String code) {
    return '言語コード $code';
  }

  @override
  String instrumentTagName(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'ピアノ',
      'synth': 'シンセ',
      'drums': 'ドラム',
      'guitar': 'ギター',
      'other': 'バイオリン',
    });
    return '$_temp0';
  }

  @override
  String instrumentTagNameLower(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'ピアノ',
      'synth': 'シンセ',
      'drums': 'ドラム',
      'guitar': 'ギター',
      'other': 'バイオリン',
    });
    return '$_temp0';
  }

  @override
  String instrumentNoTag(String instrument) {
    return '$instrumentなし';
  }

  @override
  String tagKindName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'スタイル',
      'language': '言語',
      'mood': 'ムード',
      'other': '楽器',
    });
    return '$_temp0';
  }

  @override
  String get appSongInfoWrong => '違う？';

  @override
  String get appSongInfoChange => '変更';

  @override
  String get shuffleTitle => 'シャッフル';

  @override
  String get shuffleScopeWholeLibrary => 'ライブラリ全体';

  @override
  String get shuffleKindOff => 'オフ';

  @override
  String get shuffleKindOffDetail => 'リストの順に再生します';

  @override
  String get shuffleKindRandom => 'シャッフル';

  @override
  String get shuffleKindRandomDetail => 'ランダムな順';

  @override
  String get shuffleKindSimilarity => '似た曲順シャッフル';

  @override
  String get shuffleKindSimilarityDetail => '次の曲はいつも、前の曲に似た響きです。「似た曲」と同じ方法で選びます。';

  @override
  String shuffleButtonTooltip(String kind) {
    return 'シャッフル：$kind';
  }

  @override
  String get onboardingWelcomeBody => 'あなたが持っている曲のための無料プレーヤー。オフラインで動き、音楽を理解します。';

  @override
  String get onboardingAccessBody => 'この端末の曲を見つけて再生するため、Androidが「音楽とオーディオ」の権限を求めます。';

  @override
  String get onboardingAccessFactOnlyAudio => '音楽と音声ファイルのみ';

  @override
  String get onboardingAccessFactOnlyAudioHint => '写真、動画、その他のファイルは対象外です。';

  @override
  String get onboardingAccessFactFilesKept => 'ファイルはそのままです';

  @override
  String get onboardingAccessFactFilesKeptHint => 'あなたが指示したときだけ、ファイルを変更・削除します。';

  @override
  String get onboardingAccessFactNothingSent => 'どこにも送信しません';

  @override
  String get onboardingAccessFactNothingSentHint => '音楽はこのスマホから出ません。';

  @override
  String get onboardingDeniedBody => '権限がないと、アプリは曲を見つけられません。「再試行」をタップして「許可」を選んでください。';

  @override
  String get onboardingDeniedNote => 'Androidが確認するのは最大2回です。その後は、スマホの設定からのみ音楽へのアクセスをオンにできます。';

  @override
  String get onboardingBlockedTitle => '設定で音楽へのアクセスをオンにしてください';

  @override
  String get onboardingBlockedBody => 'Androidは今後確認しません。スマホの設定のこのアプリから、オンにできます。';

  @override
  String onboardingBlockedStepOpen(String button) {
    return '$buttonをタップします。';
  }

  @override
  String onboardingBlockedStepPermissions(String permissions, String musicAndAudio) {
    return '$permissions、次に$musicAndAudioをタップします。';
  }

  @override
  String onboardingBlockedStepAllow(String allow) {
    return '$allowを選んで戻ってください。アプリは自動で先に進みます。';
  }

  @override
  String get onboardingAndroidPermissions => '権限';

  @override
  String get onboardingAndroidMusicAndAudio => '音楽とオーディオ';

  @override
  String get onboardingAndroidAllow => '許可';

  @override
  String get onboardingFoldersBody =>
      'オーディオブックや着信音など、ライブラリに入れないフォルダのチェックを外してください。曲やミックスに含まれなくなります。';

  @override
  String onboardingFoldersSummary(String songs, String folders) {
    return '$foldersに$songs';
  }

  @override
  String onboardingFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countフォルダ');
    return '$_temp0';
  }

  @override
  String onboardingFoldersSummarySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countフォルダをスキップします。その曲はアプリに表示されませんが、削除はされません。',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersSummaryAllTicked => 'すべてチェック済み';

  @override
  String onboardingFoldersLookLikeNotMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countフォルダはオーディオブックか着信音のようなので、チェックを外してあります。',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersNoneLookLikeNotMusic => 'オーディオブックや着信音らしいフォルダはありません。';

  @override
  String onboardingFolderLooksLike(String kind) {
    return '$kindのようです';
  }

  @override
  String onboardingFolderRowHint(String songs, String looksLike) {
    return '$songs · $looksLike';
  }

  @override
  String get onboardingAnalysisBody => 'アプリが各曲を一度ずつ聴き、スタイル、ムード、テンポをタグ付けします。「似た曲」やホームのミックスに使われます。';

  @override
  String get onboardingAnalysisFactOnPhone => 'このスマホ上で';

  @override
  String get onboardingAnalysisFactOnPhoneHint => 'データはスマホの外に出ず、オフラインで動きます。';

  @override
  String get onboardingAnalysisFactBackground => 'バックグラウンドで';

  @override
  String get onboardingAnalysisFactBackgroundHint => 'その間もアプリを使えます。';

  @override
  String get onboardingAnalysisFactCharging => '充電中が最も速いです';

  @override
  String shuffleSheetStartList(String list) {
    return '$listを新しい順序で再生します。';
  }

  @override
  String get shuffleSheetStartLibrary => 'ライブラリ全体をシャッフルします。';

  @override
  String shuffleSheetPlayingFrom(String list) {
    return '再生元：$list。次に再生される曲が変わります。';
  }

  @override
  String shuffleSimilarityPartial(int analysed, int total) {
    return '現在、$total曲中$analysed曲が解析済みです。残りはその後にランダムな順で再生します。';
  }

  @override
  String get shuffleSimilarityAiOff => 'AI機能が必要です。設定でオフになっています。';

  @override
  String get shuffleSimilarityNoSongsAnalysed => '曲の解析が必要です。まだ解析済みの曲がありません。設定で開始してください。';

  @override
  String get shuffleSimilarityAnalysing => '曲の解析が必要です。解析は開始済みで、最初のまとまりが終わると使えます。';

  @override
  String get shuffleSimilarityNoneInList => 'これらの曲はまだ解析されていません。';

  @override
  String shuffleCoversList(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$listの$count曲をシャッフルします',
    );
    return '$_temp0';
  }

  @override
  String shuffleCoversLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '全$count曲をシャッフルします');
    return '$_temp0';
  }

  @override
  String get shuffleDone => '完了';

  @override
  String get shuffleOn => 'シャッフルオン';

  @override
  String get shuffleSimilarityOn => '似た曲順シャッフルオン';

  @override
  String get shuffleOffSnack => 'シャッフルオフ · リストの順に戻ります';

  @override
  String get shuffleOptions => 'オプション';

  @override
  String shuffleSnackFromPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'プレイリスト「$name」の$_temp0';
  }

  @override
  String shuffleSnackFromSmartPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'スマートプレイリスト「$name」の$_temp0';
  }

  @override
  String shuffleSnackFromMix(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'ミックス「$name」の$_temp0';
  }

  @override
  String shuffleSnackFromAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'アルバム「$name」の$_temp0';
  }

  @override
  String shuffleSnackByArtist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$nameの$_temp0';
  }

  @override
  String shuffleSnackFromFolder(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'フォルダ「$name」の$_temp0';
  }

  @override
  String shuffleSnackFromStyle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'スタイル「$name」の$_temp0';
  }

  @override
  String shuffleSnackFromLanguage(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$nameで歌われている$_temp0';
  }

  @override
  String shuffleSnackFromFavourites(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'お気に入りの$_temp0';
  }

  @override
  String shuffleSnackFromSearch(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '検索結果の$_temp0';
  }

  @override
  String shuffleSnackFromRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '「最近再生した曲」の$_temp0';
  }

  @override
  String shuffleSnackFromMostPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '「よく聴いた曲」の$_temp0';
  }

  @override
  String shuffleSnackFromOther(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '「$name」の$_temp0';
  }

  @override
  String shuffleSnackFromMood(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '「$name」のタグが付いた$_temp0';
  }

  @override
  String shuffleSnackFromInstrument(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$nameを含む$_temp0';
  }

  @override
  String shuffleSnackFromProgression(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'コード進行「$name」の$_temp0';
  }

  @override
  String shuffleSnackFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'ライブラリの$_temp0';
  }

  @override
  String shuffleSnackWholeLibrary(int count) {
    return 'ライブラリの全$count曲';
  }

  @override
  String shuffleSnackRandom(String what) {
    return '$whatをシャッフル再生します';
  }

  @override
  String shuffleSnackSimilarity(String what) {
    return '似た曲順でシャッフル · $what';
  }

  @override
  String shuffleSnackTapAgain(String message) {
    return '$message · もう一度タップで似た曲順シャッフル';
  }

  @override
  String get shuffleSnackSimilarityExplained => '似た曲順シャッフル · 次の曲はいつも前の曲に似た響きです。';

  @override
  String shuffleSnackSimilarityExplainedPartial(int analysed, int total) {
    return '似た曲順シャッフル · 次の曲はいつも前の曲に似た響きです。$total曲中$analysed曲が解析済みで、残りはその後に再生します。';
  }

  @override
  String get shuffleTapHintTurnOn => 'シャッフルをオンにする';

  @override
  String get shuffleTapHintNext => 'シャッフルを切り替える';

  @override
  String get shuffleTapHintTurnOff => 'シャッフルをオフにする';

  @override
  String get shuffleMoreWays => 'その他のシャッフル方法';

  @override
  String get shuffleRowOff => 'シャッフルはオフです';

  @override
  String get shuffleRowOn => 'シャッフルはオンです';

  @override
  String get shuffleRowSimilarityOn => '似た曲順シャッフルはオンです';

  @override
  String get shuffleRowSimilarityDetail => '次の曲はいつも、前の曲に似た響きです';

  @override
  String shuffleUpNextShuffled(String songs) {
    return '$songs · シャッフル済み';
  }

  @override
  String shuffleUpNextShuffledBySimilarity(String songs) {
    return '$songs · 似た曲順でシャッフル済み';
  }

  @override
  String get shuffleWholeLibrary => 'ライブラリ全体をシャッフル';

  @override
  String shuffleEmptyQueueHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '「ライブラリ全体をシャッフル」は全$count曲をランダムな順で再生します。',
    );
    return '$_temp0';
  }

  @override
  String get shuffleEmptyQueueMoreLikeThisHint => '「似た曲」はこの曲に似た響きの曲を追加します。';

  @override
  String get shuffleAiOffFallback => 'AI機能がオフになったため、似た曲順シャッフルは通常のシャッフルになりました';

  @override
  String tagFamilyFixTitle(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {'mood': 'ムードが違う？', 'other': '楽器が違う？'});
    return '$_temp0';
  }

  @override
  String get tagFamilyShown => '表示中';

  @override
  String get tagFamilyNotShown => '非表示';

  @override
  String tagFamilyMoodRule(int percent) {
    return 'ムードは、AIの確度が$percent%以上のときに表示されます。最初の4つのうち最も強いものは常に表示されます。悲しいとリラックスの両方の曲は、悲しいだけを表示します。';
  }

  @override
  String get tagFamilyTurnOnMoods => '当てはまるムードをすべてオンにしてください';

  @override
  String get tagFixSaveMood => 'ムードを保存';

  @override
  String tagFamilyInstrumentRule(int rank, int percent) {
    return '楽器は、AIがよく聞き取る上位$rankつに入り、$percent%以上の場合に表示されます。';
  }

  @override
  String tagFamilyRemovesTag(String tag) {
    return 'この曲から$tagを削除します';
  }

  @override
  String get tagFamilyAddMissing => '足りないものを追加';

  @override
  String tagFamilyAiSure(int percent) {
    return 'AI：確度$percent%';
  }

  @override
  String tagFamilyNoneDetail(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {'mood': 'ムードは表示されません', 'other': '楽器は表示されません'});
    return '$_temp0';
  }

  @override
  String tagFamilyRemoved(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'ムードのタグを削除しました',
      'other': '楽器のタグを削除しました',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyNone => 'なし';

  @override
  String get songInfoInstrumentsLabel => '楽器';

  @override
  String songInfoTagChipLabel(String tag) {
    return '$tag。違う？変更する';
  }

  @override
  String get songInfoAddInstrument => '楽器を追加';

  @override
  String get stylesMoodsAndInstruments => 'ムードと楽器';

  @override
  String get songInfoMoodSeparator => ' · ';

  @override
  String get songInfoInstrumentsWrongLabel => '楽器が違う？変更する';

  @override
  String get songInfoNotTagged => 'タグなし';

  @override
  String get songInfoNoStyle => 'スタイルなし';

  @override
  String get songInfoNoLanguage => '言語なし';

  @override
  String get songInfoLanguageNotShown => '非表示';

  @override
  String songInfoLanguageHiddenHint(String language) {
    return '$languageを非表示にしています。「ライブラリ」›「スタイル」で再表示できます。';
  }

  @override
  String get songInfoLanguageRemovedHint => 'インストゥルメンタルにしたときに削除されました';

  @override
  String songInfoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String songInfoRowWrongLabel(String label) {
    return '$labelが違う？変更する';
  }

  @override
  String get songInfoLoudnessLabel => 'ラウドネス';

  @override
  String songInfoLoudnessValue(String loudness) {
    return '$loudness LUFS';
  }

  @override
  String get songInfoLoudnessNotMeasured => '未測定';

  @override
  String get songInfoLoudnessCantMeasure => '測定できません';

  @override
  String get songInfoLoudnessFromTag => 'ファイルのReplayGainタグより';

  @override
  String songInfoLoudnessDbLouder(String db) {
    return '$db dB大きく';
  }

  @override
  String songInfoLoudnessDbQuieter(String db) {
    return '$db dB小さく';
  }

  @override
  String songInfoLoudnessTarget(String target, String name) {
    return '目標の$target LUFS（$name）';
  }

  @override
  String songInfoLoudnessTargetUnnamed(String target) {
    return '目標の$target LUFS';
  }

  @override
  String songInfoLoudnessReaches(String change, String output, String target) {
    return '音量の均一化により、$outputでは$changeなり、$targetになります。';
  }

  @override
  String songInfoLoudnessMostAdded(String change, String output, String missing, String target) {
    return '音量の均一化により、$outputでは$changeなります。これはSuzuが上げる上限です。それでも$targetより$missingなります。';
  }

  @override
  String songInfoLoudnessMostTaken(String change, String output, String missing, String target) {
    return '音量の均一化により、$outputでは$changeなります。これはSuzuが下げる上限です。それでも$targetより$missingなります。';
  }

  @override
  String songInfoLoudnessOnTarget(String target) {
    return 'すでに$targetのため、音量の均一化では変わりません。';
  }

  @override
  String songInfoLoudnessOff(String output) {
    return '$outputでは音量の均一化がオフのため、この曲は変わりません。';
  }

  @override
  String get songInfoLoudnessNextStart => '次にこの曲を再生するときから適用されます。';

  @override
  String songInfoLoudnessUnknownUnchanged(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': '曲が無音、短すぎる、または破損している可能性があるため、',
      'other': 'Suzuは曲の解析時に測定します。それまでは',
    });
    return '$_temp0音量の均一化では変わりません。';
  }

  @override
  String songInfoLoudnessUnknownChanged(String why, String change, String loudness) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': '曲が無音、短すぎる、または破損している可能性があるため、',
      'other': 'Suzuは曲の解析時に測定します。それまでは',
    });
    return '$_temp0音量の均一化は$loudness LUFSとみなして$changeします。';
  }

  @override
  String songInfoLoudnessUnknownOff(String why, String output) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': '曲が無音、短すぎる、または破損している可能性があります。',
      'other': 'Suzuは曲の解析時に測定します。',
    });
    return '$_temp0$outputでは音量の均一化がオフのため、この曲は変わりません。';
  }

  @override
  String get songInfoLoudnessSoftening => '「大きな音を抑える」により、大きな部分の音量も下がります。';

  @override
  String get songInfoLoudnessUnit => 'LUFSは、音が平均してどれくらい大きく聞こえるかの単位です。';

  @override
  String get songInfoLoudnessScaleQuieter => '小さい';

  @override
  String get songInfoLoudnessScaleLouder => '大きい';

  @override
  String get songInfoLoudnessKeyFile => 'ファイル';

  @override
  String get songInfoLoudnessKeyAfter => '均一化後';

  @override
  String get songInfoLoudnessKeyTarget => '目標';

  @override
  String get songInfoLoudnessSettings => '音量の均一化の設定';

  @override
  String tagFixFamilyTagRemoved(String tag) {
    return '$tagを削除しました';
  }

  @override
  String tagFixFamilyTagAdded(String tag) {
    return '$tagを追加しました';
  }

  @override
  String tagFixAiGuessAlsoRemovesLanguage(String language) {
    return 'AIの推定。言語（$language）も削除します';
  }

  @override
  String stylesTagChipLabel(String label, String kind, String songs) {
    return '$label、$kind、$songs';
  }

  @override
  String get libraryFilterInstruments => '楽器';

  @override
  String analysisRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total曲中$done曲を解析済み');
    return '$_temp0';
  }

  @override
  String analysisStarting(int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total曲の解析を開始しています');
    return '$_temp0';
  }

  @override
  String get analysisTimeLeftNotKnown => '残り時間を計算中';

  @override
  String get analysisTimeLeftUnderAMinute => '残り1分未満';

  @override
  String analysisTimeLeftMinutes(int minutes) {
    return '残り約$minutes分';
  }

  @override
  String analysisTimeLeftHours(int hours) {
    return '残り約$hours時間';
  }

  @override
  String analysisTimeLeftHoursMinutes(int hours, int minutes) {
    return '残り約$hours時間$minutes分';
  }

  @override
  String get analysisWaitingForCharging => '一時停止中 · 充電を待っています';

  @override
  String analysisSongsDone(int done, int total) {
    return '$total曲中$done曲が完了';
  }

  @override
  String analysisSongsAnalysed(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total曲中$done曲を解析済み');
    return '$_temp0';
  }

  @override
  String get analysisStartNow => '今すぐ開始';

  @override
  String get analysisStartedNowSnack => '充電を待たずに解析しています';

  @override
  String settingsAiAllAnalysed(int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '全$total曲を解析済み');
    return '$_temp0';
  }

  @override
  String settingsAiNotRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$total曲中$done曲を解析済み · 停止中',
      zero: '未開始',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStart => '曲の解析を開始';

  @override
  String settingsAnalysisStartSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '未解析の曲が$count曲あります。初期設定で「後で」を選びました。',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStartButton => '開始';

  @override
  String get settingsAnalysisStartsWhenCharging => '曲の解析は充電時に始まります';

  @override
  String get settingsAnalysisStarted => '曲の解析を開始しました';

  @override
  String get settingsAnalysisChargingOnly => '充電中のみ解析';

  @override
  String get settingsAnalysisPause => '曲の解析を一時停止';

  @override
  String get settingsAnalysisPauseButton => '一時停止';

  @override
  String get settingsAnalysisPaused => '曲の解析は一時停止中です';

  @override
  String settingsAnalysisNotAnalysedYet(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '未解析の曲が$count曲あります。');
    return '$_temp0';
  }

  @override
  String get settingsAnalysisResume => '再開';

  @override
  String onboardingDoneAnalysingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '準備完了です。$count曲をバックグラウンドで解析しています。',
    );
    return '$_temp0';
  }

  @override
  String get onboardingDoneAnalysing => '準備完了です。曲をバックグラウンドで解析しています。';

  @override
  String get onboardingDoneWhenCharging => '準備完了です。解析は充電時に始まります。';

  @override
  String get onboardingDoneNotNow => '準備完了です。曲の解析は設定からいつでも開始できます。';

  @override
  String get speedPitchTitle => '速度とピッチ';

  @override
  String get speedPitchSubtitle => 'リセットするまで、この曲以降に適用されます。';

  @override
  String speedPitchSetBySound(String what, String sound) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': 'この速度は「$sound」の設定です。ここで変えるとエフェクトが変わります。',
      'pitch': 'このピッチは「$sound」の設定です。ここで変えるとエフェクトが変わります。',
      'other': 'この速度とピッチは「$sound」の設定です。ここで変えるとエフェクトが変わります。',
    });
    return '$_temp0';
  }

  @override
  String speedPitchSetByEffects(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': 'この速度はエフェクトの設定です。ここで変えるとエフェクトが変わります。',
      'pitch': 'このピッチはエフェクトの設定です。ここで変えるとエフェクトが変わります。',
      'other': 'この速度とピッチはエフェクトの設定です。ここで変えるとエフェクトが変わります。',
    });
    return '$_temp0';
  }

  @override
  String get speedPitchSpeed => '速度';

  @override
  String get speedPitchPitch => 'ピッチ';

  @override
  String get speedPitchReset => 'リセット';

  @override
  String get speedPitchResetSpeed => '速度をリセット';

  @override
  String get speedPitchResetPitch => 'ピッチをリセット';

  @override
  String get speedPitchFollowsSpeed => 'ピッチを速度に連動';

  @override
  String get speedPitchFollowsSpeedHint => 'レコードのように、遅いと低く、速いと高くなります。';

  @override
  String get speedPitchFooter => 'ピッチは速度を変えずにキーを上下します。';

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
    return '速度とピッチを変更中：$value。速度とピッチを開く';
  }

  @override
  String get settingsGroupPlayback => '再生';

  @override
  String get settingsBatteryHelper => 'バックグラウンドで音楽が止まる？';

  @override
  String get settingsBatteryHelperSubtitle => 'バッテリーヘルパー：Samsung、Xiaomi、Pixel向けの手順';

  @override
  String get playbackRowTitle => '再生';

  @override
  String get playbackRowSubtitle => 'ギャップレス、フェード、起動画面';

  @override
  String get playbackPageTitle => '再生';

  @override
  String get playbackGroupBetweenSongs => '曲と曲の間';

  @override
  String get playbackGapless => 'ギャップレス再生';

  @override
  String get playbackGaplessSubtitle => 'ライブ盤のように曲がつながるアルバムで、曲間の無音をなくします';

  @override
  String get playbackSongFade => '曲間フェード';

  @override
  String get playbackSongFadeOff => 'オフ';

  @override
  String get playbackSongFadeShort => '短い';

  @override
  String get playbackSongFadeLong => '長い';

  @override
  String get playbackSongFadeOffSubtitle => '曲が順に再生されます。';

  @override
  String get playbackSongFadeShortSubtitle => '曲の終わりがフェードアウトし、次の曲がフェードインします（合計2秒）。';

  @override
  String get playbackSongFadeLongSubtitle => '曲の終わりがフェードアウトし、次の曲がフェードインします（合計6秒）。';

  @override
  String get playbackFadeOnPause => '一時停止と再生でフェード';

  @override
  String get playbackFadeOnPauseSubtitle => '急に止めず、音量をなめらかに変えます';

  @override
  String get playbackGroupStartStop => '開始と停止';

  @override
  String get playbackStartPage => '起動時に開く画面';

  @override
  String get playbackStartHome => 'ホーム';

  @override
  String get playbackStartLibrary => 'ライブラリ';

  @override
  String get playbackStartLast => '前回の画面';

  @override
  String playbackStartSnack(String page) {
    return '次回は$pageでアプリが開きます';
  }

  @override
  String get playbackStartLastSnack => '次回は、前回の画面でアプリが開きます';

  @override
  String get playbackResumeAfterCall => '通話後に再開';

  @override
  String get playbackResumeAfterCallSubtitle => '通話中は一時停止し、終わると再生します';

  @override
  String get playbackHeadphones => 'ヘッドホン接続で再生';

  @override
  String get playbackHeadphonesSubtitle => '有線・USBヘッドホン';

  @override
  String get playbackGroupAdvanced => '詳細設定';

  @override
  String get playbackSkipSilence => '無音をスキップ';

  @override
  String get playbackSkipSilenceSubtitle => '曲の最初と最後の長い静かな部分を飛ばします';

  @override
  String get batteryHelperTitle => 'バッテリーヘルパー';

  @override
  String get batteryHelperIntro =>
      '一部のスマホはバッテリー節約のためバックグラウンドのアプリを終了し、画面オフ時に音楽が止まります。次の手順で再生を続けられます。';

  @override
  String get batteryUseOptimisedTitle => 'バッテリー使用：最適化';

  @override
  String get batteryUseOptimisedBody => 'しばらくするとAndroidが音楽を止めることがあります。';

  @override
  String get batteryUseUnrestrictedTitle => 'バッテリー使用：制限なし';

  @override
  String get batteryUseUnrestrictedBody => 'Androidは音楽を止めません。';

  @override
  String get batteryUseRestrictedTitle => 'バッテリー使用：制限付き';

  @override
  String get batteryUseRestrictedBody => 'アプリがバックグラウンドのとき、Androidは音楽を止めます。「制限なし」を選んでください。';

  @override
  String get batteryUseUnknownTitle => 'このスマホのバッテリー使用の状態を確認できませんでした';

  @override
  String get batteryUseUnknownBody => '画面オフ時に音楽が止まる場合は、下の手順に従ってください。';

  @override
  String get batteryOpenSettings => 'バッテリー設定を開く';

  @override
  String get batteryOpenSettingsFailed => 'バッテリー設定を開けませんでした。「設定」アプリの「アプリ」を開いてください。';

  @override
  String get batteryStepsHeader => 'お使いのスマホの手順';

  @override
  String get batteryPhoneBrand => 'スマホのメーカー';

  @override
  String get batteryBrandSamsung => 'Samsung';

  @override
  String get batteryBrandXiaomi => 'Xiaomi';

  @override
  String get batteryBrandPixel => 'Pixel';

  @override
  String get batteryBrandOther => 'その他';

  @override
  String batteryStepsSamsung(String app) {
    return '「設定」›「アプリ」›$app›「バッテリー」を開きます。\n「制限なし」を選びます。\n「設定」›「バッテリー」›「バックグラウンドでの使用の制限」を開きます。\n$appが「スリープ状態のアプリ」や「ディープスリープ状態のアプリ」にないことを確認します。「スリープさせないアプリ」に追加することもできます。';
  }

  @override
  String batteryStepsXiaomi(String app) {
    return '「設定」›「アプリ」›「アプリを管理」›$appを開きます。\n「自動起動」をオンにします。\n「バッテリーセーバー」をタップして「制限なし」を選びます。\n最近使ったアプリを開き、$appを長押しして鍵のアイコンをタップします。最近使ったアプリを消去しても動き続けます。';
  }

  @override
  String batteryStepsPixel(String app) {
    return '「設定」›「アプリ」›$app›「アプリのバッテリー使用量」を開きます。\n「制限なし」を選びます。';
  }

  @override
  String batteryStepsOther(String app) {
    return '「設定」›「アプリ」›$appを開きます。\n「バッテリー」を探して、「制限なし」か「最適化しない」を選びます。';
  }

  @override
  String get batteryNotePixel => 'Pixelで音楽が止まることはまれです。止まる場合のみ行ってください。';

  @override
  String get batteryNoteOther => 'dontkillmyapp.comにほとんどのメーカーの手順があります。';

  @override
  String get batteryCheckHeader => '動作の確認';

  @override
  String get batteryCheckLockTitle => '曲を再生してスマホをロック';

  @override
  String get batteryCheckLockBody => '10分間そのままにします。音楽が再生され続けていれば完了です。';

  @override
  String get batteryCheckSaverTitle => 'バッテリーセーバーで止まることもあります';

  @override
  String get batteryCheckSaverBody => 'バッテリーセーバーがオンのとき、一部のスマホはバックグラウンドのアプリをすべて停止します。';

  @override
  String get batteryCredit => '手順はdontkillmyapp.comに基づきます。メニュー名は機種やAndroidのバージョンで異なります。';

  @override
  String get statsListening => '再生';

  @override
  String get statsListeningTime => '再生時間';

  @override
  String statsWeekAgo(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks週間前',
      one: '先週',
      zero: '今週',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours時間$minutes分';
  }

  @override
  String statsMinutes(int minutes) {
    return '$minutes分';
  }

  @override
  String statsHours(int hours) {
    return '$hours時間';
  }

  @override
  String statsChartValue(String name, String time) {
    return '$name：$time';
  }

  @override
  String statsTotalWeeks(int weeks, String biggest) {
    return '過去$weeks週間。$biggest';
  }

  @override
  String statsBiggestWeek(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '最も多く聴いたのは$weeks週間前です。',
      one: '先週が最も多く聴きました。',
      zero: '今週が最も多く聴きました。',
    );
    return '$_temp0';
  }

  @override
  String statsPerDay(String time) {
    return '過去7日間で1日あたり約$timeです。';
  }

  @override
  String get statsDaysChart => '日ごとの再生時間';

  @override
  String get statsTimeOfDay => '時間帯';

  @override
  String statsBusiestHour(String time) {
    return 'よく聴く時間、$time';
  }

  @override
  String get statsHoursChart => '1時間ごとの再生時間';

  @override
  String statsUntil(String time, String end) {
    return '$time（$endまで）';
  }

  @override
  String statsHourRange(String start, String end) {
    return '$startから$end';
  }

  @override
  String get statsMornings => '朝に一番よく聴いています。';

  @override
  String get statsAfternoons => '午後に一番よく聴いています。';

  @override
  String get statsEvenings => '夜に一番よく聴いています。';

  @override
  String get statsLateNights => '深夜に一番よく聴いています。';

  @override
  String get statsDayOfWeek => '曜日';

  @override
  String statsInWeeks(String time, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks週間',
      one: '過去7日間',
    );
    return '$_temp0で$time';
  }

  @override
  String get statsWeekdaysChart => '曜日ごとの再生時間';

  @override
  String statsWeekdayShare(String day, int percent) {
    return '再生時間の$percent%が$dayです。';
  }

  @override
  String get statsTopSong => 'トップの曲';

  @override
  String statsTopSongPlays(int count, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count回再生しました');
    return '$weeks週間で$_temp0。';
  }

  @override
  String get statsTopArtist => 'トップアーティスト';

  @override
  String statsTopArtistPlays(String plays) {
    return '$plays。';
  }

  @override
  String statsTopArtistLead(String plays, int more, String artist) {
    return '$plays、$artistより$more多いです。';
  }

  @override
  String statsTopArtistTie(String plays, String artist) {
    return '$plays、$artistと同じです。';
  }

  @override
  String get statsChooseCard => 'カードを選ぶ';

  @override
  String statsCardOf(int number, int count) {
    return 'カード $number/$count';
  }

  @override
  String get statsListeningEmptyTitle => 'よく聴いた曲、アーティスト、週ごとの時間';

  @override
  String get statsListeningEmptyText => '最初の再生から数え始めます。';

  @override
  String get statsLoadError => '再生の統計を読み込めませんでした';

  @override
  String get statsYourLibrary => 'あなたのライブラリ';

  @override
  String statsSongsOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '曲がこのスマホにあります');
    return '$_temp0';
  }

  @override
  String get statsVocalsTitle => 'ボーカルとインストゥルメンタル';

  @override
  String get statsWithVocals => '曲が歌あり';

  @override
  String get statsInstrumental => '曲がインスト';

  @override
  String statsVocalsSplit(int vocals, int instrumental) {
    return '歌あり$vocals曲、インストゥルメンタル$instrumental曲';
  }

  @override
  String get statsSoFar => '現時点';

  @override
  String get statsTopStyles => 'よく聴くスタイル';

  @override
  String get statsMoods => 'ムード';

  @override
  String get statsTopLanguages => '歌の言語トップ';

  @override
  String get statsNoneAnalysed => 'まだ解析済みの曲がありません。';

  @override
  String get statsNoneDetected => '曲からは検出されていません。';

  @override
  String searchShowingResultsFor(String words) {
    return '$wordsの検索結果を表示しています';
  }

  @override
  String get searchGroupLyrics => '歌詞';

  @override
  String get searchLyricsSearching => '歌詞を検索中…';

  @override
  String get searchLyricsNone => 'このスマホ内の歌詞に一致するものはありません';

  @override
  String searchLyricLine(String line) {
    return '「$line」';
  }

  @override
  String searchLyricSongAndTime(String title, String time) {
    return '$title · $time';
  }

  @override
  String get nowPlayingShowLyrics => '歌詞を表示';

  @override
  String get nowPlayingShowCover => 'ジャケットを表示';

  @override
  String get nowPlayingLyrics => '歌詞';

  @override
  String get lyricsKaraoke => 'カラオケ';

  @override
  String get lyricsTranslation => '翻訳';

  @override
  String get lyricsNone => 'この曲の歌詞はありません';

  @override
  String get lyricsOnlineNote => '曲に歌詞がないときはLRCLIBで検索します。インターネットを使うのはこの機能だけです。';

  @override
  String get lyricsTurnOnOnline => 'オンライン歌詞をオンにする';

  @override
  String get lyricsOnlineOnSnack => 'オンライン歌詞をオンにしました。インターネットは歌詞検索にのみ使います。';

  @override
  String get lyricsSearchesNote => 'LRCLIBをタイトル、アーティスト、アルバム、長さで検索します。';

  @override
  String get lyricsFindOnline => '歌詞をオンラインで検索';

  @override
  String get lyricsSearching => 'LRCLIBを検索中…';

  @override
  String get lyricsNotOnLrclib => 'LRCLIBにこの曲の歌詞はありません';

  @override
  String get lyricsInstrumentalOnLrclib => 'LRCLIBではこの曲はインストゥルメンタルです';

  @override
  String get lyricsSearchAgain => 'もう一度検索';

  @override
  String get lyricsNoInternet => 'インターネット接続がありません。歌詞の検索には接続が必要です';

  @override
  String get lyricsUnreachable => 'LRCLIBに接続できませんでした。後でもう一度お試しください';

  @override
  String get lyricsTryAgain => '再試行';

  @override
  String get lyricsFromLrclib => '歌詞：LRCLIB';

  @override
  String get lyricsFromLrclibUntimed => '歌詞：LRCLIB · タイミングなし';

  @override
  String get lyricsWrong => '歌詞が違う';

  @override
  String get lyricsRemoved => '歌詞を削除しました';

  @override
  String lyricsInstrumentalGap(String time) {
    return '間奏、$time';
  }

  @override
  String get settingsGroupLyrics => '歌詞';

  @override
  String get settingsLyricsOnline => '歌詞をオンラインで検索';

  @override
  String get settingsLyricsOnlineOff => 'オフ';

  @override
  String get settingsLyricsTranslation => '翻訳を表示';

  @override
  String get settingsLyricsTranslationSubtitle => '歌詞ファイルに翻訳がある場合、各行の下に2行目を表示します';

  @override
  String get settingsLyricsKaraoke => 'カラオケ（単語ごと）';

  @override
  String get settingsLyricsKaraokeSubtitle => '歌詞ファイルに単語のタイミングがある場合、歌われる単語を順に光らせます';

  @override
  String get settingsLyricsFiles => '歌詞ファイルを読み込む';

  @override
  String get settingsLyricsFilesSubtitle => '曲の隣にある.lrcファイルを読めるように、音楽フォルダを一度選んでください';

  @override
  String get settingsCreditLrclib => '歌詞：LRCLIB';

  @override
  String get settingsCreditLrclibText => '「歌詞をオンラインで検索」がオンのときのみ';

  @override
  String get effectsTitle => 'EQ & FX';

  @override
  String get effectsSettingsSubtitle => 'イコライザー、エフェクト、ヘッドホン';

  @override
  String effectsEqualizerSummary(String preset, String output) {
    return '$preset · $output';
  }

  @override
  String effectsPresetWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String get effectsBarTitle => 'エフェクト';

  @override
  String get effectsOff => 'オフ';

  @override
  String get effectsAllOff => 'オフ。原音で再生しています。';

  @override
  String effectsCountOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count個のエフェクトがオン');
    return '$_temp0';
  }

  @override
  String get effectsHint => 'タイルをタップでオン。横にドラッグで強さを調整します。';

  @override
  String get effectsYourSounds => '自分のサウンド';

  @override
  String get effectsEditSounds => '編集';

  @override
  String get effectsEditSoundsDone => '完了';

  @override
  String effectsChangedSound(String sound) {
    return '$sound（変更あり）';
  }

  @override
  String get effectsSave => '保存';

  @override
  String get effectsSaveLabel => '自分のサウンドとして保存';

  @override
  String effectsSavedLabel(String sound) {
    return '$soundとして保存済み';
  }

  @override
  String get effectsSaveSound => 'サウンドを保存';

  @override
  String get effectsCopySound => 'サウンドをコピー';

  @override
  String get effectsCopy => 'コピー';

  @override
  String effectsCopyLabel(String sound) {
    return '$soundを自分のサウンドとしてコピー';
  }

  @override
  String effectsCopyTitle(String sound) {
    return '「$sound」をコピー';
  }

  @override
  String get effectsSaveChangesTitle => '変更を保存';

  @override
  String get effectsSaveNewTitle => '自分のサウンドとして保存';

  @override
  String effectsCopyNote(String sound) {
    return '「$sound」はそのままです。コピーは自由に変更、名前変更、削除できます。';
  }

  @override
  String effectsSaveNewNote(String sound) {
    return '「$sound」はそのままです。変更内容は新しいサウンドになります。';
  }

  @override
  String get effectsAddSound => '自分のサウンドを追加';

  @override
  String get effectsMakeSoundTitle => '自分のサウンドを作る';

  @override
  String get effectsMakeSoundNote => '下で速度、ピッチ、エフェクトのいずれかを設定してください。設定内容がここに表示され、保存できます。';

  @override
  String get effectsNothingYet => 'まだありません';

  @override
  String get effectsNothingSet => '先に速度、ピッチ、エフェクトのいずれかを設定してください。';

  @override
  String effectsSaveInto(String sound) {
    return '「$sound」に上書き保存';
  }

  @override
  String effectsSaveIntoHint(String sound) {
    return '「$sound」の内容を置き換えます。';
  }

  @override
  String get effectsSaveAsNew => '新しいサウンドとして保存';

  @override
  String effectsSaveAsNewHint(String sound) {
    return '「$sound」はそのままです。';
  }

  @override
  String get effectsSoundName => '名前';

  @override
  String effectsNameCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get effectsNameEmpty => '先に名前を入力してください。';

  @override
  String effectsNameTaken(String sound) {
    return '「$sound」という名前のサウンドはすでにあります。';
  }

  @override
  String effectsNameReadyMade(String sound) {
    return '「$sound」はプリセットのサウンドです。別の名前にしてください。';
  }

  @override
  String effectsNameLongest(int most) {
    return '名前は$most文字までです。';
  }

  @override
  String get effectsMySound => 'マイサウンド';

  @override
  String effectsMyCopy(String sound) {
    return 'マイ$sound';
  }

  @override
  String effectsNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get effectsInThisSound => 'このサウンドの内容';

  @override
  String get effectsKnobOn => 'オン';

  @override
  String get effectsKnobOff => 'オフ';

  @override
  String get effectsEqualizerNotSaved => 'イコライザーは保存されません。出力先ごとの設定が保たれます。';

  @override
  String get effectsCancel => 'キャンセル';

  @override
  String get effectsSaveCopy => 'コピーを保存';

  @override
  String effectsSoundSaved(String sound) {
    return '「$sound」を保存しました';
  }

  @override
  String effectsChangesSaved(String sound) {
    return '「$sound」への変更を保存しました';
  }

  @override
  String effectsChangesCleared(String sound) {
    return '「$sound」への変更を消去しました';
  }

  @override
  String get effectsOwnCleared => 'エフェクトを消去しました';

  @override
  String get effectsRename => '名前を変更';

  @override
  String effectsRenameLabel(String sound) {
    return '「$sound」の名前を変更';
  }

  @override
  String effectsDeleteLabel(String sound) {
    return '「$sound」を削除';
  }

  @override
  String effectsSoundRenamed(String sound) {
    return '「$sound」に名前を変更しました';
  }

  @override
  String effectsSoundDeleted(String sound) {
    return '「$sound」を削除しました';
  }

  @override
  String effectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count個のエフェクト');
    return '$_temp0';
  }

  @override
  String get effectsReadyMade => 'プリセット';

  @override
  String get effectsSlowedReverb => 'スロー + リバーブ';

  @override
  String get effectsSingAlong => '一緒に歌う';

  @override
  String get effectsNightcore => 'ナイトコア';

  @override
  String get effectsVaporwave => 'ヴェイパーウェイヴ';

  @override
  String get effectsOldRadio => '古いラジオ';

  @override
  String get effectsDreamy => 'ドリーミー';

  @override
  String get effectsCathedral => '大聖堂';

  @override
  String effectsSpeedOn(String speed) {
    return '速度 $speed';
  }

  @override
  String effectsPitchOn(String pitch) {
    return 'ピッチ $pitch';
  }

  @override
  String effectsOwnSpeedPlaying(String speed) {
    return '自分の速度$speedで再生中。スライダーを動かすとサウンドに含まれます。';
  }

  @override
  String effectsOwnPitchPlaying(String pitch) {
    return '自分のピッチ$pitchで再生中。スライダーを動かすとサウンドに含まれます。';
  }

  @override
  String effectsOwnSpeedPitchPlaying(String speed, String pitch) {
    return '自分の速度$speedとピッチ$pitchで再生中。スライダーを動かすとサウンドに含まれます。';
  }

  @override
  String get effectsSetSpeedFirst => '先に速度を設定してください。';

  @override
  String get effectsReverb => 'リバーブ';

  @override
  String get effectsDelay => 'ディレイ';

  @override
  String get effectsChorus => 'コーラス';

  @override
  String get effectsFlanger => 'フランジャー';

  @override
  String get effectsLofi => 'ローファイ';

  @override
  String get effectsLowerVocals => 'ボーカルを下げる';

  @override
  String get effectsStereoWidth => 'ステレオの広がり';

  @override
  String get effectsCompressor => 'コンプレッサー';

  @override
  String get effectsEightD => '8D';

  @override
  String get effectsFilter => 'フィルター';

  @override
  String get effectsPhaser => 'フェイザー';

  @override
  String get effectsRoomLabel => '部屋の種類';

  @override
  String get effectsSmallRoom => '小部屋';

  @override
  String get effectsStage => 'ステージ';

  @override
  String get effectsHall => 'ホール';

  @override
  String effectsPercent(int amount) {
    return '$amount%';
  }

  @override
  String effectsWider(int amount) {
    return '$amount%広い';
  }

  @override
  String effectsNarrower(int amount) {
    return '$amount%狭い';
  }

  @override
  String get effectsOriginalWidth => '原音';

  @override
  String get effectsTileOnHint => 'オンにする';

  @override
  String get effectsTileOffHint => 'オフにする';

  @override
  String effectsOwnSettings(String amount) {
    return '$amount、独自の設定';
  }

  @override
  String get effectsMono => 'この曲はモノラルです。「ステレオの広がり」は効果がなく、「ボーカルを下げる」は少ししか効きません。';

  @override
  String get effectsStay => 'エフェクトはオフにするまで、すべての曲と出力先で有効です。';

  @override
  String get effectsBadge => 'FX';

  @override
  String effectsBadgeLabel(String names) {
    return 'エフェクトオン：$names。エフェクトを開く';
  }

  @override
  String effectsSettingsOf(String effect) {
    return '$effectの設定';
  }

  @override
  String effectsSettingsChanged(String effect) {
    return '$effectの設定、変更あり';
  }

  @override
  String get effectsStandardSound => '標準の音';

  @override
  String get effectsReverbSettingsNote => '小部屋、ステージ、ホールはそれぞれの設定から始まります。';

  @override
  String effectsSetBy(String sound) {
    return '$soundの設定です。';
  }

  @override
  String get effectsLofiSettingsNote => 'タイルの量でこれらすべてが一緒に変わります。';

  @override
  String get effectsDecay => 'ディケイ';

  @override
  String get effectsDecayHint => '残響が消えるまでの時間。空間が狭くも広くも聞こえます。';

  @override
  String get effectsPreDelay => 'プリディレイ';

  @override
  String get effectsPreDelayHint => '残響の開始を遅らせ、原音をはっきりさせます。';

  @override
  String get effectsHighCut => 'ハイカット';

  @override
  String get effectsSize => 'サイズ';

  @override
  String get effectsTime => 'タイム';

  @override
  String get effectsTimeHint => 'エコーの間隔（拍単位）。曲のBPMに同期します。';

  @override
  String get effectsFeedback => 'フィードバック';

  @override
  String get effectsPingPong => 'ピンポン';

  @override
  String get effectsPingPongHint => 'エコーが左右交互に鳴ります。';

  @override
  String get effectsTone => 'トーン';

  @override
  String get effectsRate => 'レート';

  @override
  String get effectsDepth => 'デプス';

  @override
  String get effectsLowPass => 'ローパス';

  @override
  String get effectsWowFlutter => 'ワウ・フラッター';

  @override
  String get effectsDrive => 'ドライブ';

  @override
  String get effectsCrackle => 'レコードのノイズ';

  @override
  String get effectsCrackleHint => 'ランダムなプチプチ音を加えます。';

  @override
  String get effectsLowPassHint => '高音域を削り、暗くこもった音にします。';

  @override
  String get effectsWowFlutterHint => 'ピッチを揺らし、音程がわずかにずれます。';

  @override
  String get effectsDriveHint => '倍音の歪みを加え、温かくざらついた音にします。';

  @override
  String get effectsHissHint => '音楽の下に一定の高音ノイズを加えます。';

  @override
  String get effectsHighCutHint => '残響の高音域を削ります。';

  @override
  String get effectsSizeHint => '部屋の大きさを決め、反射音の間隔が広がります。';

  @override
  String get effectsFeedbackHint => 'エコーを戻して、繰り返しを増やします。';

  @override
  String get effectsToneHint => 'エコーを暗めから明るめに調整します。';

  @override
  String get effectsChorusRateHint => 'ピッチの揺れの速さ。';

  @override
  String get effectsChorusDepthHint => 'ピッチの揺れの量。大きいほどコピーの音程がずれます。';

  @override
  String get effectsFlangerRateHint => 'スイープの速さ。';

  @override
  String get effectsFlangerDepthHint => 'スイープの幅。';

  @override
  String get effectsFlangerFeedbackHint => 'スイープを戻して、より金属的に響かせます。';

  @override
  String get effectsCutHint => '中央の音を下げる量（dB）。';

  @override
  String get effectsHiss => 'テープのヒス';

  @override
  String get effectsBand => '帯域';

  @override
  String get effectsBandHint => '中央から削る周波数の範囲。「狭い」は楽器が多く残り、「広い」は声がより消えます。';

  @override
  String get effectsBandNarrow => '狭い';

  @override
  String get effectsBandNormal => '標準';

  @override
  String get effectsBandWide => '広い';

  @override
  String get effectsCut => 'カット';

  @override
  String get effectsMonoBass => 'モノラル低音';

  @override
  String get effectsMonoBassHint => 'これより低い周波数をモノラルにして、低音を締めます。';

  @override
  String get effectsThreshold => 'スレッショルド';

  @override
  String get effectsThresholdHint => 'これを超えると大きな部分の音量を下げます。低くするほど曲全体が均一になります。';

  @override
  String get effectsRatio => 'レシオ';

  @override
  String get effectsRatioHint => '大きな部分をどれだけ下げるか。4:1では、スレッショルドを4 dB超えた音が1 dBになります。';

  @override
  String effectsRatioValue(String value) {
    return '$value:1';
  }

  @override
  String get effectsAttack => 'アタック';

  @override
  String get effectsAttackHint => '大きな音を下げ始める速さ。遅くするとドラムの打音が残ります。';

  @override
  String get effectsRelease => 'リリース';

  @override
  String get effectsReleaseHint => '大きな音の後に元へ戻る速さ。';

  @override
  String get effectsCompressorSettingsNote => 'タイルの量は原音との混ぜ具合です。メイクアップゲインは自動なので、音量はほぼ変わりません。';

  @override
  String get effectsEightDRateHint => '頭の周りを回る速さ。0.1 Hzでは1周10秒です。';

  @override
  String get effectsEightDSync => 'ビートに同期';

  @override
  String get effectsEightDSyncHint => 'レートを調整し、1周が曲の小節数ちょうどになります。';

  @override
  String get effectsEightDSettingsNote => 'タイルの量で、頭の周りを音がどこまで動くかが決まります。ヘッドホンがおすすめです。';

  @override
  String get effectsFilterType => 'タイプ';

  @override
  String get effectsFilterTypeHint => 'ローパスは高音、ハイパスは低音を削り、バンドパスは中音だけを残します。';

  @override
  String get effectsHighPass => 'ハイパス';

  @override
  String get effectsBandPass => 'バンドパス';

  @override
  String get effectsResonance => 'レゾナンス';

  @override
  String get effectsResonanceHint => 'カットオフ周波数を強調し、フィルターが鋭く聞こえます。';

  @override
  String get effectsFilterSettingsNote => 'タイルの量でカットオフが動きます。大きいほど多く削ります。';

  @override
  String effectsAbove(String frequency) {
    return '$frequency以上';
  }

  @override
  String effectsFrequencyRange(String low, String high) {
    return '$low–$high';
  }

  @override
  String get effectsPhaserRateHint => 'スイープの速さ。';

  @override
  String get effectsPhaserDepthHint => 'スイープの幅。';

  @override
  String get effectsPhaserFeedbackHint => 'スイープを戻して、うねりをより響かせます。';

  @override
  String get effectsStages => 'ステージ数';

  @override
  String get effectsStagesHint => 'スイープ内のノッチの数。多いほど深くうねります。';

  @override
  String get effectsBeatQuarter => '¼拍';

  @override
  String get effectsBeatHalf => '½拍';

  @override
  String get effectsBeatThreeQuarters => '¾拍';

  @override
  String get effectsBeatOne => '1拍';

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
    return '$frequency以下';
  }

  @override
  String get effectsNone => 'なし';

  @override
  String get effectsEndDark => '暗い';

  @override
  String get effectsEndBright => '明るい';

  @override
  String get effectsEndSmall => '小さい';

  @override
  String get effectsEndBig => '大きい';

  @override
  String get effectsEndOneEcho => 'エコー1回';

  @override
  String get effectsEndManyEchoes => 'エコー多数';

  @override
  String get effectsEndSlow => '遅い';

  @override
  String get effectsEndFast => '速い';

  @override
  String get effectsEndLight => '浅い';

  @override
  String get effectsEndDeep => '深い';

  @override
  String get effectsEndSoft => '柔らかい';

  @override
  String get effectsEndMetallic => '金属的';

  @override
  String get effectsEndClear => 'クリア';

  @override
  String get effectsEndDull => 'こもる';

  @override
  String get effectsEndSteady => '安定';

  @override
  String get effectsEndWobbly => '揺れる';

  @override
  String get effectsEndClean => 'クリーン';

  @override
  String get effectsEndWarm => '温かい';

  @override
  String get effectsEndALot => '多い';

  @override
  String get effectsEndGentle => '弱い';

  @override
  String get effectsEndHard => '強い';

  @override
  String get effectsEndSmooth => 'なめらか';

  @override
  String get effectsEndRinging => '響く';

  @override
  String get effectsEndSharp => '鋭い';

  @override
  String get soundTitle => 'イコライザー';

  @override
  String soundPlayingOn(String output) {
    return '再生先：$output';
  }

  @override
  String get soundOutputPhone => 'スマホのスピーカー';

  @override
  String get soundOutputWired => '有線';

  @override
  String get soundOutputUsb => 'USB';

  @override
  String get soundOutputsLabel => '編集する出力先';

  @override
  String get soundChipPlayingNow => '再生中';

  @override
  String get soundChipNotPlaying => '接続時は専用の設定を使います';

  @override
  String get soundChipOptions => 'オプションを表示';

  @override
  String get soundNoteApplies => '変更はすぐに反映されます。';

  @override
  String soundNoteNewDevice(String output) {
    return '$outputは初めての機器のため、フラットから始まります。変更はすぐに反映されます。';
  }

  @override
  String soundNoteNotConnected(String output) {
    return '$outputは接続されていません。接続時は専用の設定を使います。';
  }

  @override
  String soundNoteNotConnectedBluetooth(String output) {
    return '$output（Bluetooth）は接続されていません。接続時は専用の設定を使います。';
  }

  @override
  String get soundViewLabel => 'イコライザーの表示';

  @override
  String get soundViewSimple => 'シンプル';

  @override
  String get soundViewAdvanced => '詳細';

  @override
  String get soundEqualizer => 'イコライザー';

  @override
  String soundEqOn(String preset) {
    return 'オン · $preset';
  }

  @override
  String soundEqOnWithAutoEq(String preset) {
    return 'オン · $preset + AutoEq';
  }

  @override
  String get soundEqOff => 'オフ · 音はそのまま再生されます';

  @override
  String get soundPresetsLabel => 'プリセット';

  @override
  String get soundPresetFlat => 'フラット';

  @override
  String get soundPresetBass => '低音ブースト';

  @override
  String get soundPresetVocal => 'ボーカル';

  @override
  String get soundPresetTreble => '高音ブースト';

  @override
  String get soundPresetClassical => 'クラシック';

  @override
  String get soundPresetNight => '深夜';

  @override
  String get soundPresetCustom => 'カスタム';

  @override
  String soundPresetReplacedCustom(String preset) {
    return '$presetがカスタムのポイントを置き換えました。';
  }

  @override
  String get soundSourceResponse => '周波数特性';

  @override
  String soundSourceParametric(int count, int max) {
    return 'パラメトリック · $maxポイント中$count';
  }

  @override
  String soundAutoEqChip(String model, String source) {
    return 'AutoEq · $model（$source）';
  }

  @override
  String get soundAutoEqRemove => '解除';

  @override
  String get soundBass => '低音';

  @override
  String get soundTreble => '高音';

  @override
  String get soundPreamp => 'プリアンプ';

  @override
  String get soundPreampAuto => '自動';

  @override
  String soundDbValue(String value) {
    return '$value dB';
  }

  @override
  String get soundPreampCaption => 'プリアンプは、ブーストの余裕を作るために全体の音量を下げます。「自動」なら自動で設定します。';

  @override
  String soundPointHint(int max) {
    return 'グラフをタップしてポイントを追加（最大$max）。ドラッグで移動、ピンチで幅を調整します。';
  }

  @override
  String soundPointSummary(String frequency, String gain, String q) {
    return '$frequency · $gain · Q $q';
  }

  @override
  String soundPointLabel(int number, String summary) {
    return 'ポイント$number：$summary';
  }

  @override
  String soundRemovePoint(int number) {
    return 'ポイント$numberを削除';
  }

  @override
  String get soundWidth => '幅（Q）';

  @override
  String get soundWidthWide => '広い';

  @override
  String get soundWidthNarrow => '狭い';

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
  String get soundDistortsAbove => 'ここより上は音割れ';

  @override
  String get soundHeadroom => 'ヘッドルーム';

  @override
  String soundPointTooltip(String frequency, String gain) {
    return '$frequency · $gain';
  }

  @override
  String soundPinchWider(String q) {
    return 'Q $q · 広く';
  }

  @override
  String soundPinchNarrower(String q) {
    return 'Q $q · 狭く';
  }

  @override
  String get soundReleaseToRemove => '離すと削除';

  @override
  String soundMaxPoints(int max) {
    return 'ポイントは最大$max個です。追加するには1つ削除してください。';
  }

  @override
  String get soundPointRemoved => 'ポイントを削除しました';

  @override
  String get soundClipTitle => '一部の曲が音割れする可能性があります。';

  @override
  String soundClipBody(String amount) {
    return 'リミッターがピークを抑えます。またはプリアンプを$amount dB下げてください。';
  }

  @override
  String get soundLowerPreamp => 'プリアンプを下げる';

  @override
  String soundPreampLowered(String value) {
    return 'プリアンプを$value dBに下げました';
  }

  @override
  String get soundFindHeadphones => 'ヘッドホンを探す';

  @override
  String get soundFindHeadphonesSubtitle => 'AutoEqがお使いの機種の音を補正します。オフラインで使えます。';

  @override
  String get soundAutoEqSpeakerNote => 'ヘッドホン専用です。スマホのスピーカーには使えません。';

  @override
  String get soundHeadphoneCorrection => 'ヘッドホン補正';

  @override
  String get soundCorrectionRemoved => 'ヘッドホン補正を解除しました';

  @override
  String soundAutoEqOn(String output, String model) {
    return '$outputのAutoEqをオンにしました：$model';
  }

  @override
  String get soundLevelling => '音量の均一化';

  @override
  String get soundLevellingSubtitle => '小さい曲と大きい曲を同じくらいの音量で再生します';

  @override
  String get soundTarget => '目標';

  @override
  String get soundTargetLabel => '目標の音量';

  @override
  String get soundTargetQuiet => '小さめ';

  @override
  String get soundTargetNormal => '標準';

  @override
  String get soundTargetLoud => '大きめ';

  @override
  String get soundTargetCaption => 'LUFSは、音が平均してどれくらい大きく聞こえるかの単位です。';

  @override
  String get soundSoftening => '大きな音を抑える';

  @override
  String get soundSofteningSubtitle => '曲の中の大きな部分も均一にします';

  @override
  String get soundFooter => '変更は出力先ごとに保存されます。';

  @override
  String get soundResetOutput => 'この出力先をリセット';

  @override
  String soundResetDone(String output) {
    return '$outputを初期の音に戻しました';
  }

  @override
  String get soundForgetHint => 'Bluetooth機器を長押しすると登録を解除できます。';

  @override
  String get soundForgetDevice => 'この機器の登録を解除';

  @override
  String soundForgot(String output) {
    return '$outputとその音の設定を削除しました';
  }

  @override
  String soundForgetRefused(String output) {
    return '$outputは再生中のため、登録を解除できません。';
  }

  @override
  String soundNewDevice(String output) {
    return '$outputが接続されました。専用の設定で、フラットから始まります。';
  }

  @override
  String get soundCopySettings => '設定をコピー';

  @override
  String soundCopyTitle(String output) {
    return '$outputに設定をコピー';
  }

  @override
  String get soundCopySubtitle => 'イコライザー、ヘッドホン補正、音量の均一化。後から変更できます。';

  @override
  String get soundCopyEqOff => 'イコライザーオフ';

  @override
  String soundCopyWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String soundCopyWithLevelling(String sound, String target) {
    return '$sound · 均一化 $target';
  }

  @override
  String soundCopied(String from, String to) {
    return '$fromの設定を$toにコピーしました';
  }

  @override
  String get soundSettingsLevelling => '音量の均一化';

  @override
  String get soundSettingsLevellingSubtitle => '小さい曲と大きい曲を同じくらいの音量で再生します';

  @override
  String get soundSettingsGroup => 'サウンド';

  @override
  String autoEqSubtitle(String output) {
    return '$output向けにヘッドホンの音を補正します。測定データはAutoEqプロジェクトのものです。';
  }

  @override
  String get autoEqSearchHint => 'ヘッドホンの型番（例：HD 600）';

  @override
  String get autoEqSearchLabel => 'ヘッドホンの機種を検索';

  @override
  String get autoEqPopular => '人気の機種';

  @override
  String get autoEqResults => '検索結果';

  @override
  String autoEqRowSubtitle(String fit, String source, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'フィルター$count個');
    return '$fit · 測定：$source · $_temp0';
  }

  @override
  String get autoEqFitOverEar => 'オーバーイヤー';

  @override
  String get autoEqFitInEar => 'カナル型';

  @override
  String get autoEqFitEarbud => 'インナーイヤー型';

  @override
  String get autoEqApplied => 'オン';

  @override
  String autoEqNoMatch(String query) {
    return '「$query」に一致するヘッドホンはありません';
  }

  @override
  String get autoEqNoMatchHint => 'つづりを確認するか、ブランド名で検索してください。';

  @override
  String autoEqShowingFirst(int count) {
    return '最初の$count件を表示しています。入力して絞り込んでください。';
  }

  @override
  String get autoEqLoading => 'ヘッドホンの機種を読み込み中';

  @override
  String get autoEqLoadFailed => 'ヘッドホンの一覧を読み込めませんでした';

  @override
  String get autoEqCredit => 'AutoEq：Jaakko Pasanen（MITライセンス）。測定：oratory1990、crinacleほか。';

  @override
  String get playlistImportMenu => 'プレイリストを読み込む';

  @override
  String playlistImportedTitle(String name) {
    return '「$name」を読み込みました';
  }

  @override
  String playlistImportSummaryMissing(int found, int total, int missing) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total曲中$found曲');
    String _temp1 = intl.Intl.pluralLogic(missing, locale: localeName, other: '$missing曲');
    return '$_temp0が見つかりました。$_temp1はこのスマホにありません。';
  }

  @override
  String playlistImportSummaryAllFound(int found, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total曲中$found曲');
    String _temp1 = intl.Intl.pluralLogic(total, locale: localeName, other: 'すべて');
    return '$_temp0が見つかりました。$_temp1このスマホにあります。';
  }

  @override
  String playlistImportNameClash(String baseName, String name) {
    return '「$baseName」という名前のプレイリストがすでにあるため、「$name」になりました。';
  }

  @override
  String get playlistImportRename => '名前を変更';

  @override
  String get playlistImportMissingHeader => 'このスマホにない曲';

  @override
  String playlistImportMissingNoteMade(int missing) {
    String _temp0 = intl.Intl.pluralLogic(missing, locale: localeName, other: 'これらはプレイリストに含まれません。');
    return '${_temp0}Musicフォルダにコピーして、ファイルをもう一度読み込んでください。';
  }

  @override
  String playlistImportMissingNoteNothing(int missing) {
    String _temp0 = intl.Intl.pluralLogic(missing, locale: localeName, other: '曲');
    return '$_temp0をMusicフォルダにコピーして、ファイルをもう一度読み込んでください。';
  }

  @override
  String get playlistImportNothingTitle => '何も読み込まれませんでした';

  @override
  String playlistImportNothingSummary(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '「$name」の$total曲はどれもこのスマホにありません。',
      one: '「$name」の唯一の曲はこのスマホにありません。',
    );
    return '$_temp0';
  }

  @override
  String playlistImportUnreadableTitle(String fileName) {
    return '「$fileName」を読み取れませんでした';
  }

  @override
  String get playlistImportUnreadableSummary => 'ファイルが破損しているか空の可能性があります。プレイリストは作成されませんでした。';

  @override
  String get playlistImportDone => '完了';

  @override
  String get playlistImportOpen => 'プレイリストを開く';

  @override
  String get playlistImportOk => 'OK';

  @override
  String playlistImportNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get playlistImportFallbackName => 'プレイリスト';

  @override
  String get playlistImportFailed => 'プレイリストを読み込めませんでした。';

  @override
  String get playlistImportTryAgain => '再試行';

  @override
  String get backupSettingsGroup => 'バックアップ';

  @override
  String get backupSettingsRowTitle => 'プレイリストと設定をバックアップ';

  @override
  String get backupSettingsRowSubtitle => '自分で確認できるフォルダに保存';

  @override
  String get backupSettingsRowFailed => '前回のバックアップに失敗しました。タップして直してください。';

  @override
  String get backupRestoreRowTitle => 'バックアップから復元';

  @override
  String get backupPageTitle => 'バックアップ';

  @override
  String get backupStatusSafeTitle => 'プレイリストと設定はバックアップ済みです';

  @override
  String get backupStatusOffTitle => '自動バックアップはオフです';

  @override
  String backupStatusLastBody(String when, String folder) {
    return '前回のバックアップ：$when。ファイルは$folderにあり、どのファイルマネージャーでも確認できます。';
  }

  @override
  String get backupStatusNoneTitle => 'バックアップはまだありません';

  @override
  String get backupStatusNoneAutoBody => 'プレイリスト、お気に入り、評価のいずれかができると、アプリが最初のバックアップを自動で作ります。';

  @override
  String get backupStatusNoneNoFolderBody => 'まずこのスマホのフォルダを選んでください。バックアップはそこに保存されます。';

  @override
  String get backupStatusNoneOffBody => '自動バックアップはオフです。今すぐ作成して、プレイリストと設定を守りましょう。';

  @override
  String get backupStatusFailedTitle => '前回のバックアップに失敗しました';

  @override
  String backupStatusFailedBody(String folder) {
    return 'バックアップできませんでした。$folderに保存できません。フォルダが削除されたか、SDカードが抜かれた可能性があります。このスマホのプレイリストと設定は無事です。';
  }

  @override
  String get backupChooseFolder => 'フォルダを選ぶ';

  @override
  String get backupTryAgain => '再試行';

  @override
  String get backupNow => '今すぐバックアップ';

  @override
  String get backupNowBusy => 'バックアップ中…';

  @override
  String get backupAutoHeader => '自動バックアップ';

  @override
  String get backupAutoSwitch => '自動でバックアップ';

  @override
  String backupAutoDailySubtitle(int count) {
    return '1日1回、アプリを閉じていても実行します。直近$count件を保持します。';
  }

  @override
  String backupAutoWeeklySubtitle(int count) {
    return '週1回、アプリを閉じていても実行します。直近$count件を保持します。';
  }

  @override
  String get backupAutoOffSubtitle => 'オフ。作成するには「今すぐバックアップ」を使ってください。';

  @override
  String get backupAutoNoFolderSubtitle => 'フォルダを選ぶと始まります';

  @override
  String get backupAutoOffNoFolderSubtitle => 'オフ';

  @override
  String get backupHowOften => '頻度';

  @override
  String get backupEveryDay => '毎日';

  @override
  String get backupEveryWeek => '毎週';

  @override
  String get backupFolderSubtitle => 'バックアップフォルダ';

  @override
  String get backupFolderCantSave => 'ここには保存できません';

  @override
  String get backupFolderNone => 'フォルダが未選択です';

  @override
  String get backupFolderChange => '変更';

  @override
  String get backupFolderChoose => '選ぶ';

  @override
  String get backupHoldsHeader => 'バックアップに含まれるもの';

  @override
  String get backupHoldsPlaylists => 'プレイリスト';

  @override
  String get backupHoldsFavourites => 'お気に入り';

  @override
  String get backupHoldsRatings => '評価';

  @override
  String get backupHoldsTagFixes => 'タグの修正';

  @override
  String get backupHoldsAnalysis => '曲の解析';

  @override
  String backupAnalysisSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0';
  }

  @override
  String get backupAnalysisNone => 'まだありません';

  @override
  String get backupAnalysisAddedNote => 'このスマホで未解析の曲に追加します';

  @override
  String get backupAnalysisSomeNote => 'ほかの曲は解析済みか、変更されたか、このスマホにありません';

  @override
  String get backupAnalysisZeroNote => '曲は解析済みか、変更されたか、このスマホにありません';

  @override
  String get backupHoldsChords => 'コード';

  @override
  String backupChordsSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0';
  }

  @override
  String get backupChordsNone => 'まだありません';

  @override
  String get backupChordsAddedNote => 'このスマホでコードがない曲に追加します';

  @override
  String get backupChordsSomeNote => 'ほかの曲はすでにコードがあるか、このスマホにありません';

  @override
  String get backupChordsZeroNote => 'これらの曲はすでにコードがあるか、このスマホにありません';

  @override
  String get backupHoldsSettings => '設定';

  @override
  String get backupHoldsAll => 'すべて';

  @override
  String get backupHoldsSounds => '自分のサウンド';

  @override
  String get backupHoldsSoundsNote => 'EQ & FXで作った自分のサウンド';

  @override
  String backupSoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count個のサウンド',
      zero: 'なし',
    );
    return '$_temp0';
  }

  @override
  String get backupHoldsProgressions => '自分のコード進行';

  @override
  String backupProgressionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count個のコード進行',
      zero: 'なし',
    );
    return '$_temp0';
  }

  @override
  String get backupMusicNotCopied => '音楽ファイルはコピーされません。元の場所のままです。';

  @override
  String backupBeforeRestoreTitle(String when) {
    return '$when · 復元前';
  }

  @override
  String get backupRecentHeader => '最近のバックアップ';

  @override
  String backupRecentNone(String fileName) {
    return 'バックアップは$fileNameのような名前でここに表示されます。';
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
    return '今日 $time';
  }

  @override
  String backupWhenYesterday(String time) {
    return '昨日 $time';
  }

  @override
  String backupWhenDay(String date, String time) {
    return '$date $time';
  }

  @override
  String backupWhenTodayInSentence(String time) {
    return '今日 $time';
  }

  @override
  String backupWhenYesterdayInSentence(String time) {
    return '昨日 $time';
  }

  @override
  String get backupOpenRestoreSubtitle => 'バックアップを選び、内容を先に確認します';

  @override
  String backupSavedSnack(String folder, String fileName) {
    return '$folder/$fileNameにバックアップしました';
  }

  @override
  String get backupNothingToSaveSnack => 'バックアップするものがまだありません。先にプレイリストを作るか、お気に入りや評価を追加してください。';

  @override
  String get backupUnchangedSnack => '前回のバックアップから変更がないため、新しいファイルは不要でした。';

  @override
  String backupFailedSnack(String folder) {
    return 'バックアップできませんでした。$folderに保存できません。';
  }

  @override
  String backupFolderShownSnack(String folder) {
    return '$folderのバックアップを表示しています';
  }

  @override
  String backupFolderChangedSnack(String folder) {
    return '新しいバックアップは$folderに保存します。古いものはそのままです。';
  }

  @override
  String backupFolderPickedSnack(String folder) {
    return 'バックアップは$folderに保存します';
  }

  @override
  String get backupRestoreIntro => 'バックアップを選んでください。変更される前に内容を確認できます。';

  @override
  String backupRestoreInFolder(String folder) {
    return '$folder内';
  }

  @override
  String get backupChooseFile => 'バックアップファイルを選ぶ…';

  @override
  String get backupChooseFileSubtitle => '別のフォルダや、前のスマホのバックアップから';

  @override
  String backupRestoreNoneTitle(String folder) {
    return '$folderにバックアップはありません';
  }

  @override
  String get backupRestoreNoneBody => '前のスマホのバックアップは、Downloadなど別のフォルダにあるかもしれません。';

  @override
  String get backupRestoreNoFolderTitle => 'バックアップフォルダが未選択です';

  @override
  String get backupRestoreNoFolderBody => 'バックアップがあるフォルダか、バックアップファイルを選んでください。';

  @override
  String backupRestoreListFailed(String folder) {
    return '$folderを開けません';
  }

  @override
  String get backupChangeFolder => 'フォルダを変更';

  @override
  String get backupRestoreListFailedBody => '代わりにバックアップファイルを選んでください。';

  @override
  String get backupRestoreConfirmTitle => 'このバックアップを復元しますか？';

  @override
  String backupRestoreFileLine(String when, String fileName) {
    return '$when · $fileName';
  }

  @override
  String get backupRestoreWarningStrong => '現在のプレイリスト、お気に入り、評価、タグの修正、設定が置き換わります。';

  @override
  String get backupRestoreWarningStrongWithSounds =>
      '現在のプレイリスト、お気に入り、評価、タグの修正、設定、EQ & FXの自分のサウンドが置き換わります。';

  @override
  String get backupRestoreWarningStrongWithProgressions =>
      '現在のプレイリスト、お気に入り、評価、タグの修正、設定、EQ & FXの自分のサウンド、自分のコード進行が置き換わります。';

  @override
  String get backupRestoreWarningRest => '音楽ファイルは変更しません。先に現在の状態をバックアップするので、元に戻せます。';

  @override
  String get backupCancel => 'キャンセル';

  @override
  String get backupRestoreAction => '復元';

  @override
  String get backupRestoring => '復元中…';

  @override
  String get backupWrongNotBackupTitle => 'このアプリのバックアップではありません';

  @override
  String backupWrongNotBackupBody(String fileName) {
    return '「$fileName」には、このアプリが読めるプレイリストや設定がありません。';
  }

  @override
  String get backupWrongDamagedTitle => 'このバックアップは破損しています';

  @override
  String backupWrongDamagedBody(String fileName) {
    return '「$fileName」を開けません。コピー中に途切れた可能性があります。';
  }

  @override
  String get backupWrongNewerTitle => 'このバックアップはより新しいバージョンのアプリのものです';

  @override
  String backupWrongNewerBody(String fileName) {
    return 'アプリを更新してから、「$fileName」をもう一度お試しください。';
  }

  @override
  String get backupNothingChangedTitle => '何も変更されていません';

  @override
  String get backupNothingChangedBody =>
      'プレイリスト、お気に入り、評価、メモ、タグの修正、設定、EQ & FXの自分のサウンド、自分のコード進行はそのままです。';

  @override
  String get backupChooseAnother => '別のファイルを選ぶ';

  @override
  String get backupOk => 'OK';

  @override
  String backupOpenFailedSnack(String fileName) {
    return '$fileNameを開けませんでした。もう一度お試しください。';
  }

  @override
  String get backupRestoreFailedSnack => '復元できませんでした。何も変更されていません。';

  @override
  String get backupDoneTitle => 'バックアップを復元しました';

  @override
  String backupDoneFrom(String when, String fileName) {
    return '$whenの$fileNameより';
  }

  @override
  String get backupDoneWhatCameBack => '戻ったもの';

  @override
  String get backupDoneMusicNotTouched => '音楽ファイルは変更していません。';

  @override
  String get backupDoneFoldersNotInBackup => '選んだ音楽フォルダはバックアップに含まれません。「設定 › 音楽フォルダ」で確認できます。';

  @override
  String get backupUndoRestore => '復元を取り消す';

  @override
  String get backupDone => '完了';

  @override
  String get backupUndoFailedSnack => '復元を取り消せませんでした';

  @override
  String get backupUndoneSnack => '復元前の状態に戻しました';

  @override
  String get backupUndoneAnalysisStaysSnack => '元の状態に戻しました。曲の解析結果は残ります。';

  @override
  String get backupUndoneAnalysisAndChordsStaySnack => '元の状態に戻しました。曲の解析結果とコードは残ります。';

  @override
  String get backupUndoneChordsStaySnack => '元の状態に戻しました。コードは残ります。';

  @override
  String get backupMissingHeader => 'このスマホにない曲';

  @override
  String backupMissingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'バックアップの$count曲はこのスマホにありません。それに関する次の内容は除外されました：',
    );
    return '$_temp0';
  }

  @override
  String get backupMissingPlaylistSongs => 'プレイリスト内の曲';

  @override
  String get backupMissingPlays => '再生履歴';

  @override
  String backupMissingSong(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String backupMissingShowAll(int count) {
    return '全$count件を表示';
  }

  @override
  String get tagEditorMenuItem => 'タグを編集';

  @override
  String get tagEditorEditAlbum => 'タグを編集';

  @override
  String tagEditorEditAlbumLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '全$count曲のタグを編集',
      one: 'この曲のタグを編集',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorTitleOne => 'タグを編集';

  @override
  String tagEditorTitleMany(int count) {
    return '$count曲を編集';
  }

  @override
  String get tagEditorSave => '保存';

  @override
  String tagEditorSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0';
  }

  @override
  String get tagEditorPickedSongs => '選んだ曲';

  @override
  String tagEditorShowAllSongs(int count) {
    return '全$count曲を表示';
  }

  @override
  String get tagEditorShowFewer => '表示を減らす';

  @override
  String get tagEditorBackupNoteTitle => 'バックアップを保存します';

  @override
  String tagEditorBackupNoteBody(String folder) {
    return 'ファイルを変更する前に、古いタグを$folderにコピーします。保存直後は元に戻すこともできます。';
  }

  @override
  String get tagEditorBackupNoteNoFolder =>
      'ファイルを変更する前に、古いタグをバックアップフォルダにコピーします。フォルダは保存時に選びます。保存直後は元に戻すこともできます。';

  @override
  String get tagEditorTagsHeader => 'タグ';

  @override
  String get tagEditorFieldTitle => 'タイトル';

  @override
  String get tagEditorFieldArtist => 'アーティスト';

  @override
  String get tagEditorFieldAlbum => 'アルバム';

  @override
  String get tagEditorFieldAlbumArtist => 'アルバムアーティスト';

  @override
  String get tagEditorFieldGenre => 'ジャンル';

  @override
  String get tagEditorFieldYear => '年';

  @override
  String get tagEditorFieldTrackNumber => 'トラック番号';

  @override
  String get tagEditorChanged => '変更あり';

  @override
  String tagEditorRevert(String field) {
    return '$fieldの変更を取り消す';
  }

  @override
  String tagEditorWas(String value) {
    return '変更前：「$value」';
  }

  @override
  String tagEditorForAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '全$count曲に適用',
      two: '2曲両方に適用',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixed(String values, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '曲ごとに異なります：$values。入力すると全$count曲に同じ値を設定します。',
      two: '曲ごとに異なります：$values。入力すると2曲に同じ値を設定します。',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixedMore(String shown, int count) {
    return '$shown ほか$count件';
  }

  @override
  String tagEditorQuoted(String value) {
    return '「$value」';
  }

  @override
  String get tagEditorEmptyValue => '（空）';

  @override
  String tagEditorMixedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '各曲は固有のタイトルを保ちます。全$count曲を同じにする場合のみ入力してください。',
      two: '各曲は固有のタイトルを保ちます。両方を同じにする場合のみ入力してください。',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepDifferent => '別々の値を保つ';

  @override
  String get tagEditorNoYear => '年なし';

  @override
  String get tagEditorNoTrackNumber => 'トラック番号なし';

  @override
  String get tagEditorTrackKeepsOwn => '各曲の番号を保ちます';

  @override
  String tagEditorTrackNow(String values) {
    return '現在：$values。';
  }

  @override
  String tagEditorTrackNowSomeWithout(String values, int count) {
    return '現在：$values（$count曲は番号なし）。';
  }

  @override
  String get tagEditorTrackAlone => 'トラック番号を変えるには、その曲だけを編集してください。';

  @override
  String get tagEditorEmpty => '空';

  @override
  String get tagEditorYearError => '2016のように4桁で年を入力してください';

  @override
  String get tagEditorTrackNumberError => '3や3/12のようにトラック番号を入力してください';

  @override
  String tagEditorRemoveJunk(String part) {
    return 'タイトルから「$part」を削除しますか？';
  }

  @override
  String get tagEditorRemove => '削除';

  @override
  String tagEditorSplitArtistsAsk(int count) {
    return '$count組のアーティストのようです。分割して、それぞれのアーティストページを作りますか？';
  }

  @override
  String tagEditorSplitGenresAsk(int count) {
    return '$count個のジャンルのようです。分割しますか？';
  }

  @override
  String get tagEditorSplitArtistsNote =>
      'あくまで提案です。AC/DCやEarth, Wind & Fireのように、名前にカンマ、&、/を含むこともあります。';

  @override
  String get tagEditorSplitGenresNote => 'あくまで提案です。R&BやDrum & Bassのように、ジャンル名に/や&を含むこともあります。';

  @override
  String tagEditorSplitIntoArtists(int count) {
    return '$count組に分割';
  }

  @override
  String get tagEditorSplit => '分割';

  @override
  String tagEditorSplitEachArtistsAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲で、「$example」のように1つの名前に複数のアーティストが入っています。',
    );
    return '$_temp0';
  }

  @override
  String tagEditorSplitEachGenresAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲で、「$example」のように1つの名前に複数のジャンルが入っています。',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorSplitEach => 'それぞれ分割';

  @override
  String tagEditorWillSplitArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲のアーティストが分割されます。',
    );
    return '$_temp0';
  }

  @override
  String tagEditorWillSplitGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲のジャンルが分割されます。');
    return '$_temp0';
  }

  @override
  String get tagEditorDontSplit => '分割しない';

  @override
  String tagEditorArtistsLabel(int count) {
    return 'アーティスト · $count';
  }

  @override
  String tagEditorGenresLabel(int count) {
    return 'ジャンル · $count';
  }

  @override
  String tagEditorSavedAsArtists(int count) {
    return 'ファイルには$count組の別々のアーティストとして保存します。';
  }

  @override
  String tagEditorSavedAsGenres(int count) {
    return 'ファイルには$count個の別々のジャンルとして保存します。';
  }

  @override
  String get tagEditorJoin => '1つの名前にまとめる';

  @override
  String get tagEditorAiNote => 'AIタグ（スタイル、ムード、楽器、言語）はここでは編集できません。再生中の画面の「曲の情報」でタグの「違う？」を使ってください。';

  @override
  String get tagEditorDiscardTitle => '変更を破棄しますか？';

  @override
  String tagEditorDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲の変更は保存されません。ファイルはそのままです。',
      one: 'この曲の変更は保存されません。ファイルはそのままです。',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepEditing => '編集を続ける';

  @override
  String get tagEditorDiscard => '破棄';

  @override
  String tagEditorConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count個のファイルに変更を保存しますか？',
      one: 'このファイルに変更を保存しますか？',
    );
    return '$_temp0';
  }

  @override
  String tagEditorAlreadyMatch(String what, int count) {
    return '$what · $count曲はすでに同じ';
  }

  @override
  String tagEditorPickedSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '選んだ$count曲');
    return '$_temp0';
  }

  @override
  String tagEditorLineLabel(String field, String songs) {
    return '$field · $songs';
  }

  @override
  String tagEditorSplitInto(int count, String names) {
    return '$countつに分割：$names';
  }

  @override
  String tagEditorJoinedBack(String name) {
    return '1つの名前に統合：$name';
  }

  @override
  String get tagEditorSplitSeparateArtists => '別々のアーティストに分割';

  @override
  String get tagEditorSplitSeparateGenres => '別々のジャンルに分割';

  @override
  String get tagEditorRemoved => '削除';

  @override
  String get tagEditorBackedUpFirst => '先に古いタグをバックアップします';

  @override
  String tagEditorBackedUpTo(String path) {
    return '保存先：$path。AIタグの修正は変わりません。';
  }

  @override
  String get tagEditorCancel => 'キャンセル';

  @override
  String tagEditorSaveFiles(int count) {
    return '$countファイルを保存';
  }

  @override
  String get tagEditorSaving => '保存中…';

  @override
  String tagEditorSavingProgress(int done, int total) {
    return '$totalファイル中$done件を保存中…';
  }

  @override
  String get tagEditorSavedOne => '保存しました。古いタグはバックアップ済みです。';

  @override
  String tagEditorSavedMany(int count) {
    return '$countファイルを保存しました。古いタグはバックアップ済みです。';
  }

  @override
  String get tagEditorUndoneOne => '元に戻しました。ファイルは古いタグに戻りました。';

  @override
  String tagEditorUndoneMany(int count) {
    return '元に戻しました。$countファイルが古いタグに戻りました。';
  }

  @override
  String tagEditorUndonePartly(int left, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$totalファイル中$done件を元に戻しました。残りは新しいタグのままです。',
      one: '$totalファイル中$done件を元に戻しました。残り1件は新しいタグのままです。',
    );
    return '$_temp0';
  }

  @override
  String tagEditorUndoFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '元に戻せませんでした。ファイルは新しいタグのままです。',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultTitle(int saved, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total曲中$saved曲');
    return '$_temp0を保存しました';
  }

  @override
  String tagEditorResultSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲は変更できず、そのままです。',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorNothingChangedTitle => 'どの曲も変更されませんでした';

  @override
  String tagEditorNothingChangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲はどれも変更できませんでした。そのままです。',
      one: 'この曲は変更できませんでした。そのままです。',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCouldntChangeHeader => '変更できなかった曲';

  @override
  String tagEditorResultBackupTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '保存した$count曲の古いタグはバックアップ済みです',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultBackupBody(String path) {
    return '保存先：$path。「元に戻す」で復元できます。';
  }

  @override
  String get tagEditorOk => 'OK';

  @override
  String get tagEditorNoFolderTitle => '先にバックアップフォルダを選んでください';

  @override
  String get tagEditorNoFolderBody => 'ファイルを変更する前に古いタグをそこにコピーするので、元に戻せます。';

  @override
  String get tagEditorFolderFailedTitle => '古いタグをバックアップできませんでした';

  @override
  String get tagEditorFolderFailedBody => '何も変更されていません。バックアップフォルダを使えません。別のフォルダを選んで、もう一度保存してください。';

  @override
  String get tagEditorChooseFolder => 'フォルダを選ぶ';

  @override
  String tagEditorProblemFileType(String type) {
    return '$typeファイルです。この形式にはタグを書き込めません。';
  }

  @override
  String get tagEditorProblemStorage => 'SDカードにあるため、このアプリには変更が許可されていません。';

  @override
  String get tagEditorProblemAndroidTooOld => 'このスマホはAndroid 10以前です。ファイルの変更はAndroid 11以降で可能です。';

  @override
  String get tagEditorProblemSpace => 'このファイルを安全に変更するための空き容量がスマホにありません。';

  @override
  String get tagEditorProblemAccess => 'このファイルの変更が許可されませんでした。';

  @override
  String get tagEditorProblemNotFound => 'ファイルがありません。移動または削除された可能性があります。';

  @override
  String get tagEditorProblemRead => 'ファイルのタグを読み取れませんでした。';

  @override
  String get tagEditorProblemWrite => '新しいタグの書き込みに失敗しました。';

  @override
  String get tagEditorProblemVerify => '新しいタグが正しく読み戻せませんでした。';

  @override
  String tagEditorProblemRestore(String path) {
    return '書き込みに失敗し、元のファイルを戻せませんでした。元の曲は$pathにあります。';
  }

  @override
  String get tagEditorProblemRestoreKept =>
      '書き込みに失敗し、元のファイルを戻せませんでした。アプリが元の曲を保持しており、次回起動時に戻すか確認します。';

  @override
  String get tagEditorProblemBrokenEarlier => 'この曲の保存中にアプリが終了し、曲はまだ元に戻されていません。';

  @override
  String get tagEditorFieldLyrics => '歌詞';

  @override
  String get tagEditorLyricsHeader => '歌詞';

  @override
  String get tagEditorNoLyrics => '歌詞はありません。ここに入力か貼り付けをしてください。';

  @override
  String get tagEditorKeepEachLyrics => '各曲の歌詞を保つ';

  @override
  String get tagEditorLyricsHelp => 'テキストとして音楽ファイル内に保存します。';

  @override
  String get tagEditorLyricsFileWins => '音楽ファイル内に保存します。Suzuはこのテキストではなく、この曲の.lrcファイルを表示します。';

  @override
  String get tagEditorTimedLyricsWin => '音楽ファイル内に保存します。Suzuはこのテキストではなく、この曲のタイミング付き歌詞を表示します。';

  @override
  String tagEditorLyricsMixed(int count, int total) {
    return '$total曲中$count曲に歌詞があります。入力すると全$total曲を置き換えます。';
  }

  @override
  String tagEditorNewLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '新しい歌詞、$count行');
    return '$_temp0';
  }

  @override
  String get tagEditorCoverHeader => 'ジャケット';

  @override
  String get tagEditorFieldCover => 'ジャケット';

  @override
  String get tagEditorCoverInFile => 'ファイル内のジャケット';

  @override
  String get tagEditorCoverInFileBody => '曲に保存されている画像';

  @override
  String get tagEditorNoCoverInFile => 'ファイルにジャケットなし';

  @override
  String get tagEditorNoCoverInFileBody => 'アプリの標準ジャケットを表示します';

  @override
  String get tagEditorKeepEachCover => '各曲のジャケットを保つ';

  @override
  String tagEditorCoverCount(int count, int total) {
    return '$total曲中$count曲にあります';
  }

  @override
  String get tagEditorChooseImage => '画像を選ぶ…';

  @override
  String get tagEditorChooseImageBody => '写真から';

  @override
  String get tagEditorImagePicked => '写真から選びました';

  @override
  String get tagEditorRemoveCover => 'ジャケットを削除';

  @override
  String get tagEditorRemoveCoverBody => '代わりに標準ジャケットを表示します';

  @override
  String get tagEditorNewCover => '新しい画像';

  @override
  String get tagEditorCoverRemoved => '削除。標準ジャケットを表示します。';

  @override
  String get trimSongMenu => '曲をトリミング';

  @override
  String get trimSongTitle => '曲をトリミング';

  @override
  String get trimSongSave => '保存';

  @override
  String trimSongFacts(String artist, String length, String type) {
    return '$artist · $length · $type';
  }

  @override
  String get trimSongHint => '2つのつまみをドラッグして残す部分を選びます。ピンチで拡大できます。';

  @override
  String get trimSongReading => '曲を読み込み中…';

  @override
  String get trimSongWaveformFailed => 'この曲の音を読み取れませんでした。';

  @override
  String get trimSongWaveformFailedBody => 'ファイルが破損している可能性があります。曲はこれまでどおり再生できます。';

  @override
  String get trimSongTryAgain => '再試行';

  @override
  String trimSongUnsupported(String type) {
    return '$typeファイルのトリミングにはまだ対応していません。';
  }

  @override
  String trimSongUnsupportedFile(String type) {
    return 'この$typeファイルはトリミングできません。';
  }

  @override
  String get trimSongUnsupportedBody => 'ほとんどのMP3、WAV、M4A、FLAC、OGG、Opusの曲はトリミングできます。';

  @override
  String get trimSongAndroidTooOld => '曲のトリミングにはAndroid 11以降が必要です。';

  @override
  String trimSongAndroidTooOldBody(String version) {
    return 'このスマホはAndroid $versionです。曲はこれまでどおり再生できます。';
  }

  @override
  String get trimSongStartHandle => '残す部分の開始位置';

  @override
  String get trimSongEndHandle => '残す部分の終了位置';

  @override
  String trimSongStartValue(String time) {
    return '開始 $time';
  }

  @override
  String trimSongEndValue(String time) {
    return '終了 $time';
  }

  @override
  String get trimSongPlayFromView => '表示中の部分の中央から再生';

  @override
  String trimSongKeptEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$secondsString秒');
    return '残す部分を$_temp0前へ移動';
  }

  @override
  String trimSongKeptLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$secondsString秒');
    return '残す部分を$_temp0後ろへ移動';
  }

  @override
  String get trimSongZoomOut => '縮小';

  @override
  String get trimSongZoomIn => '拡大';

  @override
  String get trimSongInView => '表示中の曲の部分';

  @override
  String trimSongRange(String start, String end) {
    return '$start～$end';
  }

  @override
  String get trimSongStart => '開始';

  @override
  String get trimSongEnd => '終了';

  @override
  String get trimSongNewLength => '新しい長さ';

  @override
  String trimSongOldLength(String length) {
    return '元は$length';
  }

  @override
  String get trimSongPlay => '再生';

  @override
  String trimSongPlayLast(int seconds) {
    return '最後の$seconds秒を再生';
  }

  @override
  String get trimSongStop => '停止';

  @override
  String get trimSongTapTip => '残す部分の中をタップすると、そこから再生します。';

  @override
  String get trimSongFineTune => '微調整';

  @override
  String trimSongStepBack(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '−$secondsString秒';
  }

  @override
  String trimSongStepForward(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '+$secondsString秒';
  }

  @override
  String trimSongStartEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$secondsString秒');
    return '開始位置を$_temp0前へ';
  }

  @override
  String trimSongStartLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$secondsString秒');
    return '開始位置を$_temp0後ろへ';
  }

  @override
  String trimSongEndEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$secondsString秒');
    return '終了位置を$_temp0前へ';
  }

  @override
  String trimSongEndLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$secondsString秒');
    return '終了位置を$_temp0後ろへ';
  }

  @override
  String trimSongConfirmTitle(String title, String length) {
    return '「$title」を$lengthにカットしますか？';
  }

  @override
  String get trimSongConfirmBody => 'カットした部分はファイルから完全に削除されます。';

  @override
  String get trimSongKeeps => '残す部分';

  @override
  String get trimSongLength => '長さ';

  @override
  String trimSongLengthChange(String oldLength, String newLength) {
    return '$oldLength → $newLength';
  }

  @override
  String get trimSongCancel => 'キャンセル';

  @override
  String get trimSongConfirmCut => 'カットして保存';

  @override
  String get trimSongTrimming => 'トリミング中…';

  @override
  String trimSongDone(String title, String oldLength, String newLength) {
    return '「$title」をトリミングしました · $oldLength → $newLength';
  }

  @override
  String trimSongFailed(String title) {
    return '「$title」をトリミングできませんでした。';
  }

  @override
  String get trimSongFileUnchanged => 'ファイルは変更されていません。';

  @override
  String get trimSongNoSpace => 'この曲を安全にトリミングするための空き容量がスマホにありません。';

  @override
  String trimSongRestoreFailed(String path) {
    return '書き込みに失敗し、元のファイルを戻せませんでした。元の曲は$pathにあります。';
  }

  @override
  String get trimSongRestoreKept => '書き込みに失敗し、元のファイルを戻せませんでした。アプリが元の曲を保持しており、次回起動時に戻すか確認します。';

  @override
  String get trimSongBrokenEarlier => 'この曲の保存中にアプリが終了し、曲はまだ元に戻されていません。';

  @override
  String songRescueTitle(String title) {
    return '「$title」の保存中にアプリが終了しました';
  }

  @override
  String get songRescueBody => '曲のファイルが途中で切れています。アプリには以前の完全な曲が残っています。';

  @override
  String get songRescuePutBack => '曲を元に戻す';

  @override
  String get songRescuePuttingBack => '戻しています…';

  @override
  String get songRescueNotNow => '後で';

  @override
  String songRescueDone(String title) {
    return '「$title」を元の状態に戻しました';
  }

  @override
  String songRescueDoneOtherFile(String title, String path) {
    return '「$title」を元の状態に戻しました。その場所にあったファイルは$pathにあります。';
  }

  @override
  String songRescueFailedTitle(String title) {
    return '「$title」を戻せませんでした';
  }

  @override
  String songRescueSavedTitle(String title) {
    return '「$title」は別のフォルダに保存されています';
  }

  @override
  String songRescueCopyAt(String path) {
    return '元の場所に戻せませんでした。完全な曲は$pathにあります。';
  }

  @override
  String get songRescueCopyKept => 'アプリが元の曲を保持しており、次回起動時にもう一度確認します。';

  @override
  String songRescueOtherFileAt(String path) {
    return 'その場所にあったファイルは$pathにあります。';
  }

  @override
  String get songRescueOk => 'OK';

  @override
  String get trimSongOk => 'OK';

  @override
  String get whatsNewTitle => '新機能';

  @override
  String whatsNewRowSubtitle(String version) {
    return 'バージョン $version';
  }

  @override
  String get whatsNewPromiseTitle => 'お約束：アップデートで機能がなくなることはありません';

  @override
  String get whatsNewPromiseBody => '大きなデザイン変更を使うかどうかは、あなたが選べます。切り替えるまで、今のレイアウトのままです。';

  @override
  String whatsNewVersion(String version) {
    return 'バージョン $version';
  }

  @override
  String get whatsNewFooter => 'すべてのバージョンと変更内容を掲載しています。';

  @override
  String get settingsGroupCar => '車とBluetooth';

  @override
  String get settingsBluetoothAutoPlay => 'Bluetooth接続時に再生を開始';

  @override
  String get batteryStillStopsTitle => 'まだ止まる？手順を見る';

  @override
  String get batteryStillStopsSubtitle => 'Xiaomiなど一部のスマホには独自のバッテリー節約機能があります';

  @override
  String get deleteFromPhone => 'スマホから削除';

  @override
  String deleteConfirmTitleOne(String title) {
    return '「$title」を削除しますか？';
  }

  @override
  String deleteConfirmTitleMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲を削除しますか？',
      one: 'この曲を削除しますか？',
    );
    return '$_temp0';
  }

  @override
  String deleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'スマホのゴミ箱に移動します。元に戻せます。',
    );
    return '$_temp0';
  }

  @override
  String get deleteConfirmCancel => 'キャンセル';

  @override
  String get deleteUndoDeleted => '削除しました';

  @override
  String deleteUndoQuotedTitle(String title) {
    return '「$title」';
  }

  @override
  String deleteUndoSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0';
  }

  @override
  String get deleteUndoInTrash => '30日間ゴミ箱に保管';

  @override
  String deleteUndoStrip(String title) {
    return '「$title」を削除しました';
  }

  @override
  String deleteUndoButtonLabel(String what) {
    return '元に戻す：$whatを戻す';
  }

  @override
  String deleteAnnounceOne(String title) {
    return '「$title」をスマホのゴミ箱に移動しました。「元に戻す」ボタンが使えます。';
  }

  @override
  String deleteAnnounceMany(int count) {
    return '$count曲をスマホのゴミ箱に移動しました。「元に戻す」ボタンが使えます。';
  }

  @override
  String deleteUndoClosedAnnounce(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '「元に戻す」を閉じました。曲はスマホのゴミ箱に残ります。',
    );
    return '$_temp0';
  }

  @override
  String deleteRestoredOne(String title) {
    return '「$title」を復元しました';
  }

  @override
  String deleteRestoredMany(int count) {
    return '$count曲を復元しました';
  }

  @override
  String get deleteNeedsAndroid11 => '曲の削除にはAndroid 11以降が必要です。';

  @override
  String selectionCount(int count) {
    return '$count件選択中';
  }

  @override
  String get selectionNone => '曲を選択';

  @override
  String get selectionClose => '選択を終了';

  @override
  String get selectionSelectAll => 'すべて選択';

  @override
  String selectionSelectAllLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'この一覧の全$count曲を選択');
    return '$_temp0';
  }

  @override
  String get selectionDeselectAll => 'すべて解除';

  @override
  String get selectionDeselectAllLabel => 'すべての曲の選択を解除';

  @override
  String get selectionTopBarLabel => '選択した曲';

  @override
  String get selectionActionsLabel => '選択した曲の操作';

  @override
  String get selectionAddToPlaylist => 'プレイリストに追加';

  @override
  String get selectionDelete => '削除';

  @override
  String get selectionRemove => '外す';

  @override
  String get selectionMore => 'その他';

  @override
  String addManyTitle(int count) {
    return '$count曲の追加先…';
  }

  @override
  String addManyNamesTwo(String first, String second) {
    return '$first、$second';
  }

  @override
  String addManyNamesMore(String first, String second, int more) {
    return '$first、$second ほか$more曲';
  }

  @override
  String addManyNewHint(int count) {
    return '名前を付けると、この$count曲が最初に入ります';
  }

  @override
  String addManyAllIn(int count) {
    return '$count曲すべて追加済み';
  }

  @override
  String addManySomeIn(int inCount, int count) {
    return '$count曲中$inCount曲は追加済み';
  }

  @override
  String addManyAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$nameに$_temp0を追加しました';
  }

  @override
  String addManyAddedSomeIn(int count, String name, int already) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$nameに$_temp0を追加しました · $already曲は追加済み';
  }

  @override
  String addManyNameSubtitle(int count) {
    return '選んだ$count曲が最初に入ります。';
  }

  @override
  String get addToPlaylistPick => 'プレイリストを選ぶ';

  @override
  String addToPlaylistAddTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count個のプレイリストに追加');
    return '$_temp0';
  }

  @override
  String addToPlaylistRemoveFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count個のプレイリストから外す');
    return '$_temp0';
  }

  @override
  String get addToPlaylistSaveChanges => '変更を保存';

  @override
  String addToPlaylistAdded(String where) {
    return '$whereに追加しました';
  }

  @override
  String addToPlaylistRemoved(String where) {
    return '$whereから外しました';
  }

  @override
  String addToPlaylistQuoted(String name) {
    return '「$name」';
  }

  @override
  String addToPlaylistTwo(String first, String second) {
    return '$firstと$second';
  }

  @override
  String addToPlaylistCount(int count) {
    return '$count個のプレイリスト';
  }

  @override
  String playerSongFailedSkipped(String title) {
    return '「$title」を再生できないため、スキップしました。';
  }

  @override
  String playerSongFailed(String title) {
    return '「$title」を再生できませんでした。';
  }

  @override
  String get playerSongFailedNoTitleSkipped => '曲を再生できないため、スキップしました。';

  @override
  String get playerSongFailedNoTitle => 'この曲を再生できませんでした。';

  @override
  String get openedFileListName => '開いたファイル';

  @override
  String openedFileFailed(String name) {
    return '「$name」を開けませんでした。';
  }

  @override
  String get openedFileFailedNoName => 'このファイルを開けませんでした。';

  @override
  String get nowPlayingStyleUnsure => '不明';

  @override
  String get lyricsWithChords => 'コード付き';

  @override
  String get chordsTitle => 'コード';

  @override
  String get chordsAnalysingFast => '「高速」コードで曲を解析中…';

  @override
  String get chordsAnalysingDetailed => '「詳細」コードで曲を解析中…';

  @override
  String get chordsAnalysingText => '高速コードは数秒、非常に長い曲は数分かかります。この曲に保存されるので、再度の解析は不要です。そのまま音楽を聴けます。';

  @override
  String get chordsAnalysingDetailedText =>
      '詳細コードは曲の長さと同じくらいかかります。この曲に保存されるので、再度の解析は不要です。そのまま音楽を聴けます。';

  @override
  String chordsPercent(int percent) {
    return '$percent%';
  }

  @override
  String chordsPercentAndTime(int percent, String timeLeft) {
    return '$percent% · $timeLeft';
  }

  @override
  String get chordsStop => '中止';

  @override
  String get chordsUseFast => 'この曲は「高速」を使う';

  @override
  String get chordsNotAnalysed => 'この曲はまだ解析されていません';

  @override
  String get chordsAnalyse => '曲を解析';

  @override
  String get chordsNone => 'コードは検出されませんでした';

  @override
  String get chordsNoneText => '話し声、ドラム、雑音ではこうなることがあります。';

  @override
  String get chordsFailed => 'この曲を解析できませんでした';

  @override
  String get chordsAiNote => 'AIによる検出です。一部のコードが違う場合があります。';

  @override
  String get chordsAiNoteShort => 'AIによる検出で、違う場合があります。';

  @override
  String get chordsGetDetailed => '詳細版を取得';

  @override
  String get chordsDetailedFailed => '詳細コードの解析に失敗しました。';

  @override
  String get chordsDetailedWaiting => '詳細コードは別の曲の完了を待っています…';

  @override
  String chordsDetailedWorking(String progress) {
    return '詳細コード… $progress';
  }

  @override
  String chordsFastWorking(String progress) {
    return '高速コード… $progress';
  }

  @override
  String get chordsDetailedReady => '詳細コードができました';

  @override
  String get chordsShowDetailed => '表示';

  @override
  String get chordsModelFast => '高速';

  @override
  String get chordsModelFastText => '小さいモデルChordMini BTCを使います。基本的なコード（M、m、7、sus、aug、dim）。';

  @override
  String get chordsModelDetailed => '詳細';

  @override
  String get chordsModelDetailedText =>
      '大きいモデルTsumugi Chordsを使います。C/E、add、altなど、より多くのコードに対応。1曲に数分かかります。';

  @override
  String chordsModelChip(String model) {
    return '$modelコード。この曲の設定を変更';
  }

  @override
  String get chordsOfThisSong => 'この曲のコード';

  @override
  String get chordProgression => 'コード進行';

  @override
  String chordProgressionName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'axis': 'Axis進行',
      'fifties': '50年代進行',
      'komuro': '小室進行',
      'turnaround': '循環進行',
      'circleOfFifths': '五度圏進行',
      'twoFiveOne': 'ツーファイブワン',
      'threeChords': 'スリーコード',
      'royalRoad': '王道進行',
      'justTheTwoOfUs': 'Just the Two of Us進行',
      'andalusian': 'アンダルシア終止',
      'canon': 'カノン進行',
      'mixolydian': 'ミクソリディアン・ヴァンプ',
      'twelveBarBlues': '12小節ブルース',
      'hopscotch': 'ホップスコッチ進行',
      'marioCadence': 'マリオ終止',
      'junjo': '純情進行',
      'ragtime': 'ラグタイム進行',
      'backdoor': 'バックドア進行',
      'dameronTurnaround': 'タッド・ダメロン・ターンアラウンド',
      'coltraneChanges': 'コルトレーン・チェンジ',
      'minorTwoFiveOne': 'マイナー・ツーファイブワン',
      'aeolianShuttle': 'エオリアン・シャトル',
      'lament': 'ラメント',
      'extendedPlagal': '拡張プラガル進行',
      'minorBlues': 'マイナーブルース',
      'eightBarBlues': '8小節ブルース',
      'sixteenBarBlues': '16小節ブルース',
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
    return 'コード進行：$numbers';
  }

  @override
  String get chordProgressionTwo => 'この曲では2つのループがくり返されます。';

  @override
  String get chordProgressionPlaying => '再生中';

  @override
  String progressionPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countか所 · タップで再生');
    return '$_temp0';
  }

  @override
  String progressionPlacesOfSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countか所 · タップでこの曲を再生',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesSpoken(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countか所');
    return '曲中の再生箇所、$_temp0';
  }

  @override
  String progressionPlayingFrom(String time) {
    return '$timeから再生中';
  }

  @override
  String progressionPlayFrom(String time) {
    return '$timeから再生';
  }

  @override
  String progressionPlaySongFrom(String time) {
    return 'この曲を$timeから再生';
  }

  @override
  String progressionPlayingSong(String title, String time) {
    return '「$title」を$timeから再生します';
  }

  @override
  String get chordProgressionNoName => '名前なし';

  @override
  String get progressionYours => '自作';

  @override
  String get progressionAll => 'すべてのコード進行';

  @override
  String chordProgressionText(String key, String note) {
    return '数字は$keyの音階の度数なので、1は$noteです。';
  }

  @override
  String chordProgressionInKey(String progression, String key) {
    return '$progression（$key）';
  }

  @override
  String chordProgressionOtherKey(String key) {
    return 'コードは曲のキー（$key）よりもこのキーに合っています。';
  }

  @override
  String get chordProgressionNone => 'この曲にくり返しのコードは検出されませんでした。';

  @override
  String chordProgressionOutsideKey(String key) {
    return '同じコードがくり返されますが、Suzuが検出したキー（$key）に合わないものがあるため、度数は表示しません。';
  }

  @override
  String get chordProgressionNotAnalysed => 'この曲のコードはまだ解析されていません。解析後にコード進行が表示されます。';

  @override
  String get chordProgressionOpenChords => 'コードを開く';

  @override
  String progressionSongsWithChords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'コードのある$count曲のみが一致します。',
    );
    return '$_temp0';
  }

  @override
  String progressionSongsWithChordsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ここでコードのある$count曲のみが一致します。',
    );
    return '$_temp0';
  }

  @override
  String get progressionNoChords =>
      'まだコードのある曲がありません。曲を再生して、再生中の画面で「コード」を開いてください。コードができると、ここに進行が表示されます。';

  @override
  String get progressionNoChordsHere =>
      'このプレイリストにはまだコードのある曲がありません。曲を再生して、再生中の画面で「コード」を開いてください。コードができると、ここに進行が表示されます。';

  @override
  String progressionRuleSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'コードのある$count曲のみ');
    return '1-5-6-4 · Axis進行など。$_temp0';
  }

  @override
  String get progressionNoChordsRule =>
      'まだコードのある曲がありません。曲を再生して、再生中の画面で「コード」を開いてください。コードができると、この条件を使えます。';

  @override
  String progressionRuleHint(String songs) {
    return '$songs数字は音階の度数です。';
  }

  @override
  String get progressionsAbout => 'コード進行について';

  @override
  String get progressionCommonLoop => '定番のポップループ';

  @override
  String get progressionAddOwn => '自分の進行を追加';

  @override
  String progressionEditOwn(String name) {
    return '$nameを編集';
  }

  @override
  String get progressionEditOwnAll => '自分の進行を追加・編集';

  @override
  String progressionNoneNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'コードのある$count曲に定番の進行はありません。',
    );
    return '$_temp0';
  }

  @override
  String get progressionWorkingOut => 'Suzuがコード進行を計算中のため、まもなく一致する曲が増える可能性があります。';

  @override
  String progressionFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'Suzuは$_temp0のコード進行を計算できなかったため、ここに表示されない曲があるかもしれません。次にアプリを開くと再試行します。';
  }

  @override
  String get progressionUnknownRule => 'このバージョンのSuzuは条件のコード進行を認識できません。Suzuを更新するか、別のものを選んでください。';

  @override
  String get progressionDeletedRule => '条件のコード進行はすべて削除されたため、一致する曲はありません。別のものを選んでください。';

  @override
  String get progressionDeletedFilter => '選んだコード進行はすべて削除されたため、一致する曲はありません。';

  @override
  String get progressionDeleted => '削除した進行';

  @override
  String progressionMajorStep(String step) {
    return 'メジャー$step';
  }

  @override
  String progressionMinorStep(String step) {
    return 'マイナー$step';
  }

  @override
  String get progressionUnknown => '不明な進行';

  @override
  String chordsWorkingOnSong(String progress) {
    return 'この曲を処理中… $progress';
  }

  @override
  String get chordsWaitingForSong => '別の曲の完了を待っています…';

  @override
  String get chordsModelFailed => '失敗しました。タップして再試行してください。';

  @override
  String get chordsForEverySong => 'すべての曲の設定';

  @override
  String get chordsDetail => 'コードの詳しさ';

  @override
  String get allChordsTitle => '全曲のコードを解析';

  @override
  String allChordsWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'コードのない曲が$count曲');
    return '$_temp0';
  }

  @override
  String get allChordsNoSongs => 'ライブラリにまだ曲がありません';

  @override
  String get allChordsRunning => '全曲のコードを解析中';

  @override
  String allChordsProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total曲中$done曲');
    return '$_temp0';
  }

  @override
  String allChordsTimeLeft(String time) {
    return '残り約$time';
  }

  @override
  String get allChordsTimeLeftUnderAMinute => '残り1分未満';

  @override
  String get allChordsAfterAnalysis => '曲の解析の後に続行します';

  @override
  String get allChordsStop => '中止';

  @override
  String allChordsStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '中止しました。$count曲のコードができました。',
      zero: '中止しました。コードができた曲はありません。',
    );
    return '$_temp0';
  }

  @override
  String allChordsReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲のコードができました');
    return '$_temp0';
  }

  @override
  String get allChordsEverySong => 'すべての曲にコードがあります。';

  @override
  String allChordsEverySongExcept(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$lengthを超える$count曲を除き、すべての曲にコードがあります。',
    );
    return '$_temp0';
  }

  @override
  String allChordsFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲は解析できませんでした。');
    return '$_temp0';
  }

  @override
  String allChordsMissing(int count, String model) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲にはまだ$modelコードがありません。',
    );
    return '$_temp0';
  }

  @override
  String allChordsHaveThem(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲にはすでにあります。');
    return '$_temp0';
  }

  @override
  String allChordsNoneMissing(String model) {
    return '$modelで解析する曲はもうありません。';
  }

  @override
  String allChordsFastText(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'マイナー、セブンス、sus4などの基本コード。1曲約$seconds秒。',
    );
    return '$_temp0';
  }

  @override
  String get allChordsDetailedText => 'C/Eやadd9など、より多くのコード。各曲の長さと同じくらいかかります。';

  @override
  String allChordsAllSongs(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '全$count曲：約$time');
    return '$_temp0';
  }

  @override
  String allChordsAllSongsUnderAMinute(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '全$count曲：1分未満');
    return '$_temp0';
  }

  @override
  String allChordsMinutes(int minutes) {
    return '$minutes分';
  }

  @override
  String allChordsHours(int hours) {
    return '$hours時間';
  }

  @override
  String allChordsHoursMinutes(int hours, int minutes) {
    return '$hours時間$minutes分';
  }

  @override
  String get allChordsBattery => 'バッテリーを使い、バックグラウンドで続行します';

  @override
  String get allChordsBatteryText => 'そのまま聴くことも、アプリを閉じることもできます。';

  @override
  String get allChordsBatteryCharging => '選んだ設定どおり充電中のみです。そのまま聴くことも、アプリを閉じることもできます。';

  @override
  String allChordsLeftOut(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$lengthを超える$count曲は対象外です',
    );
    return '$_temp0';
  }

  @override
  String allChordsLeftOutText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '解析するには、曲を再生して「コード」を開いてください。',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours時間');
    return '$_temp0';
  }

  @override
  String allChordsLengthMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes分');
    return '$_temp0';
  }

  @override
  String allChordsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲は読み取れないため対象外です',
    );
    return '$_temp0';
  }

  @override
  String get allChordsUnreadableText => 'Suzuが長さを判別できないか、解析中にアプリが終了しました。';

  @override
  String allChordsOtherShown(String shown) {
    return '現在、曲には$shownコードが表示されます';
  }

  @override
  String allChordsOtherShownText(String model) {
    return '新しいコードをすべてで表示するには、「設定」›「コード」で$modelを選んでください。';
  }

  @override
  String get allChordsCancel => 'キャンセル';

  @override
  String allChordsStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲を解析',
      zero: '解析',
    );
    return '$_temp0';
  }

  @override
  String get chordsNext => '次';

  @override
  String chordsInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count拍後');
    return '$_temp0';
  }

  @override
  String chordsInTime(String time) {
    return '$time後';
  }

  @override
  String chordsNextInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count拍後に次へ');
    return '$_temp0';
  }

  @override
  String chordsNextInTime(String time) {
    return '$time後に次へ';
  }

  @override
  String chordsBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count拍');
    return '$_temp0';
  }

  @override
  String get chordsSideBySide => 'コードを横並びで表示';

  @override
  String get chordsAllBeats => '全コード、拍ごと';

  @override
  String get chordsLast => '最後のコード';

  @override
  String get chordsNoMore => 'コードはもうありません';

  @override
  String get chordsNoChord => 'コードなし';

  @override
  String chordsSpokenPart(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'flat': 'フラット',
      'sharp': 'シャープ',
      'major': 'メジャー',
      'minor': 'マイナー',
      'dim': 'ディミニッシュ',
      'aug': 'オーギュメント',
      'sus': 'サス',
      'add': 'アド',
      'over': 'オン',
      'n2': 'ツー',
      'n4': 'フォー',
      'n5': 'ファイブ',
      'n6': 'シックス',
      'n7': 'セブン',
      'n9': 'ナインス',
      'n11': 'イレブンス',
      'n13': 'サーティーンス',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordsSpokenNowAndNext(String now, String next) {
    return '$now。次：$next';
  }

  @override
  String chordsSoundsLike(String chord) {
    return '実音は$chord';
  }

  @override
  String chordsBassNote(String note) {
    return 'ベース音：$note';
  }

  @override
  String get chordsNow => '現在';

  @override
  String chordsJumpTo(String chord, String time) {
    return '$chord、$time。ここへ移動';
  }

  @override
  String get chordsComing => 'これからのコード';

  @override
  String get chordsViewTitle => 'コードの表示';

  @override
  String chordsViewChip(String view) {
    return 'コードの表示：$view。変更';
  }

  @override
  String chordsWithCapo(String instrument, int fret) {
    return '$instrument · カポ$fret';
  }

  @override
  String get chordsShapes => '押さえ方';

  @override
  String get chordsOverview => '一覧';

  @override
  String get chordsGroupsLabel => '押さえ方付き、またはコードのみ';

  @override
  String get chordsGuitar => 'ギター';

  @override
  String get chordsPiano => 'ピアノ';

  @override
  String get chordsBass => 'ベース';

  @override
  String get chordsUkulele => 'ウクレレ';

  @override
  String get chordsStyle => 'スタイル';

  @override
  String get chordsStyleBig => '大きいコード';

  @override
  String get chordsStyleCards => 'カード';

  @override
  String get chordsStyleTable => '表';

  @override
  String get chordsBigLetters => '大きい文字';

  @override
  String get chordsCapo => 'カポ';

  @override
  String get chordsCapoText => 'コードは実際に押さえる形で表示します';

  @override
  String get chordsCapoOff => 'オフ';

  @override
  String chordsCapoFret(int fret) {
    return '$fretフレット';
  }

  @override
  String get chordsCapoDown => 'カポを1フレット下げる';

  @override
  String get chordsCapoUp => 'カポを1フレット上げる';

  @override
  String get chordsLeftHanded => '左利き';

  @override
  String get chordsLeftHandedText => '押さえ方の図を左右反転します';

  @override
  String get progressionsPageTitle => 'コード進行';

  @override
  String get progressionsPageNoChords => 'まだコードのある曲がありません。曲を再生して、再生中の画面で「コード」を開いてください。';

  @override
  String get progressionsPageStep => '数字は音階の度数です。';

  @override
  String progressionsPageDetected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '定番のコード進行を$count種類検出しました。',
      zero: '定番のコード進行はまだ検出されていません。',
    );
    return '$_temp0';
  }

  @override
  String get progressionsPageYours => '自作';

  @override
  String get progressionsPageAdd => '自分の進行を追加';

  @override
  String progressionsPageEdit(String name) {
    return '$nameを編集';
  }

  @override
  String progressionsPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'pop': 'ポップ',
      'japanesePop': 'J-pop',
      'jazz': 'ジャズ',
      'gospelSoul': 'ゴスペルとソウル',
      'bluesRock': 'ブルースとロック',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get progressionsPageLoops => '定番のポップループ';

  @override
  String get progressionsPageLoopsNote => '通称がないため、数字のみ表示します。';

  @override
  String progressionsPageSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲',
      zero: 'あなたの曲にはまだありません',
    );
    return '$_temp0';
  }

  @override
  String progressionsPageInMinor(String numbers) {
    return 'マイナーキーでは$numbers';
  }

  @override
  String get progressionsPageEndsMajor => 'メジャーコードで終わります。';

  @override
  String get progressionsPageEndsMinor => 'マイナーコードで終わります。';

  @override
  String progressionsPageBars(String bars, int last) {
    return 'コードの長さは順に$bars, $last小節です。';
  }

  @override
  String get progressionsPageMajorThree => '3はメジャーコードです。';

  @override
  String get progressionsPageMinorThree => '3はマイナーコードです。';

  @override
  String progressionSongsLine(String detail, String songs) {
    return '$detail · $songs';
  }

  @override
  String get progressionSongsNone => 'このコード進行を含む曲はありません';

  @override
  String get progressionSongsDeleted => 'この進行は削除されました';

  @override
  String get progressionSongsNotYet => 'まだ曲がありません';

  @override
  String get ownProgressionNew => '新しい進行';

  @override
  String get ownProgressionEdit => '進行を編集';

  @override
  String get ownProgressionName => '名前';

  @override
  String get ownProgressionNameHint => '例：雨の日ループ';

  @override
  String get ownProgressionLoop => 'ループ';

  @override
  String get ownProgressionLoopEmpty => 'ここにループが表示されます';

  @override
  String ownProgressionStart(int fewest, int most) {
    return '数字をタップしてループを作ります。ループは$fewest～$mostステップです。';
  }

  @override
  String ownProgressionMoreSteps(int count, int fewest, int most) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'あと$countステップ追加してください。',
    );
    return '$_temp0ループは$fewest～$mostステップです。';
  }

  @override
  String get ownProgressionRepeats => 'くり返しのステップは1回だけ数えます。';

  @override
  String ownProgressionKnown(String name) {
    return 'これは$nameです。Suzuはすでに知っているため、この進行の曲はその名前で表示されます。';
  }

  @override
  String ownProgressionKnownBars(String name) {
    return 'これはSuzuがすでに知っている$nameのコードです。各コードの長さも$nameと同じ場合、曲はその名前で表示されます。';
  }

  @override
  String ownProgressionYoursAlready(String name) {
    return 'このループはすでにあります：$name。';
  }

  @override
  String get ownProgressionNeedsName => '保存するには名前を付けてください。';

  @override
  String get ownProgressionCounting => 'このループの曲を数えています…';

  @override
  String ownProgressionSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count曲がこのループをくり返しています。',
      zero: 'このループをくり返す曲はまだありません。Suzuはコードを解析したすべての曲で探します。',
    );
    return '$_temp0';
  }

  @override
  String get ownProgressionReady => 'Suzuはコードを解析したすべての曲でこのループを探します。';

  @override
  String ownProgressionStep(int number) {
    return 'ステップ$number';
  }

  @override
  String ownProgressionStepSpoken(int number, String step) {
    return 'ステップ$number、$step';
  }

  @override
  String ownProgressionRemoveStep(int number) {
    return 'ステップ$numberを削除';
  }

  @override
  String get ownProgressionRemoveLast => '最後のステップを削除';

  @override
  String get ownProgressionSignChoice => 'フラットかシャープ';

  @override
  String get ownProgressionFlat => 'フラット';

  @override
  String get ownProgressionNatural => 'フラットもシャープもなし';

  @override
  String get ownProgressionSharp => 'シャープ';

  @override
  String get ownProgressionKindChoice => 'メジャーかマイナー';

  @override
  String get ownProgressionMajor => 'メジャー';

  @override
  String get ownProgressionMinor => 'マイナー';

  @override
  String get ownProgressionEither => 'どちらでも';

  @override
  String get ownProgressionPickStep => '上のステップをタップして、フラット、シャープ、メジャー、マイナーを選びます。';

  @override
  String ownProgressionFull(int most) {
    return '最大$mostステップです。';
  }

  @override
  String get ownProgressionExplain =>
      '一覧と同じく、各数字はメジャースケールの度数です。Suzuはマイナーキーや、どのコードから始まる場合もループを検出します。';

  @override
  String get ownProgressionSave => '保存';

  @override
  String get ownProgressionSaveChanges => '変更を保存';

  @override
  String get ownProgressionDelete => '進行を削除';

  @override
  String ownProgressionSaved(String name) {
    return '「$name」を保存しました';
  }

  @override
  String ownProgressionChanged(String name) {
    return '「$name」の変更を保存しました';
  }

  @override
  String ownProgressionUndoNameTaken(String name) {
    return '元に戻せませんでした。別のコード進行がすでに「$name」という名前です。';
  }

  @override
  String ownProgressionUndoLoopTaken(String name) {
    return '元に戻せませんでした。元の数字は今「$name」が使っています。';
  }

  @override
  String ownProgressionDeleted(String name) {
    return '「$name」を削除しました';
  }

  @override
  String ownProgressionFailed(String name) {
    return '「$name」を保存できませんでした。もう一度お試しください。';
  }

  @override
  String ownProgressionDeleteFailed(String name) {
    return '「$name」を削除できませんでした。もう一度お試しください。';
  }

  @override
  String get ownProgressionDiscardTitle => '変更を破棄しますか？';

  @override
  String get ownProgressionDiscardBody => '進行はまだ保存されていません。';

  @override
  String get ownProgressionDiscardChangesBody => '変更はまだ保存されていません。';

  @override
  String get smartDiscardBody => 'スマートプレイリストはまだ保存されていません。';

  @override
  String get ownProgressionKeepEditing => '編集を続ける';

  @override
  String get ownProgressionDiscard => '破棄';

  @override
  String get mapKindOther => 'その他の音楽';

  @override
  String get mapKindContemporaryClassical => 'コンテンポラリー・クラシック';

  @override
  String get mapKindModernClassical => '近代クラシック';

  @override
  String get mapKindRomanticClassical => 'ロマン派クラシック';

  @override
  String mapKindStyleOfGenre(String style, String genre) {
    return '$style（$genre）';
  }

  @override
  String get genreBrass => 'ブラスとマーチ';

  @override
  String get genreChildren => '子ども向け音楽';

  @override
  String get genreFolk => 'フォーク・ワールド・カントリー';

  @override
  String get genreFunk => 'ファンクとソウル';

  @override
  String get genreHipHop => 'ヒップホップ';

  @override
  String get genreStage => '映画・ゲーム・舞台';

  @override
  String get genreBlues => 'ブルース';

  @override
  String get genreClassical => 'クラシック';

  @override
  String get genreElectronic => 'エレクトロニック';

  @override
  String get genreJazz => 'ジャズ';

  @override
  String get genreLatin => 'ラテン';

  @override
  String get genreNonMusic => '語り・環境音';

  @override
  String get genrePop => 'ポップ';

  @override
  String get genreReggae => 'レゲエ';

  @override
  String get genreRock => 'ロック';

  @override
  String mapKindLineStyle(String genre) {
    return '$genreの一部';
  }

  @override
  String get mapKindLineGenre => 'この種類のすべての曲';

  @override
  String get mapKindLineGenreRest => 'この種類のその他の曲';

  @override
  String get mapKindLineOther => 'スタイルのない曲と音';

  @override
  String get mapListIntro => '言葉で見るマップ：音楽の種類ごとに曲を多い順に並べています。同じ種類の曲は響きが似ています。';

  @override
  String get mapListIntroNoKinds => 'まだマップに曲がありません。理由は次のとおりです：';

  @override
  String get mapListWalkLine => '街区を順に選ぶと、その曲を続けて再生します';

  @override
  String mapListKindMeta(String songs, String line) {
    return '$songs · $line';
  }

  @override
  String mapListPlayKind(String kind) {
    return '$kindを再生';
  }

  @override
  String mapListShowAll(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '全$countString曲を表示';
  }

  @override
  String mapListShowAllLabel(int count, String kind) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '全$countString曲を表示、$kind';
  }

  @override
  String get mapListShowFewer => '表示を減らす';

  @override
  String mapListShowFewerLabel(String kind) {
    return '表示を減らす、$kind';
  }

  @override
  String get mapListNotYet => 'まだマップにない曲';

  @override
  String get mapListNotYetLine => '解析が終わり次第、加わります';

  @override
  String get mapListFailed => '解析できない曲';

  @override
  String mapListFailedTitle(String name, int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name · $countString';
  }

  @override
  String get mapListFailedLine => 'Suzuがこれらの曲の響きを読み取れなかったため、マップに載せられません。ほかの場所では再生できます。';

  @override
  String mapListMixes(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '長いミックスはマップに載りません（$countString曲）。1ファイル内の曲の響きが違いすぎて配置できません。';
  }

  @override
  String mapKindPlayingFrom(String kind) {
    return 'ミュージックマップ · $kind';
  }

  @override
  String get mapWalkPlayingFrom => 'マップのさんぽ';

  @override
  String shuffleSnackFromMapWalk(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return 'マップのさんぽの$_temp0';
  }

  @override
  String get homeMapTitle => 'あなたの音楽のマップ';

  @override
  String get homeMapLine => '音楽が小さな町に。街区をタップすると聴けます。';

  @override
  String get homeMapNotYetLine => '曲の解析後に始まります';

  @override
  String get mapTitle => 'ミュージックマップ';

  @override
  String mapSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countString曲');
    return '$_temp0';
  }

  @override
  String mapSmallSign(String kind, int count) {
    return '$kind $count';
  }

  @override
  String mapTownLabel(String songs) {
    return '$songsのマップ。';
  }

  @override
  String mapTownLabelWithList(String songs) {
    return '$songsのマップ。同じ曲の一覧は「リストで表示」を使ってください。';
  }

  @override
  String mapVisitLabel(String kind, String songs) {
    return '$kind、$songs。訪れる';
  }

  @override
  String mapVisitLabelOnWalk(String kind, String songs, int count, String numbers) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'の地点');
    return '$kind、$songs、さんぽの$numbers番目$_temp0。訪れる';
  }

  @override
  String mapTownWalkLabel(String town, String songs, int count) {
    return '$town $songsのさんぽ、$countか所。';
  }

  @override
  String get mapTapHint => '街区をタップして訪れる';

  @override
  String get mapWalkButton => '街区をさんぽする';

  @override
  String get mapDrawHint => '街区から次の街区へ線を描いてください。同じ街区に戻ることもできます。';

  @override
  String get mapDrawScrollHint => '街区から次の街区へ線を描いてください。2本の指でスクロールできます。';

  @override
  String get mapDrawChooseFromList => '一覧から選ぶ';

  @override
  String get mapDrawTooFewStops => '2つ以上の街区を通ってください';

  @override
  String get mapWalkIntro => '訪れたい順に街区をタップしてください。後で同じ街区に戻ることもできます。';

  @override
  String get mapWalkNoStops => 'まだ立ち寄り先がありません。下の街区をタップしてください。';

  @override
  String mapWalkStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countか所。',
      one: '1か所。あと1か所で開始できます。',
      zero: '2か所以上追加してください。',
    );
    return '$_temp0';
  }

  @override
  String mapWalkMostStops(int count) {
    return '$countか所です。さんぽの上限に達しました。';
  }

  @override
  String get mapWalkStopsLabel => '立ち寄り順';

  @override
  String mapWalkRemoveStop(int number, String kind) {
    return '立ち寄り先$number、$kindを削除';
  }

  @override
  String get mapWalkPlacesLabel => '街区：タップで立ち寄り先に追加';

  @override
  String mapWalkAddStop(String kind, String songs) {
    return '$kindを追加、$songs';
  }

  @override
  String mapWalkAddLastStop(String kind) {
    return '$kindを追加（すでに最後の立ち寄り先です）';
  }

  @override
  String get mapWalkCancel => 'キャンセル';

  @override
  String get mapWalkStart => 'さんぽを始める';

  @override
  String mapWalkCardTitle(String songs, int count) {
    return 'さんぽで$songs · $countか所';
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
  String get mapWalkClear => 'さんぽを消去';

  @override
  String get mapWalkSave => 'プレイリストとして保存';

  @override
  String mapWalkSaveSubtitle(String songs) {
    return 'さんぽの$songsが同じ順で入ります。';
  }

  @override
  String mapWalkName(String from, String to) {
    return '$fromから$toへのさんぽ';
  }

  @override
  String mapWalkNameBack(String from) {
    return '$fromから往復のさんぽ';
  }

  @override
  String mapWalkNameNumbered(String name, int number) {
    return '$name $number';
  }

  @override
  String get mapWalkCleared => 'さんぽを消去しました';

  @override
  String mapNewsTitle(String names) {
    return '町の新しい街区：$names';
  }

  @override
  String mapNewsTwo(String first, String second) {
    return '$firstと$second';
  }

  @override
  String mapNewsThree(String first, String second, String third) {
    return '$first、$second、$third';
  }

  @override
  String mapNewsMore(String first, String second, int count) {
    return '$first、$second ほか$count件';
  }

  @override
  String mapNewsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'このスタイルの曲が増え、専用の街区ができました。',
    );
    return '$_temp0';
  }

  @override
  String get mapNewsOk => 'OK';

  @override
  String get mapShowAsList => 'リストで表示';

  @override
  String get mapShowAsMap => 'マップで表示';

  @override
  String mapSoFar(int onMap, int total) {
    final intl.NumberFormat onMapNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String onMapString = onMapNumberFormat.format(onMap);
    final intl.NumberFormat totalNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '現在、$totalString曲中$onMapString曲がマップにあります。';
  }

  @override
  String get mapOthersJoin => '残りは解析が終わり次第、加わります。';

  @override
  String get mapAiOffTitle => 'マップには曲の解析が必要です';

  @override
  String get mapAiOffText => 'Suzuは曲の響きで配置します。それには「曲の解析とおすすめ」が必要ですが、オフになっています。';

  @override
  String get mapAiOffButton => '曲の解析をオンにする';

  @override
  String get mapNoSongsTitle => 'マップに載せる曲がまだありません';

  @override
  String get mapNoSongsText => '長いミックスと解析できない曲はマップに載りません。理由は「リストで表示」で確認できます。';

  @override
  String get mapEmptyTitle => '曲の解析後にマップが始まります';

  @override
  String get mapEmptyText => '解析が終わった曲から順にマップに表示されます。';

  @override
  String mapEmptyTextWithStatus(String status) {
    return '$status。解析が終わった曲から順にマップに表示されます。';
  }

  @override
  String mapPlaySong(String title, String artist) {
    return '$title、$artistを再生';
  }

  @override
  String mapMoreSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ほか$countString曲';
  }

  @override
  String mapMoreSongsLabel(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ほか$countString曲：すべての曲をリストで表示';
  }

  @override
  String get mapBackToTown => '町全体に戻る';

  @override
  String get mapBackInTown => '町全体に戻りました';

  @override
  String mapInsideLabel(String kind, String songs) {
    return '$kind：$songs、よく聴く順';
  }

  @override
  String get songFileMenu => '曲ファイルとして保存…';

  @override
  String get songFileTitle => '曲ファイルとして保存';

  @override
  String songFileSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get songFileEditedWord => '編集版';

  @override
  String get songFileName => 'ファイル名';

  @override
  String get songFileNameEmpty => 'ファイル名を入力してください。';

  @override
  String songFileNameSign(String sign) {
    return '「$sign」';
  }

  @override
  String songFileNameSignAnd(String signs, String sign) {
    return '$signsと$sign';
  }

  @override
  String songFileNameSigns(String signs) {
    return '$signsを取り除いてください。ファイル名に/ \\ : * ? \" < > |は使えません';
  }

  @override
  String songFileNameTooLong(int count) {
    return 'ファイル名は$count文字までです。';
  }

  @override
  String songFileNameTaken(String file, String folder) {
    return '$folderには「$file」というファイルがすでにあります。';
  }

  @override
  String songFileUseName(String name) {
    return '「$name」を使う';
  }

  @override
  String get songFileInsideNote => 'いま聞こえる音のとおりに保存します。元の曲はそのままです。';

  @override
  String songFileInsideChanged(String sound) {
    return '$sound（変更あり）';
  }

  @override
  String songFileInsideEffects(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count個のエフェクト');
    return '$_temp0';
  }

  @override
  String songFileInsideSpeed(String speed) {
    return '速度 $speed';
  }

  @override
  String songFileInsidePitch(String pitch) {
    return 'ピッチ $pitch';
  }

  @override
  String get songFileEqualizer => 'イコライザーも加える';

  @override
  String get songFileEqualizerNote => 'イコライザー設定を新しい曲ファイルの音に焼き込みます。元の曲は変わりません。';

  @override
  String get songFileEqualizerOff => 'イコライザーがオフのため、加えるものはありません。';

  @override
  String songFileFolderLabel(String folder) {
    return 'フォルダ：$folder。別のフォルダを選ぶ';
  }

  @override
  String get songFileFolderInLibrary => 'ほかの曲と一緒にライブラリに表示されます';

  @override
  String get songFileFolderOutside => 'Suzuはこのフォルダを検索しないため、ファイルはライブラリに表示されません';

  @override
  String songFileSize(String size) {
    return '約$size';
  }

  @override
  String songFileSizeNote(String kind, String free) {
    return '$kind · 空き$free';
  }

  @override
  String songFileKind(String type, int kbps) {
    return '$type、$kbps kbps';
  }

  @override
  String songFileKindLossless(String type) {
    return '$type、ロスレス';
  }

  @override
  String get songFileCancel => 'キャンセル';

  @override
  String get songFileSave => '保存';

  @override
  String get songFileSavingTitle => '曲ファイルを保存中';

  @override
  String songFileSavingName(String file) {
    return '「$file」';
  }

  @override
  String songFilePercent(int percent) {
    return '$percent%';
  }

  @override
  String get songFileSavingNote => '閉じたりSuzuを離れたりしても続きます。進行状況は通知に表示されます。';

  @override
  String get songFileSavingNoteQuiet => '閉じたりSuzuを離れたりしても続きます。';

  @override
  String get songFileGoesOn => '保存は続きます。進行状況は通知に表示されます。';

  @override
  String get songFileGoesOnQuiet => '保存は続きます。';

  @override
  String songFileStopped(String file) {
    return '「$file」の保存を中止しました。何も残っていません。';
  }

  @override
  String get songFileSavedTitle => '保存しました';

  @override
  String songFileSavedName(String file) {
    return '「$file」を保存しました';
  }

  @override
  String songFileSavedInLibrary(String folder, String size) {
    return '$folder · $size。ほかの曲と一緒にライブラリに入りました。';
  }

  @override
  String songFileSavedOutside(String folder, String size) {
    return '$folder · $size。Suzuはこのフォルダを検索しないため、ライブラリにはありません。「ファイル」アプリで開いてください。';
  }

  @override
  String get songFileSavedEffectsNote => 'エフェクトはオンのままです。「再生」を押すとオフになり、保存したとおりに聞こえます。';

  @override
  String get songFileSavedEffectsEqualizerNote =>
      'エフェクトとイコライザーはオンのままです。「再生」を押すとオフになり、保存したとおりに聞こえます。';

  @override
  String get songFileSavedEqualizerNote => 'イコライザーはオンのままです。「再生」を押すとオフになり、保存したとおりに聞こえます。';

  @override
  String get songFileDone => '完了';

  @override
  String songFileSavedMessage(String file) {
    return '「$file」を保存しました';
  }

  @override
  String songFileSavedOutsideMessage(String file, String folder) {
    return '「$file」を$folderに保存しました';
  }

  @override
  String get songFileEffectsOff => '保存したとおりに聞こえるよう、エフェクトをオフにしました';

  @override
  String get songFilePlayEffectsEqualizerOff => '保存したとおりに聞こえるよう、エフェクトとイコライザーをオフにしました';

  @override
  String get songFilePlayEqualizerOff => '保存したとおりに聞こえるよう、イコライザーをオフにしました';

  @override
  String get songFilePlaySpeedPitchNormal => '保存したとおりに聞こえるよう、速度とピッチを標準にしました';

  @override
  String get songFilePlaySpeedPitchEqualizerOff => '保存したとおりに聞こえるよう、イコライザーをオフにし、速度とピッチを標準にしました';

  @override
  String get songFileNoRoomTitle => '空き容量が足りません';

  @override
  String songFileNoRoom(String size, String free) {
    return 'ファイルには約$size必要ですが、空きは$freeです。空きを増やして、もう一度お試しください。';
  }

  @override
  String get songFileFailedTitle => 'ファイルを保存できませんでした';

  @override
  String songFileFailed(String file, String title) {
    return '「$file」の保存中に問題が発生しました。何も残っておらず、「$title」はそのままです。';
  }

  @override
  String songFileFailedMessage(String file) {
    return '「$file」を保存できませんでした';
  }

  @override
  String get songFileTryAgain => '再試行';

  @override
  String songFileMegabytes(String amount) {
    return '$amount MB';
  }

  @override
  String get songFileChooseFolder => 'フォルダを選ぶ';

  @override
  String get songFileChooseFolderNote => 'このスマホでは、保存の前にフォルダを選んでください。';

  @override
  String get songFileOtherSave => '別の曲を保存中です。終わってからこの曲を保存できます。';

  @override
  String songFileKindNotSupported(String type) {
    return '$typeの曲は新しいファイルとして保存できません。';
  }

  @override
  String get songFileSongNotSupported => 'この曲は新しいファイルとして保存できません。';

  @override
  String get songFileNameHidden => 'ファイル名はドットで始められません。';

  @override
  String get songFileNameTooManyBytes => 'この名前はファイル名には長すぎます。短くしてください。';

  @override
  String get songFileNoRoomLeft => 'ファイルを保存する空き容量が足りません。空きを増やして、もう一度お試しください。';

  @override
  String songFileFolderGone(String folder) {
    return 'Suzuがそのフォルダを使えなくなったため、何も保存されませんでした。「再試行」をタップして、$folderに保存するか別のフォルダを選んでください。';
  }

  @override
  String songFileSongUnreadable(String title) {
    return '「$title」を読み取れません。ファイルがスマホにあるか確認してください。';
  }

  @override
  String songFileInterrupted(String file) {
    return '「$file」の保存前にアプリが終了しました。もう一度保存してください。';
  }

  @override
  String get songFileTooLarge => '新しいファイルはこのストレージには大きすぎます。別のストレージのフォルダを選んでください。';

  @override
  String get songFileTooLongForM4a => 'この曲は長すぎるため、M4Aとして保存できません。';

  @override
  String songFileSavedFolderUnknown(String size) {
    return 'サイズは$sizeです。選んだフォルダにあります。';
  }

  @override
  String get songFileRowNote => 'この音の新しいファイル。曲はそのままです。';

  @override
  String get songFileRowNothingSet => '先にエフェクト、速度、ピッチのいずれかを設定してください。';

  @override
  String get songFileRowEffectsOff => 'エフェクトはオフです。先にオンにしてください。';

  @override
  String songFileJobTitle(String file) {
    return '「$file」を保存中';
  }

  @override
  String songFileJobPercent(int percent) {
    return '$percent% · 閉じても続きます';
  }

  @override
  String get songFileJobNote => '閉じても続きます';

  @override
  String get backupHoldsNotes => '曲のメモ';

  @override
  String backupNotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count件', zero: 'なし');
    return '$_temp0';
  }

  @override
  String get backupRestoreWarningStrongWithNotes =>
      '現在のプレイリスト、お気に入り、評価、メモ、タグの修正、設定、EQ & FXの自分のサウンド、自分のコード進行が置き換わります。';

  @override
  String get backupResultsConfirmTitle => 'パソコンの解析結果を追加しますか？';

  @override
  String get backupResultsPromiseTitle => 'ほかは何も変わりません';

  @override
  String get backupResultsPromiseBody =>
      'Suzuは、これらがまだない曲に追加します。プレイリスト、お気に入り、評価、メモ、タグの修正、設定、音楽ファイルはそのままです。';

  @override
  String get backupResultsAddAction => '追加';

  @override
  String get backupResultsAdding => '追加中…';

  @override
  String backupResultsAddedBothSnack(int analysisCount, int chordsCount) {
    String _temp0 = intl.Intl.pluralLogic(
      analysisCount,
      locale: localeName,
      other: '$analysisCount曲',
    );
    String _temp1 = intl.Intl.pluralLogic(chordsCount, locale: localeName, other: '$chordsCount曲');
    return '$_temp0に曲の解析を、$_temp1にコードを追加しました';
  }

  @override
  String backupResultsAddedAnalysisSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0に曲の解析を追加しました';
  }

  @override
  String backupResultsAddedChordsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count曲');
    return '$_temp0にコードを追加しました';
  }

  @override
  String get backupResultsNothingToAddSnack => '追加するものはありません。このスマホには、この結果が必要な曲はありません。';

  @override
  String get memoriesTitle => '思い出';

  @override
  String get memoriesMonths => '月ごと、新しい順。スワイプで前の月へ';

  @override
  String get memoriesWeeks => '週ごと、新しい順。スワイプで前の週へ';

  @override
  String get memoriesThisWeek => '今週';

  @override
  String get memoriesLastWeek => '先週';

  @override
  String memoriesDates(String first, String last) {
    return '$first～$last';
  }

  @override
  String memoriesHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours時間');
    return '$_temp0';
  }

  @override
  String memoriesMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes分');
    return '$_temp0';
  }

  @override
  String memoriesSoFar(String time) {
    return 'ここまで · $time';
  }

  @override
  String memoriesDatesAndTime(String dates, String time) {
    return '$dates · $time';
  }

  @override
  String memoriesPlayedMost(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'いちばん再生 · $count回');
    return '$_temp0';
  }

  @override
  String memoriesPlayedOnDay(int count, String day, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$dayは$titleを$count回再生しました。',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstHeard(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '初めて聴いた曲 $count曲');
    return '$_temp0';
  }

  @override
  String memoriesFirstWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzuとの最初の1週間：初めて聴いた曲 $count曲',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzuとの最初の1か月：初めて聴いた曲 $count曲',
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
  String get memoriesSongsGone => 'このとき再生した曲は、もうこのスマホにありません。';

  @override
  String get memoriesYearAgo => '1年前の今日';

  @override
  String memoriesYearAgoPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'この日は$count回再生しました。');
    return '$_temp0';
  }

  @override
  String get memoriesEmptyTitle => '思い出はここから始まります';

  @override
  String get memoriesEmptyText => '聴いていくと、Suzuが月ごとに記録を残します。いちばん再生した曲、何度も繰り返し聴いた曲、初めて聴いた曲です。';

  @override
  String get memoriesWeeksNote => '月が終わると、その月のページができます。';

  @override
  String get songNoteAdd => 'メモを追加';

  @override
  String get songNoteChange => 'メモを変更';

  @override
  String get songNoteField => 'あなたのメモ';

  @override
  String get songNoteHint => 'どこにいたか、誰といたか…';

  @override
  String get songNoteHelp => '見られるのはあなただけです。この曲がまた流れると、そっと表示されます。';

  @override
  String songNoteHelpWritten(String date) {
    return '$dateに記入。文章を変えても、この日付は変わりません。';
  }

  @override
  String songNoteCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get songNoteEmpty => 'まず何か入力してください。';

  @override
  String get songNoteCancel => 'キャンセル';

  @override
  String get songNoteSave => '保存';

  @override
  String get songNoteDelete => '削除';

  @override
  String get songNoteSaved => 'メモを保存しました';

  @override
  String get songNoteChanged => 'メモを変更しました';

  @override
  String get songNoteDeleted => 'メモを削除しました';

  @override
  String get songNoteAddHint => 'この曲についてひとこと。見られるのはあなただけです。';

  @override
  String songNoteWithDate(String date) {
    return 'あなたのメモ · $date';
  }

  @override
  String songNoteQuoted(String words) {
    return '「$words」';
  }

  @override
  String get songNoteCardChange => '変更';

  @override
  String get songNoteDeleteLabel => 'メモを削除';

  @override
  String get yourNotesTitle => 'あなたのメモ';

  @override
  String yourNotesPlay(String title, String words) {
    return '$titleを再生。あなたのメモ：$words';
  }

  @override
  String yourNotesChange(String title) {
    return '$titleのメモを変更';
  }

  @override
  String get yourNotesAdd => '再生中の曲にメモを追加';

  @override
  String get yourNotesHint => 'どこにいたか、誰といたかをひとこと。見られるのはあなただけです。';

  @override
  String songNotePlaying(String words, String date) {
    return 'あなたのメモ：$words。$dateに記入。変更する';
  }

  @override
  String get deskTitle => 'デスクのSuzu';

  @override
  String get deskClose => '「デスクのSuzu」を閉じる';

  @override
  String get deskNight => '夜：暗く、明るさ控えめ';

  @override
  String get deskChooseScene => 'シーンを選ぶ';

  @override
  String deskSceneOf(int n, int count) {
    return 'シーン $n/$count';
  }

  @override
  String get deskSwipeHint => '横にスワイプすると別のシーンになります';

  @override
  String get deskScenes => 'シーン';

  @override
  String get deskDimAtNight => '夜は暗くする';

  @override
  String deskDimAtNightHint(String from, String to) {
    return '$fromから$toまで、シーンが暗くなり、明るさも抑えられます。';
  }

  @override
  String get deskStaysOnNote => '表示中は画面がついたままになるので、充電器につなぐのがおすすめです。';

  @override
  String get deskSceneRecord => 'レコードプレーヤー';

  @override
  String get deskSceneCassette => 'カセットデッキ';

  @override
  String get deskSceneRadio => '古いラジオ';

  @override
  String get deskSceneComputer => '90年代パソコン';

  @override
  String get deskSceneNeon => 'ネオンの夜';

  @override
  String get deskSceneCalm => '穏やか';

  @override
  String get deskPlaying => '再生中';

  @override
  String get deskPaused => '一時停止';

  @override
  String get deskRadioOffOn => '切 · 入';

  @override
  String get deskRadioTune => '選局';

  @override
  String get deskStartStop => 'スタート・ストップ';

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
