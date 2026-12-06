import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

part 'smart_playlist_queries.g.dart';

/// Smart playlists' rows. Rules stay JSON text here; `SmartPlaylistRepository` reads them.
@DriftAccessor(tables: [SmartPlaylists])
class SmartPlaylistQueries extends DatabaseAccessor<AppDatabase> with _$SmartPlaylistQueriesMixin {
  SmartPlaylistQueries(super.attachedDatabase);

  SimpleSelectStatement<$SmartPlaylistsTable, SmartPlaylistRow> _inOrder() =>
      select(smartPlaylists)
        ..orderBy([(p) => OrderingTerm.asc(p.createdAt), (p) => OrderingTerm.asc(p.id)]);

  /// Every row in creation order (the Playlists tab's order).
  Future<List<SmartPlaylistRow>> all() => _inOrder().get();

  /// [all], re-emitted on every change.
  Stream<List<SmartPlaylistRow>> watchAll() => _inOrder().watch();

  Future<SmartPlaylistRow?> byId(int id) =>
      (select(smartPlaylists)..where((p) => p.id.equals(id))).getSingleOrNull();

  Future<int> insertRow(SmartPlaylistsCompanion row) => into(smartPlaylists).insert(row);

  /// Writes the given columns of row [id]; returns how many rows changed (0 or 1).
  Future<int> updateRow(int id, SmartPlaylistsCompanion changes) =>
      (update(smartPlaylists)..where((p) => p.id.equals(id))).write(changes);

  Future<int> deleteRow(int id) => (delete(smartPlaylists)..where((p) => p.id.equals(id))).go();
}
