import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/analysis_indicator.dart';
import '../../core/widgets/whole_words.dart';
import '../../data/analysis/analysis_running.dart';

/// The Styles tab's and label pages' analysis card (design item 9, prototype
/// `T.analysis.cardHTML`): Home's indicator as a `surfaceContainer` card that says what the
/// counts mean. While analysis is not running partway through, it says the counts cover the
/// analysed songs only. Nothing when analysis is done.
class StylesAnalysisCard extends ConsumerWidget {
  const StylesAnalysisCard({super.key});

  static const double _iconSize = 20;
  static const double _iconGap = 10;
  static const double _iconTop = 1;
  static const double _barTop = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(analysisProgressProvider).value;
    if (progress == null) return const SizedBox.shrink();
    final done = progress.analysedCount;
    final total = progress.songCount;
    final l10n = AppLocalizations.of(context);
    final state = switch (progress.activity) {
      AnalysisActivity.running => AnalysisIndicatorState.running,
      AnalysisActivity.waitingForCharging => AnalysisIndicatorState.waitingForCharging,
      AnalysisActivity.notRunning || AnalysisActivity.done => null,
    };
    if (state == null) {
      final isPartway =
          progress.activity == AnalysisActivity.notRunning && done > 0 && done < total;
      if (!isPartway) return const SizedBox.shrink();
      return _Card(
        child: _Texts(
          title: l10n.analysisSongsAnalysed(done, total),
          text: l10n.stylesAnalysisNotRunningText,
        ),
      );
    }
    final isWaiting = state == AnalysisIndicatorState.waitingForCharging;
    final controls = ref.read(analysisControlsProvider);
    final texts = _Texts(
      title: analysisHeadline(l10n, state, analysedCount: done, songCount: total),
      timeLeft: isWaiting ? null : analysisTimeLeft(l10n, progress.minutesLeft),
      text: isWaiting ? l10n.stylesAnalysisPausedText(done, total) : l10n.stylesAnalysingText,
    );
    final startNow = isWaiting
        ? AnalysisStartNowButton(
            onStartNow: controls.startWithoutCharging,
            onUndo: controls.waitForCharging,
          )
        : null;
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: _iconTop),
                child: AnalysisStatusIcon(state: state),
              ),
              const SizedBox(width: _iconGap),
              Expanded(child: texts),
              if (startNow != null && !isLargeText) ...[
                const SizedBox(width: AppSpacing.sm),
                startNow,
              ],
            ],
          ),
          // Large text needs the whole line.
          if (startNow != null && isLargeText)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Align(alignment: AlignmentDirectional.centerEnd, child: startNow),
            ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: _iconSize + _iconGap, top: _barTop),
            child: AnalysisProgressBar(state: state, analysedCount: done, songCount: total),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.listSide,
      AppSpacing.xs,
      AppSpacing.listSide,
      AppSpacing.md,
    ),
    child: Material(
      color: context.colors.surfaceContainer,
      borderRadius: AppRadii.cardRadius,
      child: Padding(padding: const EdgeInsets.all(AppSpacing.md), child: child),
    ),
  );
}

class _Texts extends StatelessWidget {
  const _Texts({required this.title, required this.text, this.timeLeft});

  final String title;

  /// Its own line under [title], in the text colour.
  final String? timeLeft;
  final String text;

  /// `.anx-card .anx-left` margin-bottom 4.
  static const double _timeLeftGap = 4;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WholeWords(child: Text(title, style: textTheme.labelLarge)),
        if (timeLeft case final timeLeft?)
          Padding(
            padding: const EdgeInsets.only(bottom: _timeLeftGap),
            child: Text(
              timeLeft,
              style: textTheme.bodySmall?.copyWith(color: context.colors.onSurface),
            ),
          ),
        WholeWords(
          child: Text(
            text,
            style: textTheme.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
