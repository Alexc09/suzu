import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/search_text_field.dart';

import 'ui_test_kit.dart';

/// The × of the field as the filter lists, Pick labels and the tag pickers show it: without a
/// focus node of the page.
void main() {
  Future<TextEditingController> showField(WidgetTester tester, List<String> changes) async {
    usePhoneWindow(tester);
    final words = TextEditingController();
    addTearDown(words.dispose);
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: SearchTextField(
            controller: words,
            label: 'Search',
            hint: 'Search',
            onChanged: changes.add,
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'jazz');
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    return words;
  }

  for (final (name, closeKeyboard) in [
    (
      'Back closed the keyboard and the field kept the focus',
      (WidgetTester tester) {
        tester.testTextInput.hide();
      },
    ),
    (
      'the field lost the focus',
      (WidgetTester tester) {
        FocusManager.instance.primaryFocus!.unfocus();
      },
    ),
  ]) {
    testWidgets('× clears the words and opens the keyboard: $name', (tester) async {
      final changes = <String>[];
      final words = await showField(tester, changes);
      closeKeyboard(tester);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);

      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
      expect(words.text, isEmpty);
      expect(changes, ['jazz', '']);
      expect(tester.testTextInput.isVisible, isTrue);
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.focusNode.hasFocus, isTrue);
    });
  }
}
