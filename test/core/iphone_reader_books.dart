import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

/// Test binding that notes every update for the screen reader in [tree]. Make it first in `main`.
class IPhoneReaderBinding extends AutomatedTestWidgetsFlutterBinding {
  final IPhoneTree tree = IPhoneTree();

  @override
  ui.SemanticsUpdateBuilder createSemanticsUpdateBuilder() => _RecordingBuilder(tree);
}

/// Which parts the iPhone still has, each with its children in reading order.
///
/// The iPhone forgets every part that can't be reached from the top. If a later update names such a
/// part without sending it again, Flutter 3.44.1 empties the whole tree there until the app restarts
/// (flutter/flutter#194541). [lostParts] lists those.
class IPhoneTree {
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

  final IPhoneTree _tree;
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
