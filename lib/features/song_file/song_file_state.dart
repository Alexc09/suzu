import 'package:flutter/foundation.dart';

import '../../platform/models.dart';
import '../../platform/music_folder_rules.dart';
import '../../platform/song_file_service.dart';
import 'song_file_name.dart';

/// Where a new song file goes first.
const String songFileStartFolder = 'Music/Suzu';

/// Android's id for the phone's own storage; an SD card has another one.
const String _phoneStorage = 'primary';

/// The song that the sheet "Save as a song file" is for.
@immutable
class SongFileSource {
  const SongFileSource({
    required this.mediaStoreId,
    required this.songId,
    required this.title,
    required this.editedWord,
    required this.isEqualizerOn,
    this.failedSave,
    this.opening,
  });

  final int mediaStoreId;
  final int songId;
  final String title;

  /// "Edited", in the language of the app.
  final String editedWord;

  /// Whether the user's equalizer changes the sound now.
  final bool isEqualizerOn;

  /// Try again after this save: the form starts with what it was asked for.
  final SongFileStatus? failedSave;

  /// One for each time the sheet opens, so that it shares nothing with one that still slides away.
  final Object? opening;

  @override
  bool operator ==(Object other) =>
      other is SongFileSource &&
      other.mediaStoreId == mediaStoreId &&
      other.songId == songId &&
      other.title == title &&
      other.editedWord == editedWord &&
      other.isEqualizerOn == isEqualizerOn &&
      other.failedSave == failedSave &&
      other.opening == opening;

  @override
  int get hashCode =>
      Object.hash(mediaStoreId, songId, title, editedWord, isEqualizerOn, failedSave, opening);
}

/// What the sheet shows.
sealed class SongFilePhase {
  const SongFilePhase();
}

/// The form: name, equalizer, folder and size.
class SongFileForm extends SongFilePhase {
  const SongFileForm({this.stoppedFile});

  /// The file whose save was cancelled just now, here or in the notification; the sheet says so.
  final String? stoppedFile;
}

class SongFileSaving extends SongFilePhase {
  const SongFileSaving({required this.fileName, required this.percent});

  final String fileName;

  /// Null while the song does not say how long it is.
  final int? percent;
}

class SongFileSaved extends SongFilePhase {
  const SongFileSaved({
    required this.fileName,
    required this.bytes,
    required this.mediaStoreId,
    required this.isFolderKnown,
    required this.hasEqualizer,
  });

  final String fileName;
  final int bytes;

  /// Null when Android's media store does not know the file (yet).
  final int? mediaStoreId;

  /// False when the save is from before the app was opened again: [SongFileState.folder] may then
  /// be another one than the file's.
  final bool isFolderKnown;

  /// The user's equalizer is in the file.
  final bool hasEqualizer;
}

class SongFileFailed extends SongFilePhase {
  const SongFileFailed({
    required this.fileName,
    required this.problem,
    required this.triesAgainAtOnce,
  });

  final String fileName;
  final SongFileProblem problem;

  /// Whether Try again saves at once. Else it goes back to the form, because the folder is
  /// another one now or has to be, or it is not known what was asked for.
  final bool triesAgainAtOnce;
}

/// "Music/Suzu" for null, or the system's name for a place without a path (a cloud drive).
String songFileFolderLabel(ExportFolder? folder) => switch (folder) {
  null => songFileStartFolder,
  ExportFolder(:final relativePath?) when relativePath.isNotEmpty => relativePath,
  ExportFolder(:final label) => label,
};

/// Whether Suzu looks for songs in [folder]; null is [songFileStartFolder]. [musicPlaces] are the
/// places from Settings.
bool isSongFileFolderInLibrary(ExportFolder? folder, Iterable<String> musicPlaces) {
  if (folder == null) return isInMusicPlaces(songFileStartFolder, musicPlaces);
  final path = folder.relativePath;
  return folder.storageRoot == _phoneStorage && path != null && isInMusicPlaces(path, musicPlaces);
}

@immutable
class SongFileState {
  const SongFileState({
    required this.source,
    required this.name,
    this.phase = const SongFileForm(),
    this.folder,
    this.isNameTyped = false,
    this.extension,
    this.plan,
    this.taken = const TakenFileNames.none(),
    this.withEqualizer = false,
    this.showsEmptyName = false,
    this.otherSave,
  });

  final SongFileSource source;
  final SongFilePhase phase;

  /// The folder the user picked; null is [songFileStartFolder].
  final ExportFolder? folder;

  /// In the box, without the ending.
  final String name;

  /// False while [name] is the one the app filled in, which follows the folder.
  final bool isNameTyped;

  /// The ending without its dot; null until the song was looked at.
  final String? extension;

  /// Size and room in [folder]; null while they are looked up.
  final SongFilePlan? plan;
  final TakenFileNames taken;
  final bool withEqualizer;

  /// An empty name is a problem on screen only after Save.
  final bool showsEmptyName;

  /// The save of another song that is running. Save does nothing until it ends.
  final SongFileStatus? otherSave;

  bool get canAddEqualizer => source.isEqualizerOn;

  /// Android 9 and older can't save in [songFileStartFolder]; Save opens the folder picker.
  bool get needsFolder => folder == null && plan?.problem == SongFileProblem.folderUnavailable;

  SongFileNameRules get nameRules =>
      SongFileNameRules(extension: extension ?? '', taken: taken, editedWord: source.editedWord);

  String get fileName => nameRules.fileNameOf(SongFileNameRules.tidy(name));

  SongFileNameProblem? get nameProblem => nameRules.problemOf(name);

  /// The [nameProblem] to show under the box.
  SongFileNameProblem? get shownNameProblem => switch (nameProblem) {
    EmptySongFileName() when !showsEmptyName => null,
    final problem => problem,
  };

  String get folderLabel => songFileFolderLabel(folder);

  bool isInLibrary(Iterable<String> musicPlaces) => isSongFileFolderInLibrary(folder, musicPlaces);

  SongFileState copyWith({
    SongFilePhase? phase,
    ExportFolder? Function()? folder,
    String? name,
    bool? isNameTyped,
    String? extension,
    SongFilePlan? Function()? plan,
    TakenFileNames? taken,
    bool? withEqualizer,
    bool? showsEmptyName,
    SongFileStatus? Function()? otherSave,
  }) => SongFileState(
    source: source,
    phase: phase ?? this.phase,
    folder: folder == null ? this.folder : folder(),
    name: name ?? this.name,
    isNameTyped: isNameTyped ?? this.isNameTyped,
    extension: extension ?? this.extension,
    plan: plan == null ? this.plan : plan(),
    taken: taken ?? this.taken,
    withEqualizer: withEqualizer ?? this.withEqualizer,
    showsEmptyName: showsEmptyName ?? this.showsEmptyName,
    otherSave: otherSave == null ? this.otherSave : otherSave(),
  );
}
