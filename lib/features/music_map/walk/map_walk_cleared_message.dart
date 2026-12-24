import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/undo_snackbar.dart';
import 'map_walk_view_model.dart';

/// Around the map: "Walk cleared" with Undo after the walk was cleared. The message goes when its
/// Undo could do nothing any more: another walk shows, or the page has closed.
class MapWalkClearedMessage extends ConsumerStatefulWidget {
  const MapWalkClearedMessage({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<MapWalkClearedMessage> createState() => _MapWalkClearedMessageState();
}

class _MapWalkClearedMessageState extends ConsumerState<MapWalkClearedMessage> {
  /// The message, while it shows.
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _shown;
  late ScaffoldMessengerState _messenger;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.of(context);
  }

  @override
  void dispose() {
    // Closing it starts an animation, which can't happen while the page is taken down.
    WidgetsBinding.instance.addPostFrameCallback((_) => _close());
    super.dispose();
  }

  void _show() {
    final message = showWaitingUndoSnackBar(
      context,
      message: AppLocalizations.of(context).mapWalkCleared,
      onUndo: ref.read(mapWalkProvider.notifier).undo,
    );
    _shown = message;
    unawaited(
      message.closed.then((_) {
        if (_shown == message) _shown = null;
      }),
    );
  }

  /// Closes only the walk's own message: `close` would take away whichever one shows.
  void _close() {
    if (_messenger.mounted) _shown?.close();
    _shown = null;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(mapWalkProvider.select((state) => state.cleared), (_, cleared) {
      if (cleared == null) {
        _close();
      } else {
        _show();
      }
    });
    return widget.child;
  }
}
