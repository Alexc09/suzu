import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_color_theme.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/blurred_cover_colors.dart';

/// Over the Blurred cover, an outlined button ("Song info") is light like the other controls,
/// even when the app theme is light (design review C02).
void main() {
  testWidgets('an outlined button reads light on the blur', (tester) async {
    final base = buildAppTheme(AppColorTheme.tonal, Brightness.light);
    await tester.pumpWidget(
      MaterialApp(
        theme: base,
        home: Theme(
          data: BlurredCoverColors.theme(base),
          child: Scaffold(
            body: OutlinedButton(onPressed: () {}, child: const Text('Song info')),
          ),
        ),
      ),
    );
    final label = tester.widget<DefaultTextStyle>(
      find.ancestor(of: find.text('Song info'), matching: find.byType(DefaultTextStyle)).first,
    );
    expect(label.style.color, BlurredCoverColors.onSurface);
  });
}
