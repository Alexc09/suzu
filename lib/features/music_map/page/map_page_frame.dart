import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/settings/ai_enabled.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/analysis_indicator.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/glass_top_buttons.dart';
import '../../../core/widgets/list_skeleton.dart';
import '../../../core/widgets/page_bar.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../data/analysis/analysis_running.dart';
import '../../../data/music_map/music_map.dart';
import '../../../shared/analysis_start.dart';
import '../music_map_host.dart';
import '../music_map_provider.dart';

/// A page of the music map, as a town or as a list: its title bar, [body] once there is a map, and
/// until then what is missing.
class MapPageFrame extends ConsumerWidget {
  const MapPageFrame({
    super.key,
    required this.body,
    required this.buttons,
    this.showsMapWithoutSongs = false,
  });

  /// The whole body of the page: it keeps clear of the bars itself.
  final Widget Function(MusicMap map) body;

  /// At the end of the title bar while there is a map, also one on which no song will have a place.
  final List<TopButton> Function(MusicMap map) buttons;

  /// Whether [body] also shows a map on which no song has a place, instead of "nothing yet".
  final bool showsMapWithoutSongs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Asked before the map: after the AI features go on, the map is still null while it loads.
    if (!ref.watch(aiEnabledProvider)) return _page(l10n, const _AiOff());
    return switch (ref.watch(musicMapProvider)) {
      AsyncValue(value: final map?) when map.onMapCount == 0 && !showsMapWithoutSongs =>
        _hasNoneToCome(map)
            // Its words point to "Show as a list".
            ? _page(l10n, const _NoSongsForMap(), buttons: buttons(map))
            : _page(l10n, const _NothingYet()),
      AsyncValue(value: final map?) => PageScaffold(
        title: l10n.mapTitle,
        actions: _actions(buttons(map)),
        body: body(map),
      ),
      // While it loads again, the old error would look as if "Try again" did nothing.
      AsyncError(isLoading: false) => _page(l10n, const _LoadError()),
      _ => _page(l10n, const _StillPart(child: ListSkeleton())),
    };
  }

  /// Only long mixes and songs that could not be analysed: the map would stay empty.
  static bool _hasNoneToCome(MusicMap map) =>
      map.notYetSongIds.isEmpty && (map.mixSongIds.isNotEmpty || map.failedSongIds.isNotEmpty);

  static List<Widget> _actions(List<TopButton> buttons) => [
    if (buttons.isNotEmpty) GlassTopButtons(buttons: buttons),
  ];

  static Widget _page(AppLocalizations l10n, Widget body, {List<TopButton> buttons = const []}) =>
      PageScaffold(
        title: l10n.mapTitle,
        actions: _actions(buttons),
        body: PageStillContent(child: body),
      );
}

/// A state without a map. It scrolls when the room is too low, and ends above the shell's bars.
class _StillPart extends StatelessWidget {
  const _StillPart({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
    child: SizedBox(width: double.infinity, child: child),
  );
}

class _AiOff extends ConsumerWidget {
  const _AiOff();

  /// Large text needs the second line on a narrow phone.
  static const _buttonLines = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _StillPart(
      child: EmptyState(
        icon: AppIcons.autoAwesome,
        title: l10n.mapAiOffTitle,
        message: l10n.mapAiOffText,
        actions: [
          PillButton(
            label: l10n.mapAiOffButton,
            icon: AppIcons.autoAwesome,
            maxLines: _buttonLines,
            onPressed: () => ref.read(musicMapHostProvider).turnOnAnalysis(),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends ConsumerWidget {
  const _LoadError();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _StillPart(
      child: EmptyState(
        icon: AppIcons.errorIcon,
        title: l10n.libraryLoadError,
        actions: [
          PillButton(
            label: l10n.libraryTryAgain,
            style: PillButtonStyle.tonal,
            onPressed: () => reloadMusicMap(ref),
          ),
        ],
      ),
    );
  }
}

class _NoSongsForMap extends StatelessWidget {
  const _NoSongsForMap();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _StillPart(
      child: EmptyState(
        icon: AppIcons.bubbleChart,
        title: l10n.mapNoSongsTitle,
        message: l10n.mapNoSongsText,
      ),
    );
  }
}

/// No song is analysed yet, with how far the analysis is while it runs or waits for charging.
class _NothingYet extends ConsumerWidget {
  const _NothingYet();

  static final _padding = EmptyState.defaultPadding.copyWith(top: 72);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final progress = ref.watch(analysisProgressProvider).value;
    final status = _status(l10n, progress);
    return _StillPart(
      child: EmptyState(
        icon: AppIcons.bubbleChart,
        padding: _padding,
        title: l10n.mapEmptyTitle,
        message: status == null ? l10n.mapEmptyText : l10n.mapEmptyTextWithStatus(status),
        actions: [
          // "Not now" at setup, or paused in Settings: nothing would ever come by itself.
          if (progress?.activity == AnalysisActivity.notRunning)
            PillButton(
              label: l10n.analysisStartNow,
              style: PillButtonStyle.tonal,
              onPressed: () => unawaited(
                startAnalysisNow(context, ref, isPaused: progress?.isPausedByUser ?? false),
              ),
            ),
        ],
      ),
    );
  }

  static String? _status(AppLocalizations l10n, AnalysisProgress? progress) {
    final state = switch (progress?.activity) {
      AnalysisActivity.running => AnalysisIndicatorState.running,
      AnalysisActivity.waitingForCharging => AnalysisIndicatorState.waitingForCharging,
      AnalysisActivity.notRunning || AnalysisActivity.done || null => null,
    };
    if (progress == null || state == null) return null;
    return analysisHeadline(
      l10n,
      state,
      analysedCount: progress.analysedCount,
      songCount: progress.songCount,
    );
  }
}
