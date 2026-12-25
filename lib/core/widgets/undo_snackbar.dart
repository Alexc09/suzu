import 'dart:async';

import 'package:flutter/material.dart';

import '../delete/delete_undo_card.dart';
import '../delete/undo_countdown.dart';
import '../delete/undo_countdown_look.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'double_tap_guard.dart';
import 'floating_message.dart';

/// A button of a message that is not Undo: "Open", "Play", "Try again".
typedef MessageAction = ({String label, VoidCallback onPressed});

/// Shows the app's snackbar: a message on glass that floats above the mini player or whichever bar
/// is there, and on Now playing over the bottom of the cover. Replaces any message already showing.
///
/// With [onUndo] it has the look and the time of the Undo card after a delete (user, 2026-12-25): it
/// fills up from left to right in 5 s, waits while touched, and a sideways swipe sends it away. Any
/// other button is an [action]: that message, and one without a button, goes after 4 s.
///
/// With a screen reader on, a message with a button stays, so there is time to reach it.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showAppSnackBar(
  BuildContext context, {
  required String message,
  VoidCallback? onUndo,
  MessageAction? action,
}) => showAppSnackBarOn(
  ScaffoldMessenger.of(context),
  message: message,
  onUndo: onUndo,
  action: action,
);

/// As [showAppSnackBar], for a messenger of its own (a message over a sheet). With [undoTime] the
/// fill goes on from there.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showAppSnackBarOn(
  ScaffoldMessengerState messenger, {
  required String message,
  VoidCallback? onUndo,
  MessageAction? action,
  UndoTime? undoTime,
}) {
  assert(onUndo == null || action == null, 'A message has one button: Undo or another action.');
  assert(
    action == null || action.label != AppLocalizations.of(messenger.context).undo,
    'Undo goes in onUndo, which shows the time left.',
  );
  if (onUndo != null) {
    return _showUndoMessage(messenger, message: message, onUndo: onUndo, undoTime: undoTime);
  }
  return showFloatingMessage(
    messenger,
    kind: FloatingMessageKind.snackbar,
    content: _MessageContent(
      message: message,
      button: action == null ? null : _ActionButton(action: action),
    ),
    duration: AppMotion.snackbarVisible,
    persist: action != null && MediaQuery.accessibleNavigationOf(messenger.context),
  );
}

ScaffoldFeatureController<SnackBar, SnackBarClosedReason> _showUndoMessage(
  ScaffoldMessengerState messenger, {
  required String message,
  required VoidCallback onUndo,
  required UndoTime? undoTime,
}) {
  var isShown = true;
  var isUndone = false;
  // Once another message has taken its place, closing would take that one away.
  void close(SnackBarClosedReason reason) {
    if (isShown) messenger.hideCurrentSnackBar(reason: reason);
  }

  final shown = showFloatingMessage(
    messenger,
    kind: FloatingMessageKind.undoCard,
    content: UndoCountdown(
      duration: AppMotion.deleteUndoCard,
      onTimeout: () => close(SnackBarClosedReason.timeout),
      builder: (_, elapsed) => UndoCountdownLook(
        elapsed: elapsed,
        duration: AppMotion.deleteUndoCard,
        child: _MessageContent(
          message: message,
          button: _UndoButton(
            onPressed: () {
              if (isUndone) return;
              isUndone = true;
              close(SnackBarClosedReason.action);
              onUndo();
            },
          ),
        ),
      ),
    ),
    duration: AppMotion.deleteUndoCard,
    // The countdown closes it.
    persist: true,
    dismissDirection: DismissDirection.horizontal,
    undoTime: undoTime,
  );
  unawaited(shown.closed.then((_) => isShown = false));
  return shown;
}

/// A message's button, with what the message needs to lay it out.
abstract class _MessageButton extends StatelessWidget {
  const _MessageButton();

  /// Round the message and its button.
  EdgeInsetsDirectional get messagePadding;

  double widthIn(BuildContext context);
}

double _textWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

class _UndoButton extends _MessageButton {
  const _UndoButton({required this.onPressed});

  final VoidCallback onPressed;

  /// The pill lies as far from the card's edge as in the delete card.
  @override
  EdgeInsetsDirectional get messagePadding => const EdgeInsetsDirectional.fromSTEB(20, 6, 6, 6);

  @override
  double widthIn(BuildContext context) =>
      _textWidth(
        context,
        AppLocalizations.of(context).undo,
        Theme.of(context).textTheme.labelLarge!,
      ) +
      2 * UndoPill.sidePadding;

  @override
  Widget build(BuildContext context) => UndoPill(onPressed: onPressed);
}

class _ActionButton extends _MessageButton {
  const _ActionButton({required this.action});

  final MessageAction action;

  static const double _sidePadding = 12;
  static const double _weight = 650;

  /// The primary colour alone can't stay readable on glass.
  static const double _primaryShare = 0.58;

  @override
  EdgeInsetsDirectional get messagePadding =>
      const EdgeInsetsDirectional.only(start: _MessageContent.start, end: 8);

  TextStyle _style(BuildContext context) => Theme.of(context).textTheme.labelLarge!.copyWith(
    fontWeight: FontWeight.w600,
    fontVariations: const [FontVariation.weight(_weight)],
  );

  @override
  double widthIn(BuildContext context) =>
      _textWidth(context, action.label, _style(context)) + 2 * _sidePadding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return TextButtonTheme(
      data: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, AppSizes.pillButtonSmallHeight),
          padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
          textStyle: _style(context),
        ),
      ),
      child: SnackBarAction(
        label: action.label,
        textColor: Color.lerp(colors.onSurface, colors.primary, _primaryShare),
        onPressed: () {
          // Without animations the message is gone at once.
          DoubleTapGuard.ignoreSecondTap(context);
          action.onPressed();
        },
      ),
    );
  }
}

class _MessageContent extends StatelessWidget {
  const _MessageContent({required this.message, required this.button});

  final String message;
  final _MessageButton? button;

  static const double start = 16;
  static const double _minHeight = 48;
  static const double _gap = 8;

  /// A button wider than this share of the message goes on a line of its own (large text).
  static const double _widestButtonShare = 0.4;

  @override
  Widget build(BuildContext context) {
    final text = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.colors.onSurface),
      ),
    );
    final button = this.button;
    if (button == null) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: start),
          child: Align(alignment: AlignmentDirectional.centerStart, heightFactor: 1, child: text),
        ),
      );
    }
    return Padding(
      padding: button.messagePadding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isButtonWide = button.widthIn(context) > constraints.maxWidth * _widestButtonShare;
          if (!isButtonWide) {
            return Row(
              children: [
                Expanded(child: text),
                const SizedBox(width: _gap),
                button,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(top: AppSpacing.sm, end: _gap),
                child: text,
              ),
              Align(alignment: AlignmentDirectional.centerEnd, child: button),
            ],
          );
        },
      ),
    );
  }
}
