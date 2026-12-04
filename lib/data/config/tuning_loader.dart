import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'tuning.dart';

/// Reads `assets/config/tuning.json` from [bundle]. Never throws: a missing
/// or bad file gives the built-in defaults, and each problem is reported in
/// debug builds.
Future<Tuning> loadTuning(AssetBundle bundle) async {
  String jsonText;
  try {
    jsonText = await bundle.loadString(Tuning.assetPath);
  } on FlutterError catch (e) {
    debugPrint('tuning.json not found, using defaults: ${e.message}');
    return const Tuning();
  }
  final result = Tuning.parse(jsonText);
  for (final problem in result.problems) {
    debugPrint('tuning.json: $problem');
  }
  return result.tuning;
}
