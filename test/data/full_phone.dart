import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:music_player/data/database/app_database.dart';

/// A phone whose storage fills up: while [isFull], [database] refuses every change a moment later, as
/// a real one does. Reading goes on.
class FullPhone extends QueryInterceptor {
  bool isFull = false;

  /// Only new rows find no room, so that the second write of a tap fails and not its first.
  bool isFullForNewRows = false;

  static const Duration _delay = Duration(milliseconds: 50);

  /// An in-memory database on this phone. Close it in `tearDown`.
  late final AppDatabase database = AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory().interceptWith(this),
      closeStreamsSynchronously: true,
    ),
  );

  Future<T> _write<T>(Future<T> Function() write, {bool isNewRow = false}) async {
    if (!isFull && !(isNewRow && isFullForNewRows)) return write();
    await Future<void>.delayed(_delay);
    throw SqliteException(extendedResultCode: 13, message: 'database or disk is full');
  }

  @override
  Future<int> runInsert(QueryExecutor executor, String statement, List<Object?> args) =>
      _write(() => executor.runInsert(statement, args), isNewRow: true);

  @override
  Future<int> runUpdate(QueryExecutor executor, String statement, List<Object?> args) =>
      _write(() => executor.runUpdate(statement, args));

  @override
  Future<int> runDelete(QueryExecutor executor, String statement, List<Object?> args) =>
      _write(() => executor.runDelete(statement, args));

  @override
  Future<void> runBatched(QueryExecutor executor, BatchedStatements statements) =>
      _write(() => executor.runBatched(statements));
}
