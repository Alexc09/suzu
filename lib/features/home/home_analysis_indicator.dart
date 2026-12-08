import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/analysis_indicator.dart';
import '../../data/analysis/analysis_running.dart';

/// The indicator state for [progress], or null when Home and the Styles screens show nothing
/// (analysis done, off, "Not now" or paused by the user).
AnalysisIndicatorState? homeIndicatorState(AnalysisProgress progress) =>
    switch (progress.activity) {
      AnalysisActivity.running => AnalysisIndicatorState.running,
      AnalysisActivity.waitingForCharging => AnalysisIndicatorState.waitingForCharging,
      AnalysisActivity.notRunning || AnalysisActivity.done => null,
    };

/// Home's song analysis indicator (design item 8, prototype `T.analysis.homeHTML`): the status
/// and the time left, with a chevron that opens more text, "Start now" while waiting for charging,
/// and the bar. Shown only while analysing or waiting for charging; the caller hides it when the
/// AI switch is off.
class HomeAnalysisIndicator extends ConsumerStatefulWidget {
  const HomeAnalysisIndicator({super.key});

  @override
  ConsumerState<HomeAnalysisIndicator> createState() => _HomeAnalysisIndicatorState();
}

class _HomeAnalysisIndicatorState extends ConsumerState<HomeAnalysisIndicator> {
  bool _isExpanded = false;

  static const double _chevronSize = 20;
  static const double _iconGap = 10;

  /// `.anx` margin 8 16 + padding 6 4 10: 20 at the sides, 14 above, 18 below.
  static const EdgeInsets _outerPadding = EdgeInsets.fromLTRB(20, 14, 20, 18);

  /// `.anx-chip` text 14/19. The design's chip is 44 high; the app keeps 48, the smallest touch
  /// target (AppSizes.minTouchTarget).
  static const double _lineHeight = 19;

  /// `.anx-bar` margin-top 6.
  static const double _barGap = 6;

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(analysisProgressProvider).value;
    final state = progress == null ? null : homeIndicatorState(progress);
    if (progress == null || state == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final done = progress.analysedCount;
    final total = progress.songCount;
    final isWaiting = state == AnalysisIndicatorState.waitingForCharging;
    final controls = ref.read(analysisControlsProvider);
    final headline = analysisHeadline(l10n, state, analysedCount: done, songCount: total);
    final chip = Semantics(
      button: true,
      expanded: _isExpanded,
      child: InkWell(
        onTap: () => setState(() => _isExpanded = !_isExpanded),
        borderRadius: BorderRadius.circular(AppRadii.cover),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
            child: Row(
              children: [
                AnalysisStatusIcon(state: state),
                const SizedBox(width: _iconGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        headline,
                        style: textTheme.bodyMedium?.copyWith(
                          height: _lineHeight / textTheme.bodyMedium!.fontSize!,
                          color: colors.onSurface,
                        ),
                      ),
                      if (!isWaiting || done > 0)
                        Text(
                          isWaiting
                              ? l10n.analysisSongsDone(done, total)
                              : analysisTimeLeft(l10n, progress.minutesLeft),
                          style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: _isExpanded ? 0.5 : 0,
                  duration: AppMotion.isReduced(context)
                      ? Duration.zero
                      : AppMotion.standard.settleDuration,
                  curve: AppMotion.standard.curve,
                  child: Icon(
                    AppIcons.expandMore,
                    size: _chevronSize,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: _outerPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: chip),
              if (isWaiting) ...[
                const SizedBox(width: AppSpacing.sm),
                AnalysisStartNowButton(
                  onStartNow: controls.startWithoutCharging,
                  onUndo: controls.waitForCharging,
                ),
              ],
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.sm, _barGap, AppSpacing.sm, 0),
            child: AnalysisProgressBar(state: state, analysedCount: done, songCount: total),
          ),
          if (_isExpanded)
            for (final paragraph
                in isWaiting
                    ? [l10n.homeAnalysisPausedDetail(done, total)]
                    : [l10n.homeAnalysisFasterDetail, l10n.homeAnalysisRunningDetail])
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.sm, AppSpacing.sm, 0),
                child: Text(
                  paragraph,
                  style: context.appText.note.copyWith(
                    height: _lineHeight / context.appText.note.fontSize!,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
