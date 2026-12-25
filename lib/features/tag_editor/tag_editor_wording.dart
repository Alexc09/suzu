import 'package:flutter/widgets.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/word_in_sentence.dart';
import '../../core/theme/app_icons.dart';
import '../../platform/tag_editor_service.dart';
import 'edited_song.dart';
import 'tag_edit_plan.dart';
import 'tag_field.dart';
import 'tag_save_service.dart';

// The tag editor's on-screen words for its states (field names, change lines, reasons).

/// How many different values a "Different on each song" note lists before "and N more".
const int mixedValuesShown = 3;

String tagFieldLabel(AppLocalizations l10n, TagField field) => switch (field) {
  TagField.title => l10n.tagEditorFieldTitle,
  TagField.artist => l10n.tagEditorFieldArtist,
  TagField.album => l10n.tagEditorFieldAlbum,
  TagField.albumArtist => l10n.tagEditorFieldAlbumArtist,
  TagField.genre => l10n.tagEditorFieldGenre,
  TagField.year => l10n.tagEditorFieldYear,
  TagField.trackNumber => l10n.tagEditorFieldTrackNumber,
  TagField.lyrics => l10n.tagEditorFieldLyrics,
};

IconData tagFieldIcon(TagField field) => switch (field) {
  TagField.title => AppIcons.titleIcon,
  TagField.artist => AppIcons.person,
  TagField.album => AppIcons.album,
  TagField.albumArtist => AppIcons.groups,
  TagField.genre => AppIcons.sell,
  TagField.year => AppIcons.calendarMonth,
  TagField.trackNumber => AppIcons.tag,
  TagField.lyrics => AppIcons.lyrics,
};

/// "Different on each song: “A”, “B”, “C” and 2 more. Type to set one value for all 5."
String mixedValuesNote(AppLocalizations l10n, List<String> distinctTexts, int songCount) {
  final quoted = [
    for (final text in distinctTexts.take(mixedValuesShown))
      text.isEmpty ? l10n.tagEditorEmptyValue : l10n.tagEditorQuoted(text),
  ].join(', ');
  final rest = distinctTexts.length - mixedValuesShown;
  final shown = rest > 0 ? l10n.tagEditorMixedMore(quoted, rest) : quoted;
  return l10n.tagEditorMixed(shown, songCount);
}

/// How many track numbers the note under the Track number box lists before "and N more".
const int trackNumbersShown = 5;

/// "Now: 5/28, 9/28 (2 without one). To change a track number, edit that song alone."
String trackNumbersNote(AppLocalizations l10n, List<String> distinctTexts, int withoutCount) {
  final numbers = [
    for (final text in distinctTexts)
      if (text.isNotEmpty) text,
  ];
  if (numbers.isEmpty) return l10n.tagEditorTrackAlone;
  final listed = numbers.take(trackNumbersShown).join(', ');
  final rest = numbers.length - trackNumbersShown;
  final shown = rest > 0 ? l10n.tagEditorMixedMore(listed, rest) : listed;
  final now = withoutCount > 0
      ? l10n.tagEditorTrackNowSomeWithout(shown, withoutCount)
      : l10n.tagEditorTrackNow(shown);
  return joinSentences(l10n, [now, l10n.tagEditorTrackAlone]);
}

/// The confirm sheet line's label: the field (or "Cover"), and "· 12 songs" when several songs
/// are edited.
String changeLineLabel(AppLocalizations l10n, TagChangeLine line, {required bool isManySongs}) {
  final lineField = line.field;
  final field = lineField == null ? l10n.tagEditorFieldCover : tagFieldLabel(l10n, lineField);
  return isManySongs
      ? l10n.tagEditorLineLabel(field, l10n.tagEditorSongCount(line.songCount))
      : field;
}

String changeLineValue(AppLocalizations l10n, TagChangeLine line) => switch (line.kind) {
  TagChangeKind.setTo when line.field == TagField.lyrics => l10n.tagEditorNewLyrics(
    '\n'.allMatches(line.values.single).length + 1,
  ),
  TagChangeKind.setTo => l10n.tagEditorQuoted(line.values.single),
  TagChangeKind.removed => l10n.tagEditorRemoved,
  TagChangeKind.splitInto => l10n.tagEditorSplitInto(line.values.length, line.values.join(', ')),
  TagChangeKind.joined => l10n.tagEditorJoinedBack(line.values.single),
  TagChangeKind.splitEach =>
    line.field == TagField.artist
        ? l10n.tagEditorSplitSeparateArtists
        : l10n.tagEditorSplitSeparateGenres,
  TagChangeKind.newCover => l10n.tagEditorNewCover,
  TagChangeKind.coverRemoved => l10n.tagEditorCoverRemoved,
};

IconData changeLineIcon(TagChangeLine line) => switch (line.kind) {
  TagChangeKind.splitInto || TagChangeKind.joined || TagChangeKind.splitEach => AppIcons.callSplit,
  TagChangeKind.newCover || TagChangeKind.coverRemoved => AppIcons.image,
  _ => tagFieldIcon(line.field!),
};

/// Why a song's file couldn't be changed, in plain words.
String tagProblemReason(AppLocalizations l10n, FailedTagChange failed) => switch (failed.problem) {
  TagFileProblem.unsupportedFileType => l10n.tagEditorProblemFileType(
    _fileType(failed.change.song),
  ),
  TagFileProblem.storageNotWritable => l10n.tagEditorProblemStorage,
  TagFileProblem.androidTooOld => l10n.tagEditorProblemAndroidTooOld,
  TagFileProblem.notEnoughSpace => l10n.tagEditorProblemSpace,
  TagFileProblem.accessDenied => l10n.tagEditorProblemAccess,
  TagFileProblem.fileNotFound => l10n.tagEditorProblemNotFound,
  TagFileProblem.readFailed => l10n.tagEditorProblemRead,
  TagFileProblem.writeFailed => l10n.tagEditorProblemWrite,
  TagFileProblem.verifyFailed => l10n.tagEditorProblemVerify,
  TagFileProblem.restoreFailed => switch (failed.rescuedPath) {
    null => l10n.tagEditorProblemRestoreKept,
    final path => l10n.tagEditorProblemRestore(path),
  },
  TagFileProblem.brokenEarlier => l10n.tagEditorProblemBrokenEarlier,
};

IconData tagProblemIcon(TagFileProblem problem) => switch (problem) {
  TagFileProblem.unsupportedFileType => AppIcons.description,
  TagFileProblem.storageNotWritable => AppIcons.sdCard,
  TagFileProblem.androidTooOld => AppIcons.systemUpdate,
  TagFileProblem.notEnoughSpace => AppIcons.discFull,
  TagFileProblem.accessDenied => AppIcons.block,
  TagFileProblem.fileNotFound => AppIcons.searchOff,
  TagFileProblem.readFailed => AppIcons.help,
  TagFileProblem.writeFailed => AppIcons.editOff,
  TagFileProblem.verifyFailed => AppIcons.rule,
  TagFileProblem.restoreFailed || TagFileProblem.brokenEarlier => AppIcons.errorIcon,
};

String _fileType(EditedSong song) {
  final dot = song.fileName.lastIndexOf('.');
  return dot < 0 ? song.fileName : song.fileName.substring(dot + 1).toUpperCase();
}

/// Where a backup of old tags is. The name of the file may break at each "-" and before its ending:
/// at large text it is wider than the line.
String backupPathWords(String? folderLabel, String zipName) {
  const mayBreak = '\u200b';
  final name = zipName.replaceAll('-', '-$mayBreak').replaceAll('.', '$mayBreak.');
  return '${folderLabel ?? ''}/$name';
}
