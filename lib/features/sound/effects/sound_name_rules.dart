import 'package:flutter/widgets.dart' show StringCharacters;

/// Why a name can't be used. [name] is the sound that has it already.
sealed class SoundNameProblem {
  const SoundNameProblem();
}

class EmptySoundName extends SoundNameProblem {
  const EmptySoundName();
}

class OwnSoundNameTaken extends SoundNameProblem {
  const OwnSoundNameTaken(this.name);

  final String name;
}

class ReadyMadeSoundName extends SoundNameProblem {
  const ReadyMadeSoundName(this.name);

  final String name;
}

/// The rules for the name of one of Your sounds, the same for saving and renaming.
class SoundNameRules {
  const SoundNameRules({
    required this.ownNames,
    required this.readyMadeNames,
    required this.mostLength,
  });

  /// Without the one being renamed.
  final List<String> ownNames;
  final List<String> readyMadeNames;

  /// In characters as the user sees them.
  final int mostLength;

  static final RegExp _spaces = RegExp(r'\s+');

  static String tidy(String typed) => typed.trim().replaceAll(_spaces, ' ');

  static int lengthOf(String name) => name.characters.length;

  static String _comparable(String name) => tidy(name).toLowerCase();

  SoundNameProblem? problemOf(String typed) {
    final wanted = _comparable(typed);
    if (wanted.isEmpty) return const EmptySoundName();
    bool isWanted(String name) => _comparable(name) == wanted;
    if (ownNames.where(isWanted).firstOrNull case final name?) return OwnSoundNameTaken(name);
    if (readyMadeNames.where(isWanted).firstOrNull case final name?) {
      return ReadyMadeSoundName(name);
    }
    return null;
  }

  /// [base], or with the first free number ("Gym 2"). A long [base] is cut, so that it always fits.
  String firstFree(String base, String Function(String name, int number) numbered) {
    final plain = _cut(tidy(base), (name) => name);
    if (problemOf(plain) == null) return plain;
    for (var number = 2; ; number++) {
      final name = _cut(plain, (name) => numbered(name, number));
      if (problemOf(name) == null) return name;
    }
  }

  /// What [whole] makes of [base], without as many of [base]'s last characters as are too many.
  String _cut(String base, String Function(String base) whole) {
    var kept = base;
    while (lengthOf(whole(kept)) > mostLength && kept.isNotEmpty) {
      kept = kept.characters.skipLast(1).string.trimRight();
    }
    return whole(kept);
  }
}
