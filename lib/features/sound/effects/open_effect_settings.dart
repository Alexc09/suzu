import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sound/effects_controller.dart';

/// Whose settings are open in the sheet "EQ & FX": one effect at a time, or none. Forgotten when the
/// sheet closes.
final openEffectSettingsProvider = NotifierProvider.autoDispose<OpenEffectSettings, SoundEffect?>(
  OpenEffectSettings.new,
);

class OpenEffectSettings extends Notifier<SoundEffect?> {
  @override
  SoundEffect? build() => null;

  /// Opens [effect]'s settings in place of any others; its own control again closes them.
  void toggle(SoundEffect effect) => state = state == effect ? null : effect;
}
