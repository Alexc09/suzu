import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../core/ui_test_kit.dart';
import 'layout_faults.dart';
import 'layout_test_kit.dart' show layoutLanguages, layoutTextScales, narrowPhone;

/// A page or a sheet alone on a narrow phone, over its own fake services. The language and the text
/// size change while it stays open. For pages whose services the whole app of [pumpLayoutApp]
/// does not replace.
class ToolsStage {
  ToolsStage(this.tester);

  final WidgetTester tester;
  final ValueNotifier<(String, double)> _look = ValueNotifier(('en', 1));
  final Set<String> _faults = {};
  late BuildContext _context;

  /// Shows an empty page; [open] then opens a page or a sheet from it.
  Future<void> show(List<Override> overrides, void Function(BuildContext context) open) async {
    usePhoneWindow(tester, size: narrowPhone);
    addTearDown(_look.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: ValueListenableBuilder(
          valueListenable: _look,
          builder: (_, look, page) => themedApp(page!, locale: Locale(look.$1), textScale: look.$2),
          child: Builder(
            builder: (context) {
              _context = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    open(_context);
    await settle();
  }

  /// Lets a database answer in real time. Never "until nothing moves": a spinner always does.
  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  /// Between two checks the page is in English at normal size, so a button is found by its words.
  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await settle();
    await tester.tap(finder);
    await settle();
  }

  /// Scrolls the long page in front down until [finder] is there, to the middle: the page's bars lie
  /// over its edges.
  Future<void> reach(Finder finder) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await settle();
  }

  /// [tap] would bring [finder] to the top, below the page's bar.
  Future<void> reachAndTap(Finder finder) async {
    await reach(finder);
    await tester.tap(finder);
    await settle();
  }

  Future<void> type(Finder field, String text) async {
    await tester.ensureVisible(field);
    await tester.enterText(field, text);
    await settle();
  }

  /// Scrolls what is open now through in every language and text size, and keeps the faults for
  /// [expectNoFaults]: one on the first page must not hide those of the next.
  Future<void> check(String name) async {
    for (final textScale in layoutTextScales) {
      for (final language in layoutLanguages) {
        _look.value = (language, textScale);
        await settle();
        final look = '$name $language ${(textScale * 100).round()}%';
        await _lookAt(look, 0);
        final list = _frontList();
        if (list == null) continue;
        list.jumpTo(0);
        await tester.pump();
        await _lookAt(look, 0);
        for (var step = 1; list.pixels < list.maxScrollExtent - 1; step++) {
          list.jumpTo((list.pixels + list.viewportDimension * 0.6).clamp(0, list.maxScrollExtent));
          await tester.pump();
          await _lookAt(look, step);
        }
        list.jumpTo(0);
      }
    }
    _look.value = ('en', 1);
    await settle();
    // An overflow also throws; the list of faults says more.
    for (Object? error; (error = tester.takeException()) != null;) {
      if (!'$error'.contains('overflowed') && !'$error'.contains('Multiple exceptions')) {
        _faults.add('error on $name: $error');
      }
    }
  }

  /// Leaves the page in this look, for a check of its own.
  Future<void> lookAt(String language, double textScale) async {
    _look.value = (language, textScale);
    await settle();
  }

  void expectNoFaults() => expect(_faults, isEmpty, reason: _faults.join('\n'));

  Future<void> _lookAt(String name, int step) async {
    _faults.addAll([for (final fault in layoutFaults(tester)) '$name $fault']);
    await takeLayoutPicture(tester, '$name $step');
  }

  /// The largest list in front that scrolls up and down: a text field scrolls too.
  ScrollPosition? _frontList() {
    final lists = [
      for (final list in tester.stateList<ScrollableState>(find.byType(Scrollable).hitTestable()))
        if (list.position.axis == Axis.vertical && list.position.maxScrollExtent > 0) list.position,
    ]..sort((a, b) => a.viewportDimension.compareTo(b.viewportDimension));
    return lists.lastOrNull;
  }
}
