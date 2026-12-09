import 'package:drift/drift.dart' show ResultSetImplementation, TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Loads [ref] again after every write to one of [tables], for as long as [ref] lives.
///
/// A direct subscription, because watching a `StreamProvider<void>` of these writes reloads only
/// on the first one: each later tick is `null` again, and Riverpod does not notify for an equal
/// value (bug hunt 2026-12-09: Song info stopped following "Wrong tag?" fixes after the first).
void reloadOnTableUpdates(
  Ref ref,
  AppDatabase db,
  Iterable<ResultSetImplementation<dynamic, dynamic>> tables,
) {
  final updates = db
      .tableUpdates(TableUpdateQuery.onAllTables(tables))
      .listen((_) => ref.invalidateSelf());
  ref.onDispose(updates.cancel);
}
