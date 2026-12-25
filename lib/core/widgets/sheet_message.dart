import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../delete/undo_countdown.dart';
import 'floating_message.dart';
import 'undo_snackbar.dart';

typedef _ShownMessage = ({
  String message,
  UndoAction? onUndo,
  MessageAction? action,
  UndoTime undoTime,
});

/// A message, with or without Undo or another action, over an open sheet: the page's own messages
/// lie under it. When the sheet closes, [moveToPage] shows the message there, so its button still
/// works; the time of an Undo goes on from where it was.
class SheetMessage {
  OverlayEntry? _entry;
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  _ShownMessage? _shown;

  void show(
    BuildContext context, {
    required String message,
    UndoAction? onUndo,
    MessageAction? action,
    VoidCallback? onClosed,
  }) {
    final shown = (message: message, onUndo: onUndo, action: action, undoTime: UndoTime());
    _shown = shown;
    if (_entry == null) {
      _entry = OverlayEntry(
        builder: (_) => _OnlyMessageTakesTouches(
          child: ScaffoldMessenger(
            key: _messengerKey,
            child: const Scaffold(backgroundColor: Colors.transparent),
          ),
        ),
      );
      Overlay.of(context, rootOverlay: true).insert(_entry!);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final messenger = _messengerKey.currentState;
      if (messenger == null || _shown != shown) return;
      await _showOn(messenger, shown).closed;
      if (_shown == shown) _remove();
      onClosed?.call();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Takes the message away without its `onClosed`, as a sheet opening over this one does with the page's message.
  void hide() => _remove();

  void moveToPage(ScaffoldMessengerState page) {
    final shown = _shown;
    _remove();
    if (shown != null && !shown.undoTime.isOver && page.mounted) _showOn(page, shown);
  }

  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> _showOn(
    ScaffoldMessengerState messenger,
    _ShownMessage shown,
  ) {
    final (:message, :onUndo, :action, :undoTime) = shown;
    VoidCallback pressed(VoidCallback onPressed) => () {
      _shown = null;
      onPressed();
    };
    return showAppSnackBarOn(
      messenger,
      message: message,
      onUndo: onUndo == null
          ? null
          : () {
              _shown = null;
              return onUndo();
            },
      action: action == null ? null : (label: action.label, onPressed: pressed(action.onPressed)),
      undoTime: undoTime,
    );
  }

  void _remove() {
    _shown = null;
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }
}

/// Gives a sheet's content its [SheetMessage], so flows that only get the sheet's context (the
/// "Wrong tag?" fixes inside Song info) show their messages over the sheet.
class SheetMessageScope extends InheritedWidget {
  const SheetMessageScope({super.key, required this.message, required super.child});

  final SheetMessage message;

  static SheetMessage? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SheetMessageScope>()?.message;

  @override
  bool updateShouldNotify(SheetMessageScope oldWidget) => message != oldWidget.message;
}

/// Where a message of [context] goes, for one that comes after a wait: the row or button of [context]
/// can be gone by then.
BuildContext messageHostOf(BuildContext context) =>
    context.getElementForInheritedWidgetOfExactType<SheetMessageScope>() ??
    Navigator.of(context).context;

/// The app's snackbar for [context]: over the sheet when [context] is inside a [SheetMessageScope]
/// (the page's message would lie under the sheet, bug hunt 2026-12-09), on the page otherwise.
void showSnackBarOverSheet(BuildContext context, {required String message, UndoAction? onUndo}) {
  final sheetMessage = SheetMessageScope.maybeOf(context);
  if (sheetMessage == null) {
    showAppSnackBar(context, message: message, onUndo: onUndo);
    return;
  }
  sheetMessage.show(context, message: message, onUndo: onUndo);
}

/// The Scaffold around a message fills the screen. Touches beside the message go to the sheet.
class _OnlyMessageTakesTouches extends SingleChildRenderObjectWidget {
  const _OnlyMessageTakesTouches({super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderOnlyMessageTakesTouches();
}

class _RenderOnlyMessageTakesTouches extends RenderProxyBox {
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final probe = BoxHitTestResult();
    super.hitTest(probe, position: position);
    final isOnMessage = probe.path.any(
      (entry) => switch (entry.target) {
        RenderMetaData(:final metaData) => metaData is FloatingMessageKind,
        _ => false,
      },
    );
    return isOnMessage && super.hitTest(result, position: position);
  }
}
