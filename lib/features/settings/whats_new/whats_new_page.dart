import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../backup/backup_widgets.dart';
import 'whats_new.dart';

/// Settings › What's new (design `renderWhatsNew`): the promise card, then each version's changes
/// from `assets/config/whats_new.json`, newest first. The design's "Try the new layout" card is a
/// sample for a later redesign and is left out: version 1.0 has no other layout.
class WhatsNewPage extends ConsumerWidget {
  const WhatsNewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final languageCode = Localizations.localeOf(context).languageCode;
    final releases = ref.watch(whatsNewProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSizes.topBarHeight,
        title: Text(l10n.whatsNewTitle, style: context.appText.pageBarTitle),
      ),
      body: ListView(
        padding: EdgeInsets.only(
          top: AppSpacing.sm,
          bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
        ),
        children: [
          BackupCard(
            icon: AppIcons.handshake,
            title: l10n.whatsNewPromiseTitle,
            body: l10n.whatsNewPromiseBody,
            background: colors.surfaceContainerHigh,
            foreground: colors.onSurface,
          ),
          for (final release in releases) ...[
            BackupHeader(l10n.whatsNewVersion(release.version)),
            _ChangeList(changes: release.changesIn(languageCode)),
          ],
          if (releases.isNotEmpty) BackupNote(l10n.whatsNewFooter),
        ],
      ),
    );
  }
}

class _ChangeList extends StatelessWidget {
  const _ChangeList({required this.changes});

  final List<String> changes;

  static const double _bulletWidth = 20;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(color: colors.surfaceContainer, borderRadius: AppRadii.cardRadius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, change) in changes.indexed)
            Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : AppSpacing.sm),
              child: MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: _bulletWidth,
                      child: ExcludeSemantics(
                        child: Text('•', style: textTheme.bodyLarge?.copyWith(color: colors.primary)),
                      ),
                    ),
                    Expanded(child: Text(change, style: textTheme.bodyLarge)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
