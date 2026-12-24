import 'package:flutter/material.dart';

import '../delete/undo_countdown.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'double_tap_guard.dart';
import 'floating_message.dart';

/// Shows the app's snackbar: a message on glass for 4 s, with an optional action ("Undo" by
/// default). It floats above the mini player or whichever bar is there, and on Now playing over
/// the bottom of the cover. Replaces any message already showing.
///
/// It hides after 4 s even with an action. With a screen reader on it stays, so there is time to
/// reach the action (as the delete Undo does).
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showAppSnackBar(
  BuildContext context, {
  required String message,
  VoidCallback? onUndo,
  String? actionLabel,
}) => showAppSnackBarOn(
  ScaffoldMessenger.of(context),
  message: message,
  action: onUndo == null
      ? null
      : (label: actionLabel ?? AppLocalizations.of(context).undo, onPressed: onUndo),
);

/// As [showAppSnackBar], for a messenger of its own (a message over a sheet).
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showAppSnackBarOn(
  ScaffoldMessengerState messenger, {
  required String message,
  ({String label, VoidCallback onPressed})? action,
}) => showFloatingMessage(
  messenger,
  kind: FloatingMessageKind.snackbar,
  content: _SnackBarContent(message: message, action: action),
  duration: AppMotion.snackbarVisible,
  persist: action != null && MediaQuery.accessibleNavigationOf(messenger.context),
);

/// The app's snackbar with "Undo" for something of the user's that would be lost: it stays
/// [AppMotion.undoSnackbarVisible] and waits while it is touched, as the Undo after a delete does.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showWaitingUndoSnackBar(
  BuildContext context, {
  required String message,
  required VoidCallback onUndo,
}) {
  late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> shown;
  final content = _SnackBarContent(
    message: message,
    action: (label: AppLocalizations.of(context).undo, onPressed: onUndo),
  );
  return shown = showFloatingMessage(
    ScaffoldMessenger.of(context),
    kind: FloatingMessageKind.snackbar,
    content: UndoCountdown(
      duration: AppMotion.undoSnackbarVisible,
      onTimeout: () => shown.close(),
      builder: (_, _) => content,
    ),
    duration: AppMotion.undoSnackbarVisible,
    // The countdown closes it.
    persist: true,
  );
}

class _SnackBarContent extends StatelessWidget {
  const _SnackBarContent({required this.message, required this.action});

  final String message;
  final ({String label, VoidCallback onPressed})? action;

  static const double _minHeight = 48;
  static const double _messageStart = 16;
  static const double _end = 8;
  static const double _gap = 8;
  static const double _actionSidePadding = 12;
  static const double _actionWeight = 650;

  /// The primary colour alone can't stay readable on glass.
  static const double _actionPrimaryShare = 0.58;

  /// An action wider than this share of the message goes on a line of its own (large text).
  static const double _widestActionShare = 0.4;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final action = this.action;
    final text = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Text(message, style: textTheme.bodyMedium?.copyWith(color: colors.onSurface)),
    );
    if (action == null) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _messageStart),
          child: Align(alignment: AlignmentDirectional.centerStart, heightFactor: 1, child: text),
        ),
      );
    }
    final actionStyle = textTheme.labelLarge!.copyWith(
      fontWeight: FontWeight.w600,
      fontVariations: const [FontVariation.weight(_actionWeight)],
    );
    final button = TextButtonTheme(
      data: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, AppSizes.pillButtonSmallHeight),
          padding: const EdgeInsets.symmetric(horizontal: _actionSidePadding),
          textStyle: actionStyle,
        ),
      ),
      child: SnackBarAction(
        label: action.label,
        textColor: Color.lerp(colors.onSurface, colors.primary, _actionPrimaryShare),
        onPressed: () {
          // Without animations the message is gone at once.
          DoubleTapGuard.ignoreSecondTap(context);
          action.onPressed();
        },
      ),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: _messageStart, end: _end),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isActionWide =
              _widthOf(context, action.label, actionStyle) >
              constraints.maxWidth * _widestActionShare;
          if (!isActionWide) {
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
                padding: const EdgeInsetsDirectional.only(top: AppSpacing.sm, end: _end),
                child: text,
              ),
              Align(alignment: AlignmentDirectional.centerEnd, child: button),
            ],
          );
        },
      ),
    );
  }

  double _widthOf(BuildContext context, String label, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width + 2 * _actionSidePadding;
    painter.dispose();
    return width;
  }
}
