import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'chord_quality.dart';

/// The major scale's steps in semitones above its first note.
const List<int> majorScale = [0, 2, 4, 5, 7, 9, 11];

/// The chord built from the scale's own notes is minor on 2, 3, 6 and 7.
bool isMinorInScale(int semitones) => const {2, 4, 9, 11}.contains(semitones);

/// One chord of a progression, counted from the first note of the major scale.
typedef ProgressionStep = ({int semitones, bool isMinor});

/// The natural minor scale's steps in semitones above its first note.
const List<int> minorScale = [0, 2, 3, 5, 7, 8, 10];

/// How musicians write a step: 1 to 7, with a sign for a note outside the scale: "♭7" in major; in minor
/// "♯6", because there 3, 6 and 7 are the low ones already.
String stepNumber(int semitones, {bool isMinor = false}) {
  final scale = isMinor ? minorScale : majorScale;
  final step = scale.indexOf(semitones);
  if (step >= 0) return '${step + 1}';
  final majorStep = majorScale.indexOf(semitones);
  return majorStep >= 0 ? '♯${majorStep + 1}' : '♭${majorScale.indexOf(semitones + 1) + 1}';
}

/// A step as a known progression asks for it; [isMinor] null accepts major and minor.
typedef KnownStep = ({int semitones, bool? isMinor});

/// Where a list of all known progressions shows one. The names are the ones in the file.
enum ProgressionGroup { pop, japanesePop, cityPop, jazz, gospelSoul, bluesRock, classical }

/// One entry of `assets/config/chord_progressions.json`.
class KnownProgression {
  const KnownProgression({
    required this.name,
    required this.group,
    required this.steps,
    this.alsoIn = const {},
    this.hasUsualName = true,
    this.isChain = false,
    this.bars,
    this.ownName,
    this.ownNumbers,
  });

  /// Its id: what songs, filters and rules store. With a usual name, the words are in the ARB file
  /// (`chordProgressionName`). Never change one: the user's rules hold it.
  final String name;

  /// False: a common loop that musicians have no name for. The screen shows only its numbers, and it
  /// never takes a song away from one with a name.
  final bool hasUsualName;

  /// The same for all entries with one name. It decides no names, so it is not part of
  /// `progressionRulesKey`. Null for the user's own.
  final ProgressionGroup? group;

  /// The other groups it belongs to; the same for all entries with one name, too.
  final Set<ProgressionGroup> alsoIn;

  /// In the order it is usually written. The other starting points are the same loop.
  final List<KnownStep> steps;

  /// The song need not play all of it in one go: a stretch of it counts, from any step to any other.
  final bool isChain;

  /// How long each step lasts in relation to the others; null: any length.
  final List<int>? bars;

  /// The user's words for one of their own (`own_progression.dart`); null for one of the file.
  final String? ownName;

  /// The steps of an own one as the user typed them.
  final String? ownNumbers;

  bool get isOwn => ownName != null;

  /// "1-5-6-4".
  String get numbers => ownNumbers ?? steps.map((step) => stepNumber(step.semitones)).join('-');
}

/// Reads the known progressions.
abstract final class KnownProgressions {
  static const String assetPath = 'assets/config/chord_progressions.json';
  static const int formatVersion = 1;

  /// Never throws: without the file, progressions have no names.
  static Future<List<KnownProgression>> load(AssetBundle bundle) async {
    final String jsonText;
    try {
      jsonText = await bundle.loadString(assetPath);
    } on FlutterError catch (e) {
      debugPrint('chord_progressions.json not found: ${e.message}');
      return const [];
    }
    final result = parse(jsonText);
    for (final problem in result.problems) {
      debugPrint('chord_progressions.json: $problem');
    }
    return result.progressions;
  }

  /// Never throws: a broken file gives no names, a bad entry is skipped, and each problem is listed.
  static ({List<KnownProgression> progressions, List<String> problems}) parse(String jsonText) {
    Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } on FormatException catch (e) {
      return (progressions: const [], problems: ['not valid JSON: ${e.message}']);
    }
    if (decoded is! Map<String, Object?> || decoded['version'] != formatVersion) {
      return (progressions: const [], problems: ['not an object of version $formatVersion']);
    }
    final entries = decoded['progressions'];
    if (entries is! List<Object?>) {
      return (progressions: const [], problems: ['progressions is not a list']);
    }
    final problems = <String>[];
    final progressions = <KnownProgression>[];
    for (final (index, entry) in entries.indexed) {
      final progression = _progressionOf(entry);
      progression == null
          ? problems.add('progressions[$index] is not valid: $entry')
          : progressions.add(progression);
    }
    return (progressions: progressions, problems: problems);
  }

  static KnownProgression? _progressionOf(Object? entry) {
    if (entry is! Map<String, Object?>) return null;
    final hasUsualName = entry.containsKey('name');
    if (hasUsualName && entry.containsKey('id')) return null;
    final name = entry[hasUsualName ? 'name' : 'id'];
    final group = ProgressionGroup.values.asNameMap()[entry['group']];
    final alsoIn = _alsoInOf(entry['alsoIn'], group);
    final steps = entry['steps'];
    final bars = entry['bars'];
    final isChain = entry['isChain'] ?? false;
    if (name is! String || name.isEmpty || group == null || alsoIn == null) return null;
    // The page shows them under "Common pop loops".
    if (!hasUsualName && (group != ProgressionGroup.pop || alsoIn.isNotEmpty)) return null;
    if (steps is! List<Object?> || isChain is! bool) return null;
    final known = [for (final step in steps) ?_stepOf(step)];
    if (known.length != steps.length || known.length < 3) return null;
    if (bars != null &&
        (bars is! List<Object?> ||
            bars.length != steps.length ||
            !bars.every((bar) => bar is int && bar > 0))) {
      return null;
    }
    return KnownProgression(
      name: name,
      group: group,
      steps: known,
      alsoIn: alsoIn,
      hasUsualName: hasUsualName,
      isChain: isChain,
      bars: (bars as List<Object?>?)?.cast<int>(),
    );
  }

  /// Empty without the key; null when a group is unknown, there twice or the main one.
  static Set<ProgressionGroup>? _alsoInOf(Object? names, ProgressionGroup? main) {
    if (names == null) return const {};
    if (names is! List<Object?>) return null;
    final byName = ProgressionGroup.values.asNameMap();
    final groups = {for (final name in names) ?byName[name]};
    return groups.length == names.length && !groups.contains(main) ? groups : null;
  }

  /// "6m" is minor, "5" major, "3*" either, "b7" a half step under 7.
  static final RegExp _step = RegExp(r'^(b?)([1-7])([m*]?)$');

  static KnownStep? _stepOf(Object? text) {
    final match = text is String ? _step.firstMatch(text) : null;
    if (match == null) return null;
    final flat = match[1]!.isEmpty ? 0 : 1;
    return (
      semitones: pitchClass(majorScale[int.parse(match[2]!) - 1] - flat),
      isMinor: match[3] == '*' ? null : match[3] == 'm',
    );
  }
}
