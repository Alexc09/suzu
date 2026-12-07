import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/shared/song_lists/filter_parts.dart';

import '../../core/ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a filter chip is 32 high with its outline (design .chip)', (tester) async {
    await tester.pumpWidget(
      themedApp(
        Center(
          child: SteadyFilterChip(label: 'Relaxed', isSelected: false, onSelected: () {}),
        ),
      ),
    );
    expect(tester.getSize(find.byType(FilterChip)).height, 32);
  });
}
