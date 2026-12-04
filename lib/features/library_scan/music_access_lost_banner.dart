import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';

import 'library_scan_state.dart';
import 'library_scan_view_model.dart';

/// The red "Music access was turned off" banner (spec §4.1 States). Shows only while the last
/// scan found music access off; "Turn it back on" asks Android again and rescans.
class MusicAccessLostBanner extends ConsumerWidget {
  const MusicAccessLostBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAccessLost = ref.watch(
      libraryScanProvider.select((s) => s is LibraryScanAccessLost),
    );
    if (!isAccessLost) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        0,
        AppSpacing.listSide,
        AppSpacing.lg,
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: AppRadii.cardRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.folderOff, color: colors.onErrorContainer),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.libraryScanAccessLostTitle,
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.onErrorContainer,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.libraryScanAccessLostMessage,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onErrorContainer,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                    minimumSize: const Size(0, AppSizes.pillButtonHeight),
                  ),
                  onPressed: () =>
                      ref.read(libraryScanProvider.notifier).turnAccessBackOn(),
                  child: Text(l10n.libraryScanTurnBackOn),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
