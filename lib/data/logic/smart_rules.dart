import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'labels.dart' show styleFamilyValue;
import 'mood_instrument_tags.dart';
import 'old_sound_tags.dart';
import 'song_facts.dart';
import 'song_sort.dart';

/// Smart playlists' rules (design `tonal-rules.js`): the model and its JSON codec. A song must
/// match every rule; one rule may hold several values, and then any of them is enough
/// ("Language is Japanese or Korean"), unless the rule asks for all of them ("Mood is happy and
/// party"). Matching is in `smart_rule_matching.dart`.

/// What a rule's values look like.
enum SmartValueKind {
  /// Values picked from a long list with a search field (styles, keys, artists …).
  list,

  /// Values picked from a short fixed list ([SmartField.choices]).
  choice,

  /// One whole number, or two for [SmartOp.between].
  number,
}

/// The operators. Their [jsonName]s are stored: renaming one breaks saved rules and backups.
enum SmartOp {
  /// "is": any of the values.
  isAny('is'),

  /// "is not": none of the values.
  isNot('isNot'),

  /// "has" (Instrument): any of the values.
  has('has'),

  /// "has no" (Instrument): none of the values.
  hasNo('hasNo'),

  /// "is in" (Folder): in any of the folders or their sub-folders.
  isIn('isIn'),

  /// "is not in" (Folder).
  isNotIn('isNotIn'),

  /// BPM "below" n (n not included).
  below('below'),

  /// BPM "n or more".
  orMore('orMore'),

  /// BPM, Year and Length "between" two numbers, both included, in either order.
  between('between'),

  /// Year "before" n (n not included).
  before('before'),

  /// Year "from" n (n included).
  from('from'),

  /// Play count "more than" n (n not included).
  moreThan('moreThan'),

  /// Play count "fewer than" n (n not included).
  fewerThan('fewerThan'),

  /// Length "longer than" n seconds (n not included).
  longerThan('longerThan'),

  /// Length "shorter than" n seconds (n not included).
  shorterThan('shorterThan');

  const SmartOp(this.jsonName);

  final String jsonName;

  /// "is not", "has no" and "is not in": the rule matches songs that do NOT have any of the
  /// values. Number operators have no negative form.
  bool get isNegative => this == isNot || this == hasNo || this == isNotIn;

  /// Whether the rule needs a second number ("between 100 and 130").
  bool get needsTwoNumbers => this == between;

  static SmartOp? fromJsonName(Object? name) =>
      values.where((op) => op.jsonName == name).firstOrNull;
}

/// Values of the Vocals and Favourite rules.
abstract final class SmartYesNo {
  static const String yes = 'yes';
  static const String no = 'no';
  static const List<String> values = [yes, no];
}

/// Values of the Rating rule, in the design's order. Their names are stored.
enum SmartRating {
  fiveStars,
  fourOrMore,
  threeOrMore,
  twoOrMore,

  /// Any rating (1 star or more).
  rated,

  /// No rating at all.
  notRated;

  /// Whether a song with [stars] (null = not rated) matches.
  bool matches(int? stars) => switch (this) {
    fiveStars => stars != null && stars >= 5,
    fourOrMore => stars != null && stars >= 4,
    threeOrMore => stars != null && stars >= 3,
    twoOrMore => stars != null && stars >= 2,
    rated => stars != null,
    notRated => stars == null,
  };
}

/// The 17 rule fields, in the "Add a rule" sheet's order: the AI tags first, then "Your files
/// and listening". Their names are stored: renaming one breaks saved rules and backups.
enum SmartField {
  style(ai: true, kind: SmartValueKind.list, ops: [SmartOp.isAny, SmartOp.isNot]),
  mood(ai: true, kind: SmartValueKind.choice, ops: [SmartOp.isAny, SmartOp.isNot]),
  energy(ai: true, kind: SmartValueKind.choice, ops: [SmartOp.isAny, SmartOp.isNot]),
  instrument(ai: true, kind: SmartValueKind.choice, ops: [SmartOp.has, SmartOp.hasNo]),
  bpm(ai: true, kind: SmartValueKind.number, ops: [SmartOp.below, SmartOp.orMore, SmartOp.between]),
  key(ai: true, kind: SmartValueKind.list, ops: [SmartOp.isAny, SmartOp.isNot]),
  vocals(ai: true, kind: SmartValueKind.choice, ops: [SmartOp.isAny], oneValue: true),
  language(ai: true, kind: SmartValueKind.list, ops: [SmartOp.isAny, SmartOp.isNot]),
  artist(kind: SmartValueKind.list, ops: [SmartOp.isAny, SmartOp.isNot]),
  album(kind: SmartValueKind.list, ops: [SmartOp.isAny, SmartOp.isNot]),
  folder(kind: SmartValueKind.list, ops: [SmartOp.isIn, SmartOp.isNotIn]),

  /// Of the songs with chords. Needs no AI tags: chords are worked out song by song, when asked.
  progression(kind: SmartValueKind.list, ops: [SmartOp.isAny, SmartOp.isNot]),
  year(kind: SmartValueKind.number, ops: [SmartOp.before, SmartOp.from, SmartOp.between]),

  /// In whole seconds, as the app shows lengths. Picked with a slider, which also picks the operator.
  length(
    kind: SmartValueKind.number,
    ops: [SmartOp.longerThan, SmartOp.shorterThan, SmartOp.between],
  ),
  plays(kind: SmartValueKind.number, ops: [SmartOp.moreThan, SmartOp.fewerThan]),
  liked(kind: SmartValueKind.choice, ops: [SmartOp.isAny], oneValue: true),
  rating(kind: SmartValueKind.choice, ops: [SmartOp.isAny], oneValue: true);

  const SmartField({required this.kind, required this.ops, this.ai = false, this.oneValue = false});

  /// Needs AI tags: can't be picked while the AI features are off, and only analysed songs can
  /// match a playlist with such a rule.
  final bool ai;
  final SmartValueKind kind;

  /// The operators the rule sheet offers, the first being a new rule's.
  final List<SmartOp> ops;

  /// Only one value may be picked (a radio button, not checkboxes).
  final bool oneValue;

  /// The rule may ask for "All of these" ([SmartRule.needsAll]).
  bool get canNeedAll => this == mood;

  /// What the user did with the song in the app, not a fact from its file.
  bool get isFromUser => this == plays || this == liked || this == rating;

  /// The stored values of a [SmartValueKind.choice] field, in the design's order; null for the
  /// other kinds (their values come from the library).
  List<String>? get choices => switch (this) {
    mood => [for (final m in SongMood.values) m.name],
    energy => [for (final e in SongEnergy.values) e.name],
    instrument => [for (final t in InstrumentTag.values) t.name],
    vocals || liked => SmartYesNo.values,
    rating => [for (final r in SmartRating.values) r.name],
    _ => null,
  };
}

/// One rule. List and choice rules use [values]; number rules use [number], and [secondNumber]
/// for [SmartOp.between].
///
/// Stored values never name a song by id, so rules survive rescans and backups: styles are full
/// labels ("Classical---Baroque"; any style with the same short name matches) or a whole family
/// ("Electronic---", see `styleFamilyValue`), languages are codes
/// ("ja"), moods, energy and Instrument tags their enum
/// names, keys as "C major", folders as a song's `relativePath` ("Music/K-Pop/"), artists and
/// albums as plain text, chord progressions the ids of their names ("axis"; one that this app does not
/// know is kept and matches no song), Vocals and Favourite "yes"/"no", Rating a [SmartRating] name.
@immutable
class SmartRule {
  const SmartRule({
    required this.field,
    required this.op,
    this.values = const [],
    this.needsAll = false,
    this.number,
    this.secondNumber,
  });

  final SmartField field;
  final SmartOp op;
  final List<String> values;

  /// "All of these" is picked. Only [matchesAll] says whether it applies.
  final bool needsAll;
  final int? number;
  final int? secondNumber;

  /// A new rule as the design starts it: Tempo "below 100", Play count "more than 10", Year
  /// "from 2015", Rating "4 stars or more"; the others empty with the first operator.
  factory SmartRule.start(SmartField field) => switch (field) {
    SmartField.bpm => const SmartRule(field: SmartField.bpm, op: SmartOp.below, number: 100),
    SmartField.plays => const SmartRule(field: SmartField.plays, op: SmartOp.moreThan, number: 10),
    SmartField.year => const SmartRule(field: SmartField.year, op: SmartOp.from, number: 2015),
    SmartField.rating => SmartRule(
      field: SmartField.rating,
      op: SmartOp.isAny,
      values: [SmartRating.fourOrMore.name],
    ),
    _ => SmartRule(field: field, op: field.ops.first),
  };

  /// A song must have every value, not just one. "All of these" means something only with two or
  /// more values, and not for "is not", which always means none of them.
  bool get matchesAll => needsAll && field.canNeedAll && !op.isNegative && values.length > 1;

  /// Finished: the operator fits the field, and it has a value (or its numbers).
  bool get isReady {
    if (!field.ops.contains(op)) return false;
    if (field.kind == SmartValueKind.number) {
      return number != null && (!op.needsTwoNumbers || secondNumber != null);
    }
    if (values.isEmpty) return false;
    return !field.oneValue || values.length == 1;
  }

  SmartRule copyWith({
    SmartOp? op,
    List<String>? values,
    bool? needsAll,
    int? Function()? number,
    int? Function()? secondNumber,
  }) => SmartRule(
    field: field,
    op: op ?? this.op,
    values: values ?? this.values,
    needsAll: needsAll ?? this.needsAll,
    number: number == null ? this.number : number(),
    secondNumber: secondNumber == null ? this.secondNumber : secondNumber(),
  );

  @override
  bool operator ==(Object other) =>
      other is SmartRule &&
      other.field == field &&
      other.op == op &&
      listEquals(other.values, values) &&
      other.needsAll == needsAll &&
      other.number == number &&
      other.secondNumber == secondNumber;

  @override
  int get hashCode =>
      Object.hash(field, op, Object.hashAll(values), needsAll, number, secondNumber);

  @override
  String toString() =>
      'SmartRule(${field.name} ${op.jsonName} '
      '${field.kind == SmartValueKind.number ? '$number${secondNumber == null ? '' : '–$secondNumber'}' : values}${matchesAll ? ' all' : ''})';
}

/// Whether any finished rule of [rules] uses AI tags.
bool smartRulesUseAiTags(Iterable<SmartRule> rules) =>
    rules.any((rule) => rule.isReady && rule.field.ai);

/// Whether any finished rule of [rules] looks at the songs' chord progressions.
bool smartRulesUseProgressions(Iterable<SmartRule> rules) =>
    rules.any((rule) => rule.isReady && rule.field == SmartField.progression);

/// Why a smart playlist's count says "so far": more songs may match later.
enum SmartSoFar {
  /// Analysis is running and a rule uses AI tags.
  analysis,

  /// A rule uses chord progressions, and some songs with chords still wait for their names.
  progressions,

  /// The same, but working the names out failed: nothing is at work on them now.
  progressionsFailed,
}

/// Null: the count is final. [isWaitingForProgressions]: some songs with chords have no names yet.
SmartSoFar? smartSoFarOf(
  Iterable<SmartRule> rules, {
  required bool isAnalysisRunning,
  required bool isWaitingForProgressions,
  required bool hasProgressionsFailed,
}) {
  if (isWaitingForProgressions && smartRulesUseProgressions(rules)) {
    return hasProgressionsFailed ? SmartSoFar.progressionsFailed : SmartSoFar.progressions;
  }
  return isAnalysisRunning && smartRulesUseAiTags(rules) ? SmartSoFar.analysis : null;
}

/// A saved smart playlist.
@immutable
class SmartPlaylist {
  const SmartPlaylist({
    required this.id,
    required this.name,
    required this.rules,
    required this.createdAt,
    required this.updatedAt,
    this.sort,
  });

  final int id;
  final String name;
  final List<SmartRule> rules;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// How its page is sorted; null until the user picks one.
  final SongSortChoice? sort;

  bool get usesAiTags => smartRulesUseAiTags(rules);
  bool get usesProgressions => smartRulesUseProgressions(rules);

  /// Without the AI features, one with an AI rule can only be edited and deleted.
  bool worksWith({required bool isAiOn}) => isAiOn || !usesAiTags;

  @override
  bool operator ==(Object other) =>
      other is SmartPlaylist &&
      other.id == id &&
      other.name == name &&
      listEquals(other.rules, rules) &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(rules), createdAt, updatedAt, sort);

  @override
  String toString() => 'SmartPlaylist($id, $name, $rules)';
}

// ---------------------------------------------------------------------------------------------
// JSON
// ---------------------------------------------------------------------------------------------

/// The version of the rules JSON this app writes. A newer app may add fields, operators and
/// values: this one drops the ones it does not know (and a rule left without values), so it can
/// still open a newer backup.
const int smartRulesJsonVersion = 1;

/// One rule as JSON: `{"field":"language","op":"is","values":["ja","ko"]}`,
/// `{"field":"mood","op":"is","values":["happy","party"],"all":true}`,
/// `{"field":"bpm","op":"below","number":100}`, `{"field":"bpm","op":"between","from":100,"to":130}`.
Map<String, Object?> smartRuleToJson(SmartRule rule) => {
  'field': rule.field.name,
  'op': rule.op.jsonName,
  if (rule.field.kind != SmartValueKind.number) 'values': rule.values,
  if (rule.matchesAll) 'all': true,
  if (rule.field.kind == SmartValueKind.number && rule.op.needsTwoNumbers) ...{
    'from': rule.number,
    'to': rule.secondNumber,
  } else if (rule.field.kind == SmartValueKind.number)
    'number': rule.number,
};

/// Reads one rule; null when it can't be used by this app (unknown field or operator, no known
/// value left, a missing number).
SmartRule? smartRuleFromJson(Object? json) {
  if (json is! Map) return null;
  final field = SmartField.values.asNameMap()[json['field']];
  final op = SmartOp.fromJsonName(json['op']);
  if (field == null || op == null || !field.ops.contains(op)) return null;
  SmartRule rule;
  if (field.kind == SmartValueKind.number) {
    final two = op.needsTwoNumbers;
    rule = SmartRule(
      field: field,
      op: op,
      number: _int(two ? json['from'] : json['number']),
      secondNumber: two ? _int(json['to']) : null,
    );
  } else {
    final raw = json['values'];
    final choices = field.choices;
    final values = <String>[
      if (raw is List)
        for (final value in raw.take(maxSmartRuleValues))
          if (value is String && value.isNotEmpty && (choices == null || choices.contains(value)))
            value,
    ];
    rule = SmartRule(
      field: field,
      op: op,
      values: field.oneValue ? values.take(1).toList() : values.toSet().toList(),
      needsAll: json['all'] == true,
    );
    if (!rule.matchesAll) rule = rule.copyWith(needsAll: false);
  }
  return rule.isReady ? rule : null;
}

/// `1e999` in a file is read as infinity, which has no whole number.
int? _int(Object? value) => value is num && value.isFinite ? value.round() : null;

/// [rules] as a JSON list (backups write this list).
List<Map<String, Object?>> smartRulesToJson(Iterable<SmartRule> rules) => [
  for (final rule in rules) smartRuleToJson(rule),
];

/// Most rules read for one playlist. Each is tried on every song, and a backup from somebody else could hold
/// hundreds of thousands.
const int maxSmartRules = 1000;

/// Most values read for one rule, such as artists.
const int maxSmartRuleValues = 10000;

/// Reads a JSON list of rules, dropping the ones this app can't use. Old Sound rules become Mood
/// and Style rules with the same meaning.
List<SmartRule> smartRulesFromJson(Object? json) {
  if (json is! List) return const [];
  final rules = <SmartRule>[];
  final fromSound = <SmartRule>[];
  for (final entry in json.take(maxSmartRules)) {
    if (entry is Map && entry['field'] == oldSoundKindName) {
      fromSound.addAll(_rulesOfOldSoundRule(entry));
    } else if (smartRuleFromJson(entry) case final rule?) {
      rules.add(rule);
    }
  }
  for (final rule in fromSound) {
    _addOrMerge(rules, rule);
  }
  return rules;
}

/// An old Sound rule (`{"field":"sound","op":"is","values":["party","electronic"]}`): Party and
/// Acoustic are moods, and Electronic is the Electronic style family.
///
/// "is not" meant none of them, so it can be a Mood rule and a Style rule. "is" meant any of them,
/// and "this mood or that style" is no rule: then Electronic is dropped, which can only take songs
/// out of the playlist, never let others in.
List<SmartRule> _rulesOfOldSoundRule(Map<Object?, Object?> json) {
  final op = SmartOp.fromJsonName(json['op']);
  final tags = json['values'];
  if (op == null || !SmartField.mood.ops.contains(op) || tags is! List) return const [];
  final moods = {for (final tag in tags.whereType<String>()) ?moodOfOldSoundTag(tag)?.name};
  final keepsElectronic = tags.contains(oldElectronicTag) && (moods.isEmpty || op.isNegative);
  return [
    if (moods.isNotEmpty) SmartRule(field: SmartField.mood, op: op, values: moods.toList()),
    if (keepsElectronic)
      SmartRule(field: SmartField.style, op: op, values: [styleFamilyValue(_electronicGroup)]),
  ];
}

const String _electronicGroup = 'Electronic';

/// Adds [added] to [rules], as part of the rule on the same field when one rule can say exactly
/// the same: two "is not" lists, or two "is" moods ("happy" and "party" as "All of these").
/// Otherwise both stay: a song must match every rule, so two rules on one field keep the meaning,
/// and the builder shows and edits each.
void _addOrMerge(List<SmartRule> rules, SmartRule added) {
  for (final (index, rule) in rules.indexed) {
    if (rule.field != added.field) continue;
    final bothNegative = rule.op.isNegative && added.op.isNegative;
    bool needsEvery(SmartRule r) => !r.op.isNegative && (r.matchesAll || r.values.length == 1);
    final bothNeedEvery = rule.field.canNeedAll && needsEvery(rule) && needsEvery(added);
    if (!bothNegative && !bothNeedEvery) continue;
    final values = {...rule.values, ...added.values}.toList();
    rules[index] = rule.copyWith(values: values, needsAll: bothNeedEvery && values.length > 1);
    return;
  }
  rules.add(added);
}

/// The `smart_playlists.rules_json` column: `{"version":1,"rules":[…]}`.
String smartRulesToJsonText(Iterable<SmartRule> rules) =>
    jsonEncode({'version': smartRulesJsonVersion, 'rules': smartRulesToJson(rules)});

/// Reads the `rules_json` column (a bare list is read too). Text that is not JSON gives no rules.
List<SmartRule> smartRulesFromJsonText(String text) {
  final Object? json;
  try {
    json = jsonDecode(text);
  } on FormatException {
    return const [];
  }
  return smartRulesFromJson(json is Map ? json['rules'] : json);
}
