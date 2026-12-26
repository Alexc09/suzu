import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/artist_name.dart';
import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/genre_name.dart';
import '../../../core/l10n/key_name.dart';
import '../../../core/l10n/language_name.dart';
import '../../../core/l10n/word_in_sentence.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/chords_icon.dart';
import '../../../data/chords/known_progressions.dart';
import '../../../data/chords/own_progressions_repository.dart' show allProgressionsProvider;
import '../../../data/config/tuning.dart' show SongTagTuning;
import '../../../data/logic/labels.dart' show shownStyleName, styleFamilyName, styleGroupSeparator;
import '../../../data/smart_playlist_providers.dart';
import '../../../shared/song_lists/progression_words.dart';
import '../../../shared/song_lists/style_search_names.dart';

/// Each field's icon (design `tonal-rules.js` FIELDS).
Widget smartFieldIcon(SmartField field) => switch (field) {
  SmartField.style => const Icon(AppIcons.graphicEq),
  SmartField.mood => const Icon(AppIcons.mood),
  SmartField.energy => const Icon(AppIcons.bolt),
  SmartField.instrument => const Icon(AppIcons.piano),
  SmartField.bpm => const Icon(AppIcons.speed),
  SmartField.key => const Icon(AppIcons.musicNote),
  SmartField.vocals => const Icon(AppIcons.mic),
  SmartField.language => const Icon(AppIcons.translate),
  SmartField.artist => const Icon(AppIcons.person),
  SmartField.album => const Icon(AppIcons.album),
  SmartField.folder => const Icon(AppIcons.folder),
  SmartField.progression => const ChordsIcon(),
  SmartField.year => const Icon(AppIcons.calendarMonth),
  SmartField.length => const Icon(AppIcons.timer),
  SmartField.plays => const Icon(AppIcons.trendingUp),
  SmartField.liked => const Icon(AppIcons.favorite),
  SmartField.rating => const Icon(AppIcons.starRate),
};

/// A rule in plain words, in three parts so the operator can be bold: "Mood" **is** "relaxed".
/// [op] is empty for "BPM 120 or more", [name] for "Longer than 3:00".
typedef SmartRuleParts = ({String name, String op, String value});

/// Private characters that no text of the app holds, one for each of the [SmartRuleParts].
const String _namePlace = '\uE000';
const String _opPlace = '\uE001';
const String _valuePlace = '\uE002';
final RegExp _placeOrWords = RegExp('[\uE000-\uE002]|[^\uE000-\uE002]+');

/// Smart playlist rules in plain words (design `tonal-rules.js` "rules in plain words").
class SmartWording {
  const SmartWording(this.l10n, this.progressions) : _isSpoken = false;

  const SmartWording._spoken(this.l10n, this.progressions) : _isSpoken = true;

  /// While building; elsewhere use the constructor.
  factory SmartWording.of(BuildContext context, WidgetRef ref) =>
      SmartWording(AppLocalizations.of(context), ref.watch(allProgressionsProvider));

  final AppLocalizations l10n;

  /// Those of the app and the user's own, for the words of one: "4-5-3-6 · Royal road".
  final List<KnownProgression> progressions;
  final bool _isSpoken;

  /// The same words for the screen reader: "1, flat 7, 4, Mixolydian vamp".
  SmartWording get spoken => SmartWording._spoken(l10n, progressions);

  /// "Tempo (BPM)", "Release year": the Add a rule sheet and the rule sheet's title.
  String fieldName(SmartField field) => l10n.smartFieldName(field.name);

  /// "BPM", "Year", "Played": the start of a rule, and the operator chips.
  String fieldWord(SmartField field) => l10n.smartFieldWord(field.name);

  String opWord(SmartOp op) => l10n.smartOpWord(op.jsonName);

  /// "Mood is not", "BPM between".
  String opChip(SmartField field, SmartOp op) => l10n.smartOpChip(fieldWord(field), opWord(op));

  /// A value as the rule sheet lists it: "Relaxed", "Yes, has singing", "Japanese",
  /// "Music (top folder)", "4 stars or more".
  String valueLabel(SmartField field, String value) => switch (field) {
    SmartField.style => switch (styleFamilyName(value)) {
      final genre? => genreName(l10n, genre),
      null => shownStyleName(value),
    },
    SmartField.mood => l10n.moodName(value),
    SmartField.energy => l10n.smartEnergyValue(value),
    SmartField.instrument => l10n.instrumentTagName(value),
    SmartField.vocals => value == SmartYesNo.yes ? l10n.smartVocalsYes : l10n.smartVocalsNo,
    SmartField.language => languageName(value, l10n),
    SmartField.folder => folderLabel(value),
    SmartField.liked => value == SmartYesNo.yes ? l10n.smartLikedYes : l10n.smartLikedNo,
    SmartField.rating => l10n.smartRatingValue(value),
    SmartField.progression =>
      _isSpoken
          ? spokenProgressionLine(l10n, value, progressions)
          : progressionLine(l10n, value, progressions),
    SmartField.artist => shownArtist(value, l10n.unknownArtist),
    SmartField.key => keyText(l10n, value),
    SmartField.album => value,
    SmartField.bpm || SmartField.year || SmartField.length || SmartField.plays => value,
  };

  /// A value inside a rule: mood, energy and instrument words are lower case ("Mood is
  /// relaxed"); Vocals and Favourite say yes or no; Rating "any" or "none"; a
  /// language's name is small where the app's language writes it so.
  String ruleValue(SmartField field, String value) => switch (field) {
    SmartField.mood => l10n.moodNameLower(value),
    SmartField.energy => l10n.smartEnergyValueLower(value),
    SmartField.instrument => l10n.instrumentTagNameLower(value),
    SmartField.language => languageNameInSentence(value, l10n),
    SmartField.vocals || SmartField.liked => value == SmartYesNo.yes ? l10n.smartYes : l10n.smartNo,
    SmartField.rating => l10n.smartRatingRuleValue(value),
    _ => valueLabel(field, value),
  };

  /// A folder as stored ("Music/K-Pop/") without its end slash; the top folder has a name.
  String folderLabel(String relativePath) {
    final trimmed = relativePath.endsWith('/')
        ? relativePath.substring(0, relativePath.length - 1)
        : relativePath;
    return trimmed.isEmpty || trimmed == '.' ? l10n.smartTopFolder : trimmed;
  }

  /// What the rule sheet's search finds [value] by, besides its [valueLabel]: for a style
  /// [styleSearchNames], for a whole family the genre by its name on the screen and the AI's own;
  /// for a key the English name.
  List<String> otherNames(SmartField field, String value) => switch (field) {
    SmartField.style => switch (styleFamilyName(value)) {
      final genre? => genreSearchNames(l10n, genre),
      null => styleSearchNames(l10n, value),
    },
    SmartField.key => [value],
    _ => const [],
  };

  /// The style group a style sits in ("Electronic" for "Electronic---House"), or null. A whole
  /// family ("Electronic---") sits in none. Show it with [genreName].
  static String? styleGroup(String styleLabel) {
    if (styleFamilyName(styleLabel) != null) return null;
    final at = styleLabel.indexOf(styleGroupSeparator);
    return at <= 0 ? null : styleLabel.substring(0, at);
  }

  /// Why a playlist with [rules] holds no song, when that is not just its rules: a rule that has only
  /// chord progressions that the user deleted, or that this version of the app does not know, or songs
  /// still to come ([soFar], [analysisText] while analysis runs). Null: no such reason.
  String? noMatchReason(
    List<SmartRule> rules,
    SmartSoFar? soFar, {
    required int waitingSongCount,
    required String analysisText,
  }) {
    final progressionRules = rules.where(
      (rule) => rule.isReady && rule.field == SmartField.progression,
    );
    // "Is not" too: SmartRuleMatcher.matches.
    final asksForDeleted = progressionRules.any(
      (rule) => rule.values.every((id) => isDeletedProgression(id, progressions)),
    );
    if (asksForDeleted) return l10n.progressionDeletedRule;
    final asksForUnknown = progressionRules.any(
      (rule) =>
          !rule.op.isNegative &&
          !rule.values.any((id) => isKnownProgression(l10n, id, progressions)),
    );
    if (asksForUnknown) return l10n.progressionUnknownRule;
    return switch (soFar) {
      SmartSoFar.progressions || SmartSoFar.progressionsFailed => progressionsWaitMessage(
        l10n,
        waitingSongCount,
        hasFailed: soFar == SmartSoFar.progressionsFailed,
      ),
      SmartSoFar.analysis => analysisText,
      null => null,
    };
  }

  SmartRuleParts parts(SmartRule rule) {
    final field = rule.field;
    final name = fieldWord(field);
    if (field == SmartField.length) return _lengthParts(rule);
    if (field.kind == SmartValueKind.number) {
      final number = rule.number ?? 0;
      if (field == SmartField.bpm && rule.op == SmartOp.orMore) {
        return (name: name, op: '', value: l10n.smartOrMoreValue(number));
      }
      final value = rule.op == SmartOp.between
          ? l10n.smartBetweenValue(number, rule.secondNumber ?? 0)
          : field == SmartField.plays
          ? l10n.smartTimes(number)
          : '$number';
      return (name: name, op: opWord(rule.op), value: value);
    }
    return (
      name: name,
      op: opWord(rule.op),
      // Each name once: an older rule can hold a style under both of its groups.
      value: {
        for (final v in rule.values) ruleValue(field, v),
      }.join(rule.matchesAll ? l10n.smartValuesAnd : l10n.smartValuesOr),
    );
  }

  /// "Longer than 3:00", "Shorter than 5:00" or "Length 3:00 to 5:00".
  SmartRuleParts _lengthParts(SmartRule rule) {
    final first = _length(rule.number ?? 0);
    return rule.op == SmartOp.between
        ? (
            name: fieldWord(rule.field),
            op: '',
            value: l10n.smartLengthRange(first, _length(rule.secondNumber ?? 0)),
          )
        : (name: '', op: opWord(rule.op), value: first);
  }

  /// What the Length slider's handles say: a rule's words without "Length", or "Any length".
  String lengthWords(SmartRule rule) {
    if (!rule.isReady) return l10n.smartLengthAny;
    final p = _lengthParts(rule);
    return p.op.isEmpty ? p.value : l10n.smartRuleWithoutName(p.op, p.value);
  }

  String _length(int seconds) =>
      _isSpoken ? spokenLength(seconds) : formatSongDuration(Duration(seconds: seconds));

  /// "3 minutes 30 seconds", for the screen reader.
  String spokenLength(int totalSeconds) {
    final length = Duration(seconds: totalSeconds);
    final minutes = length.inMinutes % Duration.minutesPerHour;
    final seconds = totalSeconds % Duration.secondsPerMinute;
    return [
      if (length.inHours > 0) l10n.smartSpokenHours(length.inHours),
      if (minutes > 0) l10n.smartSpokenMinutes(minutes),
      if (seconds > 0 || totalSeconds == 0) l10n.smartSpokenSeconds(seconds),
    ].join(' ');
  }

  /// "Language is Japanese or Korean", "Mood is happy and party".
  String ruleText(SmartRule rule) => _inOrder(parts(rule));

  /// [p] as one text, in the order of the app's language.
  String _inOrder(SmartRuleParts p) => switch (p) {
    (name: '', :final op, :final value) => l10n.smartRuleWithoutName(op, value),
    (:final name, op: '', :final value) => l10n.smartRuleWithoutOp(name, value),
    (:final name, :final op, :final value) => l10n.smartRule(name, op, value),
  };

  /// Finished rules joined: "Mood is relaxed · BPM below 110".
  String rulesText(Iterable<SmartRule> rules) => [
    for (final rule in rules)
      if (rule.isReady) ruleText(rule),
  ].join(l10n.smartRulesJoin);

  /// The rule with its operator in bold (and in [opColor] when given).
  TextSpan ruleSpan(SmartRule rule, {Color? opColor}) {
    final p = parts(rule);
    // Stand-ins for the parts, so the finished text shows where the language puts each.
    final places = _inOrder((
      name: p.name.isEmpty ? '' : _namePlace,
      op: p.op.isEmpty ? '' : _opPlace,
      value: _valuePlace,
    ));
    return TextSpan(
      children: [
        for (final piece in _placeOrWords.allMatches(places).map((match) => match[0]!))
          switch (piece) {
            _namePlace => TextSpan(text: p.name),
            _opPlace => TextSpan(
              text: p.op,
              style: TextStyle(fontWeight: FontWeight.w700, color: opColor),
            ),
            _valuePlace => TextSpan(
              text: p.value,
              semanticsLabel:
                  rule.field == SmartField.progression || rule.field == SmartField.length
                  ? spoken.parts(rule).value
                  : null,
            ),
            _ => TextSpan(text: piece),
          },
      ],
    );
  }

  /// The rule sheet's hint for [field] (empty when it has none). Year and Play count use the
  /// library's numbers, Chord progression how many songs have chords; Tempo uses the cut-offs of Song info's tempo words ([tempoWords]), so
  /// "slow" means the same in both.
  String hint(
    SmartField field,
    SmartLibrary library, {
    SongTagTuning tempoWords = const SongTagTuning(),
  }) => switch (field) {
    SmartField.year => l10n.smartYearHint(library.songsWithYearCount, library.songs.length),
    SmartField.progression => _progressionHint(library.progressions.songsWithChordsCount),
    SmartField.plays => library.hasPlays ? '' : l10n.smartNoPlays,
    SmartField.bpm => l10n.smartHintBpm(
      tempoWords.tempoMediumFromBpm.ceil(),
      tempoWords.tempoFastFromBpm.ceil(),
    ),
    _ => l10n.smartHint(field.name),
  };

  /// Empty without songs with chords: the sheet then says how to get them.
  String _progressionHint(int songsWithChordsCount) => songsWithChordsCount == 0
      ? ''
      : l10n.progressionRuleHint(
          progressionSongsNote(l10n, songsWithChordsCount, isInPlaylist: false),
        );
}
