import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../widgets/floating_message.dart';
import 'delete_undo_card.dart';
import 'undo_countdown.dart';
import 'undo_countdown_look.dart';

/// The slim Undo card that fills up, for something that is not a song (design 2026-12-21, "The Undo
/// card that fills up": "Stopped looking in Download"): the delete card's look and 5 s, with an icon
/// in a square in place of the covers. It waits while touched; a sideways swipe sends it away.
class IconUndoCard extends StatelessWidget {
  const IconUndoCard({
    super.key,
    required this.icon,
    required this.message,
    required this.undoLabel,
    required this.onUndo,
    required this.onTimeout,
  });

  final IconData icon;

  /// One line, with the name of what changed in [boldWeight].
  final InlineSpan message;

  /// What a screen reader says for Undo ("Undo: look in Download again").
  final String undoLabel;
  final VoidCallback onUndo;
  final VoidCallback onTimeout;

  /// The weight of the name in [message].
  static const FontWeight boldWeight = AppFontWeights.semiBoldPlus;
  static const double _iconBox = 40;
  static const double _iconRadius = 8;
  static const double _gap = 12;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(8, 6, 6, 6);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return UndoCountdown(
      duration: AppMotion.deleteUndoCard,
      onTimeout: onTimeout,
      builder: (context, elapsed) => UndoCountdownLook(
        elapsed: elapsed,
        duration: AppMotion.deleteUndoCard,
        child: Padding(
          padding: _padding,
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: _iconBox,
                  height: _iconBox,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainer,
                    borderRadius: BorderRadius.circular(_iconRadius),
                  ),
                  child: Icon(icon, color: colors.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: Text.rich(
                  message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: colors.onSurface),
                ),
              ),
              const SizedBox(width: _gap),
              UndoPill(label: undoLabel, onPressed: onUndo),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows an [IconUndoCard] over the page of [context], in place of the message there, and tells a
/// screen reader [spoken].
void showIconUndoCard(
  BuildContext context, {
  required IconData icon,
  required InlineSpan message,
  required String spoken,
  required String undoLabel,
  required VoidCallback onUndo,
}) {
  late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> card;
  card = showFloatingMessage(
    ScaffoldMessenger.of(context),
    kind: FloatingMessageKind.undoCard,
    content: IconUndoCard(
      icon: icon,
      message: message,
      undoLabel: undoLabel,
      onUndo: () {
        card.close();
        onUndo();
      },
      onTimeout: () => card.close(),
    ),
    // The card's countdown closes it.
    duration: _untilClosed,
    dismissDirection: DismissDirection.horizontal,
  );
  SemanticsService.sendAnnouncement(View.of(context), spoken, Directionality.of(context));
}

const Duration _untilClosed = Duration(days: 1);

/// [full] with [name] in [IconUndoCard.boldWeight].
TextSpan spanWithBoldName(String full, String name) {
  final start = full.indexOf(name);
  if (start < 0) return TextSpan(text: full);
  return TextSpan(
    children: [
      TextSpan(text: full.substring(0, start)),
      TextSpan(
        text: name,
        style: const TextStyle(fontWeight: IconUndoCard.boldWeight),
      ),
      TextSpan(text: full.substring(start + name.length)),
    ],
  );
}
