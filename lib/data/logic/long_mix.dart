import '../config/tuning.dart';
import '../database/enums.dart';
import 'labels.dart';

/// The stored values of a [LabelField.longFile] fix: the user's answer to "Mix or one piece?".
abstract final class LongFileValue {
  static const String mix = 'mix';
  static const String onePiece = 'onePiece';
}

/// BPM and key are worked out from the middle this many minutes of a long song (the phone's
/// `MiddleWindow`, 600 s), so "Wrong tempo?" on a mix says what that part had.
const int tempoKeyMiddleMinutes = 10;

/// What the app's rule says about one file (design §1k): a mix is longer than
/// `longMixes.minMinutes` AND has a mix word in its title or file name.
class LongFileGuess {
  const LongFileGuess({required this.isLong, this.mixWord});

  /// A file that is not long (or whose length is unknown).
  static const LongFileGuess short = LongFileGuess(isLong: false);

  /// Longer than `longMixes.minMinutes`.
  final bool isLong;

  /// The mix word as it is written in the name ("BGM"), or null when there is none.
  final String? mixWord;

  /// The rule's answer, before the user's.
  bool get isMix => isLong && mixWord != null;
}

/// The rule's answer for a file of [durationMs] named [title] / [fileName].
LongFileGuess longFileGuess({
  required int durationMs,
  required String title,
  required String fileName,
  required LongMixTuning tuning,
}) {
  if (durationMs <= tuning.minLength.inMilliseconds) return LongFileGuess.short;
  return LongFileGuess(
    isLong: true,
    mixWord: mixWordIn(title, tuning) ?? mixWordIn(_withoutExtension(fileName), tuning),
  );
}

/// The first mix word in [name], as written there; null when there is none.
String? mixWordIn(String name, LongMixTuning tuning) {
  final lower = name.toLowerCase();
  for (final word in tuning.mixWords) {
    final at = lower.indexOf(word.toLowerCase());
    if (at >= 0) return name.substring(at, at + word.length);
  }
  for (final word in tuning.wholeMixWords) {
    final match = RegExp(
      '(?<![\\p{L}\\p{N}])${RegExp.escape(word)}(?![\\p{L}\\p{N}])',
      caseSensitive: false,
      unicode: true,
    ).firstMatch(name);
    if (match != null) return match.group(0);
  }
  return null;
}

String _withoutExtension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  return dot > 0 ? fileName.substring(0, dot) : fileName;
}

/// The tempo of one file, for everything that reads one (Song info, filters, rules, the delay
/// effect): the user's own from [fixes] (one song's, oldest first), else [analysedBpm]. A long mix
/// has no single tempo, so the analysis' value does not count for one.
double? tempoInUse(
  double? analysedBpm,
  Iterable<UserLabelFix> fixes, {
  required bool isMix,
}) {
  var bpm = isMix ? null : analysedBpm;
  for (final fix in fixes.where((f) => f.field == LabelField.bpm)) {
    switch (fix.action) {
      case LabelFixAction.set:
        bpm = double.tryParse(fix.value ?? '') ?? bpm;
      case LabelFixAction.clear:
        bpm = null;
      case LabelFixAction.remove || LabelFixAction.hide:
        break; // Not for a tempo.
    }
  }
  return bpm;
}

/// The user's answer in [fixes] (one song's, oldest first): true "This is a mix", false "This is
/// one piece", null when they never answered.
bool? userSaysMix(Iterable<UserLabelFix> fixes) {
  final last = fixes
      .where((f) => f.field == LabelField.longFile && f.action == LabelFixAction.set)
      .lastOrNull;
  return switch (last?.value) {
    LongFileValue.mix => true,
    LongFileValue.onePiece => false,
    _ => null,
  };
}

/// One file's mix state after the user's answer, which always wins over the rule.
class LongFileState {
  const LongFileState({required this.guess, this.userSaysMix});

  static const LongFileState short = LongFileState(guess: LongFileGuess.short);

  final LongFileGuess guess;

  /// The user's answer; null when they never answered.
  final bool? userSaysMix;

  bool get isMix => userSaysMix ?? guess.isMix;

  /// Song info shows the "Long file" row: a long file, or one the user answered for.
  bool get isShown => guess.isLong || userSaysMix != null;

  /// The user's answer differs from the rule's ("Fixed by you" on the row).
  bool get isFixed => userSaysMix != null && userSaysMix != guess.isMix;
}
