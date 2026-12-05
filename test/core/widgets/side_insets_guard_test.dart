import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/side_insets_guard.dart';

void main() {
  testWidgets('landscape: screens stay clear of a navigation bar at the side', (
    tester,
  ) async {
    // A phone in landscape with 3-button navigation on the right and the cutout on the left.
    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(
      left: 90,
      right: 144,
      bottom: 0,
    );
    addTearDown(tester.view.reset);
    const key = Key('page');
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => SideInsetsGuard(child: child!),
        home: const Scaffold(body: SizedBox.expand(key: key)),
      ),
    );
    final page = tester.getRect(find.byKey(key));
    expect(page.left, 30); // 90 px / 3
    expect(page.right, 800 - 48); // 144 px / 3
  });
}
