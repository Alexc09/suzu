import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Layering rules from docs/architecture.md › Layers, checked on every import line under lib/:
/// a folder never imports a folder that [_forbidden] lists for it, and no feature imports another
/// feature. Only lib/app/ may import everything.
/// Allowed exceptions are old debt: none so far. Never add one without a reason in the commit.
const _packagePrefix = 'package:music_player/';
const _forbidden = {
  'core': ['data', 'platform', 'shared', 'features', 'app'],
  'platform': ['data', 'shared', 'features', 'app'],
  'data': ['shared', 'features', 'app'],
  'shared': ['features', 'app'],
  'features': ['app'],
};

final _importLine = RegExp(r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''', multiLine: true);

/// The lib-relative path an import points to, or null for other packages and dart: libraries.
String? _libTarget(String importingFile, String uri) {
  if (uri.startsWith(_packagePrefix)) return uri.substring(_packagePrefix.length);
  if (uri.contains(':')) return null;
  return p.posix.normalize(p.posix.join(p.posix.dirname(importingFile), uri));
}

/// Every (file, target) import pair in lib/, with paths relative to lib/.
List<({String file, String target})> _libImports() {
  final imports = <({String file, String target})>[];
  for (final entity in Directory('lib').listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final file = p.posix.joinAll(p.split(p.relative(entity.path, from: 'lib')));
    for (final match in _importLine.allMatches(entity.readAsStringSync())) {
      final target = _libTarget(file, match.group(1)!);
      if (target != null) imports.add((file: file, target: target));
    }
  }
  return imports;
}

String? _featureOf(String libPath) {
  final parts = libPath.split('/');
  return parts.length > 2 && parts[0] == 'features' ? parts[1] : null;
}

/// The broken rules among [imports]; exposed so the rule itself can be tested below.
List<String> layeringViolations(List<({String file, String target})> imports) => [
  for (final import in imports)
    if (_forbidden[import.file.split('/').first]?.contains(import.target.split('/').first) ?? false)
      '${import.file} imports ${import.target}: lib/${import.file.split('/').first}/ must not '
          'import lib/${import.target.split('/').first}/. Move what both need to a folder both may '
          'import, or pass it in through a provider that lib/app/ fills in.'
    else if (_featureOf(import.file) != null &&
        _featureOf(import.target) != null &&
        _featureOf(import.file) != _featureOf(import.target))
      '${import.file} imports ${import.target}: a feature must not import another feature. Move '
          'what both need to lib/shared/ or lib/core/, or pass it in through a provider that '
          'lib/app/ fills in.',
];

void main() {
  test('lib/ follows the layering rules', () {
    final imports = _libImports();
    expect(
      imports,
      isNotEmpty,
      reason: 'the scan found no imports; is the working directory the project root?',
    );
    final violations = layeringViolations(imports);
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('the rule catches every kind of bad import, relative or package', () {
    expect(
      layeringViolations([
        (
          file: 'core/widgets/a.dart',
          target: _libTarget('core/widgets/a.dart', '../../data/db.dart')!,
        ),
        (
          file: 'core/theme/b.dart',
          target: _libTarget('core/theme/b.dart', 'package:music_player/platform/x.dart')!,
        ),
        (
          file: 'features/home/c.dart',
          target: _libTarget('features/home/c.dart', '../library/d.dart')!,
        ),
        (file: 'features/home/e.dart', target: _libTarget('features/home/e.dart', 'f.dart')!),
        (file: 'shared/song_lists/h.dart', target: 'features/home/c.dart'),
        (file: 'data/i.dart', target: 'shared/song_lists/h.dart'),
        (file: 'features/home/j.dart', target: 'shared/song_lists/h.dart'),
        (file: 'app/g.dart', target: 'features/home/c.dart'),
      ]),
      hasLength(5),
    );
  });

  for (final MapEntry(key: folder, value: forbiddenFolders) in _forbidden.entries) {
    for (final forbidden in forbiddenFolders) {
      test('lib/$folder/ must not import lib/$forbidden/', () {
        final file = '$folder/a/b.dart';
        for (final uri in ['../../$forbidden/c/d.dart', '$_packagePrefix$forbidden/c/d.dart']) {
          expect(layeringViolations([(file: file, target: _libTarget(file, uri)!)]), [
            contains('lib/$folder/ must not import lib/$forbidden/'),
          ], reason: uri);
        }
      });
    }
  }

  test('imports the layers allow are fine', () {
    expect(
      layeringViolations([
        (file: 'platform/a.dart', target: 'core/b.dart'),
        (file: 'data/a.dart', target: 'platform/models.dart'),
        (file: 'shared/song_lists/a.dart', target: 'data/b.dart'),
        (file: 'features/home/a.dart', target: 'platform/providers.dart'),
        (file: 'app/a.dart', target: 'data/b.dart'),
      ]),
      isEmpty,
    );
  });
}
