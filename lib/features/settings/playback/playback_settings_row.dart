import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/settings_group.dart';
import 'playback_page.dart';

/// The Settings list row that opens Settings › Playback (design `set-playback`).
class PlaybackSettingsRow extends StatelessWidget {
  const PlaybackSettingsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SettingsRow(
      icon: AppIcons.playCircle,
      title: l10n.playbackRowTitle,
      subtitle: l10n.playbackRowSubtitle,
      trailing: Icon(AppIcons.chevronRight, color: context.colors.onSurfaceVariant),
      onTap: () => Navigator.of(
        context,
        rootNavigator: true,
      ).push(MaterialPageRoute<void>(builder: (_) => const PlaybackPage())),
    );
  }
}
