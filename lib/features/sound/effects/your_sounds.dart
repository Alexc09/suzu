import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../data/sound/effects_controller.dart';
import 'dimmed_while_off.dart';
import 'effects_heading.dart';
import 'own_sounds_list.dart';
import 'own_sounds_view.dart';
import 'quiet_button.dart';
import 'sound_chips.dart';

/// "Your sounds" with Edit: chips as the ready-made ones have, or the list to rename and delete them.
/// Nothing until there is a sound.
class YourSounds extends ConsumerWidget {
  const YourSounds({
    super.key,
    required this.isWrapped,
    required this.isLargeText,
    required this.onAdd,
  });

  /// See [SoundChips.isWrapped].
  final bool isWrapped;
  final bool isLargeText;

  /// See [SoundChips.onAdd].
  final VoidCallback onAdd;

  static const double _headingSpace = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final view = ref.watch(ownSoundsViewProvider);
    final sounds = view.inOrder(ref.watch(ownSoundsProvider));
    if (sounds.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: EffectsHeading(
                  l10n.effectsYourSounds,
                  top: _headingSpace,
                  bottom: _headingSpace,
                ),
              ),
              QuietButton.text(
                label: view.isEditing ? l10n.effectsEditSoundsDone : l10n.effectsEditSounds,
                isOpen: view.isEditing,
                onTap: ref.read(ownSoundsViewProvider.notifier).toggleEditing,
              ),
            ],
          ),
        ),
        if (view.isEditing)
          OwnSoundsList(sounds: sounds, renamingId: view.renamingId, isLargeText: isLargeText)
        else
          DimmedWhileOff(
            child: SoundChips(
              label: l10n.effectsYourSounds,
              isWrapped: isWrapped,
              onAdd: onAdd,
              sounds: [
                for (final sound in sounds)
                  (id: sound.id, name: sound.name, icon: AppIcons.bookmark),
              ],
            ),
          ),
      ],
    );
  }
}
