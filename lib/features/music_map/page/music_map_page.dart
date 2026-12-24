import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/navigation/list_place.dart';
import '../../../core/settings/ai_enabled.dart';
import '../../../core/shuffle/list_source.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/analysis_indicator.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/glass_top_buttons.dart';
import '../../../core/widgets/list_skeleton.dart';
import '../../../core/widgets/page_bar.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../data/analysis/analysis_running.dart';
import '../../../data/music_map/map_kind.dart';
import '../music_map_host.dart';
import '../music_map_provider.dart';
import 'map_stage.dart';

/// The key of the whole map's [ListPlace]; a neighbourhood's own key is its [MapKind] name.
const _wholeMapKey = 'whole map';

/// The page of the whole map. Every way to open it goes through this: the route carries its
/// [ListPlace].
Route<void> musicMapRoute() => MaterialPageRoute<void>(
  settings: const RouteSettings(arguments: ListPlace(ListSource.mapKind, _wholeMapKey)),
  builder: (_) => const MusicMapPage(),
);

/// "Music map": the user's songs as a little town.
class MusicMapPage extends ConsumerWidget {
  const MusicMapPage({
    super.key,
    this.onPlaySong,
    this.onPlayKind,
    this.onShowKindList,
    this.onWalk,
    this.onShowList,
  });

  /// A tap on a song of the open neighbourhood, with the song's id. Null: its cover only says which
  /// song it is.
  final void Function(MapKind kind, int songId)? onPlaySong;

  /// Null hides the open neighbourhood's Play button.
  final ValueChanged<MapKind>? onPlayKind;

  /// "and N more" in the open neighbourhood. Null: it only says how many there are.
  final ValueChanged<MapKind>? onShowKindList;

  /// Null hides "Walk between neighbourhoods".
  final VoidCallback? onWalk;

  /// Null hides "Show as a list".
  final VoidCallback? onShowList;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Asked before the map: after the AI features go on, the map is still null while it loads.
    if (!ref.watch(aiEnabledProvider)) return _page(l10n, const _AiOff());
    return switch (ref.watch(musicMapProvider)) {
      AsyncValue(value: final map?) when map.onMapCount == 0 => _page(l10n, const _NothingYet()),
      AsyncValue(value: final map?) => _page(
        l10n,
        MapStage(
          map: map,
          onPlaySong: onPlaySong,
          onPlayKind: onPlayKind,
          onShowKindList: onShowKindList,
          onWalk: onWalk,
          hasListButton: onShowList != null,
        ),
        actions: [
          if (onShowList case final showList?)
            GlassTopButtons(
              buttons: [
                TopButton(
                  icon: AppIcons.list,
                  tooltip: l10n.mapShowAsList,
                  onPressed: (_) => showList(),
                ),
              ],
            ),
        ],
      ),
      // While it loads again, the old error would look as if "Try again" did nothing.
      AsyncError(isLoading: false) => _page(l10n, const _LoadError()),
      _ => _page(l10n, const _StillPart(child: ListSkeleton())),
    };
  }

  static Widget _page(AppLocalizations l10n, Widget body, {List<Widget> actions = const []}) =>
      PageScaffold(
        title: l10n.mapTitle,
        actions: actions,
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

/// No song is analysed yet, with how far the analysis is while it runs or waits for charging.
class _NothingYet extends ConsumerWidget {
  const _NothingYet();

  static final _padding = EmptyState.defaultPadding.copyWith(top: 72);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final status = _status(l10n, ref.watch(analysisProgressProvider).value);
    return _StillPart(
      child: EmptyState(
        icon: AppIcons.bubbleChart,
        padding: _padding,
        title: l10n.mapEmptyTitle,
        message: status == null ? l10n.mapEmptyText : l10n.mapEmptyTextWithStatus(status),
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
