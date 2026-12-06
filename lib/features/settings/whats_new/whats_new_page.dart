import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../backup/backup_widgets.dart';
import 'promise_card.dart';
import 'whats_new.dart';

/// Settings › What's new (design `renderWhatsNew`): the promise card, then each version's changes
/// from `assets/config/whats_new.json`, newest first. The design's "Try the new layout" card is a
/// sample for a later redesign and is left out: version 1.0 has no other layout.
class WhatsNewPage extends ConsumerWidget {
  const WhatsNewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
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
          const PromiseCard(),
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

  /// Design `.stg-news ul` (tonal-settings.css:67): padding 14 20 14 36, the bullet in the 16
  /// on the left.
  static const double _bulletWidth = 16;
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(20, 14, 20, 14);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurface);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      padding: _padding,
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
                      child: ExcludeSemantics(child: Text('•', style: style)),
                    ),
                    Expanded(child: Text(change, style: style)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
