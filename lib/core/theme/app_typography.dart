import 'package:flutter/material.dart';

/// Font families bundled in assets/fonts (licences in assets/fonts/LICENSES.md).
abstract final class AppFonts {
  /// Display text: titles, headings, big numbers (variable, weights 500–800).
  static const String display = 'Figtree';

  /// Body text, labels, buttons (variable, weights 300–700).
  static const String body = 'RobotoFlex';

  /// Figtree has no Cyrillic: Russian titles use the body font. For what neither has (Chinese,
  /// Japanese, Korean, Hindi) Android picks one of its own fonts by itself. Naming "Noto Sans CJK
  /// JP" here does nothing: its fonts.xml gives the fallback fonts no name.
  static const List<String> displayFallback = [body];

  /// Numbers that change (times, counts, BPM, dB) use tabular figures.
  static const List<FontFeature> tabularFigures = [FontFeature.tabularFigures()];
}

/// Weights the design uses between Flutter's named ones (variable fonts take any weight).
abstract final class AppFontWeights {
  static const FontWeight semiBoldPlus = FontWeight(650);

  /// The wordmark "Suzu".
  static const FontWeight wordmark = FontWeight(750);
}

/// The wordmark "Suzu": Figtree 750, −0.02 em, one line as high as the letters (the brand design).
TextStyle _wordmark(double size) =>
    _display(size, size, AppFontWeights.wordmark, letterSpacing: -0.02 * size);

TextStyle _display(double size, double lineHeight, FontWeight weight, {double letterSpacing = 0}) =>
    TextStyle(
      fontFamily: AppFonts.display,
      fontFamilyFallback: AppFonts.displayFallback,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
    );

TextStyle _body(double size, double lineHeight, FontWeight weight, {double letterSpacing = 0}) =>
    TextStyle(
      fontFamily: AppFonts.body,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
    );

/// The Material 3 text roles mapped as spec §1.3 says. Colours come from the colour scheme.
TextTheme buildAppTextTheme() => TextTheme(
  // Big number (Stats).
  displayMedium: _display(56, 56, FontWeight.w800),
  // Large page title: Library, Playlists, Search, Settings, Stats, list pages. −0.01 em.
  displaySmall: _display(34, 39, FontWeight.w700, letterSpacing: -0.34),
  // Mix page title.
  headlineMedium: _display(28, 34, FontWeight.w700),
  // Sheet title; Now playing title.
  headlineSmall: _display(22, 28, FontWeight.w700),
  // Section heading: "Recently played", "Your library".
  titleLarge: _display(20, 25, FontWeight.w700),
  // Group heading (queue, search): "Up next", "Songs".
  titleMedium: _display(17, 22, FontWeight.w700),
  // Small section heading: Home "Favourites", AI row titles.
  titleSmall: _display(15, 20, AppFontWeights.semiBoldPlus),
  // Row title.
  bodyLarge: _body(15, 20, FontWeight.w500),
  // Body and notes.
  bodyMedium: _body(14, 20, FontWeight.w400),
  // Caption: times, counts, hints.
  bodySmall: _body(12, 16, FontWeight.w400),
  // Button label, +0.01 em.
  labelLarge: _body(14, 20, FontWeight.w600, letterSpacing: 0.14),
  // Navigation label; tag chip label.
  labelMedium: _body(12, 16, FontWeight.w500),
  // Small caps label ("NOW PLAYING"): the caller upper-cases the text. +0.04 em.
  labelSmall: _body(12, 16, AppFontWeights.semiBoldPlus, letterSpacing: 0.48),
);

/// Text styles the design names that have no Material 3 role of their own.
@immutable
class AppTextStyles extends ThemeExtension<AppTextStyles> {
  const AppTextStyles({
    required this.topBarTitle,
    required this.mainTabTitle,
    required this.pageBarTitle,
    required this.rowTitle,
    required this.rowSubtitle,
    required this.rowTrailing,
    required this.cardTitle,
    required this.miniPlayerTitle,
    required this.miniPlayerArtist,
    required this.tagChip,
    required this.filterChip,
    required this.groupLabel,
    required this.note,
    required this.emptyStateTitle,
    required this.wordmarkTopBar,
    required this.wordmarkWelcome,
    required this.wordmarkAbout,
    required this.statsSection,
    required this.statsCardTitle,
    required this.statsBigNumber,
    required this.caption,
    required this.body13,
    required this.sliderEnds,
    required this.tag,
    required this.groupHeading,
    required this.searchField,
    required this.tempoNumber,
    required this.mapSignName,
    required this.mapSignSongs,
    required this.mapSignNumbers,
    required this.mapSmallSign,
    required this.mapInsideSign,
    required this.mapKindTitle,
    required this.mapHint,
    required this.mapNote,
  });

  factory AppTextStyles.standard() => AppTextStyles(
    topBarTitle: _display(20, 24, AppFontWeights.semiBoldPlus),
    mainTabTitle: _display(22, 26.4, AppFontWeights.semiBoldPlus),
    pageBarTitle: _display(22, 28, FontWeight.w600),
    rowTitle: _body(15, 20, FontWeight.w500),
    rowSubtitle: _body(13, 18, FontWeight.w400),
    rowTrailing: _body(13, 18, FontWeight.w400).copyWith(fontFeatures: AppFonts.tabularFigures),
    cardTitle: _display(14, 19, FontWeight.w600),
    miniPlayerTitle: _body(14, 19, FontWeight.w600),
    miniPlayerArtist: _body(12, 16, FontWeight.w400),
    tagChip: _body(13, 18, FontWeight.w500),
    filterChip: _body(14, 20, FontWeight.w500),
    groupLabel: _body(13, 18, AppFontWeights.semiBoldPlus, letterSpacing: 0.26),
    note: _body(13, 18, FontWeight.w400),
    emptyStateTitle: _display(18, 23, AppFontWeights.semiBoldPlus),
    wordmarkTopBar: _wordmark(24),
    wordmarkWelcome: _wordmark(34),
    wordmarkAbout: _wordmark(32),
    statsSection: _display(20, 25, FontWeight.w700),
    statsCardTitle: _display(16, 22, AppFontWeights.semiBoldPlus),
    statsBigNumber: _display(34, 37.4, FontWeight.w700),
    caption: _body(12, 17, FontWeight.w400),
    body13: _body(13, 19, FontWeight.w400),
    sliderEnds: _body(12, 16, FontWeight.w400).copyWith(fontFeatures: AppFonts.tabularFigures),
    tag: _body(11, 16, FontWeight.w600),
    groupHeading: _display(18, 22.5, FontWeight.w700),
    searchField: _body(16, 20, FontWeight.w400),
    tempoNumber: _display(32, 32, FontWeight.w700),
    mapSignName: _display(12.5, 15, AppFontWeights.semiBoldPlus),
    mapSignSongs: _body(12, 15, FontWeight.w500),
    mapSignNumbers: _body(12, 15, FontWeight.w700),
    mapSmallSign: _display(11.5, 13.8, FontWeight.w600),
    mapInsideSign: _display(13, 16.25, AppFontWeights.semiBoldPlus),
    mapKindTitle: _display(17, 21.25, AppFontWeights.semiBoldPlus),
    mapHint: _display(15, 19.5, FontWeight.w600),
    mapNote: _body(13, 18.2, FontWeight.w400),
  );

  /// Top bar title after scroll: Figtree 650, 20 / 24.
  final TextStyle topBarTitle;

  /// Top bar title on the 4 main tabs, always shown: Figtree 650, 22 / 26.4.
  final TextStyle mainTabTitle;

  /// Page bar title (Queue, Sound, Settings sub-pages): Figtree 600, 22 / 28.
  final TextStyle pageBarTitle;

  /// Song row title: Roboto Flex 500, 15 / 20.
  final TextStyle rowTitle;

  /// Song row subtitle: Roboto Flex 400, 13 / 18.
  final TextStyle rowSubtitle;

  /// Song row duration: 13 dp, tabular figures.
  final TextStyle rowTrailing;

  /// Album card title: Figtree 600, 14 / 19.
  final TextStyle cardTitle;

  final TextStyle miniPlayerTitle;
  final TextStyle miniPlayerArtist;

  /// AI tag chip: 13 dp.
  final TextStyle tagChip;

  /// Filter chip: 14 dp.
  final TextStyle filterChip;

  /// Settings group label ("Library"), in `primary`.
  final TextStyle groupLabel;

  /// Notes under sections: 13 / 18.
  final TextStyle note;

  final TextStyle emptyStateTitle;

  /// The wordmark "Suzu" at the top of Home (24), on Welcome (34) and on About (32).
  final TextStyle wordmarkTopBar;
  final TextStyle wordmarkWelcome;
  final TextStyle wordmarkAbout;

  /// Stats section heading ("Listening"): Figtree 700, 20 / 25.
  final TextStyle statsSection;

  /// Stats card title ("Top artists"): Figtree 650, 16 / 22.
  final TextStyle statsCardTitle;

  /// Stats big number ("4 h 12 min"): Figtree 700, 34 / 37.4.
  final TextStyle statsBigNumber;

  /// Notes and captions: Roboto Flex 400, 12 / 17 (Sound's `.snd-cap`, `.snd-foot`).
  final TextStyle caption;

  /// Body text: Roboto Flex 400, 13 / 19 (Sound's `.snd-hint`).
  final TextStyle body13;

  /// Slider end marks: Roboto Flex 400, 11 / 14, tabular figures.
  final TextStyle sliderEnds;

  /// Small tag ("Added by you"): Roboto Flex 600, 11 / 16.
  final TextStyle tag;

  /// Group heading with a count under it (Queue's "Up next"): Figtree 700, 18 / 22.5.
  final TextStyle groupHeading;

  /// The text typed in a search field: Roboto Flex 400, 16 / 20.
  final TextStyle searchField;

  /// A number typed in a big field (the tempo in Fix tempo): Figtree 700, 32 / 32.
  final TextStyle tempoNumber;

  /// A sign in the music map's town ("J-pop" over "127 songs"): Figtree 650, 12.5 / 15 and
  /// Roboto Flex 500, 12 / 15.
  final TextStyle mapSignName;
  final TextStyle mapSignSongs;

  /// The stop numbers of a walk on a sign ("2 · 4"): Roboto Flex 700, 12 / 15.
  final TextStyle mapSignNumbers;

  /// The one-line sign of a neighbourhood with 1 or 2 songs ("Latin 2"): Figtree 600, 11.5 / 13.8.
  final TextStyle mapSmallSign;

  /// Music map, the sign of the open neighbourhood: Figtree 650, 13 / 16.25.
  final TextStyle mapInsideSign;

  /// Music map, the open neighbourhood's name in the bar: Figtree 650, 17 / 21.25.
  final TextStyle mapKindTitle;

  /// The bar under the town ("Tap a neighbourhood to visit it"): Figtree 600, 15 / 19.5.
  final TextStyle mapHint;

  /// The note over the town ("208 of 631 songs are on the map so far."): Roboto Flex 400, 13 / 18.2.
  final TextStyle mapNote;

  @override
  AppTextStyles copyWith() => this;

  @override
  AppTextStyles lerp(AppTextStyles? other, double t) => t < 0.5 || other == null ? this : other;
}

/// Now playing's lyrics mode (spec §4.10, design `.ll`, `.ll-tr`, `.ll.still`, `.lyr-none`).
abstract final class AppLyricsText {
  /// A synced lyric line.
  static final TextStyle line = _display(24, 31, FontWeight.w700, letterSpacing: -0.12);

  /// `.lc`: a chord's name above a word.
  static final TextStyle chordName = _display(17, 22, AppChordsText.nameWeight);

  /// The translation under a line.
  static final TextStyle translation = _body(15, 21, FontWeight.w500);

  /// A line of lyrics without timing (a still list).
  static final TextStyle plainLine = _display(22, 29, FontWeight.w700, letterSpacing: -0.11);

  /// "No lyrics for this song".
  static final TextStyle noneTitle = _display(20, 26, AppFontWeights.semiBoldPlus);

  /// The notes and status lines of "No lyrics for this song".
  static final TextStyle note = _body(14, 20, FontWeight.w400);

  /// The title and artist beside the small cover in lyrics mode.
  static final TextStyle compactTitle = _display(18, 23, FontWeight.w700);
  static final TextStyle slimTitle = _display(16, 20, FontWeight.w700);
  static final TextStyle compactArtist = _body(13, 18, FontWeight.w400);

  /// The source line under the lyrics ("Lyrics from LRCLIB").
  static final TextStyle sourceLine = _body(12, 16, FontWeight.w400);
}

/// Now playing's text sizes from the design (tonal-app.css `.np-*`, tonal-nowplaying.css) that
/// have no app-wide role yet.
abstract final class NowPlayingText {
  /// `.np-title`: Figtree 700 24/30.
  static final TextStyle title = _display(24, 30, FontWeight.w700);

  /// `.np-artist`: 15/21, weight 400.
  static final TextStyle artist = _body(15, 21, FontWeight.w400);

  /// `.np-from b`: the list name, Figtree 600 14/19.
  static final TextStyle listName = _display(14, 19, FontWeight.w600);

  /// `.q-btn`: the quick action labels, 11 px weight 400.
  static final TextStyle quickLabel = _body(11, 15, FontWeight.w400);

  /// The Karaoke and Translation chips' labels, 13 px weight 400 (`.np-ltools .chip`).
  static final TextStyle chipLabel = _body(13, 18, FontWeight.w400);
}

/// The user's own note on a song, always in italics (design tonal-memories.css).
abstract final class AppNoteText {
  /// `.mm-info-t`: the card on Song info.
  static final TextStyle card = _quote(16, 22.4);

  /// `.np-note`: beside the style chip on Now playing, with lines as high as the chip's.
  static final TextStyle playing = _quote(13, 18);

  static TextStyle _quote(double size, double lineHeight) =>
      _display(size, lineHeight, FontWeight.w500).copyWith(fontStyle: FontStyle.italic);
}

/// The sheet "EQ & FX" (design tonal-fx.css).
abstract final class AppEffectsText {
  static final TextStyle barTitle = _display(20, 24, FontWeight.w700);
  static final TextStyle barLine = _body(13, 18, FontWeight.w400);
  static final TextStyle clear = _body(14, 20, AppFontWeights.semiBoldPlus);
  static final TextStyle hint = _body(14, 20, FontWeight.w400);
  static final TextStyle tileName = _body(15, 20, FontWeight.w600);
  static final TextStyle tileAmount = _body(
    13,
    18,
    FontWeight.w400,
  ).copyWith(fontFeatures: AppFonts.tabularFigures);
  static final TextStyle tileAmountOn = tileAmount.copyWith(
    fontWeight: AppFontWeights.semiBoldPlus,
  );
  static final TextStyle monoLine = _body(13, 18, FontWeight.w400);
  static final TextStyle lastLine = _body(12, 17, FontWeight.w400);

  /// An effect's settings (design tonal-fx-more.css): "Lo-fi settings".
  static final TextStyle settingsTitle = _body(15, 20, AppFontWeights.semiBoldPlus);

  /// The note at the top of the settings, and the line under a setting's name.
  static final TextStyle settingsNote = _body(12, 16, FontWeight.w400);

  /// The name above a row of choices or beside a switch.
  static final TextStyle settingsLabel = _body(15, 20, FontWeight.w500);

  /// The save step (design tonal-fx-own.css): "Save as your own sound".
  static final TextStyle saveTitle = _display(17, 22, AppFontWeights.semiBoldPlus);

  /// "Reverb 40% · Hall" in "In this sound", and its name.
  static final TextStyle contentLine = _body(14, 20, FontWeight.w400);
  static final TextStyle contentName = _body(14, 20, FontWeight.w600);

  /// "24 / 30" at the name field.
  static final TextStyle nameCount = settingsNote.copyWith(fontFeatures: AppFonts.tabularFigures);
}

/// The chords view's text (design tonal-chords.css). Chord names have their own sizes for large text,
/// because a name must fit its place: they never grow with the text size by themselves.
abstract final class AppChordsText {
  /// Every chord name and progression number has this one weight, which is not bold (user, 2026-12-23).
  static const FontWeight nameWeight = FontWeight.w500;

  /// `.ch-nm`: Figtree, line height 1.08, −0.02 em, at the root's [size].
  static TextStyle name(double size) =>
      _display(size, size * 1.08, nameWeight, letterSpacing: size * -0.02);

  /// `.ch-bname`: a name in the strip.
  static TextStyle stripName(double size) =>
      _display(size, size * 1.08, nameWeight, letterSpacing: size * -0.01);

  /// A chord's Roman numeral under its name.
  static TextStyle numeral(double size) => _display(size, size * 1.08, nameWeight);

  /// `.ch-no`: "No chord" in place of the big name, and of the next one.
  static final TextStyle noChord = _display(36, 44, nameWeight);
  static final TextStyle nextNoChord = _display(20, 24, nameWeight);

  /// `.ch-sounds`.
  static final TextStyle soundsLike = _body(14, 20, FontWeight.w400);

  /// `.ch-lab`, `.ch-when`.
  static final TextStyle label = _body(13, 18, FontWeight.w400);
  static final TextStyle count = _body(
    13,
    18,
    FontWeight.w600,
  ).copyWith(fontFeatures: AppFonts.tabularFigures);

  /// `.ck-*`: Cards and Table. [cardLength] is drawn at 58%.
  static final TextStyle smallCount = _body(
    13,
    16,
    FontWeight.w600,
  ).copyWith(fontFeatures: AppFonts.tabularFigures);
  static final TextStyle cardCount = smallCount.copyWith(fontSize: 15, height: 20 / 15);
  static final TextStyle cardLength = smallCount.copyWith(fontSize: 22, height: 28 / 22);
  static final TextStyle landscapeCardLength = smallCount.copyWith(fontSize: 19, height: 24 / 19);
  static final TextStyle smallSoundsLike = _body(13, 16, FontWeight.w400);
  static final TextStyle cardNoChord = _display(32, 36, nameWeight);
  static final TextStyle cardNextNoChord = _display(18, 24, nameWeight);
  static final TextStyle bandNoChord = _display(24, 28, nameWeight);
  static final TextStyle bandNextNoChord = _display(15, 18, nameWeight);

  /// `.ck-dash`: a beat without a chord.
  static final TextStyle noChordDash = _body(18, 18, FontWeight.w400);

  /// `.ch-in[data-inst="names"] .ch-no`: "No chord" in Big letters.
  static final TextStyle bigNoChord = _display(48, 56, nameWeight);

  /// `.ch-note`: the line under the chords.
  static final TextStyle note = _body(12, 16, FontWeight.w400);

  /// `.pg-n`: a progression's numbers in the sheet "Chord progression", and in its card in Song info.
  static final TextStyle progressionNumbers = _progressionNumbers(24, 32);
  static final TextStyle progressionCardNumbers = _progressionNumbers(15, 21);

  static TextStyle _progressionNumbers(double size, double lineHeight) => _display(
    size,
    lineHeight,
    nameWeight,
    letterSpacing: size * 0.01,
  ).copyWith(fontFeatures: AppFonts.tabularFigures);

  /// `.pg-name`, `.pg-unnamed`.
  static final TextStyle progressionName = _body(15, 20, FontWeight.w600);
  static final TextStyle progressionNoName = _body(15, 20, FontWeight.w500);

  /// "(in F major)" after the name (design update 95).
  static final TextStyle progressionKey = _body(15, 20, FontWeight.w400);

  /// `.pg-chords > span` and `.pg-say.pg-on`.
  static final TextStyle progressionChords = _body(14, 20, FontWeight.w400);

  /// `.pg-now`.
  static final TextStyle progressionPlaying = _body(12, 16, FontWeight.w600);

  /// `.pj-ends` and `.pj-say`: under the line with a song's places.
  static final TextStyle progressionLineEnds = _body(
    12,
    16,
    FontWeight.w400,
  ).copyWith(fontFeatures: AppFonts.tabularFigures);
  static final TextStyle progressionLineWords = _body(
    13,
    18,
    FontWeight.w400,
  ).copyWith(fontFeatures: AppFonts.tabularFigures);

  /// `.ch-view b`: the words on a tile of the sheet.
  static final TextStyle tile = _body(15, 20, FontWeight.w600);

  /// `.ch-svg text`: numbers and letters in a drawn shape.
  static TextStyle inShape(double size) => _body(size, size, FontWeight.w700);
}

/// Your stats › Memories (design tonal-memories.css).
abstract final class AppMemoriesText {
  static final TextStyle pageTitle = _display(19, 22.8, FontWeight.w700);
  static final TextStyle pageTime = _body(12, 16, FontWeight.w400);
  static final TextStyle photoTitle = _italic(_display(15, 18.75, AppFontWeights.semiBoldPlus));
  static final TextStyle photoPlays = _body(12, 16, FontWeight.w400);
  static final TextStyle sentence = _body(14, 20, FontWeight.w400);
  static const FontWeight titleInSentence = FontWeight.w600;
  static final TextStyle small = _body(13, 18, FontWeight.w400);
  static final TextStyle moreCovers = _body(12, 12, FontWeight.w600);
  static final TextStyle quote = _italic(_display(16, 22.4, FontWeight.w500));
  static final TextStyle quoteSong = _body(12, 16, FontWeight.w400);
  static final TextStyle yearAgoTitle = _display(15, 18, AppFontWeights.semiBoldPlus);
  static final TextStyle yearAgoSong = _display(15, 19.5, FontWeight.w600);
  static final TextStyle yearAgoNote = _italic(_display(14, 19.6, FontWeight.w500));
  static final TextStyle notesHeading = _display(16, 20.8, AppFontWeights.semiBoldPlus);
  static final TextStyle notesCount = _body(12, 12, FontWeight.w600);
  static final TextStyle notesRow = _italic(_display(15, 20.25, FontWeight.w500));
  static final TextStyle notesRowSong = _body(12, 16, FontWeight.w400);
  static final TextStyle emptyTitle = _display(17, 22.1, AppFontWeights.semiBoldPlus);
  static final TextStyle emptyText = _body(14, 20, FontWeight.w400);

  static TextStyle _italic(TextStyle style) => style.copyWith(fontStyle: FontStyle.italic);
}
