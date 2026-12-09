import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/chords_icon.dart';
import '../../core/widgets/settings_group.dart';
import '../../data/chords/chords_settings.dart';
import '../../platform/models.dart' show ChordModel;

/// Settings › Chords: Fast or Detailed for every song without a pick of its own. Only while Chords is
/// on (Developer options). A change starts no analysis.
class ChordsSection extends ConsumerWidget {
  const ChordsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (isOn, model) = ref.watch(
      chordsSettingsProvider.select((settings) => (settings.isOn, settings.model)),
    );
    if (!isOn) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return SettingsGroup(
      label: l10n.chordsTitle,
      children: [
        OptionRow(
          tileChild: const ChordsIcon(),
          title: l10n.chordsDetail,
          subtitle: switch (model) {
            ChordModel.fast => l10n.chordsModelFastText,
            ChordModel.detailed => l10n.chordsModelDetailedText,
          },
          subtitleRoomFor: [l10n.chordsModelFastText, l10n.chordsModelDetailedText],
          below: GlassChoice<ChordModel>(
            semanticLabel: l10n.chordsDetail,
            options: [
              (ChordModel.fast, l10n.chordsModelFast),
              (ChordModel.detailed, l10n.chordsModelDetailed),
            ],
            picked: model,
            onPicked: (model) => ref
                .read(chordsSettingsProvider.notifier)
                .change((settings) => settings.copyWith(model: model)),
          ),
        ),
      ],
    );
  }
}
