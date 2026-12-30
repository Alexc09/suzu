// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'Suzu';

  @override
  String get navHome => 'Beranda';

  @override
  String get navLibrary => 'Koleksi';

  @override
  String get navPlaylists => 'Playlist';

  @override
  String get navSearch => 'Cari';

  @override
  String get topBarSettings => 'Setelan';

  @override
  String get topBarMenuStats => 'Statistik';

  @override
  String get topBarMore => 'Opsi lainnya';

  @override
  String get topBarRescanStarted => 'Memeriksa folder musikmu…';

  @override
  String get back => 'Kembali';

  @override
  String get close => 'Tutup';

  @override
  String get moreOptions => 'Opsi lainnya';

  @override
  String get pageSettings => 'Setelan';

  @override
  String get pageStats => 'Statistikmu';

  @override
  String get unknownArtist => 'Artis tidak dikenal';

  @override
  String get unknownAlbum => 'Album tidak dikenal';

  @override
  String songCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu',
      zero: 'Tidak ada lagu',
    );
    return '$_temp0';
  }

  @override
  String mixMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount lagu');
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount dengan vokal',
      zero: 'tanpa vokal',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get mixMoodCalm => 'Kalem';

  @override
  String get mixMoodEnergetic => 'Berenergi';

  @override
  String get mixOnHome => 'Di Beranda';

  @override
  String aiTagSure(String styles) {
    return 'Terdengar seperti: $styles';
  }

  @override
  String aiTagMaybe(String styles) {
    return 'Mungkin $styles';
  }

  @override
  String get aiTagUnsure => 'Gaya: belum pasti';

  @override
  String aiTagFixedByYou(String styles) {
    return 'Terdengar seperti: $styles. Sudah kamu perbaiki';
  }

  @override
  String songMoreFor(String title) {
    return 'Lainnya untuk $title';
  }

  @override
  String get songNowPlaying => 'Sedang diputar';

  @override
  String get miniPlayerOpen => 'Buka Sedang diputar';

  @override
  String get play => 'Putar';

  @override
  String get pause => 'Jeda';

  @override
  String get next => 'Berikutnya';

  @override
  String get previous => 'Sebelumnya';

  @override
  String get undoFailed => 'Tidak bisa diurungkan.';

  @override
  String get undoTryAgain => 'Coba lagi';

  @override
  String get saveFailed => 'Tidak bisa menyimpan. Tidak ada yang diubah.';

  @override
  String get soundSaveFailed =>
      'Tidak bisa menyimpan. Suzu mungkin melupakan perubahan ini saat ditutup.';

  @override
  String get undo => 'Urungkan';

  @override
  String get loading => 'Memuat';

  @override
  String get sheetDragHandle => 'Tarik ke bawah untuk menutup';

  @override
  String get libraryTabSongs => 'Lagu';

  @override
  String get libraryTabAlbums => 'Album';

  @override
  String get libraryTabArtists => 'Artis';

  @override
  String get libraryTabFolders => 'Folder';

  @override
  String get libraryTabStyles => 'Gaya';

  @override
  String librarySongsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$shown dari $total lagu',
    );
    return '$_temp0';
  }

  @override
  String librarySortButtonLabel(String choice) {
    return 'Urutkan: $choice. Ubah';
  }

  @override
  String librarySortChoice(String key, String direction) {
    return '$key · $direction';
  }

  @override
  String get librarySortSheetTitle => 'Urutkan lagu';

  @override
  String get librarySortTitle => 'Judul';

  @override
  String get librarySortTitleHint => 'Nama lagu';

  @override
  String get librarySortArtist => 'Artis';

  @override
  String get librarySortArtistHint => 'Lagu tanpa artis ditaruh di akhir';

  @override
  String get librarySortAlbum => 'Album';

  @override
  String get librarySortAlbumHint => 'Lagu tanpa album ditaruh di akhir';

  @override
  String get librarySortDateAdded => 'Tanggal ditambahkan';

  @override
  String get librarySortDateAddedHint => 'Kapan file masuk ke ponsel';

  @override
  String get librarySortYear => 'Tahun rilis';

  @override
  String librarySortYearHint(int withYear, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total lagu punya');
    return '$withYear dari $_temp0 tahun di tag. Sisanya di akhir.';
  }

  @override
  String get librarySortLength => 'Durasi';

  @override
  String get librarySortLengthHint => 'Lama tiap lagu';

  @override
  String get librarySortOrder => 'Urutan';

  @override
  String get librarySortAToZ => 'A ke Z';

  @override
  String get librarySortZToA => 'Z ke A';

  @override
  String get librarySortOldestFirst => 'Terlama dulu';

  @override
  String get librarySortNewestFirst => 'Terbaru dulu';

  @override
  String get librarySortShortestFirst => 'Terpendek dulu';

  @override
  String get librarySortLongestFirst => 'Terpanjang dulu';

  @override
  String get libraryDone => 'Selesai';

  @override
  String get libraryNoYear => 'Tanpa tahun';

  @override
  String get libraryFilter => 'Filter';

  @override
  String libraryFilterOn(int count) {
    return 'Filter, $count aktif';
  }

  @override
  String libraryFilterRemove(String name) {
    return 'Hapus filter $name';
  }

  @override
  String get libraryFilterClearAll => 'Hapus semua';

  @override
  String get libraryFiltersCleared => 'Filter dihapus';

  @override
  String get libraryFilterEmptyTitle => 'Tidak ada lagu yang cocok dengan filter ini';

  @override
  String get libraryFilterEmptyText => 'Hapus salah satu filter di atas, atau hapus semuanya.';

  @override
  String get libraryFilterClearFilters => 'Hapus filter';

  @override
  String get libraryFilterSheetTitle => 'Filter lagu';

  @override
  String get libraryFilterSheetSubtitle =>
      'Dalam satu kelompok, lagu boleh cocok dengan salah satu pilihanmu. Antar kelompok, lagu harus cocok dengan semuanya.';

  @override
  String get libraryFilterAnalysingNote =>
      'Hanya lagu yang sudah dianalisis yang punya tag gaya, suasana, tempo, dan lainnya. Sisanya menyusul setelah analisis selesai.';

  @override
  String get libraryFilterName => 'Nama';

  @override
  String get libraryFilterNameHint => 'Judul atau artis';

  @override
  String get libraryFilterNameLabel => 'Judul atau artis berisi';

  @override
  String libraryFilterNameChip(String name) {
    return '“$name”';
  }

  @override
  String get libraryFilterAnyTime => 'Kapan saja';

  @override
  String get libraryFilterThisYear => 'Tahun ini';

  @override
  String get libraryFilterLastYear => 'Tahun lalu';

  @override
  String libraryFilterYearAndOlder(String year) {
    return '$year dan sebelumnya';
  }

  @override
  String get libraryFilterAddedThisYear => 'Ditambahkan tahun ini';

  @override
  String get libraryFilterAddedLastYear => 'Ditambahkan tahun lalu';

  @override
  String libraryFilterAddedYear(String year) {
    return 'Ditambahkan $year';
  }

  @override
  String libraryFilterAddedYearAndOlder(String year) {
    return 'Ditambahkan $year dan sebelumnya';
  }

  @override
  String get libraryFilterRating => 'Rating';

  @override
  String get libraryFilterRatingGroup => 'Rating, minimal';

  @override
  String get libraryFilterRatingAny => 'Semua rating';

  @override
  String libraryFilterStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars bintang ke atas',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterFiveStars => '5 bintang';

  @override
  String libraryFilterRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu',
      zero: 'tidak ada lagu',
    );
    return ' · $_temp0';
  }

  @override
  String get libraryFilterRatingNone =>
      'Belum ada lagu yang diberi rating di sini. Beri bintang di Info lagu.';

  @override
  String get libraryFilterStyle => 'Gaya';

  @override
  String get libraryFilterFindStyle => 'Cari gaya';

  @override
  String libraryFilterStyleNote(int shown, int total) {
    return 'Menampilkan $shown gaya terbesar dari $total. Ketik untuk mencari lainnya.';
  }

  @override
  String get libraryFilterKeepTyping => 'Terus ketik untuk melihat lainnya.';

  @override
  String libraryFilterNoStyle(String query) {
    return 'Tidak ada gaya yang namanya memuat “$query”.';
  }

  @override
  String get libraryFilterLanguage => 'Bahasa nyanyian';

  @override
  String get libraryFilterVoice => 'Suara';

  @override
  String get libraryFilterVocals => 'Vokal';

  @override
  String get libraryFilterInstrumental => 'Instrumental';

  @override
  String moodName(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'Santai',
      'happy': 'Ceria',
      'sad': 'Sedih',
      'aggressive': 'Agresif',
      'party': 'Pesta',
      'other': 'Akustik',
    });
    return '$_temp0';
  }

  @override
  String moodNameLower(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'santai',
      'happy': 'ceria',
      'sad': 'sedih',
      'aggressive': 'agresif',
      'party': 'pesta',
      'other': 'akustik',
    });
    return '$_temp0';
  }

  @override
  String get libraryFilterMood => 'Suasana';

  @override
  String get libraryFilterTempo => 'Tempo';

  @override
  String get libraryTempoAny => 'Semua tempo';

  @override
  String libraryTempoUnder(int bpm) {
    return 'Di bawah $bpm BPM';
  }

  @override
  String libraryTempoAndUp(int bpm) {
    return '$bpm BPM ke atas';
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
  String get libraryTempoSlow => 'Lambat';

  @override
  String get libraryTempoMedium => 'Sedang';

  @override
  String get libraryTempoFast => 'Cepat';

  @override
  String libraryTempoPresetUnder(int bpm) {
    return 'di bawah $bpm';
  }

  @override
  String libraryTempoPresetRange(int low, int high) {
    return '$low–$high';
  }

  @override
  String libraryTempoPresetAndUp(int bpm) {
    return '$bpm ke atas';
  }

  @override
  String libraryFilterShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tampilkan semua $count lagu',
    );
    return '$_temp0';
  }

  @override
  String libraryFilterShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tampilkan $count lagu',
    );
    return '$_temp0';
  }

  @override
  String get libraryFilterNoMatch => 'Tidak ada lagu yang cocok';

  @override
  String libraryFolderSummary(int folders, int songs) {
    String _temp0 = intl.Intl.pluralLogic(folders, locale: localeName, other: '$folders folder');
    String _temp1 = intl.Intl.pluralLogic(songs, locale: localeName, other: '$songs lagu');
    return '$_temp0 · $_temp1';
  }

  @override
  String get libraryMusicRoot => '(Folder utama)';

  @override
  String get libraryPlayNext => 'Putar berikutnya';

  @override
  String get libraryAddToEndOfQueue => 'Tambahkan ke akhir antrean';

  @override
  String get libraryAddToPlaylist => 'Tambahkan ke playlist…';

  @override
  String get libraryGoToAlbum => 'Buka album';

  @override
  String get libraryGoToArtist => 'Buka artis';

  @override
  String get libraryLoadError => 'Tidak bisa memuat lagumu.';

  @override
  String get libraryTryAgain => 'Coba lagi';

  @override
  String get stylesAnalysingText =>
      'Angka menunjukkan lagu yang sudah dianalisis. Angkanya bertambah selama analisis berjalan.';

  @override
  String stylesAnalysisPausedText(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$done dari $total lagu selesai. Angka hanya menghitung lagu yang sudah dianalisis.',
      zero: 'Angka menunjukkan lagu yang sudah dianalisis.',
    );
    return '$_temp0';
  }

  @override
  String get stylesAnalysisNotRunningText =>
      'Analisis tidak berjalan, jadi angka hanya mencakup lagu-lagu ini. Mulai di Setelan › Fitur AI.';

  @override
  String stylesSongsSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu sejauh ini',
    );
    return '$_temp0';
  }

  @override
  String get stylesPinned => 'Disematkan';

  @override
  String get stylesPickLabels => 'Pilih label';

  @override
  String get stylesNothingPinned =>
      'Belum ada yang disematkan. Ketuk Pilih label untuk memilih gaya yang kamu sukai.';

  @override
  String stylesLabelMeta(String group, String songs) {
    return '$group · $songs';
  }

  @override
  String get stylesLanguageSung => 'Bahasa nyanyian';

  @override
  String get stylesMoreStyles => 'Gaya lainnya';

  @override
  String stylesStyleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count gaya');
    return '$_temp0';
  }

  @override
  String stylesShowAll(int count) {
    return 'Tampilkan semua $count gaya, per kelompok';
  }

  @override
  String get stylesShowFewer => 'Tampilkan lebih sedikit';

  @override
  String get stylesLanguagesSung => 'Bahasa nyanyian';

  @override
  String stylesLanguageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count bahasa');
    return '$_temp0';
  }

  @override
  String get stylesHiddenByYou => 'Disembunyikan olehmu';

  @override
  String get stylesShowAgain => 'Tampilkan lagi';

  @override
  String stylesShowsAgain(String label) {
    return '$label tampil lagi di Gaya';
  }

  @override
  String get stylesBeforeTitle => 'Gaya muncul setelah analisis';

  @override
  String stylesBeforeText(int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '0 dari $total lagu');
    return 'Aplikasi mendengarkan tiap lagu sekali, di ponselmu, lalu mengelompokkannya ke gaya seperti J-pop atau Ambient. Belum dimulai: $_temp0 sejauh ini.';
  }

  @override
  String get stylesBeforeStartedText =>
      'Aplikasi mendengarkan tiap lagu sekali, di ponselmu, lalu mengelompokkannya ke gaya seperti J-pop atau Ambient. Yang pertama akan segera muncul di sini.';

  @override
  String get stylesBeforeCheck => 'Lagu, album, artis, dan folder tetap berfungsi seperti biasa.';

  @override
  String get stylesMoveUp => 'Naikkan';

  @override
  String get stylesMoveDown => 'Turunkan';

  @override
  String stylesDragHandle(String label) {
    return 'Atur ulang urutan $label';
  }

  @override
  String get stylesPickerSubtitle =>
      'Label yang disematkan tampil pertama di tab Gaya. Hanya label yang ada di lagumu yang tercantum.';

  @override
  String get stylesPickerSearch => 'Ketik gaya atau bahasa, mis. K-pop';

  @override
  String get stylesPickerFieldLabel => 'Cari gaya dan bahasa';

  @override
  String get stylesPickerMostSongs => 'Lagu terbanyak';

  @override
  String stylesPickerLabelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count label');
    return '$_temp0';
  }

  @override
  String get stylesPickerNoMatchTitle => 'Belum ada lagu dengan label ini';

  @override
  String get stylesPickerNoMatchText => 'Hanya gaya dan bahasa yang ada di lagumu yang tercantum.';

  @override
  String get stylesPin => 'Sematkan';

  @override
  String get stylesPinToStyles => 'Sematkan ke Gaya';

  @override
  String get stylesUnpinFromStyles => 'Lepas sematan dari Gaya';

  @override
  String get stylesHideLabel => 'Sembunyikan label ini';

  @override
  String stylesHidden(String label) {
    return '$label disembunyikan dari Gaya';
  }

  @override
  String stylesTip(String label) {
    return 'Ada lagu yang salah di sini? Ketuk ⋮ di sebelahnya, lalu “Bukan $label”.';
  }

  @override
  String stylesNotLabel(String label) {
    return 'Bukan $label';
  }

  @override
  String stylesRemovedFrom(String label) {
    return 'Dikeluarkan dari $label';
  }

  @override
  String get stylesRemovedByYou => 'Dikeluarkan olehmu';

  @override
  String stylesYouSaidNot(String label) {
    return 'Katamu: bukan $label';
  }

  @override
  String get stylesPutBack => 'Kembalikan';

  @override
  String stylesPutBackIn(String label) {
    return 'Kembalikan ke $label';
  }

  @override
  String get stylesChangesStay =>
      'Perubahanmu tetap tersimpan. Analisis baru tidak akan membatalkannya.';

  @override
  String get stylesNotStartedTitle => 'Menganalisis…';

  @override
  String get stylesNotStartedText => 'Lagu muncul di sini setelah aplikasi mendengarkannya.';

  @override
  String get stylesEmptyText => 'Semuanya sudah kamu keluarkan. Kembalikan lagu di bawah.';

  @override
  String get stylesSortTitle => 'Urutkan gaya';

  @override
  String get stylesSortSubtitle => 'Untuk Gaya lainnya di tab Gaya';

  @override
  String get stylesSortMost => 'Lagu terbanyak';

  @override
  String get stylesSortMostHint => 'Gaya terbesar dulu';

  @override
  String get stylesSortFewest => 'Lagu tersedikit';

  @override
  String get stylesSortFewestHint => 'Gaya terkecil dulu';

  @override
  String get stylesSortAToZ => 'A ke Z';

  @override
  String get stylesSortAToZHint => 'Menurut nama';

  @override
  String get stylesSortFamily => 'Menurut rumpun gaya';

  @override
  String get stylesSortFamilyHint => 'Dikelompokkan, mis. Pop atau Klasik';

  @override
  String stylesSortButtonLabel(String order) {
    return 'Urutkan gaya: $order. Ubah';
  }

  @override
  String stylesShowAllPlain(int count) {
    return 'Tampilkan semua $count gaya';
  }

  @override
  String get stylesHoldToHide => 'Tahan sebuah bahasa untuk menyembunyikannya.';

  @override
  String stylesHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '“$label” disembunyikan. $count lagunya tetap ada.',
      zero: '“$label” disembunyikan.',
    );
    return '$_temp0';
  }

  @override
  String get stylesEmptyNow => 'Tidak ada lagu di sini';

  @override
  String get stylesEmptyYet => 'Belum ada lagu di sini';

  @override
  String get mixesAllTitle => 'Semua mix bunyi';

  @override
  String mixesInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagumu');
    return '$_temp0, dikelompokkan di ponselmu berdasarkan bunyinya. Tiap lagu ada di satu mix.';
  }

  @override
  String get mixesOnHomeNow => 'Di Beranda sekarang';

  @override
  String get mixesMore => 'Mix lainnya';

  @override
  String get mixesHiddenFromHome => 'Disembunyikan dari Beranda';

  @override
  String get mixesShowOnHome => 'Tampilkan lagi di Beranda';

  @override
  String mixesShowOnHomeLabel(String title) {
    return 'Tampilkan $title lagi di Beranda';
  }

  @override
  String mixesShowsOnHomeAgain(String title) {
    return '“$title” bisa tampil lagi di Beranda';
  }

  @override
  String get mixesFootnote =>
      'Beranda mengganti mix ini sesuai yang terakhir kamu putar dan waktu. Mix yang lebih kalem tampil dulu di larut malam.';

  @override
  String mixesNamesTitle(String names) {
    return '$names & lainnya';
  }

  @override
  String mixesFullTitle(String mood, String names) {
    return '$mood · $names & lainnya';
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
    return 'Terdengar seperti $styles';
  }

  @override
  String mixesGuessLanguage(String language) {
    return 'Sebagian besar $language';
  }

  @override
  String mixesGuessStylesAndLanguage(String styles, String language) {
    return 'Terdengar seperti $styles · sebagian besar $language';
  }

  @override
  String mixesPageMeta(int songCount, int singingCount) {
    String _temp0 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount lagu');
    String _temp1 = intl.Intl.pluralLogic(
      singingCount,
      locale: localeName,
      other: '$singingCount dengan vokal',
      zero: 'tanpa vokal',
    );
    return '$_temp0 · $_temp1 · dipilih dari bunyinya';
  }

  @override
  String get mixesSoundsLike => 'Terdengar seperti';

  @override
  String get mixesPlay => 'Putar';

  @override
  String get mixesPlayNext => 'Putar berikutnya';

  @override
  String get mixesAddToEnd => 'Tambahkan ke akhir antrean';

  @override
  String get mixesAddedToEnd => 'Ditambahkan ke akhir antrean';

  @override
  String get mixesSongIsPlaying => 'Lagu ini sedang diputar';

  @override
  String get mixesEmptyTitle => 'Belum ada mix bunyi';

  @override
  String get mixesEmptyMessage => 'Mix bunyi muncul di sini setelah lagumu dianalisis.';

  @override
  String get mixesLoadError => 'Tidak bisa memuat mix bunyi';

  @override
  String get mixesTryAgain => 'Coba lagi';

  @override
  String get mixesOneTitle => 'Mix bunyi';

  @override
  String get libraryScanFindingSongs => 'Mencari lagu…';

  @override
  String get libraryScanSavingChanges => 'Memperbarui koleksimu…';

  @override
  String libraryScanSongsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu ditemukan',
      zero: 'Tidak ada lagu ditemukan',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNewSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu baru ditambahkan',
      zero: 'Tidak ada lagu baru ditemukan',
    );
    return '$_temp0';
  }

  @override
  String libraryScanNoChanges(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Tidak ada perubahan. $_temp0. Diperiksa pukul $time.';
  }

  @override
  String libraryScanChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Koleksi diperbarui. Sekarang $_temp0.';
  }

  @override
  String get libraryScanFailed => 'Tidak bisa memeriksa musikmu. Coba lagi.';

  @override
  String get libraryScanAccessLostTitle => 'Akses musik dimatikan';

  @override
  String get libraryScanAccessLostMessage =>
      'Android mematikannya, biasanya setelah pembaruan sistem. Sebelum dinyalakan lagi, aplikasi tidak bisa memutar atau menemukan lagu.';

  @override
  String get libraryScanTurnBackOn => 'Nyalakan lagi';

  @override
  String get libraryScanTryAgain => 'Coba lagi';

  @override
  String get libraryScanRescan => 'Pindai ulang koleksi';

  @override
  String get libraryScanRescanToApply => 'Pindai ulang dengan folder ini';

  @override
  String libraryScanFolderRoot(String folder) {
    return 'Lagu langsung di $folder';
  }

  @override
  String get libraryScanFolderSeparator => ' › ';

  @override
  String libraryScanFolderSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0';
  }

  @override
  String libraryScanFolderSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 · dilewati';
  }

  @override
  String libraryScanShowAllFolders(int count) {
    return 'Tampilkan semua $count folder';
  }

  @override
  String libraryScanFoldersHeader(int count) {
    return 'Folder · $count';
  }

  @override
  String get libraryScanNoFoldersTitle => 'Musik tidak ditemukan';

  @override
  String get libraryScanNoFoldersMessage =>
      'Belum ada lagu di ponsel ini. Salin musik ke folder Music atau Download, lalu coba lagi.';

  @override
  String get libraryScanFoldersFailed => 'Tidak bisa menampilkan daftar foldermu.';

  @override
  String get libraryScanFoldersPageTitle => 'Folder musik';

  @override
  String libraryScanSummaryLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'lagu di koleksimu');
    return '$_temp0';
  }

  @override
  String libraryScanSummaryAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dari semua $count folder. Hapus centang folder untuk mengeluarkan lagunya.',
    );
    return '$_temp0';
  }

  @override
  String libraryScanSummarySkipped(int folderCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      folderCount,
      locale: localeName,
      other: '$folderCount folder',
    );
    String _temp1 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount lagu');
    String _temp2 = intl.Intl.pluralLogic(folderCount, locale: localeName, other: 'Lagunya');
    return 'Dilewati: $_temp0 dengan $_temp1. $_temp2 tidak masuk aplikasi, tetapi tidak dihapus.';
  }

  @override
  String get libraryScanTickAll => 'Centang semua folder';

  @override
  String get libraryScanNoFolderTicked => 'Centang minimal satu folder.';

  @override
  String libraryScanSongsAfterRescan(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 setelah dipindai ulang dengan folder ini.';
  }

  @override
  String get libraryScanLeaveTitle => 'Pindai ulang dengan folder ini?';

  @override
  String libraryScanLeaveMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 setelah dipindai ulang. Buang akan membiarkan koleksimu seperti sekarang.';
  }

  @override
  String get libraryScanLeaveRescan => 'Pindai ulang';

  @override
  String get libraryScanLeaveDiscard => 'Buang';

  @override
  String get musicPlacesHeader => 'Tempat mencari musik';

  @override
  String musicPlacesInternalSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Penyimpanan internal · $_temp0';
  }

  @override
  String get musicPlacesInternalNone => 'Penyimpanan internal · tidak ada lagu';

  @override
  String get musicPlacesNoneYet => 'Belum ada lagu ditemukan';

  @override
  String musicPlacesStop(String name) {
    return 'Berhenti mencari di $name';
  }

  @override
  String get musicPlacesAdd => 'Tambah folder';

  @override
  String get musicPlacesAddHint => 'Misalnya folder di kartu SD';

  @override
  String musicPlacesAddBack(String name) {
    return 'Tambahkan $name lagi';
  }

  @override
  String musicPlacesBackSnack(String name) {
    return 'Mencari di $name lagi.';
  }

  @override
  String musicPlacesStoppedAnnounce(String name) {
    return 'Berhenti mencari di $name. Tombol Urungkan tersedia.';
  }

  @override
  String musicPlacesUndoLabel(String name) {
    return 'Urungkan: cari di $name lagi';
  }

  @override
  String get musicPlacesDownloadOff =>
      'Download tidak ada di daftar, dan pemilih folder Android tidak bisa memilihnya. Tambahkan lagi di sini, atau pilih folder lain.';

  @override
  String get musicPlacesMusicOffLine =>
      'Music tidak ada di daftar. Tambahkan lagi di sini, atau pilih folder lain.';

  @override
  String get musicPlacesBothOff =>
      'Music dan Download tidak ada di daftar, dan pemilih folder Android tidak bisa memilih Download. Tambahkan lagi di sini, atau pilih folder lain.';

  @override
  String get musicPlacesChooseFolder => 'Pilih folder';

  @override
  String get musicPlacesMusicOff =>
      'Aplikasi sekarang tidak mencari di Music, jadi lagunya tidak masuk. Lagunya tidak dihapus.';

  @override
  String get musicPlacesNoSongs =>
      'Aplikasi tidak menemukan lagu di tempat yang dicari. Tambahkan folder tempat musikmu berada.';

  @override
  String musicPlacesAddedSnack(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu ditemukan.',
      zero: 'Tidak ada lagu baru.',
    );
    return 'Sekarang juga mencari di $name. $_temp0';
  }

  @override
  String musicPlacesAddedSnackFirstStart(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu ditemukan di sana.',
      zero: 'Tidak ada lagu di sana.',
    );
    return 'Sekarang juga mencari di $name. $_temp0';
  }

  @override
  String musicPlacesStoppedSnack(String name) {
    return 'Berhenti mencari di $name';
  }

  @override
  String musicPlacesAlready(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aplikasi sudah mencari di $name dan menemukan $count lagu di sana.',
      zero: 'Aplikasi sudah mencari di $name, tetapi tidak menemukan lagu di sana.',
    );
    return '$_temp0';
  }

  @override
  String get musicPlacesNotSupported =>
      'Folder itu tidak bisa dipakai. Pilih folder di penyimpanan ponsel atau kartu SD.';

  @override
  String get musicPlacesPickAgain => 'Pilih lagi';

  @override
  String get musicPlacesOtherHeader => 'Tempat lain';

  @override
  String get musicPlacesOtherAdd => 'Tambah folder';

  @override
  String onboardingStepOf(int step, int count) {
    return 'Langkah $step dari $count';
  }

  @override
  String get onboardingWelcomeTitle => 'Musikmu, di ponselmu';

  @override
  String get onboardingGetStarted => 'Mulai';

  @override
  String get onboardingPermissionTitle => 'Izinkan akses musik';

  @override
  String get onboardingAllowAccess => 'Izinkan akses';

  @override
  String get onboardingDeniedTitle => 'Akses musik mati';

  @override
  String get onboardingOpenAppSettings => 'Buka setelan aplikasi';

  @override
  String get onboardingTryAgain => 'Coba lagi';

  @override
  String get onboardingFoldersTitle => 'Pilih folder musik';

  @override
  String get onboardingContinue => 'Lanjutkan';

  @override
  String get onboardingAnalysisTitle => 'Analisis lagu';

  @override
  String get onboardingAnalysisQuestion => 'Kapan harus berjalan?';

  @override
  String get onboardingAnalysisStartNow => 'Mulai sekarang';

  @override
  String get onboardingAnalysisStartNowHint =>
      'Berjalan di latar belakang. Paling cepat saat mengisi daya.';

  @override
  String get onboardingAnalysisWhileCharging => 'Hanya saat mengisi daya';

  @override
  String get onboardingAnalysisWhileChargingHint => 'Hemat baterai, tetapi lebih lama.';

  @override
  String get onboardingAnalysisNotNow => 'Jangan sekarang';

  @override
  String get onboardingAnalysisNotNowHint => 'Kamu bisa memulainya nanti di Setelan › Fitur AI.';

  @override
  String get onboardingAnalysisNotificationsNote =>
      'Setelah Selesai, Android bertanya apakah aplikasi boleh mengirim notifikasi: kemajuan analisis ditampilkan di sana.';

  @override
  String get onboardingDone => 'Selesai';

  @override
  String get settingsGroupLibrary => 'Koleksi';

  @override
  String get settingsMusicFolders => 'Folder musik';

  @override
  String get settingsMusicFoldersSubtitle => 'Pilih folder yang dipindai';

  @override
  String get settingsRescan => 'Pindai ulang koleksi';

  @override
  String get settingsRescanRunning => 'Memeriksa musikmu…';

  @override
  String get settingsRescanAccessLost => 'Akses musik mati. Ketuk untuk menyalakannya lagi.';

  @override
  String get settingsRescanFailed => 'Tidak bisa memeriksa musikmu. Ketuk untuk coba lagi.';

  @override
  String get settingsDeleteWithoutAsking => 'Hapus tanpa bertanya';

  @override
  String get settingsDeleteWithoutAskingOffSubtitle =>
      'Mati. Android bertanya sebelum tiap penghapusan dan tiap Urungkan. Izinkan aplikasi ini di Media management (Samsung: Manage media).';

  @override
  String get settingsDeleteWithoutAskingSuzuAsksSubtitle =>
      'Mati. Suzu bertanya sebelum tiap penghapusan.';

  @override
  String get settingsDeleteWithoutAskingOnSubtitle =>
      'Lagu masuk ke sampah ponsel tanpa pop-up. Urungkan tetap bisa mengembalikannya.';

  @override
  String get settingsDeleteWithoutAskingOpenFailed =>
      'Tidak bisa membuka setelan. Buka aplikasi Setelan dan cari Media management atau Manage media.';

  @override
  String get settingsDeleteWithoutAskingTurnedOn =>
      'Hapus tanpa bertanya sudah aktif. Lagu yang dihapus tetap masuk ke sampah ponsel.';

  @override
  String get settingsGroupAi => 'Fitur AI';

  @override
  String get settingsAiSwitch => 'Analisis lagu dan saran';

  @override
  String get settingsAiOnSubtitle => 'Tag, saran, dan mix bunyi ditampilkan.';

  @override
  String get settingsAiOffSubtitle => 'Mati. Tag, saran, dan mix bunyi disembunyikan.';

  @override
  String get settingsAiOnPhone => 'Analisis berjalan di ponselmu. Tidak ada yang dikirim keluar.';

  @override
  String get settingsAiOffSnack => 'Fitur AI mati. Tag, saran, dan mix bunyi disembunyikan.';

  @override
  String get settingsAiOnSnack => 'Fitur AI aktif';

  @override
  String get settingsGroupLook => 'Tampilan';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsThemeLight => 'Terang';

  @override
  String get settingsThemeDark => 'Gelap';

  @override
  String get settingsThemeSystem => 'Ikuti sistem';

  @override
  String get settingsThemeCandy => 'Candy';

  @override
  String get settingsThemeSky => 'Sky';

  @override
  String get settingsThemeCloud => 'Cloud';

  @override
  String get settingsThemeFox => 'Fox';

  @override
  String get settingsColoursFollowSong => 'Warna mengikuti lagu';

  @override
  String get settingsColoursFollowSongNote =>
      'Latar dan tombol mengambil warna dari sampul lagu yang diputar.';

  @override
  String get settingsColoursFollowSongNotePastel =>
      'Tombol dan Sedang diputar mengambil warna dari sampul lagu yang diputar.';

  @override
  String get settingsColoursFollowSongNoteOff => 'Mati. Warnanya sama untuk semua lagu.';

  @override
  String get allFeaturesTitle => 'Semua fitur';

  @override
  String get allFeaturesRowSubtitle => 'Apa saja yang bisa dilakukan Suzu';

  @override
  String allFeaturesIntro(int count) {
    return 'Apa saja yang bisa dilakukan Suzu, dalam $count fitur.';
  }

  @override
  String get featureGroupUnderstands => 'Memahami musikmu';

  @override
  String get featureGroupSound => 'Suara';

  @override
  String get featureGroupPlayAlong => 'Ikut bermain';

  @override
  String get featureGroupLibrary => 'Koleksimu';

  @override
  String get featureGroupPhone => 'Di ponselmu';

  @override
  String get featureSongAnalysisName => 'Analisis lagu';

  @override
  String get featureSongAnalysisLine =>
      'AI di ponsel memberi tag gaya, suasana, tempo, nada dasar, dan bahasa pada tiap lagu.';

  @override
  String get featureSearchName => 'Cari berdasarkan nuansa';

  @override
  String get featureSearchLine => 'Cari lewat suasana, gaya, bahasa, vokal, dan instrumen.';

  @override
  String get featureSmartPlaylistsName => 'Playlist pintar';

  @override
  String get featureSmartPlaylistsLine => 'Atur syarat sekali; lagu yang cocok masuk sendiri.';

  @override
  String get featureSoundMixesName => 'Mix bunyi';

  @override
  String get featureSoundMixesLine =>
      'Beranda mengelompokkan koleksimu ke dalam mix lagu yang bunyinya mirip.';

  @override
  String get featureMusicMapName => 'Peta musik';

  @override
  String get featureMusicMapLine =>
      'Musikmu sebagai kota kecil, dengan satu kawasan untuk tiap jenis musik.';

  @override
  String get featureMoreLikeThisName => 'Yang mirip dengan ini';

  @override
  String get featureMoreLikeThisLine =>
      'Lagu di koleksimu yang bunyinya mirip dengan yang sedang diputar.';

  @override
  String get featureShuffleSimilarityName => 'Acak berdasarkan kemiripan';

  @override
  String get featureShuffleSimilarityLine =>
      'Tiap lagu berikutnya bunyinya mirip dengan lagu sebelumnya.';

  @override
  String get featureEqualizerName => 'Ekualiser';

  @override
  String get featureEqualizerLine =>
      'Sederhana atau Lanjutan, dengan 8.850 koreksi headphone bawaan.';

  @override
  String get featureLoudnessName => 'Penyetaraan kenyaringan';

  @override
  String get featureLoudnessLine =>
      'Semua lagu diputar dengan volume serupa: Pelan, Normal, atau Keras.';

  @override
  String get featureEffectsName => 'EQ & FX';

  @override
  String get featureEffectsLine => 'Sebelas efek dan suara siap pakai. Simpan suaramu sendiri.';

  @override
  String get featureSongFileLine =>
      'File baru dengan efek, kecepatan, dan tinggi nada pilihanmu. Lagu aslinya tetap sama.';

  @override
  String get featureSpeedPitchName => 'Kecepatan dan tinggi nada';

  @override
  String get featureSpeedPitchLine =>
      'Dari setengah sampai dua kali kecepatan, dan enam semiton naik atau turun.';

  @override
  String get featureChordsName => 'Chord';

  @override
  String get featureChordsLine =>
      'Chord seiring lagu diputar, untuk gitar, piano, bass, dan ukulele.';

  @override
  String get featureProgressionsName => 'Progresi chord';

  @override
  String get featureProgressionsLine =>
      'Chord yang berulang, lengkap dengan namanya. Langsung lompat ke sana, dan lihat lagu mana saja yang memakainya.';

  @override
  String get featureLyricsName => 'Lirik karaoke';

  @override
  String get featureLyricsLine => 'Lirik mengikuti lagu baris demi baris, atau kata demi kata.';

  @override
  String get featureTrimName => 'Potong lagu';

  @override
  String get featureTrimLine => 'Buang bagian sunyi atau bising di awal atau akhir lagu.';

  @override
  String get featureEditTagsName => 'Edit tag';

  @override
  String get featureEditTagsLine =>
      'Judul, artis, album, sampul, lirik, dan lainnya, dengan Urungkan.';

  @override
  String get featureStatsName => 'Statistikmu';

  @override
  String get featureStatsLine =>
      'Berapa lama, kapan, dan siapa yang kamu dengarkan. Dihitung di ponselmu.';

  @override
  String get featureFavouritesName => 'Favorit dan rating';

  @override
  String get featureFavouritesLine =>
      'Hati dan 1 sampai 5 bintang. Keduanya bisa jadi syarat playlist.';

  @override
  String get featurePlaylistFilesName => 'Impor dan ekspor playlist';

  @override
  String get featurePlaylistFilesLine =>
      'Impor M3U dan M3U8; ekspor berkasnya saja atau sebagai zip bersama lagunya.';

  @override
  String get featureBackupName => 'Cadangan';

  @override
  String get featureBackupLine => 'Playlist, setelan, dan analisis lagu, ke folder pilihanmu.';

  @override
  String get featureDeleteName => 'Hapus dengan Urungkan';

  @override
  String get featureDeleteLine => 'Lagu yang dihapus masuk ke sampah ponsel dulu.';

  @override
  String get featureCarName => 'Android Auto';

  @override
  String get featureCarLine => 'Playlist, mix bunyi, folder, dan artismu di mobil.';

  @override
  String get featureWidgetsName => 'Widget';

  @override
  String get featureWidgetsLine =>
      'Dua widget layar utama: putar dan lewati, plus Suka di widget besar.';

  @override
  String get featureSleepTimerName => 'Timer tidur';

  @override
  String get featureSleepTimerLine =>
      'Memudar setelah beberapa menit, atau berhenti di akhir lagu.';

  @override
  String get featureThemesName => 'Tema';

  @override
  String get featureThemesLine => 'Terang, Gelap, hitam AMOLED, dan empat tema pastel.';

  @override
  String get featureLanguagesName => 'Sebelas bahasa';

  @override
  String get featureLanguagesLine => 'Pilih bahasa aplikasi di Setelan.';

  @override
  String get featureTourLabel => 'Apa saja yang bisa dilakukan Suzu';

  @override
  String get featureTourSkip => 'Lewati';

  @override
  String get featureTourNext => 'Lanjut';

  @override
  String get featureTourDone => 'Oke, ayo mulai';

  @override
  String get featureTourSeeAll => 'Lihat semua fitur';

  @override
  String featureTourDot(int number, int count, String title) {
    return '$number dari $count: $title';
  }

  @override
  String get featureTourAnalysisTitle => 'Suzu memahami lagumu';

  @override
  String get featureTourAnalysisText =>
      'AI di ponsel mendengarkan tiap lagu sekali dan memberi tag gaya, suasana, tempo, nada dasar, dan bahasa nyanyiannya.';

  @override
  String get featureTourMapTitle => 'Musikmu sebagai kota kecil';

  @override
  String get featureTourMapText =>
      'Tiap kawasan adalah salah satu gayamu. Kunjungi satu kawasan, atau gambar rute jalan-jalan dan Suzu memutar lagu di sepanjang jalan.';

  @override
  String get featureTourMapCaption => 'Lagu diputar sesuai urutan jalan-jalanmu';

  @override
  String get featureTourSmartTitle => 'Playlist yang memperbarui dirinya sendiri';

  @override
  String get featureTourSmartText =>
      'Atur syarat sekali, misalnya suasana dan tempo. Lagu baru yang cocok masuk sendiri.';

  @override
  String get featureTourEffectsTitle => 'Buat lagu berbunyi sesukamu';

  @override
  String get featureTourEffectsText =>
      'EQ & FX punya sebelas efek dan suara siap pakai. Simpan suaramu sendiri, atau simpan lagunya sebagai file baru.';

  @override
  String get featureTourChordsTitle => 'Main bareng dengan chord-nya';

  @override
  String get featureTourChordsText =>
      'Lihat chord seiring lagu diputar, untuk gitar, piano, bass, atau ukulele. Suzu menyebut nama progresi yang berulang, dan satu ketukan membawamu ke sana.';

  @override
  String get featureTourSimilarTitle => 'Yang mirip dengan ini';

  @override
  String get featureTourSimilarText =>
      'Putar lagu yang bunyinya mirip dengan favoritmu, atau acak agar tiap lagu mengalir ke lagu berikutnya.';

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
  String get featureTourSampleSound => 'Nyetir malam';

  @override
  String featureTourRuleMood(String mood) {
    return 'Suasana $mood';
  }

  @override
  String featureTourRuleTempo(String tempo) {
    return 'Tempo di bawah $tempo';
  }

  @override
  String get featureTourJoinCaption => 'Lagu baru yang cocok masuk sendiri';

  @override
  String featureTourInstruments(String guitar, String piano, String bass, String ukulele) {
    return '$guitar · $piano · $bass · $ukulele';
  }

  @override
  String featureTourMoreLike(String title) {
    return 'Mirip dengan $title';
  }

  @override
  String get featureTourShuffleCaption =>
      'Acak berdasarkan kemiripan: tiap lagu berikutnya bunyinya mirip dengan lagu sebelumnya';

  @override
  String get settingsGroupAbout => 'Tentang';

  @override
  String get settingsAbout => 'Tentang dan kredit';

  @override
  String get settingsAboutSubtitle => 'Yang baru, lisensi';

  @override
  String get settingsEssentiaCredit =>
      'Analisis musik oleh Essentia (MTG, Universitat Pompeu Fabra), CC BY-NC-SA 4.0';

  @override
  String settingsVersion(String version) {
    return 'Versi $version';
  }

  @override
  String get settingsOpenSourceTitle => 'Sumber terbuka (GPL-3.0)';

  @override
  String get settingsCreditsHeader => 'Kredit';

  @override
  String get settingsCreditEssentiaModels => 'Model Essentia';

  @override
  String get settingsCreditEssentiaModelsText =>
      'Gaya, vokal, suasana, kemudahan untuk menari, pesta, akustik, elektronik, dan instrumen. CC BY-NC-SA 4.0';

  @override
  String get settingsCreditEssentiaLibrary => 'Pustaka Essentia';

  @override
  String get settingsCreditEssentiaLibraryText => 'Tempo dan nada dasar. AGPL-3.0';

  @override
  String get settingsCreditWhisper => 'Whisper';

  @override
  String get settingsCreditWhisperText =>
      'Bahasa nyanyian, dengan model “base” OpenAI yang dijalankan whisper.cpp. MIT';

  @override
  String get settingsCreditChordMini => 'ChordMini';

  @override
  String get settingsCreditChordMiniText =>
      'Chord, dengan model BTC dari Jonggwon Park dan lainnya. MIT';

  @override
  String get settingsCreditTsumugi => 'Tsumugi Chords';

  @override
  String get settingsCreditTsumugiText => 'Chord terperinci. CC BY-NC 4.0';

  @override
  String get settingsFontsHeader => 'Font dan ikon';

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
  String get settingsAllLicences => 'Semua lisensi sumber terbuka';

  @override
  String get settingsOpenSourceRowSubtitle => 'Lihat kodenya';

  @override
  String get aboutSourceSheetTitle => 'Gratis dan sumber terbuka';

  @override
  String get aboutSourceSheetSubtitle => 'GNU General Public License 3.0 (GPL-3.0)';

  @override
  String get aboutSourceFactRead => 'Siapa pun bisa membaca kodenya';

  @override
  String get aboutSourceFactReadText =>
      'Jadi siapa pun bisa memeriksa apa yang dilakukan aplikasi dengan musik dan datamu.';

  @override
  String get aboutSourceFactShare => 'Siapa pun bisa mengubah dan membagikannya';

  @override
  String get aboutSourceFactShareText =>
      'Versi yang diubah harus tetap terbuka dengan lisensi yang sama.';

  @override
  String get aboutSourceClose => 'Tutup';

  @override
  String get aboutSourceOpenCode => 'Buka kode';

  @override
  String get aboutPrivacyPolicy => 'Kebijakan privasi';

  @override
  String get aboutPrivacyPolicySubtitle => 'Apa yang dibaca, disimpan, dan dikirim Suzu';

  @override
  String aboutSourceNotOpened(String address) {
    return 'Tidak ada aplikasi yang bisa membuka $address';
  }

  @override
  String aboutWhatsNewHeader(String version) {
    return 'Yang baru di $version';
  }

  @override
  String get aboutWhatsNewSeeAll => 'Lihat semua yang baru';

  @override
  String get aboutCreditAutoEq => 'AutoEq';

  @override
  String get aboutCreditAutoEqText =>
      'Koreksi headphone oleh Jaakko Pasanen, dengan pengukuran headphone oleh oratory1990 dan crinacle. MIT';

  @override
  String get settingsReanalyse => 'Analisis ulang koleksi';

  @override
  String get settingsReanalyseSubtitle => 'Aplikasi mendengarkan semua lagu lagi';

  @override
  String get settingsReanalyseTitle => 'Analisis ulang koleksimu?';

  @override
  String settingsReanalyseBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Aplikasi mendengarkan semua $count lagu lagi dan membuat tebakan baru untuk gaya, bahasa, suasana, instrumen, tempo, dan nada dasar.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseFactTime => 'Ini butuh waktu';

  @override
  String get settingsReanalyseFactTimeText =>
      'Tiap lagu didengarkan, jadi koleksi besar butuh waktu lebih lama';

  @override
  String get settingsReanalyseFactBackground => 'Berjalan di latar belakang';

  @override
  String get settingsReanalyseFactBackgroundText => 'Kamu bisa terus mendengarkan.';

  @override
  String get settingsReanalyseFactBackgroundCharging =>
      'Hanya saat ponsel mengisi daya, sesuai pilihanmu. Kamu bisa terus mendengarkan.';

  @override
  String get settingsReanalyseFactFixes => 'Perbaikanmu tetap disimpan';

  @override
  String settingsReanalyseFactFixesText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lagu dengan tag yang kamu ubah tetap memakai jawabanmu. Analisis baru tidak pernah menimpa perbaikan.',
      zero: 'Tag yang kamu ubah tidak pernah ditimpa.',
    );
    return '$_temp0';
  }

  @override
  String get settingsReanalyseCancel => 'Batal';

  @override
  String get settingsReanalyseConfirm => 'Analisis ulang';

  @override
  String get settingsReanalyseStarted => 'Analisis ulang dimulai. Berjalan di latar belakang.';

  @override
  String get settingsReanalyseStop => 'Batal';

  @override
  String get settingsReanalyseStopped =>
      'Analisis ulang dihentikan. Lagu yang belum sempat diproses tetap memakai tagnya.';

  @override
  String get settingsThemeAmoled => 'Hitam AMOLED';

  @override
  String get settingsThemeSheetSubtitle => 'Mengubah warna seluruh aplikasi.';

  @override
  String get settingsThemeDone => 'Selesai';

  @override
  String get settingsThemeSystemNoteNowDark =>
      'Terang atau gelap, sama seperti ponselmu. Sekarang: gelap.';

  @override
  String get settingsThemeSystemNoteNowLight =>
      'Terang atau gelap, sama seperti ponselmu. Sekarang: terang.';

  @override
  String get settingsThemeSystemNowDark => 'Ikuti sistem · sekarang gelap';

  @override
  String get settingsThemeSystemNowLight => 'Ikuti sistem · sekarang terang';

  @override
  String get settingsAppLanguage => 'Bahasa aplikasi';

  @override
  String settingsAppLanguagePhone(String language) {
    return 'Bahasa ponsel ($language)';
  }

  @override
  String get appLanguageOwnName => 'Bahasa Indonesia';

  @override
  String get appLanguagePhoneTitle => 'Bahasa ponsel';

  @override
  String appLanguagePhoneNote(String language) {
    return '$language, dari setelan ponselmu';
  }

  @override
  String get appLanguageSearchHint => 'Cari bahasa';

  @override
  String appLanguageNoMatch(String query) {
    return 'Tidak ada bahasa yang cocok dengan “$query”';
  }

  @override
  String get appLanguageNoMatchHint => 'Coba namanya dalam bahasa Inggris, seperti German.';

  @override
  String get settingsCreditInstruments => 'Model instrumen';

  @override
  String get settingsCreditInstrumentsText =>
      'Dilatih pada dataset MTG-Jamendo oleh Pablo Alonso (MTG). CC BY-NC-SA 4.0';

  @override
  String get settingsLibrariesHeader => 'Pustaka';

  @override
  String get settingsLicenceMit => 'MIT License';

  @override
  String get settingsLicenceBsd3 => 'BSD 3-Clause License';

  @override
  String get settingsLicencePublicDomain => 'Domain publik';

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
    return 'Playlist baru $number';
  }

  @override
  String get homeRecentlyPlayed => 'Baru diputar';

  @override
  String get homeRecentEmpty => 'Lagu yang kamu putar muncul di sini.';

  @override
  String get homeFavourites => 'Favorit';

  @override
  String get homeFavouritesEmpty => 'Ketuk hati pada lagu untuk menyimpannya di sini.';

  @override
  String get homeMostPlayed => 'Paling sering diputar bulan ini';

  @override
  String get homeMostPlayedEmpty =>
      'Lagu yang paling sering kamu putar muncul di sini setelah beberapa hari mendengarkan.';

  @override
  String get homeMostPlayedNoHistory =>
      'Lagu yang paling sering kamu putar muncul di sini setelah kamu mulai mendengarkan.';

  @override
  String homePlayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count kali diputar');
    return '$_temp0';
  }

  @override
  String homePlaySong(String title) {
    return 'Putar $title';
  }

  @override
  String get homeMoreLikeTitle => 'Mirip yang kamu putar';

  @override
  String homeMoreLikeSubtitle(String title) {
    return 'Bunyinya mirip $title';
  }

  @override
  String homeMixTitle(String mood, String names) {
    return '$mood · $names & lainnya';
  }

  @override
  String homeMixTitleAllNamed(String mood, String names) {
    return '$mood · $names';
  }

  @override
  String homeMixSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 · dipilih dari bunyinya';
  }

  @override
  String get homeMixWhyLibrary => 'Dipilih dari bunyinya di koleksimu.';

  @override
  String homeMixWhyRecent(String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'pagi ini',
      'afternoon': 'siang ini',
      'other': 'malam ini',
    });
    return 'Bunyinya mirip lagu terakhirmu, untuk $_temp0.';
  }

  @override
  String get homeMixWhyLateNight =>
      'Mix yang lebih kalem untuk larut malam, sesuai lagu terakhirmu.';

  @override
  String homeSeeAllMixes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lihat semua $count mix',
    );
    return '$_temp0';
  }

  @override
  String get homeHideRow => 'Sembunyikan baris ini';

  @override
  String homeMixHidden(String title) {
    return '“$title” disembunyikan. Tidak akan muncul lagi di Beranda.';
  }

  @override
  String homeRowHidden(String title) {
    return '“$title” disembunyikan';
  }

  @override
  String homeCollapseRow(String title) {
    return 'Ciutkan $title';
  }

  @override
  String homeExpandRow(String title) {
    return 'Bentangkan $title';
  }

  @override
  String homeRowMoreFor(String title) {
    return 'Lainnya untuk $title';
  }

  @override
  String get homeAccessLostTitle => 'Akses musik dimatikan';

  @override
  String get homeAccessLostMessage =>
      'Android mematikannya, biasanya setelah pembaruan sistem. Sebelum dinyalakan lagi, aplikasi tidak bisa memutar atau menemukan lagu.';

  @override
  String get homeAccessTurnOn => 'Nyalakan lagi';

  @override
  String get homeNoMusicTitle => 'Tidak ada musik di ponsel ini';

  @override
  String get homeNoMusicMessage =>
      'Aplikasi mencari di Music dan Download. Taruh lagu di sana, atau pilih folder tempat musikmu berada.';

  @override
  String get homeChooseFolder => 'Pilih folder musik';

  @override
  String get homeScanAgain => 'Pindai lagi';

  @override
  String get homeLoadError => 'Tidak bisa memuat Beranda';

  @override
  String get homeTryAgain => 'Coba lagi';

  @override
  String homeMixWhyRecentStyle(String style, String partOfDay) {
    String _temp0 = intl.Intl.selectLogic(partOfDay, {
      'morning': 'pagi ini',
      'afternoon': 'siang ini',
      'other': 'malam ini',
    });
    return 'Bunyinya mirip lagu $style terakhirmu, untuk $_temp0.';
  }

  @override
  String homeMixWhyLateNightStyle(String style) {
    return 'Mix yang lebih kalem untuk larut malam, sesuai lagu $style-mu.';
  }

  @override
  String get homeYourLibrary => 'Koleksimu';

  @override
  String get homeTileShuffleAll => 'Acak semua';

  @override
  String get homeTileFavouritesHint => 'Yang kamu suka';

  @override
  String get homeTileFolders => 'Folder';

  @override
  String homeTileFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count folder');
    return '$_temp0';
  }

  @override
  String homeTileProgressionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count di lagumu',
      zero: 'Belum ada',
    );
    return '$_temp0';
  }

  @override
  String get playlistsExportAll => 'Ekspor semua playlist';

  @override
  String get playlistsNew => 'Playlist baru';

  @override
  String get playlistsFavourites => 'Favorit';

  @override
  String get playlistsFavouritesHint => 'Lagu disukai · ketuk hati pada lagu';

  @override
  String get playlistsNone => 'Belum ada playlist. Ketuk Playlist baru untuk membuatnya.';

  @override
  String playlistsRowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu',
      zero: 'Belum ada lagu',
    );
    return '$_temp0';
  }

  @override
  String playlistsSongsAndLength(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 · $length';
  }

  @override
  String playlistsMinutes(int minutes) {
    return '$minutes mnt';
  }

  @override
  String playlistsHoursMinutes(int hours, int minutes) {
    return '$hours j $minutes mnt';
  }

  @override
  String playlistsPlay(String name) {
    return 'Putar $name';
  }

  @override
  String playlistsPlaying(String name) {
    return 'Memutar “$name”';
  }

  @override
  String playlistsNoSongsIn(String name) {
    return 'Belum ada lagu di “$name”';
  }

  @override
  String get playlistsOpenMenu => 'Buka menu';

  @override
  String get playlistsAddSongs => 'Tambah lagu';

  @override
  String addSongsTitle(String name) {
    return 'Tambah lagu ke “$name”';
  }

  @override
  String addSongsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 di dalamnya sekarang';
  }

  @override
  String get addSongsSearch => 'Cari lagumu';

  @override
  String addSongsAlreadyIn(String artist) {
    return '$artist · Sudah ada';
  }

  @override
  String addSongsNone(String query) {
    return 'Tidak ada lagu yang cocok dengan “$query”.';
  }

  @override
  String addSongsMore(int shown, int count) {
    return 'Menampilkan $shown dari $count lagu. Ketik untuk mencari lagi.';
  }

  @override
  String addSongsDone(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 ditambahkan ke “$name”';
  }

  @override
  String get addSongsPick => 'Pilih lagu untuk ditambahkan';

  @override
  String addSongsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'Tambah $count lagu');
    return '$_temp0';
  }

  @override
  String playlistsSongsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu di sini');
    return '$_temp0';
  }

  @override
  String playlistsCountAlreadyIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 · Sudah ada';
  }

  @override
  String get playlistsRename => 'Ganti nama';

  @override
  String get playlistsReorder => 'Atur urutan';

  @override
  String get playlistsSelectSongs => 'Pilih lagu';

  @override
  String get playlistsShuffleOptions => 'Opsi acak';

  @override
  String get playlistsSortMyOrder => 'Urutanku';

  @override
  String get playlistsSortMyOrderHint => 'Tahan lagu dan seret untuk mengubah urutan ini';

  @override
  String playlistsShownOf(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total lagu');
    return '$shown dari $_temp0';
  }

  @override
  String smartShownOfSoFar(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total lagu');
    return '$shown dari $_temp0 sejauh ini';
  }

  @override
  String playlistsCountAndLength(String count, String length) {
    return '$count · $length';
  }

  @override
  String get smartNote => 'Dibuat dari syarat yang kamu atur. Memperbarui sendiri.';

  @override
  String get smartNoteAiTags =>
      'Dibuat dari syarat yang kamu atur. Memakai tag AI, dengan perbaikanmu, dan memperbarui sendiri saat tag berubah.';

  @override
  String get playlistsExport => 'Ekspor';

  @override
  String get playlistsDelete => 'Hapus';

  @override
  String playlistsCreated(String name) {
    return '“$name” dibuat';
  }

  @override
  String get playlistsOpen => 'Buka';

  @override
  String playlistsDeleted(String name) {
    return 'Playlist “$name” dihapus';
  }

  @override
  String playlistsRenamed(String name) {
    return 'Nama diubah menjadi “$name”';
  }

  @override
  String playlistsUndoNameTaken(String name) {
    return 'Tidak bisa diurungkan. Ada playlist lain bernama “$name” sekarang.';
  }

  @override
  String playlistsRemoved(String title) {
    return '“$title” dikeluarkan';
  }

  @override
  String get playlistsDone => 'Selesai';

  @override
  String get playlistsOrderSaved => 'Urutan baru disimpan';

  @override
  String playlistsSortedBy(String sort) {
    return 'Lagu diurutkan menurut $sort';
  }

  @override
  String get playlistsFilterIsOn => 'Filter sedang aktif';

  @override
  String get playlistsUseMyOrder => 'Pakai urutanku';

  @override
  String playlistsDragMode(String songs, String name) {
    return 'Mode seret. $songs di $name. Selesai ada di kanan atas.';
  }

  @override
  String playlistsSongAt(String title, int place, int total) {
    return '$title, posisi $place dari $total';
  }

  @override
  String playlistsSongPlace(int place, int total) {
    return 'Posisi $place dari $total';
  }

  @override
  String get playlistsMoveSongs => 'Pindahkan lagu';

  @override
  String get playlistsOrderUp => 'Naikkan';

  @override
  String get playlistsOrderDown => 'Turunkan';

  @override
  String get playlistsRemoveFromPlaylist => 'Keluarkan dari playlist';

  @override
  String get playlistsEmptyTitle => 'Belum ada lagu';

  @override
  String get playlistsEmptyText => 'Pakai ⋮ › Tambahkan ke playlist pada lagu.';

  @override
  String get playlistsGoToSongs => 'Buka lagumu';

  @override
  String get playlistsFavouritesEmptyTitle => 'Belum ada favorit';

  @override
  String get playlistsFavouritesEmptyText => 'Ketuk hati pada lagu untuk menyimpannya di sini.';

  @override
  String get playlistsLoadFailed => 'Tidak bisa memuat playlist-mu';

  @override
  String get playlistsTryAgain => 'Coba lagi';

  @override
  String get playlistsNameNewTitle => 'Playlist baru';

  @override
  String get playlistsNameRenameTitle => 'Ganti nama playlist';

  @override
  String get playlistsNameNewSubtitle =>
      'Mulai dari kosong. Tambah lagu dengan ⋮ › Tambahkan ke playlist pada lagu.';

  @override
  String playlistsNameWithSongSubtitle(String title) {
    return '“$title” masuk pertama.';
  }

  @override
  String get playlistsNameField => 'Nama';

  @override
  String get playlistsNameEmpty => 'Ketik nama dulu.';

  @override
  String playlistsNameTaken(String name) {
    return 'Kamu sudah punya playlist bernama “$name”.';
  }

  @override
  String get playlistsCancel => 'Batal';

  @override
  String get playlistsCreate => 'Buat';

  @override
  String get playlistsAddTitle => 'Tambahkan ke playlist';

  @override
  String get playlistsAddNewHint => 'Beri nama, lalu lagu ini masuk pertama';

  @override
  String playlistsRemovedSongsFrom(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dikeluarkan dari “$name”';
  }

  @override
  String get smartSectionTitle => 'Playlist pintar';

  @override
  String get smartSectionSubtitle => 'Dibuat dari syarat yang kamu atur.';

  @override
  String get smartNew => 'Playlist pintar baru';

  @override
  String get smartNewHint => 'Pilih syarat, mis. Bahasa adalah Jepang';

  @override
  String get smartNewHintAiOff => 'Pilih syarat, mis. Rating 4 bintang ke atas';

  @override
  String get smartNeedsAi => 'Butuh fitur AI. Fitur ini mati di Setelan.';

  @override
  String get smartNeedsAiTitle => 'Playlist ini butuh fitur AI';

  @override
  String smartNewNumbered(int number) {
    return 'Playlist pintar baru $number';
  }

  @override
  String smartCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu',
      zero: 'Tidak ada lagu yang cocok',
    );
    return '$_temp0';
  }

  @override
  String smartCardCountSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu sejauh ini',
      zero: 'Belum ada lagu yang cocok',
    );
    return '$_temp0';
  }

  @override
  String get smartRulesJoin => ' · ';

  @override
  String get smartValuesAnd => ' dan ';

  @override
  String get smartValuesOr => ' atau ';

  @override
  String smartFieldName(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Gaya',
      'mood': 'Suasana',
      'energy': 'Energi',
      'instrument': 'Instrumen',
      'bpm': 'Tempo (BPM)',
      'key': 'Nada dasar',
      'vocals': 'Vokal',
      'language': 'Bahasa',
      'artist': 'Artis',
      'album': 'Album',
      'folder': 'Folder',
      'progression': 'Progresi chord',
      'year': 'Tahun rilis',
      'length': 'Durasi',
      'plays': 'Jumlah putar',
      'liked': 'Favorit',
      'other': 'Rating',
    });
    return '$_temp0';
  }

  @override
  String smartFieldWord(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Gaya',
      'mood': 'Suasana',
      'energy': 'Energi',
      'instrument': 'Instrumen',
      'bpm': 'BPM',
      'key': 'Nada dasar',
      'vocals': 'Vokal',
      'language': 'Bahasa',
      'artist': 'Artis',
      'album': 'Album',
      'folder': 'Folder',
      'progression': 'Progresi chord',
      'year': 'Tahun',
      'length': 'Durasi',
      'plays': 'Diputar',
      'liked': 'Favorit',
      'other': 'Rating',
    });
    return '$_temp0';
  }

  @override
  String smartOpWord(String op) {
    String _temp0 = intl.Intl.selectLogic(op, {
      'is': 'adalah',
      'isNot': 'bukan',
      'has': 'memuat',
      'hasNo': 'tanpa',
      'isIn': 'ada di',
      'isNotIn': 'tidak ada di',
      'below': 'di bawah',
      'orMore': 'atau lebih',
      'between': 'antara',
      'before': 'sebelum',
      'from': 'sejak',
      'moreThan': 'lebih dari',
      'longerThan': 'Lebih lama dari',
      'shorterThan': 'Lebih pendek dari',
      'other': 'kurang dari',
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
      'style': 'Mis. K-pop atau Baroque',
      'mood': 'Santai, ceria, sedih, agresif, pesta, akustik',
      'energy': 'Kalem, stabil, atau berenergi',
      'instrument': 'Piano, synth, drum, gitar, biola',
      'bpm': 'Mis. di bawah 100, atau 120 ke atas',
      'key': 'Mis. C mayor',
      'vocals': 'Ada nyanyian, atau instrumental',
      'language': 'Bahasa nyanyian, mis. Jepang',
      'artist': 'Satu artis atau lebih',
      'album': 'Satu album atau lebih',
      'folder': 'Lokasi filenya',
      'progression': 'Mis. 1-5-6-4 · progresi Axis',
      'year': 'Mis. sejak 2015',
      'length': 'Mis. lebih pendek dari 5:00',
      'plays': 'Mis. lebih dari 10 kali',
      'liked': 'Disukai atau tidak',
      'other': 'Mis. 4 bintang ke atas',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValue(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'Kalem',
      'steady': 'Stabil',
      'other': 'Berenergi',
    });
    return '$_temp0';
  }

  @override
  String smartEnergyValueLower(String energy) {
    String _temp0 = intl.Intl.selectLogic(energy, {
      'calm': 'kalem',
      'steady': 'stabil',
      'other': 'berenergi',
    });
    return '$_temp0';
  }

  @override
  String get smartVocalsYes => 'Ya, ada nyanyian';

  @override
  String get smartVocalsNo => 'Tidak, instrumental';

  @override
  String get smartLikedYes => 'Disukai';

  @override
  String get smartLikedNo => 'Tidak disukai';

  @override
  String get smartYes => 'ya';

  @override
  String get smartNo => 'tidak';

  @override
  String smartRatingValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 bintang',
      'fourOrMore': '4 bintang ke atas',
      'threeOrMore': '3 bintang ke atas',
      'twoOrMore': '2 bintang ke atas',
      'rated': 'Sudah diberi rating',
      'other': 'Belum diberi rating',
    });
    return '$_temp0';
  }

  @override
  String smartRatingRuleValue(String rating) {
    String _temp0 = intl.Intl.selectLogic(rating, {
      'fiveStars': '5 bintang',
      'fourOrMore': '4 bintang ke atas',
      'threeOrMore': '3 bintang ke atas',
      'twoOrMore': '2 bintang ke atas',
      'rated': 'ada',
      'other': 'tidak ada',
    });
    return '$_temp0';
  }

  @override
  String get smartTopFolder => 'Music (folder utama)';

  @override
  String smartTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count kali');
    return '$_temp0';
  }

  @override
  String smartBetweenValue(int from, int to) {
    return '$from dan $to';
  }

  @override
  String smartOrMoreValue(int number) {
    return '$number atau lebih';
  }

  @override
  String smartLengthRange(String from, String to) {
    return '$from sampai $to';
  }

  @override
  String get smartLengthAny => 'Durasi apa saja';

  @override
  String smartLengthAndMore(String time) {
    return '$time+';
  }

  @override
  String get smartLengthNoShortest => 'Tanpa batas terpendek';

  @override
  String get smartLengthNoLongest => 'Tanpa batas terpanjang';

  @override
  String smartSpokenHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours jam');
    return '$_temp0';
  }

  @override
  String smartSpokenMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes menit');
    return '$_temp0';
  }

  @override
  String smartSpokenSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(seconds, locale: localeName, other: '$seconds detik');
    return '$_temp0';
  }

  @override
  String get smartEditRules => 'Edit syarat';

  @override
  String get smartRename => 'Ganti nama';

  @override
  String get smartDelete => 'Hapus';

  @override
  String get smartEmptyTitle => 'Tidak ada lagu yang cocok saat ini';

  @override
  String get smartEmptyText => 'Ubah syarat agar lebih banyak lagu masuk.';

  @override
  String get smartAnalysisRunning =>
      'Analisis masih berjalan, jadi nanti bisa lebih banyak lagu yang cocok.';

  @override
  String get smartBuilderEditTitle => 'Edit syarat';

  @override
  String get smartAiOffNote =>
      'Fitur AI mati, jadi syarat gaya, suasana, instrumen, tempo, nada dasar, vokal, dan bahasa tidak bisa ditambah atau diubah.';

  @override
  String get smartRulesHeading => 'Lagu yang cocok dengan semua syarat';

  @override
  String get smartAiTag => 'Tag AI';

  @override
  String get smartRuleOff => 'Tidak bisa diubah saat fitur AI mati';

  @override
  String smartChangeRule(String rule) {
    return 'Ubah syarat: $rule';
  }

  @override
  String smartRemoveRule(String rule) {
    return 'Hapus syarat: $rule';
  }

  @override
  String smartRuleRemoved(String rule) {
    return '“$rule” dihapus';
  }

  @override
  String smartNoRules(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Belum ada syarat, jadi semua $count lagu cocok. Tambah syarat untuk mempersempit.',
      zero: 'Belum ada syarat. Tambah syarat untuk memilih lagu.',
    );
    return '$_temp0';
  }

  @override
  String get smartAddRule => 'Tambah syarat';

  @override
  String get smartNone => 'Tidak ada';

  @override
  String smartPreviewMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'lagu cocok');
    return '$_temp0';
  }

  @override
  String smartPreviewMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'lagu cocok sejauh ini',
    );
    return '$_temp0';
  }

  @override
  String smartPreviewMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '…dan $count lagu lagi',
    );
    return '$_temp0';
  }

  @override
  String get smartNoMatchTitle => 'Tidak ada lagu yang cocok';

  @override
  String get smartNoMatchText =>
      'Hapus satu syarat, atau pilih lebih banyak nilai di salah satunya.';

  @override
  String get smartNoMusicTitle => 'Belum ada musik di koleksimu';

  @override
  String get smartNoMusicText =>
      'Lagu yang cocok dengan syaratmu muncul di sini setelah aplikasi menemukan musik.';

  @override
  String get smartNoMatchTextSoFar =>
      'Analisis masih berjalan, jadi nanti bisa lebih banyak lagu yang cocok. Hapus satu syarat, atau pilih lebih banyak nilai di salah satunya.';

  @override
  String get smartSave => 'Simpan';

  @override
  String get smartSaveChanges => 'Simpan perubahan';

  @override
  String get smartNeedRule => 'Tambah minimal satu syarat dulu';

  @override
  String smartSavedNew(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '“$name” disimpan · $_temp0';
  }

  @override
  String smartSaved(String name) {
    return '“$name” disimpan';
  }

  @override
  String get smartOpen => 'Buka';

  @override
  String get smartAddRuleSubtitle => 'Lagu harus cocok dengan semua syarat.';

  @override
  String get smartGroupAi => 'Tag AI';

  @override
  String get smartGroupChords => 'Dari chord';

  @override
  String get smartGroupFiles => 'File dan kebiasaan dengarmu';

  @override
  String get smartAiOffGroupNote => 'Fitur AI mati. Nyalakan di Setelan untuk memakai syarat ini.';

  @override
  String get smartFieldInUse => 'Dipakai · ketuk untuk mengubah';

  @override
  String get smartFieldOffAi => 'Mati saat fitur AI mati';

  @override
  String get smartFromFiles => 'Dari file musikmu.';

  @override
  String smartHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'mood': 'Satu lagu bisa punya beberapa suasana, mis. ceria dan pesta.',
      'energy': 'Dari kemudahan menari dan suasana, pada skala Kalem sampai Berenergi.',
      'language': 'Bahasa nyanyian. Ditampilkan hanya jika AI yakin.',
      'folder': 'Lagu di subfolder juga dihitung.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String smartHintBpm(int mediumFrom, int fastFrom) {
    return 'Ketukan per menit. Lambat di bawah $mediumFrom, cepat $fastFrom ke atas.';
  }

  @override
  String smartYearHint(int withYear, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu punya tahun di tagnya. Sisanya tidak pernah cocok.',
    );
    return '$withYear dari $_temp0';
  }

  @override
  String get smartNoPlays => 'Belum ada riwayat putar. Dihitung sejak pemutaran pertamamu.';

  @override
  String smartSearchValues(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Cari gaya',
      'key': 'Cari nada dasar',
      'language': 'Cari bahasa',
      'artist': 'Cari artis',
      'album': 'Cari album',
      'other': 'Cari folder',
    });
    return '$_temp0';
  }

  @override
  String smartMoreValues(int count) {
    return '$count lagi. Ketik untuk mencarinya.';
  }

  @override
  String smartNoValues(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'ai': 'Belum ada yang terdeteksi di lagumu.',
      'other': 'Belum ada di lagumu.',
    });
    return '$_temp0';
  }

  @override
  String smartNothingCalled(String query) {
    return 'Tidak ada yang bernama “$query”.';
  }

  @override
  String smartValueSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0';
  }

  @override
  String smartValueGroupSongs(String group, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$group · $_temp0';
  }

  @override
  String smartNumberLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'bpm': 'BPM', 'plays': 'Kali', 'other': 'Tahun'});
    return '$_temp0';
  }

  @override
  String get smartFrom => 'Dari';

  @override
  String get smartTo => 'Sampai';

  @override
  String get smartAnd => 'dan';

  @override
  String smartLiveMatch(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'lagu cocok dengan syarat ini',
    );
    return '$_temp0';
  }

  @override
  String smartLiveMatchSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'lagu cocok dengan syarat ini sejauh ini',
    );
    return '$_temp0';
  }

  @override
  String get smartPickOneToCount => 'Pilih minimal satu untuk melihat jumlah lagu yang cocok';

  @override
  String get smartPickNumberToCount => 'Pilih angka untuk melihat jumlah lagu yang cocok';

  @override
  String get smartPickLengthToCount => 'Geser pegangan untuk melihat jumlah lagu yang cocok';

  @override
  String get smartCancel => 'Batal';

  @override
  String get smartAddRuleButton => 'Tambah syarat';

  @override
  String get smartDone => 'Selesai';

  @override
  String get smartSongsWith => 'Lagu dengan';

  @override
  String get smartAnyOfThese => 'Salah satu dari ini';

  @override
  String get smartAllOfThese => 'Semua ini';

  @override
  String get smartHowItMatches => 'Cara mencocokkan';

  @override
  String get exportPlaylistTitle => 'Ekspor playlist';

  @override
  String get exportAllTitle => 'Ekspor semua playlist';

  @override
  String exportPlaylistSubtitle(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '“$name” · $_temp0';
  }

  @override
  String exportAllSubtitle(int playlistCount, int songCount) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount playlist',
    );
    String _temp1 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount lagu');
    return '$_temp0, $_temp1. Satu file untuk tiap playlist.';
  }

  @override
  String get exportWhoOpens => 'Siapa yang akan membuka filenya?';

  @override
  String get exportForPhone => 'Untuk aplikasi lain di ponsel ini';

  @override
  String get exportForPhoneHint => 'Mencantumkan lokasi lengkap tiap lagu di ponsel';

  @override
  String get exportForComputer => 'Untuk komputer';

  @override
  String get exportForComputerHint => 'Berfungsi jika kamu menyalin seluruh folder Music';

  @override
  String get exportFileLooks => 'Tampilan filenya';

  @override
  String get exportFirstFile => 'File pertama';

  @override
  String exportMoreSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu lagi');
    return '…dan $_temp0';
  }

  @override
  String get exportFileNameSeparator => ' · ';

  @override
  String get exportSaveTo => 'Simpan ke';

  @override
  String get exportChange => 'Ubah';

  @override
  String exportChangeFolder(String folder) {
    return 'Ubah folder, sekarang $folder';
  }

  @override
  String get exportUtf8Note =>
      'Disimpan sebagai teks M3U8, jadi judul lagu Jepang dan Korea tetap benar.';

  @override
  String get exportShare => 'Bagikan';

  @override
  String get exportSave => 'Simpan';

  @override
  String exportSaved(String name, int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '“$name” diekspor ($_temp0) ke “$folder”';
  }

  @override
  String exportSavedAll(int playlistCount, int songCount, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      playlistCount,
      locale: localeName,
      other: '$playlistCount playlist',
    );
    String _temp1 = intl.Intl.pluralLogic(songCount, locale: localeName, other: '$songCount lagu');
    return '$_temp0 diekspor ($_temp1) ke “$folder”';
  }

  @override
  String get exportFailed => 'Tidak bisa menyimpan file. Coba lagi.';

  @override
  String get exportLoadFailed => 'Tidak bisa memuat lagu untuk diekspor.';

  @override
  String get exportNothing => 'Tidak ada lagu untuk diekspor.';

  @override
  String get exportFallbackFileName => 'Playlist';

  @override
  String exportSnapshotNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Menyimpan $_temp0 yang ada di dalamnya sekarang. File tidak akan berubah nanti.';
  }

  @override
  String get exportSnapshotNoteAll =>
      'Playlist pintar menyimpan lagu yang ada di dalamnya sekarang. File tidak akan berubah nanti.';

  @override
  String exportChoiceTitle(String name) {
    return 'Ekspor “$name”';
  }

  @override
  String exportChoiceSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0. Apa yang ingin kamu simpan?';
  }

  @override
  String get exportChoiceFile => 'Hanya file playlist';

  @override
  String get exportChoiceFileHint => 'File .m3u8 kecil. Lagunya tetap di tempatnya.';

  @override
  String get exportChoiceZip => 'Playlist beserta lagunya';

  @override
  String exportChoiceZipHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count file lagu');
    return 'Satu .zip berisi file playlist dan $_temp0';
  }

  @override
  String exportChoiceZipHintSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count file lagu');
    return 'Satu .zip berisi file playlist dan $_temp0 · $size';
  }

  @override
  String exportChoiceSnapshot(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Menyimpan $_temp0 yang ada di dalamnya sekarang.';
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
    return 'Simpan “$file”';
  }

  @override
  String exportZipSubtitle(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count file');
    return '$_temp0 · $size';
  }

  @override
  String get exportZipInside => 'Di dalam .zip';

  @override
  String exportZipMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file lagu lagi',
    );
    return '…dan $_temp0';
  }

  @override
  String get exportZipNote =>
      'File playlist menunjuk ke lagu di sebelahnya, jadi berfungsi di mana pun .zip dibuka.';

  @override
  String get exportZipDownload => 'Download';

  @override
  String get exportCancel => 'Batal';

  @override
  String exportZipSaving(String done, String total) {
    return 'Menyimpan… $done dari $total';
  }

  @override
  String exportZipSaved(String file, String folder) {
    return '“$file” disimpan ke “$folder”';
  }

  @override
  String get exportZipStopped => 'Ekspor dihentikan. Tidak ada yang disimpan.';

  @override
  String exportZipLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file lagu tidak bisa dibaca, jadi dilewati.',
    );
    return '$_temp0';
  }

  @override
  String exportZipNoSpace(String size) {
    return 'Ruang tidak cukup untuk $size. Tidak ada yang disimpan.';
  }

  @override
  String exportZipTooLarge(String size) {
    return 'Penyimpanan ini tidak bisa menampung file sebesar $size. Tidak ada yang disimpan.';
  }

  @override
  String exportZipSongUnreadable(String file) {
    return 'Tidak bisa membaca “$file”. Tidak ada yang disimpan.';
  }

  @override
  String get exportZipFolderGone => 'Tidak bisa menyimpan di folder ini. Tidak ada yang disimpan.';

  @override
  String get exportZipFailed => 'Tidak bisa menyimpan .zip. Tidak ada yang disimpan.';

  @override
  String exportZipInterrupted(String file) {
    return 'Aplikasi tertutup sebelum “$file” tersimpan. Ekspor lagi.';
  }

  @override
  String get searchFieldLabel => 'Cari lagu, artis, album, playlist, dan lirik';

  @override
  String get searchFieldHint => 'Lagu, artis, album, lirik';

  @override
  String get searchClearField => 'Hapus pencarian';

  @override
  String get searchRecent => 'Pencarian terbaru';

  @override
  String get searchClear => 'Hapus';

  @override
  String get searchRecentEmpty => 'Pencarianmu muncul di sini. Tetap tersimpan di ponsel ini.';

  @override
  String searchRemoveRecent(String query) {
    return 'Hapus $query dari pencarian terbaru';
  }

  @override
  String get searchRecentCleared => 'Pencarian terbaru dihapus';

  @override
  String get searchBrowseBy => 'Jelajahi menurut';

  @override
  String get searchBrowseStyles => 'Gaya';

  @override
  String get searchBrowseLanguages => 'Bahasa nyanyian';

  @override
  String searchChipLabel(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$label, $_temp0';
  }

  @override
  String get searchGroupSongs => 'Lagu';

  @override
  String get searchGroupArtists => 'Artis';

  @override
  String get searchGroupAlbums => 'Album';

  @override
  String get searchGroupPlaylists => 'Playlist';

  @override
  String get searchSeeAll => 'Lihat semua';

  @override
  String get searchShowLess => 'Lebih sedikit';

  @override
  String searchArtistAndAlbum(String artist, String album) {
    return '$artist · $album';
  }

  @override
  String searchNoResults(String query) {
    return 'Tidak ada hasil untuk “$query”';
  }

  @override
  String get searchNoResultsHint =>
      'Periksa ejaan, atau coba lebih sedikit kata, nama artis, atau satu baris lirik.';

  @override
  String get searchClearSearch => 'Hapus pencarian';

  @override
  String get searchLoadFailed => 'Tidak bisa memuat koleksimu untuk pencarian';

  @override
  String searchArtistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Artis · $_temp0';
  }

  @override
  String searchAlbumRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Album · $_temp0';
  }

  @override
  String searchFavouritesRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu',
      zero: 'Lagu yang kamu beri hati',
    );
    return 'Playlist · $_temp0';
  }

  @override
  String searchPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu',
      zero: 'Belum ada lagu',
    );
    return 'Playlist · $_temp0';
  }

  @override
  String searchSmartPlaylistRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Playlist pintar · $_temp0';
  }

  @override
  String searchSoundMixRow(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Mix bunyi · $_temp0';
  }

  @override
  String get searchBrowseNoteAnalysing => 'Angka hanya menghitung lagu yang sudah dianalisis.';

  @override
  String get searchBrowseHoldHint => 'Tahan sebuah bahasa untuk menyembunyikannya.';

  @override
  String searchHidLanguage(String label, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagunya tetap ada',
    );
    return '“$label” disembunyikan. $_temp0.';
  }

  @override
  String get searchVocals => 'Vokal';

  @override
  String get searchInstrumental => 'Instrumental';

  @override
  String get searchClearBlocks => 'Hapus semua';

  @override
  String searchJoin(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {'and': 'dan', 'other': 'atau'});
    return '$_temp0';
  }

  @override
  String searchJoinLabel(String join) {
    String _temp0 = intl.Intl.selectLogic(join, {
      'and': 'Digabung dengan dan. Ubah ke atau',
      'other': 'Digabung dengan atau. Ubah ke dan',
    });
    return '$_temp0';
  }

  @override
  String searchBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'gaya',
      'language': 'bahasa',
      'voice': 'suara',
      'mood': 'suasana',
      'other': 'instrumen',
    });
    return '$_temp0';
  }

  @override
  String searchRemoveBlock(String label, String kind) {
    return 'Hapus $label ($kind) dari pencarian';
  }

  @override
  String searchPhraseLanguage(String language) {
    return 'dinyanyikan dalam bahasa $language';
  }

  @override
  String get searchPhraseVocals => 'dengan vokal';

  @override
  String get searchPhraseInstrumental => 'instrumental';

  @override
  String searchPhraseMood(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'santai',
      'happy': 'ceria',
      'sad': 'sedih',
      'aggressive': 'agresif',
      'party': 'cocok untuk pesta',
      'other': 'akustik',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseMoodFeel(String mood) {
    String _temp0 = intl.Intl.selectLogic(mood, {
      'relaxed': 'nuansa santai',
      'happy': 'nuansa ceria',
      'sad': 'nuansa sedih',
      'aggressive': 'nuansa agresif',
      'party': 'nuansa pesta',
      'other': 'nuansa akustik',
    });
    return '$_temp0';
  }

  @override
  String searchPhraseWithFeel(String feel) {
    return 'dengan $feel';
  }

  @override
  String searchPhraseInstrument(String instrument) {
    return 'dengan $instrument';
  }

  @override
  String searchWordsOr(String left, String right) {
    return '$left atau $right';
  }

  @override
  String searchWordsAnd(String left, String right) {
    return '$left dan $right';
  }

  @override
  String searchWordsGroup(String words) {
    return '($words)';
  }

  @override
  String searchWordsEitherThenAll(String either, String rest) {
    return '$either, dan $rest';
  }

  @override
  String searchSentenceThatAre(String words) {
    return 'Lagu yang $words';
  }

  @override
  String searchSentence(String words) {
    return 'Lagu $words';
  }

  @override
  String searchSentenceWithText(String sentence, String text) {
    return '$sentence, dan cocok dengan “$text”';
  }

  @override
  String searchSentenceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '· $_temp0';
  }

  @override
  String searchPlayingFromText(String text) {
    return 'Pencarian “$text”';
  }

  @override
  String searchPlayingFromBlocks(String blocks) {
    return 'Pencarian: $blocks';
  }

  @override
  String searchPlayingFromTextAndBlocks(String text, String blocks) {
    return 'Pencarian “$text” · $blocks';
  }

  @override
  String searchOpenLabelPage(String label) {
    return 'Buka halaman $label';
  }

  @override
  String get searchAddToSearch => 'Tambah ke pencarian:';

  @override
  String searchSuggestionMeta(String kind, int count) {
    return '· $kind · $count';
  }

  @override
  String searchSuggestionLabel(String label, String kind, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Tambahkan $label, $kind, $_temp0, ke pencarian';
  }

  @override
  String searchBlocksNoMatch(String blocks) {
    return 'Tidak ada lagu yang cocok dengan $blocks';
  }

  @override
  String searchBlocksNoMatchWithText(String blocks, String text) {
    return 'Tidak ada lagu yang cocok dengan $blocks dan “$text”';
  }

  @override
  String get searchBlocksNoMatchHintMany =>
      'Hapus satu blok di atas, atau gabungkan dengan “atau”.';

  @override
  String get searchBlocksNoMatchHintOne => 'Coba kata lain, atau hapus blok di atas.';

  @override
  String get searchSwitchToOr => 'Ubah ke atau';

  @override
  String searchFilterName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'voice': 'Suara',
      'style': 'Gaya',
      'language': 'Bahasa',
      'mood': 'Suasana',
      'other': 'Instrumen',
    });
    return '$_temp0';
  }

  @override
  String searchFilterPicked(String name, int count) {
    return '$name, $count dipilih';
  }

  @override
  String get searchPickerFindStyle => 'Cari gaya';

  @override
  String get searchPickerFindInstrument => 'Cari instrumen';

  @override
  String get searchPickerHint =>
      'Ketuk untuk menambah. Ketuk yang sudah dipilih untuk membatalkannya.';

  @override
  String get searchPickerFieldLabel => 'Cari label untuk ditambahkan';

  @override
  String searchPickerStylesCapped(int shown, int total) {
    return 'Menampilkan $shown gaya terbesar dari $total. Ketik untuk mencari lainnya.';
  }

  @override
  String get searchPickerKeepTyping => 'Terus ketik untuk melihat lainnya.';

  @override
  String searchPickerNone(String query) {
    return 'Tidak ada label yang diawali “$query”';
  }

  @override
  String get searchPickerNoneHint => 'Hanya label yang ada di lagumu yang tercantum.';

  @override
  String get searchPickerNotAnalysed => 'Label muncul di sini setelah lagumu dianalisis.';

  @override
  String searchPickerShowSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tampilkan $count lagu',
    );
    return '$_temp0';
  }

  @override
  String get searchPickerDone => 'Selesai';

  @override
  String get nowPlayingPlayingFrom => 'Diputar dari';

  @override
  String get nowPlayingClose => 'Tutup Sedang diputar';

  @override
  String get nowPlayingNothing => 'Tidak ada yang diputar';

  @override
  String get nowPlayingAddFavourite => 'Tambahkan ke Favorit';

  @override
  String get nowPlayingRemoveFavourite => 'Hapus dari Favorit';

  @override
  String get nowPlayingAddedToFavourites => 'Ditambahkan ke Favorit';

  @override
  String get nowPlayingRemovedFromFavourites => 'Dihapus dari Favorit';

  @override
  String get nowPlayingRepeatOff => 'Ulangi mati';

  @override
  String get nowPlayingRepeatAll => 'Ulangi semua';

  @override
  String get nowPlayingRepeatOne => 'Ulangi lagu ini';

  @override
  String get aiTagOpenHint => 'buka Info lagu';

  @override
  String get nowPlayingSeek => 'Posisi dalam lagu';

  @override
  String nowPlayingSeekValue(String position, String duration) {
    return '$position dari $duration';
  }

  @override
  String get nowPlayingMoreLikeThis => 'Yang mirip dengan ini';

  @override
  String get nowPlayingSongInfo => 'Info lagu';

  @override
  String get nowPlayingQueue => 'Antrean';

  @override
  String nowPlayingMoreLikeSubtitle(String title) {
    return 'Lagu di koleksimu yang bunyinya mirip $title.';
  }

  @override
  String get nowPlayingVeryClose => 'Sangat mirip';

  @override
  String get nowPlayingCloseMatch => 'Mirip';

  @override
  String get nowPlayingLooselySimilar => 'Agak mirip';

  @override
  String get nowPlayingMoreLikeNone =>
      'Belum ada lagu lain di koleksimu yang bunyinya mirip dengan ini.';

  @override
  String get nowPlayingMoreLikeError => 'Tidak bisa menemukan lagu seperti ini. Coba lagi nanti.';

  @override
  String get nowPlayingPlayTheseNext => 'Putar ini berikutnya';

  @override
  String nowPlayingUpNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Berikutnya: $_temp0 yang bunyinya seperti ini';
  }

  @override
  String nowPlayingPlaySong(String title) {
    return 'Putar $title';
  }

  @override
  String nowPlayingSongInfoSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get nowPlayingRatingLabel => 'Ratingmu · opsional';

  @override
  String nowPlayingRateStars(int stars) {
    String _temp0 = intl.Intl.pluralLogic(stars, locale: localeName, other: '$stars bintang');
    return '$_temp0';
  }

  @override
  String get nowPlayingRatingNote => 'Rating bisa dipakai sebagai filter di playlist.';

  @override
  String get nowPlayingRatingNoteRated =>
      'Ketuk bintang yang sama lagi untuk menghapus. Rating bisa dipakai sebagai filter di playlist.';

  @override
  String get nowPlayingTagsLabel => 'Tag';

  @override
  String get nowPlayingNotAnalysed => 'Belum dianalisis';

  @override
  String get nowPlayingCantAnalyse => 'Tidak bisa dianalisis';

  @override
  String get nowPlayingStyleLabel => 'Gaya';

  @override
  String get nowPlayingVoiceLabel => 'Suara';

  @override
  String get nowPlayingLanguageLabel => 'Bahasa';

  @override
  String get nowPlayingTempoLabel => 'Tempo';

  @override
  String get nowPlayingKeyLabel => 'Nada dasar';

  @override
  String get nowPlayingMoodLabel => 'Suasana';

  @override
  String get nowPlayingEnergyLabel => 'Energi';

  @override
  String get nowPlayingHintSure => 'Cukup yakin';

  @override
  String get nowPlayingHintMaybe => 'Belum yakin, hanya perkiraan';

  @override
  String get nowPlayingHintUnsure => 'Terlalu ragu untuk disebut';

  @override
  String get nowPlayingFixedByYou => 'Diperbaiki olehmu';

  @override
  String get nowPlayingVocals => 'Vokal';

  @override
  String get nowPlayingInstrumental => 'Instrumental';

  @override
  String get nowPlayingLanguageUnsure => 'Belum pasti';

  @override
  String nowPlayingLanguageMaybe(String language) {
    return 'Mungkin $language, terlalu ragu untuk ditampilkan';
  }

  @override
  String get nowPlayingNoSinging => 'Tanpa nyanyian';

  @override
  String nowPlayingTempo(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'lambat',
      'medium': 'sedang',
      'other': 'cepat',
    });
    return '$bpm BPM ($_temp0)';
  }

  @override
  String get nowPlayingEnergyCalm => 'Kalem';

  @override
  String get nowPlayingEnergyEnergetic => 'Berenergi';

  @override
  String get nowPlayingFile => 'File';

  @override
  String get nowPlayingLength => 'Durasi';

  @override
  String get nowPlayingMenuLabel => 'Opsi lainnya';

  @override
  String get nowPlayingAdd => 'Tambah';

  @override
  String get nowPlayingAddLabel => 'Tambahkan ke playlist';

  @override
  String get sleepTimerTitle => 'Timer tidur';

  @override
  String get sleepTimerMenuOn => 'Timer tidur · aktif';

  @override
  String get sleepTimerSubtitle => 'Musik memudar lalu berhenti.';

  @override
  String sleepTimerMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes menit');
    return '$_temp0';
  }

  @override
  String get sleepTimerOneHour => '1 jam';

  @override
  String get sleepTimerEndOfSong => 'Akhir lagu ini';

  @override
  String get sleepTimerTurnOff => 'Matikan timer';

  @override
  String sleepTimerStopsIn(String time) {
    return 'Musik berhenti dalam $time';
  }

  @override
  String get sleepTimerStopsAfterSong => 'Musik berhenti setelah lagu ini';

  @override
  String get sleepTimerCancel => 'Batal';

  @override
  String get sleepTimerOff => 'Timer tidur mati';

  @override
  String libraryJoined(String first, String second) {
    return '$first · $second';
  }

  @override
  String libraryChipCount(String label, int count) {
    return '$label  $count';
  }

  @override
  String get queueTitle => 'Antrean';

  @override
  String get queueClose => 'Tutup antrean';

  @override
  String get queueNowPlaying => 'SEDANG DIPUTAR';

  @override
  String queuePlayingFrom(String listName) {
    return 'Diputar dari $listName';
  }

  @override
  String get queueAddedByYou => 'Ditambahkan olehmu';

  @override
  String queueAddedByYouCount(String songs) {
    return '$songs · putar berikutnya';
  }

  @override
  String get queueUpNext => 'Berikutnya';

  @override
  String queueThenFrom(String listName) {
    return 'Lalu dari $listName';
  }

  @override
  String queueMoreSongs(int hidden) {
    String _temp0 = intl.Intl.pluralLogic(hidden, locale: localeName, other: '$hidden lagu lagi');
    return '$_temp0';
  }

  @override
  String queueShowMore(int count) {
    return 'Tampilkan $count lagi';
  }

  @override
  String get queuePlayNext => 'Putar berikutnya';

  @override
  String get queueRemove => 'Hapus';

  @override
  String queueRemoved(String title) {
    return '“$title” dihapus';
  }

  @override
  String queuePlaysNext(String title) {
    return '“$title” diputar berikutnya';
  }

  @override
  String queuePlaysNextCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu diputar berikutnya',
    );
    return '$_temp0';
  }

  @override
  String queueDragHandle(String title) {
    return 'Atur urutan $title. Tekan lama dan seret untuk memindahkan.';
  }

  @override
  String get queueEmptyTitle => 'Tidak ada lagu berikutnya';

  @override
  String get queueEmptyMessage => 'Setelah lagu ini selesai, musik berhenti.';

  @override
  String get queuePlayMoreLikeThis => 'Putar lebih banyak yang seperti ini';

  @override
  String queueHistory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu sebelum ini',
    );
    return '$_temp0';
  }

  @override
  String get queueNoHistory => 'Tidak ada lagu sebelum ini';

  @override
  String queueHistoryShowingLast(int shown, int total) {
    return 'Menampilkan $shown terakhir dari $total';
  }

  @override
  String queuePlaySong(String title) {
    return 'Putar $title';
  }

  @override
  String get queueClear => 'Hapus';

  @override
  String queueCleared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu yang kamu tambahkan dihapus',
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
      'calm': 'Kalem',
      'steady': 'Stabil',
      'other': 'Berenergi',
    });
    return '$_temp0';
  }

  @override
  String tagFixTitle(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Gaya salah?',
      'language': 'Bahasa salah?',
      'vocals': 'Ada vokal atau instrumental?',
      'bpm': 'Tempo salah?',
      'longFile': 'Mix atau satu karya?',
      'other': 'Nada dasar salah?',
    });
    return '$_temp0';
  }

  @override
  String tagFixSongLine(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get tagFixBackToSongInfo => 'Kembali ke info lagu';

  @override
  String get aiTagMix => 'Mix banyak lagu';

  @override
  String aiTagMixStyle(String style) {
    return 'Mix · $style';
  }

  @override
  String get songInfoLongFileLabel => 'File panjang';

  @override
  String get songInfoLongFileMix => 'Mix banyak lagu';

  @override
  String get songInfoLongFileMixHint => 'Tempo dan nada dasar berubah dari lagu ke lagu';

  @override
  String get songInfoLongFileOnePiece => 'Satu karya';

  @override
  String get songInfoLongFileOnePieceHint => 'Satu lagu, dengan tempo dan nada dasarnya sendiri';

  @override
  String songInfoAppSaid(String value) {
    return 'Kata aplikasi: $value';
  }

  @override
  String get songInfoMixValue => 'Mix';

  @override
  String get songInfoMixChanges => 'Berubah dari lagu ke lagu';

  @override
  String get songInfoMixBlend => 'Campuran seluruh mix';

  @override
  String get songInfoMixBlendRough => 'Campuran seluruh mix, hanya perkiraan';

  @override
  String get songInfoMixLanguage => 'Dari satu bagian mix';

  @override
  String get tagFixAppGuessed => 'Tebakan aplikasi';

  @override
  String tagFixLongMixNote(int minutes, String word) {
    return 'Lebih dari $minutes menit, dan namanya memuat “$word”.';
  }

  @override
  String tagFixLongOnePieceNote(int minutes) {
    return 'Lebih dari $minutes menit, tetapi namanya tidak memuat kata seperti “mix”.';
  }

  @override
  String get tagFixThisIsMix => 'Ini sebuah mix';

  @override
  String get tagFixThisIsMixDetail =>
      'Banyak lagu dalam satu file. Tempo dan nada dasar menampilkan “Mix”, dan file ini tidak masuk filter tempo dan nada dasar.';

  @override
  String get tagFixThisIsOnePiece => 'Ini satu karya';

  @override
  String get tagFixThisIsOnePieceDetail =>
      'Satu lagu atau karya panjang. Menampilkan tempo dan nada dasarnya sendiri.';

  @override
  String get tagFixMarkedMix => 'Ditandai sebagai mix';

  @override
  String get tagFixMarkedOnePiece => 'Ditandai sebagai satu karya';

  @override
  String get tagFixBackToApp => 'Kembali ke tebakan aplikasi';

  @override
  String get tagFixMixGuess => 'Mix (berubah dari lagu ke lagu)';

  @override
  String tagFixMixHeardTempo(int minutes, int bpm) {
    return 'Untuk $minutes menit bagian tengah, terdengar $bpm BPM.';
  }

  @override
  String tagFixMixHeardKey(int minutes, String key) {
    return 'Untuk $minutes menit bagian tengah, terdengar $key.';
  }

  @override
  String get tagFixAiGuessed => 'Tebakan AI';

  @override
  String get tagFixPickRight => 'Pilih jawaban yang benar';

  @override
  String tagFixStyleGuessNote(int percent) {
    return 'Lagu tampil di tiap tebakan dengan $percent% atau lebih.';
  }

  @override
  String tagFixPercent(int percent) {
    return '$percent%';
  }

  @override
  String tagFixLanguageSure(int percent) {
    return '$percent% yakin';
  }

  @override
  String tagFixLanguageTooUnsure(int percent) {
    return '$percent% yakin, terlalu ragu untuk ditampilkan';
  }

  @override
  String get tagFixNoSinging => 'Tanpa nyanyian';

  @override
  String get tagFixUnknown => 'Tidak diketahui';

  @override
  String get tagFixHasSinging => 'Ada nyanyian';

  @override
  String get tagFixInstrumental => 'Instrumental';

  @override
  String tagFixTempoGuess(int bpm, String speed) {
    String _temp0 = intl.Intl.selectLogic(speed, {
      'slow': 'lambat',
      'medium': 'sedang',
      'other': 'cepat',
    });
    return 'Tempo $bpm BPM ($_temp0)';
  }

  @override
  String tagFixKeyGuess(String key) {
    return 'Nada dasar: $key';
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
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'mayor', 'other': 'minor'});
    return '$note $_temp0';
  }

  @override
  String tagFixSearchHint(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Ketik gaya, mis. K-pop',
      'other': 'Ketik bahasa, mis. Korea',
    });
    return '$_temp0';
  }

  @override
  String tagFixSearchLabel(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {'style': 'Cari gaya', 'other': 'Cari bahasa'});
    return '$_temp0';
  }

  @override
  String tagFixAiGuessPercent(int percent) {
    return 'Tebakan AI, $percent%';
  }

  @override
  String get tagFixTheAisGuess => 'Tebakan AI';

  @override
  String get tagFixTheAppsGuess => 'Tebakan aplikasi';

  @override
  String get tagFixKeepTyping => 'Terus ketik untuk melihat lainnya.';

  @override
  String tagFixNoMatch(String field, String typed) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Tidak ada yang diawali “$typed”. AI hanya mengenal daftar gaya yang tetap.',
      'other': 'Tidak ada yang diawali “$typed”. AI hanya mengenal daftar bahasa yang tetap.',
    });
    return '$_temp0';
  }

  @override
  String get tagFixNoSingingChoice => 'Tidak ada nyanyian';

  @override
  String get tagFixNoSingingChoiceDetail => 'Menandainya Instrumental dan menghapus bahasanya';

  @override
  String tagFixAlsoRemovesLanguage(String language) {
    return 'Juga menghapus bahasa ($language)';
  }

  @override
  String get tagFixTempoSlower => '1 BPM lebih lambat';

  @override
  String get tagFixTempoFaster => '1 BPM lebih cepat';

  @override
  String get tagFixTempoField => 'Tempo dalam BPM';

  @override
  String get tagFixBpm => 'BPM';

  @override
  String get tagFixTempoHelp => 'Tebakan tempo sering setengah atau dua kali kecepatan sebenarnya.';

  @override
  String tagFixHalfTempo(int bpm) {
    return 'Setengah: $bpm BPM';
  }

  @override
  String tagFixDoubleTempo(int bpm) {
    return 'Dua kali: $bpm BPM';
  }

  @override
  String get tagFixSaveTempo => 'Simpan tempo';

  @override
  String get tagFixSaveKey => 'Simpan nada dasar';

  @override
  String get tagFixKeyNote => 'Nada dasar';

  @override
  String tagFixScale(String scale) {
    String _temp0 = intl.Intl.selectLogic(scale, {'major': 'Mayor', 'other': 'Minor'});
    return '$_temp0';
  }

  @override
  String get tagFixNone => 'Bukan salah satunya / jangan beri tag';

  @override
  String tagFixNoneDetail(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Lagu tidak tampil di gaya mana pun',
      'language': 'Tidak ada bahasa yang ditampilkan',
      'vocals': 'Suara tidak ditampilkan',
      'bpm': 'Tidak ada tempo yang ditampilkan',
      'other': 'Tidak ada nada dasar yang ditampilkan',
    });
    return '$_temp0';
  }

  @override
  String get tagFixStaysInApp => 'Perbaikanmu tetap di aplikasi ini. Tidak ditulis ke file musik.';

  @override
  String tagFixStyleSet(String style) {
    return 'Gaya diatur ke $style';
  }

  @override
  String tagFixLanguageSet(String language) {
    return 'Bahasa diatur ke $language';
  }

  @override
  String tagFixMoodSet(String mood) {
    return 'Suasana diatur ke $mood';
  }

  @override
  String tagFixTempoSet(int bpm) {
    return 'Tempo diatur ke $bpm BPM';
  }

  @override
  String tagFixKeySet(String key) {
    return 'Nada dasar diatur ke $key';
  }

  @override
  String tagFixTagRemoved(String field) {
    String _temp0 = intl.Intl.selectLogic(field, {
      'style': 'Tag gaya dihapus',
      'language': 'Bahasa dihapus',
      'vocals': 'Tag suara dihapus',
      'bpm': 'Tag tempo dihapus',
      'other': 'Tag nada dasar dihapus',
    });
    return '$_temp0';
  }

  @override
  String get tagFixMarkedInstrumental => 'Ditandai Instrumental';

  @override
  String get tagFixMarkedInstrumentalLanguageToo => 'Ditandai Instrumental. Bahasa juga dihapus.';

  @override
  String get tagFixMarkedSinging => 'Ditandai ada nyanyian';

  @override
  String tagFixAiSaid(String value) {
    return 'Kata AI: $value';
  }

  @override
  String get tagFixBackToAi => 'Kembali ke tebakan AI';

  @override
  String get tagFixLoadError => 'Tidak bisa memuat tag lagu ini.';

  @override
  String get tagFixSimilarTitle => 'Perbaiki lagu serupa juga?';

  @override
  String tagFixSimilarLanguage(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lagu yang bunyinya seperti ini juga diberi tag $language. $language akan dihapus dari lagu itu.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarVoice(int count, String language) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lagu yang bunyinya seperti ini juga diberi tag $language. Lagu itu akan ditandai Instrumental, dan $language dihapus.',
    );
    return '$_temp0';
  }

  @override
  String tagFixSimilarStyle(int count, String style) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lagu yang bunyinya seperti ini juga diberi tag $style dan ada di folder yang sama. Tag gayanya akan dihapus.',
    );
    return '$_temp0';
  }

  @override
  String tagFixTaggedLanguage(String language, int percent) {
    return 'Diberi tag $language, $percent% yakin';
  }

  @override
  String tagFixTaggedStyle(String style) {
    return 'Diberi tag $style';
  }

  @override
  String get tagFixSimilarNote =>
      'Hanya saran, dari bunyi lagunya. Hapus centang lagu yang sudah benar.';

  @override
  String get tagFixNotNow => 'Jangan sekarang';

  @override
  String tagFixFixSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Perbaiki $count lagu',
      zero: 'Jangan perbaiki',
    );
    return '$_temp0';
  }

  @override
  String tagFixFixedMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu lagi diperbaiki',
    );
    return '$_temp0';
  }

  @override
  String get queueAddedByYouBadge => 'Ditambahkan olehmu';

  @override
  String get languageEn => 'Inggris';

  @override
  String get languageZh => 'Mandarin';

  @override
  String get languageDe => 'Jerman';

  @override
  String get languageEs => 'Spanyol';

  @override
  String get languageRu => 'Rusia';

  @override
  String get languageKo => 'Korea';

  @override
  String get languageFr => 'Prancis';

  @override
  String get languageJa => 'Jepang';

  @override
  String get languagePt => 'Portugis';

  @override
  String get languageTr => 'Turki';

  @override
  String get languagePl => 'Polandia';

  @override
  String get languageCa => 'Katalan';

  @override
  String get languageNl => 'Belanda';

  @override
  String get languageAr => 'Arab';

  @override
  String get languageSv => 'Swedia';

  @override
  String get languageIt => 'Italia';

  @override
  String get languageId => 'Indonesia';

  @override
  String get languageHi => 'Hindi';

  @override
  String get languageFi => 'Finlandia';

  @override
  String get languageVi => 'Vietnam';

  @override
  String get languageHe => 'Ibrani';

  @override
  String get languageUk => 'Ukraina';

  @override
  String get languageEl => 'Yunani';

  @override
  String get languageMs => 'Melayu';

  @override
  String get languageCs => 'Ceko';

  @override
  String get languageRo => 'Rumania';

  @override
  String get languageDa => 'Denmark';

  @override
  String get languageHu => 'Hungaria';

  @override
  String get languageTa => 'Tamil';

  @override
  String get languageNo => 'Norwegia';

  @override
  String get languageTh => 'Thai';

  @override
  String get languageUr => 'Urdu';

  @override
  String get languageHr => 'Kroasia';

  @override
  String get languageBg => 'Bulgaria';

  @override
  String get languageLt => 'Lituania';

  @override
  String get languageLa => 'Latin';

  @override
  String get languageMi => 'Maori';

  @override
  String get languageMl => 'Malayalam';

  @override
  String get languageCy => 'Wales';

  @override
  String get languageSk => 'Slovakia';

  @override
  String get languageTe => 'Telugu';

  @override
  String get languageFa => 'Persia';

  @override
  String get languageLv => 'Latvia';

  @override
  String get languageBn => 'Bengali';

  @override
  String get languageSr => 'Serbia';

  @override
  String get languageAz => 'Azerbaijan';

  @override
  String get languageSl => 'Slovenia';

  @override
  String get languageKn => 'Kannada';

  @override
  String get languageEt => 'Estonia';

  @override
  String get languageMk => 'Makedonia';

  @override
  String get languageBr => 'Breton';

  @override
  String get languageEu => 'Basque';

  @override
  String get languageIs => 'Islandia';

  @override
  String get languageHy => 'Armenia';

  @override
  String get languageNe => 'Nepali';

  @override
  String get languageMn => 'Mongolia';

  @override
  String get languageBs => 'Bosnia';

  @override
  String get languageKk => 'Kazakh';

  @override
  String get languageSq => 'Albania';

  @override
  String get languageSw => 'Swahili';

  @override
  String get languageGl => 'Galisia';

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
  String get languageOc => 'Ositan';

  @override
  String get languageKa => 'Georgia';

  @override
  String get languageBe => 'Belarus';

  @override
  String get languageTg => 'Tajik';

  @override
  String get languageSd => 'Sindhi';

  @override
  String get languageGu => 'Gujarati';

  @override
  String get languageAm => 'Amharik';

  @override
  String get languageYi => 'Yiddish';

  @override
  String get languageLo => 'Lao';

  @override
  String get languageUz => 'Uzbek';

  @override
  String get languageFo => 'Faroe';

  @override
  String get languageHt => 'Kreol Haiti';

  @override
  String get languagePs => 'Pashto';

  @override
  String get languageTk => 'Turkmen';

  @override
  String get languageNn => 'Nynorsk';

  @override
  String get languageMt => 'Malta';

  @override
  String get languageSa => 'Sanskerta';

  @override
  String get languageLb => 'Luksemburg';

  @override
  String get languageMy => 'Burma';

  @override
  String get languageBo => 'Tibet';

  @override
  String get languageTl => 'Tagalog';

  @override
  String get languageMg => 'Malagasi';

  @override
  String get languageAs => 'Assam';

  @override
  String get languageTt => 'Tatar';

  @override
  String get languageHaw => 'Hawaii';

  @override
  String get languageLn => 'Lingala';

  @override
  String get languageHa => 'Hausa';

  @override
  String get languageBa => 'Bashkir';

  @override
  String get languageJw => 'Jawa';

  @override
  String get languageSu => 'Sunda';

  @override
  String get languageYue => 'Kanton';

  @override
  String languageCodeFallback(String code) {
    return 'Kode bahasa $code';
  }

  @override
  String instrumentTagName(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'Piano',
      'synth': 'Synth',
      'drums': 'Drum',
      'guitar': 'Gitar',
      'other': 'Biola',
    });
    return '$_temp0';
  }

  @override
  String instrumentTagNameLower(String tag) {
    String _temp0 = intl.Intl.selectLogic(tag, {
      'piano': 'piano',
      'synth': 'synth',
      'drums': 'drum',
      'guitar': 'gitar',
      'other': 'biola',
    });
    return '$_temp0';
  }

  @override
  String instrumentNoTag(String instrument) {
    return 'Tanpa $instrument';
  }

  @override
  String tagKindName(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'style': 'Gaya',
      'language': 'Bahasa',
      'mood': 'Suasana',
      'other': 'Instrumen',
    });
    return '$_temp0';
  }

  @override
  String get appSongInfoWrong => 'Salah?';

  @override
  String get appSongInfoChange => 'Ubah';

  @override
  String get shuffleTitle => 'Acak';

  @override
  String get shuffleScopeWholeLibrary => 'Seluruh koleksi';

  @override
  String get shuffleKindOff => 'Mati';

  @override
  String get shuffleKindOffDetail => 'Lagu diputar sesuai urutan daftar';

  @override
  String get shuffleKindRandom => 'Acak';

  @override
  String get shuffleKindRandomDetail => 'Urutan acak';

  @override
  String get shuffleKindSimilarity => 'Acak berdasarkan kemiripan';

  @override
  String get shuffleKindSimilarityDetail =>
      'Tiap lagu berikutnya bunyinya mirip lagu sebelumnya. Pencocokan sama dengan “Yang mirip dengan ini”.';

  @override
  String shuffleButtonTooltip(String kind) {
    return 'Acak: $kind';
  }

  @override
  String get onboardingWelcomeBody =>
      'Pemutar gratis untuk lagu milikmu. Berfungsi tanpa internet dan memahami musikmu.';

  @override
  String get onboardingAccessBody =>
      'Android akan meminta izin “Musik dan audio”, agar aplikasi bisa menemukan dan memutar lagu di ponsel ini.';

  @override
  String get onboardingAccessFactOnlyAudio => 'Hanya file musik dan audio';

  @override
  String get onboardingAccessFactOnlyAudioHint => 'Bukan foto, video, atau file lainnya.';

  @override
  String get onboardingAccessFactFilesKept => 'Filemu tetap seperti adanya';

  @override
  String get onboardingAccessFactFilesKeptHint =>
      'Aplikasi hanya mengubah atau menghapus file jika kamu minta.';

  @override
  String get onboardingAccessFactNothingSent => 'Tidak ada yang dikirim ke mana pun';

  @override
  String get onboardingAccessFactNothingSentHint => 'Musikmu tetap di ponsel ini.';

  @override
  String get onboardingDeniedBody =>
      'Tanpa izin itu, aplikasi tidak bisa menemukan lagu. Ketuk Coba lagi dan pilih Izinkan.';

  @override
  String get onboardingDeniedNote =>
      'Android hanya bertanya dua kali. Setelah itu, akses musik hanya bisa dinyalakan di setelan ponsel.';

  @override
  String get onboardingBlockedTitle => 'Nyalakan akses musik di setelan';

  @override
  String get onboardingBlockedBody =>
      'Android tidak akan bertanya lagi. Kamu masih bisa menyalakannya di setelan ponsel untuk aplikasi ini.';

  @override
  String onboardingBlockedStepOpen(String button) {
    return 'Ketuk $button.';
  }

  @override
  String onboardingBlockedStepPermissions(String permissions, String musicAndAudio) {
    return 'Ketuk $permissions, lalu $musicAndAudio.';
  }

  @override
  String onboardingBlockedStepAllow(String allow) {
    return 'Pilih $allow, lalu kembali. Aplikasi akan lanjut sendiri.';
  }

  @override
  String get onboardingAndroidPermissions => 'Izin';

  @override
  String get onboardingAndroidMusicAndAudio => 'Musik dan audio';

  @override
  String get onboardingAndroidAllow => 'Izinkan';

  @override
  String get onboardingFoldersBody =>
      'Hapus centang folder yang tidak kamu mau di koleksi, misalnya buku audio atau nada dering. Isinya tidak masuk lagu dan mix.';

  @override
  String onboardingFoldersSummary(String songs, String folders) {
    return '$songs di $folders';
  }

  @override
  String onboardingFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count folder');
    return '$_temp0';
  }

  @override
  String onboardingFoldersSummarySkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folder dilewati. Lagunya tidak masuk aplikasi, tetapi tidak dihapus.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersSummaryAllTicked => 'Semua dicentang';

  @override
  String onboardingFoldersLookLikeNotMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count folder terlihat seperti buku audio atau nada dering, jadi awalnya tidak dicentang.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingFoldersNoneLookLikeNotMusic =>
      'Tidak ada foldermu yang terlihat seperti buku audio atau nada dering.';

  @override
  String onboardingFolderLooksLike(String kind) {
    return 'terlihat seperti $kind';
  }

  @override
  String onboardingFolderRowHint(String songs, String looksLike) {
    return '$songs · $looksLike';
  }

  @override
  String get onboardingAnalysisBody =>
      'Aplikasi mendengarkan tiap lagu sekali untuk memberi tag gaya, suasana, dan tempo. Ini yang menjalankan “Yang mirip dengan ini” dan mix di Beranda.';

  @override
  String get onboardingAnalysisFactOnPhone => 'Di ponsel ini';

  @override
  String get onboardingAnalysisFactOnPhoneHint =>
      'Tidak ada yang keluar dari ponsel, dan berfungsi tanpa internet.';

  @override
  String get onboardingAnalysisFactBackground => 'Di latar belakang';

  @override
  String get onboardingAnalysisFactBackgroundHint => 'Kamu tetap bisa memakai aplikasi.';

  @override
  String get onboardingAnalysisFactCharging => 'Paling cepat saat mengisi daya';

  @override
  String shuffleSheetStartList(String list) {
    return 'Mulai $list dengan urutan baru.';
  }

  @override
  String get shuffleSheetStartLibrary => 'Acak seluruh koleksi.';

  @override
  String shuffleSheetPlayingFrom(String list) {
    return 'Diputar dari $list. Mengubah yang diputar berikutnya.';
  }

  @override
  String shuffleSimilarityPartial(int analysed, int total) {
    return '$analysed dari $total lagu sudah dianalisis. Sisanya diputar setelahnya, dengan urutan acak.';
  }

  @override
  String get shuffleSimilarityAiOff => 'Butuh fitur AI. Fitur ini mati di Setelan.';

  @override
  String get shuffleSimilarityNoSongsAnalysed =>
      'Butuh analisis lagu. Belum ada lagu yang dianalisis. Mulai di Setelan.';

  @override
  String get shuffleSimilarityAnalysing =>
      'Butuh analisis lagu. Analisis sudah dimulai; ini berfungsi setelah kelompok lagu pertama siap.';

  @override
  String get shuffleSimilarityNoneInList => 'Belum ada lagu ini yang dianalisis.';

  @override
  String shuffleCoversList(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mengacak $count lagu di $list',
    );
    return '$_temp0';
  }

  @override
  String shuffleCoversLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mengacak semua $count lagu',
    );
    return '$_temp0';
  }

  @override
  String get shuffleDone => 'Selesai';

  @override
  String get shuffleOn => 'Acak aktif';

  @override
  String get shuffleSimilarityOn => 'Acak berdasarkan kemiripan aktif';

  @override
  String get shuffleOffSnack => 'Acak mati · kembali ke urutan daftar';

  @override
  String get shuffleOptions => 'Opsi';

  @override
  String shuffleSnackFromPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dari playlist “$name”';
  }

  @override
  String shuffleSnackFromSmartPlaylist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dari playlist pintar “$name”';
  }

  @override
  String shuffleSnackFromMix(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dari mix “$name”';
  }

  @override
  String shuffleSnackFromAlbum(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dari album “$name”';
  }

  @override
  String shuffleSnackByArtist(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 oleh $name';
  }

  @override
  String shuffleSnackFromFolder(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dari folder “$name”';
  }

  @override
  String shuffleSnackFromStyle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 bergaya “$name”';
  }

  @override
  String shuffleSnackFromLanguage(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 berbahasa $name';
  }

  @override
  String shuffleSnackFromFavourites(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dari Favorit';
  }

  @override
  String shuffleSnackFromSearch(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dari hasil pencarianmu';
  }

  @override
  String shuffleSnackFromRecent(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dari Baru diputar';
  }

  @override
  String shuffleSnackFromMostPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dari Paling sering diputar';
  }

  @override
  String shuffleSnackFromOther(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dari “$name”';
  }

  @override
  String shuffleSnackFromMood(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dengan tag “$name”';
  }

  @override
  String shuffleSnackFromInstrument(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dengan $name';
  }

  @override
  String shuffleSnackFromProgression(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dengan progresi chord “$name”';
  }

  @override
  String shuffleSnackFromLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dari koleksimu';
  }

  @override
  String shuffleSnackWholeLibrary(int count) {
    return 'semua $count lagu di koleksimu';
  }

  @override
  String shuffleSnackRandom(String what) {
    return 'Mengacak $what';
  }

  @override
  String shuffleSnackSimilarity(String what) {
    return 'Mengacak berdasarkan kemiripan · $what';
  }

  @override
  String shuffleSnackTapAgain(String message) {
    return '$message · Ketuk lagi untuk Acak berdasarkan kemiripan';
  }

  @override
  String get shuffleSnackSimilarityExplained =>
      'Acak berdasarkan kemiripan · Tiap lagu berikutnya bunyinya mirip lagu sebelumnya.';

  @override
  String shuffleSnackSimilarityExplainedPartial(int analysed, int total) {
    return 'Acak berdasarkan kemiripan · Tiap lagu berikutnya bunyinya mirip lagu sebelumnya. $analysed dari $total sudah dianalisis; sisanya diputar setelahnya.';
  }

  @override
  String get shuffleTapHintTurnOn => 'mengaktifkan Acak';

  @override
  String get shuffleTapHintNext => 'mengubah acak';

  @override
  String get shuffleTapHintTurnOff => 'mematikan acak';

  @override
  String get shuffleMoreWays => 'Cara acak lainnya';

  @override
  String get shuffleRowOff => 'Acak mati';

  @override
  String get shuffleRowOn => 'Acak aktif';

  @override
  String get shuffleRowSimilarityOn => 'Acak berdasarkan kemiripan aktif';

  @override
  String get shuffleRowSimilarityDetail => 'Tiap lagu berikutnya bunyinya mirip lagu sebelumnya';

  @override
  String shuffleUpNextShuffled(String songs) {
    return '$songs · diacak';
  }

  @override
  String shuffleUpNextShuffledBySimilarity(String songs) {
    return '$songs · diacak berdasarkan kemiripan';
  }

  @override
  String get shuffleWholeLibrary => 'Acak seluruh koleksi';

  @override
  String shuffleEmptyQueueHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Acak seluruh koleksi memutar semua $count lagu dengan urutan acak.',
    );
    return '$_temp0';
  }

  @override
  String get shuffleEmptyQueueMoreLikeThisHint =>
      '“Yang mirip dengan ini” menambahkan lagu yang bunyinya seperti lagu ini.';

  @override
  String get shuffleAiOffFallback =>
      'Fitur AI mati, jadi Acak berdasarkan kemiripan sekarang menjadi Acak biasa';

  @override
  String tagFamilyFixTitle(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Suasana salah?',
      'other': 'Instrumen salah?',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyShown => 'Ditampilkan';

  @override
  String get tagFamilyNotShown => 'Tidak ditampilkan';

  @override
  String tagFamilyMoodRule(int percent) {
    return 'Suasana tampil jika AI yakin minimal $percent%. Yang terkuat dari empat pertama selalu tampil. Lagu yang Sedih sekaligus Santai hanya menampilkan Sedih.';
  }

  @override
  String get tagFamilyTurnOnMoods => 'Nyalakan semua suasana yang cocok';

  @override
  String get tagFixSaveMood => 'Simpan suasana';

  @override
  String tagFamilyInstrumentRule(int rank, int percent) {
    return 'Instrumen tampil jika termasuk $rank yang paling sering didengar AI, dengan $percent% atau lebih.';
  }

  @override
  String tagFamilyRemovesTag(String tag) {
    return 'Menghapus $tag dari lagu ini';
  }

  @override
  String get tagFamilyAddMissing => 'Tambah yang terlewat';

  @override
  String tagFamilyAiSure(int percent) {
    return 'AI: $percent% yakin';
  }

  @override
  String tagFamilyNoneDetail(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Tidak ada suasana yang ditampilkan',
      'other': 'Tidak ada instrumen yang ditampilkan',
    });
    return '$_temp0';
  }

  @override
  String tagFamilyRemoved(String family) {
    String _temp0 = intl.Intl.selectLogic(family, {
      'mood': 'Tag suasana dihapus',
      'other': 'Tag instrumen dihapus',
    });
    return '$_temp0';
  }

  @override
  String get tagFamilyNone => 'Tidak ada';

  @override
  String get songInfoInstrumentsLabel => 'Instrumen';

  @override
  String songInfoTagChipLabel(String tag) {
    return '$tag. Salah? Ubah';
  }

  @override
  String get songInfoAddInstrument => 'Tambah instrumen';

  @override
  String get stylesMoodsAndInstruments => 'Suasana dan instrumen';

  @override
  String get songInfoMoodSeparator => ' · ';

  @override
  String get songInfoInstrumentsWrongLabel => 'Instrumen salah? Ubah';

  @override
  String get songInfoNotTagged => 'Tidak diberi tag';

  @override
  String get songInfoNoStyle => 'Tanpa gaya';

  @override
  String get songInfoNoLanguage => 'Tanpa bahasa';

  @override
  String get songInfoLanguageNotShown => 'Tidak ditampilkan';

  @override
  String songInfoLanguageHiddenHint(String language) {
    return 'Kamu menyembunyikan $language. Tampilkan lagi di Koleksi › Gaya.';
  }

  @override
  String get songInfoLanguageRemovedHint => 'Dihapus saat kamu menandainya Instrumental';

  @override
  String songInfoBpm(int bpm) {
    return '$bpm BPM';
  }

  @override
  String songInfoRowWrongLabel(String label) {
    return '$label salah? Ubah';
  }

  @override
  String get songInfoLoudnessLabel => 'Kenyaringan';

  @override
  String songInfoLoudnessValue(String loudness) {
    return '$loudness LUFS';
  }

  @override
  String get songInfoLoudnessNotMeasured => 'Belum diukur';

  @override
  String get songInfoLoudnessCantMeasure => 'Tidak bisa diukur';

  @override
  String get songInfoLoudnessFromTag => 'Dari tag ReplayGain file';

  @override
  String songInfoLoudnessDbLouder(String db) {
    return '$db dB lebih keras';
  }

  @override
  String songInfoLoudnessDbQuieter(String db) {
    return '$db dB lebih pelan';
  }

  @override
  String songInfoLoudnessTarget(String target, String name) {
    return 'targetmu $target LUFS ($name)';
  }

  @override
  String songInfoLoudnessTargetUnnamed(String target) {
    return 'targetmu $target LUFS';
  }

  @override
  String songInfoLoudnessReaches(String change, String output, String target) {
    return 'Penyetaraan kenyaringan membuatnya $change di $output, untuk mencapai $target.';
  }

  @override
  String songInfoLoudnessMostAdded(String change, String output, String missing, String target) {
    return 'Penyetaraan kenyaringan membuatnya $change di $output, tambahan terbanyak dari Suzu. Hasilnya tetap $missing dari $target.';
  }

  @override
  String songInfoLoudnessMostTaken(String change, String output, String missing, String target) {
    return 'Penyetaraan kenyaringan membuatnya $change di $output, pengurangan terbanyak dari Suzu. Hasilnya tetap $missing dari $target.';
  }

  @override
  String songInfoLoudnessOnTarget(String target) {
    return 'Sudah di $target, jadi penyetaraan kenyaringan membiarkannya.';
  }

  @override
  String songInfoLoudnessOff(String output) {
    return 'Penyetaraan kenyaringan mati untuk $output, jadi lagu ini tidak diubah.';
  }

  @override
  String get songInfoLoudnessNextStart => 'Ini berlaku saat lagu diputar berikutnya.';

  @override
  String songInfoLoudnessUnknownUnchanged(String why) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'Lagu mungkin hening, terlalu pendek, atau rusak, jadi',
      'other': 'Suzu mengukurnya saat menganalisis lagu. Sampai saat itu',
    });
    return '$_temp0 penyetaraan kenyaringan membiarkannya.';
  }

  @override
  String songInfoLoudnessUnknownChanged(String why, String change, String loudness) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'Lagu mungkin hening, terlalu pendek, atau rusak, jadi',
      'other': 'Suzu mengukurnya saat menganalisis lagu. Sampai saat itu',
    });
    return '$_temp0 penyetaraan kenyaringan membuatnya $change, seolah-olah $loudness LUFS.';
  }

  @override
  String songInfoLoudnessUnknownOff(String why, String output) {
    String _temp0 = intl.Intl.selectLogic(why, {
      'failed': 'Lagu mungkin hening, terlalu pendek, atau rusak.',
      'other': 'Suzu mengukurnya saat menganalisis lagu.',
    });
    return '$_temp0 Penyetaraan kenyaringan mati untuk $output, jadi lagu ini tidak diubah.';
  }

  @override
  String get songInfoLoudnessSoftening =>
      '“Lembutkan bagian keras” juga menurunkan bagian yang keras di lagu ini.';

  @override
  String get songInfoLoudnessUnit =>
      'LUFS adalah satuan seberapa nyaring rata-rata sebuah lagu terdengar.';

  @override
  String get songInfoLoudnessScaleQuieter => 'Lebih pelan';

  @override
  String get songInfoLoudnessScaleLouder => 'Lebih keras';

  @override
  String get songInfoLoudnessKeyFile => 'File asli';

  @override
  String get songInfoLoudnessKeyAfter => 'Setelah disetarakan';

  @override
  String get songInfoLoudnessKeyTarget => 'Targetmu';

  @override
  String get songInfoLoudnessSettings => 'Setelan penyetaraan kenyaringan';

  @override
  String tagFixFamilyTagRemoved(String tag) {
    return '$tag dihapus';
  }

  @override
  String tagFixFamilyTagAdded(String tag) {
    return '$tag ditambahkan';
  }

  @override
  String tagFixAiGuessAlsoRemovesLanguage(String language) {
    return 'Tebakan AI. Juga menghapus bahasa ($language)';
  }

  @override
  String stylesTagChipLabel(String label, String kind, String songs) {
    return '$label, $kind, $songs';
  }

  @override
  String get libraryFilterInstruments => 'Instrumen';

  @override
  String analysisRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done dari $total lagu dianalisis',
    );
    return '$_temp0';
  }

  @override
  String analysisStarting(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Mulai menganalisis $total lagu',
    );
    return '$_temp0';
  }

  @override
  String get analysisTimeLeftNotKnown => 'Menghitung sisa waktu';

  @override
  String get analysisTimeLeftUnderAMinute => 'Kurang dari semenit lagi';

  @override
  String analysisTimeLeftMinutes(int minutes) {
    return 'Sekitar $minutes mnt lagi';
  }

  @override
  String analysisTimeLeftHours(int hours) {
    return 'Sekitar $hours j lagi';
  }

  @override
  String analysisTimeLeftHoursMinutes(int hours, int minutes) {
    return 'Sekitar $hours j $minutes mnt lagi';
  }

  @override
  String get analysisWaitingForCharging => 'Dijeda · menunggu pengisian daya';

  @override
  String analysisSongsDone(int done, int total) {
    return '$done dari $total lagu selesai';
  }

  @override
  String analysisSongsAnalysed(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done dari $total lagu dianalisis',
    );
    return '$_temp0';
  }

  @override
  String get analysisStartNow => 'Mulai sekarang';

  @override
  String get analysisStartedNowSnack => 'Menganalisis sekarang, tanpa menunggu pengisian daya';

  @override
  String settingsAiAllAnalysed(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Semua $total lagu sudah dianalisis',
    );
    return '$_temp0';
  }

  @override
  String settingsAiNotRunning(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      done,
      locale: localeName,
      other: '$done dari $total lagu dianalisis · tidak berjalan',
      zero: 'Belum dimulai',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStart => 'Mulai analisis lagu';

  @override
  String settingsAnalysisStartSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu belum dianalisis. Kamu memilih “Jangan sekarang” saat penyiapan.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisStartButton => 'Mulai';

  @override
  String get settingsAnalysisStartsWhenCharging => 'Analisis lagu dimulai saat ponsel mengisi daya';

  @override
  String get settingsAnalysisStarted => 'Analisis lagu dimulai';

  @override
  String get settingsAnalysisChargingOnly => 'Analisis hanya saat mengisi daya';

  @override
  String get settingsAnalysisPause => 'Jeda analisis lagu';

  @override
  String get settingsAnalysisPauseButton => 'Jeda';

  @override
  String get settingsAnalysisPaused => 'Analisis lagu dijeda';

  @override
  String settingsAnalysisNotAnalysedYet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu belum dianalisis.',
    );
    return '$_temp0';
  }

  @override
  String get settingsAnalysisResume => 'Lanjutkan';

  @override
  String onboardingDoneAnalysingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Semua siap. Menganalisis $count lagu di latar belakang.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingDoneAnalysing => 'Semua siap. Menganalisis lagumu di latar belakang.';

  @override
  String get onboardingDoneWhenCharging => 'Semua siap. Analisis dimulai saat ponsel mengisi daya.';

  @override
  String get onboardingDoneNotNow => 'Semua siap. Mulai analisis lagu kapan saja di Setelan.';

  @override
  String get speedPitchTitle => 'Kecepatan dan tinggi nada';

  @override
  String get speedPitchSubtitle => 'Untuk lagu ini dan seterusnya, sampai kamu atur ulang.';

  @override
  String speedPitchSetBySound(String what, String sound) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': '“$sound” mengatur kecepatan ini. Perubahan di sini mengubah efekmu.',
      'pitch': '“$sound” mengatur tinggi nada ini. Perubahan di sini mengubah efekmu.',
      'other':
          '“$sound” mengatur kecepatan dan tinggi nada ini. Perubahan di sini mengubah efekmu.',
    });
    return '$_temp0';
  }

  @override
  String speedPitchSetByEffects(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'speed': 'Efekmu mengatur kecepatan ini. Perubahan di sini mengubah efek itu.',
      'pitch': 'Efekmu mengatur tinggi nada ini. Perubahan di sini mengubah efek itu.',
      'other':
          'Efekmu mengatur kecepatan dan tinggi nada ini. Perubahan di sini mengubah efek itu.',
    });
    return '$_temp0';
  }

  @override
  String get speedPitchSpeed => 'Kecepatan';

  @override
  String get speedPitchPitch => 'Tinggi nada';

  @override
  String get speedPitchReset => 'Atur ulang';

  @override
  String get speedPitchResetSpeed => 'Atur ulang kecepatan';

  @override
  String get speedPitchResetPitch => 'Atur ulang tinggi nada';

  @override
  String get speedPitchFollowsSpeed => 'Tinggi nada ikut kecepatan';

  @override
  String get speedPitchFollowsSpeedHint =>
      'Seperti piringan hitam: makin lambat makin rendah, makin cepat makin tinggi.';

  @override
  String get speedPitchFooter =>
      'Tinggi nada menaikkan atau menurunkan nada dasar tanpa mengubah kecepatan.';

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
    return 'Kecepatan dan tinggi nada diubah: $value. Buka kecepatan dan tinggi nada';
  }

  @override
  String get settingsGroupPlayback => 'Pemutaran';

  @override
  String get settingsBatteryHelper => 'Musik berhenti di latar belakang?';

  @override
  String get settingsBatteryHelperSubtitle =>
      'Bantuan baterai: langkah untuk Samsung, Xiaomi, Pixel';

  @override
  String get playbackRowTitle => 'Pemutaran';

  @override
  String get playbackRowSubtitle => 'Tanpa jeda, pudar, halaman awal';

  @override
  String get playbackPageTitle => 'Pemutaran';

  @override
  String get playbackGroupBetweenSongs => 'Antarlagu';

  @override
  String get playbackGapless => 'Pemutaran tanpa jeda';

  @override
  String get playbackGaplessSubtitle =>
      'Tanpa hening di antara lagu album yang menyambung, seperti rekaman konser';

  @override
  String get playbackSongFade => 'Transisi pudar antarlagu';

  @override
  String get playbackSongFadeOff => 'Mati';

  @override
  String get playbackSongFadeShort => 'Singkat';

  @override
  String get playbackSongFadeLong => 'Panjang';

  @override
  String get playbackSongFadeOffSubtitle => 'Lagu diputar satu per satu.';

  @override
  String get playbackSongFadeShortSubtitle =>
      'Akhir tiap lagu memudar dan lagu berikutnya muncul perlahan, selama 2 detik.';

  @override
  String get playbackSongFadeLongSubtitle =>
      'Akhir tiap lagu memudar dan lagu berikutnya muncul perlahan, selama 6 detik.';

  @override
  String get playbackFadeOnPause => 'Pudar saat jeda dan putar';

  @override
  String get playbackFadeOnPauseSubtitle =>
      'Volume turun dan naik perlahan, tidak berhenti mendadak';

  @override
  String get playbackGroupStartStop => 'Mulai dan berhenti';

  @override
  String get playbackStartPage => 'Buka aplikasi di';

  @override
  String get playbackStartHome => 'Beranda';

  @override
  String get playbackStartLibrary => 'Koleksi';

  @override
  String get playbackStartLast => 'Halaman terakhir';

  @override
  String playbackStartSnack(String page) {
    return 'Lain kali, aplikasi terbuka di $page';
  }

  @override
  String get playbackStartLastSnack => 'Lain kali, aplikasi terbuka di halaman terakhirmu';

  @override
  String get playbackResumeAfterCall => 'Lanjutkan setelah telepon';

  @override
  String get playbackResumeAfterCallSubtitle =>
      'Musik berhenti saat ada telepon dan diputar lagi setelah selesai';

  @override
  String get playbackHeadphones => 'Putar saat headphone dicolokkan';

  @override
  String get playbackHeadphonesSubtitle => 'Headphone kabel dan USB';

  @override
  String get playbackGroupAdvanced => 'Lanjutan';

  @override
  String get playbackSkipSilence => 'Lewati keheningan';

  @override
  String get playbackSkipSilenceSubtitle =>
      'Melewati bagian hening yang panjang di awal dan akhir lagu';

  @override
  String get batteryHelperTitle => 'Bantuan baterai';

  @override
  String get batteryHelperIntro =>
      'Sebagian ponsel menutup aplikasi di latar belakang untuk menghemat baterai, sehingga musik berhenti saat layar mati. Langkah ini membuat aplikasi tetap memutar musik.';

  @override
  String get batteryUseOptimisedTitle => 'Penggunaan baterai: Dioptimalkan';

  @override
  String get batteryUseOptimisedBody => 'Android mungkin menghentikan musik setelah beberapa saat.';

  @override
  String get batteryUseUnrestrictedTitle => 'Penggunaan baterai: Tidak dibatasi';

  @override
  String get batteryUseUnrestrictedBody => 'Android tidak akan menghentikan musik.';

  @override
  String get batteryUseRestrictedTitle => 'Penggunaan baterai: Dibatasi';

  @override
  String get batteryUseRestrictedBody =>
      'Android menghentikan musik saat aplikasi di latar belakang. Pilih “Tidak dibatasi”.';

  @override
  String get batteryUseUnknownTitle =>
      'Aplikasi tidak bisa memeriksa penggunaan baterai di ponsel ini';

  @override
  String get batteryUseUnknownBody =>
      'Jika musik berhenti saat layar mati, ikuti langkah di bawah.';

  @override
  String get batteryOpenSettings => 'Buka setelan baterai';

  @override
  String get batteryOpenSettingsFailed =>
      'Tidak bisa membuka setelan baterai. Buka aplikasi Setelan, lalu Aplikasi.';

  @override
  String get batteryStepsHeader => 'Langkah untuk ponselmu';

  @override
  String get batteryPhoneBrand => 'Merek ponsel';

  @override
  String get batteryBrandSamsung => 'Samsung';

  @override
  String get batteryBrandXiaomi => 'Xiaomi';

  @override
  String get batteryBrandPixel => 'Pixel';

  @override
  String get batteryBrandOther => 'Lainnya';

  @override
  String batteryStepsSamsung(String app) {
    return 'Buka Setelan › Aplikasi › $app › Baterai.\nPilih “Tidak dibatasi”.\nBuka Setelan › Baterai › Batas penggunaan latar belakang.\nPastikan $app tidak ada di “Aplikasi mode tidur” atau “Aplikasi mode tidur nyenyak”. Kamu bisa menambahkannya ke “Aplikasi yang tidak pernah tidur”.';
  }

  @override
  String batteryStepsXiaomi(String app) {
    return 'Buka Setelan › Aplikasi › Kelola aplikasi › $app.\nNyalakan “Mulai otomatis”.\nKetuk “Penghemat baterai” dan pilih “Tidak ada pembatasan”.\nBuka Aplikasi terbaru, tekan lama $app, lalu ketuk gembok. Setelah itu, menghapus aplikasi terbaru tidak menutupnya.';
  }

  @override
  String batteryStepsPixel(String app) {
    return 'Buka Setelan › Aplikasi › $app › Penggunaan baterai aplikasi.\nPilih “Tidak dibatasi”.';
  }

  @override
  String batteryStepsOther(String app) {
    return 'Buka Setelan › Aplikasi › $app.\nCari “Baterai” dan pilih “Tidak dibatasi”, “Tidak ada pembatasan”, atau “Jangan optimalkan”.';
  }

  @override
  String get batteryNotePixel =>
      'Ponsel Pixel jarang menghentikan musik. Lakukan ini hanya jika terjadi.';

  @override
  String get batteryNoteOther => 'dontkillmyapp.com punya langkah untuk sebagian besar merek.';

  @override
  String get batteryCheckHeader => 'Periksa apakah berhasil';

  @override
  String get batteryCheckLockTitle => 'Putar lagu lalu kunci ponsel';

  @override
  String get batteryCheckLockBody =>
      'Biarkan selama 10 menit. Jika musik masih diputar, sudah beres.';

  @override
  String get batteryCheckSaverTitle => 'Penghemat baterai masih bisa menghentikannya';

  @override
  String get batteryCheckSaverBody =>
      'Saat Penghemat baterai aktif, sebagian ponsel menghentikan semua aplikasi di latar belakang.';

  @override
  String get batteryCredit =>
      'Langkah mengikuti dontkillmyapp.com. Nama menu berbeda antar model ponsel dan versi Android.';

  @override
  String get statsListening => 'Mendengarkan';

  @override
  String get statsListeningTime => 'Waktu mendengarkan';

  @override
  String statsWeekAgo(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks minggu lalu',
      one: 'Minggu lalu',
      zero: 'Minggu ini',
    );
    return '$_temp0';
  }

  @override
  String statsHoursMinutes(int hours, int minutes) {
    return '$hours j $minutes mnt';
  }

  @override
  String statsMinutes(int minutes) {
    return '$minutes mnt';
  }

  @override
  String statsHours(int hours) {
    return '$hours j';
  }

  @override
  String statsChartValue(String name, String time) {
    return '$name: $time';
  }

  @override
  String statsTotalWeeks(int weeks, String biggest) {
    return 'Selama $weeks minggu terakhir. $biggest';
  }

  @override
  String statsBiggestWeek(int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: 'Minggu teramaimu $weeks minggu lalu.',
      one: 'Minggu lalu yang teramai.',
      zero: 'Minggu ini yang teramai.',
    );
    return '$_temp0';
  }

  @override
  String statsPerDay(String time) {
    return 'Kira-kira $time per hari selama 7 hari terakhir.';
  }

  @override
  String get statsDaysChart => 'Waktu putar tiap hari';

  @override
  String get statsTimeOfDay => 'Waktu dalam sehari';

  @override
  String statsBusiestHour(String time) {
    return 'jam tersibukmu, $time';
  }

  @override
  String get statsHoursChart => 'Waktu putar di tiap jam dalam sehari';

  @override
  String statsUntil(String time, String end) {
    return '$time sampai $end';
  }

  @override
  String statsHourRange(String start, String end) {
    return '$start sampai $end';
  }

  @override
  String get statsMornings => 'Kamu paling sering mendengarkan di pagi hari.';

  @override
  String get statsAfternoons => 'Kamu paling sering mendengarkan di siang hari.';

  @override
  String get statsEvenings => 'Kamu paling sering mendengarkan di malam hari.';

  @override
  String get statsLateNights => 'Kamu paling sering mendengarkan di larut malam.';

  @override
  String get statsDayOfWeek => 'Hari dalam seminggu';

  @override
  String statsInWeeks(String time, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      weeks,
      locale: localeName,
      other: '$weeks minggu',
      one: '7 hari terakhir',
    );
    return '$time dalam $_temp0';
  }

  @override
  String get statsWeekdaysChart => 'Waktu putar di tiap hari';

  @override
  String statsWeekdayShare(String day, int percent) {
    return '$day saja $percent% dari seluruh waktu dengarmu.';
  }

  @override
  String get statsTopSong => 'Lagu teratas';

  @override
  String statsTopSongPlays(int count, int weeks) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kamu memutarnya $count kali',
      one: 'Kamu memutarnya sekali',
    );
    return '$_temp0 dalam $weeks minggu.';
  }

  @override
  String get statsTopArtist => 'Artis teratas';

  @override
  String statsTopArtistPlays(String plays) {
    return '$plays.';
  }

  @override
  String statsTopArtistLead(String plays, int more, String artist) {
    return '$plays, $more lebih banyak dari $artist.';
  }

  @override
  String statsTopArtistTie(String plays, String artist) {
    return '$plays, sama banyak dengan $artist.';
  }

  @override
  String get statsChooseCard => 'Pilih kartu';

  @override
  String statsCardOf(int number, int count) {
    return 'Kartu $number dari $count';
  }

  @override
  String get statsListeningEmptyTitle => 'Paling sering diputar, artis teratas, waktu per minggu';

  @override
  String get statsListeningEmptyText => 'Mulai dihitung sejak pemutaran pertamamu.';

  @override
  String get statsLoadError => 'Tidak bisa memuat statistik dengarmu';

  @override
  String get statsYourLibrary => 'Koleksimu';

  @override
  String statsSongsOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'lagu di ponsel ini');
    return '$_temp0';
  }

  @override
  String get statsVocalsTitle => 'Vokal dan instrumental';

  @override
  String get statsWithVocals => 'dengan vokal';

  @override
  String get statsInstrumental => 'instrumental';

  @override
  String statsVocalsSplit(int vocals, int instrumental) {
    return '$vocals dengan vokal, $instrumental instrumental';
  }

  @override
  String get statsSoFar => 'Sejauh ini';

  @override
  String get statsTopStyles => 'Gaya teratas';

  @override
  String get statsMoods => 'Suasana';

  @override
  String get statsTopLanguages => 'Bahasa nyanyian teratas';

  @override
  String get statsNoneAnalysed => 'Belum ada lagu yang dianalisis.';

  @override
  String get statsNoneDetected => 'Tidak ada yang terdeteksi di lagumu.';

  @override
  String searchShowingResultsFor(String words) {
    return 'Menampilkan hasil untuk $words';
  }

  @override
  String get searchGroupLyrics => 'Lirik';

  @override
  String get searchLyricsSearching => 'Mencari lirik…';

  @override
  String get searchLyricsNone => 'Tidak ada lirik di ponsel ini yang cocok';

  @override
  String searchLyricLine(String line) {
    return '“$line”';
  }

  @override
  String searchLyricSongAndTime(String title, String time) {
    return '$title · $time';
  }

  @override
  String get nowPlayingShowLyrics => 'Tampilkan lirik';

  @override
  String get nowPlayingShowCover => 'Tampilkan sampul';

  @override
  String get nowPlayingLyrics => 'Lirik';

  @override
  String get lyricsKaraoke => 'Karaoke';

  @override
  String get lyricsTranslation => 'Terjemahan';

  @override
  String get lyricsNone => 'Tidak ada lirik untuk lagu ini';

  @override
  String get lyricsOnlineNote =>
      'Mencari lirik di LRCLIB saat lagu tidak punya lirik. Ini satu-satunya fitur yang memakai internet.';

  @override
  String get lyricsTurnOnOnline => 'Nyalakan lirik online';

  @override
  String get lyricsOnlineOnSnack =>
      'Lirik online aktif. Hanya pencarian lirik yang memakai internet.';

  @override
  String get lyricsSearchesNote => 'Mencari di LRCLIB berdasarkan judul, artis, album, dan durasi.';

  @override
  String get lyricsFindOnline => 'Cari lirik online';

  @override
  String get lyricsSearching => 'Mencari di LRCLIB…';

  @override
  String get lyricsNotOnLrclib => 'LRCLIB tidak punya lirik untuk lagu ini';

  @override
  String get lyricsInstrumentalOnLrclib => 'LRCLIB mencantumkan lagu ini sebagai instrumental';

  @override
  String get lyricsSearchAgain => 'Cari lagi';

  @override
  String get lyricsNoInternet => 'Tidak ada koneksi internet. Pencarian lirik membutuhkannya';

  @override
  String get lyricsUnreachable => 'Tidak bisa menghubungi LRCLIB. Coba lagi nanti';

  @override
  String get lyricsTryAgain => 'Coba lagi';

  @override
  String get lyricsFromLrclib => 'Lirik dari LRCLIB';

  @override
  String get lyricsFromLrclibUntimed => 'Lirik dari LRCLIB · tanpa penanda waktu';

  @override
  String get lyricsWrong => 'Lirik salah';

  @override
  String get lyricsRemoved => 'Lirik dihapus';

  @override
  String lyricsInstrumentalGap(String time) {
    return 'Instrumental, $time';
  }

  @override
  String get settingsGroupLyrics => 'Lirik';

  @override
  String get settingsLyricsOnline => 'Cari lirik online';

  @override
  String get settingsLyricsOnlineOff => 'Mati';

  @override
  String get settingsLyricsTranslation => 'Tampilkan terjemahan';

  @override
  String get settingsLyricsTranslationSubtitle =>
      'Baris kedua di bawah tiap baris lirik, jika file lirik menyediakannya';

  @override
  String get settingsLyricsKaraoke => 'Karaoke (kata demi kata)';

  @override
  String get settingsLyricsKaraokeSubtitle =>
      'Menyorot tiap kata saat dinyanyikan, jika file lirik punya waktu per kata';

  @override
  String get settingsLyricsFiles => 'Baca file lirik';

  @override
  String get settingsLyricsFilesSubtitle =>
      'Pilih folder musikmu sekali agar file .lrc di samping lagumu bisa dibaca';

  @override
  String get settingsCreditLrclib => 'Lirik dari LRCLIB';

  @override
  String get settingsCreditLrclibText => 'Hanya jika “Cari lirik online” aktif';

  @override
  String get effectsTitle => 'EQ & FX';

  @override
  String get effectsSettingsSubtitle => 'Ekualiser, efek, dan headphone';

  @override
  String effectsEqualizerSummary(String preset, String output) {
    return '$preset · $output';
  }

  @override
  String effectsPresetWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String get effectsBarTitle => 'Efek';

  @override
  String get effectsOff => 'Mati';

  @override
  String get effectsAllOff => 'Mati. Kamu mendengar aslinya.';

  @override
  String effectsCountOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count efek aktif');
    return '$_temp0';
  }

  @override
  String get effectsHint =>
      'Ketuk ubin untuk menyalakan. Geser ke samping untuk mengatur kadarnya.';

  @override
  String get effectsYourSounds => 'Suaramu';

  @override
  String get effectsEditSounds => 'Edit';

  @override
  String get effectsEditSoundsDone => 'Selesai';

  @override
  String effectsChangedSound(String sound) {
    return '$sound, diubah';
  }

  @override
  String get effectsSave => 'Simpan';

  @override
  String get effectsSaveLabel => 'Simpan sebagai suaramu sendiri';

  @override
  String effectsSavedLabel(String sound) {
    return 'Disimpan sebagai $sound';
  }

  @override
  String get effectsSaveSound => 'Simpan suara';

  @override
  String get effectsCopySound => 'Salin suara';

  @override
  String get effectsCopy => 'Salin';

  @override
  String effectsCopyLabel(String sound) {
    return 'Salin $sound sebagai suaramu sendiri';
  }

  @override
  String effectsCopyTitle(String sound) {
    return 'Salin “$sound”';
  }

  @override
  String get effectsSaveChangesTitle => 'Simpan perubahanmu';

  @override
  String get effectsSaveNewTitle => 'Simpan sebagai suaramu sendiri';

  @override
  String effectsCopyNote(String sound) {
    return '“$sound” tetap seperti adanya. Salinannya bisa kamu ubah, ganti nama, atau hapus.';
  }

  @override
  String effectsSaveNewNote(String sound) {
    return '“$sound” tetap seperti adanya. Perubahanmu menjadi suara baru.';
  }

  @override
  String get effectsAddSound => 'Tambah suaramu sendiri';

  @override
  String get effectsMakeSoundTitle => 'Buat suaramu sendiri';

  @override
  String get effectsMakeSoundNote =>
      'Atur kecepatan, tinggi nada, atau efek di bawah. Yang kamu atur tampil di sini, siap disimpan.';

  @override
  String get effectsNothingYet => 'Belum ada';

  @override
  String get effectsNothingSet => 'Atur kecepatan, tinggi nada, atau efek dulu.';

  @override
  String effectsSaveInto(String sound) {
    return 'Simpan ke “$sound”';
  }

  @override
  String effectsSaveIntoHint(String sound) {
    return 'Mengganti isi “$sound” sebelumnya.';
  }

  @override
  String get effectsSaveAsNew => 'Simpan sebagai suara baru';

  @override
  String effectsSaveAsNewHint(String sound) {
    return '“$sound” tetap seperti sebelumnya.';
  }

  @override
  String get effectsSoundName => 'Nama';

  @override
  String effectsNameCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get effectsNameEmpty => 'Ketik nama dulu.';

  @override
  String effectsNameTaken(String sound) {
    return 'Kamu sudah punya suara bernama “$sound”.';
  }

  @override
  String effectsNameReadyMade(String sound) {
    return '“$sound” adalah suara siap pakai. Pilih nama lain.';
  }

  @override
  String effectsNameLongest(int most) {
    return 'Nama maksimal $most karakter.';
  }

  @override
  String get effectsMySound => 'Suaraku';

  @override
  String effectsMyCopy(String sound) {
    return '$sound-ku';
  }

  @override
  String effectsNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get effectsInThisSound => 'Dalam suara ini';

  @override
  String get effectsKnobOn => 'aktif';

  @override
  String get effectsKnobOff => 'mati';

  @override
  String get effectsEqualizerNotSaved =>
      'Ekualiser tidak disimpan. Tiap output punya pengaturannya sendiri.';

  @override
  String get effectsCancel => 'Batal';

  @override
  String get effectsSaveCopy => 'Simpan salinan';

  @override
  String effectsSoundSaved(String sound) {
    return '“$sound” disimpan';
  }

  @override
  String effectsChangesSaved(String sound) {
    return 'Perubahanmu disimpan ke “$sound”';
  }

  @override
  String effectsChangesCleared(String sound) {
    return 'Perubahan pada “$sound” dihapus';
  }

  @override
  String get effectsOwnCleared => 'Efekmu dihapus';

  @override
  String get effectsRename => 'Ganti nama';

  @override
  String effectsRenameLabel(String sound) {
    return 'Ganti nama “$sound”';
  }

  @override
  String effectsDeleteLabel(String sound) {
    return 'Hapus “$sound”';
  }

  @override
  String effectsSoundRenamed(String sound) {
    return 'Nama diubah menjadi “$sound”';
  }

  @override
  String effectsSoundDeleted(String sound) {
    return '“$sound” dihapus';
  }

  @override
  String effectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count efek');
    return '$_temp0';
  }

  @override
  String get effectsReadyMade => 'Siap pakai';

  @override
  String get effectsSlowedReverb => 'Slowed + reverb';

  @override
  String get effectsSingAlong => 'Ikut bernyanyi';

  @override
  String get effectsNightcore => 'Nightcore';

  @override
  String get effectsVaporwave => 'Vaporwave';

  @override
  String get effectsOldRadio => 'Radio lawas';

  @override
  String get effectsDreamy => 'Dreamy';

  @override
  String get effectsCathedral => 'Katedral';

  @override
  String effectsSpeedOn(String speed) {
    return 'Kecepatan $speed';
  }

  @override
  String effectsPitchOn(String pitch) {
    return 'Tinggi nada $pitch';
  }

  @override
  String effectsOwnSpeedPlaying(String speed) {
    return 'Diputar dengan kecepatanmu sendiri $speed. Geser penggeser agar jadi bagian suara.';
  }

  @override
  String effectsOwnPitchPlaying(String pitch) {
    return 'Diputar dengan tinggi nadamu sendiri $pitch. Geser penggeser agar jadi bagian suara.';
  }

  @override
  String effectsOwnSpeedPitchPlaying(String speed, String pitch) {
    return 'Diputar dengan kecepatanmu sendiri $speed dan tinggi nada $pitch. Geser penggeser agar jadi bagian suara.';
  }

  @override
  String get effectsSetSpeedFirst => 'Atur kecepatan dulu.';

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
  String get effectsLowerVocals => 'Kecilkan vokal';

  @override
  String get effectsStereoWidth => 'Lebar stereo';

  @override
  String get effectsCompressor => 'Kompresor';

  @override
  String get effectsEightD => '8D';

  @override
  String get effectsFilter => 'Filter';

  @override
  String get effectsPhaser => 'Phaser';

  @override
  String get effectsRoomLabel => 'Jenis ruangan';

  @override
  String get effectsSmallRoom => 'Ruang kecil';

  @override
  String get effectsStage => 'Panggung';

  @override
  String get effectsHall => 'Aula';

  @override
  String effectsPercent(int amount) {
    return '$amount%';
  }

  @override
  String effectsWider(int amount) {
    return '$amount% lebih lebar';
  }

  @override
  String effectsNarrower(int amount) {
    return '$amount% lebih sempit';
  }

  @override
  String get effectsOriginalWidth => 'Asli';

  @override
  String get effectsTileOnHint => 'menyalakan';

  @override
  String get effectsTileOffHint => 'mematikan';

  @override
  String effectsOwnSettings(String amount) {
    return '$amount, pengaturan sendiri';
  }

  @override
  String get effectsMono =>
      'Lagu ini mono. Lebar stereo tidak mengubahnya, dan Kecilkan vokal hanya sedikit berpengaruh.';

  @override
  String get effectsStay =>
      'Efek tetap aktif untuk semua lagu dan semua output sampai kamu matikan.';

  @override
  String get effectsBadge => 'FX';

  @override
  String effectsBadgeLabel(String names) {
    return 'Efek aktif: $names. Buka efek';
  }

  @override
  String effectsSettingsOf(String effect) {
    return 'Pengaturan $effect';
  }

  @override
  String effectsSettingsChanged(String effect) {
    return 'Pengaturan $effect, diubah';
  }

  @override
  String get effectsStandardSound => 'Suara standar';

  @override
  String get effectsReverbSettingsNote =>
      'Ruang kecil, Panggung, dan Aula punya pengaturan awal masing-masing.';

  @override
  String effectsSetBy(String sound) {
    return 'Diatur oleh $sound.';
  }

  @override
  String get effectsLofiSettingsNote => 'Kadar di ubin menggeser semua ini sekaligus.';

  @override
  String get effectsDecay => 'Decay';

  @override
  String get effectsDecayHint =>
      'Berapa lama reverb memudar, sehingga ruang terdengar lebih kecil atau lebih besar.';

  @override
  String get effectsPreDelay => 'Pre-delay';

  @override
  String get effectsPreDelayHint => 'Menunda awal reverb, sehingga suara asli tetap lebih jelas.';

  @override
  String get effectsHighCut => 'High cut';

  @override
  String get effectsSize => 'Ukuran';

  @override
  String get effectsTime => 'Waktu';

  @override
  String get effectsTimeHint => 'Jarak antar gema, dalam ketukan, mengikuti BPM lagu.';

  @override
  String get effectsFeedback => 'Feedback';

  @override
  String get effectsPingPong => 'Ping-pong';

  @override
  String get effectsPingPongHint => 'Gema bergantian antara kiri dan kanan.';

  @override
  String get effectsTone => 'Warna nada';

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
  String get effectsCrackle => 'Derak piringan hitam';

  @override
  String get effectsCrackleHint => 'Menambah bunyi klik dan letupan acak.';

  @override
  String get effectsLowPassHint =>
      'Memotong frekuensi tinggi, sehingga terdengar lebih gelap dan teredam.';

  @override
  String get effectsWowFlutterHint => 'Menggoyang tinggi nada, sehingga nada agak melenceng.';

  @override
  String get effectsDriveHint =>
      'Menambah distorsi harmonik, sehingga terdengar lebih hangat dan kasar.';

  @override
  String get effectsHissHint => 'Menambah desis frekuensi tinggi yang stabil di bawah musik.';

  @override
  String get effectsHighCutHint => 'Memotong frekuensi tinggi pada reverb.';

  @override
  String get effectsSizeHint => 'Mengatur ukuran ruang, sehingga pantulan makin berjauhan.';

  @override
  String get effectsFeedbackHint => 'Memasukkan lagi tiap gema, sehingga pengulangannya bertambah.';

  @override
  String get effectsToneHint => 'Menyaring gema, dari gelap sampai cerah.';

  @override
  String get effectsChorusRateHint => 'Kecepatan modulasi tinggi nada.';

  @override
  String get effectsChorusDepthHint =>
      'Besar modulasi tinggi nada, sehingga salinannya makin sumbang.';

  @override
  String get effectsFlangerRateHint => 'Kecepatan sapuan.';

  @override
  String get effectsFlangerDepthHint => 'Jangkauan sapuan.';

  @override
  String get effectsFlangerFeedbackHint =>
      'Memasukkan lagi sapuan, sehingga makin berdenging metalik.';

  @override
  String get effectsCutHint => 'Seberapa banyak bagian tengah diturunkan, dalam dB.';

  @override
  String get effectsHiss => 'Desis pita';

  @override
  String get effectsBand => 'Pita';

  @override
  String get effectsBandHint =>
      'Rentang frekuensi yang dipotong dari tengah. Sempit menyisakan lebih banyak instrumen; lebar membuang lebih banyak vokal.';

  @override
  String get effectsBandNarrow => 'Sempit';

  @override
  String get effectsBandNormal => 'Normal';

  @override
  String get effectsBandWide => 'Lebar';

  @override
  String get effectsCut => 'Potongan';

  @override
  String get effectsMonoBass => 'Bass mono';

  @override
  String get effectsMonoBassHint =>
      'Menjaga frekuensi di bawah ini tetap mono, sehingga bass tetap padat.';

  @override
  String get effectsThreshold => 'Threshold';

  @override
  String get effectsThresholdHint =>
      'Level batas untuk menurunkan bagian keras, jadi threshold lebih rendah meratakan lebih banyak bagian lagu.';

  @override
  String get effectsRatio => 'Ratio';

  @override
  String get effectsRatioHint =>
      'Seberapa kuat bagian keras diturunkan. Pada 4:1, 4 dB di atas threshold keluar sebagai 1 dB.';

  @override
  String effectsRatioValue(String value) {
    return '$value:1';
  }

  @override
  String get effectsAttack => 'Attack';

  @override
  String get effectsAttackHint =>
      'Seberapa cepat suara keras diturunkan, jadi attack lebih lambat meloloskan pukulan drum.';

  @override
  String get effectsRelease => 'Release';

  @override
  String get effectsReleaseHint => 'Seberapa cepat dilepas setelah suara keras.';

  @override
  String get effectsCompressorSettingsNote =>
      'Kadar di ubin mencampurnya dengan suara asli. Make-up gain otomatis, jadi kenyaringannya kira-kira tetap.';

  @override
  String get effectsEightDRateHint =>
      'Kecepatan putaran mengelilingi kepalamu. Pada 0,1 Hz, satu putaran butuh 10 detik.';

  @override
  String get effectsEightDSync => 'Ikuti ketukan';

  @override
  String get effectsEightDSyncHint =>
      'Membulatkan Rate, sehingga tiap putaran berlangsung pas sejumlah birama lagu.';

  @override
  String get effectsEightDSettingsNote =>
      'Kadar di ubin mengatur seberapa jauh suara bergerak mengelilingi kepalamu. Paling pas dengan headphone.';

  @override
  String get effectsFilterType => 'Jenis';

  @override
  String get effectsFilterTypeHint =>
      'Low-pass memotong nada tinggi, high-pass memotong nada rendah, band-pass hanya menyisakan bagian tengah.';

  @override
  String get effectsHighPass => 'High-pass';

  @override
  String get effectsBandPass => 'Band-pass';

  @override
  String get effectsResonance => 'Resonance';

  @override
  String get effectsResonanceHint =>
      'Memperkuat frekuensi di titik potong, sehingga filter terdengar lebih tajam.';

  @override
  String get effectsFilterSettingsNote =>
      'Kadar di ubin menggeser titik potong: makin besar makin banyak yang dipotong.';

  @override
  String effectsAbove(String frequency) {
    return 'Di atas $frequency';
  }

  @override
  String effectsFrequencyRange(String low, String high) {
    return '$low–$high';
  }

  @override
  String get effectsPhaserRateHint => 'Kecepatan sapuan.';

  @override
  String get effectsPhaserDepthHint => 'Jangkauan sapuan.';

  @override
  String get effectsPhaserFeedbackHint =>
      'Memasukkan lagi sapuan, sehingga pusarannya makin berdenging.';

  @override
  String get effectsStages => 'Tahap';

  @override
  String get effectsStagesHint =>
      'Jumlah cekungan dalam sapuan, jadi tahap lebih banyak memberi pusaran lebih dalam.';

  @override
  String get effectsBeatQuarter => '¼ ketukan';

  @override
  String get effectsBeatHalf => '½ ketukan';

  @override
  String get effectsBeatThreeQuarters => '¾ ketukan';

  @override
  String get effectsBeatOne => '1 ketukan';

  @override
  String effectsSeconds(String value) {
    return '$value dtk';
  }

  @override
  String effectsMilliseconds(String value) {
    return '$value ms';
  }

  @override
  String effectsBelow(String frequency) {
    return 'Di bawah $frequency';
  }

  @override
  String get effectsNone => 'Tidak ada';

  @override
  String get effectsEndDark => 'Gelap';

  @override
  String get effectsEndBright => 'Cerah';

  @override
  String get effectsEndSmall => 'Kecil';

  @override
  String get effectsEndBig => 'Besar';

  @override
  String get effectsEndOneEcho => 'Satu gema';

  @override
  String get effectsEndManyEchoes => 'Banyak gema';

  @override
  String get effectsEndSlow => 'Lambat';

  @override
  String get effectsEndFast => 'Cepat';

  @override
  String get effectsEndLight => 'Ringan';

  @override
  String get effectsEndDeep => 'Dalam';

  @override
  String get effectsEndSoft => 'Lembut';

  @override
  String get effectsEndMetallic => 'Metalik';

  @override
  String get effectsEndClear => 'Jernih';

  @override
  String get effectsEndDull => 'Teredam';

  @override
  String get effectsEndSteady => 'Stabil';

  @override
  String get effectsEndWobbly => 'Goyang';

  @override
  String get effectsEndClean => 'Bersih';

  @override
  String get effectsEndWarm => 'Hangat';

  @override
  String get effectsEndALot => 'Banyak';

  @override
  String get effectsEndGentle => 'Lembut';

  @override
  String get effectsEndHard => 'Keras';

  @override
  String get effectsEndSmooth => 'Halus';

  @override
  String get effectsEndRinging => 'Berdenging';

  @override
  String get effectsEndSharp => 'Tajam';

  @override
  String get soundTitle => 'Ekualiser';

  @override
  String soundPlayingOn(String output) {
    return 'Diputar di: $output';
  }

  @override
  String get soundOutputPhone => 'Speaker ponsel';

  @override
  String get soundOutputWired => 'Berkabel';

  @override
  String get soundOutputUsb => 'USB';

  @override
  String get soundOutputsLabel => 'Output yang diedit';

  @override
  String get soundChipPlayingNow => 'Sedang dipakai';

  @override
  String get soundChipNotPlaying => 'Memakai pengaturannya sendiri saat tersambung';

  @override
  String get soundChipOptions => 'Tampilkan opsi';

  @override
  String get soundNoteApplies => 'Perubahan langsung berlaku.';

  @override
  String soundNoteNewDevice(String output) {
    return '$output baru di sini, jadi mulai dari rata. Perubahan langsung berlaku.';
  }

  @override
  String soundNoteNotConnected(String output) {
    return '$output tidak tersambung. Pengaturannya sendiri dipakai saat tersambung.';
  }

  @override
  String soundNoteNotConnectedBluetooth(String output) {
    return '$output (Bluetooth) tidak tersambung. Pengaturannya sendiri dipakai saat tersambung.';
  }

  @override
  String get soundViewLabel => 'Tampilan ekualiser';

  @override
  String get soundViewSimple => 'Sederhana';

  @override
  String get soundViewAdvanced => 'Lanjutan';

  @override
  String get soundEqualizer => 'Ekualiser';

  @override
  String soundEqOn(String preset) {
    return 'Aktif · $preset';
  }

  @override
  String soundEqOnWithAutoEq(String preset) {
    return 'Aktif · $preset + AutoEq';
  }

  @override
  String get soundEqOff => 'Mati · suara diputar apa adanya';

  @override
  String get soundPresetsLabel => 'Preset';

  @override
  String get soundPresetFlat => 'Rata';

  @override
  String get soundPresetBass => 'Penguat bass';

  @override
  String get soundPresetVocal => 'Vokal';

  @override
  String get soundPresetTreble => 'Penguat treble';

  @override
  String get soundPresetClassical => 'Klasik';

  @override
  String get soundPresetNight => 'Larut malam';

  @override
  String get soundPresetCustom => 'Khusus';

  @override
  String soundPresetReplacedCustom(String preset) {
    return '$preset menggantikan titik Khusus-mu.';
  }

  @override
  String get soundSourceResponse => 'Respons';

  @override
  String soundSourceParametric(int count, int max) {
    return 'Parametrik · $count dari $max titik';
  }

  @override
  String soundAutoEqChip(String model, String source) {
    return 'AutoEq · $model ($source)';
  }

  @override
  String get soundAutoEqRemove => 'Hapus';

  @override
  String get soundBass => 'Bass';

  @override
  String get soundTreble => 'Treble';

  @override
  String get soundPreamp => 'Preamp';

  @override
  String get soundPreampAuto => 'Otomatis';

  @override
  String soundDbValue(String value) {
    return '$value dB';
  }

  @override
  String get soundPreampCaption =>
      'Preamp menurunkan seluruh suara agar penguatan punya ruang. Otomatis mengaturnya untukmu.';

  @override
  String soundPointHint(int max) {
    return 'Ketuk grafik untuk menambah titik (maks. $max). Seret titik untuk memindahkannya. Cubit untuk melebarkan atau menyempitkan.';
  }

  @override
  String soundPointSummary(String frequency, String gain, String q) {
    return '$frequency · $gain · Q $q';
  }

  @override
  String soundPointLabel(int number, String summary) {
    return 'Titik $number: $summary';
  }

  @override
  String soundRemovePoint(int number) {
    return 'Hapus titik $number';
  }

  @override
  String get soundWidth => 'Lebar (Q)';

  @override
  String get soundWidthWide => 'Lebar';

  @override
  String get soundWidthNarrow => 'Sempit';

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
  String get soundDistortsAbove => 'Pecah di atas sini';

  @override
  String get soundHeadroom => 'Headroom';

  @override
  String soundPointTooltip(String frequency, String gain) {
    return '$frequency · $gain';
  }

  @override
  String soundPinchWider(String q) {
    return 'Q $q · lebih lebar';
  }

  @override
  String soundPinchNarrower(String q) {
    return 'Q $q · lebih sempit';
  }

  @override
  String get soundReleaseToRemove => 'Lepas untuk menghapus';

  @override
  String soundMaxPoints(int max) {
    return 'Maksimal $max titik. Hapus satu untuk menambah yang lain.';
  }

  @override
  String get soundPointRemoved => 'Titik dihapus';

  @override
  String get soundClipTitle => 'Sebagian lagu mungkin pecah.';

  @override
  String soundClipBody(String amount) {
    return 'Limiter akan menahan puncaknya, atau turunkan preamp $amount dB.';
  }

  @override
  String get soundLowerPreamp => 'Turunkan preamp';

  @override
  String soundPreampLowered(String value) {
    return 'Preamp diturunkan ke $value dB';
  }

  @override
  String get soundFindHeadphones => 'Cari headphone-mu';

  @override
  String get soundFindHeadphonesSubtitle =>
      'AutoEq mengoreksi suara modelmu. Berfungsi tanpa internet.';

  @override
  String get soundAutoEqSpeakerNote => 'Hanya untuk headphone, bukan speaker ponsel.';

  @override
  String get soundHeadphoneCorrection => 'Koreksi headphone';

  @override
  String get soundCorrectionRemoved => 'Koreksi headphone dihapus';

  @override
  String soundAutoEqOn(String output, String model) {
    return 'AutoEq aktif untuk $output: $model';
  }

  @override
  String get soundLevelling => 'Penyetaraan kenyaringan';

  @override
  String get soundLevellingSubtitle => 'Lagu pelan dan keras diputar dengan volume serupa';

  @override
  String get soundTarget => 'Target';

  @override
  String get soundTargetLabel => 'Target kenyaringan';

  @override
  String get soundTargetQuiet => 'Pelan';

  @override
  String get soundTargetNormal => 'Normal';

  @override
  String get soundTargetLoud => 'Keras';

  @override
  String get soundTargetCaption =>
      'LUFS adalah satuan seberapa nyaring rata-rata sebuah lagu terdengar.';

  @override
  String get soundSoftening => 'Lembutkan bagian keras';

  @override
  String get soundSofteningSubtitle => 'Juga meratakan bagian keras di dalam satu lagu';

  @override
  String get soundFooter => 'Perubahan disimpan terpisah untuk tiap output.';

  @override
  String get soundResetOutput => 'Atur ulang output ini';

  @override
  String soundResetDone(String output) {
    return '$output kembali ke suara awalnya';
  }

  @override
  String get soundForgetHint => 'Tekan lama perangkat Bluetooth untuk melupakannya.';

  @override
  String get soundForgetDevice => 'Lupakan perangkat ini';

  @override
  String soundForgot(String output) {
    return '$output dan pengaturan suaranya dilupakan';
  }

  @override
  String soundForgetRefused(String output) {
    return '$output sedang dipakai, jadi tidak bisa dilupakan.';
  }

  @override
  String soundNewDevice(String output) {
    return '$output tersambung. Mulai dari rata, dengan pengaturannya sendiri.';
  }

  @override
  String get soundCopySettings => 'Salin pengaturan';

  @override
  String soundCopyTitle(String output) {
    return 'Salin pengaturan ke $output';
  }

  @override
  String get soundCopySubtitle =>
      'Ekualiser, koreksi headphone, dan penyetaraan kenyaringan. Bisa kamu ubah setelahnya.';

  @override
  String get soundCopyEqOff => 'Ekualiser mati';

  @override
  String soundCopyWithAutoEq(String preset) {
    return '$preset + AutoEq';
  }

  @override
  String soundCopyWithLevelling(String sound, String target) {
    return '$sound · Penyetaraan $target';
  }

  @override
  String soundCopied(String from, String to) {
    return 'Pengaturan $from disalin ke $to';
  }

  @override
  String get soundSettingsLevelling => 'Penyetaraan kenyaringan';

  @override
  String get soundSettingsLevellingSubtitle => 'Lagu pelan dan keras diputar dengan volume serupa';

  @override
  String get soundSettingsGroup => 'Suara';

  @override
  String autoEqSubtitle(String output) {
    return 'Mengoreksi suara headphone-mu untuk $output. Pengukuran dari proyek AutoEq.';
  }

  @override
  String get autoEqSearchHint => 'Model headphone, mis. HD 600';

  @override
  String get autoEqSearchLabel => 'Cari model headphone';

  @override
  String get autoEqPopular => 'Model populer';

  @override
  String get autoEqResults => 'Hasil';

  @override
  String autoEqRowSubtitle(String fit, String source, int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count filter');
    return '$fit · diukur oleh $source · $_temp0';
  }

  @override
  String get autoEqFitOverEar => 'Over-ear';

  @override
  String get autoEqFitInEar => 'In-ear';

  @override
  String get autoEqFitEarbud => 'Earbud';

  @override
  String get autoEqApplied => 'Aktif';

  @override
  String autoEqNoMatch(String query) {
    return 'Tidak ada headphone yang cocok dengan “$query”';
  }

  @override
  String get autoEqNoMatchHint => 'Periksa ejaan, atau cari mereknya.';

  @override
  String autoEqShowingFirst(int count) {
    return 'Menampilkan $count pertama. Ketik lagi untuk mempersempit daftar.';
  }

  @override
  String get autoEqLoading => 'Memuat model headphone';

  @override
  String get autoEqLoadFailed => 'Tidak bisa memuat daftar headphone';

  @override
  String get autoEqCredit =>
      'AutoEq oleh Jaakko Pasanen (lisensi MIT). Pengukuran oleh oratory1990, crinacle, dan pengulas lain.';

  @override
  String get playlistImportMenu => 'Impor playlist';

  @override
  String playlistImportedTitle(String name) {
    return '“$name” diimpor';
  }

  @override
  String playlistImportSummaryMissing(int found, int total, int missing) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total lagu');
    String _temp1 = intl.Intl.pluralLogic(missing, locale: localeName, other: '$missing lagu');
    return '$found dari $_temp0 ditemukan. $_temp1 tidak ada di ponsel ini.';
  }

  @override
  String playlistImportSummaryAllFound(int found, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total lagu');
    String _temp1 = intl.Intl.pluralLogic(total, locale: localeName, other: 'Semuanya');
    return '$found dari $_temp0 ditemukan. $_temp1 ada di ponsel ini.';
  }

  @override
  String playlistImportNameClash(String baseName, String name) {
    return 'Kamu sudah punya playlist bernama “$baseName”, jadi yang ini “$name”.';
  }

  @override
  String get playlistImportRename => 'Ganti nama';

  @override
  String get playlistImportMissingHeader => 'Tidak ada di ponsel ini';

  @override
  String playlistImportMissingNoteMade(int missing) {
    String _temp0 = intl.Intl.pluralLogic(
      missing,
      locale: localeName,
      other: 'Lagu itu tidak dimasukkan ke playlist. Salin lagunya',
    );
    return '$_temp0 ke folder Music, lalu impor filenya lagi.';
  }

  @override
  String playlistImportMissingNoteNothing(int missing) {
    String _temp0 = intl.Intl.pluralLogic(missing, locale: localeName, other: 'lagu itu');
    return 'Salin $_temp0 ke folder Music, lalu impor filenya lagi.';
  }

  @override
  String get playlistImportNothingTitle => 'Tidak ada yang diimpor';

  @override
  String playlistImportNothingSummary(int total, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Tidak satu pun dari $total lagu di “$name” ada di ponsel ini.',
    );
    return '$_temp0';
  }

  @override
  String playlistImportUnreadableTitle(String fileName) {
    return 'Tidak bisa membaca “$fileName”';
  }

  @override
  String get playlistImportUnreadableSummary =>
      'File mungkin rusak atau kosong. Tidak ada playlist yang dibuat.';

  @override
  String get playlistImportDone => 'Selesai';

  @override
  String get playlistImportOpen => 'Buka playlist';

  @override
  String get playlistImportOk => 'Oke';

  @override
  String playlistImportNumberedName(String name, int number) {
    return '$name $number';
  }

  @override
  String get playlistImportFallbackName => 'Playlist';

  @override
  String get playlistImportFailed => 'Tidak bisa mengimpor playlist.';

  @override
  String get playlistImportTryAgain => 'Coba lagi';

  @override
  String get backupSettingsGroup => 'Cadangan';

  @override
  String get backupSettingsRowTitle => 'Cadangkan playlist dan setelan';

  @override
  String get backupSettingsRowSubtitle => 'Ke folder yang bisa kamu lihat';

  @override
  String get backupSettingsRowFailed => 'Pencadangan terakhir gagal. Ketuk untuk memperbaiki.';

  @override
  String get backupRestoreRowTitle => 'Pulihkan dari cadangan';

  @override
  String get backupPageTitle => 'Cadangan';

  @override
  String get backupStatusSafeTitle => 'Playlist dan setelanmu sudah dicadangkan';

  @override
  String get backupStatusOffTitle => 'Cadangan otomatis mati';

  @override
  String backupStatusLastBody(String when, String folder) {
    return 'Cadangan terakhir: $when. File ada di “$folder”, bisa dilihat dengan pengelola file apa pun.';
  }

  @override
  String get backupStatusNoneTitle => 'Belum ada cadangan';

  @override
  String get backupStatusNoneAutoBody =>
      'Aplikasi membuat yang pertama sendiri begitu kamu punya playlist, favorit, atau rating.';

  @override
  String get backupStatusNoneNoFolderBody =>
      'Pilih folder di ponsel ini dulu. Cadanganmu disimpan di sana.';

  @override
  String get backupStatusNoneOffBody =>
      'Cadangan otomatis mati. Buat sekarang agar playlist dan setelanmu aman.';

  @override
  String get backupStatusFailedTitle => 'Pencadangan terakhir gagal';

  @override
  String backupStatusFailedBody(String folder) {
    return 'Tidak bisa mencadangkan. Aplikasi tidak bisa menyimpan ke “$folder”. Mungkin foldernya dihapus, atau kartu SD dicabut. Playlist dan setelanmu di ponsel ini aman.';
  }

  @override
  String get backupChooseFolder => 'Pilih folder';

  @override
  String get backupTryAgain => 'Coba lagi';

  @override
  String get backupNow => 'Cadangkan sekarang';

  @override
  String get backupNowBusy => 'Mencadangkan…';

  @override
  String get backupAutoHeader => 'Cadangan otomatis';

  @override
  String get backupAutoSwitch => 'Cadangkan otomatis';

  @override
  String backupAutoDailySubtitle(int count) {
    return 'Sekali sehari, juga saat aplikasi ditutup. $count cadangan terakhir disimpan.';
  }

  @override
  String backupAutoWeeklySubtitle(int count) {
    return 'Sekali seminggu, juga saat aplikasi ditutup. $count cadangan terakhir disimpan.';
  }

  @override
  String get backupAutoOffSubtitle => 'Mati. Pakai “Cadangkan sekarang” untuk membuatnya.';

  @override
  String get backupAutoNoFolderSubtitle => 'Dimulai saat kamu memilih folder';

  @override
  String get backupAutoOffNoFolderSubtitle => 'Mati';

  @override
  String get backupHowOften => 'Seberapa sering';

  @override
  String get backupEveryDay => 'Tiap hari';

  @override
  String get backupEveryWeek => 'Tiap minggu';

  @override
  String get backupFolderSubtitle => 'Folder cadangan';

  @override
  String get backupFolderCantSave => 'Tidak bisa menyimpan di sini';

  @override
  String get backupFolderNone => 'Belum ada folder yang dipilih';

  @override
  String get backupFolderChange => 'Ubah';

  @override
  String get backupFolderChoose => 'Pilih';

  @override
  String get backupHoldsHeader => 'Isi cadangan';

  @override
  String get backupHoldsPlaylists => 'Playlist';

  @override
  String get backupHoldsFavourites => 'Favorit';

  @override
  String get backupHoldsRatings => 'Rating';

  @override
  String get backupHoldsTagFixes => 'Perbaikan tag';

  @override
  String get backupHoldsAnalysis => 'Analisis lagu';

  @override
  String backupAnalysisSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0';
  }

  @override
  String get backupAnalysisNone => 'Belum ada';

  @override
  String get backupAnalysisAddedNote => 'Ditambahkan ke lagu yang belum dianalisis di ponsel ini';

  @override
  String get backupAnalysisSomeNote =>
      'Sisanya sudah dianalisis, berubah, atau tidak ada di ponsel ini';

  @override
  String get backupAnalysisZeroNote =>
      'Lagunya sudah dianalisis, berubah, atau tidak ada di ponsel ini';

  @override
  String get backupHoldsChords => 'Chord';

  @override
  String backupChordsSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0';
  }

  @override
  String get backupChordsNone => 'Belum ada';

  @override
  String get backupChordsAddedNote => 'Ditambahkan ke lagu yang belum punya chord di ponsel ini';

  @override
  String get backupChordsSomeNote =>
      'Sisanya sudah punya chord di ponsel ini, atau tidak ada di ponsel';

  @override
  String get backupChordsZeroNote =>
      'Lagu-lagu ini sudah punya chord di ponsel ini, atau tidak ada di ponsel';

  @override
  String get backupHoldsSettings => 'Setelan';

  @override
  String get backupHoldsAll => 'Semua';

  @override
  String get backupHoldsSounds => 'Suaramu';

  @override
  String get backupHoldsSoundsNote => 'Suara buatanmu di EQ & FX';

  @override
  String backupSoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suara',
      zero: 'Tidak ada',
    );
    return '$_temp0';
  }

  @override
  String get backupHoldsProgressions => 'Progresi chord-mu';

  @override
  String backupProgressionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count progresi',
      zero: 'Tidak ada',
    );
    return '$_temp0';
  }

  @override
  String get backupMusicNotCopied => 'File musikmu tidak disalin. File tetap di tempatnya.';

  @override
  String backupBeforeRestoreTitle(String when) {
    return '$when · Sebelum pemulihan';
  }

  @override
  String get backupRecentHeader => 'Cadangan terbaru';

  @override
  String backupRecentNone(String fileName) {
    return 'Cadangan tampil di sini, dengan nama seperti $fileName.';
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
    return 'Hari ini, $time';
  }

  @override
  String backupWhenYesterday(String time) {
    return 'Kemarin, $time';
  }

  @override
  String backupWhenDay(String date, String time) {
    return '$date, $time';
  }

  @override
  String backupWhenTodayInSentence(String time) {
    return 'hari ini, $time';
  }

  @override
  String backupWhenYesterdayInSentence(String time) {
    return 'kemarin, $time';
  }

  @override
  String get backupOpenRestoreSubtitle => 'Pilih cadangan dan lihat isinya dulu';

  @override
  String backupSavedSnack(String folder, String fileName) {
    return 'Dicadangkan ke $folder/$fileName';
  }

  @override
  String get backupNothingToSaveSnack =>
      'Belum ada yang bisa dicadangkan. Buat playlist, tambah favorit, atau beri rating lagu dulu.';

  @override
  String get backupUnchangedSnack =>
      'Tidak ada perubahan sejak cadangan terakhir, jadi file baru tidak diperlukan.';

  @override
  String backupFailedSnack(String folder) {
    return 'Tidak bisa mencadangkan. Aplikasi tidak bisa menyimpan ke “$folder”.';
  }

  @override
  String backupFolderShownSnack(String folder) {
    return 'Menampilkan cadangan di $folder';
  }

  @override
  String backupFolderChangedSnack(String folder) {
    return 'Cadangan baru disimpan ke “$folder”. Yang lama tetap di tempatnya.';
  }

  @override
  String backupFolderPickedSnack(String folder) {
    return 'Cadangan disimpan ke “$folder”';
  }

  @override
  String get backupRestoreIntro => 'Pilih cadangan. Kamu melihat isinya sebelum ada yang berubah.';

  @override
  String backupRestoreInFolder(String folder) {
    return 'Di $folder';
  }

  @override
  String get backupChooseFile => 'Pilih file cadangan…';

  @override
  String get backupChooseFileSubtitle => 'Dari folder lain, atau cadangan dari ponsel lamamu';

  @override
  String backupRestoreNoneTitle(String folder) {
    return 'Tidak ada cadangan di $folder';
  }

  @override
  String get backupRestoreNoneBody =>
      'Cadangan dari ponsel lamamu mungkin ada di folder lain, seperti Download.';

  @override
  String get backupRestoreNoFolderTitle => 'Belum ada folder cadangan yang dipilih';

  @override
  String get backupRestoreNoFolderBody =>
      'Pilih folder tempat cadanganmu, atau satu file cadangan.';

  @override
  String backupRestoreListFailed(String folder) {
    return 'Aplikasi tidak bisa membuka $folder';
  }

  @override
  String get backupChangeFolder => 'Ubah folder';

  @override
  String get backupRestoreListFailedBody => 'Pilih file cadangan saja.';

  @override
  String get backupRestoreConfirmTitle => 'Pulihkan cadangan ini?';

  @override
  String backupRestoreFileLine(String when, String fileName) {
    return '$when · $fileName';
  }

  @override
  String get backupRestoreWarningStrong =>
      'Ini mengganti playlist, favorit, rating, perbaikan tag, dan setelanmu saat ini.';

  @override
  String get backupRestoreWarningStrongWithSounds =>
      'Ini mengganti playlist, favorit, rating, perbaikan tag, setelan, dan suara buatanmu di EQ & FX saat ini.';

  @override
  String get backupRestoreWarningStrongWithProgressions =>
      'Ini mengganti playlist, favorit, rating, perbaikan tag, setelan, suara buatanmu di EQ & FX, dan progresi chord-mu saat ini.';

  @override
  String get backupRestoreWarningRest =>
      'File musikmu tidak disentuh. Aplikasi mencadangkan kondisi sekarang dulu, jadi kamu bisa kembali.';

  @override
  String get backupCancel => 'Batal';

  @override
  String get backupRestoreAction => 'Pulihkan';

  @override
  String get backupRestoring => 'Memulihkan…';

  @override
  String get backupWrongNotBackupTitle => 'Ini bukan cadangan dari aplikasi ini';

  @override
  String backupWrongNotBackupBody(String fileName) {
    return '“$fileName” tidak berisi playlist atau setelan yang bisa dibaca aplikasi ini.';
  }

  @override
  String get backupWrongDamagedTitle => 'Cadangan ini rusak';

  @override
  String backupWrongDamagedBody(String fileName) {
    return '“$fileName” tidak bisa dibuka. Mungkin terpotong saat disalin.';
  }

  @override
  String get backupWrongNewerTitle => 'Cadangan ini dari versi aplikasi yang lebih baru';

  @override
  String backupWrongNewerBody(String fileName) {
    return 'Perbarui aplikasi, lalu coba “$fileName” lagi.';
  }

  @override
  String get backupNothingChangedTitle => 'Tidak ada yang diubah';

  @override
  String get backupNothingChangedBody =>
      'Playlist, favorit, rating, catatan, perbaikan tag, setelan, suara buatanmu di EQ & FX, dan progresi chord-mu tetap seperti semula.';

  @override
  String get backupChooseAnother => 'Pilih yang lain';

  @override
  String get backupOk => 'Oke';

  @override
  String backupOpenFailedSnack(String fileName) {
    return 'Tidak bisa membuka $fileName. Coba lagi.';
  }

  @override
  String get backupRestoreFailedSnack => 'Tidak bisa memulihkan. Tidak ada yang diubah.';

  @override
  String get backupDoneTitle => 'Cadangan dipulihkan';

  @override
  String backupDoneFrom(String when, String fileName) {
    return 'Dari $when · $fileName';
  }

  @override
  String get backupDoneWhatCameBack => 'Yang sudah kembali';

  @override
  String get backupDoneMusicNotTouched => 'File musikmu tidak disentuh.';

  @override
  String get backupDoneFoldersNotInBackup =>
      'Pilihan folder musikmu tidak ada di cadangan. Kamu bisa memeriksanya di Setelan › Folder musik.';

  @override
  String get backupUndoRestore => 'Urungkan pemulihan';

  @override
  String get backupDone => 'Selesai';

  @override
  String get backupUndoFailedSnack => 'Tidak bisa mengurungkan pemulihan';

  @override
  String get backupUndoneSnack => 'Kembali seperti sebelum pemulihan';

  @override
  String get backupUndoneAnalysisStaysSnack => 'Kembali seperti semula. Analisis lagu tetap ada.';

  @override
  String get backupUndoneAnalysisAndChordsStaySnack =>
      'Kembali seperti semula. Analisis lagu dan chord tetap ada.';

  @override
  String get backupUndoneChordsStaySnack => 'Kembali seperti semula. Chord tetap ada.';

  @override
  String get backupMissingHeader => 'Tidak ada di ponsel ini';

  @override
  String backupMissingSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu di cadangan tidak ada di ponsel ini. Yang terkait dengannya dilewati:',
    );
    return '$_temp0';
  }

  @override
  String get backupMissingPlaylistSongs => 'Lagu di playlist';

  @override
  String get backupMissingPlays => 'Pemutaran';

  @override
  String backupMissingSong(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String backupMissingShowAll(int count) {
    return 'Tampilkan semua $count';
  }

  @override
  String get tagEditorMenuItem => 'Edit tag';

  @override
  String get tagEditorEditAlbum => 'Edit tag';

  @override
  String tagEditorEditAlbumLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Edit tag untuk semua $count lagu',
      one: 'Edit tag lagu ini',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorTitleOne => 'Edit tag';

  @override
  String tagEditorTitleMany(int count) {
    return 'Edit $count lagu';
  }

  @override
  String get tagEditorSave => 'Simpan';

  @override
  String tagEditorSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0';
  }

  @override
  String get tagEditorPickedSongs => 'Lagu pilihan';

  @override
  String tagEditorShowAllSongs(int count) {
    return 'Tampilkan semua $count lagu';
  }

  @override
  String get tagEditorShowFewer => 'Tampilkan lebih sedikit';

  @override
  String get tagEditorBackupNoteTitle => 'Cadangan disimpan';

  @override
  String tagEditorBackupNoteBody(String folder) {
    return 'Sebelum file diubah, tag lama disalin ke “$folder”. Kamu juga bisa mengurungkan tepat setelah menyimpan.';
  }

  @override
  String get tagEditorBackupNoteNoFolder =>
      'Sebelum file diubah, tag lama disalin ke folder cadanganmu. Kamu memilih foldernya saat menyimpan. Kamu juga bisa mengurungkan tepat setelah menyimpan.';

  @override
  String get tagEditorTagsHeader => 'Tag';

  @override
  String get tagEditorFieldTitle => 'Judul';

  @override
  String get tagEditorFieldArtist => 'Artis';

  @override
  String get tagEditorFieldAlbum => 'Album';

  @override
  String get tagEditorFieldAlbumArtist => 'Artis album';

  @override
  String get tagEditorFieldGenre => 'Genre';

  @override
  String get tagEditorFieldYear => 'Tahun';

  @override
  String get tagEditorFieldTrackNumber => 'Nomor trek';

  @override
  String get tagEditorChanged => 'Diubah';

  @override
  String tagEditorRevert(String field) {
    return 'Urungkan perubahan $field';
  }

  @override
  String tagEditorWas(String value) {
    return 'Sebelumnya: “$value”';
  }

  @override
  String tagEditorForAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Untuk semua $count lagu',
      two: 'Untuk kedua lagu',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixed(String values, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Berbeda di tiap lagu: $values. Ketik untuk menyamakan semua $count.',
      two: 'Berbeda di tiap lagu: $values. Ketik untuk menyamakan keduanya.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorMixedMore(String shown, int count) {
    return '$shown dan $count lagi';
  }

  @override
  String tagEditorQuoted(String value) {
    return '“$value”';
  }

  @override
  String get tagEditorEmptyValue => '(kosong)';

  @override
  String tagEditorMixedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tiap lagu tetap dengan judulnya. Ketik hanya jika ingin menyamakan semua $count.',
      two: 'Tiap lagu tetap dengan judulnya. Ketik hanya jika ingin menyamakan keduanya.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepDifferent => 'Biarkan nilai berbeda';

  @override
  String get tagEditorNoYear => 'Tanpa tahun';

  @override
  String get tagEditorNoTrackNumber => 'Tanpa nomor trek';

  @override
  String get tagEditorTrackKeepsOwn => 'Tiap lagu tetap dengan nomornya';

  @override
  String tagEditorTrackNow(String values) {
    return 'Sekarang: $values.';
  }

  @override
  String tagEditorTrackNowSomeWithout(String values, int count) {
    return 'Sekarang: $values ($count tanpa nomor).';
  }

  @override
  String get tagEditorTrackAlone => 'Untuk mengubah nomor trek, edit lagunya satu per satu.';

  @override
  String get tagEditorEmpty => 'Kosong';

  @override
  String get tagEditorYearError => 'Ketik tahun dengan 4 angka, mis. 2016';

  @override
  String get tagEditorTrackNumberError => 'Ketik nomor trek, mis. 3 atau 3/12';

  @override
  String tagEditorRemoveJunk(String part) {
    return 'Hapus “$part” dari judul?';
  }

  @override
  String get tagEditorRemove => 'Hapus';

  @override
  String tagEditorSplitArtistsAsk(int count) {
    return 'Sepertinya ada $count artis. Pisahkan agar masing-masing punya halaman artis sendiri?';
  }

  @override
  String tagEditorSplitGenresAsk(int count) {
    return 'Sepertinya ada $count genre. Pisahkan?';
  }

  @override
  String get tagEditorSplitArtistsNote =>
      'Hanya saran: sebagian nama memuat koma, & atau /, seperti AC/DC atau Earth, Wind & Fire.';

  @override
  String get tagEditorSplitGenresNote =>
      'Hanya saran: sebagian genre memuat / atau &, seperti R&B atau Drum & Bass.';

  @override
  String tagEditorSplitIntoArtists(int count) {
    return 'Pisahkan jadi $count artis';
  }

  @override
  String get tagEditorSplit => 'Pisahkan';

  @override
  String tagEditorSplitEachArtistsAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu punya lebih dari satu artis dalam satu nama, seperti “$example”.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorSplitEachGenresAsk(int count, String example) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu punya lebih dari satu genre dalam satu nama, seperti “$example”.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorSplitEach => 'Pisahkan masing-masing';

  @override
  String tagEditorWillSplitArtists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Artis di $count lagu akan dipisahkan.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorWillSplitGenres(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Genre di $count lagu akan dipisahkan.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorDontSplit => 'Jangan pisahkan';

  @override
  String tagEditorArtistsLabel(int count) {
    return 'Artis · $count';
  }

  @override
  String tagEditorGenresLabel(int count) {
    return 'Genre · $count';
  }

  @override
  String tagEditorSavedAsArtists(int count) {
    return 'Disimpan sebagai $count artis terpisah di file.';
  }

  @override
  String tagEditorSavedAsGenres(int count) {
    return 'Disimpan sebagai $count genre terpisah di file.';
  }

  @override
  String get tagEditorJoin => 'Gabungkan jadi satu nama';

  @override
  String get tagEditorAiNote =>
      'Tag AI (gaya, suasana, instrumen, bahasa) tidak diedit di sini. Ketuk salah satunya di Sedang diputar › Info lagu dan pakai “Salah?”.';

  @override
  String get tagEditorDiscardTitle => 'Buang perubahanmu?';

  @override
  String tagEditorDiscardBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Perubahan pada $count lagu tidak disimpan. File tetap seperti adanya.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorKeepEditing => 'Lanjut mengedit';

  @override
  String get tagEditorDiscard => 'Buang';

  @override
  String tagEditorConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Simpan perubahan ke $count file?',
    );
    return '$_temp0';
  }

  @override
  String tagEditorAlreadyMatch(String what, int count) {
    return '$what · $count sudah sama';
  }

  @override
  String tagEditorPickedSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu pilihan');
    return '$_temp0';
  }

  @override
  String tagEditorLineLabel(String field, String songs) {
    return '$field · $songs';
  }

  @override
  String tagEditorSplitInto(int count, String names) {
    return 'Pisahkan jadi $count: $names';
  }

  @override
  String tagEditorJoinedBack(String name) {
    return 'Digabung lagi jadi satu nama: $name';
  }

  @override
  String get tagEditorSplitSeparateArtists => 'Dipisahkan jadi artis terpisah';

  @override
  String get tagEditorSplitSeparateGenres => 'Dipisahkan jadi genre terpisah';

  @override
  String get tagEditorRemoved => 'Dihapus';

  @override
  String get tagEditorBackedUpFirst => 'Tag lama dicadangkan dulu';

  @override
  String tagEditorBackedUpTo(String path) {
    return 'Ke $path. Perbaikan tag AI-mu tidak berubah.';
  }

  @override
  String get tagEditorCancel => 'Batal';

  @override
  String tagEditorSaveFiles(int count) {
    return 'Simpan $count file';
  }

  @override
  String get tagEditorSaving => 'Menyimpan…';

  @override
  String tagEditorSavingProgress(int done, int total) {
    return 'Menyimpan $done dari $total file…';
  }

  @override
  String get tagEditorSavedOne => 'Disimpan. Tag lama sudah dicadangkan.';

  @override
  String tagEditorSavedMany(int count) {
    return '$count file disimpan. Tag lama sudah dicadangkan.';
  }

  @override
  String get tagEditorUndoneOne => 'Diurungkan. File kembali punya tag lamanya.';

  @override
  String tagEditorUndoneMany(int count) {
    return 'Diurungkan. $count file kembali punya tag lamanya.';
  }

  @override
  String tagEditorUndonePartly(int left, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'Diurungkan pada $done dari $total file. Sisanya tetap dengan tag baru.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorUndoFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tidak bisa diurungkan. File tetap dengan tag barunya.',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultTitle(int saved, int total) {
    String _temp0 = intl.Intl.pluralLogic(total, locale: localeName, other: '$total lagu');
    return '$saved dari $_temp0 disimpan';
  }

  @override
  String tagEditorResultSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tidak bisa diubah, jadi dibiarkan seperti semula.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorNothingChangedTitle => 'Tidak ada lagu yang diubah';

  @override
  String tagEditorNothingChangedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tidak satu pun dari $count lagu bisa diubah. Semuanya dibiarkan seperti semula.',
      one: 'Lagu ini tidak bisa diubah, jadi dibiarkan seperti semula.',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCouldntChangeHeader => 'Tidak bisa diubah';

  @override
  String tagEditorResultBackupTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tag lama $count lagu yang disimpan sudah dicadangkan',
    );
    return '$_temp0';
  }

  @override
  String tagEditorResultBackupBody(String path) {
    return 'Ke $path. Urungkan akan mengembalikannya.';
  }

  @override
  String get tagEditorOk => 'Oke';

  @override
  String get tagEditorNoFolderTitle => 'Pilih folder cadangan dulu';

  @override
  String get tagEditorNoFolderBody =>
      'Tag lama disalin ke sana sebelum file diubah, jadi kamu bisa mengembalikannya.';

  @override
  String get tagEditorFolderFailedTitle => 'Tidak bisa mencadangkan tag lama';

  @override
  String get tagEditorFolderFailedBody =>
      'Tidak ada yang diubah. Folder cadangan tidak bisa dipakai. Pilih folder lain, lalu simpan lagi.';

  @override
  String get tagEditorChooseFolder => 'Pilih folder';

  @override
  String tagEditorProblemFileType(String type) {
    return 'File $type. Aplikasi tidak bisa menulis tag ke jenis file ini.';
  }

  @override
  String get tagEditorProblemStorage =>
      'Ada di kartu SD, yang mungkin tidak boleh diubah aplikasi ini.';

  @override
  String get tagEditorProblemAndroidTooOld =>
      'Ponsel ini memakai Android 10 atau lebih lama. Aplikasi bisa mengubah file mulai Android 11.';

  @override
  String get tagEditorProblemSpace =>
      'Ruang kosong di ponsel tidak cukup untuk mengubah file ini dengan aman.';

  @override
  String get tagEditorProblemAccess => 'Kamu tidak mengizinkan aplikasi mengubah file ini.';

  @override
  String get tagEditorProblemNotFound => 'File sudah tidak ada. Mungkin dipindahkan atau dihapus.';

  @override
  String get tagEditorProblemRead => 'Tag file tidak bisa dibaca.';

  @override
  String get tagEditorProblemWrite => 'Gagal menulis tag baru.';

  @override
  String get tagEditorProblemVerify => 'Tag baru tidak terbaca seperti seharusnya.';

  @override
  String tagEditorProblemRestore(String path) {
    return 'Penulisan gagal, dan file lama tidak bisa dikembalikan. Lagu lama ada di $path.';
  }

  @override
  String get tagEditorProblemRestoreKept =>
      'Penulisan gagal, dan file lama tidak bisa dikembalikan. Aplikasi menyimpan lagu lama dan akan meminta untuk mengembalikannya saat dibuka lagi.';

  @override
  String get tagEditorProblemBrokenEarlier =>
      'Aplikasi tertutup saat menyimpan lagu ini, dan lagunya belum dikembalikan.';

  @override
  String get tagEditorFieldLyrics => 'Lirik';

  @override
  String get tagEditorLyricsHeader => 'Lirik';

  @override
  String get tagEditorNoLyrics => 'Belum ada lirik. Ketik atau tempel di sini.';

  @override
  String get tagEditorKeepEachLyrics => 'Biarkan lirik tiap lagu';

  @override
  String get tagEditorLyricsHelp => 'Teks biasa, disimpan di dalam file musik.';

  @override
  String get tagEditorLyricsFileWins =>
      'Disimpan di dalam file musik. Suzu menampilkan file .lrc lagu ini, bukan teks ini.';

  @override
  String get tagEditorTimedLyricsWin =>
      'Disimpan di dalam file musik. Suzu menampilkan lirik berpenanda waktu lagu ini, bukan teks ini.';

  @override
  String tagEditorLyricsMixed(int count, int total) {
    return '$count dari $total lagu punya lirik. Ketik untuk menggantinya di semua $total.';
  }

  @override
  String tagEditorNewLyrics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lirik baru, $count baris',
    );
    return '$_temp0';
  }

  @override
  String get tagEditorCoverHeader => 'Sampul';

  @override
  String get tagEditorFieldCover => 'Sampul';

  @override
  String get tagEditorCoverInFile => 'Sampul di file';

  @override
  String get tagEditorCoverInFileBody => 'Gambar yang tersimpan di dalam lagu';

  @override
  String get tagEditorNoCoverInFile => 'Tidak ada sampul di file';

  @override
  String get tagEditorNoCoverInFileBody => 'Aplikasi menampilkan sampul bawaan';

  @override
  String get tagEditorKeepEachCover => 'Biarkan sampul tiap lagu';

  @override
  String tagEditorCoverCount(int count, int total) {
    return '$count dari $total lagu punya sampul';
  }

  @override
  String get tagEditorChooseImage => 'Pilih gambar…';

  @override
  String get tagEditorChooseImageBody => 'Dari fotomu';

  @override
  String get tagEditorImagePicked => 'Dipilih dari fotomu';

  @override
  String get tagEditorRemoveCover => 'Hapus sampul';

  @override
  String get tagEditorRemoveCoverBody => 'Sampul bawaan yang akan tampil';

  @override
  String get tagEditorNewCover => 'Gambar baru';

  @override
  String get tagEditorCoverRemoved => 'Dihapus. Sampul bawaan yang tampil.';

  @override
  String get trimSongMenu => 'Potong lagu';

  @override
  String get trimSongTitle => 'Potong lagu';

  @override
  String get trimSongSave => 'Simpan';

  @override
  String trimSongFacts(String artist, String length, String type) {
    return '$artist · $length · $type';
  }

  @override
  String get trimSongHint =>
      'Seret kedua pegangan untuk memilih bagian yang disimpan. Cubit untuk memperbesar.';

  @override
  String get trimSongReading => 'Membaca lagu…';

  @override
  String get trimSongWaveformFailed => 'Tidak bisa membaca suara lagu ini.';

  @override
  String get trimSongWaveformFailedBody =>
      'File mungkin rusak. Lagunya tetap diputar seperti sebelumnya.';

  @override
  String get trimSongTryAgain => 'Coba lagi';

  @override
  String trimSongUnsupported(String type) {
    return 'Pemotongan belum tersedia untuk file $type.';
  }

  @override
  String trimSongUnsupportedFile(String type) {
    return 'File $type ini tidak bisa dipotong.';
  }

  @override
  String get trimSongUnsupportedBody =>
      'Sebagian besar lagu MP3, WAV, M4A, FLAC, OGG, dan Opus bisa dipotong.';

  @override
  String get trimSongAndroidTooOld => 'Memotong lagu butuh Android 11 atau lebih baru.';

  @override
  String trimSongAndroidTooOldBody(String version) {
    return 'Ponsel ini memakai Android $version. Lagunya tetap diputar seperti sebelumnya.';
  }

  @override
  String get trimSongStartHandle => 'Awal bagian yang disimpan';

  @override
  String get trimSongEndHandle => 'Akhir bagian yang disimpan';

  @override
  String trimSongStartValue(String time) {
    return 'Awal $time';
  }

  @override
  String trimSongEndValue(String time) {
    return 'Akhir $time';
  }

  @override
  String get trimSongPlayFromView => 'Putar dari tengah bagian yang terlihat';

  @override
  String trimSongKeptEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString detik',
    );
    return 'Geser bagian yang disimpan $_temp0 lebih awal';
  }

  @override
  String trimSongKeptLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString detik',
    );
    return 'Geser bagian yang disimpan $_temp0 lebih akhir';
  }

  @override
  String get trimSongZoomOut => 'Perkecil';

  @override
  String get trimSongZoomIn => 'Perbesar';

  @override
  String get trimSongInView => 'Bagian lagu yang terlihat';

  @override
  String trimSongRange(String start, String end) {
    return '$start sampai $end';
  }

  @override
  String get trimSongStart => 'Awal';

  @override
  String get trimSongEnd => 'Akhir';

  @override
  String get trimSongNewLength => 'Durasi baru';

  @override
  String trimSongOldLength(String length) {
    return 'tadinya $length';
  }

  @override
  String get trimSongPlay => 'Putar';

  @override
  String trimSongPlayLast(int seconds) {
    return 'Putar $seconds dtk terakhir';
  }

  @override
  String get trimSongStop => 'Berhenti';

  @override
  String get trimSongTapTip => 'Ketuk di dalam bagian yang disimpan untuk memutar dari sana.';

  @override
  String get trimSongFineTune => 'Atur halus';

  @override
  String trimSongStepBack(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '−$secondsString dtk';
  }

  @override
  String trimSongStepForward(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    return '+$secondsString dtk';
  }

  @override
  String trimSongStartEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString detik',
    );
    return 'Geser awal $_temp0 lebih awal';
  }

  @override
  String trimSongStartLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString detik',
    );
    return 'Geser awal $_temp0 lebih akhir';
  }

  @override
  String trimSongEndEarlier(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString detik',
    );
    return 'Geser akhir $_temp0 lebih awal';
  }

  @override
  String trimSongEndLater(num seconds) {
    final intl.NumberFormat secondsNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String secondsString = secondsNumberFormat.format(seconds);

    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$secondsString detik',
    );
    return 'Geser akhir $_temp0 lebih akhir';
  }

  @override
  String trimSongConfirmTitle(String title, String length) {
    return 'Potong “$title” jadi $length?';
  }

  @override
  String get trimSongConfirmBody => 'Bagian yang dipotong dihapus dari file selamanya.';

  @override
  String get trimSongKeeps => 'Disimpan';

  @override
  String get trimSongLength => 'Durasi';

  @override
  String trimSongLengthChange(String oldLength, String newLength) {
    return '$oldLength → $newLength';
  }

  @override
  String get trimSongCancel => 'Batal';

  @override
  String get trimSongConfirmCut => 'Potong dan simpan';

  @override
  String get trimSongTrimming => 'Memotong…';

  @override
  String trimSongDone(String title, String oldLength, String newLength) {
    return '“$title” dipotong · $oldLength → $newLength';
  }

  @override
  String trimSongFailed(String title) {
    return 'Tidak bisa memotong “$title”.';
  }

  @override
  String get trimSongFileUnchanged => 'File tidak diubah.';

  @override
  String get trimSongNoSpace =>
      'Ruang kosong di ponsel tidak cukup untuk memotong lagu ini dengan aman.';

  @override
  String trimSongRestoreFailed(String path) {
    return 'Penulisan gagal, dan file lama tidak bisa dikembalikan. Lagu lama ada di $path.';
  }

  @override
  String get trimSongRestoreKept =>
      'Penulisan gagal, dan file lama tidak bisa dikembalikan. Aplikasi menyimpan lagu lama dan akan meminta untuk mengembalikannya saat dibuka lagi.';

  @override
  String get trimSongBrokenEarlier =>
      'Aplikasi tertutup saat menyimpan lagu ini, dan lagunya belum dikembalikan.';

  @override
  String songRescueTitle(String title) {
    return 'Aplikasi tertutup saat menyimpan “$title”';
  }

  @override
  String get songRescueBody =>
      'File lagunya terpotong. Aplikasi masih menyimpan lagu utuh seperti sebelumnya.';

  @override
  String get songRescuePutBack => 'Kembalikan lagu';

  @override
  String get songRescuePuttingBack => 'Mengembalikan…';

  @override
  String get songRescueNotNow => 'Jangan sekarang';

  @override
  String songRescueDone(String title) {
    return '“$title” kembali seperti sebelumnya';
  }

  @override
  String songRescueDoneOtherFile(String title, String path) {
    return '“$title” kembali seperti sebelumnya. File yang ada di tempatnya sekarang di $path.';
  }

  @override
  String songRescueFailedTitle(String title) {
    return 'Tidak bisa mengembalikan “$title”';
  }

  @override
  String songRescueSavedTitle(String title) {
    return '“$title” disimpan di folder lain';
  }

  @override
  String songRescueCopyAt(String path) {
    return 'Tidak bisa kembali ke tempat lamanya. Lagu utuhnya ada di $path.';
  }

  @override
  String get songRescueCopyKept =>
      'Aplikasi menyimpan lagu lama dan akan bertanya lagi saat dibuka berikutnya.';

  @override
  String songRescueOtherFileAt(String path) {
    return 'File yang ada di tempatnya sekarang di $path.';
  }

  @override
  String get songRescueOk => 'Oke';

  @override
  String get trimSongOk => 'Oke';

  @override
  String get whatsNewTitle => 'Yang baru';

  @override
  String whatsNewRowSubtitle(String version) {
    return 'Versi $version';
  }

  @override
  String get whatsNewPromiseTitle => 'Janji kami: tidak ada pembaruan yang menghapus fitur';

  @override
  String get whatsNewPromiseBody =>
      'Desain ulang besar selalu jadi pilihanmu, dan tata letakmu sekarang tetap sampai kamu beralih.';

  @override
  String whatsNewVersion(String version) {
    return 'Versi $version';
  }

  @override
  String get whatsNewFooter => 'Semua versi tercantum di sini, beserta perubahannya.';

  @override
  String get settingsGroupCar => 'Mobil dan Bluetooth';

  @override
  String get settingsBluetoothAutoPlay => 'Mulai memutar saat Bluetooth tersambung';

  @override
  String get batteryStillStopsTitle => 'Masih berhenti? Lihat langkahnya';

  @override
  String get batteryStillStopsSubtitle =>
      'Xiaomi dan sebagian ponsel lain punya penghemat baterai sendiri';

  @override
  String get deleteFromPhone => 'Hapus dari ponsel';

  @override
  String deleteConfirmTitleOne(String title) {
    return 'Hapus “$title”?';
  }

  @override
  String deleteConfirmTitleMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hapus $count lagu?',
      one: 'Hapus lagu ini?',
    );
    return '$_temp0';
  }

  @override
  String deleteConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lagu masuk ke sampah ponsel. Bisa kamu urungkan.',
    );
    return '$_temp0';
  }

  @override
  String get deleteConfirmCancel => 'Batal';

  @override
  String get deleteUndoDeleted => 'Dihapus';

  @override
  String deleteUndoQuotedTitle(String title) {
    return '“$title”';
  }

  @override
  String deleteUndoSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0';
  }

  @override
  String get deleteUndoInTrash => 'Di sampah selama 30 hari';

  @override
  String deleteUndoStrip(String title) {
    return '“$title” dihapus';
  }

  @override
  String deleteUndoButtonLabel(String what) {
    return 'Urungkan: kembalikan $what';
  }

  @override
  String deleteAnnounceOne(String title) {
    return '“$title” dipindahkan ke sampah ponsel. Tombol Urungkan tersedia.';
  }

  @override
  String deleteAnnounceMany(int count) {
    return '$count lagu dipindahkan ke sampah ponsel. Tombol Urungkan tersedia.';
  }

  @override
  String deleteUndoClosedAnnounce(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Urungkan ditutup. Lagunya tetap di sampah ponsel.',
    );
    return '$_temp0';
  }

  @override
  String deleteRestoredOne(String title) {
    return '“$title” dipulihkan';
  }

  @override
  String deleteRestoredMany(int count) {
    return '$count lagu dipulihkan';
  }

  @override
  String get deleteNeedsAndroid11 => 'Menghapus lagu butuh Android 11 atau lebih baru.';

  @override
  String selectionCount(int count) {
    return '$count dipilih';
  }

  @override
  String get selectionNone => 'Pilih lagu';

  @override
  String get selectionClose => 'Tutup pilihan';

  @override
  String get selectionSelectAll => 'Pilih semua';

  @override
  String selectionSelectAllLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pilih semua $count lagu di daftar ini',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeselectAll => 'Batalkan semua pilihan';

  @override
  String get selectionDeselectAllLabel => 'Batalkan pilihan semua lagu';

  @override
  String get selectionTopBarLabel => 'Lagu terpilih';

  @override
  String get selectionActionsLabel => 'Tindakan untuk lagu terpilih';

  @override
  String get selectionAddToPlaylist => 'Tambahkan ke playlist';

  @override
  String get selectionDelete => 'Hapus';

  @override
  String get selectionRemove => 'Keluarkan';

  @override
  String get selectionMore => 'Lainnya';

  @override
  String addManyTitle(int count) {
    return 'Tambah $count lagu ke…';
  }

  @override
  String addManyNamesTwo(String first, String second) {
    return '$first, $second';
  }

  @override
  String addManyNamesMore(String first, String second, int more) {
    return '$first, $second, dan $more lagi';
  }

  @override
  String addManyNewHint(int count) {
    return 'Beri nama, lalu $count lagu ini masuk pertama';
  }

  @override
  String addManyAllIn(int count) {
    return 'Semua $count sudah ada';
  }

  @override
  String addManySomeIn(int inCount, int count) {
    return '$inCount dari $count sudah ada';
  }

  @override
  String addManyAdded(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 ditambahkan ke $name';
  }

  @override
  String addManyAddedSomeIn(int count, String name, int already) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 ditambahkan ke $name · $already sudah ada';
  }

  @override
  String addManyNameSubtitle(int count) {
    return '$count lagu pilihanmu masuk pertama.';
  }

  @override
  String get addToPlaylistPick => 'Pilih playlist';

  @override
  String addToPlaylistAddTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count playlist');
    return 'Tambahkan ke $_temp0';
  }

  @override
  String addToPlaylistRemoveFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count playlist');
    return 'Keluarkan dari $_temp0';
  }

  @override
  String get addToPlaylistSaveChanges => 'Simpan perubahan';

  @override
  String addToPlaylistAdded(String where) {
    return 'Ditambahkan ke $where';
  }

  @override
  String addToPlaylistRemoved(String where) {
    return 'Dikeluarkan dari $where';
  }

  @override
  String addToPlaylistQuoted(String name) {
    return '“$name”';
  }

  @override
  String addToPlaylistTwo(String first, String second) {
    return '$first dan $second';
  }

  @override
  String addToPlaylistCount(int count) {
    return '$count playlist';
  }

  @override
  String playerSongFailedSkipped(String title) {
    return 'Tidak bisa memutar “$title”, jadi dilewati.';
  }

  @override
  String playerSongFailed(String title) {
    return 'Tidak bisa memutar “$title”.';
  }

  @override
  String get playerSongFailedNoTitleSkipped => 'Tidak bisa memutar sebuah lagu, jadi dilewati.';

  @override
  String get playerSongFailedNoTitle => 'Tidak bisa memutar lagu ini.';

  @override
  String get openedFileListName => 'File yang dibuka';

  @override
  String openedFileFailed(String name) {
    return 'Tidak bisa membuka “$name”.';
  }

  @override
  String get openedFileFailedNoName => 'Tidak bisa membuka file ini.';

  @override
  String get nowPlayingStyleUnsure => 'Belum pasti';

  @override
  String get lyricsWithChords => 'Dengan chord';

  @override
  String get chordsTitle => 'Chord';

  @override
  String get chordsAnalysingFast => 'Menganalisis lagu dengan chord Cepat…';

  @override
  String get chordsAnalysingDetailed => 'Menganalisis lagu dengan chord Terperinci…';

  @override
  String get chordsAnalysingText =>
      'Chord cepat butuh beberapa detik, atau beberapa menit untuk lagu yang sangat panjang. Hasilnya disimpan untuk lagu ini, jadi tidak perlu diulang. Kamu bisa terus mendengarkan.';

  @override
  String get chordsAnalysingDetailedText =>
      'Chord terperinci butuh waktu kira-kira sepanjang lagunya. Hasilnya disimpan untuk lagu ini, jadi tidak perlu diulang. Kamu bisa terus mendengarkan.';

  @override
  String chordsPercent(int percent) {
    return '$percent%';
  }

  @override
  String chordsPercentAndTime(int percent, String timeLeft) {
    return '$percent% · $timeLeft';
  }

  @override
  String get chordsStop => 'Berhenti';

  @override
  String get chordsUseFast => 'Pakai Cepat untuk lagu ini';

  @override
  String get chordsNotAnalysed => 'Lagu ini belum dianalisis';

  @override
  String get chordsAnalyse => 'Analisis lagu';

  @override
  String get chordsNone => 'Tidak ada chord yang terdeteksi';

  @override
  String get chordsNoneText => 'Ini bisa terjadi pada ucapan, drum, atau kebisingan.';

  @override
  String get chordsFailed => 'Tidak bisa menganalisis lagu ini';

  @override
  String get chordsAiNote => 'Dideteksi AI. Sebagian chord bisa salah.';

  @override
  String get chordsAiNoteShort => 'Dideteksi AI, bisa salah.';

  @override
  String get chordsGetDetailed => 'Ambil yang terperinci';

  @override
  String get chordsDetailedFailed => 'Chord terperinci gagal.';

  @override
  String get chordsDetailedWaiting => 'Chord terperinci menunggu lagu lain…';

  @override
  String chordsDetailedWorking(String progress) {
    return 'Chord terperinci… $progress';
  }

  @override
  String chordsFastWorking(String progress) {
    return 'Chord cepat… $progress';
  }

  @override
  String get chordsDetailedReady => 'Chord terperinci sudah siap';

  @override
  String get chordsShowDetailed => 'Tampilkan';

  @override
  String get chordsModelFast => 'Cepat';

  @override
  String get chordsModelFastText =>
      'Memakai model lebih kecil, ChordMini BTC. Chord dasar (M, m, 7, sus, aug, dim).';

  @override
  String get chordsModelDetailed => 'Terperinci';

  @override
  String get chordsModelDetailedText =>
      'Memakai model lebih besar, Tsumugi Chords. Mengenal lebih banyak jenis chord, seperti C/E, add, dan alt. Butuh beberapa menit per lagu.';

  @override
  String chordsModelChip(String model) {
    return 'Chord $model. Ubah untuk lagu ini';
  }

  @override
  String get chordsOfThisSong => 'Chord lagu ini';

  @override
  String get chordProgression => 'Progresi chord';

  @override
  String chordProgressionName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'axis': 'Progresi Axis',
      'fifties': 'Progresi 50-an',
      'komuro': 'Progresi Komuro',
      'turnaround': 'Turnaround',
      'circleOfFifths': 'Circle of fifths',
      'twoFiveOne': 'Two-five-one',
      'threeChords': 'Trik tiga chord',
      'royalRoad': 'Royal road',
      'justTheTwoOfUs': 'Progresi Just the Two of Us',
      'andalusian': 'Andalusian cadence',
      'canon': 'Canon Pachelbel',
      'mixolydian': 'Vamp Mixolydian',
      'twelveBarBlues': 'Blues 12 birama',
      'hopscotch': 'Progresi Hopscotch',
      'marioCadence': 'Mario cadence',
      'junjo': 'Progresi Junjo',
      'ragtime': 'Progresi Ragtime',
      'backdoor': 'Progresi Backdoor',
      'dameronTurnaround': 'Turnaround Tadd Dameron',
      'coltraneChanges': 'Coltrane changes',
      'minorTwoFiveOne': 'Two-five-one minor',
      'aeolianShuttle': 'Aeolian shuttle',
      'lament': 'Lament',
      'extendedPlagal': 'Progresi plagal diperluas',
      'minorBlues': 'Blues minor',
      'eightBarBlues': 'Blues 8 birama',
      'sixteenBarBlues': 'Blues 16 birama',
      'cityPopDescent': 'City pop descent',
      'stepwiseDescent': 'Stepwise descent',
      'plagalSigh': 'Plagal sigh',
      'creep': 'Progresi Creep',
      'lydianCadence': 'Lydian cadence',
      'chromaticDescent': 'Chromatic descent',
      'risingSun': 'Progresi Rising Sun',
      'folia': 'La Folia',
      'romanesca': 'Romanesca',
      'passamezzoAntico': 'Passamezzo antico',
      'neapolitanCadence': 'Neapolitan cadence',
      'tritoneTwoFiveOne': 'Substitusi tritonus',
      'tritoneTurnaround': 'Turnaround tritonus',
      'aTrain': 'Progresi A Train',
      'minorTurnaround': 'Turnaround minor',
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
    return 'Progresi chord: $numbers';
  }

  @override
  String get chordProgressionTwo => 'Dua loop berulang di lagu ini.';

  @override
  String chordProgressionDetectedWith(String model) {
    return 'Hanya terdeteksi di chord $model';
  }

  @override
  String get chordProgressionPlaying => 'Sedang dimainkan';

  @override
  String progressionPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tempat · ketuk salah satu untuk memutar',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesOfSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tempat · ketuk salah satu untuk memutar lagu ini',
    );
    return '$_temp0';
  }

  @override
  String progressionPlacesSpoken(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count tempat');
    return 'Tempat dimainkan di lagu, $_temp0';
  }

  @override
  String progressionPlayingFrom(String time) {
    return 'Diputar dari $time';
  }

  @override
  String progressionPlayFrom(String time) {
    return 'Putar dari $time';
  }

  @override
  String progressionPlaySongFrom(String time) {
    return 'Putar lagu ini dari $time';
  }

  @override
  String progressionPlayingSong(String title, String time) {
    return 'Memutar ‘$title’ dari $time';
  }

  @override
  String get chordProgressionNoName => 'Tanpa nama';

  @override
  String get progressionYours => 'Milikmu';

  @override
  String get progressionAll => 'Semua progresi chord';

  @override
  String chordProgressionText(String key, String note) {
    return 'Tiap angka adalah tingkat tangga nada $key, jadi 1 adalah $note.';
  }

  @override
  String chordProgressionInKey(String progression, String key) {
    return '$progression (di $key)';
  }

  @override
  String chordProgressionOtherKey(String key) {
    return 'Chord-nya lebih cocok dengan nada dasar ini daripada nada dasar lagu ($key).';
  }

  @override
  String get chordProgressionNone => 'Tidak ada chord berulang yang terdeteksi di lagu ini.';

  @override
  String get chordProgressionNotAnalysed =>
      'Chord lagu ini belum dianalisis. Progresi chord-nya tampil setelah dianalisis.';

  @override
  String get chordProgressionOpenChords => 'Buka Chord';

  @override
  String progressionSongsWithChords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hanya $count lagumu yang punya chord yang bisa cocok.',
    );
    return '$_temp0';
  }

  @override
  String progressionSongsWithChordsHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hanya $count lagu di sini yang punya chord yang bisa cocok.',
    );
    return '$_temp0';
  }

  @override
  String get progressionNoChords =>
      'Belum ada lagu yang punya chord. Putar lagu dan buka Chord di Sedang diputar. Setelah chord-nya siap, progresinya tampil di sini.';

  @override
  String get progressionNoChordsHere =>
      'Belum ada lagu di playlist ini yang punya chord. Putar lagu dan buka Chord di Sedang diputar. Setelah chord-nya siap, progresinya tampil di sini.';

  @override
  String progressionRuleSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hanya $count lagumu yang punya chord',
    );
    return 'Mis. 1-5-6-4 · Progresi Axis. $_temp0';
  }

  @override
  String get progressionNoChordsRule =>
      'Belum ada lagu yang punya chord. Putar lagu dan buka Chord di Sedang diputar. Setelah chord-nya siap, syarat ini bisa dipakai.';

  @override
  String progressionRuleHint(String songs) {
    return '$songs Tiap angka adalah tingkat tangga nada.';
  }

  @override
  String get progressionsAbout => 'Tentang progresi chord';

  @override
  String get progressionCommonLoop => 'Loop umum';

  @override
  String get progressionAddOwn => 'Tambah progresimu sendiri';

  @override
  String progressionEditOwn(String name) {
    return 'Edit $name';
  }

  @override
  String get progressionEditOwnAll => 'Tambah atau edit progresimu sendiri';

  @override
  String progressionNoneNamed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tidak ada progresi terkenal di $count lagu yang punya chord.',
    );
    return '$_temp0';
  }

  @override
  String get progressionWorkingOut =>
      'Suzu masih menghitung progresi chord lagumu, jadi sebentar lagi bisa lebih banyak lagu yang cocok.';

  @override
  String progressionFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Suzu tidak bisa menghitung progresi chord $_temp0, jadi mungkin ada lagu yang terlewat di sini. Akan dicoba lagi saat aplikasi dibuka berikutnya.';
  }

  @override
  String get progressionUnknownRule =>
      'Versi Suzu ini tidak mengenal progresi chord di syaratnya. Perbarui Suzu, atau pilih yang lain.';

  @override
  String get progressionDeletedRule =>
      'Semua progresi chord di syarat ini sudah dihapus, jadi tidak ada lagu yang cocok. Pilih yang lain.';

  @override
  String get progressionDeletedFilter =>
      'Semua progresi chord yang kamu pilih sudah dihapus, jadi tidak ada lagu yang cocok.';

  @override
  String get progressionDeleted => 'Progresi yang dihapus';

  @override
  String progressionMajorStep(String step) {
    return 'mayor $step';
  }

  @override
  String progressionMinorStep(String step) {
    return 'minor $step';
  }

  @override
  String get progressionUnknown => 'Progresi tidak dikenal';

  @override
  String chordsWorkingOnSong(String progress) {
    return 'Memproses lagu ini… $progress';
  }

  @override
  String get chordsWaitingForSong => 'Menunggu lagu lain…';

  @override
  String get chordsModelFailed => 'Gagal. Ketuk untuk coba lagi.';

  @override
  String get chordsForEverySong => 'Untuk semua lagu';

  @override
  String get chordsDetail => 'Rincian chord';

  @override
  String get allChordsTitle => 'Analisis chord semua lagu';

  @override
  String allChordsWithout(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu tanpa chord',
    );
    return '$_temp0';
  }

  @override
  String get allChordsNoSongs => 'Belum ada lagu di koleksimu';

  @override
  String get allChordsRunning => 'Menganalisis chord semua lagu';

  @override
  String allChordsProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done dari $total lagu',
    );
    return '$_temp0';
  }

  @override
  String allChordsTimeLeft(String time) {
    return 'sekitar $time lagi';
  }

  @override
  String get allChordsTimeLeftUnderAMinute => 'kurang dari semenit lagi';

  @override
  String get allChordsAfterAnalysis => 'Lanjut setelah analisis lagu';

  @override
  String get allChordsStop => 'Berhenti';

  @override
  String allChordsStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dihentikan. $count lagu sudah punya chord.',
      zero: 'Dihentikan. Belum ada lagu yang mendapat chord.',
    );
    return '$_temp0';
  }

  @override
  String allChordsReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Chord siap untuk $count lagu',
    );
    return '$_temp0';
  }

  @override
  String get allChordsEverySong => 'Semua lagu sudah punya chord.';

  @override
  String allChordsEverySongExcept(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Semua lagu sudah punya chord, kecuali $count lagu di atas $length.',
    );
    return '$_temp0';
  }

  @override
  String allChordsFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu tidak bisa dianalisis.',
    );
    return '$_temp0';
  }

  @override
  String allChordsMissing(int count, String model) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu belum punya chord $model.',
    );
    return '$_temp0';
  }

  @override
  String allChordsHaveThem(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu sudah punya.',
    );
    return '$_temp0';
  }

  @override
  String allChordsNoneMissing(String model) {
    return 'Tidak ada lagi lagu untuk dianalisis dengan $model.';
  }

  @override
  String allChordsFastText(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Chord dasar, seperti minor, seventh, dan sus4. Sekitar $seconds detik per lagu.',
    );
    return '$_temp0';
  }

  @override
  String get allChordsDetailedText =>
      'Lebih banyak jenis chord, seperti C/E dan add9. Butuh waktu kira-kira sepanjang tiap lagu.';

  @override
  String allChordsAllSongs(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Semua $count lagu: sekitar $time',
    );
    return '$_temp0';
  }

  @override
  String allChordsAllSongsUnderAMinute(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Semua $count lagu: kurang dari semenit',
    );
    return '$_temp0';
  }

  @override
  String allChordsMinutes(int minutes) {
    return '$minutes mnt';
  }

  @override
  String allChordsHours(int hours) {
    return '$hours j';
  }

  @override
  String allChordsHoursMinutes(int hours, int minutes) {
    return '$hours j $minutes mnt';
  }

  @override
  String get allChordsBattery => 'Memakai baterai dan berlanjut di latar belakang';

  @override
  String get allChordsBatteryText => 'Kamu bisa terus mendengarkan atau menutup aplikasi.';

  @override
  String get allChordsBatteryCharging =>
      'Hanya saat ponsel mengisi daya, sesuai pilihanmu. Kamu bisa terus mendengarkan atau menutup aplikasi.';

  @override
  String allChordsLeftOut(int count, String length) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu di atas $length dilewati',
    );
    return '$_temp0';
  }

  @override
  String allChordsLeftOutText(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Untuk menganalisis salah satunya, putar lagunya dan buka Chord.',
    );
    return '$_temp0';
  }

  @override
  String allChordsLengthHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours jam');
    return '$_temp0';
  }

  @override
  String allChordsLengthMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes menit');
    return '$_temp0';
  }

  @override
  String allChordsUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu tidak bisa dibaca dan dilewati',
    );
    return '$_temp0';
  }

  @override
  String get allChordsUnreadableText =>
      'Suzu tidak bisa mengetahui durasinya, atau aplikasi tertutup saat menganalisisnya.';

  @override
  String get allChordsCancel => 'Batal';

  @override
  String allChordsStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Analisis $count lagu',
      zero: 'Analisis',
    );
    return '$_temp0';
  }

  @override
  String get chordsNext => 'Berikutnya';

  @override
  String chordsInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'dalam $count ketukan');
    return '$_temp0';
  }

  @override
  String chordsInTime(String time) {
    return 'dalam $time';
  }

  @override
  String chordsNextInBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Berikutnya dalam $count ketukan',
    );
    return '$_temp0';
  }

  @override
  String chordsNextInTime(String time) {
    return 'Berikutnya dalam $time';
  }

  @override
  String chordsBeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count ketukan');
    return '$_temp0';
  }

  @override
  String get chordsSideBySide => 'Chord berjejer';

  @override
  String get chordsAllBeats => 'Semua chord, ketukan demi ketukan';

  @override
  String get chordsLast => 'Chord terakhir';

  @override
  String get chordsNoMore => 'Tidak ada chord lagi';

  @override
  String get chordsNoChord => 'Tanpa chord';

  @override
  String chordsSpokenPart(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'flat': 'mol',
      'sharp': 'kres',
      'major': 'mayor',
      'minor': 'minor',
      'dim': 'diminished',
      'aug': 'augmented',
      'sus': 'sus',
      'add': 'add',
      'over': 'di atas',
      'n2': 'dua',
      'n4': 'empat',
      'n5': 'lima',
      'n6': 'enam',
      'n7': 'tujuh',
      'n9': 'sembilan',
      'n11': 'sebelas',
      'n13': 'tiga belas',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String chordsSpokenNowAndNext(String now, String next) {
    return '$now. Berikutnya: $next';
  }

  @override
  String chordsSoundsLike(String chord) {
    return 'terdengar seperti $chord';
  }

  @override
  String chordsBassNote(String note) {
    return 'Nada bass: $note';
  }

  @override
  String get chordsNow => 'Sekarang';

  @override
  String chordsJumpTo(String chord, String time) {
    return '$chord, pada $time. Lompat ke sana';
  }

  @override
  String get chordsComing => 'Chord yang akan datang';

  @override
  String get chordsViewTitle => 'Tampilan chord';

  @override
  String chordsViewChip(String view) {
    return 'Tampilan chord: $view. Ubah';
  }

  @override
  String chordsWithCapo(String instrument, int fret) {
    return '$instrument · capo $fret';
  }

  @override
  String get chordsShapes => 'Posisi jari';

  @override
  String get chordsOverview => 'Ikhtisar';

  @override
  String get chordsGroupsLabel => 'Dengan posisi jari atau hanya chord';

  @override
  String get chordsGuitar => 'Gitar';

  @override
  String get chordsPiano => 'Piano';

  @override
  String get chordsBass => 'Bass';

  @override
  String get chordsUkulele => 'Ukulele';

  @override
  String get chordsStyle => 'Gaya';

  @override
  String get chordsStyleBig => 'Chord besar';

  @override
  String get chordsStyleCards => 'Kartu';

  @override
  String get chordsStyleTable => 'Tabel';

  @override
  String get chordsBigLetters => 'Huruf besar';

  @override
  String get chordsCapo => 'Capo';

  @override
  String get chordsCapoText => 'Chord menampilkan posisi yang kamu tekan';

  @override
  String get chordsCapoOff => 'Mati';

  @override
  String chordsCapoFret(int fret) {
    return 'Fret $fret';
  }

  @override
  String get chordsCapoDown => 'Turunkan capo satu fret';

  @override
  String get chordsCapoUp => 'Naikkan capo satu fret';

  @override
  String get chordsLeftHanded => 'Kidal';

  @override
  String get chordsLeftHandedText => 'Membalik posisi jari';

  @override
  String get chordsInTable => 'Di tabel';

  @override
  String get chordsInTableBoth => 'Keduanya';

  @override
  String get chordsInTableNumbers => 'Angka';

  @override
  String get chordsNotation => 'Notasi';

  @override
  String get chordsNotationFull => 'Lengkap';

  @override
  String get chordsNotationJazz => 'Jazz';

  @override
  String chordsSpokenNumber(String number) {
    return 'angka $number';
  }

  @override
  String get progressionsPageTitle => 'Progresi chord';

  @override
  String get progressionsPageNoChords =>
      'Belum ada lagu yang punya chord. Putar lagu dan buka Chord di Sedang diputar.';

  @override
  String get progressionsPageStep => 'Tiap angka adalah tingkat tangga nada.';

  @override
  String progressionsPageDetected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count progresi chord terkenal terdeteksi.',
      zero: 'Belum ada progresi chord terkenal yang terdeteksi.',
    );
    return '$_temp0';
  }

  @override
  String get progressionsPageYours => 'Milikmu';

  @override
  String get progressionsPageAdd => 'Tambah progresimu sendiri';

  @override
  String progressionsPageEdit(String name) {
    return 'Edit $name';
  }

  @override
  String progressionsPageGroup(String group) {
    String _temp0 = intl.Intl.selectLogic(group, {
      'pop': 'Pop',
      'japanesePop': 'Pop Jepang',
      'kPop': 'K-pop',
      'cityPop': 'City pop',
      'jazz': 'Jazz',
      'gospelSoul': 'Gospel dan soul',
      'bluesRock': 'Blues dan rock',
      'folkCountry': 'Folk dan country',
      'latinFlamenco': 'Latin dan flamenco',
      'electronic': 'Elektronik',
      'filmGames': 'Film dan gim',
      'classical': 'Klasik dan barok',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get progressionsPageLoops => 'Loop umum';

  @override
  String get progressionsPageLoopsNote => 'Tidak punya nama umum, jadi hanya angkanya yang tampil.';

  @override
  String progressionsPageSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu',
      zero: 'Belum ada di lagumu',
    );
    return '$_temp0';
  }

  @override
  String progressionsPageInMinor(String numbers) {
    return 'Di nada dasar minor $numbers';
  }

  @override
  String get progressionsPageEndsMajor => 'Berakhir di chord mayor.';

  @override
  String get progressionsPageEndsMinor => 'Berakhir di chord minor.';

  @override
  String progressionsPageBars(String bars, int last) {
    return 'Chord berlangsung $bars dan $last birama.';
  }

  @override
  String get progressionsPageMajorThree => 'Angka 3 adalah chord mayor.';

  @override
  String get progressionsPageMinorThree => 'Angka 3 adalah chord minor.';

  @override
  String progressionSongsLine(String detail, String songs) {
    return '$detail · $songs';
  }

  @override
  String get progressionSongsNone => 'Tidak ada lagumu yang punya progresi chord ini';

  @override
  String get progressionSongsDeleted => 'Kamu menghapus progresi ini';

  @override
  String get progressionSongsNotYet => 'Belum ada lagu';

  @override
  String get ownProgressionNew => 'Progresi baru';

  @override
  String get ownProgressionEdit => 'Edit progresi';

  @override
  String get ownProgressionName => 'Nama';

  @override
  String get ownProgressionNameHint => 'Mis. Loop hari hujan';

  @override
  String get ownProgressionLoop => 'Loopnya';

  @override
  String get ownProgressionLoopEmpty => 'Loopmu tampil di sini';

  @override
  String ownProgressionStart(int fewest, int most) {
    return 'Ketuk angka untuk menyusun loop. Satu loop punya $fewest sampai $most langkah.';
  }

  @override
  String ownProgressionMoreSteps(int count, int fewest, int most) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tambah $count langkah lagi.',
    );
    return '$_temp0 Satu loop punya $fewest sampai $most.';
  }

  @override
  String get ownProgressionRepeats => 'Langkah yang berulang hanya dihitung sekali.';

  @override
  String ownProgressionKnown(String name) {
    return 'Ini $name. Suzu sudah mengenalnya, jadi lagu yang memilikinya tampil dengan nama itu.';
  }

  @override
  String ownProgressionKnownBars(String name) {
    return 'Ini chord dari $name, yang sudah dikenal Suzu. Lagu tampil dengan nama itu jika tiap chord juga berlangsung sepanjang di $name.';
  }

  @override
  String ownProgressionYoursAlready(String name) {
    return 'Kamu sudah punya loop ini: $name.';
  }

  @override
  String get ownProgressionNeedsName => 'Beri nama untuk menyimpannya.';

  @override
  String get ownProgressionCounting => 'Menghitung lagumu yang memakai loop ini…';

  @override
  String ownProgressionSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagumu mengulang loop ini.',
      zero:
          'Belum ada lagumu yang mengulang loop ini. Suzu mencarinya di tiap lagu yang chord-nya sudah dianalisis.',
    );
    return '$_temp0';
  }

  @override
  String get ownProgressionReady =>
      'Suzu mencari loop ini di tiap lagu yang chord-nya sudah dianalisis.';

  @override
  String ownProgressionStep(int number) {
    return 'Langkah $number';
  }

  @override
  String ownProgressionStepSpoken(int number, String step) {
    return 'Langkah $number, $step';
  }

  @override
  String ownProgressionRemoveStep(int number) {
    return 'Hapus langkah $number';
  }

  @override
  String get ownProgressionRemoveLast => 'Hapus langkah terakhir';

  @override
  String get ownProgressionSignChoice => 'Mol atau kres';

  @override
  String get ownProgressionFlat => 'Mol';

  @override
  String get ownProgressionNatural => 'Bukan mol atau kres';

  @override
  String get ownProgressionSharp => 'Kres';

  @override
  String get ownProgressionKindChoice => 'Mayor atau minor';

  @override
  String get ownProgressionMajor => 'Mayor';

  @override
  String get ownProgressionMinor => 'Minor';

  @override
  String get ownProgressionEither => 'Keduanya';

  @override
  String get ownProgressionPickStep =>
      'Ketuk langkah di atas untuk membuatnya mol, kres, mayor, atau minor.';

  @override
  String ownProgressionFull(int most) {
    return 'Maksimal $most langkah.';
  }

  @override
  String get ownProgressionExplain =>
      'Tiap angka adalah tingkat tangga nada mayor, seperti di daftar. Suzu juga mendeteksi loop ini di nada dasar minor, dan dari chord awal mana pun.';

  @override
  String get ownProgressionSave => 'Simpan';

  @override
  String get ownProgressionSaveChanges => 'Simpan perubahan';

  @override
  String get ownProgressionDelete => 'Hapus progresi';

  @override
  String ownProgressionSaved(String name) {
    return '“$name” disimpan';
  }

  @override
  String ownProgressionChanged(String name) {
    return 'Perubahan pada “$name” disimpan';
  }

  @override
  String ownProgressionUndoNameTaken(String name) {
    return 'Tidak bisa diurungkan. Ada progresi lain bernama “$name” sekarang.';
  }

  @override
  String ownProgressionUndoLoopTaken(String name) {
    return 'Tidak bisa diurungkan. Angka lamanya sekarang dipakai “$name”.';
  }

  @override
  String ownProgressionDeleted(String name) {
    return '“$name” dihapus';
  }

  @override
  String ownProgressionFailed(String name) {
    return 'Tidak bisa menyimpan “$name”. Coba lagi.';
  }

  @override
  String ownProgressionDeleteFailed(String name) {
    return 'Tidak bisa menghapus “$name”. Coba lagi.';
  }

  @override
  String get ownProgressionDiscardTitle => 'Buang perubahanmu?';

  @override
  String get ownProgressionDiscardBody => 'Progresi ini belum disimpan.';

  @override
  String get ownProgressionDiscardChangesBody => 'Perubahanmu belum disimpan.';

  @override
  String get smartDiscardBody => 'Playlist pintar ini belum disimpan.';

  @override
  String get ownProgressionKeepEditing => 'Lanjut mengedit';

  @override
  String get ownProgressionDiscard => 'Buang';

  @override
  String get mapKindOther => 'Musik lainnya';

  @override
  String get mapKindContemporaryClassical => 'Klasik kontemporer';

  @override
  String get mapKindModernClassical => 'Klasik modern';

  @override
  String get mapKindRomanticClassical => 'Klasik romantik';

  @override
  String mapKindStyleOfGenre(String style, String genre) {
    return '$style ($genre)';
  }

  @override
  String get genreBrass => 'Tiup dan mars';

  @override
  String get genreChildren => 'Musik anak';

  @override
  String get genreFolk => 'Folk, dunia, dan country';

  @override
  String get genreFunk => 'Funk dan soul';

  @override
  String get genreHipHop => 'Hip hop';

  @override
  String get genreStage => 'Film, game, dan panggung';

  @override
  String get genreBlues => 'Blues';

  @override
  String get genreClassical => 'Klasik';

  @override
  String get genreElectronic => 'Elektronik';

  @override
  String get genreJazz => 'Jazz';

  @override
  String get genreLatin => 'Latin';

  @override
  String get genreNonMusic => 'Ucapan dan suara';

  @override
  String get genrePop => 'Pop';

  @override
  String get genreReggae => 'Reggae';

  @override
  String get genreRock => 'Rock';

  @override
  String mapKindLineStyle(String genre) {
    return 'Bagian dari $genre';
  }

  @override
  String get mapKindLineGenre => 'Semua lagumu jenis ini';

  @override
  String get mapKindLineGenreRest => 'Lagumu yang lain jenis ini';

  @override
  String get mapKindLineOther => 'Lagu dan bunyi tanpa gaya';

  @override
  String get mapListIntro =>
      'Peta dalam kata-kata: tiap jenis musik beserta lagunya, yang terbanyak dulu. Lagu dalam satu jenis bunyinya mirip.';

  @override
  String get mapListIntroNoKinds => 'Belum ada lagumu di peta. Ini sebabnya:';

  @override
  String get mapListWalkLine => 'Pilih kawasan berurutan; lagunya diputar satu demi satu';

  @override
  String mapListKindMeta(String songs, String line) {
    return '$songs · $line';
  }

  @override
  String mapListPlayKind(String kind) {
    return 'Putar $kind';
  }

  @override
  String mapListShowAll(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Tampilkan semua $countString lagu';
  }

  @override
  String mapListShowAllLabel(int count, String kind) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Tampilkan semua $countString lagu, $kind';
  }

  @override
  String get mapListShowFewer => 'Tampilkan lebih sedikit';

  @override
  String mapListShowFewerLabel(String kind) {
    return 'Tampilkan lebih sedikit, $kind';
  }

  @override
  String get mapListNotYet => 'Belum ada di peta';

  @override
  String get mapListNotYetLine => 'Masuk segera setelah dianalisis';

  @override
  String get mapListFailed => 'Tidak bisa dianalisis';

  @override
  String mapListFailedTitle(String name, int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$name · $countString';
  }

  @override
  String get mapListFailedLine =>
      'Suzu tidak bisa membaca bunyi lagu-lagu ini, jadi tidak bisa masuk peta. Lagunya tetap bisa diputar di tempat lain.';

  @override
  String mapListMixes(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Mix panjang tidak ada di peta ($countString): lagu-lagu dalam satu file terlalu berbeda bunyinya untuk ditempatkan.';
  }

  @override
  String mapKindPlayingFrom(String kind) {
    return 'Peta musik · $kind';
  }

  @override
  String get mapWalkPlayingFrom => 'Jalan-jalanmu di peta';

  @override
  String shuffleSnackFromMapWalk(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0 dari jalan-jalanmu di peta';
  }

  @override
  String get homeMapTitle => 'Peta musikmu';

  @override
  String get homeMapLine => 'Musikmu sebagai kota kecil. Ketuk kawasan untuk mendengarnya.';

  @override
  String get homeMapNotYetLine => 'Dimulai setelah lagu dianalisis';

  @override
  String get mapTitle => 'Peta musik';

  @override
  String mapSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$countString lagu');
    return '$_temp0';
  }

  @override
  String mapSmallSign(String kind, int count) {
    return '$kind $count';
  }

  @override
  String mapTownLabel(String songs) {
    return 'Peta $songs.';
  }

  @override
  String mapTownLabelWithList(String songs) {
    return 'Peta $songs. Untuk daftar lagu yang sama, pakai Tampilkan sebagai daftar.';
  }

  @override
  String mapVisitLabel(String kind, String songs) {
    return '$kind, $songs. Kunjungi';
  }

  @override
  String mapVisitLabelOnWalk(String kind, String songs, int count, String numbers) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: 'perhentian');
    return '$kind, $songs, $_temp0 $numbers di jalan-jalanmu. Kunjungi';
  }

  @override
  String mapTownWalkLabel(String town, String songs, int count) {
    return '$town Jalan-jalan $songs, $count perhentian.';
  }

  @override
  String get mapTapHint => 'Ketuk kawasan untuk mengunjunginya';

  @override
  String get mapWalkButton => 'Jalan-jalan antarkawasan';

  @override
  String get mapDrawHint =>
      'Gambar dari satu kawasan ke kawasan berikutnya. Kamu bisa kembali ke salah satunya.';

  @override
  String get mapDrawScrollHint =>
      'Gambar dari satu kawasan ke kawasan berikutnya. Gulir dengan dua jari.';

  @override
  String get mapDrawChooseFromList => 'Pilih dari daftar';

  @override
  String get mapDrawTooFewStops => 'Lewati minimal dua kawasan';

  @override
  String get mapWalkIntro =>
      'Ketuk kawasan sesuai urutan yang ingin kamu kunjungi. Nanti kamu bisa kembali ke salah satunya.';

  @override
  String get mapWalkNoStops => 'Belum ada perhentian. Ketuk kawasan di bawah.';

  @override
  String mapWalkStopCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count perhentian.',
      one: '1 perhentian. Tambah satu lagi untuk mulai.',
      zero: 'Tambah 2 perhentian atau lebih.',
    );
    return '$_temp0';
  }

  @override
  String mapWalkMostStops(int count) {
    return '$count perhentian. Itu yang terbanyak untuk satu jalan-jalan.';
  }

  @override
  String get mapWalkStopsLabel => 'Perhentian sesuai urutan';

  @override
  String mapWalkRemoveStop(int number, String kind) {
    return 'Hapus perhentian $number, $kind';
  }

  @override
  String get mapWalkPlacesLabel => 'Kawasan: ketuk untuk menambah perhentian';

  @override
  String mapWalkAddStop(String kind, String songs) {
    return 'Tambah $kind, $songs';
  }

  @override
  String mapWalkAddLastStop(String kind) {
    return 'Tambah $kind (sudah jadi perhentian terakhir)';
  }

  @override
  String get mapWalkCancel => 'Batal';

  @override
  String get mapWalkStart => 'Mulai jalan-jalan';

  @override
  String mapWalkCardTitle(String songs, int count) {
    return '$songs di jalan-jalanmu · $count perhentian';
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
  String get mapWalkClear => 'Hapus jalan-jalan';

  @override
  String get mapWalkSave => 'Simpan sebagai playlist';

  @override
  String mapWalkSaveSubtitle(String songs) {
    return '$songs di jalan-jalanmu dimasukkan, dengan urutan yang sama.';
  }

  @override
  String mapWalkName(String from, String to) {
    return 'Jalan-jalan dari $from ke $to';
  }

  @override
  String mapWalkNameBack(String from) {
    return 'Jalan-jalan dari $from dan kembali';
  }

  @override
  String mapWalkNameNumbered(String name, int number) {
    return '$name $number';
  }

  @override
  String get mapWalkCleared => 'Jalan-jalan dihapus';

  @override
  String mapNewsTitle(String names) {
    return 'Baru di kotamu: $names';
  }

  @override
  String mapNewsTwo(String first, String second) {
    return '$first dan $second';
  }

  @override
  String mapNewsThree(String first, String second, String third) {
    return '$first, $second, dan $third';
  }

  @override
  String mapNewsMore(String first, String second, int count) {
    return '$first, $second, dan $count lainnya';
  }

  @override
  String mapNewsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lagumu dengan gaya ini sudah cukup banyak untuk punya kawasan sendiri.',
    );
    return '$_temp0';
  }

  @override
  String get mapNewsOk => 'Oke';

  @override
  String get mapShowAsList => 'Tampilkan sebagai daftar';

  @override
  String get mapShowAsMap => 'Tampilkan sebagai peta';

  @override
  String mapSoFar(int onMap, int total) {
    final intl.NumberFormat onMapNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String onMapString = onMapNumberFormat.format(onMap);
    final intl.NumberFormat totalNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$onMapString dari $totalString lagu sudah ada di peta.';
  }

  @override
  String get mapOthersJoin => 'Yang lain masuk segera setelah dianalisis.';

  @override
  String get mapAiOffTitle => 'Peta butuh analisis lagu';

  @override
  String get mapAiOffText =>
      'Suzu menempatkan tiap lagu dari bunyinya. Itu butuh Analisis lagu dan saran, yang sedang mati.';

  @override
  String get mapAiOffButton => 'Nyalakan analisis lagu';

  @override
  String get mapNoSongsTitle => 'Belum ada lagu untuk peta';

  @override
  String get mapNoSongsText =>
      'Mix panjang dan lagu yang tidak bisa dianalisis tidak ada di peta. Tampilkan sebagai daftar menjelaskan sebabnya.';

  @override
  String get mapEmptyTitle => 'Petamu dimulai setelah lagu dianalisis';

  @override
  String get mapEmptyText => 'Lagu muncul di peta begitu masing-masing selesai.';

  @override
  String mapEmptyTextWithStatus(String status) {
    return '$status. Lagu muncul di peta begitu masing-masing selesai.';
  }

  @override
  String mapPlaySong(String title, String artist) {
    return 'Putar $title, $artist';
  }

  @override
  String mapMoreSongs(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'dan $countString lagi';
  }

  @override
  String mapMoreSongsLabel(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Dan $countString lagi: tampilkan semua lagu sebagai daftar';
  }

  @override
  String get mapBackToTown => 'Kembali ke seluruh kota';

  @override
  String get mapBackInTown => 'Kembali di seluruh kota';

  @override
  String mapInsideLabel(String kind, String songs) {
    return '$kind: $songs, yang paling sering diputar dulu';
  }

  @override
  String get songFileMenu => 'Simpan sebagai file lagu…';

  @override
  String get songFileTitle => 'Simpan sebagai file lagu';

  @override
  String songFileSubtitle(String title, String artist) {
    return '$title · $artist';
  }

  @override
  String get songFileEditedWord => 'Diedit';

  @override
  String get songFileName => 'Nama file';

  @override
  String get songFileNameEmpty => 'Ketik nama file.';

  @override
  String songFileNameSign(String sign) {
    return '“$sign”';
  }

  @override
  String songFileNameSignAnd(String signs, String sign) {
    return '$signs dan $sign';
  }

  @override
  String songFileNameSigns(String signs) {
    return 'Hapus $signs. Nama file tidak boleh berisi / \\ : * ? \" < > |';
  }

  @override
  String songFileNameTooLong(int count) {
    return 'Nama file maksimal $count karakter.';
  }

  @override
  String songFileNameTaken(String file, String folder) {
    return 'Sudah ada file bernama “$file” di “$folder”.';
  }

  @override
  String songFileUseName(String name) {
    return 'Pakai “$name”';
  }

  @override
  String get songFileInsideNote =>
      'Seperti yang kamu dengar sekarang. Lagu aslinya tetap seperti adanya.';

  @override
  String songFileInsideChanged(String sound) {
    return '$sound, diubah';
  }

  @override
  String songFileInsideEffects(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count efek');
    return '$_temp0';
  }

  @override
  String songFileInsideSpeed(String speed) {
    return 'kecepatan $speed';
  }

  @override
  String songFileInsidePitch(String pitch) {
    return 'tinggi nada $pitch';
  }

  @override
  String get songFileEqualizer => 'Tambahkan ekualisermu juga';

  @override
  String get songFileEqualizerNote =>
      'Menanamkan pengaturan ekualisermu ke suara file lagu baru. Lagu aslimu tetap sama.';

  @override
  String get songFileEqualizerOff => 'Ekualisermu mati, jadi tidak ada yang ditambahkan.';

  @override
  String songFileFolderLabel(String folder) {
    return 'Folder: $folder. Pilih folder lain';
  }

  @override
  String get songFileFolderInLibrary => 'Muncul di koleksimu bersama lagu lain';

  @override
  String get songFileFolderOutside =>
      'Suzu tidak mencari di folder ini, jadi file tidak muncul di koleksimu';

  @override
  String songFileSize(String size) {
    return 'Sekitar $size';
  }

  @override
  String songFileSizeNote(String kind, String free) {
    return '$kind · sisa $free';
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
  String get songFileCancel => 'Batal';

  @override
  String get songFileSave => 'Simpan';

  @override
  String get songFileSavingTitle => 'Menyimpan file lagu';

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
      'Kamu bisa menutup ini atau keluar dari Suzu. Proses berlanjut, dan notifikasimu menunjukkan kemajuannya.';

  @override
  String get songFileSavingNoteQuiet =>
      'Kamu bisa menutup ini atau keluar dari Suzu. Proses berlanjut.';

  @override
  String get songFileGoesOn => 'Penyimpanan berlanjut. Notifikasimu menunjukkan kemajuannya.';

  @override
  String get songFileGoesOnQuiet => 'Penyimpanan berlanjut.';

  @override
  String songFileStopped(String file) {
    return 'Penyimpanan “$file” dihentikan. Tidak ada sisa file.';
  }

  @override
  String get songFileSavedTitle => 'Disimpan';

  @override
  String songFileSavedName(String file) {
    return '“$file” disimpan';
  }

  @override
  String songFileSavedInLibrary(String folder, String size) {
    return 'Di $folder · $size. Sekarang ada di koleksimu bersama lagu lain.';
  }

  @override
  String songFileSavedOutside(String folder, String size) {
    return 'Di $folder · $size. Suzu tidak mencari di folder itu, jadi tidak ada di koleksimu. Buka dengan aplikasi File.';
  }

  @override
  String get songFileSavedEffectsNote =>
      'Efekmu masih aktif. Menekan Putar akan mematikannya, jadi kamu mendengar file seperti yang disimpan.';

  @override
  String get songFileSavedEffectsEqualizerNote =>
      'Efek dan ekualisermu masih aktif. Menekan Putar akan mematikannya, jadi kamu mendengar file seperti yang disimpan.';

  @override
  String get songFileSavedEqualizerNote =>
      'Ekualisermu masih aktif. Menekan Putar akan mematikannya, jadi kamu mendengar file seperti yang disimpan.';

  @override
  String get songFileDone => 'Selesai';

  @override
  String songFileSavedMessage(String file) {
    return '“$file” disimpan';
  }

  @override
  String songFileSavedOutsideMessage(String file, String folder) {
    return '“$file” disimpan di “$folder”';
  }

  @override
  String get songFileEffectsOff => 'Efek mati, jadi kamu mendengar file seperti yang disimpan';

  @override
  String get songFilePlayEffectsEqualizerOff =>
      'Efek dan ekualiser mati, jadi kamu mendengar file seperti yang disimpan';

  @override
  String get songFilePlayEqualizerOff =>
      'Ekualiser mati, jadi kamu mendengar file seperti yang disimpan';

  @override
  String get songFilePlaySpeedPitchNormal =>
      'Kecepatan dan tinggi nada normal, jadi kamu mendengar file seperti yang disimpan';

  @override
  String get songFilePlaySpeedPitchEqualizerOff =>
      'Ekualiser mati, kecepatan dan tinggi nada normal, jadi kamu mendengar file seperti yang disimpan';

  @override
  String get songFileNoRoomTitle => 'Ruang tidak cukup';

  @override
  String songFileNoRoom(String size, String free) {
    return 'File butuh sekitar $size, dan sisa ruang ponselmu $free. Kosongkan ruang, lalu coba lagi.';
  }

  @override
  String get songFileFailedTitle => 'Tidak bisa menyimpan file';

  @override
  String songFileFailed(String file, String title) {
    return 'Ada yang salah saat menyimpan “$file”. Tidak ada sisa file, dan “$title” tetap seperti semula.';
  }

  @override
  String songFileFailedMessage(String file) {
    return 'Tidak bisa menyimpan “$file”';
  }

  @override
  String get songFileTryAgain => 'Coba lagi';

  @override
  String songFileMegabytes(String amount) {
    return '$amount MB';
  }

  @override
  String get songFileChooseFolder => 'Pilih folder';

  @override
  String get songFileChooseFolderNote => 'Di ponsel ini, pilih folder sebelum menyimpan.';

  @override
  String get songFileOtherSave =>
      'Lagu lain sedang disimpan. Kamu bisa menyimpan yang ini setelah selesai.';

  @override
  String songFileKindNotSupported(String type) {
    return 'Lagu $type tidak bisa disimpan sebagai file baru.';
  }

  @override
  String get songFileSongNotSupported => 'Lagu ini tidak bisa disimpan sebagai file baru.';

  @override
  String get songFileNameHidden => 'Nama file tidak boleh diawali titik.';

  @override
  String get songFileNameTooManyBytes => 'Nama ini terlalu panjang untuk sebuah file. Persingkat.';

  @override
  String get songFileNoRoomLeft =>
      'Ruang kosong tidak cukup untuk file ini. Kosongkan ruang, lalu coba lagi.';

  @override
  String songFileFolderGone(String folder) {
    return 'Suzu tidak bisa memakai folder itu lagi, jadi tidak ada yang disimpan. Ketuk Coba lagi, lalu simpan di “$folder” atau pilih folder lain.';
  }

  @override
  String songFileSongUnreadable(String title) {
    return '“$title” tidak bisa dibaca. Pastikan filenya masih ada di ponselmu.';
  }

  @override
  String songFileInterrupted(String file) {
    return 'Aplikasi tertutup sebelum “$file” tersimpan. Simpan lagi.';
  }

  @override
  String get songFileTooLarge =>
      'File baru terlalu besar untuk penyimpanan ini. Pilih folder di penyimpanan lain.';

  @override
  String get songFileTooLongForM4a => 'Lagu ini terlalu panjang untuk disimpan sebagai M4A.';

  @override
  String songFileSavedFolderUnknown(String size) {
    return 'Ukurannya $size. Kamu bisa menemukannya di folder yang kamu pilih.';
  }

  @override
  String get songFileRowNote => 'File baru dengan suara ini. Lagunya tetap seperti adanya.';

  @override
  String get songFileRowNothingSet => 'Atur efek, kecepatan, atau tinggi nada dulu.';

  @override
  String get songFileRowEffectsOff => 'Efek mati. Nyalakan dulu.';

  @override
  String songFileJobTitle(String file) {
    return 'Menyimpan “$file”';
  }

  @override
  String songFileJobPercent(int percent) {
    return '$percent% · tetap berjalan meski ini ditutup';
  }

  @override
  String get songFileJobNote => 'Tetap berjalan meski ini ditutup';

  @override
  String get backupHoldsNotes => 'Catatan lagu';

  @override
  String backupNotesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count catatan',
      zero: 'Tidak ada',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreWarningStrongWithNotes =>
      'Ini mengganti playlist, favorit, rating, catatan, perbaikan tag, setelan, suara buatanmu di EQ & FX, dan progresi chord-mu saat ini.';

  @override
  String get backupResultsConfirmTitle => 'Tambahkan hasil dari komputermu?';

  @override
  String get backupResultsPromiseTitle => 'Yang lain tidak berubah';

  @override
  String get backupResultsPromiseBody =>
      'Suzu menambahkannya ke lagu yang belum memilikinya. Playlist, favorit, rating, catatan, perbaikan tag, setelan, dan file musikmu tetap seperti semula.';

  @override
  String get backupResultsAddAction => 'Tambah';

  @override
  String get backupResultsAdding => 'Menambahkan…';

  @override
  String backupResultsAddedBothSnack(int analysisCount, int chordsCount) {
    String _temp0 = intl.Intl.pluralLogic(
      analysisCount,
      locale: localeName,
      other: '$analysisCount lagu',
    );
    String _temp1 = intl.Intl.pluralLogic(
      chordsCount,
      locale: localeName,
      other: '$chordsCount lagu',
    );
    return 'Analisis lagu ditambahkan ke $_temp0 dan chord ke $_temp1';
  }

  @override
  String backupResultsAddedAnalysisSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Analisis lagu ditambahkan ke $_temp0';
  }

  @override
  String backupResultsAddedChordsSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Chord ditambahkan ke $_temp0';
  }

  @override
  String get backupResultsNothingToAddSnack =>
      'Tidak ada yang perlu ditambahkan. Tidak ada lagu di ponsel ini yang memerlukan hasil ini.';

  @override
  String get memoriesTitle => 'Kenangan';

  @override
  String get memoriesMonths => 'Bulan, terbaru dulu. Geser untuk yang lebih lama';

  @override
  String get memoriesWeeks => 'Minggu, terbaru dulu. Geser untuk yang lebih lama';

  @override
  String get memoriesThisWeek => 'Minggu ini';

  @override
  String get memoriesLastWeek => 'Minggu lalu';

  @override
  String memoriesDates(String first, String last) {
    return '$first – $last';
  }

  @override
  String memoriesHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours jam');
    return '$_temp0';
  }

  @override
  String memoriesMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes menit');
    return '$_temp0';
  }

  @override
  String memoriesSoFar(String time) {
    return 'Sejauh ini · $time';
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
      other: 'Paling sering diputar · $count kali',
      two: 'Paling sering diputar · dua kali',
      one: 'Paling sering diputar · sekali',
    );
    return '$_temp0';
  }

  @override
  String memoriesPlayedOnDay(int count, String day, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pada $day kamu memutar $title $count kali.',
      two: 'Pada $day kamu memutar $title dua kali.',
      one: 'Pada $day kamu memutar $title sekali.',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstHeard(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu didengar untuk pertama kali',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Minggu pertamamu bersama Suzu: $count lagu didengar untuk pertama kali',
    );
    return '$_temp0';
  }

  @override
  String memoriesFirstMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bulan pertamamu bersama Suzu: $count lagu didengar untuk pertama kali',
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
  String get memoriesSongsGone => 'Lagu yang kamu putar waktu itu sudah tidak ada di ponsel ini.';

  @override
  String get memoriesYearAgo => 'Hari ini setahun lalu';

  @override
  String memoriesYearAgoPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kamu memutarnya $count kali hari itu.',
      two: 'Kamu memutarnya dua kali hari itu.',
      one: 'Kamu memutarnya sekali hari itu.',
    );
    return '$_temp0';
  }

  @override
  String get memoriesEmptyTitle => 'Kenanganmu dimulai di sini';

  @override
  String get memoriesEmptyText =>
      'Selagi kamu mendengarkan, Suzu menyimpan tiap bulan untukmu: lagu yang paling sering kamu putar, yang kamu putar berulang-ulang, dan lagu yang baru pertama kali kamu dengar.';

  @override
  String get memoriesWeeksNote =>
      'Tiap bulan mendapat halamannya sendiri setelah bulan itu berakhir.';

  @override
  String get songNoteAdd => 'Tambah catatan';

  @override
  String get songNoteChange => 'Ubah catatan';

  @override
  String get songNoteField => 'Catatanmu';

  @override
  String get songNoteHint => 'Kamu di mana, bersama siapa…';

  @override
  String get songNoteHelp =>
      'Hanya kamu yang melihatnya. Muncul dengan halus saat lagu ini diputar lagi.';

  @override
  String songNoteHelpWritten(String date) {
    return 'Ditulis $date. Mengubah isinya tidak mengubah tanggal ini.';
  }

  @override
  String songNoteCount(int count, int most) {
    return '$count / $most';
  }

  @override
  String get songNoteEmpty => 'Ketik beberapa kata dulu.';

  @override
  String get songNoteCancel => 'Batal';

  @override
  String get songNoteSave => 'Simpan';

  @override
  String get songNoteDelete => 'Hapus';

  @override
  String get songNoteSaved => 'Catatan disimpan';

  @override
  String get songNoteChanged => 'Catatan diubah';

  @override
  String get songNoteDeleted => 'Catatan dihapus';

  @override
  String get songNoteAddHint => 'Beberapa kata tentang lagu ini. Hanya kamu yang melihatnya.';

  @override
  String songNoteWithDate(String date) {
    return 'Catatanmu · $date';
  }

  @override
  String songNoteQuoted(String words) {
    return '“$words”';
  }

  @override
  String get songNoteCardChange => 'Ubah';

  @override
  String get songNoteDeleteLabel => 'Hapus catatan';

  @override
  String get yourNotesTitle => 'Catatanmu';

  @override
  String yourNotesPlay(String title, String words) {
    return 'Putar $title. Catatanmu: $words';
  }

  @override
  String yourNotesChange(String title) {
    return 'Ubah catatan untuk $title';
  }

  @override
  String get yourNotesAdd => 'Tambah catatan untuk lagu yang diputar';

  @override
  String get yourNotesHint =>
      'Beberapa kata tentang di mana kamu berada atau bersama siapa. Hanya kamu yang melihatnya.';

  @override
  String songNotePlaying(String words, String date) {
    return 'Catatanmu: $words. Ditulis $date. Ubah';
  }

  @override
  String get deskTitle => 'Suzu di mejamu';

  @override
  String get deskClose => 'Tutup “Suzu di mejamu”';

  @override
  String get deskNight => 'Malam: gelap dan redup';

  @override
  String get deskChooseScene => 'Pilih tampilan';

  @override
  String deskSceneOf(int n, int count) {
    return 'Tampilan $n dari $count';
  }

  @override
  String get deskSwipeHint => 'Geser ke samping untuk tampilan lain';

  @override
  String get deskScenes => 'Tampilan';

  @override
  String get deskDimAtNight => 'Redupkan di malam hari';

  @override
  String deskDimAtNightHint(String from, String to) {
    return 'Dari $from sampai $to tampilan menjadi gelap dan redup.';
  }

  @override
  String get deskStaysOnNote =>
      'Layar tetap menyala selama ini terbuka, jadi sebaiknya sambungkan pengisi daya.';

  @override
  String get deskSceneRecord => 'Pemutar piringan hitam';

  @override
  String get deskSceneCassette => 'Dek kaset';

  @override
  String get deskSceneRadio => 'Radio lama';

  @override
  String get deskSceneComputer => 'Komputer, 1990-an';

  @override
  String get deskSceneNeon => 'Malam neon';

  @override
  String get deskSceneCalm => 'Tenang';

  @override
  String get deskPlaying => 'Diputar';

  @override
  String get deskPaused => 'Dijeda';

  @override
  String get deskRadioOffOn => 'MATI · NYALA';

  @override
  String get deskRadioTune => 'TUNING';

  @override
  String get deskStartStop => 'Mulai · Berhenti';

  @override
  String backupSizeGb(String gigabytes) {
    return '$gigabytes GB';
  }

  @override
  String get fullBackupSwitch => 'Sertakan lagumu';

  @override
  String fullBackupSwitchSubtitle(String size) {
    return '“Cadangkan sekarang” juga menyimpan semua lagu di koleksimu, beserta foldernya. Sekitar $size. Cadangan otomatis tidak pernah berisi lagu.';
  }

  @override
  String get fullBackupMusicCopied =>
      'Lagumu dan file liriknya (.lrc) disalin ke dalam cadangan. File di ponselmu tetap seperti adanya. Saat dipulihkan, file lirik hanya kembali ke Music dan Download.';

  @override
  String get fullBackupRunningTitle => 'Mencadangkan lagumu';

  @override
  String fullBackupRunningBody(int done, int total, int percent) {
    return '$done dari $total lagu · $percent%. Kamu bisa menutup aplikasi.';
  }

  @override
  String fullBackupSavedSnack(int count, String folder, String fileName) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Dicadangkan beserta $_temp0 ke $folder/$fileName';
  }

  @override
  String fullBackupLeftOutTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return 'Cadangan disimpan, tetapi $_temp0 tidak ada di dalamnya';
  }

  @override
  String fullBackupLeftOutBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu tidak bisa membaca lagu-lagu ini. Jangan hapus dari ponselmu.',
    );
    return '$_temp0';
  }

  @override
  String get fullBackupNoRoomTitle => 'Ruang tidak cukup';

  @override
  String fullBackupNoRoomBody(String needed, String folder, String free) {
    return 'Cadangan butuh $needed. Sisa ruang di “$folder” $free. Tidak ada yang disimpan.';
  }

  @override
  String fullBackupNoRoomUnknownBody(String needed, String folder) {
    return 'Cadangan butuh $needed. Sisa ruang di “$folder” kurang dari itu. Tidak ada yang disimpan.';
  }

  @override
  String get fullBackupCardLimitTitle => 'Kartu SD ini tidak bisa menampung file sebesar ini';

  @override
  String fullBackupCardLimitBody(String needed) {
    return 'Formatnya hanya mendukung file hingga 4 GB; cadangan ini butuh $needed. Pilih folder di ponselmu.';
  }

  @override
  String get fullBackupFailedTitle => 'Pencadangan beserta lagumu gagal';

  @override
  String get fullBackupFailedBody => 'Cadanganmu sebelumnya dan lagumu aman.';

  @override
  String fullBackupFolderGoneBody(String folder) {
    return 'Suzu tidak bisa menyimpan ke “$folder”. Mungkin foldernya dihapus, atau kartu SD dicabut. Lagumu aman.';
  }

  @override
  String get fullBackupNoSongReadableBody =>
      'Suzu tidak bisa membaca satu pun lagumu, jadi tidak ada yang disimpan. Jika lagunya ada di kartu SD, pastikan kartunya terpasang di ponselmu.';

  @override
  String get fullBackupCutOffTitle => 'Pencadangan beserta lagumu terputus';

  @override
  String get fullBackupCutOffBody => 'Buat lagi.';

  @override
  String get fullBackupCutOffSnack => 'Pencadangan beserta lagumu terputus. Buat lagi.';

  @override
  String get fullBackupStoppedSnack => 'Pencadangan dihentikan. Tidak ada yang disimpan.';

  @override
  String get fullBackupNoSongsSnack => 'Belum ada lagu untuk dicadangkan. Koleksimu kosong.';

  @override
  String get fullBackupShow => 'Lihat';

  @override
  String fullBackupRowTitle(String when) {
    return '$when · Beserta lagu';
  }

  @override
  String songRestoreConfirmSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count lagu');
    return '$_temp0';
  }

  @override
  String songRestoreConfirmAdded(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu ditambahkan ke ponselmu ($size).',
      zero: 'Tidak ada lagu yang ditambahkan ke ponselmu.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu sudah ada di sini.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmInTheWay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lagu tempatnya sudah diisi file lain. File itu tetap ada, dan lagunya dilewati.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmToMusic(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lagu masuk ke folder Music, karena Android tidak mengizinkan aplikasi menulis ke folder lamanya.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNotRestorable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu tidak bisa dipulihkan: rusak, atau bukan lagu.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreConfirmNeverInBackup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lagu lagi tidak ada di cadangan: Suzu tidak bisa membacanya saat cadangan dibuat.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreConfirmDamagedParts =>
      'Sebagian cadangan ini rusak, jadi analisis lagu atau chord di dalamnya mungkin tidak kembali.';

  @override
  String get songRestoreWarningRest =>
      'Tidak ada file musikmu yang diubah atau dihapus. Aplikasi mencadangkan kondisi sekarang dulu, jadi kamu bisa kembali.';

  @override
  String get songRestoreOldAndroidBody =>
      'Versi Android ini tidak mengizinkan Suzu menambahkan lagu. Ekstrak dulu file ini ke folder Music, lalu pulihkan di sini.';

  @override
  String get songRestoreCloudTitle => 'Simpan file ini ke ponselmu dulu';

  @override
  String get songRestoreCloudBody =>
      'Suzu tidak bisa membaca cadangan beserta lagu langsung dari aplikasi cloud.';

  @override
  String get songRestoreAccessTitle => 'Suzu butuh akses musik dulu';

  @override
  String get songRestoreAccessBody =>
      'Dengan begitu Suzu bisa melihat lagu mana dari cadangan ini yang sudah ada di ponselmu.';

  @override
  String get songRestoreNoRoomTitle => 'Ruang tidak cukup untuk lagunya';

  @override
  String songRestoreNoRoomBody(String needed, String free) {
    return 'Lagunya butuh $needed; sisa ruang ponselmu $free.';
  }

  @override
  String songRestoreNoRoomUnknownBody(String needed) {
    return 'Lagunya butuh $needed; sisa ruang ponselmu kurang dari itu.';
  }

  @override
  String get songRestoreWithoutSongs => 'Pulihkan tanpa lagu';

  @override
  String get songRestoreBusySnack =>
      'Pencadangan atau pemulihan masih berjalan. Coba lagi setelah selesai.';

  @override
  String get songRestoreRunningTitle => 'Mengembalikan lagumu';

  @override
  String songRestoreRunningBody(int done, int total) {
    return '$done dari $total';
  }

  @override
  String get songRestoreCheckingBody => 'Suzu memeriksa lagu mana yang ada di sini.';

  @override
  String get songRestoreRunningNote =>
      'Kamu bisa menutup ini atau keluar dari aplikasi. Suzu tetap melanjutkan.';

  @override
  String get songRestoreFinishingTitle => 'Memulihkan playlist-mu…';

  @override
  String get songRestoreFinishingNote =>
      'Ini bisa makan waktu satu menit. Biarkan Suzu tetap terbuka.';

  @override
  String get songRestoreStoppedSnack =>
      'Pemulihan dihentikan. Lagu yang sudah ditambahkan tetap ada di ponselmu.';

  @override
  String get songRestoreStoppedNothingSnack => 'Pemulihan dihentikan. Tidak ada yang diubah.';

  @override
  String get songRestoreFileGoneTitle => 'Suzu tidak bisa membaca cadangan itu lagi';

  @override
  String get songRestoreFileGoneBody =>
      'Mungkin sudah dipindahkan atau dihapus, atau kartu SD dicabut.';

  @override
  String get songRestoreCutOffTitle => 'Pemulihan terputus';

  @override
  String get songRestoreCutOffBody => 'Android menutup Suzu sebelum semua lagu kembali.';

  @override
  String get songRestoreFailedTitle => 'Suzu tidak bisa mengembalikan semua lagu';

  @override
  String get songRestoreFailedBody => 'Ada yang salah saat lagu disalin.';

  @override
  String get songRestoreFilledUpBody => 'Ponselmu sekarang penuh. Kosongkan ruang dulu.';

  @override
  String songRestoreAddedStay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lagu sudah ditambahkan dan tetap ada di ponselmu.',
    );
    return '$_temp0';
  }

  @override
  String get songRestorePlaylistsSafeTitle => 'Playlist-mu tidak diubah';

  @override
  String get songRestoreAgainBody =>
      'Pulihkan cadangan ini lagi untuk melanjutkan. Lagu yang sudah ada di sini dilewati.';

  @override
  String get songRestoreWaitTitle => 'Lagumu sudah kembali. Pulihkan playlist-mu juga?';

  @override
  String songRestoreWaitFrom(String when) {
    return 'Dari cadangan $when';
  }

  @override
  String get songRestoreNotNow => 'Jangan sekarang';

  @override
  String get songRestoreNotNowNote =>
      'Dengan “Jangan sekarang”, kamu masih bisa membuka cadangan itu lagi nanti.';

  @override
  String songRestoreMissingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Suzu belum bisa menemukan $count lagu yang dipulihkan',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreMissingBody => 'Playlist-mu tidak diubah.';

  @override
  String get songRestoreMissingNote =>
      'Android mungkin butuh waktu sedikit lebih lama untuk mendaftar lagu baru. Jika kamu sudah menghapusnya, ketuk “Tetap pulihkan”.';

  @override
  String get songRestoreAnyway => 'Tetap pulihkan';

  @override
  String get songRestoreNotFinishedTitle => 'Lagumu sudah kembali. Playlist-mu tidak diubah';

  @override
  String get songRestoreNoAccessReason =>
      'Suzu tidak diizinkan melihat musikmu. Izinkan akses musik untuk melanjutkan.';

  @override
  String get songRestoreScanReason => 'Suzu tidak bisa memeriksa musik di ponselmu.';

  @override
  String get songRestoreUnreadableReason =>
      'Suzu tidak bisa membaca playlist yang disimpannya. Jika mencoba lagi tidak membantu, buka lagi cadangannya. Lagu yang sudah ada di sini dilewati.';

  @override
  String get songRestoreNotSavedReason =>
      'Suzu tidak bisa menyimpan playlist-nya. Ponselmu mungkin penuh.';

  @override
  String get songRestoreStillThereNote =>
      'Playlist-nya tetap siap. Suzu akan bertanya lagi saat kamu membuka Pulihkan dari cadangan.';

  @override
  String get songRestoreLater => 'Nanti';

  @override
  String songRestoreDoneFrom(String when) {
    return 'Dari $when';
  }

  @override
  String get songRestoreSongsRow => 'Lagu';

  @override
  String songRestoreSongsAdded(int count, int here) {
    return '$count ditambahkan, $here sudah ada di sini';
  }

  @override
  String get songRestoreFilesNotChanged => 'Tidak ada file musikmu yang diubah.';

  @override
  String get songRestoreLeftOutHeader => 'Dilewati';

  @override
  String get songRestoreReasonDamaged => 'Rusak di dalam cadangan';

  @override
  String get songRestoreReasonNeverInBackup => 'Suzu tidak bisa membacanya saat cadangan dibuat';

  @override
  String get songRestoreReasonNoSong => 'Ini bukan lagu';

  @override
  String get songRestoreReasonNotSupported => 'Versi Suzu ini tidak bisa memulihkannya';

  @override
  String get songRestoreReasonInTheWay => 'Ada file lain di tempatnya';

  @override
  String get songRestoreReasonWriteFailed => 'Android tidak menyimpannya';

  @override
  String get songRestoreReasonNotFound => 'Suzu tidak bisa menemukannya di ponselmu';

  @override
  String get songRestoreFoldersHeader => 'Folder yang diaktifkan';

  @override
  String songRestoreFoldersBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Lagu yang dipulihkan ada di folder-folder ini, jadi Suzu sekarang menampilkan musiknya.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreFolderWasOff => 'Folder ini tadinya kamu matikan. Sekarang aktif lagi.';

  @override
  String get songRestoreMovedHeader => 'Sekarang di folder Music';

  @override
  String songRestoreMovedBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Android tidak mengizinkan aplikasi menulis ke folder lama lagu-lagu ini.',
    );
    return '$_temp0';
  }

  @override
  String songRestoreHiddenNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lagu ada di ponselmu, tetapi tidak di koleksimu: Android tidak menganggap foldernya sebagai musik (misalnya Ringtones).',
    );
    return '$_temp0';
  }

  @override
  String songRestoreFolderOffNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lagu ada di folder yang kamu matikan, jadi tidak ada di koleksimu. Kamu bisa mengubahnya di Setelan › Folder musik.',
    );
    return '$_temp0';
  }

  @override
  String get songRestoreUndoneSnack =>
      'Kembali seperti semula. Lagu yang sudah ditambahkan tetap ada di ponselmu.';

  @override
  String chordProgressionKeyUnsure(String key) {
    return 'Chord yang sama berulang, tapi tidak semuanya cocok dengan nada dasar lagu, $key. Nada dasarnya mungkin salah, jadi angkanya bisa keliru.';
  }

  @override
  String progressionsPageAlso(String numbers) {
    return 'Juga $numbers';
  }

  @override
  String get playbackKeepQueue => 'Simpan antrean';

  @override
  String get playbackKeepQueueSubtitle =>
      'Saat kamu menutup Suzu atau memulai ulang ponsel, lagu dan antreanmu tetap ada saat dibuka lagi, dalam keadaan dijeda.';

  @override
  String get speedPitchPitchDown => 'Turunkan tinggi nada';

  @override
  String get speedPitchPitchUp => 'Naikkan tinggi nada';

  @override
  String get chordProgressionOnlyThisSongs =>
      'Loop khas lagu ini. Tidak ada di daftar progresi chord.';

  @override
  String get progressionsPageAllGenres => 'Semua';

  @override
  String get progressionsPageGenres => 'Genre';
}
