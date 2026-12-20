import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../data/providers.dart';
import '../../../shared/effects/effects_wording.dart';
import 'sound_chips.dart';

export 'sound_chips.dart' show ChipRowFade, ChipRowFadeState;

/// The ready-made sounds, each with its icon.
class ReadyMadeChips extends ConsumerWidget {
  const ReadyMadeChips({super.key, required this.isWrapped, this.onAdd});

  final bool isWrapped;

  /// See [SoundChips.onAdd].
  final VoidCallback? onAdd;

  /// The mood of each sound (design §1j, the user's pick "Own icons"). No two share one, and none is
  /// a tile's.
  static IconData _iconOf(String id) => switch (id) {
    'slowed' => AppIcons.nightlight,
    'nightcore' => AppIcons.bolt,
    'vaporwave' => AppIcons.wbTwilight,
    'lofi' => AppIcons.album,
    'oldRadio' => AppIcons.settingsInputAntenna,
    'dreamy' => AppIcons.cloud,
    'cathedral' => AppIcons.church,
    'singAlong' => AppIcons.micExternalOn,
    _ => throw ArgumentError.value(id, 'id', 'a ready-made sound without an icon'),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final wording = EffectsWording(l10n);
    return SoundChips(
      label: l10n.effectsReadyMade,
      isWrapped: isWrapped,
      onAdd: onAdd,
      sounds: [
        for (final sound in ref.watch(tuningProvider).effects.readyMade)
          (id: sound.id, name: wording.readyMadeName(sound.id), icon: _iconOf(sound.id)),
      ],
    );
  }
}
