import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sound/effects_controller.dart';
import 'tile_ground.dart';

/// Chips and tiles turn pale while the effects are off, as the equalizer does.
class DimmedWhileOff extends ConsumerWidget {
  const DimmedWhileOff({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOff = ref.watch(effectsSummaryProvider.select((summary) => summary.isOff));
    return Dimming(isDimmed: isOff, child: child);
  }
}
