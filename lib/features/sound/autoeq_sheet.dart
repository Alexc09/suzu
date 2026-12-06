import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../data/providers.dart';
import '../../data/sound/autoeq_index.dart';
import '../../data/sound/autoeq_loader.dart';
import 'sound_format.dart';

/// Opens "Find your headphones" (spec §4.19) for [outputName]. Returns the picked model, or
/// null when the sheet was closed.
Future<AutoEqModel?> showAutoEqSheet(
  BuildContext context, {
  required String outputName,
  required String? appliedId,
}) => showAppBottomSheet<AutoEqModel>(
  context: context,
  builder: (_) => AutoEqSheet(outputName: outputName, appliedId: appliedId),
);

/// Search over the whole bundled AutoEq database; "Popular models" before typing.
class AutoEqSheet extends ConsumerStatefulWidget {
  const AutoEqSheet({super.key, required this.outputName, required this.appliedId});

  final String outputName;
  final String? appliedId;

  @override
  ConsumerState<AutoEqSheet> createState() => _AutoEqSheetState();
}

class _AutoEqSheetState extends ConsumerState<AutoEqSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final tuning = ref.watch(tuningProvider).sound;
    final index = ref.watch(autoEqIndexProvider);
    // Lift the sheet above the keyboard, or a short "no match" sheet sits wholly under it.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: BottomSheetFrame(
        title: l10n.soundFindHeadphones,
        subtitle: l10n.autoEqSubtitle(widget.outputName),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, 4),
              child: Semantics(
                label: l10n.autoEqSearchLabel,
                child: TextField(
                  onChanged: (text) => setState(() => _query = text),
                  textInputAction: TextInputAction.search,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(AppIcons.search),
                    hintText: l10n.autoEqSearchHint,
                  ),
                ),
              ),
            ),
            switch (index) {
              AsyncData(:final value) => _Results(
                index: value,
                query: _query,
                popularIds: tuning.autoEqPopularIds,
                limit: tuning.autoEqResultLimit,
                appliedId: widget.appliedId,
              ),
              AsyncError() => Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Text(l10n.autoEqLoadFailed, textAlign: TextAlign.center),
              ),
              _ => Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator(semanticsLabel: l10n.autoEqLoading)),
              ),
            },
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.textSide,
                AppSpacing.md,
                AppSpacing.textSide,
                0,
              ),
              child: Text(
                l10n.autoEqCredit,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({
    required this.index,
    required this.query,
    required this.popularIds,
    required this.limit,
    required this.appliedId,
  });

  final AutoEqIndex index;
  final String query;
  final List<String> popularIds;
  final int limit;
  final String? appliedId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isSearching = query.trim().isNotEmpty;
    final found = isSearching ? index.search(query) : index.byIds(popularIds);
    if (found.isEmpty && isSearching) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
        child: Column(
          children: [
            Icon(AppIcons.headphones, size: 40, color: colors.primary),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.autoEqNoMatch(query.trim()),
              textAlign: TextAlign.center,
              style: context.appText.emptyStateTitle.copyWith(color: colors.onSurface),
            ),
          ],
        ),
      );
    }
    final shown = found.take(limit).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            AppSpacing.md,
            AppSpacing.textSide,
            AppSpacing.sm,
          ),
          child: Semantics(
            header: true,
            child: Text(
              isSearching ? l10n.autoEqResults : l10n.autoEqPopular,
              style: context.appText.groupLabel.copyWith(color: colors.primary),
            ),
          ),
        ),
        for (final model in shown) _ModelRow(model: model, isApplied: model.id == appliedId),
        if (found.length > shown.length)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              AppSpacing.sm,
              AppSpacing.textSide,
              0,
            ),
            child: Text(
              l10n.autoEqShowingFirst(shown.length),
              style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
      ],
    );
  }
}

class _ModelRow extends StatelessWidget {
  const _ModelRow({required this.model, required this.isApplied});

  final AutoEqModel model;
  final bool isApplied;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = SoundFormat(l10n);
    final colors = context.colors;
    return InkWell(
      onTap: () => Navigator.of(context).pop(model),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: AppRadii.cardRadius,
                ),
                child: Icon(
                  model.fit == AutoEqFit.overEar ? AppIcons.headphones : AppIcons.earbuds,
                  color: colors.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.name,
                      style: context.appText.rowTitle.copyWith(
                        color: isApplied ? colors.primary : colors.onSurface,
                        fontWeight: isApplied ? FontWeight.w600 : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.autoEqRowSubtitle(
                        format.fitName(model.fit),
                        model.source,
                        model.filters.length,
                      ),
                      style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              if (isApplied)
                Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(6, 4, 10, 4),
                  decoration: BoxDecoration(
                    color: colors.secondaryContainer,
                    borderRadius: AppRadii.chipRadius,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.check, size: 16, color: colors.onSecondaryContainer),
                      const SizedBox(width: 4),
                      Text(
                        l10n.autoEqApplied,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: colors.onSecondaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Icon(AppIcons.add, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
