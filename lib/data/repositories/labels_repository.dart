import 'package:drift/drift.dart';

import '../clock.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../logic/labels.dart';

/// Labels for the Styles tab: counts after the user's fixes, the fixes
/// themselves, and the pinned labels.
class LabelsRepository {
  LabelsRepository(this._db, this._clock, this._tuning);

  final AppDatabase _db;
  final Clock _clock;
  final LabelTuning _tuning;

  /// Every present song's labels with the counting rules and fixes applied.
  Future<LibraryLabels> libraryLabels() async {
    final guesses = await _db.analysisQueries.presentLabelGuesses();
    final fixes = await _db.labelQueries.allFixes();
    return computeLibraryLabels(
        guesses, [for (final f in fixes) userLabelFixOf(f)], _tuning);
  }

  /// Saves a fix. The same fix saved twice is kept once (the newest), so it
  /// still wins over older, opposite fixes.
  Future<int> addFix(UserLabelFix fix) {
    if (fix.action == LabelFixAction.hide && fix.songId != null) {
      throw ArgumentError('"Hide this label" applies to the whole library; '
          'songId must be null.');
    }
    if (fix.action != LabelFixAction.hide && fix.songId == null) {
      throw ArgumentError('Only "Hide this label" may leave songId empty.');
    }
    return _db.transaction(() async {
      await _db.labelQueries.deleteSameFixes(
          songId: fix.songId,
          field: fix.field,
          action: fix.action,
          value: fix.value);
      return _db.labelQueries.insertFix(LabelFixesCompanion.insert(
        songId: Value(fix.songId),
        field: fix.field,
        action: fix.action,
        value: Value(fix.value),
        createdAt: _clock(),
      ));
    });
  }

  /// Undoes a fix.
  Future<void> removeFix(int fixId) => _db.labelQueries.deleteFix(fixId);

  /// Every fix with its id, oldest first (later fixes win when applied in
  /// order). Library-wide "Hide this label" fixes have no song id.
  Future<List<LabelFix>> allFixes() => _db.labelQueries.allFixes();

  Future<List<LabelFix>> fixesForSong(int songId) =>
      _db.labelQueries.fixesForSong(songId);

  Stream<List<PinnedLabel>> watchPinnedLabels() =>
      _db.labelQueries.watchPinnedLabels();

  /// Pins a label at the end of the Styles tab (no-op if already pinned).
  Future<void> pin(LabelKind kind, String label) {
    return _db.transaction(() async {
      final pinned = await _db.labelQueries.pinnedLabelsInOrder();
      await _db.labelQueries.insertPinned(kind, label, pinned.length);
    });
  }

  Future<void> unpin(LabelKind kind, String label) {
    return _db.transaction(() async {
      await _db.labelQueries.deletePinned(kind, label);
      final remaining = await _db.labelQueries.pinnedLabelsInOrder();
      await _db.labelQueries
          .writePinnedPositions([for (final p in remaining) p.id]);
    });
  }

  /// Moves the pinned label at [fromIndex] to [toIndex].
  Future<void> movePinned(int fromIndex, int toIndex) {
    return _db.transaction(() async {
      final ids = [
        for (final p in await _db.labelQueries.pinnedLabelsInOrder()) p.id,
      ];
      RangeError.checkValidIndex(fromIndex, ids, 'fromIndex');
      RangeError.checkValidIndex(toIndex, ids, 'toIndex');
      ids.insert(toIndex, ids.removeAt(fromIndex));
      await _db.labelQueries.writePinnedPositions(ids);
    });
  }
}

/// A stored fix as the label rules take it.
UserLabelFix userLabelFixOf(LabelFix row) => UserLabelFix(
    songId: row.songId, field: row.field, action: row.action, value: row.value);
