import 'package:drift_flutter/drift_flutter.dart';

import 'app_database.dart';

/// File name (without extension) of the database in the app's documents
/// folder. Changing it loses the user's data.
const String databaseName = 'music_player';

/// Opens the on-device database. drift_flutter runs SQLite in a background
/// isolate, so queries never block the UI thread.
AppDatabase openAppDatabase() => AppDatabase(driftDatabase(name: databaseName));
