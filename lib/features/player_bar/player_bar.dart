import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/mini_player.dart';
import 'mini_player_view_model.dart';

export 'mini_player_view_model.dart'
    show miniPlayerViewModelProvider, MiniPlayerViewModel;
export 'player_controller.dart';
export 'song_queue_items.dart' show queueItemForSong;

/// The shell's mini player, fed by [miniPlayerViewModelProvider]. Shows nothing while the queue
/// is empty. [onOpen] opens Now playing (the app wires it).
class PlayerBar extends ConsumerWidget {
  const PlayerBar({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewState = ref.watch(miniPlayerViewModelProvider);
    if (viewState == null) return const SizedBox.shrink();
    final viewModel = ref.read(miniPlayerViewModelProvider.notifier);
    return MiniPlayer(
      state: viewState,
      onOpen: onOpen,
      onPlayPause: viewModel.playPause,
      onSkipNext: viewModel.skipNext,
      onSkipPrevious: viewModel.skipPrevious,
    );
  }
}
