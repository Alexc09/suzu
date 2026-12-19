import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/settings/whats_new/whats_new.dart';
import 'package:music_player/features/settings/whats_new/whats_new_page.dart';
import 'package:music_player/features/settings/whats_new/whats_new_row.dart';

import '../../core/ui_test_kit.dart';

void main() {
  group('whats_new.json (content test)', () {
    final result = WhatsNew.parse(File(WhatsNew.assetPath).readAsStringSync());

    test('has no problems', () => expect(result.problems, isEmpty));

    test('lists at least one release, and versions are unique', () {
      expect(result.releases, isNotEmpty);
      final versions = result.releases.map((release) => release.version).toList();
      expect(versions.toSet(), hasLength(versions.length));
    });

    test('lists the version of the app, newest version first', () {
      // "1.2.3" as 1002003.
      final versions = [
        for (final release in result.releases)
          '${release.version}.0'
              .split('.')
              .take(3)
              .fold(0, (number, part) => number * 1000 + int.parse(part)),
      ];
      expect(versions, [...versions]..sort((a, b) => b.compareTo(a)));
      final appVersion = RegExp(
        r'^version: ([\d.]+)',
        multiLine: true,
      ).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1)!;
      expect(result.releases.map((release) => release.version), contains(appVersion));
    });
  });

  group('WhatsNew.parse', () {
    test('a different format version gives no releases', () {
      final result = WhatsNew.parse('{"version": 2, "releases": []}');
      expect(result.releases, isEmpty);
      expect(result.problems.single, contains('version 2'));
    });

    test('broken JSON gives no releases and never throws', () {
      expect(WhatsNew.parse('{').releases, isEmpty);
    });

    test('a change without English is skipped, the rest of the release stays', () {
      final result = WhatsNew.parse('''
        {"version": 1, "releases": [
          {"version": "1.1", "changes": [{"de": "Nur Deutsch"}, {"en": "Kept", "de": "Behalten"}]}
        ]}''');
      expect(result.releases.single.changes, hasLength(1));
      expect(result.problems.single, contains('changes[0]'));
    });

    test('a release with no usable change is skipped', () {
      final result = WhatsNew.parse('''
        {"version": 1, "releases": [
          {"version": "1.1", "changes": [{"en": ""}]},
          {"version": "1.0", "changes": [{"en": "Plays music"}]}
        ]}''');
      expect(result.releases.map((release) => release.version), ['1.0']);
    });

    test('changesIn picks the language and falls back to English', () {
      const release = WhatsNewRelease(
        version: '1.1',
        changes: [
          {'en': 'Kept', 'de': 'Behalten'},
          {'en': 'Only English'},
        ],
      );
      expect(release.changesIn('de'), ['Behalten', 'Only English']);
      expect(release.changesIn('en'), ['Kept', 'Only English']);
    });
  });

  group('screens', () {
    setUpAll(loadAppFonts);
    const releases = [
      WhatsNewRelease(
        version: '1.1',
        changes: [
          {'en': 'A made-up change in 1.1'},
        ],
      ),
      WhatsNewRelease(
        version: '1.0',
        changes: [
          {'en': 'A made-up change in 1.0'},
          {'en': 'Another made-up change'},
        ],
      ),
    ];

    Widget app(Widget page, {Brightness brightness = Brightness.light, double textScale = 1}) =>
        ProviderScope(
          overrides: [whatsNewProvider.overrideWith((ref) => releases)],
          child: themedApp(page, brightness: brightness, textScale: textScale),
        );

    for (final variant in themeVariants) {
      testWidgets('What’s new in ${variant.name}', (tester) async {
        usePhoneWindow(tester);
        await tester.pumpWidget(
          app(const WhatsNewPage(), brightness: variant.brightness, textScale: variant.textScale),
        );
        await tester.pumpAndSettle();
        expect(find.text('Our promise: no update removes a feature'), findsOneWidget);
        expect(find.text('Version 1.1'), findsOneWidget);
        expect(find.text('A made-up change in 1.1'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('Another made-up change'), 300);
        expect(find.text('Version 1.0'), findsOneWidget);
        await expectAccessibleTapTargets(tester);
      });
    }

    testWidgets('the row names the newest version and opens the page', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app(const Material(child: WhatsNewRow())));
      await tester.pumpAndSettle();
      expect(find.text('Version 1.1'), findsOneWidget);

      await tester.tap(find.text('What’s new'));
      await tester.pumpAndSettle();
      expect(find.byType(WhatsNewPage), findsOneWidget);
    });

    testWidgets('a broken file still shows the promise card', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [whatsNewProvider.overrideWith((ref) => const <WhatsNewRelease>[])],
          child: themedApp(const WhatsNewPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Our promise: no update removes a feature'), findsOneWidget);
      expect(find.textContaining('Version'), findsNothing);
    });
  });
}
