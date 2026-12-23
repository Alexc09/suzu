import 'package:flutter/material.dart';

import 'double_tap_guard.dart';

/// Flutter's bottom sheet, but no tap reaches the page below while the sheet closes. Flutter lets it
/// through at once: the second tap of a double tap on the sheet's button would press what lies
/// under it on the page.
class AppSheetRoute<T> extends ModalBottomSheetRoute<T> {
  AppSheetRoute({
    required super.builder,
    required super.capturedThemes,
    required super.barrierLabel,
    required super.barrierOnTapHint,
    required super.modalBarrierColor,
    required super.sheetAnimationStyle,
  }) : super(
         isScrollControlled: true,
         useSafeArea: true,
         // Material stays invisible; nothing may cut off the glass's shadow.
         backgroundColor: Colors.transparent,
         clipBehavior: Clip.none,
         // The sheet limits its width itself, so it stays right after a rotation.
         constraints: const BoxConstraints(),
       );

  /// The second tap of a double tap would land beside the sheet, which is not up yet, and close it.
  @override
  TickerFuture didPush() {
    DoubleTapGuard.ignoreSecondTap(navigator!.context);
    return super.didPush();
  }

  @override
  Iterable<OverlayEntry> createOverlayEntries() => [
    OverlayEntry(
      builder: (_) => AnimatedBuilder(
        animation: animation!,
        builder: (_, child) =>
            IgnorePointer(ignoring: animation!.status != AnimationStatus.reverse, child: child),
        child: const AbsorbPointer(child: SizedBox.expand()),
      ),
    ),
    ...super.createOverlayEntries(),
  ];
}
