import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/glass/glass.dart';
import '../../core/selection/song_selection.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../features/now_playing/speed_pitch_sheet.dart';
import '../../features/player_bar/player_bar.dart';
import '../selection/selection_slide.dart';
import '../selection/selection_top_bar.dart';
import '../wiring/now_playing_front.dart';
import 'bottom_bars.dart';

/// A list page over the whole shell, on the root navigator: Back returns to the page or sheet it was
/// opened from. Keeps the page's settings, so its place is known.
class ListOverShellRoute extends MaterialPageRoute<void> with ClosesWithoutAsking<void> {
  ListOverShellRoute(MaterialPageRoute<void> page)
    : super(
        settings: page.settings,
        builder: (context) => ListOverShell(child: page.builder(context)),
      );
}

/// Gives a list page what the shell gives the pages in its tabs: the mini player, and selection
/// mode with its two bars. There is no navigation bar and no Search. The lists opened from here
/// ("Go to album") come over it in the same frame.
class ListOverShell extends ConsumerStatefulWidget {
  const ListOverShell({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ListOverShell> createState() => _ListOverShellState();
}

class _ListOverShellState extends ConsumerState<ListOverShell> {
  /// By a page that hides this one whole; menus and sheets do not count.
  bool _isCovered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasCovered = _isCovered;
    _isCovered = !TickerMode.valuesOf(context).enabled;
    if (_isCovered && !wasCovered) {
      // Not during this build: Riverpod forbids changing state while widgets build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isCovered) _leaveSelection();
      });
    }
  }

  void _leaveSelection() {
    if (ref.read(songSelectionProvider).isActive) ref.read(songSelectionProvider.notifier).exit();
  }

  @override
  Widget build(BuildContext context) {
    // While covered, a selection is that of the page on top.
    final isSelecting =
        ref.watch(songSelectionProvider.select((state) => state.isActive)) && !_isCovered;
    final hasSong = ref.watch(miniPlayerViewModelProvider.select((state) => state != null));
    return PopScope(
      canPop: !isSelecting,
      // Also once it has closed: something else than Back can close it while songs are ticked.
      onPopInvokedWithResult: (_, _) => _leaveSelection(),
      child: AppTopBarHost(
        isCovered: isSelecting,
        frameOverShell: ListOverShellRoute.new,
        child: GlassScope(
          child: Scaffold(
            extendBody: true,
            body: Stack(
              fit: StackFit.expand,
              children: [
                widget.child,
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SelectionSlide(
                    isShown: isSelecting,
                    hiddenOffset: const Offset(0, -1),
                    child: const SelectionTopBar(),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: BottomBars(
              isSelecting: isSelecting,
              miniPlayer: hasSong ? _miniPlayer() : null,
              ownerContext: context,
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniPlayer() => PlayerBar(
    // Now playing can be open under this page: it was opened from the chords there.
    onOpen: () =>
        showNowPlaying(Navigator.of(context), isOpen: ref.read(nowPlayingObserverProvider).isOpen),
    onOpenSpeedPitch: () => showSpeedPitchSheet(context),
    isCoverFlying: false,
  );
}
