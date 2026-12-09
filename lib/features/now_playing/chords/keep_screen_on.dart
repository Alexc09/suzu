import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../platform/providers.dart';
import '../../../platform/screen_awake_service.dart';
import '../now_playing_view_model.dart';

/// Keeps the screen on while [child] shows and the song plays: both hands are on the instrument.
class KeepScreenOn extends ConsumerStatefulWidget {
  const KeepScreenOn({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<KeepScreenOn> createState() => _KeepScreenOnState();
}

class _KeepScreenOnState extends ConsumerState<KeepScreenOn> {
  late final ScreenAwakeService _service = ref.read(screenAwakeServiceProvider);
  bool _keepsOn = false;

  void _set(bool keepsOn) {
    if (keepsOn == _keepsOn) return;
    _keepsOn = keepsOn;
    // Not worth a message: without it the screen only goes dark as usual.
    _service
        .setKeepsOn(keepsOn)
        .catchError((Object error) => debugPrint('Keeping the screen on: $error'));
  }

  @override
  void dispose() {
    _set(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = ref.watch(
      nowPlayingPlayerStateProvider.select((state) => state.value?.isPlaying ?? false),
    );
    // Off while another page covers this one.
    _set(isPlaying && TickerMode.valuesOf(context).enabled);
    return widget.child;
  }
}
