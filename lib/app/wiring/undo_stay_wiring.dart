import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_motion.dart';
import '../../platform/providers.dart';

/// How long every Undo stays (`UndoStay` hands it to them): 5 s, or what the phone recommends. Asked
/// at the start and each time the app comes back to the front, as the user may have been in the
/// phone's settings.
final undoStayProvider = NotifierProvider<UndoStayNotifier, Duration>(UndoStayNotifier.new);

class UndoStayNotifier extends Notifier<Duration> {
  @override
  Duration build() {
    final lifecycle = AppLifecycleListener(onResume: () => unawaited(_ask()));
    ref.onDispose(lifecycle.dispose);
    unawaited(_ask());
    return AppMotion.deleteUndoCard;
  }

  Future<void> _ask() async {
    final stay = await ref.read(timeToActServiceProvider).recommended(AppMotion.deleteUndoCard);
    if (ref.mounted) state = stay;
  }
}
