import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'floating_message.dart';
import 'undo_snackbar.dart';

/// A message with an action ("Undo") over an open sheet: the page's own messages lie under it. When
/// the sheet closes, [moveToPage] shows the message there, so its action still works.
class SheetMessage {
  OverlayEntry? _entry;
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  ({String message, String actionLabel, VoidCallback onAction})? _shown;

  void show(
    BuildContext context, {
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    final shown = (message: message, actionLabel: actionLabel, onAction: onAction);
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
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void moveToPage(ScaffoldMessengerState page) {
    final shown = _shown;
    _remove();
    if (shown != null && page.mounted) _showOn(page, shown);
  }

  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> _showOn(
    ScaffoldMessengerState messenger,
    ({String message, String actionLabel, VoidCallback onAction}) shown,
  ) => showAppSnackBarOn(
    messenger,
    message: shown.message,
    action: (
      label: shown.actionLabel,
      onPressed: () {
        _shown = null;
        shown.onAction();
      },
    ),
  );

  void _remove() {
    _shown = null;
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }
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
