import 'package:drift/drift.dart';

/// Reads [column] from the rows of a joined or `selectOnly` query, as [TypedResult.read] does,
/// but by the column's name in the raw row. [TypedResult.read] hashes the column's table and name
/// several times per value, which blocks the UI thread for long on a list of all songs. Make the
/// reader once per query, not once per row. The query must select [column].
T? Function(TypedResult row) rawReader<T extends Object>(GeneratedColumn<T> column) {
  final name = '${column.tableName}.${column.$name}';
  final type = column.driftSqlType;
  return (row) => row.rawData.readNullableWithType(type, name);
}
