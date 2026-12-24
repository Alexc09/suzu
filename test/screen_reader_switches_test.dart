import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// On an iPhone, VoiceOver calls an on/off button "dimmed" unless its Semantics also says that it is
/// enabled (Flutter hands it to a UISwitch). A choice of a group (radio) is no switch there.
List<String> switchesWithoutEnabled(String source) => [
  for (final start in RegExp(r'Semantics\(').allMatches(source))
    if (_ownArguments(source.substring(start.end)) case final arguments
        when RegExp(r'^\s*(toggled|checked):', multiLine: true).hasMatch(arguments) &&
            !arguments.contains('enabled:') &&
            !arguments.contains('inMutuallyExclusiveGroup: true'))
      arguments.trim(),
];

/// The arguments before `child:`, which stands last.
String _ownArguments(String afterBracket) => afterBracket.split(RegExp(r'\bchild:')).first;

void main() {
  test('every on/off button says whether it is enabled', () {
    final files = Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>().where((file) => file.path.endsWith('.dart'));
    expect(files, isNotEmpty);
    expect({
      for (final file in files)
        if (switchesWithoutEnabled(file.readAsStringSync()) case final found when found.isNotEmpty)
          file.path: found,
    }, isEmpty);
  });

  test('the rule finds a switch without it, and leaves the others alone', () {
    expect(switchesWithoutEnabled('Semantics(\n  toggled: isOn,\n  child: Row())'), hasLength(1));
    expect(switchesWithoutEnabled('Semantics(\n  enabled: true,\n  toggled: isOn,\n)'), isEmpty);
    expect(
      switchesWithoutEnabled('Semantics(\n  inMutuallyExclusiveGroup: true,\n  checked: a,\n)'),
      isEmpty,
    );
  });
}
