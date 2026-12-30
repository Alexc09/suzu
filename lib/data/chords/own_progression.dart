import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

import 'chord_quality.dart';
import 'known_progressions.dart';
import 'progression_finder.dart' show minChainSteps;

/// The fewest and the most steps of a progression that the user types.
const int fewestOwnSteps = 3;
const int mostOwnSteps = 8;

const String _idStart = 'own-';

/// Rules, filters and songs hold the ids of the user's own progressions beside those of the file, which
/// never begin like this (`known_progressions_test.dart`).
bool isOwnProgressionId(String id) => id.startsWith(_idStart);

String ownProgressionIdOf(int number) => '$_idStart${number.toRadixString(36)}';

/// One step as the user typed it: "♯4" stays "♯4", though it sounds like "♭5".
@immutable
class OwnStep {
  const OwnStep(this.number, {this.accidental = 0, this.isMinor})
    : assert(number >= 1 && number <= 7),
      assert(accidental >= -1 && accidental <= 1);

  /// 1 to 7, on the major scale.
  final int number;

  /// -1 flat, 1 sharp.
  final int accidental;

  /// Null: major or minor.
  final bool? isMinor;

  /// "♭7", never with an "m".
  String get text => '${const ['♭', '', '♯'][accidental + 1]}$number';

  KnownStep get step =>
      (semitones: pitchClass(majorScale[number - 1] + accidental), isMinor: isMinor);

  /// As in `chord_progressions.json`, and "#" for a sharp: "b7", "6m", "3*".
  String toJson() =>
      '${const ['b', '', '#'][accidental + 1]}$number${switch (isMinor) {
        null => '*',
        true => 'm',
        false => '',
      }}';

  static final RegExp _json = RegExp(r'^([b#]?)([1-7])([m*]?)$');

  /// Null when [value] is no step.
  static OwnStep? fromJson(Object? value) {
    final match = value is String ? _json.firstMatch(value) : null;
    if (match == null) return null;
    return OwnStep(
      int.parse(match[2]!),
      accidental: const {'b': -1, '': 0, '#': 1}[match[1]]!,
      isMinor: match[3] == '*' ? null : match[3] == 'm',
    );
  }

  OwnStep withAccidental(int accidental) =>
      OwnStep(number, accidental: accidental, isMinor: isMinor);

  OwnStep withQuality({required bool? isMinor}) =>
      OwnStep(number, accidental: accidental, isMinor: isMinor);

  @override
  bool operator ==(Object other) =>
      other is OwnStep &&
      other.number == number &&
      other.accidental == accidental &&
      other.isMinor == isMinor;

  @override
  int get hashCode => Object.hash(number, accidental, isMinor);
}

String ownStepsToJsonText(List<OwnStep> steps) =>
    jsonEncode([for (final step in steps) step.toJson()]);

/// Null when [value] is not a list of as many good steps as a progression has.
List<OwnStep>? ownStepsFromJson(Object? value) {
  if (value is! List<Object?>) return null;
  final steps = [for (final step in value) ?OwnStep.fromJson(step)];
  final isWhole = steps.length == value.length;
  return isWhole && steps.length >= fewestOwnSteps && steps.length <= mostOwnSteps ? steps : null;
}

/// A progression the user made: a name and [fewestOwnSteps] to [mostOwnSteps] steps.
@immutable
class OwnProgression {
  const OwnProgression({
    required this.id,
    required this.name,
    required this.steps,
    required this.createdAt,
  });

  /// See [isOwnProgressionId]. It stays when the name or the steps change, so rules follow.
  final String id;
  final String name;
  final List<OwnStep> steps;
  final DateTime createdAt;

  /// Without case, as playlist names are compared.
  bool hasNameOf(OwnProgression other) => name.toLowerCase() == other.name.toLowerCase();

  /// "1-♭7-♭6-5".
  String get numbers => steps.map((step) => step.text).join('-');

  /// For the finder and for the lists that also show the file's progressions.
  KnownProgression get asKnown => KnownProgression(
    name: id,
    group: null,
    steps: simplestLoopOf(steps),
    hasUsualName: false,
    ownName: name,
    ownNumbers: numbers,
  );

  @override
  bool operator ==(Object other) =>
      other is OwnProgression &&
      other.id == id &&
      other.name == name &&
      listEquals(other.steps, steps) &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(steps), createdAt);
}

/// The loop that [steps] stand for in a song: the same chord twice in a row is one chord there, also from
/// the end to the start, and a loop played twice is the loop once. In "4, 4 Minor" the two are not the same:
/// the 4 that may be either is the major one then. It can be shorter than a progression.
List<KnownStep> simplestLoopOf(List<OwnStep> steps) {
  final loop = <KnownStep>[];
  for (final step in steps.map((step) => step.step)) {
    final before = loop.lastOrNull;
    if (before == null || before.semitones != step.semitones) {
      loop.add(step);
    } else if (before.isMinor != step.isMinor) {
      loop
        ..last = (semitones: step.semitones, isMinor: before.isMinor ?? !step.isMinor!)
        ..add((semitones: step.semitones, isMinor: step.isMinor ?? !before.isMinor!));
    }
  }
  while (loop.length > 1 && _canBeSame(loop.first, loop.last)) {
    loop.first = _both(loop.first, loop.removeLast());
  }
  for (var count = 1; count <= loop.length ~/ 2; count++) {
    final isRepeated =
        loop.length % count == 0 && loop.indexed.every((item) => item.$2 == loop[item.$1 % count]);
    if (isRepeated) return loop.sublist(0, count);
  }
  return loop;
}

bool _canBeSame(KnownStep a, KnownStep b) =>
    a.semitones == b.semitones &&
    (a.isMinor == null || b.isMinor == null || a.isMinor == b.isMinor);

KnownStep _both(KnownStep a, KnownStep b) =>
    (semitones: a.semitones, isMinor: a.isMinor == b.isMinor ? a.isMinor : null);

/// Whether a song can play both: the same loop from any starting chord.
bool isSameLoop(List<KnownStep> a, List<KnownStep> b) =>
    a.length == b.length &&
    Iterable<int>.generate(a.length).any(
      (start) => a.indexed.every((item) => _canBeSame(item.$2, b[(start + item.$1) % b.length])),
    );

/// Whether [loop] is all of [usual], which has a usual name. A stretch of a chain, or a loop whose chords
/// must last a certain time, is something else.
bool isSameUsualLoop(List<KnownStep> loop, KnownProgression usual) =>
    usual.hasUsualName && !usual.isChain && usual.bars == null && isSameLoop(loop, usual.steps);

/// How the list writes [progression]: the first entry of [known] with its name that is the same loop from
/// another chord, or itself. With fixed bars the start matters, so such a one is always itself.
KnownProgression mainFormOf(KnownProgression progression, List<KnownProgression> known) =>
    known.firstWhere(
      (entry) =>
          entry.name == progression.name &&
          entry.bars == null &&
          progression.bars == null &&
          entry.isChain == progression.isChain &&
          isSameLoop(entry.steps, progression.steps),
      orElse: () => progression,
    );

bool _isInChain(List<KnownStep> loop, List<KnownStep> chain) =>
    loop.length >= minChainSteps &&
    Iterable<int>.generate(chain.length).any(
      (start) => loop.indexed.every(
        (item) => _canBeSame(item.$2, chain[(start + item.$1) % chain.length]),
      ),
    );

/// What stands in the way of a loop the user types.
sealed class OwnLoopCheck {
  const OwnLoopCheck();
}

/// [missingSteps] more are needed; the same chord twice in a row counts once.
class OwnLoopTooShort extends OwnLoopCheck {
  const OwnLoopTooShort(this.missingSteps);
  final int missingSteps;
}

/// It has a usual name, from this or another starting chord.
class OwnLoopHasUsualName extends OwnLoopCheck {
  const OwnLoopHasUsualName(this.progression);
  final KnownProgression progression;
}

class OwnLoopIsYoursAlready extends OwnLoopCheck {
  const OwnLoopIsYoursAlready(this.progression);
  final OwnProgression progression;
}

class OwnLoopIsFree extends OwnLoopCheck {
  const OwnLoopIsFree();
}

/// [exceptId]: the progression being edited.
OwnLoopCheck checkOwnLoop(
  List<OwnStep> steps, {
  required List<KnownProgression> known,
  required List<OwnProgression> own,
  String? exceptId,
}) {
  final loop = simplestLoopOf(steps);
  if (loop.length < fewestOwnSteps) return OwnLoopTooShort(fewestOwnSteps - loop.length);
  final mine = own.firstWhereOrNull(
    (other) => other.id != exceptId && isSameLoop(loop, simplestLoopOf(other.steps)),
  );
  if (mine != null) return OwnLoopIsYoursAlready(mine);
  // One from before Suzu knew its loop stays the user's.
  final edited = own.firstWhereOrNull((mine) => mine.id == exceptId);
  if (edited != null && isSameLoop(loop, simplestLoopOf(edited.steps))) {
    return const OwnLoopIsFree();
  }
  final usual = known.firstWhereOrNull(
    (progression) =>
        progression.hasUsualName &&
        (progression.isChain
            ? _isInChain(loop, progression.steps)
            : isSameLoop(loop, progression.steps)),
  );
  return usual == null ? const OwnLoopIsFree() : OwnLoopHasUsualName(usual);
}
