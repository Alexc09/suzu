import 'package:drift/drift.dart';

import '../clock.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../logic/labels.dart';

/// Every present song's labels, and which songs have singing, after the user's fixes.
typedef LabelsWithSinging = ({LibraryLabels labels, Set<int> singingSongIds});

/// Labels for the Styles tab: counts after the user's fixes, the fixes
/// themselves, and the pinned labels.
class LabelsRepository {
  LabelsRepository(this._db, this._clock, this._tuning);

  final AppDatabase _db;
  final Clock _clock;
  final LabelTuning _tuning;

  /// Every present song's labels with the counting rules and fixes applied.
  Future<LibraryLabels> libraryLabels() async => (await _loadLabels(_db, _tuning)).labels;

  /// [libraryLabels] and the songs with singing from one load. The rows are read and the rules run
  /// in a background isolate, so that a page can open smoothly meanwhile.
  Future<LabelsWithSinging> labelsWithSingingInBackground() =>
      _db.computeWithDatabase(computation: _labelsJob(_tuning), connect: AppDatabase.new);

  /// In a method of its own, so that the job takes only [tuning] along to its isolate.
  static Future<LabelsWithSinging> Function(AppDatabase) _labelsJob(LabelTuning tuning) =>
      (db) => _loadLabels(db, tuning);

  static Future<LabelsWithSinging> _loadLabels(AppDatabase db, LabelTuning tuning) async {
    final guesses = await db.analysisQueries.presentLabelGuesses();
    final fixes = [for (final f in await db.labelQueries.allFixes()) userLabelFixOf(f)];
    final familyFixes = await db.tagFamilyFixQueries.allFixes();
    return (
      labels: computeLibraryLabels(
        guesses,
        fixes,
        tuning,
        familyFixes: [for (final f in familyFixes) tagFamilyFixOf(f)],
      ),
      singingSongIds: singingSongIds(guesses, fixes),
    );
  }

  /// Saves a fix. The same fix saved twice is kept once (the newest), so it
  /// still wins over older, opposite fixes.
  Future<int> addFix(UserLabelFix fix) {
    _checkSongId(fix.action, fix.songId);
    return _db.transaction(() async {
      await _db.labelQueries.deleteSameFixes(
        songId: fix.songId,
        field: fix.field,
        action: fix.action,
        value: fix.value,
      );
      return _db.labelQueries.insertFix(
        LabelFixesCompanion.insert(
          songId: Value(fix.songId),
          field: fix.field,
          action: fix.action,
          value: Value(fix.value),
          createdAt: _clock(),
        ),
      );
    });
  }

  /// Undoes a fix.
  Future<void> removeFix(int fixId) => _db.labelQueries.deleteFix(fixId);

  /// Undo of [removeFix]: the same row, so that its place among the other fixes counts as before.
  Future<void> putFixBack(LabelFix fix) => _db.labelQueries.insertFix(fix.toCompanion(false));

  /// Saves a Mood or Instrument fix ("Not Party", "No violin", adding a
  /// missing tag, "don't tag", "Hide this label"). Same rules as [addFix].
  Future<int> addTagFamilyFix(TagFamilyFix fix) {
    _checkSongId(fix.action, fix.songId);
    if (fix.action != LabelFixAction.clear && !_isKnownTag(fix)) {
      throw ArgumentError('Unknown ${fix.family.name} tag "${fix.value}".');
    }
    return _db.transaction(() async {
      await _db.tagFamilyFixQueries.deleteSameFixes(
        songId: fix.songId,
        family: fix.family,
        action: fix.action,
        value: fix.value,
      );
      return _db.tagFamilyFixQueries.insertFix(
        TagFamilyFixesCompanion.insert(
          songId: Value(fix.songId),
          family: fix.family,
          action: fix.action,
          value: Value(fix.value),
          createdAt: _clock(),
        ),
      );
    });
  }

  /// Undoes a Mood or Instrument fix.
  Future<void> removeTagFamilyFix(int fixId) => _db.tagFamilyFixQueries.deleteFix(fixId);

  /// Undo of [removeTagFamilyFix], as [putFixBack].
  Future<void> putTagFamilyFixBack(TagFamilyFixRow fix) =>
      _db.tagFamilyFixQueries.insertFix(fix.toCompanion(false));

  /// Every Mood and Instrument fix with its id, oldest first.
  Future<List<TagFamilyFixRow>> allTagFamilyFixes() => _db.tagFamilyFixQueries.allFixes();

  Future<List<TagFamilyFixRow>> tagFamilyFixesForSong(int songId) =>
      _db.tagFamilyFixQueries.fixesForSong(songId);

  static void _checkSongId(LabelFixAction action, int? songId) {
    if (action == LabelFixAction.hide && songId != null) {
      throw ArgumentError(
        '"Hide this label" applies to the whole library; '
        'songId must be null.',
      );
    }
    if (action != LabelFixAction.hide && songId == null) {
      throw ArgumentError('Only "Hide this label" may leave songId empty.');
    }
  }

  static bool _isKnownTag(TagFamilyFix fix) => switch (fix.family) {
    TagFamily.mood => SongMood.values.asNameMap().containsKey(fix.value),
    TagFamily.instrument => InstrumentTag.values.asNameMap().containsKey(fix.value),
  };

  /// Every fix with its id, oldest first (later fixes win when applied in
  /// order). Library-wide "Hide this label" fixes have no song id.
  Future<List<LabelFix>> allFixes() => _db.labelQueries.allFixes();

  Future<List<LabelFix>> fixesForSong(int songId) => _db.labelQueries.fixesForSong(songId);

  /// In the user's order. A style that an older version pinned under both of its groups is one pin.
  Stream<List<PinnedLabel>> watchPinnedLabels() =>
      _db.labelQueries.watchPinnedLabels().map(_oncePerLabel);

  static List<PinnedLabel> _oncePerLabel(List<PinnedLabel> pins) {
    final seen = <(LabelKind, String)>{};
    return [
      for (final pin in pins)
        if (seen.add((pin.kind, labelIdentity(pin.kind, pin.label)))) pin,
    ];
  }

  static bool _isPinOf(PinnedLabel pin, LabelKind kind, String label) =>
      pin.kind == kind && labelIdentity(kind, pin.label) == labelIdentity(kind, label);

  /// Pins a label at the end of the Styles tab (no-op if already pinned).
  Future<void> pin(LabelKind kind, String label) {
    return _db.transaction(() async {
      final pinned = await _db.labelQueries.pinnedLabelsInOrder();
      if (pinned.any((p) => _isPinOf(p, kind, label))) return;
      await _db.labelQueries.insertPinned(kind, label, pinned.length);
    });
  }

  /// Puts back a label that was pinned at place [index] (no-op if it is pinned again already).
  Future<void> pinAt(LabelKind kind, String label, int index) {
    return _db.transaction(() async {
      final pinned = await _db.labelQueries.pinnedLabelsInOrder();
      if (pinned.any((p) => _isPinOf(p, kind, label))) return;
      await pin(kind, label);
      if (index < pinned.length) await movePinned(pinned.length, index);
    });
  }

  Future<void> unpin(LabelKind kind, String label) {
    return _db.transaction(() async {
      for (final pin in await _db.labelQueries.pinnedLabelsInOrder()) {
        if (_isPinOf(pin, kind, label)) await _db.labelQueries.deletePinned(kind, pin.label);
      }
      final remaining = await _db.labelQueries.pinnedLabelsInOrder();
      await _db.labelQueries.writePinnedPositions([for (final p in remaining) p.id]);
    });
  }

  /// Moves the pinned label at [fromIndex] to [toIndex].
  Future<void> movePinned(int fromIndex, int toIndex) {
    return _db.transaction(() async {
      final stored = await _db.labelQueries.pinnedLabelsInOrder();
      final shown = _oncePerLabel(stored);
      // The places are those the user sees, so a second pin of one style goes first.
      for (final pin in stored) {
        if (!shown.contains(pin)) await _db.labelQueries.deletePinned(pin.kind, pin.label);
      }
      final ids = [for (final pin in shown) pin.id];
      RangeError.checkValidIndex(fromIndex, ids, 'fromIndex');
      RangeError.checkValidIndex(toIndex, ids, 'toIndex');
      ids.insert(toIndex, ids.removeAt(fromIndex));
      await _db.labelQueries.writePinnedPositions(ids);
    });
  }
}

/// A stored fix as the label rules take it.
UserLabelFix userLabelFixOf(LabelFix row) =>
    UserLabelFix(songId: row.songId, field: row.field, action: row.action, value: row.value);

/// A stored Mood or Instrument fix as the rules take it.
TagFamilyFix tagFamilyFixOf(TagFamilyFixRow row) =>
    TagFamilyFix(songId: row.songId, family: row.family, action: row.action, value: row.value);
