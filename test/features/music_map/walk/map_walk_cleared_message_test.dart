import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/features/music_map/walk/map_walk_cleared_message.dart';
import 'package:music_player/features/music_map/walk/map_walk_view_model.dart';

import '../../../core/ui_test_kit.dart';
import 'walk_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  final walk = walkOver(walkPlaces.sublist(0, 3));
  final other = walkOver(walkPlaces.sublist(3, 5));
  final cleared = find.text('Walk cleared');
  late WidgetRef ref;

  Future<void> show(WidgetTester tester, {Brightness brightness = Brightness.light}) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        child: RepaintBoundary(
          child: themedApp(
            Navigator(
              onGenerateInitialRoutes: (_, _) => [
                MaterialPageRoute<void>(builder: (_) => const Text('before')),
                MaterialPageRoute<void>(
                  builder: (_) => MapWalkClearedMessage(
                    child: Consumer(
                      builder: (_, ownRef, _) {
                        ref = ownRef;
                        ownRef.watch(mapWalkProvider);
                        return const Center(child: Text('map'));
                      },
                    ),
                  ),
                ),
              ],
            ),
            brightness: brightness,
          ),
        ),
      ),
    );
  }

  /// Long enough for a message or a page to come or go. Settling would wait for the message to time
  /// out.
  Future<void> moved(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> clear(WidgetTester tester) async {
    ref.read(mapWalkProvider.notifier)
      ..set(walk)
      ..clear();
    await moved(tester);
    expect(cleared, findsOneWidget);
  }

  testWidgets('Undo brings the walk back', (tester) async {
    await show(tester);
    await clear(tester);
    await tester.tap(find.text('Undo'));
    await moved(tester);
    expect(ref.read(mapWalkProvider).walk, walk);
    expect(cleared, findsNothing);
  });

  testWidgets('goes by itself, and comes again with the next walk that is cleared', (tester) async {
    await show(tester);
    await clear(tester);
    await tester.pump(AppMotion.undoSnackbarVisible);
    await moved(tester);
    expect(cleared, findsNothing);
    await clear(tester);
  });

  testWidgets('goes when another walk shows', (tester) async {
    await show(tester);
    await clear(tester);
    ref.read(mapWalkProvider.notifier).set(other);
    await moved(tester);
    expect(cleared, findsNothing);
  });

  testWidgets('goes when the page closes', (tester) async {
    await show(tester);
    await clear(tester);
    Navigator.of(tester.element(find.text('map'))).pop();
    // First the page goes, then the message.
    await moved(tester);
    await moved(tester);
    expect(cleared, findsNothing);
  });

  testWidgets('leaves a later message of someone else alone', (tester) async {
    await show(tester);
    await clear(tester);
    showAppSnackBar(tester.element(find.text('map')), message: 'Added to the queue');
    await tester.pump(const Duration(milliseconds: 500));
    ref.read(mapWalkProvider.notifier).set(other);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Added to the queue'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  for (final brightness in Brightness.values) {
    testWidgets('picture, ${brightness.name}', (tester) async {
      await show(tester, brightness: brightness);
      await clear(tester);
      await saveWalkPicture(tester, 'cleared-${brightness.name}');
    });
  }
}
