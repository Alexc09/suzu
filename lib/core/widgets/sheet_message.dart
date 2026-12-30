import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../delete/undo_countdown.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import 'floating_message.dart';
import 'over_sheets.dart';
import 'undo_snackbar.dart';

typedef _ShownMessage = ({
  String message,
  UndoAction? onUndo,
  MessageAction? action,
  UndoTime undoTime,
  bool stays,
});

/// A message, with or without Undo or another action, over an open sheet: the page's own messages
/// lie under it. When the sheet closes, [moveToPage] shows the message there, so its button still
/// works; the time of an Undo goes on from where it was. It stays near the bottom of the screen there,
/// also on Now playing, whose own messages show over the cover (user, 2026-12-30).
class SheetMessage {
  OverlayEntry? _entry;
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  _ShownMessage? _shown;

  /// Comes once [_shown] has gone.
  String? _waiting;

  /// What the messages lie over: the sheet, for as long as it is open.
  BuildContext? _sheet;

  /// Where messages go once the sheet has closed.
  ScaffoldMessengerState? _page;

  void show(
    BuildContext context, {
    required String message,
    UndoAction? onUndo,
    MessageAction? action,
    bool stays = false,
    bool waits = false,
    VoidCallback? onClosed,
  }) {
    final page = _page;
    if (page != null) {
      if (page.mounted) {
        PageMessagePlace(
          page,
          margin: AppSizes.sheetMessageMargin,
        ).show(message: message, onUndo: onUndo, action: action, stays: stays, waits: waits);
      }
      return;
    }
    if (waits && _shown != null) {
      _waiting = message;
      return;
    }
    _sheet = context.getElementForInheritedWidgetOfExactType<SheetMessageScope>() ?? context;
    final shown = (
      message: message,
      onUndo: onUndo,
      action: action,
      undoTime: UndoTime(),
      stays: stays,
    );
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
      OverSheets.overlayOf(context).insert(_entry!);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final messenger = _messengerKey.currentState;
      if (messenger == null || _shown != shown) return;
      await _showOn(messenger, shown).closed;
      _afterClosed(shown);
      onClosed?.call();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _afterClosed(_ShownMessage closed) {
    // Its button takes [closed] out of [_shown] by itself; else another message is there by now.
    if (_shown != null && _shown != closed) return;
    final next = _waiting;
    final sheet = _sheet;
    _waiting = null;
    if (next != null && sheet != null && sheet.mounted && _entry != null) {
      show(sheet, message: next);
    } else if (_shown == closed) {
      _remove();
    }
  }

  /// Takes the message away without its `onClosed`, as a sheet opening over this one does with the page's message.
  void hide() => _remove();

  void moveToPage(ScaffoldMessengerState page) {
    final shown = _shown;
    final waiting = _waiting;
    _remove();
    _page = page;
    if (!page.mounted) return;
    if (shown != null && !shown.undoTime.isOver) _showOn(page, shown);
    if (waiting != null) {
      PageMessagePlace(
        page,
        margin: AppSizes.sheetMessageMargin,
      ).show(message: waiting, waits: true);
    }
  }

  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> _showOn(
    ScaffoldMessengerState messenger,
    _ShownMessage shown,
  ) {
    final (:message, :onUndo, :action, :undoTime, :stays) = shown;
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
              // A failure is told here: over the sheet, or on the page once it has closed.
              return undoOrTell(_SheetMessagePlace(this, _sheet!), onUndo);
            },
      action: action == null ? null : (label: action.label, onPressed: pressed(action.onPressed)),
      undoTime: undoTime,
      stays: stays,
      margin: AppSizes.sheetMessageMargin,
    );
  }

  void _remove() {
    _shown = null;
    _waiting = null;
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
  }
}

class _SheetMessagePlace implements MessagePlace {
  const _SheetMessagePlace(this._message, this._context);

  final SheetMessage _message;
  final BuildContext _context;

  @override
  AppLocalizations? get l10n {
    final context = _message._page?.context ?? _context;
    return context.mounted ? AppLocalizations.of(context) : null;
  }

  @override
  void show({
    required String message,
    UndoAction? onUndo,
    MessageAction? action,
    bool stays = false,
    bool waits = false,
  }) => _message.show(
    _context,
    message: message,
    onUndo: onUndo,
    action: action,
    stays: stays,
    waits: waits,
  );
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

/// Where a message of [context] goes: over its sheet, on the page once that has closed, and on the page
/// below when [context]'s own page is gone.
MessagePlace messagePlaceOf(BuildContext context) {
  final scope = context.getElementForInheritedWidgetOfExactType<SheetMessageScope>();
  final message = SheetMessageScope.maybeOf(context);
  return scope != null && message != null
      ? _SheetMessagePlace(message, scope)
      : PageMessagePlace(ScaffoldMessenger.of(context));
}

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
