import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../selection/selection_action_bar.dart';
import '../selection/selection_slide.dart';

/// The mini player and, under it, the navigation bar; while selecting, the action bar slides up over
/// them and they hide. Floating snackbars sit above whichever shows.
class BottomBars extends StatelessWidget {
  const BottomBars({
    super.key,
    required this.isSelecting,
    required this.miniPlayer,
    this.navigationBar,
    required this.ownerContext,
  });

  final bool isSelecting;

  /// Null hides it (no song yet, empty library).
  final Widget? miniPlayer;

  /// Null where there is none (landscape, a list over the shell): only the system bar's room is left.
  final Widget? navigationBar;

  /// The context of the page that owns the bars: it outlives the action bar.
  final BuildContext ownerContext;

  @override
  Widget build(BuildContext context) {
    final miniPlayer = this.miniPlayer;
    return Stack(
      fit: StackFit.passthrough,
      alignment: Alignment.bottomCenter,
      children: [
        Offstage(
          offstage: isSelecting,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (miniPlayer != null)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSizes.miniPlayerSideMargin,
                    0,
                    AppSizes.miniPlayerSideMargin,
                    AppSizes.miniPlayerGapAboveNav,
                  ),
                  child: miniPlayer,
                ),
              navigationBar ??
                  // In a builder of its own: the owner itself does not follow the bottom padding,
                  // which changes on each frame of the keyboard's slide (rebuilding every tab).
                  Builder(
                    builder: (context) =>
                        SizedBox(height: MediaQuery.viewPaddingOf(context).bottom),
                  ),
            ],
          ),
        ),
        SelectionSlide(
          isShown: isSelecting,
          hiddenOffset: const Offset(0, 1),
          child: SelectionActionBar(shellContext: ownerContext),
        ),
      ],
    );
  }
}
