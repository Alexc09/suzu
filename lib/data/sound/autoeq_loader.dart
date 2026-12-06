import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'autoeq_index.dart';

/// Reads the AutoEq database (about 3 MB) and parses it in a background isolate, so the sheet
/// stays smooth while it opens.
Future<AutoEqIndex> loadAutoEqIndex(AssetBundle bundle) async {
  final jsonText = await bundle.loadString(AutoEqIndex.assetPath, cache: false);
  return Isolate.run(() => AutoEqIndex.parse(jsonText));
}

/// The asset bundle the database is read from. Tests override it with a small fixture.
final autoEqBundleProvider = Provider<AssetBundle>((ref) => rootBundle);

/// The AutoEq database, loaded the first time "Find your headphones" opens (not at app start),
/// then kept for the rest of the session.
final autoEqIndexProvider = FutureProvider<AutoEqIndex>(
  (ref) => loadAutoEqIndex(ref.watch(autoEqBundleProvider)),
);
