import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/route_opening_builder.dart';

void main() {
  late List<bool> built;
  setUp(() => built = []);

  Widget page() => RouteOpeningBuilder(
    builder: (_, isOpening) {
      built.add(isOpening);
      return const Scaffold(
        body: Hero(tag: 'cover', child: SizedBox.square(dimension: 40)),
      );
    },
  );

  testWidgets('a pushed page is opening until it is in place, and not again when it leaves', (
    tester,
  ) async {
    // The flying cover makes the navigator measure the page off screen first.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Hero(tag: 'cover', child: SizedBox.square(dimension: 20)),
        ),
      ),
    );
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => page()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(built, isNotEmpty);
    expect(built, everyElement(isTrue));

    await tester.pumpAndSettle();
    expect(built.last, isFalse);
    expect(built.where((isOpening) => !isOpening), hasLength(1));

    built.clear();
    navigator.pop();
    await tester.pumpAndSettle();
    expect(built, isNot(contains(true)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a page left before it was in place causes no error', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => page()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.byType(RouteOpeningBuilder), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the first page, or no page at all, is not opening', (tester) async {
    await tester.pumpWidget(MaterialApp(home: page()));
    expect(built, isNot(contains(true)));
    built.clear();
    await tester.pumpWidget(
      RouteOpeningBuilder(
        key: UniqueKey(),
        builder: (_, isOpening) {
          built.add(isOpening);
          return const SizedBox();
        },
      ),
    );
    expect(built, [false]);
  });
}
