// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Suzu';

  @override
  String get navHome => '首页';

  @override
  String get navLibrary => '音乐库';

  @override
  String get navPlaylists => '歌单';

  @override
  String get navSearch => '搜索';

  @override
  String get topBarSettings => '设置';

  @override
  String get topBarMenuStats => '统计';

  @override
  String get topBarMore => '更多选项';

  @override
  String get topBarRescanStarted => '正在检查你的音乐文件夹…';

  @override
  String get back => '返回';

  @override
  String get close => '关闭';

  @override
  String get moreOptions => '更多选项';

  @override
  String get pageSettings => '设置';

  @override
  String get pageStats => '你的统计';

  @override
  String get unknownArtist => '未知艺人';

  @override
  String get unknownAlbum => '未知专辑';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$_temp0';
  }

  @override
  String mixMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount 首歌曲');
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount 首有人声',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get mixMoodCalm => '平静';

  @override
  String get mixMoodEnergetic => '活力';

  @override
  String get mixOnHome => '在首页';

  @override
  String aiTagSure(String styles) {
    return '听起来像：$styles';
  }

  @override
  String aiTagMaybe(String styles) {
    return '可能是$styles';
  }

  @override
  String get aiTagUnsure => '风格：不确定';

  @override
  String aiTagFixedByYou(String styles) {
    return '听起来像：$styles。已由你修正';
  }

  @override
  String songMoreFor(String title) {
    return '$title 的更多操作';
  }

  @override
  String get songNowPlaying => '正在播放';

  @override
  String get miniPlayerOpen => '打开正在播放';

  @override
  String get play => '播放';

  @override
  String get pause => '暂停';

  @override
  String get next => '下一首';

  @override
  String get previous => '上一首';

  @override
  String get undoFailed => '无法撤销。';

  @override
  String get undoTryAgain => '重试';

  @override
  String get saveFailed => '无法保存。未更改任何内容。';

  @override
  String get soundSaveFailed => '无法保存。Suzu 关闭后可能会忘记此更改。';

  @override
  String get undo => '撤销';

  @override
  String get loading => '正在加载';

  @override
  String get sheetDragHandle => '向下拖动关闭';

  @override
  String get libraryTabSongs => '歌曲';

  @override
  String get libraryTabAlbums => '专辑';

  @override
  String get libraryTabArtists => '艺人';

  @override
  String get libraryTabFolders => '文件夹';

  @override
  String get libraryTabStyles => '风格';

  @override
  String librarySongsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total 首歌曲中的 $shown 首',
    );
    return '$_temp0';
  }

  @override
  String librarySortButtonLabel(String choice) {
    return '排序：$choice。更改';
  }

  @override
  String librarySortChoice(String key, String direction) {
    return '$key · $direction';
  }

  @override
  String get librarySortSheetTitle => '歌曲排序';

  @override
  String get librarySortTitle => '标题';

  @override
  String get librarySortTitleHint => '歌曲名称';

  @override
  String get librarySortArtist => '艺人';

  @override
  String get librarySortArtistHint => '没有艺人的歌曲排在最后';

  @override
  String get librarySortAlbum => '专辑';

  @override
  String get librarySortAlbumHint => '没有专辑的歌曲排在最后';

  @override
  String get librarySortDateAdded => '添加日期';

  @override
  String get librarySortDateAddedHint => '文件存入手机的时间';

  @override
  String get librarySortYear => '发行年份';

  @override
  String librarySortYearHint(int withYear, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total 首歌曲');
    return '$_temp0中有 $withYear 首的标签带年份。其余排在最后。';
  }

  @override
  String get librarySortLength => '时长';

  @override
  String get librarySortLengthHint => '每首歌曲的长度';

  @override
  String get librarySortOrder => '顺序';

  @override
  String get librarySortAToZ => 'A 到 Z';

  @override
  String get librarySortZToA => 'Z 到 A';

  @override
  String get librarySortOldestFirst => '最早的在前';

  @override
  String get librarySortNewestFirst => '最新的在前';

  @override
  String get librarySortShortestFirst => '最短的在前';

  @override
  String get librarySortLongestFirst => '最长的在前';

  @override
  String get libraryDone => '完成';

  @override
  String get libraryNoYear => '无年份';

  @override
  String get libraryFilter => '筛选';

  @override
  String libraryFilterOn(int count) {
    return '筛选，已启用 $count 项';
  }

  @override
  String libraryFilterRemove(String name) {
    return '移除筛选条件 $name';
  }

  @override
  String get libraryFilterClearAll => '全部清除';

  @override
  String get libraryFiltersCleared => '已清除筛选条件';

  @override
  String get libraryFilterEmptyTitle => '没有符合这些条件的歌曲';

  @override
  String get libraryFilterEmptyText => '移除上方某个筛选条件，或全部清除。';

  @override
  String get libraryFilterClearFilters => '清除筛选条件';

  @override
  String get libraryFilterSheetTitle => '筛选歌曲';

  @override
  String get libraryFilterSheetSubtitle => '同一组内，歌曲符合任一所选项即可。不同组之间，必须全部符合。';

  @override
  String get libraryFilterAnalysingNote => '只有已分析的歌曲才有风格、心情、节奏等标签。其余歌曲会在分析完成后加入。';

  @override
  String get libraryFilterName => '名称';

  @override
  String get libraryFilterNameHint => '标题或艺人';

  @override
  String get libraryFilterNameLabel => '标题或艺人包含';

  @override
  String libraryFilterNameChip(String name) {
    return '“$name”';
  }

  @override
  String get libraryFilterAnyTime => '不限时间';

  @override
  String get libraryFilterThisYear => '今年';

  @override
  String get libraryFilterLastYear => '去年';

  @override
  String libraryFilterYearAndOlder(String year) {
    return '$year 年及更早';
  }

  @override
  String get libraryFilterAddedThisYear => '今年添加';

  @override
  String get libraryFilterAddedLastYear => '去年添加';

  @override
  String libraryFilterAddedYear(String year) {
    return '$year 年添加';
  }

  @override
  String libraryFilterAddedYearAndOlder(String year) {
    return '$year 年及更早添加';
  }

  @override
  String get libraryFilterRating => '评分';

  @override
  String get libraryFilterRatingGroup => '评分，至少';

  @override
  String get libraryFilterRatingAny => '不限评分';

  @override
  String libraryFilterStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(stars, locale: localeName, other: '$stars 星及以上');
    return '$_temp0';
  }

  @override
  String get libraryFilterFiveStars => '5 星';

  @override
  String libraryFilterRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首歌曲',
      zero: '没有歌曲',
    );
    return ' · $_temp0';
  }

  @override
  String get libraryFilterRatingNone => '这里还没有评过分的歌曲。可在歌曲信息里给歌曲打星。';

  @override
  String get libraryFilterStyle => '风格';

  @override
  String get libraryFilterFindStyle => '查找风格';

  @override
  String libraryFilterStyleNote(int shown, int total) {
    return '显示 $total 种风格中最多的 $shown 种。输入文字查找其余风格。';
  }

  @override
  String get libraryFilterKeepTyping => '继续输入可查看更多。';

  @override
  String libraryFilterNoStyle(String query) {
    return '没有名称包含“$query”的风格。';
  }

  @override
  String get libraryFilterLanguage => '演唱语言';

  @override
  String get libraryFilterVoice => '人声';

  @override
  String get libraryFilterVocals => '有人声';

  @override
  String get libraryFilterInstrumental => '纯音乐';

  @override
  String moodName(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': '放松',
      'happy': '快乐',
      'sad': '伤感',
      'aggressive': '激烈',
      'party': '派对',
      'other': '原声',
    });
    return '$_temp0';
  }

  @override
  String moodNameLower(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': '放松',
      'happy': '快乐',
      'sad': '伤感',
      'aggressive': '激烈',
      'party': '派对',
      'other': '原声',
    });
    return '$_temp0';
  }

  @override
  String get libraryFilterMood => '心情';

  @override
  String get libraryFilterTempo => '节奏';

  @override
  String get libraryTempoAny => '不限节奏';

  @override
  String libraryTempoUnder(int bpm) {
    return '低于 $bpm BPM';
  }

  @override
  String libraryTempoAndUp(int bpm) {
    return '$bpm BPM 及以上';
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
  String get libraryTempoSlow => '慢';

  @override
  String get libraryTempoMedium => '中速';

  @override
  String get libraryTempoFast => '快';

  @override
  String libraryTempoPresetUnder(int bpm) {
    return '低于 $bpm';
  }

  @override
  String libraryTempoPresetRange(int low, int high) {
    return '$low–$high';
  }

  @override
  String libraryTempoPresetAndUp(int bpm) {
    return '$bpm 及以上';
  }

  @override
  String libraryFilterShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '显示全部 $count 首歌曲',
      one: '显示这首歌曲',
    );
    return '$_temp0';
  }

  @override
  String libraryFilterShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '显示 $count 首歌曲');
    return '$_temp0';
  }

  @override
  String get libraryFilterNoMatch => '没有匹配的歌曲';

  @override
  String libraryFolderSummary(int folders, int songs) {
    String _temp0 = intl.Intl.pluralLogic(folders, locale: localeName, other: '$folders 个文件夹');
    String _temp1 = intl.Intl.pluralLogic(songs, locale: localeName, other: '$songs 首歌曲');
    return '$_temp0 · $_temp1';
  }

  @override
  String get libraryMusicRoot => '（音乐根目录）';

  @override
  String get libraryPlayNext => '下一首播放';

  @override
  String get libraryAddToEndOfQueue => '添加到播放队列末尾';

  @override
  String get libraryAddToPlaylist => '添加到歌单…';

  @override
  String get libraryGoToAlbum => '查看专辑';

  @override
  String get libraryGoToArtist => '查看艺人';

  @override
  String get libraryLoadError => '无法加载你的歌曲。';

  @override
  String get libraryTryAgain => '重试';

  @override
  String get stylesAnalysingText => '数量只包含目前已分析的歌曲，会随分析进度增加。';

  @override
  String stylesAnalysisPausedText(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '已完成 $done 首，共 $total 首。数量只包含目前已分析的歌曲。',
      zero: '数量只包含目前已分析的歌曲。',
    );
    return '$_temp0';
  }

  @override
  String get stylesAnalysisNotRunningText => '分析没有运行，所以数量只包含这些歌曲。请在设置 › AI 功能中开始分析。';

  @override
  String stylesSongsSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '目前 $count 首歌曲');
    return '$_temp0';
  }

  @override
  String get stylesPinned => '已固定';

  @override
  String get stylesPickLabels => '选择标签';

  @override
  String get stylesNothingPinned => '还没有固定任何标签。点按“选择标签”，挑选你在意的风格。';

  @override
  String stylesLabelMeta(String group, String songs) {
    return '$group · $songs';
  }

  @override
  String get stylesLanguageSung => '演唱语言';

  @override
  String get stylesMoreStyles => '更多风格';

  @override
  String stylesStyleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 种风格');
    return '$_temp0';
  }

  @override
  String stylesShowAll(int count) {
    return '按分组显示全部 $count 种风格';
  }

  @override
  String get stylesShowFewer => '收起';

  @override
  String get stylesLanguagesSung => '演唱语言';

  @override
  String stylesLanguageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 种语言');
    return '$_temp0';
  }

  @override
  String get stylesHiddenByYou => '已被你隐藏';

  @override
  String get stylesShowAgain => '重新显示';

  @override
  String stylesShowsAgain(String label) {
    return '$label 会重新显示在“风格”中';
  }

  @override
  String get stylesBeforeTitle => '分析后会显示风格';

  @override
  String stylesBeforeText(int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '0 / $total 首歌曲');
    return '应用会在你的手机上把每首歌听一遍，并按 J-pop、Ambient 等风格分类。分析尚未开始：目前 $_temp0。';
  }

  @override
  String get stylesBeforeStartedText => '应用会在你的手机上把每首歌听一遍，并按 J-pop、Ambient 等风格分类。第一批结果很快就会显示在这里。';

  @override
  String get stylesBeforeCheck => '歌曲、专辑、艺人和文件夹照常使用。';

  @override
  String get stylesMoveUp => '上移';

  @override
  String get stylesMoveDown => '下移';

  @override
  String stylesDragHandle(String label) {
    return '调整 $label 的顺序';
  }

  @override
  String get stylesPickerSubtitle => '固定的标签会显示在“风格”标签页的最前面。这里只列出你的歌曲拥有的标签。';

  @override
  String get stylesPickerSearch => '输入风格或语言，如 K-pop';

  @override
  String get stylesPickerFieldLabel => '搜索风格和语言';

  @override
  String get stylesPickerMostSongs => '歌曲最多';

  @override
  String stylesPickerLabelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个标签');
    return '$_temp0';
  }

  @override
  String get stylesPickerNoMatchTitle => '还没有带此标签的歌曲';

  @override
  String get stylesPickerNoMatchText => '这里只列出你的歌曲拥有的风格和语言。';

  @override
  String get stylesPin => '固定';

  @override
  String get stylesPinToStyles => '固定到“风格”';

  @override
  String get stylesUnpinFromStyles => '从“风格”取消固定';

  @override
  String get stylesHideLabel => '隐藏此标签';

  @override
  String stylesHidden(String label) {
    return '已在“风格”中隐藏 $label';
  }

  @override
  String stylesTip(String label) {
    return '这里有分错的歌曲？点按它旁边的 ⋮，再点“不是$label”。';
  }

  @override
  String stylesNotLabel(String label) {
    return '不是$label';
  }

  @override
  String stylesRemovedFrom(String label) {
    return '已从 $label 中移除';
  }

  @override
  String get stylesRemovedByYou => '已被你移除';

  @override
  String stylesYouSaidNot(String label) {
    return '你标记为：不是$label';
  }

  @override
  String get stylesPutBack => '放回';

  @override
  String stylesPutBackIn(String label) {
    return '放回 $label';
  }

  @override
  String get stylesChangesStay => '你的改动会一直保留，重新分析也不会撤销。';

  @override
  String get stylesNotStartedTitle => '正在分析…';

  @override
  String get stylesNotStartedText => '应用听过歌曲后，它们会显示在这里。';

  @override
  String get stylesEmptyText => '你把它们全部移除了。可在下方放回。';

  @override
  String get stylesSortTitle => '风格排序';

  @override
  String get stylesSortSubtitle => '用于“风格”标签页中的“更多风格”';

  @override
  String get stylesSortMost => '歌曲最多';

  @override
  String get stylesSortMostHint => '歌曲多的风格在前';

  @override
  String get stylesSortFewest => '歌曲最少';

  @override
  String get stylesSortFewestHint => '歌曲少的风格在前';

  @override
  String get stylesSortAToZ => 'A 到 Z';

  @override
  String get stylesSortAToZHint => '按名称';

  @override
  String get stylesSortFamily => '按风格大类';

  @override
  String get stylesSortFamilyHint => '分组显示，如流行或古典';

  @override
  String stylesSortButtonLabel(String order) {
    return '风格排序：$order。更改';
  }

  @override
  String stylesShowAllPlain(int count) {
    return '显示全部 $count 种风格';
  }

  @override
  String get stylesHoldToHide => '长按语言可将其隐藏。';

  @override
  String stylesHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已隐藏“$label”。它的 $count 首歌曲仍保留。',
      one: '已隐藏“$label”。它的 1 首歌曲仍保留。',
      zero: '已隐藏“$label”。',
    );
    return '$_temp0';
  }

  @override
  String get stylesEmptyNow => '这里没有歌曲';

  @override
  String get stylesEmptyYet => '这里还没有歌曲';

  @override
  String get mixesAllTitle => '全部听感合辑';

  @override
  String mixesInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '你的 $_temp0在手机上按听感分组。每首歌只在一个合辑中。';
  }

  @override
  String get mixesOnHomeNow => '目前在首页';

  @override
  String get mixesMore => '更多合辑';

  @override
  String get mixesHiddenFromHome => '已从首页隐藏';

  @override
  String get mixesShowOnHome => '重新在首页显示';

  @override
  String mixesShowOnHomeLabel(String title) {
    return '重新在首页显示 $title';
  }

  @override
  String mixesShowsOnHomeAgain(String title) {
    return '“$title”可以重新显示在首页了';
  }

  @override
  String get mixesFootnote => '首页会根据你最近播放的内容和当前时间调整这些合辑。深夜时，较平静的合辑排在前面。';

  @override
  String mixesNamesTitle(String names) {
    return '$names等';
  }

  @override
  String mixesFullTitle(String mood, String names) {
    return '$mood · $names等';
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
    return '听起来像$styles';
  }

  @override
  String mixesGuessLanguage(String language) {
    return '主要是$language';
  }

  @override
  String mixesGuessStylesAndLanguage(String styles, String language) {
    return '听起来像$styles · 主要是$language';
  }

  @override
  String mixesPageMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount 首歌曲');
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount 首有人声',
    );
    return '$_temp0 · $_temp1 · 按听感挑选';
  }

  @override
  String get mixesSoundsLike => '听起来像';

  @override
  String get mixesPlay => '播放';

  @override
  String get mixesPlayNext => '下一首播放';

  @override
  String get mixesAddToEnd => '添加到播放队列末尾';

  @override
  String get mixesAddedToEnd => '已添加到播放队列末尾';

  @override
  String get mixesSongIsPlaying => '这首歌曲正在播放';

  @override
  String get mixesEmptyTitle => '还没有听感合辑';

  @override
  String get mixesEmptyMessage => '歌曲分析完成后，听感合辑会显示在这里。';

  @override
  String get mixesLoadError => '无法加载听感合辑';

  @override
  String get mixesTryAgain => '重试';

  @override
  String get mixesOneTitle => '听感合辑';

  @override
  String get libraryScanFindingSongs => '正在查找歌曲…';

  @override
  String get libraryScanSavingChanges => '正在更新音乐库…';

  @override
  String libraryScanSongsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $count 首歌曲',
      zero: '未找到歌曲',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNewSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已添加 $count 首新歌曲',
      zero: '未找到新歌曲',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNoChanges(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '没有变化。$_temp0。检查时间：$time。';
  }

  @override
  String libraryScanChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '音乐库已更新。现有$_temp0。';
  }

  @override
  String get libraryScanFailed => '无法检查你的音乐。请重试。';

  @override
  String get libraryScanAccessLostTitle => '音乐访问权限已关闭';

  @override
  String get libraryScanAccessLostMessage => 'Android 关闭了此权限，通常发生在系统更新后。重新开启前，应用无法播放或查找歌曲。';

  @override
  String get libraryScanTurnBackOn => '重新开启';

  @override
  String get libraryScanTryAgain => '重试';

  @override
  String get libraryScanRescan => '重新扫描音乐库';

  @override
  String get libraryScanRescanToApply => '按这些文件夹重新扫描';

  @override
  String libraryScanFolderRoot(String folder) {
    return '直接位于 $folder 中的歌曲';
  }

  @override
  String get libraryScanFolderSeparator => ' › ';

  @override
  String libraryScanFolderSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$_temp0';
  }

  @override
  String libraryScanFolderSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$_temp0 · 已跳过';
  }

  @override
  String libraryScanShowAllFolders(int count) {
    return '显示全部 $count 个文件夹';
  }

  @override
  String libraryScanFoldersHeader(int count) {
    return '文件夹 · $count';
  }

  @override
  String get libraryScanNoFoldersTitle => '未找到音乐';

  @override
  String get libraryScanNoFoldersMessage => '这部手机上还没有歌曲。请把音乐复制到 Music 或 Download 文件夹，然后重试。';

  @override
  String get libraryScanFoldersFailed => '无法列出你的文件夹。';

  @override
  String get libraryScanFoldersPageTitle => '音乐文件夹';

  @override
  String libraryScanSummaryLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '首歌曲在你的音乐库中');
    return '$_temp0';
  }

  @override
  String libraryScanSummaryAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '来自全部 $count 个文件夹。取消勾选某个文件夹即可排除其中的歌曲。',
      one: '来自 1 个文件夹。',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummarySkipped(int folderCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: '$folderCount 个文件夹',
    );
    String _temp1 = intl.Intl.pluralLogic(songCount, locale: localeName, other: ' $songCount 首歌曲');
    String _temp2 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: '这些歌曲',
      one: '其中的歌曲',
    );
    return '已跳过：$_temp0，含$_temp1。$_temp2不会出现在应用中，但不会被删除。';
  }

  @override
  String get libraryScanTickAll => '勾选全部文件夹';

  @override
  String get libraryScanNoFolderTicked => '请至少勾选一个文件夹。';

  @override
  String libraryScanSongsAfterRescan(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '按这些文件夹重新扫描后将有$_temp0。';
  }

  @override
  String get libraryScanLeaveTitle => '按这些文件夹重新扫描？';

  @override
  String libraryScanLeaveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '重新扫描后将有$_temp0。选择“放弃”则音乐库保持原样。';
  }

  @override
  String get libraryScanLeaveRescan => '重新扫描';

  @override
  String get libraryScanLeaveDiscard => '放弃';

  @override
  String get musicPlacesHeader => '查找音乐的位置';

  @override
  String musicPlacesInternalSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '内部存储 · $_temp0';
  }

  @override
  String get musicPlacesInternalNone => '内部存储 · 未找到歌曲';

  @override
  String get musicPlacesNoneYet => '还没有找到歌曲';

  @override
  String musicPlacesStop(String name) {
    return '不再查找 $name';
  }

  @override
  String get musicPlacesAdd => '添加文件夹';

  @override
  String get musicPlacesAddHint => '例如 SD 卡上的文件夹';

  @override
  String musicPlacesAddBack(String name) {
    return '重新添加 $name';
  }

  @override
  String musicPlacesBackSnack(String name) {
    return '重新开始查找 $name。';
  }

  @override
  String musicPlacesStoppedAnnounce(String name) {
    return '已停止查找 $name。可使用撤销按钮。';
  }

  @override
  String musicPlacesUndoLabel(String name) {
    return '撤销：重新查找 $name';
  }

  @override
  String get musicPlacesDownloadOff => 'Download 已从列表中移除，而 Android 的文件夹选择器无法选择它。请在这里重新添加，或选择其他文件夹。';

  @override
  String get musicPlacesMusicOffLine => 'Music 已从列表中移除。请在这里重新添加，或选择其他文件夹。';

  @override
  String get musicPlacesBothOff =>
      'Music 和 Download 已从列表中移除，而 Android 的文件夹选择器无法选择 Download。请在这里重新添加，或选择其他文件夹。';

  @override
  String get musicPlacesChooseFolder => '选择文件夹';

  @override
  String get musicPlacesMusicOff => '应用现在不查找 Music，所以其中的歌曲未列入。它们不会被删除。';

  @override
  String get musicPlacesNoSongs => '应用在查找的位置中没有找到歌曲。请添加存放音乐的文件夹。';

  @override
  String musicPlacesAddedSnack(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $count 首歌曲。',
      zero: '没有找到新歌曲。',
    );
    return '现在也会查找 $name。$_temp0';
  }

  @override
  String musicPlacesAddedSnackFirstStart(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '在那里找到 $count 首歌曲。',
      zero: '那里没有找到歌曲。',
    );
    return '现在也会查找 $name。$_temp0';
  }

  @override
  String musicPlacesStoppedSnack(String name) {
    return '已停止查找 $name';
  }

  @override
  String musicPlacesAlready(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '应用已经在查找 $name，并在那里找到 $count 首歌曲。',
      one: '应用已经在查找 $name，并在那里找到 1 首歌曲。',
      zero: '应用已经在查找 $name，但那里没有找到歌曲。',
    );
    return '$_temp0';
  }

  @override
  String get musicPlacesNotSupported => '无法使用该文件夹。请选择手机存储或 SD 卡上的文件夹。';

  @override
  String get musicPlacesPickAgain => '重新选择';

  @override
  String get musicPlacesOtherHeader => '其他位置';

  @override
  String get musicPlacesOtherAdd => '添加文件夹';

  @override
  String onboardingStepOf(int step, int count) {
    return '第 $step 步，共 $count 步';
  }

  @override
  String get onboardingWelcomeTitle => '你的音乐，就在手机里';

  @override
  String get onboardingGetStarted => '开始使用';

  @override
  String get onboardingPermissionTitle => '允许访问音乐';

  @override
  String get onboardingAllowAccess => '允许访问';

  @override
  String get onboardingDeniedTitle => '音乐访问权限未开启';

  @override
  String get onboardingOpenAppSettings => '打开应用设置';

  @override
  String get onboardingTryAgain => '重试';

  @override
  String get onboardingFoldersTitle => '选择音乐文件夹';

  @override
  String get onboardingContinue => '继续';

  @override
  String get onboardingAnalysisTitle => '歌曲分析';

  @override
  String get onboardingAnalysisQuestion => '什么时候运行？';

  @override
  String get onboardingAnalysisStartNow => '现在开始';

  @override
  String get onboardingAnalysisStartNowHint => '在后台运行。充电时最快。';

  @override
  String get onboardingAnalysisWhileCharging => '仅在充电时';

  @override
  String get onboardingAnalysisWhileChargingHint => '省电，但耗时更长。';

  @override
  String get onboardingAnalysisNotNow => '暂时不用';

  @override
  String get onboardingAnalysisNotNowHint => '以后可以在设置 › AI 功能中开始。';

  @override
  String get onboardingAnalysisNotificationsNote => '点“完成”后，Android 会询问是否允许应用发送通知：分析进度会显示在通知里。';

  @override
  String get onboardingDone => '完成';

  @override
  String get settingsGroupLibrary => '音乐库';

  @override
  String get settingsMusicFolders => '音乐文件夹';

  @override
  String get settingsMusicFoldersSubtitle => '选择要扫描的文件夹';

  @override
  String get settingsRescan => '重新扫描音乐库';

  @override
  String get settingsRescanRunning => '正在检查你的音乐…';

  @override
  String get settingsRescanAccessLost => '音乐访问权限未开启。点按重新开启。';

  @override
  String get settingsRescanFailed => '无法检查你的音乐。点按重试。';

  @override
  String get settingsDeleteWithoutAsking => '删除时不再询问';

  @override
  String get settingsDeleteWithoutAskingOffSubtitle =>
      '已关闭。每次删除和撤销前 Android 都会询问。请在“媒体管理应用”（三星：“管理媒体”）中允许此应用。';

  @override
  String get settingsDeleteWithoutAskingSuzuAsksSubtitle => '已关闭。每次删除前 Suzu 会询问。';

  @override
  String get settingsDeleteWithoutAskingOnSubtitle => '歌曲会直接移到手机的回收站，不弹窗。仍可撤销找回。';

  @override
  String get settingsDeleteWithoutAskingOpenFailed => '无法打开设置。请打开系统“设置”应用，搜索“媒体管理应用”或“管理媒体”。';

  @override
  String get settingsDeleteWithoutAskingTurnedOn => '“删除时不再询问”已开启。删除的歌曲仍会移到手机的回收站。';

  @override
  String get settingsGroupAi => 'AI 功能';

  @override
  String get settingsAiSwitch => '歌曲分析和建议';

  @override
  String get settingsAiOnSubtitle => '显示标签、建议和听感合辑。';

  @override
  String get settingsAiOffSubtitle => '已关闭。标签、建议和听感合辑已隐藏。';

  @override
  String get settingsAiOnPhone => '分析在你的手机上进行，不会发送任何内容。';

  @override
  String get settingsAiOffSnack => 'AI 功能已关闭。标签、建议和听感合辑已隐藏。';

  @override
  String get settingsAiOnSnack => 'AI 功能已开启';

  @override
  String get settingsGroupLook => '外观';

  @override
  String get settingsTheme => '主题';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsThemeSystem => '跟随系统';

  @override
  String get settingsThemeCandy => '糖果';

  @override
  String get settingsThemeSky => '天空';

  @override
  String get settingsThemeCloud => '云朵';

  @override
  String get settingsThemeFox => '狐狸';

  @override
  String get settingsColoursFollowSong => '颜色随歌曲变化';

  @override
  String get settingsColoursFollowSongNote => '背景和按钮的颜色取自正在播放歌曲的封面。';

  @override
  String get settingsColoursFollowSongNotePastel => '按钮和“正在播放”的颜色取自正在播放歌曲的封面。';

  @override
  String get settingsColoursFollowSongNoteOff => '已关闭。所有歌曲使用相同的颜色。';

  @override
  String get allFeaturesTitle => '全部功能';

  @override
  String get allFeaturesRowSubtitle => 'Suzu 能做什么';

  @override
  String allFeaturesIntro(int count) {
    return 'Suzu 能做的事，共 $count 项功能。';
  }

  @override
  String get featureGroupUnderstands => '读懂你的音乐';

  @override
  String get featureGroupSound => '声音';

  @override
  String get featureGroupPlayAlong => '跟着弹唱';

  @override
  String get featureGroupLibrary => '你的音乐库';

  @override
  String get featureGroupPhone => '手机各处';

  @override
  String get featureSongAnalysisName => '歌曲分析';

  @override
  String get featureSongAnalysisLine => '手机端 AI 为每首歌标注风格、心情、节奏、调和语言。';

  @override
  String get featureSearchName => '按感觉搜索';

  @override
  String get featureSearchLine => '按心情、风格、语言、人声和乐器搜索。';

  @override
  String get featureSmartPlaylistsName => '智能歌单';

  @override
  String get featureSmartPlaylistsLine => '规则设一次，符合的歌曲自动加入。';

  @override
  String get featureSoundMixesName => '听感合辑';

  @override
  String get featureSoundMixesLine => '首页把音乐库分成听感相近歌曲的合辑。';

  @override
  String get featureMusicMapName => '音乐地图';

  @override
  String get featureMusicMapLine => '你的音乐变成一座小镇，每类音乐各有一个街区。';

  @override
  String get featureMoreLikeThisName => '相似歌曲';

  @override
  String get featureMoreLikeThisLine => '音乐库中与当前歌曲听感相近的歌曲。';

  @override
  String get featureShuffleSimilarityName => '按相似度随机播放';

  @override
  String get featureShuffleSimilarityLine => '下一首总是和上一首听感相近。';

  @override
  String get featureEqualizerName => '均衡器';

  @override
  String get featureEqualizerLine => '简单或高级模式，内置 8,850 种耳机校正。';

  @override
  String get featureLoudnessName => '音量平衡';

  @override
  String get featureLoudnessLine => '每首歌以相近音量播放：安静、正常或响亮。';

  @override
  String get featureEffectsName => 'EQ & FX';

  @override
  String get featureEffectsLine => '十一种音效和现成的声音方案。可保存你自己的方案。';

  @override
  String get featureSongFileLine => '带有你的音效、速度和音高的新文件。原歌曲保持不变。';

  @override
  String get featureSpeedPitchName => '速度和音高';

  @override
  String get featureSpeedPitchLine => '速度从一半到两倍，音高可上下调六个半音。';

  @override
  String get featureChordsName => '和弦';

  @override
  String get featureChordsLine => '随歌曲播放显示和弦，支持吉他、钢琴、贝斯和尤克里里。';

  @override
  String get featureProgressionsName => '和弦进行';

  @override
  String get featureProgressionsLine => '反复出现的和弦，附有名称。可直接跳转，还能查看哪些歌曲用了同样的进行。';

  @override
  String get featureLyricsName => '卡拉 OK 歌词';

  @override
  String get featureLyricsLine => '歌词随歌曲逐行或逐字高亮。';

  @override
  String get featureTrimName => '裁剪歌曲';

  @override
  String get featureTrimLine => '剪掉歌曲开头或结尾的静音或杂音。';

  @override
  String get featureEditTagsName => '编辑标签';

  @override
  String get featureEditTagsLine => '标题、艺人、专辑、封面、歌词等，支持撤销。';

  @override
  String get featureStatsName => '你的统计';

  @override
  String get featureStatsLine => '听了多久、何时听、听谁的。在手机上统计。';

  @override
  String get featureFavouritesName => '收藏和评分';

  @override
  String get featureFavouritesLine => '一颗爱心和 1 到 5 星。两者都可用作歌单规则。';

  @override
  String get featurePlaylistFilesName => '导入和导出歌单';

  @override
  String get featurePlaylistFilesLine => '可导入 M3U 和 M3U8；可单独导出，或连同歌曲打包为 zip。';

  @override
  String get featureBackupName => '备份';

  @override
  String get featureBackupLine => '歌单、设置和歌曲分析，备份到你选的文件夹。';

  @override
  String get featureDeleteName => '删除可撤销';

  @override
  String get featureDeleteLine => '删除的歌曲会先移到手机的回收站。';

  @override
  String get featureCarName => 'Android Auto';

  @override
  String get featureCarLine => '在车上使用你的歌单、听感合辑、文件夹和艺人。';

  @override
  String get featureWidgetsName => '小组件';

  @override
  String get featureWidgetsLine => '两个主屏幕小组件：播放和切歌，大号的还能点喜欢。';

  @override
  String get featureSleepTimerName => '睡眠定时器';

  @override
  String get featureSleepTimerLine => '几分钟后淡出停止，或在歌曲结束时停止。';

  @override
  String get featureThemesName => '主题';

  @override
  String get featureThemesLine => '浅色、深色、AMOLED 纯黑和四种柔彩主题。';

  @override
  String get featureLanguagesName => '十一种语言';

  @override
  String get featureLanguagesLine => '在设置中选择应用语言。';

  @override
  String get featureTourLabel => 'Suzu 能做什么';

  @override
  String get featureTourSkip => '跳过';

  @override
  String get featureTourNext => '下一步';

  @override
  String get featureTourDone => '好的，开始吧';

  @override
  String get featureTourSeeAll => '查看全部功能';

  @override
  String featureTourDot(int number, int count, String title) {
    return '第 $number 项，共 $count 项：$title';
  }

  @override
  String get featureTourAnalysisTitle => 'Suzu 听得懂你的歌';

  @override
  String get featureTourAnalysisText => '手机端 AI 把每首歌听一遍，标注风格、心情、节奏、调和演唱语言。';

  @override
  String get featureTourMapTitle => '你的音乐，一座小镇';

  @override
  String get featureTourMapText => '每个街区都是你的一种风格。去逛一个街区，或画出一条漫步路线，Suzu 会沿途播放歌曲。';

  @override
  String get featureTourMapCaption => '歌曲按你漫步的顺序播放';

  @override
  String get featureTourSmartTitle => '自动保持更新的歌单';

  @override
  String get featureTourSmartText => '规则设一次，比如某种心情和节奏。符合的新歌自动加入。';

  @override
  String get featureTourEffectsTitle => '让每首歌按你喜欢的方式发声';

  @override
  String get featureTourEffectsText => 'EQ & FX 有十一种音效和现成的声音方案。保存你自己的方案，或把歌曲存为新文件。';

  @override
  String get featureTourChordsTitle => '跟着和弦弹唱';

  @override
  String get featureTourChordsText => '随歌曲播放查看和弦，支持吉他、钢琴、贝斯和尤克里里。Suzu 会说出反复出现的和弦进行的名称，轻点即可跳到那里。';

  @override
  String get featureTourSimilarTitle => '相似歌曲';

  @override
  String get featureTourSimilarText => '播放与你喜爱歌曲听感相近的歌，或随机播放，让每首歌自然衔接下一首。';

  @override
  String featureTourSampleSong(String song) {
    String _temp0 = intl.Intl.selectLogic(song, {
      'a': '纸灯笼',
      'b': '慢港湾',
      'c': '铁皮伞',
      'd': '清晨电车',
      'e': '静默轨道',
      'other': '玻璃花园',
    });
    return '$_temp0';
  }

  @override
  String featureTourSampleArtist(String song) {
    String _temp0 = intl.Intl.selectLogic(song, {'a': 'Mira Vale', 'other': 'The Low Tides'});
    return '$_temp0';
  }

  @override
  String get featureTourSampleStyle => '梦幻流行';

  @override
  String get featureTourSampleSound => '深夜兜风';

  @override
  String featureTourRuleMood(String mood) {
    return '心情是$mood';
  }

  @override
  String featureTourRuleTempo(String tempo) {
    return '节奏低于 $tempo';
  }

  @override
  String get featureTourJoinCaption => '符合的新歌自动加入';

  @override
  String featureTourInstruments(String guitar, String piano, String bass, String ukulele) {
    return '$guitar · $piano · $bass · $ukulele';
  }

  @override
  String featureTourMoreLike(String title) {
    return '与 $title 相似';
  }

  @override
  String get featureTourShuffleCaption => '按相似度随机播放：下一首总是和上一首听感相近';

  @override
  String get settingsGroupAbout => '关于';

  @override
  String get settingsAbout => '关于和鸣谢';

  @override
  String get settingsAboutSubtitle => '新功能、许可证';

  @override
  String get settingsEssentiaCredit => '音乐分析由 Essentia 提供（MTG，庞培法布拉大学），CC BY-NC-SA 4.0';

  @override
  String settingsVersion(String version) {
    return '版本 $version';
  }

  @override
  String get settingsOpenSourceTitle => '开源（GPL-3.0）';

  @override
  String get settingsCreditsHeader => '鸣谢';

  @override
  String get settingsCreditEssentiaModels => 'Essentia 模型';

  @override
  String get settingsCreditEssentiaModelsText => '风格、人声、心情、舞曲性、派对、原声、电子和乐器。CC BY-NC-SA 4.0';

  @override
  String get settingsCreditEssentiaLibrary => 'Essentia 库';

  @override
  String get settingsCreditEssentiaLibraryText => '节奏和调。AGPL-3.0';

  @override
  String get settingsCreditWhisper => 'Whisper';

  @override
  String get settingsCreditWhisperText => '演唱语言，使用 OpenAI 的 “base” 模型，由 whisper.cpp 运行。MIT';

  @override
  String get settingsCreditChordMini => 'ChordMini';

  @override
  String get settingsCreditChordMiniText => '和弦识别，使用 Jonggwon Park 等人的 BTC 模型。MIT';

  @override
  String get settingsCreditTsumugi => 'Tsumugi Chords';

  @override
  String get settingsCreditTsumugiText => '详细和弦。CC BY-NC 4.0';

  @override
  String get settingsFontsHeader => '字体和图标';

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
  String get settingsAllLicences => '全部开源许可证';

  @override
  String get settingsOpenSourceRowSubtitle => '查看代码';

  @override
  String get aboutSourceSheetTitle => '免费且开源';

  @override
  String get aboutSourceSheetSubtitle => 'GNU General Public License 3.0（GPL-3.0）';

  @override
  String get aboutSourceFactRead => '任何人都能阅读代码';

  @override
  String get aboutSourceFactReadText => '因此任何人都能核实应用如何处理你的音乐和数据。';

  @override
  String get aboutSourceFactShare => '任何人都能修改和分享';

  @override
  String get aboutSourceFactShareText => '修改后的版本必须以相同许可证保持开源。';

  @override
  String get aboutSourceClose => '关闭';

  @override
  String get aboutSourceOpenCode => '打开代码';

  @override
  String get aboutPrivacyPolicy => '隐私政策';

  @override
  String get aboutPrivacyPolicySubtitle => 'Suzu 读取、保存和发送的内容';

  @override
  String aboutSourceNotOpened(String address) {
    return '没有应用可以打开 $address';
  }

  @override
  String aboutWhatsNewHeader(String version) {
    return '$version 版新功能';
  }

  @override
  String get aboutWhatsNewSeeAll => '查看全部新功能';

  @override
  String get aboutCreditAutoEq => 'AutoEq';

  @override
  String get aboutCreditAutoEqText => '耳机校正由 Jaakko Pasanen 制作，耳机测量数据来自 oratory1990 和 crinacle。MIT';

  @override
  String get settingsReanalyse => '重新分析音乐库';

  @override
  String get settingsReanalyseSubtitle => '把每首歌再听一遍';

  @override
  String get settingsReanalyseTitle => '重新分析音乐库？';

  @override
  String settingsReanalyseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '应用会把全部 $count 首歌曲再听一遍，重新推测风格、语言、心情、乐器、节奏和调。',
      one: '应用会把你的 1 首歌曲再听一遍，重新推测风格、语言、心情、乐器、节奏和调。',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseFactTime => '需要一些时间';

  @override
  String get settingsReanalyseFactTimeText => '应用要听每首歌，音乐库越大耗时越长';

  @override
  String get settingsReanalyseFactBackground => '在后台运行';

  @override
  String get settingsReanalyseFactBackgroundText => '你可以继续听歌。';

  @override
  String get settingsReanalyseFactBackgroundCharging => '按你的选择，仅在手机充电时运行。你可以继续听歌。';

  @override
  String get settingsReanalyseFactFixes => '你的修正会保留';

  @override
  String settingsReanalyseFactFixesText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '你改过标签的 $count 首歌曲会保留你的答案。新的分析永远不会覆盖修正。',
      one: '你改过标签的 1 首歌曲会保留你的答案。新的分析永远不会覆盖修正。',
      zero: '你改过的标签永远不会被覆盖。',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseCancel => '取消';

  @override
  String get settingsReanalyseConfirm => '重新分析';

  @override
  String get settingsReanalyseStarted => '重新分析已开始，在后台运行。';

  @override
  String get settingsReanalyseStop => '取消';

  @override
  String get settingsReanalyseStopped => '重新分析已停止。尚未处理的歌曲保留原有标签。';

  @override
  String get settingsThemeAmoled => 'AMOLED 纯黑';

  @override
  String get settingsThemeSheetSubtitle => '更改整个应用的颜色。';

  @override
  String get settingsThemeDone => '完成';

  @override
  String get settingsThemeSystemNoteNowDark => '浅色或深色，与手机一致。当前：深色。';

  @override
  String get settingsThemeSystemNoteNowLight => '浅色或深色，与手机一致。当前：浅色。';

  @override
  String get settingsThemeSystemNowDark => '跟随系统 · 当前深色';

  @override
  String get settingsThemeSystemNowLight => '跟随系统 · 当前浅色';

  @override
  String get settingsAppLanguage => '应用语言';

  @override
  String settingsAppLanguagePhone(String language) {
    return '手机语言（$language）';
  }

  @override
  String get appLanguageOwnName => '简体中文';

  @override
  String get appLanguagePhoneTitle => '手机语言';

  @override
  String appLanguagePhoneNote(String language) {
    return '$language，来自手机设置';
  }

  @override
  String get appLanguageSearchHint => '查找语言';

  @override
  String appLanguageNoMatch(String query) {
    return '没有匹配“$query”的语言';
  }

  @override
  String get appLanguageNoMatchHint => '试试用英文名称查找，如 German。';

  @override
  String get settingsCreditInstruments => '乐器模型';

  @override
  String get settingsCreditInstrumentsText =>
      '由 Pablo Alonso（MTG）在 MTG-Jamendo 数据集上训练。CC BY-NC-SA 4.0';

  @override
  String get settingsLibrariesHeader => '软件库';

  @override
  String get settingsLicenceMit => 'MIT License';

  @override
  String get settingsLicenceBsd3 => 'BSD 3-Clause License';

  @override
  String get settingsLicencePublicDomain => '公有领域';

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
    return '新歌单 $number';
  }

  @override
  String get homeRecentlyPlayed => '最近播放';

  @override
  String get homeRecentEmpty => '播放过的歌曲会显示在这里。';

  @override
  String get homeFavourites => '收藏';

  @override
  String get homeFavouritesEmpty => '点按任意歌曲的爱心即可保存在这里。';

  @override
  String get homeMostPlayed => '本月最常播放';

  @override
  String get homeMostPlayedEmpty => '听几天后，你最常播放的歌曲会显示在这里。';

  @override
  String get homeMostPlayedNoHistory => '开始听歌后，你最常播放的歌曲会显示在这里。';

  @override
  String homePlayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '播放 $count 次');
    return '$_temp0';
  }

  @override
  String homePlaySong(String title) {
    return '播放 $title';
  }

  @override
  String get homeMoreLikeTitle => '更多类似你听过的歌';

  @override
  String homeMoreLikeSubtitle(String title) {
    return '听感接近 $title';
  }

  @override
  String homeMixTitle(String mood, String names) {
    return '$mood · $names等';
  }

  @override
  String homeMixTitleAllNamed(String mood, String names) {
    return '$mood · $names';
  }

  @override
  String homeMixSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$_temp0 · 按听感挑选';
  }

  @override
  String get homeMixWhyLibrary => '按听感从你的音乐库挑选。';

  @override
  String homeMixWhyRecent(String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': '今天上午',
      'afternoon': '今天下午',
      'other': '今晚',
    });
    return '与你最近听的歌听感相近，适合$_temp0。';
  }

  @override
  String get homeMixWhyLateNight => '根据你最近听的歌，为深夜挑选较平静的合辑。';

  @override
  String homeSeeAllMixes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '查看全部 $count 个合辑',
      one: '查看 1 个合辑',
    );
    return '$_temp0';
  }

  @override
  String get homeHideRow => '隐藏此栏';

  @override
  String homeMixHidden(String title) {
    return '已隐藏“$title”。它不会再出现在首页。';
  }

  @override
  String homeRowHidden(String title) {
    return '已隐藏“$title”';
  }

  @override
  String homeCollapseRow(String title) {
    return '收起 $title';
  }

  @override
  String homeExpandRow(String title) {
    return '展开 $title';
  }

  @override
  String homeRowMoreFor(String title) {
    return '$title 的更多操作';
  }

  @override
  String get homeAccessLostTitle => '音乐访问权限已关闭';

  @override
  String get homeAccessLostMessage => 'Android 关闭了此权限，通常发生在系统更新后。重新开启前，应用无法播放或查找歌曲。';

  @override
  String get homeAccessTurnOn => '重新开启';

  @override
  String get homeNoMusicTitle => '这部手机上未找到音乐';

  @override
  String get homeNoMusicMessage => '应用查找了 Music 和 Download。请把歌曲放到那里，或选择存放音乐的文件夹。';

  @override
  String get homeChooseFolder => '选择音乐文件夹';

  @override
  String get homeScanAgain => '重新扫描';

  @override
  String get homeLoadError => '无法加载首页';

  @override
  String get homeTryAgain => '重试';

  @override
  String homeMixWhyRecentStyle(String style, String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': '今天上午',
      'afternoon': '今天下午',
      'other': '今晚',
    });
    return '与你最近听的$style歌曲听感相近，适合$_temp0。';
  }

  @override
  String homeMixWhyLateNightStyle(String style) {
    return '根据你听过的$style歌曲，为深夜挑选较平静的合辑。';
  }

  @override
  String get homeYourLibrary => '你的音乐库';

  @override
  String get homeTileShuffleAll => '全部随机播放';

  @override
  String get homeTileFavouritesHint => '你的爱心';

  @override
  String get homeTileFolders => '文件夹';

  @override
  String homeTileFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个文件夹');
    return '$_temp0';
  }

  @override
  String homeTileProgressionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '你的歌曲中有 $count 种',
      zero: '暂无',
    );
    return '$_temp0';
  }

  @override
  String get playlistsExportAll => '导出全部歌单';

  @override
  String get playlistsNew => '新歌单';

  @override
  String get playlistsFavourites => '收藏';

  @override
  String get playlistsFavouritesHint => '喜欢的歌曲 · 点按任意歌曲的爱心';

  @override
  String get playlistsNone => '还没有歌单。点按“新歌单”创建一个。';

  @override
  String playlistsRowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首歌曲',
      zero: '还没有歌曲',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsAndLength(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$_temp0 · $length';
  }

  @override
  String playlistsMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String playlistsHoursMinutes(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String playlistsPlay(String name) {
    return '播放 $name';
  }

  @override
  String playlistsPlaying(String name) {
    return '正在播放“$name”';
  }

  @override
  String playlistsNoSongsIn(String name) {
    return '“$name”中还没有歌曲';
  }

  @override
  String get playlistsOpenMenu => '打开菜单';

  @override
  String get playlistsAddSongs => '添加歌曲';

  @override
  String addSongsTitle(String name) {
    return '添加歌曲到“$name”';
  }

  @override
  String addSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '其中现有$_temp0';
  }

  @override
  String get addSongsSearch => '搜索你的歌曲';

  @override
  String addSongsAlreadyIn(String artist) {
    return '$artist · 已添加';
  }

  @override
  String addSongsNone(String query) {
    return '没有匹配“$query”的歌曲。';
  }

  @override
  String addSongsMore(int shown, int count) {
    return '显示 $count 首歌曲中的 $shown 首。输入文字查找更多。';
  }

  @override
  String addSongsDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '已将$_temp0添加到“$name”';
  }

  @override
  String get addSongsPick => '选择要添加的歌曲';

  @override
  String addSongsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '添加 $count 首歌曲');
    return '$_temp0';
  }

  @override
  String playlistsSongsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '此处有 $count 首歌曲');
    return '$_temp0';
  }

  @override
  String playlistsCountAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$_temp0 · 已添加';
  }

  @override
  String get playlistsRename => '重命名';

  @override
  String get playlistsReorder => '调整顺序';

  @override
  String get playlistsSelectSongs => '选择歌曲';

  @override
  String get playlistsShuffleOptions => '随机播放选项';

  @override
  String get playlistsSortMyOrder => '我的顺序';

  @override
  String get playlistsSortMyOrderHint => '按住歌曲拖动即可更改此顺序';

  @override
  String playlistsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total 首歌曲');
    return '$_temp0中的 $shown 首';
  }

  @override
  String smartShownOfSoFar(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: ' $total 首歌曲');
    return '目前$_temp0中的 $shown 首';
  }

  @override
  String playlistsCountAndLength(String count, String length) {
    return '$count · $length';
  }

  @override
  String get smartNote => '按你设定的规则生成，自动更新。';

  @override
  String get smartNoteAiTags => '按你设定的规则生成。使用 AI 标签（含你的修正），标签变化时自动更新。';

  @override
  String get playlistsExport => '导出';

  @override
  String get playlistsDelete => '删除';

  @override
  String playlistsCreated(String name) {
    return '已创建“$name”';
  }

  @override
  String get playlistsOpen => '打开';

  @override
  String playlistsDeleted(String name) {
    return '已删除歌单“$name”';
  }

  @override
  String playlistsRenamed(String name) {
    return '已重命名为“$name”';
  }

  @override
  String playlistsUndoNameTaken(String name) {
    return '无法撤销。现在另一个歌单叫“$name”。';
  }

  @override
  String playlistsRemoved(String title) {
    return '已移除“$title”';
  }

  @override
  String get playlistsDone => '完成';

  @override
  String get playlistsOrderSaved => '新顺序已保存';

  @override
  String playlistsSortedBy(String sort) {
    return '歌曲按$sort排序';
  }

  @override
  String get playlistsFilterIsOn => '筛选条件已启用';

  @override
  String get playlistsUseMyOrder => '使用我的顺序';

  @override
  String playlistsDragMode(String songs, String name) {
    return '拖动模式。$name 中有 $songs。“完成”在右上角。';
  }

  @override
  String playlistsSongAt(String title, int place, int total) {
    return '$title，第 $place 位，共 $total 位';
  }

  @override
  String playlistsSongPlace(int place, int total) {
    return '第 $place 位，共 $total 位';
  }

  @override
  String get playlistsMoveSongs => '移动歌曲';

  @override
  String get playlistsOrderUp => '上移';

  @override
  String get playlistsOrderDown => '下移';

  @override
  String get playlistsRemoveFromPlaylist => '从歌单中移除';

  @override
  String get playlistsEmptyTitle => '还没有歌曲';

  @override
  String get playlistsEmptyText => '在任意歌曲上使用 ⋮ › 添加到歌单。';

  @override
  String get playlistsGoToSongs => '前往你的歌曲';

  @override
  String get playlistsFavouritesEmptyTitle => '还没有收藏';

  @override
  String get playlistsFavouritesEmptyText => '点按任意歌曲的爱心即可保存在这里。';

  @override
  String get playlistsLoadFailed => '无法加载你的歌单';

  @override
  String get playlistsTryAgain => '重试';

  @override
  String get playlistsNameNewTitle => '新歌单';

  @override
  String get playlistsNameRenameTitle => '重命名歌单';

  @override
  String get playlistsNameNewSubtitle => '新歌单是空的。在任意歌曲上使用 ⋮ › 添加到歌单来添加歌曲。';

  @override
  String playlistsNameWithSongSubtitle(String title) {
    return '“$title”将首先加入。';
  }

  @override
  String get playlistsNameField => '名称';

  @override
  String get playlistsNameEmpty => '请先输入名称。';

  @override
  String playlistsNameTaken(String name) {
    return '你已经有一个叫“$name”的歌单。';
  }

  @override
  String get playlistsCancel => '取消';

  @override
  String get playlistsCreate => '创建';

  @override
  String get playlistsAddTitle => '添加到歌单';

  @override
  String get playlistsAddNewHint => '命名后，这首歌会首先加入';

  @override
  String playlistsRemovedSongsFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '已从“$name”中移除$_temp0';
  }

  @override
  String get smartSectionTitle => '智能歌单';

  @override
  String get smartSectionSubtitle => '按你设定的规则生成。';

  @override
  String get smartNew => '新建智能歌单';

  @override
  String get smartNewHint => '选择规则，如“语言是日语”';

  @override
  String get smartNewHintAiOff => '选择规则，如“评分为 4 星及以上”';

  @override
  String get smartNeedsAi => '需要 AI 功能。该功能已在设置中关闭。';

  @override
  String get smartNeedsAiTitle => '此歌单需要 AI 功能';

  @override
  String smartNewNumbered(int number) {
    return '新智能歌单 $number';
  }

  @override
  String smartCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首歌曲',
      zero: '没有匹配的歌曲',
    );
    return '$_temp0';
  }

  @override
  String smartCardCountSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '目前 $count 首歌曲',
      zero: '目前没有匹配的歌曲',
    );
    return '$_temp0';
  }

  @override
  String get smartRulesJoin => ' · ';

  @override
  String get smartValuesAnd => ' 且 ';

  @override
  String get smartValuesOr => ' 或 ';

  @override
  String smartFieldName(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '风格',
      'mood': '心情',
      'energy': '能量',
      'instrument': '乐器',
      'bpm': '节奏（BPM）',
      'key': '调',
      'vocals': '人声',
      'language': '语言',
      'artist': '艺人',
      'album': '专辑',
      'folder': '文件夹',
      'progression': '和弦进行',
      'year': '发行年份',
      'length': '时长',
      'plays': '播放次数',
      'liked': '收藏',
      'other': '评分',
    });
    return '$_temp0';
  }

  @override
  String smartFieldWord(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '风格',
      'mood': '心情',
      'energy': '能量',
      'instrument': '乐器',
      'bpm': 'BPM',
      'key': '调',
      'vocals': '人声',
      'language': '语言',
      'artist': '艺人',
      'album': '专辑',
      'folder': '文件夹',
      'progression': '和弦进行',
      'year': '年份',
      'length': '时长',
      'plays': '播放次数',
      'liked': '收藏',
      'other': '评分',
    });
    return '$_temp0';
  }

  @override
  String smartOpWord(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'is': '是',
      'isNot': '不是',
      'has': '包含',
      'hasNo': '不含',
      'isIn': '在',
      'isNotIn': '不在',
      'below': '低于',
      'orMore': '不低于',
      'between': '介于',
      'before': '早于',
      'from': '不早于',
      'moreThan': '多于',
      'longerThan': '长于',
      'shorterThan': '短于',
      'other': '少于',
    });
    return '$_temp0';
  }

  @override
  String smartOpChip(String field, String op) {
    return '$field$op';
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
      'style': '如 K-pop 或 Baroque',
      'mood': '放松、快乐、伤感、激烈、派对、原声',
      'energy': '平静、平稳或活力',
      'instrument': '钢琴、合成器、鼓、吉他、小提琴',
      'bpm': '如低于 100，或 120 及以上',
      'key': '如 C 大调',
      'vocals': '有人声或纯音乐',
      'language': '演唱语言，如日语',
      'artist': '一位或多位艺人',
      'album': '一张或多张专辑',
      'folder': '文件所在位置',
      'progression': '如 1-5-6-4 · Axis 进行',
      'year': '如 2015 年起',
      'length': '如短于 5:00',
      'plays': '如超过 10 次',
      'liked': '是否已收藏',
      'other': '如 4 星及以上',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValue(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {'calm': '平静', 'steady': '平稳', 'other': '活力'});
    return '$_temp0';
  }

  @override
  String smartEnergyValueLower(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {'calm': '平静', 'steady': '平稳', 'other': '活力'});
    return '$_temp0';
  }

  @override
  String get smartVocalsYes => '是，有人声';

  @override
  String get smartVocalsNo => '否，纯音乐';

  @override
  String get smartLikedYes => '已收藏';

  @override
  String get smartLikedNo => '未收藏';

  @override
  String get smartYes => '是';

  @override
  String get smartNo => '否';

  @override
  String smartRatingValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 星',
      'fourOrMore': '4 星及以上',
      'threeOrMore': '3 星及以上',
      'twoOrMore': '2 星及以上',
      'rated': '已评分',
      'other': '未评分',
    });
    return '$_temp0';
  }

  @override
  String smartRatingRuleValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 星',
      'fourOrMore': '4 星及以上',
      'threeOrMore': '3 星及以上',
      'twoOrMore': '2 星及以上',
      'rated': '任意',
      'other': '无',
    });
    return '$_temp0';
  }

  @override
  String get smartTopFolder => 'Music（顶层文件夹）';

  @override
  String smartTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 次');
    return '$_temp0';
  }

  @override
  String smartBetweenValue(int from, int to) {
    return '$from 到 $to';
  }

  @override
  String smartOrMoreValue(int number) {
    return '$number 或以上';
  }

  @override
  String smartLengthRange(String from, String to) {
    return '$from 到 $to';
  }

  @override
  String get smartLengthAny => '任意时长';

  @override
  String smartLengthAndMore(String time) {
    return '$time+';
  }

  @override
  String get smartLengthNoShortest => '无最短时长';

  @override
  String get smartLengthNoLongest => '无最长时长';

  @override
  String smartSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours 小时');
    return '$_temp0';
  }

  @override
  String smartSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes 分钟');
    return '$_temp0';
  }

  @override
  String smartSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$seconds 秒');
    return '$_temp0';
  }

  @override
  String get smartEditRules => '编辑规则';

  @override
  String get smartRename => '重命名';

  @override
  String get smartDelete => '删除';

  @override
  String get smartEmptyTitle => '目前没有匹配的歌曲';

  @override
  String get smartEmptyText => '更改规则以纳入更多歌曲。';

  @override
  String get smartAnalysisRunning => '分析仍在进行，稍后可能匹配到更多歌曲。';

  @override
  String get smartBuilderEditTitle => '编辑规则';

  @override
  String get smartAiOffNote => 'AI 功能已关闭，因此无法添加或更改风格、心情、乐器、节奏、调、人声和语言规则。';

  @override
  String get smartRulesHeading => '符合所有规则的歌曲';

  @override
  String get smartAiTag => 'AI 标签';

  @override
  String get smartRuleOff => 'AI 功能关闭时无法更改';

  @override
  String smartChangeRule(String rule) {
    return '更改规则：$rule';
  }

  @override
  String smartRemoveRule(String rule) {
    return '移除规则：$rule';
  }

  @override
  String smartRuleRemoved(String rule) {
    return '已移除“$rule”';
  }

  @override
  String smartNoRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还没有规则，因此全部 $count 首歌曲都符合。添加规则缩小范围。',
      one: '还没有规则，因此这 1 首歌曲符合。添加规则缩小范围。',
      zero: '还没有规则。添加规则来选择歌曲。',
    );
    return '$_temp0';
  }

  @override
  String get smartAddRule => '添加规则';

  @override
  String get smartNone => '0';

  @override
  String smartPreviewMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '首歌曲匹配');
    return '$_temp0';
  }

  @override
  String smartPreviewMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '首歌曲匹配（目前）');
    return '$_temp0';
  }

  @override
  String smartPreviewMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '…还有 $count 首歌曲');
    return '$_temp0';
  }

  @override
  String get smartNoMatchTitle => '没有匹配的歌曲';

  @override
  String get smartNoMatchText => '移除一条规则，或在某条规则中选择更多值。';

  @override
  String get smartNoMusicTitle => '你的音乐库中还没有音乐';

  @override
  String get smartNoMusicText => '应用找到音乐后，符合规则的歌曲会显示在这里。';

  @override
  String get smartNoMatchTextSoFar => '分析仍在进行，稍后可能匹配到更多歌曲。可移除一条规则，或在某条规则中选择更多值。';

  @override
  String get smartSave => '保存';

  @override
  String get smartSaveChanges => '保存更改';

  @override
  String get smartNeedRule => '请先添加至少一条规则';

  @override
  String smartSavedNew(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '已保存“$name” · $_temp0';
  }

  @override
  String smartSaved(String name) {
    return '已保存“$name”';
  }

  @override
  String get smartOpen => '打开';

  @override
  String get smartAddRuleSubtitle => '歌曲必须符合所有规则。';

  @override
  String get smartGroupAi => 'AI 标签';

  @override
  String get smartGroupChords => '来自和弦';

  @override
  String get smartGroupFiles => '你的文件和收听记录';

  @override
  String get smartAiOffGroupNote => 'AI 功能已关闭。请在设置中开启以使用这些规则。';

  @override
  String get smartFieldInUse => '使用中 · 点按更改';

  @override
  String get smartFieldOffAi => 'AI 功能关闭时不可用';

  @override
  String get smartFromFiles => '来自你的音乐文件。';

  @override
  String smartHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'mood': '一首歌可以有多种心情，如快乐和派对。',
      'energy': '根据舞曲性和心情得出，范围从平静到活力。',
      'language': '演唱语言。仅在 AI 有把握时显示。',
      'folder': '子文件夹中的歌曲也计入。',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String smartHintBpm(int mediumFrom, int fastFrom) {
    return '每分钟节拍数。低于 $mediumFrom 为慢，$fastFrom 及以上为快。';
  }

  @override
  String smartYearHint(int withYear, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首歌曲中有 $withYear 首的标签带年份。其余永远不会匹配。',
      one: '1 首歌曲中有 $withYear 首的标签带年份。其余永远不会匹配。',
    );
    return '$_temp0';
  }

  @override
  String get smartNoPlays => '还没有播放记录。从你第一次播放开始计算。';

  @override
  String smartSearchValues(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '搜索风格',
      'key': '搜索调',
      'language': '搜索语言',
      'artist': '搜索艺人',
      'album': '搜索专辑',
      'other': '搜索文件夹',
    });
    return '$_temp0';
  }

  @override
  String smartMoreValues(int count) {
    return '还有 $count 项。输入文字查找。';
  }

  @override
  String smartNoValues(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'ai': '你的歌曲中还未检测到任何项。',
      'other': '你的歌曲中还没有任何项。',
    });
    return '$_temp0';
  }

  @override
  String smartNothingCalled(String query) {
    return '没有叫“$query”的项。';
  }

  @override
  String smartValueSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$_temp0';
  }

  @override
  String smartValueGroupSongs(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$group · $_temp0';
  }

  @override
  String smartNumberLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'bpm': 'BPM', 'plays': '次数', 'other': '年份'});
    return '$_temp0';
  }

  @override
  String get smartFrom => '从';

  @override
  String get smartTo => '到';

  @override
  String get smartAnd => '和';

  @override
  String smartLiveMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '首歌曲符合此规则');
    return '$_temp0';
  }

  @override
  String smartLiveMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '首歌曲符合此规则（目前）');
    return '$_temp0';
  }

  @override
  String get smartPickOneToCount => '至少选择一项即可查看匹配的歌曲数';

  @override
  String get smartPickNumberToCount => '选择一个数字即可查看匹配的歌曲数';

  @override
  String get smartPickLengthToCount => '移动滑块即可查看匹配的歌曲数';

  @override
  String get smartCancel => '取消';

  @override
  String get smartAddRuleButton => '添加规则';

  @override
  String get smartDone => '完成';

  @override
  String get smartSongsWith => '歌曲需符合';

  @override
  String get smartAnyOfThese => '任一所选项';

  @override
  String get smartAllOfThese => '全部所选项';

  @override
  String get smartHowItMatches => '匹配方式';

  @override
  String get exportPlaylistTitle => '导出歌单';

  @override
  String get exportAllTitle => '导出全部歌单';

  @override
  String exportPlaylistSubtitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '“$name” · $_temp0';
  }

  @override
  String exportAllSubtitle(int playlistCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount 个歌单',
    );
    String _temp1 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount 首歌曲');
    return '$_temp0，$_temp1。每个歌单一个文件。';
  }

  @override
  String get exportWhoOpens => '由谁打开此文件？';

  @override
  String get exportForPhone => '供本机其他应用使用';

  @override
  String get exportForPhoneHint => '列出每首歌在手机上的完整位置';

  @override
  String get exportForComputer => '供电脑使用';

  @override
  String get exportForComputerHint => '把整个 Music 文件夹复制过去后即可使用';

  @override
  String get exportFileLooks => '文件内容预览';

  @override
  String get exportFirstFile => '第一个文件';

  @override
  String exportMoreSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '…还有$_temp0';
  }

  @override
  String get exportFileNameSeparator => ' · ';

  @override
  String get exportSaveTo => '保存到';

  @override
  String get exportChange => '更改';

  @override
  String exportChangeFolder(String folder) {
    return '更改文件夹，当前为 $folder';
  }

  @override
  String get exportUtf8Note => '保存为 M3U8 文本，日语和韩语歌名不会出错。';

  @override
  String get exportShare => '分享';

  @override
  String get exportSave => '保存';

  @override
  String exportSaved(String name, int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '已将“$name”（$_temp0）导出到 $folder';
  }

  @override
  String exportSavedAll(int playlistCount, int songCount, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: ' $playlistCount 个歌单',
    );
    String _temp1 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount 首歌曲');
    return '已将$_temp0（$_temp1）导出到 $folder';
  }

  @override
  String get exportFailed => '无法保存文件。请重试。';

  @override
  String get exportLoadFailed => '无法加载要导出的歌曲。';

  @override
  String get exportNothing => '没有可导出的歌曲。';

  @override
  String get exportFallbackFileName => '歌单';

  @override
  String exportSnapshotNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '保存当前包含的$_temp0。文件之后不会变化。';
  }

  @override
  String get exportSnapshotNoteAll => '智能歌单保存当前包含的歌曲。文件之后不会变化。';

  @override
  String exportChoiceTitle(String name) {
    return '导出“$name”';
  }

  @override
  String exportChoiceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$_temp0。你想保存什么？';
  }

  @override
  String get exportChoiceFile => '仅歌单文件';

  @override
  String get exportChoiceFileHint => '一个很小的 .m3u8 文件。歌曲保留在原处。';

  @override
  String get exportChoiceZip => '歌单和其中的歌曲';

  @override
  String exportChoiceZipHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 个歌曲文件');
    return '一个 .zip，包含歌单文件和$_temp0';
  }

  @override
  String exportChoiceZipHintSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 个歌曲文件');
    return '一个 .zip，包含歌单文件和$_temp0 · $size';
  }

  @override
  String exportChoiceSnapshot(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '保存当前包含的$_temp0。';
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
    return '保存“$file”';
  }

  @override
  String exportZipSubtitle(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个文件');
    return '$_temp0 · $size';
  }

  @override
  String get exportZipInside => '.zip 内容';

  @override
  String exportZipMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 个歌曲文件');
    return '…还有$_temp0';
  }

  @override
  String get exportZipNote => '歌单文件指向同一位置的歌曲，因此 .zip 解压到哪里都能使用。';

  @override
  String get exportZipDownload => 'Download';

  @override
  String get exportCancel => '取消';

  @override
  String exportZipSaving(String done, String total) {
    return '正在保存… $done / $total';
  }

  @override
  String exportZipSaved(String file, String folder) {
    return '已将“$file”保存到 $folder';
  }

  @override
  String get exportZipStopped => '导出已停止。未保存任何内容。';

  @override
  String exportZipLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个歌曲文件无法读取，因此未包含在内。',
    );
    return '$_temp0';
  }

  @override
  String exportZipNoSpace(String size) {
    return '空间不足，需要 $size。未保存任何内容。';
  }

  @override
  String exportZipTooLarge(String size) {
    return '此存储空间无法容纳 $size 的文件。未保存任何内容。';
  }

  @override
  String exportZipSongUnreadable(String file) {
    return '无法读取“$file”。未保存任何内容。';
  }

  @override
  String get exportZipFolderGone => '无法保存到此文件夹。未保存任何内容。';

  @override
  String get exportZipFailed => '无法保存 .zip。未保存任何内容。';

  @override
  String exportZipInterrupted(String file) {
    return '应用在保存“$file”完成前已关闭。请重新导出。';
  }

  @override
  String get searchFieldLabel => '搜索歌曲、艺人、专辑、歌单和歌词';

  @override
  String get searchFieldHint => '歌曲、艺人、专辑、歌词';

  @override
  String get searchClearField => '清除搜索内容';

  @override
  String get searchRecent => '最近搜索';

  @override
  String get searchClear => '清除';

  @override
  String get searchRecentEmpty => '你的搜索记录会显示在这里，只保存在这部手机上。';

  @override
  String searchRemoveRecent(String query) {
    return '从最近搜索中移除 $query';
  }

  @override
  String get searchRecentCleared => '已清除最近搜索';

  @override
  String get searchBrowseBy => '浏览方式';

  @override
  String get searchBrowseStyles => '风格';

  @override
  String get searchBrowseLanguages => '演唱语言';

  @override
  String searchChipLabel(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$label，$_temp0';
  }

  @override
  String get searchGroupSongs => '歌曲';

  @override
  String get searchGroupArtists => '艺人';

  @override
  String get searchGroupAlbums => '专辑';

  @override
  String get searchGroupPlaylists => '歌单';

  @override
  String get searchSeeAll => '查看全部';

  @override
  String get searchShowLess => '收起';

  @override
  String searchArtistAndAlbum(String artist, String album) {
    return '$artist · $album';
  }

  @override
  String searchNoResults(String query) {
    return '没有“$query”的结果';
  }

  @override
  String get searchNoResultsHint => '检查拼写，或试试更少的词、艺人名或一句歌词。';

  @override
  String get searchClearSearch => '清除搜索内容';

  @override
  String get searchLoadFailed => '无法加载用于搜索的音乐库';

  @override
  String searchArtistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '艺人 · $_temp0';
  }

  @override
  String searchAlbumRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '专辑 · $_temp0';
  }

  @override
  String searchFavouritesRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首歌曲',
      zero: '你点过爱心的歌曲',
    );
    return '歌单 · $_temp0';
  }

  @override
  String searchPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首歌曲',
      zero: '还没有歌曲',
    );
    return '歌单 · $_temp0';
  }

  @override
  String searchSmartPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '智能歌单 · $_temp0';
  }

  @override
  String searchSoundMixRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '听感合辑 · $_temp0';
  }

  @override
  String get searchBrowseNoteAnalysing => '数量只包含目前已分析的歌曲。';

  @override
  String get searchBrowseHoldHint => '长按语言可将其隐藏。';

  @override
  String searchHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲仍保留');
    return '已隐藏“$label”。它的$_temp0。';
  }

  @override
  String get searchVocals => '有人声';

  @override
  String get searchInstrumental => '纯音乐';

  @override
  String get searchClearBlocks => '全部清除';

  @override
  String searchJoin(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {'and': '且', 'other': '或'});
    return '$_temp0';
  }

  @override
  String searchJoinLabel(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {'and': '以“且”连接。改为“或”', 'other': '以“或”连接。改为“且”'});
    return '$_temp0';
  }

  @override
  String searchBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': '风格',
      'language': '语言',
      'voice': '人声',
      'mood': '心情',
      'other': '乐器',
    });
    return '$_temp0';
  }

  @override
  String searchRemoveBlock(String label, String kind) {
    return '从搜索中移除 $label（$kind）';
  }

  @override
  String searchPhraseLanguage(String language) {
    return '用$language演唱';
  }

  @override
  String get searchPhraseVocals => '有人声';

  @override
  String get searchPhraseInstrumental => '纯音乐';

  @override
  String searchPhraseMood(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': '放松',
      'happy': '快乐',
      'sad': '伤感',
      'aggressive': '激烈',
      'party': '适合派对',
      'other': '原声',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseMoodFeel(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': '放松的感觉',
      'happy': '快乐的感觉',
      'sad': '伤感的感觉',
      'aggressive': '激烈的感觉',
      'party': '派对的感觉',
      'other': '原声的感觉',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseWithFeel(String feel) {
    return '带有$feel';
  }

  @override
  String searchPhraseInstrument(String instrument) {
    return '带$instrument';
  }

  @override
  String searchWordsOr(String left, String right) {
    return '$left或$right';
  }

  @override
  String searchWordsAnd(String left, String right) {
    return '$left且$right';
  }

  @override
  String searchWordsGroup(String words) {
    return '（$words）';
  }

  @override
  String searchWordsEitherThenAll(String either, String rest) {
    return '$either，且$rest';
  }

  @override
  String searchSentenceThatAre(String words) {
    return '符合“$words”的歌曲';
  }

  @override
  String searchSentence(String words) {
    return '歌曲：$words';
  }

  @override
  String searchSentenceWithText(String sentence, String text) {
    return '$sentence，并匹配“$text”';
  }

  @override
  String searchSentenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '· $_temp0';
  }

  @override
  String searchPlayingFromText(String text) {
    return '搜索“$text”';
  }

  @override
  String searchPlayingFromBlocks(String blocks) {
    return '搜索：$blocks';
  }

  @override
  String searchPlayingFromTextAndBlocks(String text, String blocks) {
    return '搜索“$text” · $blocks';
  }

  @override
  String searchOpenLabelPage(String label) {
    return '打开 $label 页面';
  }

  @override
  String get searchAddToSearch => '添加到搜索：';

  @override
  String searchSuggestionMeta(String kind, int count) {
    return '· $kind · $count';
  }

  @override
  String searchSuggestionLabel(String label, String kind, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '将 $label（$kind，$_temp0）添加到搜索';
  }

  @override
  String searchBlocksNoMatch(String blocks) {
    return '没有匹配 $blocks 的歌曲';
  }

  @override
  String searchBlocksNoMatchWithText(String blocks, String text) {
    return '没有同时匹配 $blocks 和“$text”的歌曲';
  }

  @override
  String get searchBlocksNoMatchHintMany => '移除上方某个条件，或用“或”连接它们。';

  @override
  String get searchBlocksNoMatchHintOne => '换个词试试，或移除上方的条件。';

  @override
  String get searchSwitchToOr => '改为“或”';

  @override
  String searchFilterName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'voice': '人声',
      'style': '风格',
      'language': '语言',
      'mood': '心情',
      'other': '乐器',
    });
    return '$_temp0';
  }

  @override
  String searchFilterPicked(String name, int count) {
    return '$name，已选 $count 项';
  }

  @override
  String get searchPickerFindStyle => '查找风格';

  @override
  String get searchPickerFindInstrument => '查找乐器';

  @override
  String get searchPickerHint => '点按添加。点按已选项可移除。';

  @override
  String get searchPickerFieldLabel => '查找要添加的标签';

  @override
  String searchPickerStylesCapped(int shown, int total) {
    return '显示 $total 种风格中最多的 $shown 种。输入文字查找其余风格。';
  }

  @override
  String get searchPickerKeepTyping => '继续输入可查看更多。';

  @override
  String searchPickerNone(String query) {
    return '没有以“$query”开头的标签';
  }

  @override
  String get searchPickerNoneHint => '这里只列出你的歌曲拥有的标签。';

  @override
  String get searchPickerNotAnalysed => '歌曲分析完成后，标签会显示在这里。';

  @override
  String searchPickerShowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '显示$_temp0';
  }

  @override
  String get searchPickerDone => '完成';

  @override
  String get nowPlayingPlayingFrom => '播放来源';

  @override
  String get nowPlayingClose => '关闭正在播放';

  @override
  String get nowPlayingNothing => '当前没有播放内容';

  @override
  String get nowPlayingAddFavourite => '添加到收藏';

  @override
  String get nowPlayingRemoveFavourite => '从收藏中移除';

  @override
  String get nowPlayingAddedToFavourites => '已添加到收藏';

  @override
  String get nowPlayingRemovedFromFavourites => '已从收藏中移除';

  @override
  String get nowPlayingRepeatOff => '循环已关闭';

  @override
  String get nowPlayingRepeatAll => '列表循环';

  @override
  String get nowPlayingRepeatOne => '单曲循环';

  @override
  String get aiTagOpenHint => '打开歌曲信息';

  @override
  String get nowPlayingSeek => '歌曲播放位置';

  @override
  String nowPlayingSeekValue(String position, String duration) {
    return '$position / $duration';
  }

  @override
  String get nowPlayingMoreLikeThis => '相似歌曲';

  @override
  String get nowPlayingSongInfo => '歌曲信息';

  @override
  String get nowPlayingQueue => '播放队列';

  @override
  String nowPlayingMoreLikeSubtitle(String title) {
    return '音乐库中与 $title 听感相近的歌曲。';
  }

  @override
  String get nowPlayingVeryClose => '非常接近';

  @override
  String get nowPlayingCloseMatch => '比较接近';

  @override
  String get nowPlayingLooselySimilar => '略有相似';

  @override
  String get nowPlayingMoreLikeNone => '音乐库中暂时没有其他与这首听感相近的歌曲。';

  @override
  String get nowPlayingMoreLikeError => '无法查找与这首相似的歌曲。请稍后重试。';

  @override
  String get nowPlayingPlayTheseNext => '接下来播放这些';

  @override
  String nowPlayingUpNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '即将播放：$_temp0，听感与这首相似';
  }

  @override
  String nowPlayingPlaySong(String title) {
    return '播放 $title';
  }

  @override
  String nowPlayingSongInfoSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get nowPlayingRatingLabel => '你的评分 · 可选';

  @override
  String nowPlayingRateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(stars, locale: localeName, other: '$stars 星');
    return '$_temp0';
  }

  @override
  String get nowPlayingRatingNote => '你可以在歌单中按评分筛选。';

  @override
  String get nowPlayingRatingNoteRated => '再次点按同一颗星可清除。你可以在歌单中按评分筛选。';

  @override
  String get nowPlayingTagsLabel => '标签';

  @override
  String get nowPlayingNotAnalysed => '尚未分析';

  @override
  String get nowPlayingCantAnalyse => '无法分析';

  @override
  String get nowPlayingStyleLabel => '风格';

  @override
  String get nowPlayingVoiceLabel => '人声';

  @override
  String get nowPlayingLanguageLabel => '语言';

  @override
  String get nowPlayingTempoLabel => '节奏';

  @override
  String get nowPlayingKeyLabel => '调';

  @override
  String get nowPlayingMoodLabel => '心情';

  @override
  String get nowPlayingEnergyLabel => '能量';

  @override
  String get nowPlayingHintSure => '比较确定';

  @override
  String get nowPlayingHintMaybe => '不太确定，粗略推测';

  @override
  String get nowPlayingHintUnsure => '把握太低，无法判定';

  @override
  String get nowPlayingFixedByYou => '已由你修正';

  @override
  String get nowPlayingVocals => '有人声';

  @override
  String get nowPlayingInstrumental => '纯音乐';

  @override
  String get nowPlayingLanguageUnsure => '不确定';

  @override
  String nowPlayingLanguageMaybe(String language) {
    return '可能是$language，把握太低，不予显示';
  }

  @override
  String get nowPlayingNoSinging => '无人声';

  @override
  String nowPlayingTempo(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {'slow': '慢', 'medium': '中速', 'other': '快'});
    return '$bpm BPM（$_temp0）';
  }

  @override
  String get nowPlayingEnergyCalm => '平静';

  @override
  String get nowPlayingEnergyEnergetic => '活力';

  @override
  String get nowPlayingFile => '文件';

  @override
  String get nowPlayingLength => '时长';

  @override
  String get nowPlayingMenuLabel => '更多选项';

  @override
  String get nowPlayingAdd => '添加';

  @override
  String get nowPlayingAddLabel => '添加到歌单';

  @override
  String get sleepTimerTitle => '睡眠定时器';

  @override
  String get sleepTimerMenuOn => '睡眠定时器 · 已开启';

  @override
  String get sleepTimerSubtitle => '音乐淡出后停止。';

  @override
  String sleepTimerMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes 分钟');
    return '$_temp0';
  }

  @override
  String get sleepTimerOneHour => '1 小时';

  @override
  String get sleepTimerEndOfSong => '本首歌结束时';

  @override
  String get sleepTimerTurnOff => '关闭定时器';

  @override
  String sleepTimerStopsIn(String time) {
    return '音乐将在 $time后停止';
  }

  @override
  String get sleepTimerStopsAfterSong => '这首歌结束后音乐停止';

  @override
  String get sleepTimerCancel => '取消';

  @override
  String get sleepTimerOff => '睡眠定时器已关闭';

  @override
  String libraryJoined(String first, String second) {
    return '$first · $second';
  }

  @override
  String libraryChipCount(String label, int count) {
    return '$label  $count';
  }

  @override
  String get queueTitle => '播放队列';

  @override
  String get queueClose => '关闭播放队列';

  @override
  String get queueNowPlaying => '正在播放';

  @override
  String queuePlayingFrom(String listName) {
    return '播放来源：$listName';
  }

  @override
  String get queueAddedByYou => '由你添加';

  @override
  String queueAddedByYouCount(String songs) {
    return '$songs · 下一首播放';
  }

  @override
  String get queueUpNext => '即将播放';

  @override
  String queueThenFrom(String listName) {
    return '之后播放 $listName';
  }

  @override
  String queueMoreSongs(int hidden) {
    String _temp0 = intl.Intl.pluralLogic(hidden, locale: localeName, other: '还有 $hidden 首歌曲');
    return '$_temp0';
  }

  @override
  String queueShowMore(int count) {
    return '再显示 $count 首';
  }

  @override
  String get queuePlayNext => '下一首播放';

  @override
  String get queueRemove => '移除';

  @override
  String queueRemoved(String title) {
    return '已移除“$title”';
  }

  @override
  String queuePlaysNext(String title) {
    return '下一首播放“$title”';
  }

  @override
  String queuePlaysNextCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '接下来播放 $count 首歌曲');
    return '$_temp0';
  }

  @override
  String queueDragHandle(String title) {
    return '调整 $title 的顺序。长按并拖动可移动。';
  }

  @override
  String get queueEmptyTitle => '后面没有歌曲了';

  @override
  String get queueEmptyMessage => '这首歌结束后音乐停止。';

  @override
  String get queuePlayMoreLikeThis => '播放更多类似歌曲';

  @override
  String queueHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '此歌曲之前还有 $count 首');
    return '$_temp0';
  }

  @override
  String get queueNoHistory => '此歌曲之前没有歌曲';

  @override
  String queueHistoryShowingLast(int shown, int total) {
    return '显示最后 $shown 首，共 $total 首';
  }

  @override
  String queuePlaySong(String title) {
    return '播放 $title';
  }

  @override
  String get queueClear => '清除';

  @override
  String queueCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '已清除你添加的 $count 首歌曲');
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
    String _temp0 = intl.Intl.selectLogic(word, {'calm': '平静', 'steady': '平稳', 'other': '活力'});
    return '$_temp0';
  }

  @override
  String tagFixTitle(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '风格不对？',
      'language': '语言不对？',
      'vocals': '有人声还是纯音乐？',
      'bpm': '节奏不对？',
      'longFile': '串烧还是单曲？',
      'other': '调不对？',
    });
    return '$_temp0';
  }

  @override
  String tagFixSongLine(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get tagFixBackToSongInfo => '返回歌曲信息';

  @override
  String get aiTagMix => '多首歌曲串烧';

  @override
  String aiTagMixStyle(String style) {
    return '串烧 · $style';
  }

  @override
  String get songInfoLongFileLabel => '长文件';

  @override
  String get songInfoLongFileMix => '多首歌曲串烧';

  @override
  String get songInfoLongFileMixHint => '节奏和调随歌曲变化';

  @override
  String get songInfoLongFileOnePiece => '单首作品';

  @override
  String get songInfoLongFileOnePieceHint => '一首歌，有自己的节奏和调';

  @override
  String songInfoAppSaid(String value) {
    return '应用的判断：$value';
  }

  @override
  String get songInfoMixValue => '串烧';

  @override
  String get songInfoMixChanges => '随歌曲变化';

  @override
  String get songInfoMixBlend => '整段串烧的综合结果';

  @override
  String get songInfoMixBlendRough => '整段串烧的综合结果，粗略推测';

  @override
  String get songInfoMixLanguage => '来自串烧中的某一段';

  @override
  String get tagFixAppGuessed => '应用推测';

  @override
  String tagFixLongMixNote(int minutes, String word) {
    return '时长超过 $minutes 分钟，且名称中有“$word”。';
  }

  @override
  String tagFixLongOnePieceNote(int minutes) {
    return '时长超过 $minutes 分钟，但名称中没有“mix”之类的词。';
  }

  @override
  String get tagFixThisIsMix => '这是串烧';

  @override
  String get tagFixThisIsMixDetail => '一个文件里有多首歌曲。节奏和调显示为“串烧”，且不参与节奏和调的筛选。';

  @override
  String get tagFixThisIsOnePiece => '这是单首作品';

  @override
  String get tagFixThisIsOnePieceDetail => '一首较长的歌曲或乐曲。显示它自己的节奏和调。';

  @override
  String get tagFixMarkedMix => '已标记为串烧';

  @override
  String get tagFixMarkedOnePiece => '已标记为单首作品';

  @override
  String get tagFixBackToApp => '恢复应用的推测';

  @override
  String get tagFixMixGuess => '串烧（随歌曲变化）';

  @override
  String tagFixMixHeardTempo(int minutes, int bpm) {
    return '在中间 $minutes 分钟里，它听到的是 $bpm BPM。';
  }

  @override
  String tagFixMixHeardKey(int minutes, String key) {
    return '在中间 $minutes 分钟里，它听到的是 $key。';
  }

  @override
  String get tagFixAiGuessed => 'AI 推测';

  @override
  String get tagFixPickRight => '选择正确答案';

  @override
  String tagFixStyleGuessNote(int percent) {
    return '歌曲会归入每个达到 $percent% 的推测结果。';
  }

  @override
  String tagFixPercent(int percent) {
    return '$percent%';
  }

  @override
  String tagFixLanguageSure(int percent) {
    return '$percent% 把握';
  }

  @override
  String tagFixLanguageTooUnsure(int percent) {
    return '$percent% 把握，太低不予显示';
  }

  @override
  String get tagFixNoSinging => '无人声';

  @override
  String get tagFixUnknown => '未知';

  @override
  String get tagFixHasSinging => '有人声';

  @override
  String get tagFixInstrumental => '纯音乐';

  @override
  String tagFixTempoGuess(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {'slow': '慢', 'medium': '中速', 'other': '快'});
    return '节奏 $bpm BPM（$_temp0）';
  }

  @override
  String tagFixKeyGuess(String key) {
    return '调：$key';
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
    String _temp0 = intl.Intl.selectLogic(scale, {'major': '大调', 'other': '小调'});
    return '$note $_temp0';
  }

  @override
  String tagFixSearchHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'style': '输入风格，如 K-pop', 'other': '输入语言，如韩语'});
    return '$_temp0';
  }

  @override
  String tagFixSearchLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'style': '搜索风格', 'other': '搜索语言'});
    return '$_temp0';
  }

  @override
  String tagFixAiGuessPercent(int percent) {
    return 'AI 推测，$percent%';
  }

  @override
  String get tagFixTheAisGuess => 'AI 的推测';

  @override
  String get tagFixTheAppsGuess => '应用的推测';

  @override
  String get tagFixKeepTyping => '继续输入可查看更多。';

  @override
  String tagFixNoMatch(String field, String typed) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '没有以“$typed”开头的项。AI 只认识固定列表中的风格。',
      'other': '没有以“$typed”开头的项。AI 只认识固定列表中的语言。',
    });
    return '$_temp0';
  }

  @override
  String get tagFixNoSingingChoice => '没有人声';

  @override
  String get tagFixNoSingingChoiceDetail => '标记为纯音乐并移除语言';

  @override
  String tagFixAlsoRemovesLanguage(String language) {
    return '同时移除语言（$language）';
  }

  @override
  String get tagFixTempoSlower => '降低 1 BPM';

  @override
  String get tagFixTempoFaster => '提高 1 BPM';

  @override
  String get tagFixTempoField => '节奏（BPM）';

  @override
  String get tagFixBpm => 'BPM';

  @override
  String get tagFixTempoHelp => '节奏推测值常常是实际速度的一半或两倍。';

  @override
  String tagFixHalfTempo(int bpm) {
    return '减半：$bpm BPM';
  }

  @override
  String tagFixDoubleTempo(int bpm) {
    return '加倍：$bpm BPM';
  }

  @override
  String get tagFixSaveTempo => '保存节奏';

  @override
  String get tagFixSaveKey => '保存调';

  @override
  String get tagFixKeyNote => '主音';

  @override
  String tagFixScale(String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': '大调', 'other': '小调'});
    return '$_temp0';
  }

  @override
  String get tagFixNone => '都不是 / 不标记';

  @override
  String tagFixNoneDetail(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '歌曲不归入任何风格',
      'language': '不显示语言',
      'vocals': '不显示人声',
      'bpm': '不显示节奏',
      'other': '不显示调',
    });
    return '$_temp0';
  }

  @override
  String get tagFixStaysInApp => '你的修正只保存在此应用中，不会写入音乐文件。';

  @override
  String tagFixStyleSet(String style) {
    return '风格已设为$style';
  }

  @override
  String tagFixLanguageSet(String language) {
    return '语言已设为$language';
  }

  @override
  String tagFixMoodSet(String mood) {
    return '心情已设为$mood';
  }

  @override
  String tagFixTempoSet(int bpm) {
    return '节奏已设为 $bpm BPM';
  }

  @override
  String tagFixKeySet(String key) {
    return '调已设为 $key';
  }

  @override
  String tagFixTagRemoved(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': '风格标签已移除',
      'language': '语言已移除',
      'vocals': '人声标签已移除',
      'bpm': '节奏标签已移除',
      'other': '调标签已移除',
    });
    return '$_temp0';
  }

  @override
  String get tagFixMarkedInstrumental => '已标记为纯音乐';

  @override
  String get tagFixMarkedInstrumentalLanguageToo => '已标记为纯音乐。语言也已移除。';

  @override
  String get tagFixMarkedSinging => '已标记为有人声';

  @override
  String tagFixAiSaid(String value) {
    return 'AI 的判断：$value';
  }

  @override
  String get tagFixBackToAi => '恢复 AI 的推测';

  @override
  String get tagFixLoadError => '无法加载这首歌的标签。';

  @override
  String get tagFixSimilarTitle => '相似歌曲也一起修正？';

  @override
  String tagFixSimilarLanguage(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '与这首听感相似的 $count 首歌曲也标记为$language。将从中移除$language。',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarVoice(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '与这首听感相似的 $count 首歌曲也标记为$language。它们会被标记为纯音乐，并移除$language。',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarStyle(int count, String style) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '与这首听感相似且在同一文件夹的 $count 首歌曲也标记为$style。它们的风格标签将被移除。',
    );
    return '$_temp0';
  }

  @override
  String tagFixTaggedLanguage(String language, int percent) {
    return '标记为$language，$percent% 把握';
  }

  @override
  String tagFixTaggedStyle(String style) {
    return '标记为$style';
  }

  @override
  String get tagFixSimilarNote => '仅根据歌曲听感给出建议。取消勾选本来就正确的歌曲。';

  @override
  String get tagFixNotNow => '暂时不用';

  @override
  String tagFixFixSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '修正 $count 首歌曲',
      zero: '不修正',
    );
    return '$_temp0';
  }

  @override
  String tagFixFixedMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '又修正了 $count 首歌曲');
    return '$_temp0';
  }

  @override
  String get queueAddedByYouBadge => '由你添加';

  @override
  String get languageEn => '英语';

  @override
  String get languageZh => '中文';

  @override
  String get languageDe => '德语';

  @override
  String get languageEs => '西班牙语';

  @override
  String get languageRu => '俄语';

  @override
  String get languageKo => '韩语';

  @override
  String get languageFr => '法语';

  @override
  String get languageJa => '日语';

  @override
  String get languagePt => '葡萄牙语';

  @override
  String get languageTr => '土耳其语';

  @override
  String get languagePl => '波兰语';

  @override
  String get languageCa => '加泰罗尼亚语';

  @override
  String get languageNl => '荷兰语';

  @override
  String get languageAr => '阿拉伯语';

  @override
  String get languageSv => '瑞典语';

  @override
  String get languageIt => '意大利语';

  @override
  String get languageId => '印度尼西亚语';

  @override
  String get languageHi => '印地语';

  @override
  String get languageFi => '芬兰语';

  @override
  String get languageVi => '越南语';

  @override
  String get languageHe => '希伯来语';

  @override
  String get languageUk => '乌克兰语';

  @override
  String get languageEl => '希腊语';

  @override
  String get languageMs => '马来语';

  @override
  String get languageCs => '捷克语';

  @override
  String get languageRo => '罗马尼亚语';

  @override
  String get languageDa => '丹麦语';

  @override
  String get languageHu => '匈牙利语';

  @override
  String get languageTa => '泰米尔语';

  @override
  String get languageNo => '挪威语';

  @override
  String get languageTh => '泰语';

  @override
  String get languageUr => '乌尔都语';

  @override
  String get languageHr => '克罗地亚语';

  @override
  String get languageBg => '保加利亚语';

  @override
  String get languageLt => '立陶宛语';

  @override
  String get languageLa => '拉丁语';

  @override
  String get languageMi => '毛利语';

  @override
  String get languageMl => '马拉雅拉姆语';

  @override
  String get languageCy => '威尔士语';

  @override
  String get languageSk => '斯洛伐克语';

  @override
  String get languageTe => '泰卢固语';

  @override
  String get languageFa => '波斯语';

  @override
  String get languageLv => '拉脱维亚语';

  @override
  String get languageBn => '孟加拉语';

  @override
  String get languageSr => '塞尔维亚语';

  @override
  String get languageAz => '阿塞拜疆语';

  @override
  String get languageSl => '斯洛文尼亚语';

  @override
  String get languageKn => '卡纳达语';

  @override
  String get languageEt => '爱沙尼亚语';

  @override
  String get languageMk => '马其顿语';

  @override
  String get languageBr => '布列塔尼语';

  @override
  String get languageEu => '巴斯克语';

  @override
  String get languageIs => '冰岛语';

  @override
  String get languageHy => '亚美尼亚语';

  @override
  String get languageNe => '尼泊尔语';

  @override
  String get languageMn => '蒙古语';

  @override
  String get languageBs => '波斯尼亚语';

  @override
  String get languageKk => '哈萨克语';

  @override
  String get languageSq => '阿尔巴尼亚语';

  @override
  String get languageSw => '斯瓦希里语';

  @override
  String get languageGl => '加利西亚语';

  @override
  String get languageMr => '马拉地语';

  @override
  String get languagePa => '旁遮普语';

  @override
  String get languageSi => '僧伽罗语';

  @override
  String get languageKm => '高棉语';

  @override
  String get languageSn => '绍纳语';

  @override
  String get languageYo => '约鲁巴语';

  @override
  String get languageSo => '索马里语';

  @override
  String get languageAf => '南非荷兰语';

  @override
  String get languageOc => '奥克语';

  @override
  String get languageKa => '格鲁吉亚语';

  @override
  String get languageBe => '白俄罗斯语';

  @override
  String get languageTg => '塔吉克语';

  @override
  String get languageSd => '信德语';

  @override
  String get languageGu => '古吉拉特语';

  @override
  String get languageAm => '阿姆哈拉语';

  @override
  String get languageYi => '意第绪语';

  @override
  String get languageLo => '老挝语';

  @override
  String get languageUz => '乌兹别克语';

  @override
  String get languageFo => '法罗语';

  @override
  String get languageHt => '海地克里奥尔语';

  @override
  String get languagePs => '普什图语';

  @override
  String get languageTk => '土库曼语';

  @override
  String get languageNn => '新挪威语';

  @override
  String get languageMt => '马耳他语';

  @override
  String get languageSa => '梵语';

  @override
  String get languageLb => '卢森堡语';

  @override
  String get languageMy => '缅甸语';

  @override
  String get languageBo => '藏语';

  @override
  String get languageTl => '他加禄语';

  @override
  String get languageMg => '马达加斯加语';

  @override
  String get languageAs => '阿萨姆语';

  @override
  String get languageTt => '鞑靼语';

  @override
  String get languageHaw => '夏威夷语';

  @override
  String get languageLn => '林加拉语';

  @override
  String get languageHa => '豪萨语';

  @override
  String get languageBa => '巴什基尔语';

  @override
  String get languageJw => '爪哇语';

  @override
  String get languageSu => '巽他语';

  @override
  String get languageYue => '粤语';

  @override
  String languageCodeFallback(String code) {
    return '语言代码 $code';
  }

  @override
  String instrumentTagName(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': '钢琴',
      'synth': '合成器',
      'drums': '鼓',
      'guitar': '吉他',
      'other': '小提琴',
    });
    return '$_temp0';
  }

  @override
  String instrumentTagNameLower(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': '钢琴',
      'synth': '合成器',
      'drums': '鼓',
      'guitar': '吉他',
      'other': '小提琴',
    });
    return '$_temp0';
  }

  @override
  String instrumentNoTag(String instrument) {
    return '无$instrument';
  }

  @override
  String tagKindName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': '风格',
      'language': '语言',
      'mood': '心情',
      'other': '乐器',
    });
    return '$_temp0';
  }

  @override
  String get appSongInfoWrong => '有误？';

  @override
  String get appSongInfoChange => '更改';

  @override
  String get shuffleTitle => '随机播放';

  @override
  String get shuffleScopeWholeLibrary => '整个音乐库';

  @override
  String get shuffleKindOff => '关闭';

  @override
  String get shuffleKindOffDetail => '按列表顺序播放';

  @override
  String get shuffleKindRandom => '随机播放';

  @override
  String get shuffleKindRandomDetail => '随机顺序';

  @override
  String get shuffleKindSimilarity => '按相似度随机播放';

  @override
  String get shuffleKindSimilarityDetail => '下一首总是和上一首听感相近。匹配方式与“相似歌曲”相同。';

  @override
  String shuffleButtonTooltip(String kind) {
    return '随机播放：$kind';
  }

  @override
  String get onboardingWelcomeBody => '一款播放你自有歌曲的免费播放器。可离线使用，而且读懂你的音乐。';

  @override
  String get onboardingAccessBody => 'Android 会请求“音乐和音频”权限，以便应用查找并播放这部手机上的歌曲。';

  @override
  String get onboardingAccessFactOnlyAudio => '仅限音乐和音频文件';

  @override
  String get onboardingAccessFactOnlyAudioHint => '不包括你的照片、视频或其他文件。';

  @override
  String get onboardingAccessFactFilesKept => '你的文件保持原样';

  @override
  String get onboardingAccessFactFilesKeptHint => '只有在你要求时，应用才会更改或删除文件。';

  @override
  String get onboardingAccessFactNothingSent => '不向任何地方发送内容';

  @override
  String get onboardingAccessFactNothingSentHint => '你的音乐留在这部手机上。';

  @override
  String get onboardingDeniedBody => '没有此权限，应用找不到任何歌曲。点按“重试”并选择“允许”。';

  @override
  String get onboardingDeniedNote => 'Android 最多询问两次。之后只能在手机设置中开启音乐访问权限。';

  @override
  String get onboardingBlockedTitle => '请在设置中开启音乐访问权限';

  @override
  String get onboardingBlockedBody => 'Android 不会再询问。你仍可在手机设置中为此应用开启。';

  @override
  String onboardingBlockedStepOpen(String button) {
    return '点按$button。';
  }

  @override
  String onboardingBlockedStepPermissions(String permissions, String musicAndAudio) {
    return '点按$permissions，然后点按$musicAndAudio。';
  }

  @override
  String onboardingBlockedStepAllow(String allow) {
    return '选择$allow，然后返回。应用会自动继续。';
  }

  @override
  String get onboardingAndroidPermissions => '权限';

  @override
  String get onboardingAndroidMusicAndAudio => '音乐和音频';

  @override
  String get onboardingAndroidAllow => '允许';

  @override
  String get onboardingFoldersBody => '取消勾选不想放进音乐库的文件夹，如有声书或铃声。它们就不会出现在歌曲和合辑中。';

  @override
  String onboardingFoldersSummary(String songs, String folders) {
    return '$folders中有 $songs';
  }

  @override
  String onboardingFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个文件夹');
    return '$_temp0';
  }

  @override
  String onboardingFoldersSummarySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已跳过 $count 个文件夹。其中的歌曲不会出现在应用中，但不会被删除。',
      one: '已跳过 1 个文件夹。其中的歌曲不会出现在应用中，但不会被删除。',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersSummaryAllTicked => '全部已勾选';

  @override
  String onboardingFoldersLookLikeNotMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $count 个文件夹看起来是有声书或铃声，所以默认未勾选。',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersNoneLookLikeNotMusic => '你的文件夹看起来都不是有声书或铃声。';

  @override
  String onboardingFolderLooksLike(String kind) {
    return '看起来是$kind';
  }

  @override
  String onboardingFolderRowHint(String songs, String looksLike) {
    return '$songs · $looksLike';
  }

  @override
  String get onboardingAnalysisBody => '应用会把每首歌听一遍，标注风格、心情和节奏。“相似歌曲”和首页的合辑都靠它。';

  @override
  String get onboardingAnalysisFactOnPhone => '在这部手机上';

  @override
  String get onboardingAnalysisFactOnPhoneHint => '任何内容都不会离开手机，离线也能用。';

  @override
  String get onboardingAnalysisFactBackground => '在后台进行';

  @override
  String get onboardingAnalysisFactBackgroundHint => '可以继续使用应用。';

  @override
  String get onboardingAnalysisFactCharging => '充电时最快';

  @override
  String shuffleSheetStartList(String list) {
    return '以新顺序播放$list。';
  }

  @override
  String get shuffleSheetStartLibrary => '随机播放整个音乐库。';

  @override
  String shuffleSheetPlayingFrom(String list) {
    return '播放来源：$list。会改变接下来播放的内容。';
  }

  @override
  String shuffleSimilarityPartial(int analysed, int total) {
    return '目前已分析 $analysed / $total 首歌曲。其余歌曲排在后面，随机播放。';
  }

  @override
  String get shuffleSimilarityAiOff => '需要 AI 功能。该功能已在设置中关闭。';

  @override
  String get shuffleSimilarityNoSongsAnalysed => '需要歌曲分析。还没有已分析的歌曲。请在设置中开始分析。';

  @override
  String get shuffleSimilarityAnalysing => '需要歌曲分析。分析已开始，第一批歌曲完成后即可使用。';

  @override
  String get shuffleSimilarityNoneInList => '这些歌曲都还未分析。';

  @override
  String shuffleCoversList(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '随机播放$list中的 $count 首歌曲',
    );
    return '$_temp0';
  }

  @override
  String shuffleCoversLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '随机播放全部 $count 首歌曲',
      one: '随机播放这 1 首歌曲',
    );
    return '$_temp0';
  }

  @override
  String get shuffleDone => '完成';

  @override
  String get shuffleOn => '随机播放已开启';

  @override
  String get shuffleSimilarityOn => '按相似度随机播放已开启';

  @override
  String get shuffleOffSnack => '随机播放已关闭 · 恢复列表顺序';

  @override
  String get shuffleOptions => '选项';

  @override
  String shuffleSnackFromPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '歌单“$name”中的$_temp0';
  }

  @override
  String shuffleSnackFromSmartPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '智能歌单“$name”中的$_temp0';
  }

  @override
  String shuffleSnackFromMix(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '合辑“$name”中的$_temp0';
  }

  @override
  String shuffleSnackFromAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '专辑“$name”中的$_temp0';
  }

  @override
  String shuffleSnackByArtist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '$name 的$_temp0';
  }

  @override
  String shuffleSnackFromFolder(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '文件夹“$name”中的$_temp0';
  }

  @override
  String shuffleSnackFromStyle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '风格“$name”的$_temp0';
  }

  @override
  String shuffleSnackFromLanguage(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '$name演唱的$_temp0';
  }

  @override
  String shuffleSnackFromFavourites(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '收藏中的$_temp0';
  }

  @override
  String shuffleSnackFromSearch(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '搜索结果中的$_temp0';
  }

  @override
  String shuffleSnackFromRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '最近播放中的$_temp0';
  }

  @override
  String shuffleSnackFromMostPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '本月最常播放中的$_temp0';
  }

  @override
  String shuffleSnackFromOther(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '“$name”中的$_temp0';
  }

  @override
  String shuffleSnackFromMood(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '带“$name”标签的$_temp0';
  }

  @override
  String shuffleSnackFromInstrument(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '含$name的$_temp0';
  }

  @override
  String shuffleSnackFromProgression(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '使用和弦进行“$name”的$_temp0';
  }

  @override
  String shuffleSnackFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '音乐库中的$_temp0';
  }

  @override
  String shuffleSnackWholeLibrary(int count) {
    return '音乐库中的全部 $count 首歌曲';
  }

  @override
  String shuffleSnackRandom(String what) {
    return '正在随机播放$what';
  }

  @override
  String shuffleSnackSimilarity(String what) {
    return '正在按相似度随机播放 · $what';
  }

  @override
  String shuffleSnackTapAgain(String message) {
    return '$message · 再次点按可按相似度随机播放';
  }

  @override
  String get shuffleSnackSimilarityExplained => '按相似度随机播放 · 下一首总是和上一首听感相近。';

  @override
  String shuffleSnackSimilarityExplainedPartial(int analysed, int total) {
    return '按相似度随机播放 · 下一首总是和上一首听感相近。已分析 $analysed / $total 首；其余排在后面播放。';
  }

  @override
  String get shuffleTapHintTurnOn => '开启随机播放';

  @override
  String get shuffleTapHintNext => '切换随机播放方式';

  @override
  String get shuffleTapHintTurnOff => '关闭随机播放';

  @override
  String get shuffleMoreWays => '更多随机播放方式';

  @override
  String get shuffleRowOff => '随机播放已关闭';

  @override
  String get shuffleRowOn => '随机播放已开启';

  @override
  String get shuffleRowSimilarityOn => '按相似度随机播放已开启';

  @override
  String get shuffleRowSimilarityDetail => '下一首总是和上一首听感相近';

  @override
  String shuffleUpNextShuffled(String songs) {
    return '$songs · 已随机';
  }

  @override
  String shuffleUpNextShuffledBySimilarity(String songs) {
    return '$songs · 按相似度随机';
  }

  @override
  String get shuffleWholeLibrary => '随机播放整个音乐库';

  @override
  String shuffleEmptyQueueHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '“随机播放整个音乐库”会随机播放全部 $count 首歌曲。',
      one: '“随机播放整个音乐库”会随机播放这 1 首歌曲。',
    );
    return '$_temp0';
  }

  @override
  String get shuffleEmptyQueueMoreLikeThisHint => '“相似歌曲”会添加与这首听感相近的歌曲。';

  @override
  String get shuffleAiOffFallback => 'AI 功能已关闭，“按相似度随机播放”改为普通随机播放';

  @override
  String tagFamilyFixTitle(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {'mood': '心情不对？', 'other': '乐器不对？'});
    return '$_temp0';
  }

  @override
  String get tagFamilyShown => '显示';

  @override
  String get tagFamilyNotShown => '不显示';

  @override
  String tagFamilyMoodRule(int percent) {
    return 'AI 把握达到 $percent% 时显示心情。前四种中最强的一种总会显示。同时为伤感和放松的歌曲只显示伤感。';
  }

  @override
  String get tagFamilyTurnOnMoods => '开启所有符合的心情';

  @override
  String get tagFixSaveMood => '保存心情';

  @override
  String tagFamilyInstrumentRule(int rank, int percent) {
    return '当乐器属于 AI 听到最多的 $rank 种之一，且达到 $percent% 时显示。';
  }

  @override
  String tagFamilyRemovesTag(String tag) {
    return '从这首歌中移除$tag';
  }

  @override
  String get tagFamilyAddMissing => '添加缺少的项';

  @override
  String tagFamilyAiSure(int percent) {
    return 'AI：$percent% 把握';
  }

  @override
  String tagFamilyNoneDetail(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {'mood': '不显示心情', 'other': '不显示乐器'});
    return '$_temp0';
  }

  @override
  String tagFamilyRemoved(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {'mood': '心情标签已移除', 'other': '乐器标签已移除'});
    return '$_temp0';
  }

  @override
  String get tagFamilyNone => '无';

  @override
  String get songInfoInstrumentsLabel => '乐器';

  @override
  String songInfoTagChipLabel(String tag) {
    return '$tag。不对？更改';
  }

  @override
  String get songInfoAddInstrument => '添加乐器';

  @override
  String get stylesMoodsAndInstruments => '心情和乐器';

  @override
  String get songInfoMoodSeparator => ' · ';

  @override
  String get songInfoInstrumentsWrongLabel => '乐器不对？更改';

  @override
  String get songInfoNotTagged => '未标记';

  @override
  String get songInfoNoStyle => '无风格';

  @override
  String get songInfoNoLanguage => '无语言';

  @override
  String get songInfoLanguageNotShown => '不显示';

  @override
  String songInfoLanguageHiddenHint(String language) {
    return '你隐藏了$language。可在音乐库 › 风格中重新显示。';
  }

  @override
  String get songInfoLanguageRemovedHint => '你将其标记为纯音乐时已移除';

  @override
  String songInfoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String songInfoRowWrongLabel(String label) {
    return '$label不对？更改';
  }

  @override
  String get songInfoLoudnessLabel => '响度';

  @override
  String songInfoLoudnessValue(String loudness) {
    return '$loudness LUFS';
  }

  @override
  String get songInfoLoudnessNotMeasured => '尚未测量';

  @override
  String get songInfoLoudnessCantMeasure => '无法测量';

  @override
  String get songInfoLoudnessFromTag => '来自文件的 ReplayGain 标签';

  @override
  String songInfoLoudnessDbLouder(String db) {
    return '提高 $db dB';
  }

  @override
  String songInfoLoudnessDbQuieter(String db) {
    return '降低 $db dB';
  }

  @override
  String songInfoLoudnessTarget(String target, String name) {
    return '你的目标 $target LUFS（$name）';
  }

  @override
  String songInfoLoudnessTargetUnnamed(String target) {
    return '你的目标 $target LUFS';
  }

  @override
  String songInfoLoudnessReaches(String change, String output, String target) {
    return '音量平衡在$output上将它$change，以达到$target。';
  }

  @override
  String songInfoLoudnessMostAdded(String change, String output, String missing, String target) {
    return '音量平衡在$output上将它$change，这是 Suzu 最多能增加的量。结果仍相当于在$target的基础上$missing。';
  }

  @override
  String songInfoLoudnessMostTaken(String change, String output, String missing, String target) {
    return '音量平衡在$output上将它$change，这是 Suzu 最多能降低的量。结果仍相当于在$target的基础上$missing。';
  }

  @override
  String songInfoLoudnessOnTarget(String target) {
    return '已达到$target，音量平衡保持原样。';
  }

  @override
  String songInfoLoudnessOff(String output) {
    return '$output的音量平衡已关闭，因此不会改变这首歌。';
  }

  @override
  String get songInfoLoudnessNextStart => '下次播放这首歌时生效。';

  @override
  String songInfoLoudnessUnknownUnchanged(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': '这首歌可能无声、太短或已损坏，因此',
      'other': 'Suzu 分析这首歌时会测量响度。在此之前，',
    });
    return '$_temp0音量平衡保持原样。';
  }

  @override
  String songInfoLoudnessUnknownChanged(String why, String change, String loudness) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': '这首歌可能无声、太短或已损坏，因此',
      'other': 'Suzu 分析这首歌时会测量响度。在此之前，',
    });
    return '$_temp0音量平衡会把它当作 $loudness LUFS，将它$change。';
  }

  @override
  String songInfoLoudnessUnknownOff(String why, String output) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': '这首歌可能无声、太短或已损坏。',
      'other': 'Suzu 分析这首歌时会测量响度。',
    });
    return '$_temp0$output的音量平衡已关闭，因此不会改变这首歌。';
  }

  @override
  String get songInfoLoudnessSoftening => '“压低过响部分”还会调低其中过响的部分。';

  @override
  String get songInfoLoudnessUnit => 'LUFS 是衡量歌曲平均听感响度的单位。';

  @override
  String get songInfoLoudnessScaleQuieter => '更轻';

  @override
  String get songInfoLoudnessScaleLouder => '更响';

  @override
  String get songInfoLoudnessKeyFile => '原文件';

  @override
  String get songInfoLoudnessKeyAfter => '平衡后';

  @override
  String get songInfoLoudnessKeyTarget => '你的目标';

  @override
  String get songInfoLoudnessSettings => '音量平衡设置';

  @override
  String tagFixFamilyTagRemoved(String tag) {
    return '已移除$tag';
  }

  @override
  String tagFixFamilyTagAdded(String tag) {
    return '已添加$tag';
  }

  @override
  String tagFixAiGuessAlsoRemovesLanguage(String language) {
    return 'AI 的推测。同时移除语言（$language）';
  }

  @override
  String stylesTagChipLabel(String label, String kind, String songs) {
    return '$label，$kind，$songs';
  }

  @override
  String get libraryFilterInstruments => '乐器';

  @override
  String analysisRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '已分析 $done / $total 首歌曲',
    );
    return '$_temp0';
  }

  @override
  String analysisStarting(int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '开始分析 $total 首歌曲');
    return '$_temp0';
  }

  @override
  String get analysisTimeLeftNotKnown => '正在估算剩余时间';

  @override
  String get analysisTimeLeftUnderAMinute => '剩余不到 1 分钟';

  @override
  String analysisTimeLeftMinutes(int minutes) {
    return '剩余约 $minutes 分钟';
  }

  @override
  String analysisTimeLeftHours(int hours) {
    return '剩余约 $hours 小时';
  }

  @override
  String analysisTimeLeftHoursMinutes(int hours, int minutes) {
    return '剩余约 $hours 小时 $minutes 分钟';
  }

  @override
  String get analysisWaitingForCharging => '已暂停 · 等待充电';

  @override
  String analysisSongsDone(int done, int total) {
    return '已完成 $done / $total 首歌曲';
  }

  @override
  String analysisSongsAnalysed(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '已分析 $done / $total 首歌曲',
    );
    return '$_temp0';
  }

  @override
  String get analysisStartNow => '现在开始';

  @override
  String get analysisStartedNowSnack => '正在分析，无需等待充电';

  @override
  String settingsAiAllAnalysed(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '全部 $total 首歌曲已分析',
      one: '已分析 1 首歌曲',
    );
    return '$_temp0';
  }

  @override
  String settingsAiNotRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '已分析 $done / $total 首歌曲 · 未运行',
      zero: '未开始',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStart => '开始歌曲分析';

  @override
  String settingsAnalysisStartSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首歌曲尚未分析。你在初始设置时选了“暂时不用”。',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStartButton => '开始';

  @override
  String get settingsAnalysisStartsWhenCharging => '手机充电时开始歌曲分析';

  @override
  String get settingsAnalysisStarted => '歌曲分析已开始';

  @override
  String get settingsAnalysisChargingOnly => '仅在充电时分析';

  @override
  String get settingsAnalysisPause => '暂停歌曲分析';

  @override
  String get settingsAnalysisPauseButton => '暂停';

  @override
  String get settingsAnalysisPaused => '歌曲分析已暂停';

  @override
  String settingsAnalysisNotAnalysedYet(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲尚未分析。');
    return '$_temp0';
  }

  @override
  String get settingsAnalysisResume => '继续';

  @override
  String onboardingDoneAnalysingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '一切就绪。正在后台分析 $count 首歌曲。',
    );
    return '$_temp0';
  }

  @override
  String get onboardingDoneAnalysing => '一切就绪。正在后台分析你的歌曲。';

  @override
  String get onboardingDoneWhenCharging => '一切就绪。手机充电时开始分析。';

  @override
  String get onboardingDoneNotNow => '一切就绪。可随时在设置中开始歌曲分析。';

  @override
  String get speedPitchTitle => '速度和音高';

  @override
  String get speedPitchSubtitle => '应用于本首及之后的歌曲，直到你重置。';

  @override
  String speedPitchSetBySound(String what, String sound) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': '此速度由“$sound”设定。在这里更改会改动你的音效。',
      'pitch': '此音高由“$sound”设定。在这里更改会改动你的音效。',
      'other': '此速度和音高由“$sound”设定。在这里更改会改动你的音效。',
    });
    return '$_temp0';
  }

  @override
  String speedPitchSetByEffects(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': '此速度由你的音效设定。在这里更改会改动音效。',
      'pitch': '此音高由你的音效设定。在这里更改会改动音效。',
      'other': '此速度和音高由你的音效设定。在这里更改会改动音效。',
    });
    return '$_temp0';
  }

  @override
  String get speedPitchSpeed => '速度';

  @override
  String get speedPitchPitch => '音高';

  @override
  String get speedPitchReset => '重置';

  @override
  String get speedPitchResetSpeed => '重置速度';

  @override
  String get speedPitchResetPitch => '重置音高';

  @override
  String get speedPitchFollowsSpeed => '音高随速度变化';

  @override
  String get speedPitchFollowsSpeedHint => '像唱片一样：放慢时音调变低，加快时变高。';

  @override
  String get speedPitchFooter => '“音高”可升高或降低调，而不改变速度。';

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
    return '速度和音高已更改：$value。打开速度和音高';
  }

  @override
  String get settingsGroupPlayback => '播放';

  @override
  String get settingsBatteryHelper => '音乐在后台停止？';

  @override
  String get settingsBatteryHelperSubtitle => '电池助手：Samsung、Xiaomi、Pixel 的操作步骤';

  @override
  String get playbackRowTitle => '播放';

  @override
  String get playbackRowSubtitle => '无缝播放、淡入淡出、启动页';

  @override
  String get playbackPageTitle => '播放';

  @override
  String get playbackGroupBetweenSongs => '歌曲之间';

  @override
  String get playbackGapless => '无缝播放';

  @override
  String get playbackGaplessSubtitle => '连贯专辑（如现场录音）的曲目间没有静音';

  @override
  String get playbackSongFade => '歌曲间淡入淡出';

  @override
  String get playbackSongFadeOff => '关闭';

  @override
  String get playbackSongFadeShort => '短';

  @override
  String get playbackSongFadeLong => '长';

  @override
  String get playbackSongFadeOffSubtitle => '歌曲依次播放。';

  @override
  String get playbackSongFadeShortSubtitle => '每首歌结尾淡出，下一首淡入，共 2 秒。';

  @override
  String get playbackSongFadeLongSubtitle => '每首歌结尾淡出，下一首淡入，共 6 秒。';

  @override
  String get playbackFadeOnPause => '暂停和播放时淡入淡出';

  @override
  String get playbackFadeOnPauseSubtitle => '音量平缓减弱和恢复，不会戛然而止';

  @override
  String get playbackGroupStartStop => '启动和停止';

  @override
  String get playbackStartPage => '应用打开时显示';

  @override
  String get playbackStartHome => '首页';

  @override
  String get playbackStartLibrary => '音乐库';

  @override
  String get playbackStartLast => '上次的页面';

  @override
  String playbackStartSnack(String page) {
    return '下次打开应用时显示$page';
  }

  @override
  String get playbackStartLastSnack => '下次打开应用时显示你离开时的页面';

  @override
  String get playbackResumeAfterCall => '通话后继续播放';

  @override
  String get playbackResumeAfterCallSubtitle => '来电时音乐暂停，通话结束后继续播放';

  @override
  String get playbackHeadphones => '插入耳机时播放';

  @override
  String get playbackHeadphonesSubtitle => '有线和 USB 耳机';

  @override
  String get playbackGroupAdvanced => '高级';

  @override
  String get playbackSkipSilence => '跳过静音';

  @override
  String get playbackSkipSilenceSubtitle => '跳过歌曲开头和结尾较长的安静部分';

  @override
  String get batteryHelperTitle => '电池助手';

  @override
  String get batteryHelperIntro => '有些手机为省电会关闭后台应用，导致熄屏时音乐停止。按以下步骤操作可让应用持续播放。';

  @override
  String get batteryUseOptimisedTitle => '电池用量：优化';

  @override
  String get batteryUseOptimisedBody => 'Android 可能在一段时间后停止音乐。';

  @override
  String get batteryUseUnrestrictedTitle => '电池用量：不受限制';

  @override
  String get batteryUseUnrestrictedBody => 'Android 不会停止音乐。';

  @override
  String get batteryUseRestrictedTitle => '电池用量：受限';

  @override
  String get batteryUseRestrictedBody => '应用在后台时 Android 会停止音乐。请选择“不受限制”。';

  @override
  String get batteryUseUnknownTitle => '应用无法检查这部手机的电池用量设置';

  @override
  String get batteryUseUnknownBody => '如果熄屏时音乐停止，请按以下步骤操作。';

  @override
  String get batteryOpenSettings => '打开电池设置';

  @override
  String get batteryOpenSettingsFailed => '无法打开电池设置。请打开系统“设置”应用，再进入“应用”。';

  @override
  String get batteryStepsHeader => '适用于你手机的步骤';

  @override
  String get batteryPhoneBrand => '手机品牌';

  @override
  String get batteryBrandSamsung => 'Samsung';

  @override
  String get batteryBrandXiaomi => 'Xiaomi';

  @override
  String get batteryBrandPixel => 'Pixel';

  @override
  String get batteryBrandOther => '其他';

  @override
  String batteryStepsSamsung(String app) {
    return '打开设置 › 应用程序 › $app › 电池。\n选择“不受限制”。\n打开设置 › 电池 › 后台使用限制。\n确认 $app 不在“休眠应用”或“深度休眠应用”中。可将它添加到“永不休眠应用”。';
  }

  @override
  String batteryStepsXiaomi(String app) {
    return '打开设置 › 应用 › 应用管理 › $app。\n开启“自启动”。\n点按“省电策略”，选择“无限制”。\n打开最近任务，长按 $app，点按锁定图标。之后清理最近任务时它会继续运行。';
  }

  @override
  String batteryStepsPixel(String app) {
    return '打开设置 › 应用 › $app › 应用电池用量。\n选择“不受限制”。';
  }

  @override
  String batteryStepsOther(String app) {
    return '打开设置 › 应用 › $app。\n找到“电池”，选择“不受限制”“无限制”或“不优化”。';
  }

  @override
  String get batteryNotePixel => 'Pixel 手机很少中断音乐。只有出现中断时才需要这样做。';

  @override
  String get batteryNoteOther => 'dontkillmyapp.com 上有大多数品牌的操作步骤。';

  @override
  String get batteryCheckHeader => '检查是否生效';

  @override
  String get batteryCheckLockTitle => '播放一首歌并锁定手机';

  @override
  String get batteryCheckLockBody => '放置 10 分钟。如果音乐仍在播放，就设置好了。';

  @override
  String get batteryCheckSaverTitle => '省电模式仍可能中断音乐';

  @override
  String get batteryCheckSaverBody => '开启省电模式时，有些手机会停止所有后台应用。';

  @override
  String get batteryCredit => '步骤参照 dontkillmyapp.com。菜单名称因手机型号和 Android 版本而异。';

  @override
  String get statsListening => '收听情况';

  @override
  String get statsListeningTime => '收听时长';

  @override
  String statsWeekAgo(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks 周前',
      one: '上周',
      zero: '本周',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String statsMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String statsHours(int hours) {
    return '$hours 小时';
  }

  @override
  String statsChartValue(String name, String time) {
    return '$name：$time';
  }

  @override
  String statsTotalWeeks(int weeks, String biggest) {
    return '最近 $weeks 周。$biggest';
  }

  @override
  String statsBiggestWeek(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '你听得最多的是 $weeks 周前那一周。',
      one: '上周是你听得最多的一周。',
      zero: '本周是你听得最多的一周。',
    );
    return '$_temp0';
  }

  @override
  String statsPerDay(String time) {
    return '最近 7 天平均每天约 $time。';
  }

  @override
  String get statsDaysChart => '每天的播放时长';

  @override
  String get statsTimeOfDay => '一天中的时段';

  @override
  String statsBusiestHour(String time) {
    return '你听得最多的时段，$time';
  }

  @override
  String get statsHoursChart => '一天中每小时的播放时长';

  @override
  String statsUntil(String time, String end) {
    return '$time，截至 $end';
  }

  @override
  String statsHourRange(String start, String end) {
    return '$start 至 $end';
  }

  @override
  String get statsMornings => '你在上午听得最多。';

  @override
  String get statsAfternoons => '你在下午听得最多。';

  @override
  String get statsEvenings => '你在晚上听得最多。';

  @override
  String get statsLateNights => '你在深夜听得最多。';

  @override
  String get statsDayOfWeek => '星期几';

  @override
  String statsInWeeks(String time, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks 周',
      one: '最近 7 天',
    );
    return '$_temp0内 $time';
  }

  @override
  String get statsWeekdaysChart => '一周中每天的播放时长';

  @override
  String statsWeekdayShare(String day, int percent) {
    return '仅$day就占你收听时长的 $percent%。';
  }

  @override
  String get statsTopSong => '最常听的歌曲';

  @override
  String statsTopSongPlays(int count, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '你播放了 $count 次',
      one: '你播放过 1 次',
    );
    return '在 $weeks 周内$_temp0。';
  }

  @override
  String get statsTopArtist => '最常听的艺人';

  @override
  String statsTopArtistPlays(String plays) {
    return '$plays。';
  }

  @override
  String statsTopArtistLead(String plays, int more, String artist) {
    return '$plays，比 $artist 多 $more 次。';
  }

  @override
  String statsTopArtistTie(String plays, String artist) {
    return '$plays，与 $artist 持平。';
  }

  @override
  String get statsChooseCard => '选择卡片';

  @override
  String statsCardOf(int number, int count) {
    return '第 $number 张卡片，共 $count 张';
  }

  @override
  String get statsListeningEmptyTitle => '最常播放、最常听的艺人、每周时长';

  @override
  String get statsListeningEmptyText => '从你第一次播放开始统计。';

  @override
  String get statsLoadError => '无法加载你的收听统计';

  @override
  String get statsYourLibrary => '你的音乐库';

  @override
  String statsSongsOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '首歌曲在这部手机上');
    return '$_temp0';
  }

  @override
  String get statsVocalsTitle => '人声与纯音乐';

  @override
  String get statsWithVocals => '有人声';

  @override
  String get statsInstrumental => '纯音乐';

  @override
  String statsVocalsSplit(int vocals, int instrumental) {
    return '$vocals 首有人声，$instrumental 首纯音乐';
  }

  @override
  String get statsSoFar => '目前';

  @override
  String get statsTopStyles => '热门风格';

  @override
  String get statsMoods => '心情';

  @override
  String get statsTopLanguages => '常听的演唱语言';

  @override
  String get statsNoneAnalysed => '还没有已分析的歌曲。';

  @override
  String get statsNoneDetected => '你的歌曲中未检测到任何项。';

  @override
  String searchShowingResultsFor(String words) {
    return '显示“$words”的结果';
  }

  @override
  String get searchGroupLyrics => '歌词';

  @override
  String get searchLyricsSearching => '正在搜索歌词…';

  @override
  String get searchLyricsNone => '这部手机上没有匹配的歌词';

  @override
  String searchLyricLine(String line) {
    return '“$line”';
  }

  @override
  String searchLyricSongAndTime(String title, String time) {
    return '$title · $time';
  }

  @override
  String get nowPlayingShowLyrics => '显示歌词';

  @override
  String get nowPlayingShowCover => '显示封面';

  @override
  String get nowPlayingLyrics => '歌词';

  @override
  String get lyricsKaraoke => '卡拉 OK';

  @override
  String get lyricsTranslation => '翻译';

  @override
  String get lyricsNone => '这首歌没有歌词';

  @override
  String get lyricsOnlineNote => '歌曲没有歌词时，在 LRCLIB 上查找。这是唯一使用互联网的功能。';

  @override
  String get lyricsTurnOnOnline => '开启在线歌词';

  @override
  String get lyricsOnlineOnSnack => '在线歌词已开启。只有查找歌词时使用互联网。';

  @override
  String get lyricsSearchesNote => '按标题、艺人、专辑和时长搜索 LRCLIB。';

  @override
  String get lyricsFindOnline => '在线查找歌词';

  @override
  String get lyricsSearching => '正在搜索 LRCLIB…';

  @override
  String get lyricsNotOnLrclib => 'LRCLIB 上没有这首歌的歌词';

  @override
  String get lyricsInstrumentalOnLrclib => 'LRCLIB 将这首歌列为纯音乐';

  @override
  String get lyricsSearchAgain => '重新搜索';

  @override
  String get lyricsNoInternet => '没有网络连接。查找歌词需要联网';

  @override
  String get lyricsUnreachable => '无法连接 LRCLIB。请稍后再试';

  @override
  String get lyricsTryAgain => '重试';

  @override
  String get lyricsFromLrclib => '歌词来自 LRCLIB';

  @override
  String get lyricsFromLrclibUntimed => '歌词来自 LRCLIB · 无时间轴';

  @override
  String get lyricsWrong => '歌词有误';

  @override
  String get lyricsRemoved => '已移除歌词';

  @override
  String lyricsInstrumentalGap(String time) {
    return '间奏，$time';
  }

  @override
  String get settingsGroupLyrics => '歌词';

  @override
  String get settingsLyricsOnline => '在线查找歌词';

  @override
  String get settingsLyricsOnlineOff => '关闭';

  @override
  String get settingsLyricsTranslation => '显示翻译';

  @override
  String get settingsLyricsTranslationSubtitle => '歌词文件带有翻译时，在每行歌词下方显示第二行';

  @override
  String get settingsLyricsKaraoke => '卡拉 OK（逐字）';

  @override
  String get settingsLyricsKaraokeSubtitle => '歌词文件带有逐字时间时，随演唱逐字点亮';

  @override
  String get settingsLyricsFiles => '读取歌词文件';

  @override
  String get settingsLyricsFilesSubtitle => '选择一次你的音乐文件夹，以便读取歌曲旁的 .lrc 文件';

  @override
  String get settingsCreditLrclib => '歌词来自 LRCLIB';

  @override
  String get settingsCreditLrclibText => '仅当“在线查找歌词”开启时';

  @override
  String get effectsTitle => 'EQ & FX';

  @override
  String get effectsSettingsSubtitle => '均衡器、音效和耳机';

  @override
  String effectsEqualizerSummary(String preset, String output) {
    return '$preset · $output';
  }

  @override
  String effectsPresetWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String get effectsBarTitle => '音效';

  @override
  String get effectsOff => '关闭';

  @override
  String get effectsAllOff => '已关闭。你听到的是原声。';

  @override
  String effectsCountOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个音效已开启');
    return '$_temp0';
  }

  @override
  String get effectsHint => '点按方块开启音效。左右拖动设置强度。';

  @override
  String get effectsYourSounds => '你的声音方案';

  @override
  String get effectsEditSounds => '编辑';

  @override
  String get effectsEditSoundsDone => '完成';

  @override
  String effectsChangedSound(String sound) {
    return '$sound（已更改）';
  }

  @override
  String get effectsSave => '保存';

  @override
  String get effectsSaveLabel => '保存为你自己的声音方案';

  @override
  String effectsSavedLabel(String sound) {
    return '已保存为 $sound';
  }

  @override
  String get effectsSaveSound => '保存方案';

  @override
  String get effectsCopySound => '复制方案';

  @override
  String get effectsCopy => '复制';

  @override
  String effectsCopyLabel(String sound) {
    return '将 $sound 复制为你自己的声音方案';
  }

  @override
  String effectsCopyTitle(String sound) {
    return '复制“$sound”';
  }

  @override
  String get effectsSaveChangesTitle => '保存你的更改';

  @override
  String get effectsSaveNewTitle => '保存为你自己的声音方案';

  @override
  String effectsCopyNote(String sound) {
    return '“$sound”保持不变。副本归你所有，可更改、重命名或删除。';
  }

  @override
  String effectsSaveNewNote(String sound) {
    return '“$sound”保持不变。你的更改将成为一个新方案。';
  }

  @override
  String get effectsAddSound => '添加你自己的声音方案';

  @override
  String get effectsMakeSoundTitle => '制作你自己的声音方案';

  @override
  String get effectsMakeSoundNote => '在下方设置速度、音高或音效。你的设置会显示在这里，随时可保存。';

  @override
  String get effectsNothingYet => '暂无内容';

  @override
  String get effectsNothingSet => '请先设置速度、音高或音效。';

  @override
  String effectsSaveInto(String sound) {
    return '保存到“$sound”';
  }

  @override
  String effectsSaveIntoHint(String sound) {
    return '替换“$sound”原有的内容。';
  }

  @override
  String get effectsSaveAsNew => '另存为新方案';

  @override
  String effectsSaveAsNewHint(String sound) {
    return '“$sound”保持原样。';
  }

  @override
  String get effectsSoundName => '名称';

  @override
  String effectsNameCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get effectsNameEmpty => '请先输入名称。';

  @override
  String effectsNameTaken(String sound) {
    return '你已经有一个叫“$sound”的声音方案。';
  }

  @override
  String effectsNameReadyMade(String sound) {
    return '“$sound”是现成方案。请换个名称。';
  }

  @override
  String effectsNameLongest(int most) {
    return '名称最多 $most 个字符。';
  }

  @override
  String get effectsMySound => '我的声音';

  @override
  String effectsMyCopy(String sound) {
    return '我的 $sound';
  }

  @override
  String effectsNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get effectsInThisSound => '此方案包含';

  @override
  String get effectsKnobOn => '开';

  @override
  String get effectsKnobOff => '关';

  @override
  String get effectsEqualizerNotSaved => '均衡器不会保存。每个输出设备保留自己的设置。';

  @override
  String get effectsCancel => '取消';

  @override
  String get effectsSaveCopy => '保存副本';

  @override
  String effectsSoundSaved(String sound) {
    return '已保存“$sound”';
  }

  @override
  String effectsChangesSaved(String sound) {
    return '已将更改保存到“$sound”';
  }

  @override
  String effectsChangesCleared(String sound) {
    return '已清除对“$sound”的更改';
  }

  @override
  String get effectsOwnCleared => '已清除你的音效';

  @override
  String get effectsRename => '重命名';

  @override
  String effectsRenameLabel(String sound) {
    return '重命名“$sound”';
  }

  @override
  String effectsDeleteLabel(String sound) {
    return '删除“$sound”';
  }

  @override
  String effectsSoundRenamed(String sound) {
    return '已重命名为“$sound”';
  }

  @override
  String effectsSoundDeleted(String sound) {
    return '已删除“$sound”';
  }

  @override
  String effectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个音效');
    return '$_temp0';
  }

  @override
  String get effectsReadyMade => '现成方案';

  @override
  String get effectsSlowedReverb => '慢速 + 混响';

  @override
  String get effectsSingAlong => '跟唱';

  @override
  String get effectsNightcore => 'Nightcore';

  @override
  String get effectsVaporwave => '蒸汽波';

  @override
  String get effectsOldRadio => '老式收音机';

  @override
  String get effectsDreamy => '梦幻';

  @override
  String get effectsCathedral => '大教堂';

  @override
  String effectsSpeedOn(String speed) {
    return '速度 $speed';
  }

  @override
  String effectsPitchOn(String pitch) {
    return '音高 $pitch';
  }

  @override
  String effectsOwnSpeedPlaying(String speed) {
    return '正在按你自己的速度 $speed 播放。移动滑块即可将它纳入方案。';
  }

  @override
  String effectsOwnPitchPlaying(String pitch) {
    return '正在按你自己的音高 $pitch 播放。移动滑块即可将它纳入方案。';
  }

  @override
  String effectsOwnSpeedPitchPlaying(String speed, String pitch) {
    return '正在按你自己的速度 $speed 和音高 $pitch 播放。移动滑块即可将它们纳入方案。';
  }

  @override
  String get effectsSetSpeedFirst => '请先设置速度。';

  @override
  String get effectsReverb => '混响';

  @override
  String get effectsDelay => '延迟';

  @override
  String get effectsChorus => '合唱';

  @override
  String get effectsFlanger => '镶边';

  @override
  String get effectsLofi => 'Lo-fi';

  @override
  String get effectsLowerVocals => '降低人声';

  @override
  String get effectsStereoWidth => '立体声宽度';

  @override
  String get effectsCompressor => '压缩器';

  @override
  String get effectsEightD => '8D';

  @override
  String get effectsFilter => '滤波器';

  @override
  String get effectsPhaser => '移相器';

  @override
  String get effectsRoomLabel => '房间类型';

  @override
  String get effectsSmallRoom => '小房间';

  @override
  String get effectsStage => '舞台';

  @override
  String get effectsHall => '大厅';

  @override
  String effectsPercent(int amount) {
    return '$amount%';
  }

  @override
  String effectsWider(int amount) {
    return '加宽 $amount%';
  }

  @override
  String effectsNarrower(int amount) {
    return '收窄 $amount%';
  }

  @override
  String get effectsOriginalWidth => '原始';

  @override
  String get effectsTileOnHint => '开启';

  @override
  String get effectsTileOffHint => '关闭';

  @override
  String effectsOwnSettings(String amount) {
    return '$amount，自定义设置';
  }

  @override
  String get effectsMono => '这首歌是单声道。“立体声宽度”不会改变它，“降低人声”效果也很有限。';

  @override
  String get effectsStay => '音效对每首歌和每个输出设备持续生效，直到你关闭。';

  @override
  String get effectsBadge => 'FX';

  @override
  String effectsBadgeLabel(String names) {
    return '已开启的音效：$names。打开音效';
  }

  @override
  String effectsSettingsOf(String effect) {
    return '$effect设置';
  }

  @override
  String effectsSettingsChanged(String effect) {
    return '$effect设置，已更改';
  }

  @override
  String get effectsStandardSound => '标准声音';

  @override
  String get effectsReverbSettingsNote => '小房间、舞台和大厅各有自己的初始设置。';

  @override
  String effectsSetBy(String sound) {
    return '由 $sound 设定。';
  }

  @override
  String get effectsLofiSettingsNote => '方块上的强度会同时调节以下所有参数。';

  @override
  String get effectsDecay => '衰减';

  @override
  String get effectsDecayHint => '混响消失所需的时间，让空间听起来更小或更大。';

  @override
  String get effectsPreDelay => '预延迟';

  @override
  String get effectsPreDelayHint => '推迟混响开始，让原声更清晰。';

  @override
  String get effectsHighCut => '高频截止';

  @override
  String get effectsSize => '大小';

  @override
  String get effectsTime => '时间';

  @override
  String get effectsTimeHint => '回声之间的间隔，以拍为单位，与歌曲的 BPM 同步。';

  @override
  String get effectsFeedback => '反馈';

  @override
  String get effectsPingPong => '乒乓';

  @override
  String get effectsPingPongHint => '回声在左右声道间交替。';

  @override
  String get effectsTone => '音色';

  @override
  String get effectsRate => '速率';

  @override
  String get effectsDepth => '深度';

  @override
  String get effectsLowPass => '低通';

  @override
  String get effectsWowFlutter => '抖晃';

  @override
  String get effectsDrive => '过载';

  @override
  String get effectsCrackle => '黑胶爆豆声';

  @override
  String get effectsCrackleHint => '添加随机的咔嗒声和爆裂声。';

  @override
  String get effectsLowPassHint => '削减高频，使声音更暗、更闷。';

  @override
  String get effectsWowFlutterHint => '让音高晃动，音符会略微走音。';

  @override
  String get effectsDriveHint => '增加谐波失真，使声音更温暖、更粗粝。';

  @override
  String get effectsHissHint => '在音乐下方添加持续的高频噪声。';

  @override
  String get effectsHighCutHint => '削减混响的高频。';

  @override
  String get effectsSizeHint => '设定房间大小，房间越大反射越分散。';

  @override
  String get effectsFeedbackHint => '将回声重新送入，产生更多重复。';

  @override
  String get effectsToneHint => '对回声滤波，从偏暗到偏亮。';

  @override
  String get effectsChorusRateHint => '音高调制的速度。';

  @override
  String get effectsChorusDepthHint => '音高调制的幅度，幅度越大副本走调越明显。';

  @override
  String get effectsFlangerRateHint => '扫频速度。';

  @override
  String get effectsFlangerDepthHint => '扫频范围。';

  @override
  String get effectsFlangerFeedbackHint => '将扫频信号重新送入，金属感更强。';

  @override
  String get effectsCutHint => '中间声道降低的幅度，单位 dB。';

  @override
  String get effectsHiss => '磁带嘶声';

  @override
  String get effectsBand => '频段';

  @override
  String get effectsBandHint => '从中间声道削减的频率范围。窄会保留更多乐器；宽会去掉更多人声。';

  @override
  String get effectsBandNarrow => '窄';

  @override
  String get effectsBandNormal => '标准';

  @override
  String get effectsBandWide => '宽';

  @override
  String get effectsCut => '削减量';

  @override
  String get effectsMonoBass => '低频单声道';

  @override
  String get effectsMonoBassHint => '让低于此值的频率保持单声道，低音更紧实。';

  @override
  String get effectsThreshold => '阈值';

  @override
  String get effectsThresholdHint => '超过此电平时调低响的部分，阈值越低整首歌越均匀。';

  @override
  String get effectsRatio => '比率';

  @override
  String get effectsRatioHint => '响的部分调低的力度。比率为 4:1 时，超出阈值 4 dB 输出为 1 dB。';

  @override
  String effectsRatioValue(String value) {
    return '$value:1';
  }

  @override
  String get effectsAttack => '启动时间';

  @override
  String get effectsAttackHint => '调低响声的速度，启动时间越长，鼓点越能透出来。';

  @override
  String get effectsRelease => '释放时间';

  @override
  String get effectsReleaseHint => '响声过后松开的速度。';

  @override
  String get effectsCompressorSettingsNote => '方块上的强度决定它与原声的混合比例。增益补偿自动进行，响度大致不变。';

  @override
  String get effectsEightDRateHint => '环绕头部旋转的速度。0.1 Hz 时转一圈需 10 秒。';

  @override
  String get effectsEightDSync => '跟随节拍';

  @override
  String get effectsEightDSyncHint => '对速率取整，使每圈正好是歌曲的整数个小节。';

  @override
  String get effectsEightDSettingsNote => '方块上的强度决定声音绕头部移动的幅度。戴耳机效果最佳。';

  @override
  String get effectsFilterType => '类型';

  @override
  String get effectsFilterTypeHint => '低通削减高频，高通削减低频，带通只保留中间部分。';

  @override
  String get effectsHighPass => '高通';

  @override
  String get effectsBandPass => '带通';

  @override
  String get effectsResonance => '共振';

  @override
  String get effectsResonanceHint => '增强截止点附近的频率，使滤波器听起来更尖锐。';

  @override
  String get effectsFilterSettingsNote => '方块上的强度会移动截止点：越大削减越多。';

  @override
  String effectsAbove(String frequency) {
    return '高于 $frequency';
  }

  @override
  String effectsFrequencyRange(String low, String high) {
    return '$low–$high';
  }

  @override
  String get effectsPhaserRateHint => '扫频速度。';

  @override
  String get effectsPhaserDepthHint => '扫频范围。';

  @override
  String get effectsPhaserFeedbackHint => '将扫频信号重新送入，漩涡感更明显。';

  @override
  String get effectsStages => '级数';

  @override
  String get effectsStagesHint => '扫频中的陷波数量，级数越多漩涡越深。';

  @override
  String get effectsBeatQuarter => '¼ 拍';

  @override
  String get effectsBeatHalf => '½ 拍';

  @override
  String get effectsBeatThreeQuarters => '¾ 拍';

  @override
  String get effectsBeatOne => '1 拍';

  @override
  String effectsSeconds(String value) {
    return '$value 秒';
  }

  @override
  String effectsMilliseconds(String value) {
    return '$value ms';
  }

  @override
  String effectsBelow(String frequency) {
    return '低于 $frequency';
  }

  @override
  String get effectsNone => '无';

  @override
  String get effectsEndDark => '暗';

  @override
  String get effectsEndBright => '亮';

  @override
  String get effectsEndSmall => '小';

  @override
  String get effectsEndBig => '大';

  @override
  String get effectsEndOneEcho => '一次回声';

  @override
  String get effectsEndManyEchoes => '多次回声';

  @override
  String get effectsEndSlow => '慢';

  @override
  String get effectsEndFast => '快';

  @override
  String get effectsEndLight => '浅';

  @override
  String get effectsEndDeep => '深';

  @override
  String get effectsEndSoft => '柔和';

  @override
  String get effectsEndMetallic => '金属感';

  @override
  String get effectsEndClear => '清晰';

  @override
  String get effectsEndDull => '沉闷';

  @override
  String get effectsEndSteady => '平稳';

  @override
  String get effectsEndWobbly => '摇晃';

  @override
  String get effectsEndClean => '干净';

  @override
  String get effectsEndWarm => '温暖';

  @override
  String get effectsEndALot => '很多';

  @override
  String get effectsEndGentle => '轻柔';

  @override
  String get effectsEndHard => '强烈';

  @override
  String get effectsEndSmooth => '平滑';

  @override
  String get effectsEndRinging => '鸣响';

  @override
  String get effectsEndSharp => '尖锐';

  @override
  String get soundTitle => '均衡器';

  @override
  String soundPlayingOn(String output) {
    return '当前播放设备：$output';
  }

  @override
  String get soundOutputPhone => '手机扬声器';

  @override
  String get soundOutputWired => '有线';

  @override
  String get soundOutputUsb => 'USB';

  @override
  String get soundOutputsLabel => '要编辑的输出设备';

  @override
  String get soundChipPlayingNow => '正在播放';

  @override
  String get soundChipNotPlaying => '连接后使用自己的设置';

  @override
  String get soundChipOptions => '显示选项';

  @override
  String get soundNoteApplies => '更改立即生效。';

  @override
  String soundNoteNewDevice(String output) {
    return '$output是新设备，所以从平直设置开始。更改立即生效。';
  }

  @override
  String soundNoteNotConnected(String output) {
    return '$output未连接。连接后使用它自己的设置。';
  }

  @override
  String soundNoteNotConnectedBluetooth(String output) {
    return '$output（蓝牙）未连接。连接后使用它自己的设置。';
  }

  @override
  String get soundViewLabel => '均衡器视图';

  @override
  String get soundViewSimple => '简单';

  @override
  String get soundViewAdvanced => '高级';

  @override
  String get soundEqualizer => '均衡器';

  @override
  String soundEqOn(String preset) {
    return '开启 · $preset';
  }

  @override
  String soundEqOnWithAutoEq(String preset) {
    return '开启 · $preset + AutoEq';
  }

  @override
  String get soundEqOff => '关闭 · 声音保持原样';

  @override
  String get soundPresetsLabel => '预设';

  @override
  String get soundPresetFlat => '平直';

  @override
  String get soundPresetBass => '低音增强';

  @override
  String get soundPresetVocal => '人声';

  @override
  String get soundPresetTreble => '高音增强';

  @override
  String get soundPresetClassical => '古典';

  @override
  String get soundPresetNight => '深夜';

  @override
  String get soundPresetCustom => '自定义';

  @override
  String soundPresetReplacedCustom(String preset) {
    return '$preset 替换了你的“自定义”控制点。';
  }

  @override
  String get soundSourceResponse => '响应曲线';

  @override
  String soundSourceParametric(int count, int max) {
    return '参量 · $count / $max 个点';
  }

  @override
  String soundAutoEqChip(String model, String source) {
    return 'AutoEq · $model（$source）';
  }

  @override
  String get soundAutoEqRemove => '移除';

  @override
  String get soundBass => '低音';

  @override
  String get soundTreble => '高音';

  @override
  String get soundPreamp => '前级增益';

  @override
  String get soundPreampAuto => '自动';

  @override
  String soundDbValue(String value) {
    return '$value dB';
  }

  @override
  String get soundPreampCaption => '前级增益会调低整体音量，为提升留出空间。“自动”会替你设置。';

  @override
  String soundPointHint(int max) {
    return '点按曲线图添加点（最多 $max 个）。拖动可移动，双指捏合可调宽窄。';
  }

  @override
  String soundPointSummary(String frequency, String gain, String q) {
    return '$frequency · $gain · Q $q';
  }

  @override
  String soundPointLabel(int number, String summary) {
    return '点 $number：$summary';
  }

  @override
  String soundRemovePoint(int number) {
    return '移除点 $number';
  }

  @override
  String get soundWidth => '宽度（Q）';

  @override
  String get soundWidthWide => '宽';

  @override
  String get soundWidthNarrow => '窄';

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
  String get soundDistortsAbove => '高于此线会失真';

  @override
  String get soundHeadroom => '余量';

  @override
  String soundPointTooltip(String frequency, String gain) {
    return '$frequency · $gain';
  }

  @override
  String soundPinchWider(String q) {
    return 'Q $q · 更宽';
  }

  @override
  String soundPinchNarrower(String q) {
    return 'Q $q · 更窄';
  }

  @override
  String get soundReleaseToRemove => '松开即可移除';

  @override
  String soundMaxPoints(int max) {
    return '最多 $max 个点。移除一个才能再添加。';
  }

  @override
  String get soundPointRemoved => '已移除点';

  @override
  String get soundClipTitle => '部分歌曲可能失真。';

  @override
  String soundClipBody(String amount) {
    return '限幅器会压住峰值，也可将前级增益降低 $amount dB。';
  }

  @override
  String get soundLowerPreamp => '降低前级增益';

  @override
  String soundPreampLowered(String value) {
    return '前级增益已降至 $value dB';
  }

  @override
  String get soundFindHeadphones => '查找你的耳机';

  @override
  String get soundFindHeadphonesSubtitle => 'AutoEq 校正你耳机型号的声音。可离线使用。';

  @override
  String get soundAutoEqSpeakerNote => '仅适用于耳机，不适用于手机扬声器。';

  @override
  String get soundHeadphoneCorrection => '耳机校正';

  @override
  String get soundCorrectionRemoved => '已移除耳机校正';

  @override
  String soundAutoEqOn(String output, String model) {
    return '已为$output开启 AutoEq：$model';
  }

  @override
  String get soundLevelling => '音量平衡';

  @override
  String get soundLevellingSubtitle => '让轻和响的歌曲以相近音量播放';

  @override
  String get soundTarget => '目标';

  @override
  String get soundTargetLabel => '目标响度';

  @override
  String get soundTargetQuiet => '安静';

  @override
  String get soundTargetNormal => '正常';

  @override
  String get soundTargetLoud => '响亮';

  @override
  String get soundTargetCaption => 'LUFS 是衡量歌曲平均听感响度的单位。';

  @override
  String get soundSoftening => '压低过响部分';

  @override
  String get soundSofteningSubtitle => '同时让歌曲内部过响的部分更均匀';

  @override
  String get soundFooter => '每个输出设备的更改分别保存。';

  @override
  String get soundResetOutput => '重置此输出设备';

  @override
  String soundResetDone(String output) {
    return '$output已恢复默认声音';
  }

  @override
  String get soundForgetHint => '长按蓝牙设备可忘记它。';

  @override
  String get soundForgetDevice => '忘记此设备';

  @override
  String soundForgot(String output) {
    return '已忘记 $output 及其声音设置';
  }

  @override
  String soundForgetRefused(String output) {
    return '$output正在播放，无法忘记。';
  }

  @override
  String soundNewDevice(String output) {
    return '$output已连接。它从平直设置开始，使用自己的设置。';
  }

  @override
  String get soundCopySettings => '复制设置';

  @override
  String soundCopyTitle(String output) {
    return '将设置复制到$output';
  }

  @override
  String get soundCopySubtitle => '均衡器、耳机校正和音量平衡。之后仍可更改。';

  @override
  String get soundCopyEqOff => '均衡器关闭';

  @override
  String soundCopyWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String soundCopyWithLevelling(String sound, String target) {
    return '$sound · 音量平衡 $target';
  }

  @override
  String soundCopied(String from, String to) {
    return '已将$from的设置复制到$to';
  }

  @override
  String get soundSettingsLevelling => '音量平衡';

  @override
  String get soundSettingsLevellingSubtitle => '让轻和响的歌曲以相近音量播放';

  @override
  String get soundSettingsGroup => '声音';

  @override
  String autoEqSubtitle(String output) {
    return '为$output校正耳机声音。测量数据来自 AutoEq 项目。';
  }

  @override
  String get autoEqSearchHint => '耳机型号，如 HD 600';

  @override
  String get autoEqSearchLabel => '搜索耳机型号';

  @override
  String get autoEqPopular => '热门型号';

  @override
  String get autoEqResults => '搜索结果';

  @override
  String autoEqRowSubtitle(String fit, String source, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个滤波器');
    return '$fit · $source 测量 · $_temp0';
  }

  @override
  String get autoEqFitOverEar => '头戴式';

  @override
  String get autoEqFitInEar => '入耳式';

  @override
  String get autoEqFitEarbud => '半入耳式';

  @override
  String get autoEqApplied => '已启用';

  @override
  String autoEqNoMatch(String query) {
    return '没有匹配“$query”的耳机';
  }

  @override
  String get autoEqNoMatchHint => '检查拼写，或搜索品牌名。';

  @override
  String autoEqShowingFirst(int count) {
    return '显示前 $count 个。继续输入可缩小范围。';
  }

  @override
  String get autoEqLoading => '正在加载耳机型号';

  @override
  String get autoEqLoadFailed => '无法加载耳机列表';

  @override
  String get autoEqCredit =>
      'AutoEq 由 Jaakko Pasanen 制作（MIT 许可证）。测量数据来自 oratory1990、crinacle 等评测者。';

  @override
  String get playlistImportMenu => '导入歌单';

  @override
  String playlistImportedTitle(String name) {
    return '已导入“$name”';
  }

  @override
  String playlistImportSummaryMissing(int found, int total, int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: ' $total 首歌曲中的 $found 首',
    );
    String _temp1 = intl.Intl.pluralLogic(missing, locale: localeName, other: '$missing 首歌曲');
    return '找到$_temp0。$_temp1不在这部手机上。';
  }

  @override
  String playlistImportSummaryAllFound(int found, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: ' $total 首歌曲中的 $found 首',
    );
    String _temp1 = intl.Intl.pluralLogic(total, locale: localeName, other: '全部', one: '它');
    return '找到$_temp0。$_temp1在这部手机上。';
  }

  @override
  String playlistImportNameClash(String baseName, String name) {
    return '你已经有一个叫“$baseName”的歌单，因此这个命名为“$name”。';
  }

  @override
  String get playlistImportRename => '重命名';

  @override
  String get playlistImportMissingHeader => '不在这部手机上';

  @override
  String playlistImportMissingNoteMade(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: '它们未加入歌单。请将它们',
      one: '它未加入歌单。请将它',
    );
    return '$_temp0复制到 Music 文件夹，然后重新导入该文件。';
  }

  @override
  String playlistImportMissingNoteNothing(int missing) {
    String _temp0 = intl.Intl.pluralLogic(missing, locale: localeName, other: '它们', one: '它');
    return '请将$_temp0复制到 Music 文件夹，然后重新导入该文件。';
  }

  @override
  String get playlistImportNothingTitle => '未导入任何内容';

  @override
  String playlistImportNothingSummary(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '“$name”中的 $total 首歌曲都不在这部手机上。',
      one: '“$name”中唯一的歌曲不在这部手机上。',
    );
    return '$_temp0';
  }

  @override
  String playlistImportUnreadableTitle(String fileName) {
    return '无法读取“$fileName”';
  }

  @override
  String get playlistImportUnreadableSummary => '文件可能已损坏或为空。未创建歌单。';

  @override
  String get playlistImportDone => '完成';

  @override
  String get playlistImportOpen => '打开歌单';

  @override
  String get playlistImportOk => '确定';

  @override
  String playlistImportNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get playlistImportFallbackName => '歌单';

  @override
  String get playlistImportFailed => '无法导入歌单。';

  @override
  String get playlistImportTryAgain => '重试';

  @override
  String get backupSettingsGroup => '备份';

  @override
  String get backupSettingsRowTitle => '备份歌单和设置';

  @override
  String get backupSettingsRowSubtitle => '备份到你能看到的文件夹';

  @override
  String get backupSettingsRowFailed => '上次备份失败。点按修复。';

  @override
  String get backupRestoreRowTitle => '从备份恢复';

  @override
  String get backupPageTitle => '备份';

  @override
  String get backupStatusSafeTitle => '你的歌单和设置已备份';

  @override
  String get backupStatusOffTitle => '自动备份已关闭';

  @override
  String backupStatusLastBody(String when, String folder) {
    return '上次备份：$when。文件位于 $folder，任何文件管理器都能看到。';
  }

  @override
  String get backupStatusNoneTitle => '还没有备份';

  @override
  String get backupStatusNoneAutoBody => '当你有了歌单、收藏或评分后，应用会自动创建第一个备份。';

  @override
  String get backupStatusNoneNoFolderBody => '请先在手机上选择一个文件夹。备份会保存在那里。';

  @override
  String get backupStatusNoneOffBody => '自动备份已关闭。现在创建一个备份，妥善保存歌单和设置。';

  @override
  String get backupStatusFailedTitle => '上次备份失败';

  @override
  String backupStatusFailedBody(String folder) {
    return '无法备份。应用无法保存到 $folder。文件夹可能已删除，或 SD 卡已取出。手机上的歌单和设置完好无损。';
  }

  @override
  String get backupChooseFolder => '选择文件夹';

  @override
  String get backupTryAgain => '重试';

  @override
  String get backupNow => '立即备份';

  @override
  String get backupNowBusy => '正在备份…';

  @override
  String get backupAutoHeader => '自动备份';

  @override
  String get backupAutoSwitch => '自动备份';

  @override
  String backupAutoDailySubtitle(int count) {
    return '每天一次，应用关闭时也会进行。保留最近 $count 个备份。';
  }

  @override
  String backupAutoWeeklySubtitle(int count) {
    return '每周一次，应用关闭时也会进行。保留最近 $count 个备份。';
  }

  @override
  String get backupAutoOffSubtitle => '已关闭。使用“立即备份”手动创建。';

  @override
  String get backupAutoNoFolderSubtitle => '选择文件夹后开始';

  @override
  String get backupAutoOffNoFolderSubtitle => '已关闭';

  @override
  String get backupHowOften => '频率';

  @override
  String get backupEveryDay => '每天';

  @override
  String get backupEveryWeek => '每周';

  @override
  String get backupFolderSubtitle => '备份文件夹';

  @override
  String get backupFolderCantSave => '无法保存到这里';

  @override
  String get backupFolderNone => '还没有选择文件夹';

  @override
  String get backupFolderChange => '更改';

  @override
  String get backupFolderChoose => '选择';

  @override
  String get backupHoldsHeader => '备份包含的内容';

  @override
  String get backupHoldsPlaylists => '歌单';

  @override
  String get backupHoldsFavourites => '收藏';

  @override
  String get backupHoldsRatings => '评分';

  @override
  String get backupHoldsTagFixes => '标签修正';

  @override
  String get backupHoldsAnalysis => '歌曲分析';

  @override
  String backupAnalysisSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$_temp0';
  }

  @override
  String get backupAnalysisNone => '暂无';

  @override
  String get backupAnalysisAddedNote => '添加到这部手机上尚未分析的歌曲';

  @override
  String get backupAnalysisSomeNote => '其余歌曲已分析、已更改或不在这部手机上';

  @override
  String get backupAnalysisZeroNote => '这些歌曲已分析、已更改或不在这部手机上';

  @override
  String get backupHoldsChords => '和弦';

  @override
  String backupChordsSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$_temp0';
  }

  @override
  String get backupChordsNone => '暂无';

  @override
  String get backupChordsAddedNote => '添加到这部手机上还没有和弦的歌曲';

  @override
  String get backupChordsSomeNote => '其余歌曲在这部手机上已有和弦，或不在手机上';

  @override
  String get backupChordsZeroNote => '这些歌曲在这部手机上已有和弦，或不在手机上';

  @override
  String get backupHoldsSettings => '设置';

  @override
  String get backupHoldsAll => '全部';

  @override
  String get backupHoldsSounds => '你的声音方案';

  @override
  String get backupHoldsSoundsNote => '你在 EQ & FX 中的自定义方案';

  @override
  String backupSoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个方案',
      zero: '无',
    );
    return '$_temp0';
  }

  @override
  String get backupHoldsProgressions => '你的和弦进行';

  @override
  String backupProgressionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个和弦进行',
      zero: '无',
    );
    return '$_temp0';
  }

  @override
  String get backupMusicNotCopied => '不会复制你的音乐文件。它们保留在原处。';

  @override
  String backupBeforeRestoreTitle(String when) {
    return '$when · 恢复前';
  }

  @override
  String get backupRecentHeader => '最近的备份';

  @override
  String backupRecentNone(String fileName) {
    return '备份会显示在这里，文件名类似 $fileName。';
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
    return '今天 $time';
  }

  @override
  String backupWhenYesterday(String time) {
    return '昨天 $time';
  }

  @override
  String backupWhenDay(String date, String time) {
    return '$date $time';
  }

  @override
  String backupWhenTodayInSentence(String time) {
    return '今天 $time';
  }

  @override
  String backupWhenYesterdayInSentence(String time) {
    return '昨天 $time';
  }

  @override
  String get backupOpenRestoreSubtitle => '选择一个备份，先查看它包含的内容';

  @override
  String backupSavedSnack(String folder, String fileName) {
    return '已备份到 $folder/$fileName';
  }

  @override
  String get backupNothingToSaveSnack => '还没有可备份的内容。请先创建歌单、添加收藏或给歌曲评分。';

  @override
  String get backupUnchangedSnack => '自上次备份后没有变化，因此无需新文件。';

  @override
  String backupFailedSnack(String folder) {
    return '无法备份。应用无法保存到 $folder。';
  }

  @override
  String backupFolderShownSnack(String folder) {
    return '正在显示 $folder 中的备份';
  }

  @override
  String backupFolderChangedSnack(String folder) {
    return '新备份保存到 $folder。旧备份保留在原处。';
  }

  @override
  String backupFolderPickedSnack(String folder) {
    return '备份保存到 $folder';
  }

  @override
  String get backupRestoreIntro => '选择一个备份。更改任何内容前，你会先看到它包含什么。';

  @override
  String backupRestoreInFolder(String folder) {
    return '$folder 中';
  }

  @override
  String get backupChooseFile => '选择备份文件…';

  @override
  String get backupChooseFileSubtitle => '来自其他文件夹，或旧手机的备份';

  @override
  String backupRestoreNoneTitle(String folder) {
    return '$folder 中没有备份';
  }

  @override
  String get backupRestoreNoneBody => '旧手机的备份可能在其他文件夹，例如 Download。';

  @override
  String get backupRestoreNoFolderTitle => '还没有选择备份文件夹';

  @override
  String get backupRestoreNoFolderBody => '选择备份所在的文件夹，或选择单个备份文件。';

  @override
  String backupRestoreListFailed(String folder) {
    return '应用无法打开 $folder';
  }

  @override
  String get backupChangeFolder => '更改文件夹';

  @override
  String get backupRestoreListFailedBody => '请改为选择备份文件。';

  @override
  String get backupRestoreConfirmTitle => '恢复此备份？';

  @override
  String backupRestoreFileLine(String when, String fileName) {
    return '$when · $fileName';
  }

  @override
  String get backupRestoreWarningStrong => '这会替换你当前的歌单、收藏、评分、标签修正和设置。';

  @override
  String get backupRestoreWarningStrongWithSounds => '这会替换你当前的歌单、收藏、评分、标签修正、设置和 EQ & FX 中的自定义方案。';

  @override
  String get backupRestoreWarningStrongWithProgressions =>
      '这会替换你当前的歌单、收藏、评分、标签修正、设置、EQ & FX 中的自定义方案和自定义和弦进行。';

  @override
  String get backupRestoreWarningRest => '你的音乐文件不受影响。应用会先备份当前状态，方便你退回。';

  @override
  String get backupCancel => '取消';

  @override
  String get backupRestoreAction => '恢复';

  @override
  String get backupRestoring => '正在恢复…';

  @override
  String get backupWrongNotBackupTitle => '这不是本应用的备份';

  @override
  String backupWrongNotBackupBody(String fileName) {
    return '“$fileName”中没有本应用能读取的歌单或设置。';
  }

  @override
  String get backupWrongDamagedTitle => '此备份已损坏';

  @override
  String backupWrongDamagedBody(String fileName) {
    return '无法打开“$fileName”。它可能在复制时被截断了。';
  }

  @override
  String get backupWrongNewerTitle => '此备份来自更新版本的应用';

  @override
  String backupWrongNewerBody(String fileName) {
    return '请更新应用，然后重新尝试“$fileName”。';
  }

  @override
  String get backupNothingChangedTitle => '未做任何更改';

  @override
  String get backupNothingChangedBody => '你的歌单、收藏、评分、笔记、标签修正、设置、EQ & FX 中的自定义方案和自定义和弦进行保持原样。';

  @override
  String get backupChooseAnother => '另选一个';

  @override
  String get backupOk => '确定';

  @override
  String backupOpenFailedSnack(String fileName) {
    return '无法打开 $fileName。请重试。';
  }

  @override
  String get backupRestoreFailedSnack => '无法恢复。未做任何更改。';

  @override
  String get backupDoneTitle => '备份已恢复';

  @override
  String backupDoneFrom(String when, String fileName) {
    return '来自 $when · $fileName';
  }

  @override
  String get backupDoneWhatCameBack => '已恢复的内容';

  @override
  String get backupDoneMusicNotTouched => '你的音乐文件未受影响。';

  @override
  String get backupDoneFoldersNotInBackup => '备份中不包含你选择的音乐文件夹。你可以在“设置 › 音乐文件夹”中查看。';

  @override
  String get backupUndoRestore => '撤销恢复';

  @override
  String get backupDone => '完成';

  @override
  String get backupUndoFailedSnack => '无法撤销恢复';

  @override
  String get backupUndoneSnack => '已回到恢复前的状态';

  @override
  String get backupUndoneAnalysisStaysSnack => '已回到之前的状态。歌曲分析会保留。';

  @override
  String get backupUndoneAnalysisAndChordsStaySnack => '已回到之前的状态。歌曲分析与和弦会保留。';

  @override
  String get backupUndoneChordsStaySnack => '已回到之前的状态。和弦会保留。';

  @override
  String get backupMissingHeader => '不在这部手机上';

  @override
  String backupMissingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '备份中有 $count 首歌曲不在这部手机上。与其相关的内容未恢复：',
    );
    return '$_temp0';
  }

  @override
  String get backupMissingPlaylistSongs => '歌单中的歌曲';

  @override
  String get backupMissingPlays => '播放记录';

  @override
  String backupMissingSong(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String backupMissingShowAll(int count) {
    return '显示全部 $count 首';
  }

  @override
  String get tagEditorMenuItem => '编辑标签';

  @override
  String get tagEditorEditAlbum => '编辑标签';

  @override
  String tagEditorEditAlbumLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '编辑全部 $count 首歌曲的标签',
      one: '编辑这首歌曲的标签',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorTitleOne => '编辑标签';

  @override
  String tagEditorTitleMany(int count) {
    return '编辑 $count 首歌曲';
  }

  @override
  String get tagEditorSave => '保存';

  @override
  String tagEditorSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$_temp0';
  }

  @override
  String get tagEditorPickedSongs => '所选歌曲';

  @override
  String tagEditorShowAllSongs(int count) {
    return '显示全部 $count 首歌曲';
  }

  @override
  String get tagEditorShowFewer => '收起';

  @override
  String get tagEditorBackupNoteTitle => '会保留备份';

  @override
  String tagEditorBackupNoteBody(String folder) {
    return '更改任何文件前，旧标签会复制到 $folder。保存后也可立即撤销。';
  }

  @override
  String get tagEditorBackupNoteNoFolder => '更改任何文件前，旧标签会复制到你的备份文件夹。保存时再选择该文件夹。保存后也可立即撤销。';

  @override
  String get tagEditorTagsHeader => '标签';

  @override
  String get tagEditorFieldTitle => '标题';

  @override
  String get tagEditorFieldArtist => '艺人';

  @override
  String get tagEditorFieldAlbum => '专辑';

  @override
  String get tagEditorFieldAlbumArtist => '专辑艺人';

  @override
  String get tagEditorFieldGenre => '流派';

  @override
  String get tagEditorFieldYear => '年份';

  @override
  String get tagEditorFieldTrackNumber => '音轨号';

  @override
  String get tagEditorChanged => '已更改';

  @override
  String tagEditorRevert(String field) {
    return '撤销对$field的更改';
  }

  @override
  String tagEditorWas(String value) {
    return '原值：“$value”';
  }

  @override
  String tagEditorForAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '应用于全部 $count 首歌曲',
      two: '应用于两首歌曲',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixed(String values, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '每首歌不同：$values。输入内容可为全部 $count 首设置相同的值。',
      two: '每首歌不同：$values。输入内容可为两首设置相同的值。',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixedMore(String shown, int count) {
    return '$shown 等，另有 $count 个';
  }

  @override
  String tagEditorQuoted(String value) {
    return '“$value”';
  }

  @override
  String get tagEditorEmptyValue => '（空）';

  @override
  String tagEditorMixedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '每首歌保留各自的标题。仅在要让全部 $count 首同名时输入。',
      two: '每首歌保留各自的标题。仅在要让两首同名时输入。',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepDifferent => '保留不同的值';

  @override
  String get tagEditorNoYear => '无年份';

  @override
  String get tagEditorNoTrackNumber => '无音轨号';

  @override
  String get tagEditorTrackKeepsOwn => '各首保留原值';

  @override
  String tagEditorTrackNow(String values) {
    return '当前：$values。';
  }

  @override
  String tagEditorTrackNowSomeWithout(String values, int count) {
    return '当前：$values（$count 首没有）。';
  }

  @override
  String get tagEditorTrackAlone => '要更改音轨号，请单独编辑那首歌。';

  @override
  String get tagEditorEmpty => '空';

  @override
  String get tagEditorYearError => '请输入 4 位年份，如 2016';

  @override
  String get tagEditorTrackNumberError => '请输入音轨号，如 3 或 3/12';

  @override
  String tagEditorRemoveJunk(String part) {
    return '从标题中移除“$part”？';
  }

  @override
  String get tagEditorRemove => '移除';

  @override
  String tagEditorSplitArtistsAsk(int count) {
    return '看起来是 $count 位艺人。要拆分开，让每位都有自己的艺人页吗？';
  }

  @override
  String tagEditorSplitGenresAsk(int count) {
    return '看起来是 $count 个流派。要拆分吗？';
  }

  @override
  String get tagEditorSplitArtistsNote => '仅为建议：有些名称本身带逗号、& 或 /，如 AC/DC 或 Earth, Wind & Fire。';

  @override
  String get tagEditorSplitGenresNote => '仅为建议：有些流派本身带 / 或 &，如 R&B 或 Drum & Bass。';

  @override
  String tagEditorSplitIntoArtists(int count) {
    return '拆分为 $count 位艺人';
  }

  @override
  String get tagEditorSplit => '拆分';

  @override
  String tagEditorSplitEachArtistsAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首歌曲在一个名称里包含多位艺人，如“$example”。',
    );
    return '$_temp0';
  }

  @override
  String tagEditorSplitEachGenresAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首歌曲在一个名称里包含多个流派，如“$example”。',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorSplitEach => '逐首拆分';

  @override
  String tagEditorWillSplitArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '将为 $count 首歌曲拆分艺人。');
    return '$_temp0';
  }

  @override
  String tagEditorWillSplitGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '将为 $count 首歌曲拆分流派。');
    return '$_temp0';
  }

  @override
  String get tagEditorDontSplit => '不拆分';

  @override
  String tagEditorArtistsLabel(int count) {
    return '艺人 · $count';
  }

  @override
  String tagEditorGenresLabel(int count) {
    return '流派 · $count';
  }

  @override
  String tagEditorSavedAsArtists(int count) {
    return '在文件中保存为 $count 位独立艺人。';
  }

  @override
  String tagEditorSavedAsGenres(int count) {
    return '在文件中保存为 $count 个独立流派。';
  }

  @override
  String get tagEditorJoin => '合并为一个名称';

  @override
  String get tagEditorAiNote => 'AI 标签（风格、心情、乐器、语言）不在这里编辑。请在正在播放 › 歌曲信息中点按某个标签，使用“有误？”。';

  @override
  String get tagEditorDiscardTitle => '放弃更改？';

  @override
  String tagEditorDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '对 $count 首歌曲的更改尚未保存。文件保持原样。',
      one: '对这首歌曲的更改尚未保存。文件保持原样。',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepEditing => '继续编辑';

  @override
  String get tagEditorDiscard => '放弃';

  @override
  String tagEditorConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '将更改保存到 $count 个文件？',
      one: '将更改保存到此文件？',
    );
    return '$_temp0';
  }

  @override
  String tagEditorAlreadyMatch(String what, int count) {
    return '$what · $count 首已一致';
  }

  @override
  String tagEditorPickedSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '所选 $count 首歌曲');
    return '$_temp0';
  }

  @override
  String tagEditorLineLabel(String field, String songs) {
    return '$field · $songs';
  }

  @override
  String tagEditorSplitInto(int count, String names) {
    return '拆分为 $count 个：$names';
  }

  @override
  String tagEditorJoinedBack(String name) {
    return '合并回一个名称：$name';
  }

  @override
  String get tagEditorSplitSeparateArtists => '拆分为独立艺人';

  @override
  String get tagEditorSplitSeparateGenres => '拆分为独立流派';

  @override
  String get tagEditorRemoved => '已移除';

  @override
  String get tagEditorBackedUpFirst => '先备份旧标签';

  @override
  String tagEditorBackedUpTo(String path) {
    return '备份到 $path。你的 AI 标签修正不变。';
  }

  @override
  String get tagEditorCancel => '取消';

  @override
  String tagEditorSaveFiles(int count) {
    return '保存 $count 个文件';
  }

  @override
  String get tagEditorSaving => '正在保存…';

  @override
  String tagEditorSavingProgress(int done, int total) {
    return '正在保存 $done / $total 个文件…';
  }

  @override
  String get tagEditorSavedOne => '已保存。旧标签已备份。';

  @override
  String tagEditorSavedMany(int count) {
    return '已保存 $count 个文件。旧标签已备份。';
  }

  @override
  String get tagEditorUndoneOne => '已撤销。文件恢复了旧标签。';

  @override
  String tagEditorUndoneMany(int count) {
    return '已撤销。$count 个文件恢复了旧标签。';
  }

  @override
  String tagEditorUndonePartly(int left, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '已撤销 $done / $total 个文件。其余保留新标签。',
      one: '已撤销 $done / $total 个文件。另一个保留新标签。',
    );
    return '$_temp0';
  }

  @override
  String tagEditorUndoFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '无法撤销。文件保留新标签。');
    return '$_temp0';
  }

  @override
  String tagEditorResultTitle(int saved, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: ' $total 首歌曲中的 $saved 首',
    );
    return '已保存$_temp0';
  }

  @override
  String tagEditorResultSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首无法更改，保持原样。');
    return '$_temp0';
  }

  @override
  String get tagEditorNothingChangedTitle => '没有歌曲被更改';

  @override
  String tagEditorNothingChangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首歌曲都无法更改，保持原样。',
      one: '无法更改这首歌曲，保持原样。',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCouldntChangeHeader => '无法更改';

  @override
  String tagEditorResultBackupTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已保存的 $count 首歌曲的旧标签已备份',
      one: '已保存歌曲的旧标签已备份',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultBackupBody(String path) {
    return '备份到 $path。撤销可将其放回。';
  }

  @override
  String get tagEditorOk => '确定';

  @override
  String get tagEditorNoFolderTitle => '请先选择备份文件夹';

  @override
  String get tagEditorNoFolderBody => '更改任何文件前，旧标签会复制到那里，方便你放回。';

  @override
  String get tagEditorFolderFailedTitle => '无法备份旧标签';

  @override
  String get tagEditorFolderFailedBody => '未做任何更改。无法使用备份文件夹。请选择其他文件夹，然后重新保存。';

  @override
  String get tagEditorChooseFolder => '选择文件夹';

  @override
  String tagEditorProblemFileType(String type) {
    return '$type 文件。应用无法向这种文件类型写入标签。';
  }

  @override
  String get tagEditorProblemStorage => '位于 SD 卡上，此应用无权更改。';

  @override
  String get tagEditorProblemAndroidTooOld => '这部手机运行 Android 10 或更早版本。应用从 Android 11 起才能更改文件。';

  @override
  String get tagEditorProblemSpace => '手机可用空间不足，无法安全地更改此文件。';

  @override
  String get tagEditorProblemAccess => '你未允许应用更改此文件。';

  @override
  String get tagEditorProblemNotFound => '文件不见了。可能已被移动或删除。';

  @override
  String get tagEditorProblemRead => '无法读取文件的标签。';

  @override
  String get tagEditorProblemWrite => '写入新标签失败。';

  @override
  String get tagEditorProblemVerify => '读回的新标签与预期不符。';

  @override
  String tagEditorProblemRestore(String path) {
    return '写入失败，且无法放回旧文件。旧歌曲位于 $path。';
  }

  @override
  String get tagEditorProblemRestoreKept => '写入失败，且无法放回旧文件。应用保留了旧歌曲，下次打开时会询问是否放回。';

  @override
  String get tagEditorProblemBrokenEarlier => '应用在保存这首歌时被关闭，这首歌尚未放回。';

  @override
  String get tagEditorFieldLyrics => '歌词';

  @override
  String get tagEditorLyricsHeader => '歌词';

  @override
  String get tagEditorNoLyrics => '没有歌词。在此输入或粘贴。';

  @override
  String get tagEditorKeepEachLyrics => '保留每首歌的歌词';

  @override
  String get tagEditorLyricsHelp => '纯文本，保存在音乐文件内。';

  @override
  String get tagEditorLyricsFileWins => '保存在音乐文件内。Suzu 显示这首歌的 .lrc 文件，而不是这段文字。';

  @override
  String get tagEditorTimedLyricsWin => '保存在音乐文件内。Suzu 显示这首歌带时间轴的歌词，而不是这段文字。';

  @override
  String tagEditorLyricsMixed(int count, int total) {
    return '$total 首中有 $count 首有歌词。输入内容可替换全部 $total 首的歌词。';
  }

  @override
  String tagEditorNewLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '新歌词，$count 行');
    return '$_temp0';
  }

  @override
  String get tagEditorCoverHeader => '封面';

  @override
  String get tagEditorFieldCover => '封面';

  @override
  String get tagEditorCoverInFile => '文件中的封面';

  @override
  String get tagEditorCoverInFileBody => '保存在歌曲内的图片';

  @override
  String get tagEditorNoCoverInFile => '文件中无封面';

  @override
  String get tagEditorNoCoverInFileBody => '应用显示默认封面';

  @override
  String get tagEditorKeepEachCover => '保留每首歌的封面';

  @override
  String tagEditorCoverCount(int count, int total) {
    return '$total 首中有 $count 首有封面';
  }

  @override
  String get tagEditorChooseImage => '选择图片…';

  @override
  String get tagEditorChooseImageBody => '来自你的照片';

  @override
  String get tagEditorImagePicked => '已从照片中选择';

  @override
  String get tagEditorRemoveCover => '移除封面';

  @override
  String get tagEditorRemoveCoverBody => '改为显示默认封面';

  @override
  String get tagEditorNewCover => '新图片';

  @override
  String get tagEditorCoverRemoved => '已移除。显示默认封面。';

  @override
  String get trimSongMenu => '裁剪歌曲';

  @override
  String get trimSongTitle => '裁剪歌曲';

  @override
  String get trimSongSave => '保存';

  @override
  String trimSongFacts(String artist, String length, String type) {
    return '$artist · $length · $type';
  }

  @override
  String get trimSongHint => '拖动两个滑块选择要保留的部分。双指开合可缩放。';

  @override
  String get trimSongReading => '正在读取歌曲…';

  @override
  String get trimSongWaveformFailed => '无法读取这首歌的声音。';

  @override
  String get trimSongWaveformFailedBody => '文件可能已损坏。歌曲仍可像之前一样播放。';

  @override
  String get trimSongTryAgain => '重试';

  @override
  String trimSongUnsupported(String type) {
    return '暂时无法裁剪 $type 文件。';
  }

  @override
  String trimSongUnsupportedFile(String type) {
    return '无法裁剪这个 $type 文件。';
  }

  @override
  String get trimSongUnsupportedBody => '大多数 MP3、WAV、M4A、FLAC、OGG 和 Opus 歌曲都可以裁剪。';

  @override
  String get trimSongAndroidTooOld => '裁剪歌曲需要 Android 11 或更高版本。';

  @override
  String trimSongAndroidTooOldBody(String version) {
    return '这部手机运行 Android $version。歌曲仍可像之前一样播放。';
  }

  @override
  String get trimSongStartHandle => '保留部分的开头';

  @override
  String get trimSongEndHandle => '保留部分的结尾';

  @override
  String trimSongStartValue(String time) {
    return '开头 $time';
  }

  @override
  String trimSongEndValue(String time) {
    return '结尾 $time';
  }

  @override
  String get trimSongPlayFromView => '从当前可见部分的中间播放';

  @override
  String trimSongKeptEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: ' $secondsString 秒');
    return '将保留部分前移$_temp0';
  }

  @override
  String trimSongKeptLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: ' $secondsString 秒');
    return '将保留部分后移$_temp0';
  }

  @override
  String get trimSongZoomOut => '缩小';

  @override
  String get trimSongZoomIn => '放大';

  @override
  String get trimSongInView => '当前可见的歌曲部分';

  @override
  String trimSongRange(String start, String end) {
    return '$start 至 $end';
  }

  @override
  String get trimSongStart => '开头';

  @override
  String get trimSongEnd => '结尾';

  @override
  String get trimSongNewLength => '新时长';

  @override
  String trimSongOldLength(String length) {
    return '原为 $length';
  }

  @override
  String get trimSongPlay => '播放';

  @override
  String trimSongPlayLast(int seconds) {
    return '播放最后 $seconds 秒';
  }

  @override
  String get trimSongStop => '停止';

  @override
  String get trimSongTapTip => '点按保留部分内部即可从该处播放。';

  @override
  String get trimSongFineTune => '微调';

  @override
  String trimSongStepBack(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '−$secondsString 秒';
  }

  @override
  String trimSongStepForward(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '+$secondsString 秒';
  }

  @override
  String trimSongStartEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: ' $secondsString 秒');
    return '将开头前移$_temp0';
  }

  @override
  String trimSongStartLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: ' $secondsString 秒');
    return '将开头后移$_temp0';
  }

  @override
  String trimSongEndEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: ' $secondsString 秒');
    return '将结尾前移$_temp0';
  }

  @override
  String trimSongEndLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: ' $secondsString 秒');
    return '将结尾后移$_temp0';
  }

  @override
  String trimSongConfirmTitle(String title, String length) {
    return '将“$title”裁剪为 $length？';
  }

  @override
  String get trimSongConfirmBody => '裁掉的部分将从文件中永久移除。';

  @override
  String get trimSongKeeps => '保留';

  @override
  String get trimSongLength => '时长';

  @override
  String trimSongLengthChange(String oldLength, String newLength) {
    return '$oldLength → $newLength';
  }

  @override
  String get trimSongCancel => '取消';

  @override
  String get trimSongConfirmCut => '裁剪并保存';

  @override
  String get trimSongTrimming => '正在裁剪…';

  @override
  String trimSongDone(String title, String oldLength, String newLength) {
    return '已裁剪“$title” · $oldLength → $newLength';
  }

  @override
  String trimSongFailed(String title) {
    return '无法裁剪“$title”。';
  }

  @override
  String get trimSongFileUnchanged => '文件未更改。';

  @override
  String get trimSongNoSpace => '手机可用空间不足，无法安全地裁剪这首歌。';

  @override
  String trimSongRestoreFailed(String path) {
    return '写入失败，且无法放回旧文件。旧歌曲位于 $path。';
  }

  @override
  String get trimSongRestoreKept => '写入失败，且无法放回旧文件。应用保留了旧歌曲，下次打开时会询问是否放回。';

  @override
  String get trimSongBrokenEarlier => '应用在保存这首歌时被关闭，这首歌尚未放回。';

  @override
  String songRescueTitle(String title) {
    return '应用在保存“$title”时被关闭';
  }

  @override
  String get songRescueBody => '歌曲文件不完整。应用仍保有之前的完整歌曲。';

  @override
  String get songRescuePutBack => '放回歌曲';

  @override
  String get songRescuePuttingBack => '正在放回…';

  @override
  String get songRescueNotNow => '暂时不用';

  @override
  String songRescueDone(String title) {
    return '“$title”已恢复原样';
  }

  @override
  String songRescueDoneOtherFile(String title, String path) {
    return '“$title”已恢复原样。原先占用其位置的文件位于 $path。';
  }

  @override
  String songRescueFailedTitle(String title) {
    return '无法放回“$title”';
  }

  @override
  String songRescueSavedTitle(String title) {
    return '“$title”已保存在另一个文件夹';
  }

  @override
  String songRescueCopyAt(String path) {
    return '无法放回原位置。完整的歌曲位于 $path。';
  }

  @override
  String get songRescueCopyKept => '应用保留了旧歌曲，下次打开时会再次询问。';

  @override
  String songRescueOtherFileAt(String path) {
    return '原先占用其位置的文件位于 $path。';
  }

  @override
  String get songRescueOk => '确定';

  @override
  String get trimSongOk => '确定';

  @override
  String get whatsNewTitle => '新功能';

  @override
  String whatsNewRowSubtitle(String version) {
    return '版本 $version';
  }

  @override
  String get whatsNewPromiseTitle => '我们的承诺：任何更新都不会移除功能';

  @override
  String get whatsNewPromiseBody => '大的界面改版始终由你选择，在你切换之前保持当前布局。';

  @override
  String whatsNewVersion(String version) {
    return '版本 $version';
  }

  @override
  String get whatsNewFooter => '这里列出每个版本及其变化。';

  @override
  String get settingsGroupCar => '车载和蓝牙';

  @override
  String get settingsBluetoothAutoPlay => '连接蓝牙时开始播放';

  @override
  String get batteryStillStopsTitle => '仍然中断？查看步骤';

  @override
  String get batteryStillStopsSubtitle => 'Xiaomi 和其他一些手机有自己的省电功能';

  @override
  String get deleteFromPhone => '从手机中删除';

  @override
  String deleteConfirmTitleOne(String title) {
    return '删除“$title”？';
  }

  @override
  String deleteConfirmTitleMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 首歌曲？',
      one: '删除这首歌曲？',
    );
    return '$_temp0';
  }

  @override
  String deleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '它们会移到手机的回收站。可以撤销。',
      one: '它会移到手机的回收站。可以撤销。',
    );
    return '$_temp0';
  }

  @override
  String get deleteConfirmCancel => '取消';

  @override
  String get deleteUndoDeleted => '已删除';

  @override
  String deleteUndoQuotedTitle(String title) {
    return '“$title”';
  }

  @override
  String deleteUndoSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '$_temp0';
  }

  @override
  String get deleteUndoInTrash => '在回收站中保留 30 天';

  @override
  String deleteUndoStrip(String title) {
    return '已删除“$title”';
  }

  @override
  String deleteUndoButtonLabel(String what) {
    return '撤销：放回 $what';
  }

  @override
  String deleteAnnounceOne(String title) {
    return '“$title”已移到手机的回收站。可使用撤销按钮。';
  }

  @override
  String deleteAnnounceMany(int count) {
    return '$count 首歌曲已移到手机的回收站。可使用撤销按钮。';
  }

  @override
  String deleteUndoClosedAnnounce(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '撤销卡片已关闭。这些歌曲仍在手机的回收站中。',
      one: '撤销卡片已关闭。歌曲仍在手机的回收站中。',
    );
    return '$_temp0';
  }

  @override
  String deleteRestoredOne(String title) {
    return '已恢复“$title”';
  }

  @override
  String deleteRestoredMany(int count) {
    return '已恢复 $count 首歌曲';
  }

  @override
  String get deleteNeedsAndroid11 => '删除歌曲需要 Android 11 或更高版本。';

  @override
  String selectionCount(int count) {
    return '已选 $count 首';
  }

  @override
  String get selectionNone => '选择歌曲';

  @override
  String get selectionClose => '退出选择';

  @override
  String get selectionSelectAll => '全选';

  @override
  String selectionSelectAllLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '选择此列表中的全部 $count 首歌曲',
      one: '选择此列表中的 1 首歌曲',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeselectAll => '取消全选';

  @override
  String get selectionDeselectAllLabel => '取消选择所有歌曲';

  @override
  String get selectionTopBarLabel => '已选歌曲';

  @override
  String get selectionActionsLabel => '所选歌曲的操作';

  @override
  String get selectionAddToPlaylist => '添加到歌单';

  @override
  String get selectionDelete => '删除';

  @override
  String get selectionRemove => '移除';

  @override
  String get selectionMore => '更多';

  @override
  String addManyTitle(int count) {
    return '将 $count 首歌曲添加到…';
  }

  @override
  String addManyNamesTwo(String first, String second) {
    return '$first、$second';
  }

  @override
  String addManyNamesMore(String first, String second, int more) {
    return '$first、$second等另外 $more 首';
  }

  @override
  String addManyNewHint(int count) {
    return '命名后，这 $count 首歌曲会首先加入';
  }

  @override
  String addManyAllIn(int count) {
    return '$count 首均已添加';
  }

  @override
  String addManySomeIn(int inCount, int count) {
    return '$count 首中有 $inCount 首已添加';
  }

  @override
  String addManyAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '已将$_temp0添加到 $name';
  }

  @override
  String addManyAddedSomeIn(int count, String name, int already) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '已将$_temp0添加到 $name · $already 首已在其中';
  }

  @override
  String addManyNameSubtitle(int count) {
    return '你选择的 $count 首歌曲会首先加入。';
  }

  @override
  String get addToPlaylistPick => '选择歌单';

  @override
  String addToPlaylistAddTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 个歌单');
    return '添加到$_temp0';
  }

  @override
  String addToPlaylistRemoveFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 个歌单');
    return '从$_temp0中移除';
  }

  @override
  String get addToPlaylistSaveChanges => '保存更改';

  @override
  String addToPlaylistAdded(String where) {
    return '已添加到$where';
  }

  @override
  String addToPlaylistRemoved(String where) {
    return '已从$where中移除';
  }

  @override
  String addToPlaylistQuoted(String name) {
    return '“$name”';
  }

  @override
  String addToPlaylistTwo(String first, String second) {
    return '$first和$second';
  }

  @override
  String addToPlaylistCount(int count) {
    return '$count 个歌单';
  }

  @override
  String playerSongFailedSkipped(String title) {
    return '无法播放“$title”，已跳过。';
  }

  @override
  String playerSongFailed(String title) {
    return '无法播放“$title”。';
  }

  @override
  String get playerSongFailedNoTitleSkipped => '有一首歌曲无法播放，已跳过。';

  @override
  String get playerSongFailedNoTitle => '无法播放这首歌曲。';

  @override
  String get openedFileListName => '打开的文件';

  @override
  String openedFileFailed(String name) {
    return '无法打开“$name”。';
  }

  @override
  String get openedFileFailedNoName => '无法打开此文件。';

  @override
  String get nowPlayingStyleUnsure => '不确定';

  @override
  String get lyricsWithChords => '带和弦';

  @override
  String get chordsTitle => '和弦';

  @override
  String get chordsAnalysingFast => '正在用“快速”和弦分析歌曲…';

  @override
  String get chordsAnalysingDetailed => '正在用“详细”和弦分析歌曲…';

  @override
  String get chordsAnalysingText => '快速和弦只需几秒，很长的歌曲则要几分钟。结果会为这首歌保存，不用再做第二次。你可以继续听歌。';

  @override
  String get chordsAnalysingDetailedText => '详细和弦耗时大约与歌曲时长相当。结果会为这首歌保存，不用再做第二次。你可以继续听歌。';

  @override
  String chordsPercent(int percent) {
    return '$percent%';
  }

  @override
  String chordsPercentAndTime(int percent, String timeLeft) {
    return '$percent% · $timeLeft';
  }

  @override
  String get chordsStop => '停止';

  @override
  String get chordsUseFast => '这首歌用“快速”';

  @override
  String get chordsNotAnalysed => '这首歌尚未分析';

  @override
  String get chordsAnalyse => '分析歌曲';

  @override
  String get chordsNone => '未检测到和弦';

  @override
  String get chordsNoneText => '说话声、鼓声或噪音可能出现这种情况。';

  @override
  String get chordsFailed => '无法分析这首歌';

  @override
  String get chordsAiNote => '由 AI 检测。部分和弦可能有误。';

  @override
  String get chordsAiNoteShort => '由 AI 检测，可能有误。';

  @override
  String get chordsGetDetailed => '获取详细和弦';

  @override
  String get chordsDetailedFailed => '详细和弦生成失败。';

  @override
  String get chordsDetailedWaiting => '详细和弦正在等待另一首歌完成…';

  @override
  String chordsDetailedWorking(String progress) {
    return '详细和弦… $progress';
  }

  @override
  String chordsFastWorking(String progress) {
    return '快速和弦… $progress';
  }

  @override
  String get chordsDetailedReady => '详细和弦已就绪';

  @override
  String get chordsShowDetailed => '显示';

  @override
  String get chordsModelFast => '快速';

  @override
  String get chordsModelFastText => '使用较小的模型 ChordMini BTC。基本和弦（M、m、7、sus、aug、dim）。';

  @override
  String get chordsModelDetailed => '详细';

  @override
  String get chordsModelDetailedText => '使用较大的模型 Tsumugi Chords。认识更多和弦类型，如 C/E、add 和 alt。每首歌需要几分钟。';

  @override
  String chordsModelChip(String model) {
    return '$model和弦。为这首歌更改';
  }

  @override
  String get chordsOfThisSong => '这首歌的和弦';

  @override
  String get chordProgression => '和弦进行';

  @override
  String chordProgressionName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'axis': 'Axis 进行',
      'fifties': '50 年代进行',
      'komuro': '小室进行',
      'turnaround': 'Turnaround',
      'circleOfFifths': '五度圈进行',
      'twoFiveOne': '二五一进行',
      'threeChords': '三和弦套路',
      'royalRoad': '王道进行',
      'justTheTwoOfUs': 'Just the Two of Us',
      'andalusian': '安达卢西亚终止',
      'canon': '卡农进行',
      'mixolydian': '混合利底亚 vamp',
      'twelveBarBlues': '12 小节布鲁斯',
      'hopscotch': 'Hopscotch 进行',
      'marioCadence': '马里奥终止',
      'junjo': 'Junjo 进行',
      'ragtime': '拉格泰姆进行',
      'backdoor': '后门进行',
      'dameronTurnaround': 'Tadd Dameron turnaround',
      'coltraneChanges': 'Coltrane changes',
      'minorTwoFiveOne': '小调二五一',
      'aeolianShuttle': '爱奥利亚往复进行',
      'lament': '哀歌进行',
      'extendedPlagal': '扩展变格进行',
      'minorBlues': '小调布鲁斯',
      'eightBarBlues': '8 小节布鲁斯',
      'sixteenBarBlues': '16 小节布鲁斯',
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
    return '和弦进行：$numbers';
  }

  @override
  String get chordProgressionTwo => '这首歌里有两个循环反复出现。';

  @override
  String get chordProgressionPlaying => '正在播放';

  @override
  String progressionPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 处 · 点按任一处播放',
      one: '1 处 · 点按播放',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesOfSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 处 · 点按任一处播放这首歌',
      one: '1 处 · 点按播放这首歌',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesSpoken(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 处');
    return '在歌曲中出现的位置，$_temp0';
  }

  @override
  String progressionPlayingFrom(String time) {
    return '从 $time 开始播放';
  }

  @override
  String progressionPlayFrom(String time) {
    return '从 $time 播放';
  }

  @override
  String progressionPlaySongFrom(String time) {
    return '从 $time 播放这首歌';
  }

  @override
  String progressionPlayingSong(String title, String time) {
    return '正在从 $time 播放“$title”';
  }

  @override
  String get chordProgressionNoName => '无名称';

  @override
  String get progressionYours => '你的';

  @override
  String get progressionAll => '全部和弦进行';

  @override
  String chordProgressionText(String key, String note) {
    return '每个数字是 $key 音阶上的一级，1 即 $note。';
  }

  @override
  String chordProgressionInKey(String progression, String key) {
    return '$progression（$key）';
  }

  @override
  String chordProgressionOtherKey(String key) {
    return '和弦更符合这个调，而不是歌曲的调（$key）。';
  }

  @override
  String get chordProgressionNone => '这首歌中未检测到重复的和弦。';

  @override
  String chordProgressionOutsideKey(String key) {
    return '同样的和弦反复出现，但并非都符合 Suzu 检测到的调（$key），因此不标级数。';
  }

  @override
  String get chordProgressionNotAnalysed => '这首歌的和弦尚未分析。分析后会显示它的和弦进行。';

  @override
  String get chordProgressionOpenChords => '打开“和弦”';

  @override
  String progressionSongsWithChords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '只有这 $count 首有和弦的歌曲可以匹配。',
      one: '只有这 1 首有和弦的歌曲可以匹配。',
    );
    return '$_temp0';
  }

  @override
  String progressionSongsWithChordsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此处只有 $count 首有和弦的歌曲可以匹配。',
      one: '此处只有 1 首有和弦的歌曲可以匹配。',
    );
    return '$_temp0';
  }

  @override
  String get progressionNoChords => '还没有歌曲有和弦。播放一首歌，在正在播放中打开“和弦”。和弦就绪后，其进行会显示在这里。';

  @override
  String get progressionNoChordsHere => '此歌单中还没有歌曲有和弦。播放一首歌，在正在播放中打开“和弦”。和弦就绪后，其进行会显示在这里。';

  @override
  String progressionRuleSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '仅限这 $count 首有和弦的歌曲',
      one: '仅限这 1 首有和弦的歌曲',
    );
    return '如 1-5-6-4 · Axis 进行。$_temp0';
  }

  @override
  String get progressionNoChordsRule => '还没有歌曲有和弦。播放一首歌，在正在播放中打开“和弦”。和弦就绪后即可使用此规则。';

  @override
  String progressionRuleHint(String songs) {
    return '$songs每个数字是音阶上的一级。';
  }

  @override
  String get progressionsAbout => '关于和弦进行';

  @override
  String get progressionCommonLoop => '常见流行循环';

  @override
  String get progressionAddOwn => '添加你自己的和弦进行';

  @override
  String progressionEditOwn(String name) {
    return '编辑 $name';
  }

  @override
  String get progressionEditOwnAll => '添加或编辑你自己的和弦进行';

  @override
  String progressionNoneNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这 $count 首有和弦的歌曲中没有知名进行。',
      one: '这 1 首有和弦的歌曲中没有知名进行。',
    );
    return '$_temp0';
  }

  @override
  String get progressionWorkingOut => 'Suzu 仍在计算你歌曲的和弦进行，稍后可能匹配到更多歌曲。';

  @override
  String progressionFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return 'Suzu 无法计算$_temp0的和弦进行，因此这里可能缺少歌曲。下次打开应用时会再试。';
  }

  @override
  String get progressionUnknownRule => '此版本的 Suzu 不认识规则中的和弦进行。请更新 Suzu，或另选一个。';

  @override
  String get progressionDeletedRule => '规则中的和弦进行都已删除，因此没有匹配的歌曲。请另选一个。';

  @override
  String get progressionDeletedFilter => '你选择的和弦进行都已删除，因此没有匹配的歌曲。';

  @override
  String get progressionDeleted => '已删除的进行';

  @override
  String progressionMajorStep(String step) {
    return '$step 级大和弦';
  }

  @override
  String progressionMinorStep(String step) {
    return '$step 级小和弦';
  }

  @override
  String get progressionUnknown => '未知进行';

  @override
  String chordsWorkingOnSong(String progress) {
    return '正在处理这首歌… $progress';
  }

  @override
  String get chordsWaitingForSong => '正在等待另一首歌…';

  @override
  String get chordsModelFailed => '失败。点按重试。';

  @override
  String get chordsForEverySong => '用于所有歌曲';

  @override
  String get chordsDetail => '和弦详细程度';

  @override
  String get allChordsTitle => '分析所有歌曲的和弦';

  @override
  String allChordsWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲没有和弦');
    return '$_temp0';
  }

  @override
  String get allChordsNoSongs => '你的音乐库中还没有歌曲';

  @override
  String get allChordsRunning => '正在分析所有歌曲的和弦';

  @override
  String allChordsProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$done / $total 首歌曲');
    return '$_temp0';
  }

  @override
  String allChordsTimeLeft(String time) {
    return '剩余约 $time';
  }

  @override
  String get allChordsTimeLeftUnderAMinute => '剩余不到 1 分钟';

  @override
  String get allChordsAfterAnalysis => '歌曲分析完成后继续';

  @override
  String get allChordsStop => '停止';

  @override
  String allChordsStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已停止。$count 首歌曲已获得和弦。',
      zero: '已停止。没有歌曲获得和弦。',
    );
    return '$_temp0';
  }

  @override
  String allChordsReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲的和弦已就绪');
    return '$_temp0';
  }

  @override
  String get allChordsEverySong => '所有歌曲都有和弦了。';

  @override
  String allChordsEverySongExcept(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '除 $count 首超过$length的歌曲外，所有歌曲都有和弦了。',
    );
    return '$_temp0';
  }

  @override
  String allChordsFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲无法分析。');
    return '$_temp0';
  }

  @override
  String allChordsMissing(int count, String model) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首歌曲还没有“$model”和弦。',
    );
    return '$_temp0';
  }

  @override
  String allChordsHaveThem(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲已经有了。');
    return '$_temp0';
  }

  @override
  String allChordsNoneMissing(String model) {
    return '没有需要用“$model”分析的歌曲了。';
  }

  @override
  String allChordsFastText(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '基本和弦，如小和弦、七和弦和 sus4。每首约 $seconds 秒。',
      one: '基本和弦，如小和弦、七和弦和 sus4。每首约 1 秒。',
    );
    return '$_temp0';
  }

  @override
  String get allChordsDetailedText => '更多和弦类型，如 C/E 和 add9。耗时大约与每首歌的时长相当。';

  @override
  String allChordsAllSongs(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '全部 $count 首歌曲：约 $time',
      one: '1 首歌曲：约 $time',
    );
    return '$_temp0';
  }

  @override
  String allChordsAllSongsUnderAMinute(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '全部 $count 首歌曲：不到 1 分钟',
      one: '1 首歌曲：不到 1 分钟',
    );
    return '$_temp0';
  }

  @override
  String allChordsMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String allChordsHours(int hours) {
    return '$hours 小时';
  }

  @override
  String allChordsHoursMinutes(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String get allChordsBattery => '会耗电，并在后台继续进行';

  @override
  String get allChordsBatteryText => '你可以继续听歌或关闭应用。';

  @override
  String get allChordsBatteryCharging => '按你的选择，仅在手机充电时运行。你可以继续听歌或关闭应用。';

  @override
  String allChordsLeftOut(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首超过$length的歌曲未包含在内',
    );
    return '$_temp0';
  }

  @override
  String allChordsLeftOutText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '要分析其中一首，请播放并打开“和弦”。',
      one: '要分析它，请播放并打开“和弦”。',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours 小时');
    return '$_temp0';
  }

  @override
  String allChordsLengthMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes 分钟');
    return '$_temp0';
  }

  @override
  String allChordsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲无法读取，未包含在内');
    return '$_temp0';
  }

  @override
  String get allChordsUnreadableText => 'Suzu 无法得知它们的时长，或应用在分析它们时关闭了。';

  @override
  String allChordsOtherShown(String shown) {
    return '你的歌曲现在显示“$shown”和弦';
  }

  @override
  String allChordsOtherShownText(String model) {
    return '要在各处看到新和弦，请在设置 › 和弦中选择“$model”。';
  }

  @override
  String get allChordsCancel => '取消';

  @override
  String allChordsStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '分析 $count 首歌曲',
      zero: '分析',
    );
    return '$_temp0';
  }

  @override
  String get chordsNext => '下一个';

  @override
  String chordsInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 拍后');
    return '$_temp0';
  }

  @override
  String chordsInTime(String time) {
    return '$time 后';
  }

  @override
  String chordsNextInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 拍后切换');
    return '$_temp0';
  }

  @override
  String chordsNextInTime(String time) {
    return '$time 后切换';
  }

  @override
  String chordsBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 拍');
    return '$_temp0';
  }

  @override
  String get chordsSideBySide => '并排显示的和弦';

  @override
  String get chordsAllBeats => '逐拍显示全部和弦';

  @override
  String get chordsLast => '最后一个和弦';

  @override
  String get chordsNoMore => '没有更多和弦';

  @override
  String get chordsNoChord => '无和弦';

  @override
  String chordsSpokenPart(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'flat': '降',
      'sharp': '升',
      'major': '大',
      'minor': '小',
      'dim': '减',
      'aug': '增',
      'sus': '挂',
      'add': '加',
      'over': '低音',
      'n2': '二',
      'n4': '四',
      'n5': '五',
      'n6': '六',
      'n7': '七',
      'n9': '九',
      'n11': '十一',
      'n13': '十三',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordsSpokenNowAndNext(String now, String next) {
    return '$now。下一个：$next';
  }

  @override
  String chordsSoundsLike(String chord) {
    return '实际听感为 $chord';
  }

  @override
  String chordsBassNote(String note) {
    return '低音：$note';
  }

  @override
  String get chordsNow => '当前';

  @override
  String chordsJumpTo(String chord, String time) {
    return '$chord，位于 $time。跳转到那里';
  }

  @override
  String get chordsComing => '即将出现的和弦';

  @override
  String get chordsViewTitle => '和弦视图';

  @override
  String chordsViewChip(String view) {
    return '和弦视图：$view。更改';
  }

  @override
  String chordsWithCapo(String instrument, int fret) {
    return '$instrument · 变调夹 $fret 品';
  }

  @override
  String get chordsShapes => '指法图';

  @override
  String get chordsOverview => '概览';

  @override
  String get chordsGroupsLabel => '带指法图或仅和弦';

  @override
  String get chordsGuitar => '吉他';

  @override
  String get chordsPiano => '钢琴';

  @override
  String get chordsBass => '贝斯';

  @override
  String get chordsUkulele => '尤克里里';

  @override
  String get chordsStyle => '样式';

  @override
  String get chordsStyleBig => '大和弦';

  @override
  String get chordsStyleCards => '卡片';

  @override
  String get chordsStyleTable => '表格';

  @override
  String get chordsBigLetters => '大字母';

  @override
  String get chordsCapo => '变调夹';

  @override
  String get chordsCapoText => '和弦显示为你实际按的指型';

  @override
  String get chordsCapoOff => '关闭';

  @override
  String chordsCapoFret(int fret) {
    return '第 $fret 品';
  }

  @override
  String get chordsCapoDown => '变调夹下移一品';

  @override
  String get chordsCapoUp => '变调夹上移一品';

  @override
  String get chordsLeftHanded => '左手模式';

  @override
  String get chordsLeftHandedText => '将指法图左右翻转';

  @override
  String get progressionsPageTitle => '和弦进行';

  @override
  String get progressionsPageNoChords => '还没有歌曲有和弦。播放一首歌，在正在播放中打开“和弦”。';

  @override
  String get progressionsPageStep => '每个数字是音阶上的一级。';

  @override
  String progressionsPageDetected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '检测到 $count 种已知和弦进行。',
      zero: '尚未检测到已知的和弦进行。',
    );
    return '$_temp0';
  }

  @override
  String get progressionsPageYours => '你的';

  @override
  String get progressionsPageAdd => '添加你自己的和弦进行';

  @override
  String progressionsPageEdit(String name) {
    return '编辑 $name';
  }

  @override
  String progressionsPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'pop': '流行',
      'japanesePop': '日本流行',
      'jazz': '爵士',
      'gospelSoul': '福音和灵魂乐',
      'bluesRock': '布鲁斯和摇滚',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get progressionsPageLoops => '常见流行循环';

  @override
  String get progressionsPageLoopsNote => '没有通用名称，因此只显示数字。';

  @override
  String progressionsPageSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 首歌曲',
      zero: '你的歌曲中还没有',
    );
    return '$_temp0';
  }

  @override
  String progressionsPageInMinor(String numbers) {
    return '在小调中记为 $numbers';
  }

  @override
  String get progressionsPageEndsMajor => '以大和弦结束。';

  @override
  String get progressionsPageEndsMinor => '以小和弦结束。';

  @override
  String progressionsPageBars(String bars, int last) {
    return '和弦依次持续 $bars 和 $last 小节。';
  }

  @override
  String get progressionsPageMajorThree => '3 级是大和弦。';

  @override
  String get progressionsPageMinorThree => '3 级是小和弦。';

  @override
  String progressionSongsLine(String detail, String songs) {
    return '$detail · $songs';
  }

  @override
  String get progressionSongsNone => '你的歌曲中没有使用此和弦进行的';

  @override
  String get progressionSongsDeleted => '你删除了此进行';

  @override
  String get progressionSongsNotYet => '还没有歌曲';

  @override
  String get ownProgressionNew => '新建进行';

  @override
  String get ownProgressionEdit => '编辑进行';

  @override
  String get ownProgressionName => '名称';

  @override
  String get ownProgressionNameHint => '如：雨天循环';

  @override
  String get ownProgressionLoop => '循环';

  @override
  String get ownProgressionLoopEmpty => '你的循环会显示在这里';

  @override
  String ownProgressionStart(int fewest, int most) {
    return '点按数字组成循环。一个循环有 $fewest 到 $most 级。';
  }

  @override
  String ownProgressionMoreSteps(int count, int fewest, int most) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '再添加 $count 级。');
    return '$_temp0一个循环有 $fewest 到 $most 级。';
  }

  @override
  String get ownProgressionRepeats => '重复的级数只算一次。';

  @override
  String ownProgressionKnown(String name) {
    return '这是$name。Suzu 已经认识它，所以含有它的歌曲会显示在该名称下。';
  }

  @override
  String ownProgressionKnownBars(String name) {
    return '这些是$name的和弦，Suzu 已经认识。当每个和弦的时长也与$name一致时，歌曲会显示在该名称下。';
  }

  @override
  String ownProgressionYoursAlready(String name) {
    return '你已经有这个循环：$name。';
  }

  @override
  String get ownProgressionNeedsName => '命名后即可保存。';

  @override
  String get ownProgressionCounting => '正在统计含有此循环的歌曲…';

  @override
  String ownProgressionSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '你有 $count 首歌曲重复此循环。',
      zero: '你的歌曲中还没有重复此循环的。Suzu 会在每首已分析和弦的歌曲中查找它。',
    );
    return '$_temp0';
  }

  @override
  String get ownProgressionReady => 'Suzu 会在每首已分析和弦的歌曲中查找此循环。';

  @override
  String ownProgressionStep(int number) {
    return '第 $number 级';
  }

  @override
  String ownProgressionStepSpoken(int number, String step) {
    return '第 $number 级，$step';
  }

  @override
  String ownProgressionRemoveStep(int number) {
    return '移除第 $number 级';
  }

  @override
  String get ownProgressionRemoveLast => '移除最后一级';

  @override
  String get ownProgressionSignChoice => '降号或升号';

  @override
  String get ownProgressionFlat => '降';

  @override
  String get ownProgressionNatural => '不升不降';

  @override
  String get ownProgressionSharp => '升';

  @override
  String get ownProgressionKindChoice => '大和弦或小和弦';

  @override
  String get ownProgressionMajor => '大';

  @override
  String get ownProgressionMinor => '小';

  @override
  String get ownProgressionEither => '均可';

  @override
  String get ownProgressionPickStep => '点按上方某一级，将其设为降、升、大或小。';

  @override
  String ownProgressionFull(int most) {
    return '最多 $most 级。';
  }

  @override
  String get ownProgressionExplain => '每个数字是大调音阶上的一级，与列表中一致。Suzu 也会在小调中、从任意起始和弦检测此循环。';

  @override
  String get ownProgressionSave => '保存';

  @override
  String get ownProgressionSaveChanges => '保存更改';

  @override
  String get ownProgressionDelete => '删除进行';

  @override
  String ownProgressionSaved(String name) {
    return '已保存“$name”';
  }

  @override
  String ownProgressionChanged(String name) {
    return '已保存对“$name”的更改';
  }

  @override
  String ownProgressionUndoNameTaken(String name) {
    return '无法撤销。现在另一个和弦进行叫“$name”。';
  }

  @override
  String ownProgressionUndoLoopTaken(String name) {
    return '无法撤销。原来的数字现在属于“$name”。';
  }

  @override
  String ownProgressionDeleted(String name) {
    return '已删除“$name”';
  }

  @override
  String ownProgressionFailed(String name) {
    return '无法保存“$name”。请重试。';
  }

  @override
  String ownProgressionDeleteFailed(String name) {
    return '无法删除“$name”。请重试。';
  }

  @override
  String get ownProgressionDiscardTitle => '放弃更改？';

  @override
  String get ownProgressionDiscardBody => '此进行尚未保存。';

  @override
  String get ownProgressionDiscardChangesBody => '你的更改尚未保存。';

  @override
  String get smartDiscardBody => '此智能歌单尚未保存。';

  @override
  String get ownProgressionKeepEditing => '继续编辑';

  @override
  String get ownProgressionDiscard => '放弃';

  @override
  String get mapKindOther => '其他音乐';

  @override
  String get mapKindContemporaryClassical => '当代古典';

  @override
  String get mapKindModernClassical => '现代古典';

  @override
  String get mapKindRomanticClassical => '浪漫主义古典';

  @override
  String mapKindStyleOfGenre(String style, String genre) {
    return '$style（$genre）';
  }

  @override
  String get genreBrass => '铜管与进行曲';

  @override
  String get genreChildren => '儿童音乐';

  @override
  String get genreFolk => '民谣、世界和乡村';

  @override
  String get genreFunk => '放克和灵魂乐';

  @override
  String get genreHipHop => '嘻哈';

  @override
  String get genreStage => '影视、游戏和舞台';

  @override
  String get genreBlues => '布鲁斯';

  @override
  String get genreClassical => '古典';

  @override
  String get genreElectronic => '电子';

  @override
  String get genreJazz => '爵士';

  @override
  String get genreLatin => '拉丁';

  @override
  String get genreNonMusic => '语音和声音';

  @override
  String get genrePop => '流行';

  @override
  String get genreReggae => '雷鬼';

  @override
  String get genreRock => '摇滚';

  @override
  String mapKindLineStyle(String genre) {
    return '属于$genre';
  }

  @override
  String get mapKindLineGenre => '你的这类全部歌曲';

  @override
  String get mapKindLineGenreRest => '你的这类其他歌曲';

  @override
  String get mapKindLineOther => '没有风格的歌曲和声音';

  @override
  String get mapListIntro => '用文字呈现的地图：每类音乐及其歌曲，多的在前。同一类中的歌曲听感相近。';

  @override
  String get mapListIntroNoKinds => '地图上还没有你的歌曲。原因如下：';

  @override
  String get mapListWalkLine => '按顺序选择街区，它们的歌曲会依次播放';

  @override
  String mapListKindMeta(String songs, String line) {
    return '$songs · $line';
  }

  @override
  String mapListPlayKind(String kind) {
    return '播放$kind';
  }

  @override
  String mapListShowAll(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '显示全部 $countString 首歌曲';
  }

  @override
  String mapListShowAllLabel(int count, String kind) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '显示全部 $countString 首歌曲，$kind';
  }

  @override
  String get mapListShowFewer => '收起';

  @override
  String mapListShowFewerLabel(String kind) {
    return '收起，$kind';
  }

  @override
  String get mapListNotYet => '尚未出现在地图上';

  @override
  String get mapListNotYetLine => '分析完成后即会加入';

  @override
  String get mapListFailed => '无法分析';

  @override
  String mapListFailedTitle(String name, int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name · $countString';
  }

  @override
  String get mapListFailedLine => 'Suzu 无法读出这些歌曲的听感，因此它们不能放到地图上。在其他地方仍可播放。';

  @override
  String mapListMixes(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '长串烧不在地图上（$countString）：同一文件里的歌曲听感差异太大，无法定位。';
  }

  @override
  String mapKindPlayingFrom(String kind) {
    return '音乐地图 · $kind';
  }

  @override
  String get mapWalkPlayingFrom => '你在地图上的漫步';

  @override
  String shuffleSnackFromMapWalk(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: ' $count 首歌曲');
    return '你在地图上漫步途中的$_temp0';
  }

  @override
  String get homeMapTitle => '你的音乐地图';

  @override
  String get homeMapLine => '你的音乐变成一座小镇。点按街区即可收听。';

  @override
  String get homeMapNotYetLine => '歌曲分析后开始';

  @override
  String get mapTitle => '音乐地图';

  @override
  String mapSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countString 首歌曲');
    return '$_temp0';
  }

  @override
  String mapSmallSign(String kind, int count) {
    return '$kind $count';
  }

  @override
  String mapTownLabel(String songs) {
    return '$songs的地图。';
  }

  @override
  String mapTownLabelWithList(String songs) {
    return '$songs的地图。如需这些歌曲的列表，请使用“以列表显示”。';
  }

  @override
  String mapVisitLabel(String kind, String songs) {
    return '$kind，$songs。前往';
  }

  @override
  String mapVisitLabelOnWalk(String kind, String songs, int count, String numbers) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '第');
    return '$kind，$songs，漫步的$_temp0 $numbers 站。前往';
  }

  @override
  String mapTownWalkLabel(String town, String songs, int count) {
    return '$town漫步包含$songs，共 $count 站。';
  }

  @override
  String get mapTapHint => '点按街区即可前往';

  @override
  String get mapWalkButton => '在街区间漫步';

  @override
  String get mapDrawHint => '从一个街区画到下一个。可以回到走过的街区。';

  @override
  String get mapDrawScrollHint => '从一个街区画到下一个。用两根手指滚动。';

  @override
  String get mapDrawChooseFromList => '从列表中选择';

  @override
  String get mapDrawTooFewStops => '请至少经过两个街区';

  @override
  String get mapWalkIntro => '按想走的顺序点按街区。之后可以再回到某个街区。';

  @override
  String get mapWalkNoStops => '还没有站点。请点按下方的街区。';

  @override
  String mapWalkStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 站。',
      one: '1 站。再添加一站即可开始。',
      zero: '请添加 2 站或更多。',
    );
    return '$_temp0';
  }

  @override
  String mapWalkMostStops(int count) {
    return '$count 站。这是一次漫步的上限。';
  }

  @override
  String get mapWalkStopsLabel => '按顺序排列的站点';

  @override
  String mapWalkRemoveStop(int number, String kind) {
    return '移除第 $number 站，$kind';
  }

  @override
  String get mapWalkPlacesLabel => '街区：点按添加为站点';

  @override
  String mapWalkAddStop(String kind, String songs) {
    return '添加 $kind，$songs';
  }

  @override
  String mapWalkAddLastStop(String kind) {
    return '添加 $kind（它已是最后一站）';
  }

  @override
  String get mapWalkCancel => '取消';

  @override
  String get mapWalkStart => '开始漫步';

  @override
  String mapWalkCardTitle(String songs, int count) {
    return '漫步途中$songs · $count 站';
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
  String get mapWalkClear => '清除漫步';

  @override
  String get mapWalkSave => '保存为歌单';

  @override
  String mapWalkSaveSubtitle(String songs) {
    return '漫步途中的$songs会按相同顺序加入。';
  }

  @override
  String mapWalkName(String from, String to) {
    return '从 $from 到 $to 的漫步';
  }

  @override
  String mapWalkNameBack(String from) {
    return '从 $from 出发并返回的漫步';
  }

  @override
  String mapWalkNameNumbered(String name, int number) {
    return '$name $number';
  }

  @override
  String get mapWalkCleared => '已清除漫步';

  @override
  String mapNewsTitle(String names) {
    return '小镇新增：$names';
  }

  @override
  String mapNewsTwo(String first, String second) {
    return '$first和$second';
  }

  @override
  String mapNewsThree(String first, String second, String third) {
    return '$first、$second和$third';
  }

  @override
  String mapNewsMore(String first, String second, int count) {
    return '$first、$second等另外 $count 个';
  }

  @override
  String mapNewsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这些风格的歌曲已经够多，可以各自成为街区。',
      one: '这种风格的歌曲已经够多，可以单独成为一个街区。',
    );
    return '$_temp0';
  }

  @override
  String get mapNewsOk => '确定';

  @override
  String get mapShowAsList => '以列表显示';

  @override
  String get mapShowAsMap => '以地图显示';

  @override
  String mapSoFar(int onMap, int total) {
    final intl.NumberFormat onMapNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String onMapString = onMapNumberFormat.format(onMap);
    final intl.NumberFormat totalNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '目前地图上有 $onMapString / $totalString 首歌曲。';
  }

  @override
  String get mapOthersJoin => '其余歌曲分析完成后即会加入。';

  @override
  String get mapAiOffTitle => '地图需要歌曲分析';

  @override
  String get mapAiOffText => 'Suzu 按听感放置每首歌。这需要“歌曲分析和建议”，目前已关闭。';

  @override
  String get mapAiOffButton => '开启歌曲分析';

  @override
  String get mapNoSongsTitle => '地图上还没有可显示的歌曲';

  @override
  String get mapNoSongsText => '长串烧和无法分析的歌曲不在地图上。“以列表显示”会说明原因。';

  @override
  String get mapEmptyTitle => '歌曲分析后地图开始生成';

  @override
  String get mapEmptyText => '每首歌分析完成后就会出现在地图上。';

  @override
  String mapEmptyTextWithStatus(String status) {
    return '$status。每首歌分析完成后就会出现在地图上。';
  }

  @override
  String mapPlaySong(String title, String artist) {
    return '播放 $title，$artist';
  }

  @override
  String mapMoreSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '还有 $countString 首';
  }

  @override
  String mapMoreSongsLabel(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '还有 $countString 首：以列表显示全部歌曲';
  }

  @override
  String get mapBackToTown => '返回整个小镇';

  @override
  String get mapBackInTown => '已回到整个小镇';

  @override
  String mapInsideLabel(String kind, String songs) {
    return '$kind：$songs，最常播放的在前';
  }

  @override
  String get songFileMenu => '另存为歌曲文件…';

  @override
  String get songFileTitle => '另存为歌曲文件';

  @override
  String songFileSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get songFileEditedWord => '编辑版';

  @override
  String get songFileName => '文件名';

  @override
  String get songFileNameEmpty => '请输入文件名。';

  @override
  String songFileNameSign(String sign) {
    return '“$sign”';
  }

  @override
  String songFileNameSignAnd(String signs, String sign) {
    return '$signs和$sign';
  }

  @override
  String songFileNameSigns(String signs) {
    return '请删除$signs。文件名不能包含 / \\ : * ? \" < > |';
  }

  @override
  String songFileNameTooLong(int count) {
    return '文件名最多 $count 个字符。';
  }

  @override
  String songFileNameTaken(String file, String folder) {
    return '$folder 中已有名为“$file”的文件。';
  }

  @override
  String songFileUseName(String name) {
    return '使用“$name”';
  }

  @override
  String get songFileInsideNote => '按你现在听到的效果。原歌曲保持不变。';

  @override
  String songFileInsideChanged(String sound) {
    return '$sound（已更改）';
  }

  @override
  String songFileInsideEffects(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 个音效');
    return '$_temp0';
  }

  @override
  String songFileInsideSpeed(String speed) {
    return '速度 $speed';
  }

  @override
  String songFileInsidePitch(String pitch) {
    return '音高 $pitch';
  }

  @override
  String get songFileEqualizer => '同时加入你的均衡器';

  @override
  String get songFileEqualizerNote => '将你的均衡器设置写入新歌曲文件的声音中。原歌曲保持不变。';

  @override
  String get songFileEqualizerOff => '你的均衡器已关闭，因此没有可加入的内容。';

  @override
  String songFileFolderLabel(String folder) {
    return '文件夹：$folder。选择其他文件夹';
  }

  @override
  String get songFileFolderInLibrary => '会与其他歌曲一起显示在你的音乐库中';

  @override
  String get songFileFolderOutside => 'Suzu 不查找此文件夹，因此该文件不会显示在音乐库中';

  @override
  String songFileSize(String size) {
    return '约 $size';
  }

  @override
  String songFileSizeNote(String kind, String free) {
    return '$kind · 可用空间 $free';
  }

  @override
  String songFileKind(String type, int kbps) {
    return '$type，$kbps kbps';
  }

  @override
  String songFileKindLossless(String type) {
    return '$type，无损';
  }

  @override
  String get songFileCancel => '取消';

  @override
  String get songFileSave => '保存';

  @override
  String get songFileSavingTitle => '正在保存歌曲文件';

  @override
  String songFileSavingName(String file) {
    return '“$file”';
  }

  @override
  String songFilePercent(int percent) {
    return '$percent%';
  }

  @override
  String get songFileSavingNote => '你可以关闭此页面或离开 Suzu。保存会继续，通知会显示进度。';

  @override
  String get songFileSavingNoteQuiet => '你可以关闭此页面或离开 Suzu。保存会继续。';

  @override
  String get songFileGoesOn => '保存仍在继续。通知会显示进度。';

  @override
  String get songFileGoesOnQuiet => '保存仍在继续。';

  @override
  String songFileStopped(String file) {
    return '已停止保存“$file”。没有留下任何文件。';
  }

  @override
  String get songFileSavedTitle => '已保存';

  @override
  String songFileSavedName(String file) {
    return '“$file”已保存';
  }

  @override
  String songFileSavedInLibrary(String folder, String size) {
    return '位于 $folder · $size。现在它和其他歌曲一起在你的音乐库中。';
  }

  @override
  String songFileSavedOutside(String folder, String size) {
    return '位于 $folder · $size。Suzu 不查找该文件夹，因此它不在音乐库中。请用“文件”应用打开。';
  }

  @override
  String get songFileSavedEffectsNote => '你的音效仍开启着。点“播放”会关闭它们，让你听到保存后的文件原声。';

  @override
  String get songFileSavedEffectsEqualizerNote => '你的音效和均衡器仍开启着。点“播放”会关闭它们，让你听到保存后的文件原声。';

  @override
  String get songFileSavedEqualizerNote => '你的均衡器仍开启着。点“播放”会关闭它，让你听到保存后的文件原声。';

  @override
  String get songFileDone => '完成';

  @override
  String songFileSavedMessage(String file) {
    return '已保存“$file”';
  }

  @override
  String songFileSavedOutsideMessage(String file, String folder) {
    return '已将“$file”保存到 $folder';
  }

  @override
  String get songFileEffectsOff => '音效已关闭，让你听到保存后的文件原声';

  @override
  String get songFilePlayEffectsEqualizerOff => '音效和均衡器已关闭，让你听到保存后的文件原声';

  @override
  String get songFilePlayEqualizerOff => '均衡器已关闭，让你听到保存后的文件原声';

  @override
  String get songFilePlaySpeedPitchNormal => '速度和音高已恢复正常，让你听到保存后的文件原声';

  @override
  String get songFilePlaySpeedPitchEqualizerOff => '均衡器已关闭，速度和音高已恢复正常，让你听到保存后的文件原声';

  @override
  String get songFileNoRoomTitle => '空间不足';

  @override
  String songFileNoRoom(String size, String free) {
    return '该文件约需 $size，手机可用空间为 $free。请释放一些空间后重试。';
  }

  @override
  String get songFileFailedTitle => '无法保存文件';

  @override
  String songFileFailed(String file, String title) {
    return '保存“$file”时出错。没有留下任何文件，“$title”保持原样。';
  }

  @override
  String songFileFailedMessage(String file) {
    return '无法保存“$file”';
  }

  @override
  String get songFileTryAgain => '重试';

  @override
  String songFileMegabytes(String amount) {
    return '$amount MB';
  }

  @override
  String get songFileChooseFolder => '选择文件夹';

  @override
  String get songFileChooseFolderNote => '在这部手机上，保存前请先选择文件夹。';

  @override
  String get songFileOtherSave => '正在保存另一首歌。完成后即可保存这首。';

  @override
  String songFileKindNotSupported(String type) {
    return '$type 歌曲无法另存为新文件。';
  }

  @override
  String get songFileSongNotSupported => '这首歌无法另存为新文件。';

  @override
  String get songFileNameHidden => '文件名不能以点开头。';

  @override
  String get songFileNameTooManyBytes => '此名称对文件来说太长。请缩短。';

  @override
  String get songFileNoRoomLeft => '可用空间不足以存放该文件。请释放一些空间后重试。';

  @override
  String songFileFolderGone(String folder) {
    return 'Suzu 无法再使用那个文件夹，因此未保存任何内容。点按“重试”，然后保存到 $folder 或选择其他文件夹。';
  }

  @override
  String songFileSongUnreadable(String title) {
    return '无法读取“$title”。请检查它的文件是否仍在手机上。';
  }

  @override
  String songFileInterrupted(String file) {
    return '应用在保存“$file”完成前已关闭。请重新保存。';
  }

  @override
  String get songFileTooLarge => '新文件对此存储空间来说太大。请选择其他存储空间上的文件夹。';

  @override
  String get songFileTooLongForM4a => '这首歌太长，无法保存为 M4A。';

  @override
  String songFileSavedFolderUnknown(String size) {
    return '大小为 $size。可以在你选择的文件夹中找到它。';
  }

  @override
  String get songFileRowNote => '带此声音效果的新文件。原歌曲保持不变。';

  @override
  String get songFileRowNothingSet => '请先设置音效、速度或音高。';

  @override
  String get songFileRowEffectsOff => '音效已关闭。请先开启。';

  @override
  String songFileJobTitle(String file) {
    return '正在保存“$file”';
  }

  @override
  String songFileJobPercent(int percent) {
    return '$percent% · 关闭后继续进行';
  }

  @override
  String get songFileJobNote => '关闭后继续进行';

  @override
  String get backupHoldsNotes => '歌曲笔记';

  @override
  String backupNotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条笔记',
      zero: '无',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreWarningStrongWithNotes =>
      '这会替换你当前的歌单、收藏、评分、笔记、标签修正、设置、EQ & FX 中的自定义方案和自定义和弦进行。';

  @override
  String get backupResultsConfirmTitle => '添加电脑上生成的结果？';

  @override
  String get backupResultsPromiseTitle => '其他内容不变';

  @override
  String get backupResultsPromiseBody => 'Suzu 只为还没有这些内容的歌曲添加。你的歌单、收藏、评分、笔记、标签修正、设置和音乐文件保持原样。';

  @override
  String get backupResultsAddAction => '添加';

  @override
  String get backupResultsAdding => '正在添加…';

  @override
  String backupResultsAddedBothSnack(int analysisCount, int chordsCount) {
    String _temp0 = intl.Intl.pluralLogic(
      analysisCount,
      locale: localeName,
      other: '$analysisCount 首歌曲',
    );
    String _temp1 = intl.Intl.pluralLogic(
      chordsCount,
      locale: localeName,
      other: '$chordsCount 首歌曲',
    );
    return '已为 $_temp0添加歌曲分析，为 $_temp1添加和弦';
  }

  @override
  String backupResultsAddedAnalysisSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '已为 $_temp0添加歌曲分析';
  }

  @override
  String backupResultsAddedChordsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲');
    return '已为 $_temp0添加和弦';
  }

  @override
  String get backupResultsNothingToAddSnack => '没有可添加的内容。这部手机上没有歌曲需要这些结果。';

  @override
  String get memoriesTitle => '回忆';

  @override
  String get memoriesMonths => '按月排列，最新在前。滑动查看更早的月份';

  @override
  String get memoriesWeeks => '按周排列，最新在前。滑动查看更早的周';

  @override
  String get memoriesThisWeek => '本周';

  @override
  String get memoriesLastWeek => '上周';

  @override
  String memoriesDates(String first, String last) {
    return '$first – $last';
  }

  @override
  String memoriesHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours 小时');
    return '$_temp0';
  }

  @override
  String memoriesMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes 分钟');
    return '$_temp0';
  }

  @override
  String memoriesSoFar(String time) {
    return '目前 · $time';
  }

  @override
  String memoriesDatesAndTime(String dates, String time) {
    return '$dates · $time';
  }

  @override
  String memoriesPlayedMost(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '播放最多 · $count 次');
    return '$_temp0';
  }

  @override
  String memoriesPlayedOnDay(int count, String day, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$day，你播放了 $count 次 $title。',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstHeard(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count 首歌曲是第一次听');
    return '$_temp0';
  }

  @override
  String memoriesFirstWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '你与 Suzu 的第一周：$count 首歌曲是第一次听',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '你与 Suzu 的第一个月：$count 首歌曲是第一次听',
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
  String get memoriesSongsGone => '你那时播放的歌曲已经不在这部手机上了。';

  @override
  String get memoriesYearAgo => '一年前的今天';

  @override
  String memoriesYearAgoPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '那天你播放了 $count 次。');
    return '$_temp0';
  }

  @override
  String get memoriesEmptyTitle => '你的回忆从这里开始';

  @override
  String get memoriesEmptyText => '随着你听歌，Suzu 会为你记下每个月：播放最多的歌、反复在听的歌，以及第一次听到的歌。';

  @override
  String get memoriesWeeksNote => '每个月结束后，会有自己的一页。';

  @override
  String get songNoteAdd => '添加笔记';

  @override
  String get songNoteChange => '修改笔记';

  @override
  String get songNoteField => '你的笔记';

  @override
  String get songNoteHint => '当时在哪里，和谁在一起…';

  @override
  String get songNoteHelp => '只有你能看到。这首歌再次播放时，它会悄悄显示。';

  @override
  String songNoteHelpWritten(String date) {
    return '写于 $date。修改内容后仍保留这个日期。';
  }

  @override
  String songNoteCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get songNoteEmpty => '请先输入几个字。';

  @override
  String get songNoteCancel => '取消';

  @override
  String get songNoteSave => '保存';

  @override
  String get songNoteDelete => '删除';

  @override
  String get songNoteSaved => '笔记已保存';

  @override
  String get songNoteChanged => '笔记已修改';

  @override
  String get songNoteDeleted => '笔记已删除';

  @override
  String get songNoteAddHint => '写几句关于这首歌的话。只有你能看到。';

  @override
  String songNoteWithDate(String date) {
    return '你的笔记 · $date';
  }

  @override
  String songNoteQuoted(String words) {
    return '“$words”';
  }

  @override
  String get songNoteCardChange => '修改';

  @override
  String get songNoteDeleteLabel => '删除笔记';

  @override
  String get yourNotesTitle => '你的笔记';

  @override
  String yourNotesPlay(String title, String words) {
    return '播放 $title。你的笔记：$words';
  }

  @override
  String yourNotesChange(String title) {
    return '修改 $title 的笔记';
  }

  @override
  String get yourNotesAdd => '为正在播放的歌曲添加笔记';

  @override
  String get yourNotesHint => '写几句当时在哪里、和谁在一起。只有你能看到。';

  @override
  String songNotePlaying(String words, String date) {
    return '你的笔记：$words。写于 $date。修改';
  }

  @override
  String get deskTitle => '桌上的 Suzu';

  @override
  String get deskClose => '关闭“桌上的 Suzu”';

  @override
  String get deskNight => '夜间：深色、调暗';

  @override
  String get deskChooseScene => '选择场景';

  @override
  String deskSceneOf(int n, int count) {
    return '场景 $n/$count';
  }

  @override
  String get deskSwipeHint => '左右滑动切换场景';

  @override
  String get deskScenes => '场景';

  @override
  String get deskDimAtNight => '夜间调暗';

  @override
  String deskDimAtNightHint(String from, String to) {
    return '从 $from 到 $to，场景会变深、变暗。';
  }

  @override
  String get deskStaysOnNote => '此页面打开时屏幕保持常亮，建议接上充电器。';

  @override
  String get deskSceneRecord => '唱片机';

  @override
  String get deskSceneCassette => '卡带机';

  @override
  String get deskSceneRadio => '老式收音机';

  @override
  String get deskSceneComputer => '90 年代电脑';

  @override
  String get deskSceneNeon => '霓虹之夜';

  @override
  String get deskSceneCalm => '宁静';

  @override
  String get deskPlaying => '播放中';

  @override
  String get deskPaused => '已暂停';

  @override
  String get deskRadioOffOn => '关 · 开';

  @override
  String get deskRadioTune => '调谐';

  @override
  String get deskStartStop => '启动 · 停止';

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
