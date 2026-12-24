import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';

import '../ui_test_kit.dart';

/// The iPhone forgets every part of the screen reader's tree that can't be reached from the top.
/// If a later update names such a part without sending it again, Flutter 3.44.1 empties the whole
/// tree there until the app restarts (flutter/flutter#194541). These tests keep the same books.
void main() {
  final binding = _RecordingBinding();

  Future<void> fadeIn(WidgetTester tester, Widget slider) async {
    final semantics = tester.ensureSemantics();
    binding.tree.clear();
    Widget page(Widget child) => themedApp(
      Scaffold(
        body: AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: child),
      ),
      brightness: Brightness.light,
      textScale: 1,
      disableAnimations: false,
    );
    await tester.pumpWidget(page(const Text('Before')));
    await tester.pumpWidget(page(slider));
    await tester.pumpAndSettle();
    await tester.pumpWidget(page(const Text('After')));
    await tester.pumpAndSettle();
    expect(binding.tree.updates, greaterThan(2), reason: 'the test must see the updates');
    expect(binding.tree.lostParts, isEmpty);
    semantics.dispose();
  }

  testWidgets('a slider that fades in names no part the iPhone has forgotten', (tester) async {
    await fadeIn(tester, GlassSlider(value: 0.5, onChanged: (_) {}));
  });

  testWidgets('the name stands directly over the slider', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: GlassSlider(label: 'Bass', value: 0.5, onChanged: (_) {}),
        ),
        brightness: Brightness.light,
        textScale: 1,
        disableAnimations: false,
      ),
    );
    final slider = find.semantics.byFlag(ui.SemanticsFlag.isSlider).evaluate().single;
    expect(slider.value, '50%');
    expect(slider.parent!.label, 'Bass');
    semantics.dispose();
  });

  testWidgets('a range slider that fades in names no part the iPhone has forgotten', (
    tester,
  ) async {
    await fadeIn(tester, GlassRangeSlider(values: const RangeValues(0.2, 0.8), onChanged: (_) {}));
  });
}

class _RecordingBinding extends AutomatedTestWidgetsFlutterBinding {
  final _IPhoneTree tree = _IPhoneTree();

  @override
  ui.SemanticsUpdateBuilder createSemanticsUpdateBuilder() => _RecordingBuilder(tree);
}

/// Which parts the iPhone still has, each with its children in reading order.
class _IPhoneTree {
  static const int _rootId = 0;

  final Map<int, List<int>> _parts = {};
  final List<String> lostParts = [];
  int updates = 0;

  void clear() {
    _parts.clear();
    lostParts.clear();
    updates = 0;
  }

  void update(Map<int, ({List<int> reading, List<int> touch})> sent) {
    updates++;
    sent.forEach((id, children) {
      for (final child in {...children.reading, ...children.touch}) {
        if (!sent.containsKey(child) && !_parts.containsKey(child)) {
          lostParts.add('update $updates: part $id names $child');
        }
      }
    });
    sent.forEach((id, children) => _parts[id] = children.reading);
    final reached = <int>{};
    void visit(int id) {
      if (reached.add(id)) _parts[id]?.forEach(visit);
    }

    visit(_rootId);
    _parts.removeWhere((id, _) => !reached.contains(id));
  }
}

/// Passes everything on to the real builder and notes the children of each part.
class _RecordingBuilder implements ui.SemanticsUpdateBuilder {
  _RecordingBuilder(this._tree);

  final _IPhoneTree _tree;
  final ui.SemanticsUpdateBuilder _real = ui.SemanticsUpdateBuilder();
  final Map<int, ({List<int> reading, List<int> touch})> _sent = {};

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final values = invocation.namedArguments;
    if (invocation.memberName == #updateNode) {
      _sent[values[#id] as int] = (
        reading: values[#childrenInTraversalOrder] as Int32List,
        touch: values[#childrenInHitTestOrder] as Int32List,
      );
      return Function.apply(_real.updateNode, const [], values);
    }
    if (invocation.memberName == #updateCustomAction) {
      return Function.apply(_real.updateCustomAction, const [], values);
    }
    return super.noSuchMethod(invocation);
  }

  @override
  ui.SemanticsUpdate build() {
    _tree.update(_sent);
    return _real.build();
  }
}
