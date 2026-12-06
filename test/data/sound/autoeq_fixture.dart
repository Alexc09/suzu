import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A small made-up database in the bundled file's format.
const autoEqFixture = '''
{
  "source": "test", "licence": "MIT", "commit": "x", "fetched": "2026-12-06",
  "models": [
    {"id": "o-hd-600", "name": "Sennheiser HD 600", "src": "oratory1990", "kind": "Over-ear",
     "preamp": -6, "f": [["LSC", 105, 6.5, 0.7], ["PK", 125, -2.7, 0.55], ["HSC", 10000, -3.1, 0.7]]},
    {"id": "c-hd-600", "name": "Sennheiser HD 600", "src": "crinacle (GRAS 43AG-7)",
     "kind": "Over-ear", "preamp": -5, "f": [["PK", 1000, 2, 1]]},
    {"id": "o-buds", "name": "Café Buds", "src": "oratory1990", "kind": "In-ear",
     "preamp": -2, "f": [["PK", 3000, -2, 4]]},
    {"id": "o-thd", "name": "Acme THD 6000", "src": "oratory1990", "kind": "Earbud",
     "preamp": -1, "f": [["PK", 500, 1, 1]]},
    {"id": "bad-type", "name": "Broken", "src": "x", "kind": "Over-ear", "preamp": 0,
     "f": [["XX", 500, 1, 1]]},
    {"id": "bad-kind", "name": "Broken 2", "src": "x", "kind": "Helmet", "preamp": 0, "f": []}
  ]
}
''';

/// Serves [files] as assets, like the app bundle.
class FixtureBundle extends CachingAssetBundle {
  FixtureBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final text = files[key];
    if (text == null) throw FlutterError('no asset $key');
    return ByteData.sublistView(utf8.encode(text));
  }
}
