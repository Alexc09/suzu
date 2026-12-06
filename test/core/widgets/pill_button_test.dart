import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';

import '../ui_test_kit.dart';

/// A disabled tonal pill looks disabled, like the other pill styles (design review A10: Filter's
/// "Clear all" with nothing picked looked tappable).
void main() {
  Color fillOf(WidgetTester tester, String label) => tester
      .widget<Material>(find.ancestor(of: find.text(label), matching: find.byType(Material)).first)
      .color!;

  testWidgets('tonal: filled when on, the disabled fill when off', (tester) async {
    await tester.pumpWidget(
      themedApp(
        Column(
          children: [
            PillButton(label: 'On', style: PillButtonStyle.tonal, onPressed: () {}),
            const PillButton(label: 'Off', style: PillButtonStyle.tonal, onPressed: null),
          ],
        ),
      ),
    );
    final colors = Theme.of(tester.element(find.text('On'))).colorScheme;
    expect(fillOf(tester, 'On'), colors.secondaryContainer);
    expect(fillOf(tester, 'Off'), isNot(colors.secondaryContainer));
  });
}
