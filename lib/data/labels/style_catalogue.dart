import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'style_catalogue_parse.dart';

export 'style_catalogue_parse.dart';

/// Reads `assets/labels/discogs400_styles.json` from [bundle]. Never throws: a missing or bad
/// file gives an empty list (the "Wrong tag?" style search then offers only the styles already
/// in the library), and each problem is reported in debug builds.
Future<List<String>> loadStyleCatalogue(AssetBundle bundle) async {
  String jsonText;
  try {
    jsonText = await bundle.loadString(styleCatalogueAssetPath);
  } on FlutterError catch (e) {
    debugPrint('discogs400_styles.json not found: ${e.message}');
    return const [];
  }
  final result = parseStyleCatalogue(jsonText);
  for (final problem in result.problems) {
    debugPrint('discogs400_styles.json: $problem');
  }
  return result.styles;
}

/// Every style the AI knows ("Electronic---Trip Hop"), in file order, for the "Wrong tag?"
/// style search. Loaded once.
final styleCatalogueProvider = FutureProvider<List<String>>(
  (ref) => loadStyleCatalogue(rootBundle),
);
