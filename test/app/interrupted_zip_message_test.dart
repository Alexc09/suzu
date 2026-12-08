import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/interrupted_zip_message.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/platform/fake_song_zip_service.dart';
import 'package:music_player/platform/providers.dart';

void main() {
  testWidgets('the next start says that the app closed before a zip was saved', (tester) async {
    final zips = FakeSongZipService()..interrupted = 'Long drive.zip';
    final container = ProviderContainer(
      overrides: [songZipServiceProvider.overrideWithValue(zips)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
          navigatorKey: container.read(rootNavigatorKeyProvider),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const Scaffold(),
        ),
      ),
    );
    container.read(interruptedZipMessageProvider);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.text('The app closed before “Long drive.zip” was saved. Export it again.'),
      findsOneWidget,
    );
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });
}
