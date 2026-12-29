import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../playback/speed_pitch_controller.dart';
import 'effects_controller.dart';

/// See [EffectsController.areSettingsChanged].
final areEffectSettingsChangedProvider = Provider.autoDispose.family<bool, SoundEffect>((
  ref,
  effect,
) {
  ref
    ..watch(ownSoundsProvider)
    // Not the amounts: they change all the time during a drag.
    ..watch(
      effectsProvider.select(
        (state) => (state.effects.settings, state.effects.room, state.sourceId),
      ),
    );
  return ref.read(effectsProvider.notifier).areSettingsChanged(effect);
});

final effectsSummaryProvider = Provider<EffectsSummary>(
  (ref) => EffectsSummary.of(
    ref.watch(effectsProvider),
    ref.watch(speedPitchProvider.select((value) => value.ofSound)),
    ref.watch(ownSoundsProvider),
  ),
);

/// Whether a song sounds different from its file now, the equalizer aside.
final isSoundChangedProvider = Provider<bool>(
  (ref) =>
      ref.watch(effectsSummaryProvider.select((summary) => summary.isPlaying)) ||
      !ref.watch(speedPitchProvider.select((value) => value.isNormal)),
);
