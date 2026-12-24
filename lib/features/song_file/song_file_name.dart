import 'dart:convert';

import 'package:flutter/widgets.dart' show StringCharacters;

/// The rules for the name of a new song file. All names here are without the ending; `extension`
/// is without its dot ("mp3"). Pure.

/// The most characters of a name, as the user sees them.
const int songFileNameMaxCharacters = 120;

/// The most characters of the song's title in the filled-in name; the rest is for " (Edited 12)".
const int songFileTitleMaxCharacters = 108;

/// The most bytes that Android and SD cards take for a file name, with its ending.
const int songFileNameMaxBytes = 255;

/// Signs that Android does not take in a file name, control characters, and halves of a broken
/// character.
final RegExp _forbidden = RegExp(r'["*/:<>?\\|\x00-\x1f\x7f\ud800-\udfff]', unicode: true);
final RegExp _control = RegExp(r'[\x00-\x1f\x7f]');
final RegExp _spaces = RegExp(r'\s+');

/// A dot in front makes a hidden file.
final RegExp _dotsAndSpacesInFront = RegExp(r'^[.\s]+');

/// Why a typed name can't be used.
sealed class SongFileNameProblem {
  const SongFileNameProblem();
}

/// Nothing, or only dots and spaces.
class EmptySongFileName extends SongFileNameProblem {
  const EmptySongFileName();
}

class ForbiddenSignsInSongFileName extends SongFileNameProblem {
  const ForbiddenSignsInSongFileName(this.signs);

  /// Each once, in the order of the name.
  final List<String> signs;
}

/// A dot in front: the file would be hidden.
class HiddenSongFileName extends SongFileNameProblem {
  const HiddenSongFileName();
}

/// More than [songFileNameMaxCharacters].
class SongFileNameTooLong extends SongFileNameProblem {
  const SongFileNameTooLong();
}

/// Few enough characters, but more than [songFileNameMaxBytes]: a Japanese one takes three bytes.
class SongFileNameTooManyBytes extends SongFileNameProblem {
  const SongFileNameTooManyBytes();
}

class SongFileNameTaken extends SongFileNameProblem {
  const SongFileNameTaken({required this.fileName, required this.freeName});

  /// The file that is there already, as the user typed it, with its ending.
  final String fileName;

  /// The next name that is free, without the ending.
  final String freeName;
}

/// The files in a folder. Upper and lower case are the same, as on the phone's storage.
class TakenFileNames {
  TakenFileNames(Iterable<String> fileNames)
    : _lowerCase = {for (final name in fileNames) name.toLowerCase()};

  const TakenFileNames.none() : _lowerCase = const {};

  final Set<String> _lowerCase;

  bool contains(String fileName) => _lowerCase.contains(fileName.toLowerCase());

  TakenFileNames plus(String fileName) => TakenFileNames({..._lowerCase, fileName});
}

class SongFileNameRules {
  const SongFileNameRules({required this.extension, required this.taken, required this.editedWord});

  final String extension;
  final TakenFileNames taken;

  /// "Edited", in the language of the app.
  final String editedWord;

  /// The name as it is saved.
  static String tidy(String typed) => typed.trim();

  /// [typed] on one line: a pasted line break becomes a space.
  static String onOneLine(String typed) => typed.replaceAll(_control, ' ');

  String fileNameOf(String name) => '$name.$extension';

  /// "Powder Snow (Edited)", or with the first free number: "Powder Snow (Edited 2)". A title
  /// without any usable sign gives "(Edited)", and "Powder Snow (Edited)" itself "Powder Snow (Edited 2)".
  String startName(String title) {
    final usable = title
        .replaceAll(_forbidden, ' ')
        .replaceAll(_spaces, ' ')
        .replaceFirst(_dotsAndSpacesInFront, '')
        .characters
        .take(songFileTitleMaxCharacters)
        .string
        .trimRight();
    return _endOfEdited.hasMatch(usable)
        ? freeNameAfter(usable)
        : _firstFree(usable, _edited, from: 1);
  }

  /// The next free name after [name]: "(Edited 2)" after "(Edited)", else "… 2".
  String freeNameAfter(String name) {
    final edited = _endOfEdited.firstMatch(name);
    if (edited == null) return _firstFree(name, (number) => '$number', from: 2);
    final number = int.parse(edited[2] ?? '1');
    return _firstFree(edited[1] ?? '', _edited, from: number + 1);
  }

  SongFileNameProblem? problemOf(String typed) {
    final name = tidy(typed);
    if (name.replaceFirst(_dotsAndSpacesInFront, '').isEmpty) return const EmptySongFileName();
    final signs = {for (final match in _forbidden.allMatches(name)) match[0]!};
    if (signs.isNotEmpty) return ForbiddenSignsInSongFileName(signs.toList());
    if (name.startsWith('.')) return const HiddenSongFileName();
    if (name.characters.length > songFileNameMaxCharacters) return const SongFileNameTooLong();
    if (!_fitsInBytes(name)) return const SongFileNameTooManyBytes();
    if (taken.contains(fileNameOf(name))) {
      return SongFileNameTaken(fileName: fileNameOf(name), freeName: freeNameAfter(name));
    }
    return null;
  }

  RegExp get _endOfEdited =>
      RegExp('^(?:(.*) )?\\(${RegExp.escape(editedWord)}(?: (\\d{1,9}))?\\)\$');

  String _edited(int number) => number == 1 ? '($editedWord)' : '($editedWord $number)';

  String _firstFree(String base, String Function(int number) endOf, {required int from}) {
    for (var number = from; ; number++) {
      final name = _joined(base, endOf(number));
      if (!taken.contains(fileNameOf(name))) return name;
    }
  }

  /// [base] and [end], without as many of [base]'s last characters as are too many.
  String _joined(String base, String end) {
    var kept = base;
    while (kept.isNotEmpty) {
      final name = '$kept $end';
      if (name.characters.length <= songFileNameMaxCharacters && _fitsInBytes(name)) return name;
      kept = kept.characters.skipLast(1).string.trimRight();
    }
    return end;
  }

  bool _fitsInBytes(String name) => utf8.encode(fileNameOf(name)).length <= songFileNameMaxBytes;
}
