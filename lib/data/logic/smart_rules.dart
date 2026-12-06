import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'song_facts.dart';
import 'sound_instrument_tags.dart';

/// Smart playlists' rules (design `tonal-rules.js`): the model and its JSON codec. A song must
/// match every rule; one rule may hold several values, and then any of them is enough
/// ("Language is Japanese or Korean"). Matching is in `smart_rule_matching.dart`.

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

  /// BPM and Year "between" two numbers, both included, in either order.
  between('between'),

  /// Year "before" n (n not included).
  before('before'),

  /// Year "from" n (n included).
  from('from'),

  /// Play count "more than" n (n not included).
  moreThan('moreThan'),

  /// Play count "fewer than" n (n not included).
  fewerThan('fewerThan');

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

/// The 16 rule fields, in the "Add a rule" sheet's order: the AI tags first, then "Your files
/// and listening". Their names are stored: renaming one breaks saved rules and backups.
enum SmartField {
  style(ai: true, kind: SmartValueKind.list, ops: [SmartOp.isAny, SmartOp.isNot]),
  mood(ai: true, kind: SmartValueKind.choice, ops: [SmartOp.isAny, SmartOp.isNot]),
  energy(ai: true, kind: SmartValueKind.choice, ops: [SmartOp.isAny, SmartOp.isNot]),
  sound(ai: true, kind: SmartValueKind.choice, ops: [SmartOp.isAny, SmartOp.isNot]),
  instrument(ai: true, kind: SmartValueKind.choice, ops: [SmartOp.has, SmartOp.hasNo]),
  bpm(ai: true, kind: SmartValueKind.number, ops: [SmartOp.below, SmartOp.orMore, SmartOp.between]),
  key(ai: true, kind: SmartValueKind.list, ops: [SmartOp.isAny, SmartOp.isNot]),
  vocals(ai: true, kind: SmartValueKind.choice, ops: [SmartOp.isAny], oneValue: true),
  language(ai: true, kind: SmartValueKind.list, ops: [SmartOp.isAny, SmartOp.isNot]),
  artist(kind: SmartValueKind.list, ops: [SmartOp.isAny, SmartOp.isNot]),
  album(kind: SmartValueKind.list, ops: [SmartOp.isAny, SmartOp.isNot]),
  folder(kind: SmartValueKind.list, ops: [SmartOp.isIn, SmartOp.isNotIn]),
  year(kind: SmartValueKind.number, ops: [SmartOp.before, SmartOp.from, SmartOp.between]),
  plays(kind: SmartValueKind.number, ops: [SmartOp.moreThan, SmartOp.fewerThan]),
  liked(kind: SmartValueKind.choice, ops: [SmartOp.isAny], oneValue: true),
  rating(kind: SmartValueKind.choice, ops: [SmartOp.isAny], oneValue: true);

  const SmartField({required this.kind, required this.ops, this.ai = false, this.oneValue = false});

  /// Needs AI tags: hidden while the AI features are off, and only analysed songs can match a
  /// playlist with such a rule.
  final bool ai;
  final SmartValueKind kind;

  /// The operators the rule sheet offers, the first being a new rule's.
  final List<SmartOp> ops;

  /// Only one value may be picked (a radio button, not checkboxes).
  final bool oneValue;

  /// The stored values of a [SmartValueKind.choice] field, in the design's order; null for the
  /// other kinds (their values come from the library).
  List<String>? get choices => switch (this) {
    mood => _moodChoices,
    energy => [for (final e in SongEnergy.values) e.name],
    sound => [for (final t in SoundTag.values) t.name],
    instrument => [for (final t in InstrumentTag.values) t.name],
    vocals || liked => SmartYesNo.values,
    rating => [for (final r in SmartRating.values) r.name],
    _ => null,
  };
}

/// The design lists moods as Happy, Sad, Relaxed, Aggressive.
final List<String> _moodChoices = [
  for (final m in [SongMood.happy, SongMood.sad, SongMood.relaxed, SongMood.aggressive]) m.name,
];

/// One rule. List and choice rules use [values]; number rules use [number], and [secondNumber]
/// for [SmartOp.between].
///
/// Stored values never name a song by id, so rules survive rescans and backups: styles are full
/// labels ("Classical---Baroque"; any style with the same short name matches), languages are codes
/// ("ja"), Sound and Instrument tags their names ("party", "violin"), mood and energy their enum
/// names, keys as "C major", folders as a song's `relativePath` ("Music/K-Pop/"), artists and
/// albums as plain text, Vocals and Favourite "yes"/"no", Rating a [SmartRating] name.
@immutable
class SmartRule {
  const SmartRule({
    required this.field,
    required this.op,
    this.values = const [],
    this.number,
    this.secondNumber,
  });

  final SmartField field;
  final SmartOp op;
  final List<String> values;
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
    int? Function()? number,
    int? Function()? secondNumber,
  }) => SmartRule(
    field: field,
    op: op ?? this.op,
    values: values ?? this.values,
    number: number == null ? this.number : number(),
    secondNumber: secondNumber == null ? this.secondNumber : secondNumber(),
  );

  @override
  bool operator ==(Object other) =>
      other is SmartRule &&
      other.field == field &&
      other.op == op &&
      listEquals(other.values, values) &&
      other.number == number &&
      other.secondNumber == secondNumber;

  @override
  int get hashCode => Object.hash(field, op, Object.hashAll(values), number, secondNumber);

  @override
  String toString() =>
      'SmartRule(${field.name} ${op.jsonName} '
      '${field.kind == SmartValueKind.number ? '$number${secondNumber == null ? '' : '–$secondNumber'}' : values})';
}

/// Whether any finished rule of [rules] uses AI tags.
bool smartRulesUseAiTags(Iterable<SmartRule> rules) =>
    rules.any((rule) => rule.isReady && rule.field.ai);

/// "so far" after a count: analysis is running and a rule uses AI tags, so more songs may
/// match later.
bool isSmartCountSoFar(Iterable<SmartRule> rules, {required bool isAnalysisRunning}) =>
    isAnalysisRunning && smartRulesUseAiTags(rules);

/// A saved smart playlist.
@immutable
class SmartPlaylist {
  const SmartPlaylist({
    required this.id,
    required this.name,
    required this.rules,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final List<SmartRule> rules;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get usesAiTags => smartRulesUseAiTags(rules);

  @override
  bool operator ==(Object other) =>
      other is SmartPlaylist &&
      other.id == id &&
      other.name == name &&
      listEquals(other.rules, rules) &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(rules), createdAt, updatedAt);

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
/// `{"field":"bpm","op":"below","number":100}`, `{"field":"bpm","op":"between","from":100,"to":130}`.
Map<String, Object?> smartRuleToJson(SmartRule rule) => {
  'field': rule.field.name,
  'op': rule.op.jsonName,
  if (rule.field.kind != SmartValueKind.number) 'values': rule.values,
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
  final SmartRule rule;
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
        for (final value in raw)
          if (value is String && value.isNotEmpty && (choices == null || choices.contains(value)))
            value,
    ];
    rule = SmartRule(
      field: field,
      op: op,
      values: field.oneValue ? values.take(1).toList() : values.toSet().toList(),
    );
  }
  return rule.isReady ? rule : null;
}

int? _int(Object? value) => value is int ? value : (value is double ? value.round() : null);

/// [rules] as a JSON list (backups write this list).
List<Map<String, Object?>> smartRulesToJson(Iterable<SmartRule> rules) => [
  for (final rule in rules) smartRuleToJson(rule),
];

/// Reads a JSON list of rules, dropping the ones this app can't use.
List<SmartRule> smartRulesFromJson(Object? json) => [
  if (json is List)
    for (final entry in json) ?smartRuleFromJson(entry),
];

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
