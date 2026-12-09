import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/chords_icon.dart';
import '../../core/widgets/page_bar.dart';
import '../../core/widgets/settings_group.dart';
import '../../data/chords/chords_settings.dart';

/// Settings › About › Developer options: switches for features still being tested.
class DeveloperOptionsPage extends ConsumerWidget {
  const DeveloperOptionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PageScaffold(
      title: l10n.developerOptionsTitle,
      body: PageListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              AppSpacing.xs,
              AppSpacing.textSide,
              AppSpacing.md,
            ),
            child: Text(
              l10n.developerOptionsIntro,
              style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
          SettingsGroup(
            label: '',
            children: [
              SettingsSwitchRow(
                tileChild: const ChordsIcon(),
                title: l10n.chordsTitle,
                subtitle: l10n.chordsSwitchText,
                value: ref.watch(chordsSettingsProvider.select((settings) => settings.isOn)),
                onChanged: (isOn) => ref
                    .read(chordsSettingsProvider.notifier)
                    .change((settings) => settings.copyWith(isOn: isOn)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
