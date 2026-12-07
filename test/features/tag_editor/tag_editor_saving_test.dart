import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/features/tag_editor/tag_editor_page.dart';
import 'package:music_player/features/tag_editor/tag_editor_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import 'tag_editor_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('while saving, the sheet can’t be dragged away and Back does nothing', (
    tester,
  ) async {
    final phone = TagEditorPhone();
    addTearDown(phone.db.close);
    final ids = await phone.seed([
      {
        'TITLE': ['Tune'],
      },
    ]);
    final gate = phone.files.writeGate = Completer<void>();
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...phone.overrides,
          libraryServiceProvider.overrideWithValue(FakeLibraryService()),
        ],
        child: themedApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TagEditorPage(request: TagEditorRequest(ids)),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Tune'), 'New');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PillButton, 'Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PillButton, 'Save').last);
    await tester.pump(const Duration(seconds: 1));

    const sheetTitle = 'Save changes to this file?';
    await tester.fling(find.text(sheetTitle), const Offset(0, 500), 3000);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(sheetTitle), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Discard your changes?'), findsNothing);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(TagEditorPage), findsNothing);
    expect(find.text('Undo'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 15));
  });
}
