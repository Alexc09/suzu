import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/cover_flight/cover_place.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/speed_pitch/speed_pitch_format.dart';
import '../../core/widgets/mini_player.dart';
import '../../data/playback/speed_pitch_controller.dart';
import 'mini_player_view_model.dart';

export 'mini_player_view_model.dart' show miniPlayerViewModelProvider, MiniPlayerViewModel;
export 'player_controller.dart';
export 'song_queue_items.dart' show playableSongs, queueItemForSong;

/// The shell's mini player, fed by [miniPlayerViewModelProvider]. Shows nothing while the queue
/// is empty. [onOpen] opens Now playing and [onOpenSpeedPitch] the Speed and pitch sheet (the
/// app wires both).
class PlayerBar extends ConsumerWidget {
  const PlayerBar({super.key, required this.onOpen, this.onOpenSpeedPitch});

  final VoidCallback onOpen;
  final VoidCallback? onOpenSpeedPitch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewState = ref.watch(miniPlayerViewModelProvider);
    if (viewState == null) return const SizedBox.shrink();
    final viewModel = ref.read(miniPlayerViewModelProvider.notifier);
    final speedPitch = ref.watch(speedPitchProvider);
    return MiniPlayer(
      state: viewState,
      progress: viewModel.progress,
      onOpen: onOpen,
      onPlayPause: viewModel.playPause,
      onSkipNext: viewModel.skipNext,
      onSkipPrevious: viewModel.skipPrevious,
      onSwipeToPrevious: viewModel.swipeToPrevious,
      onStartAgain: viewModel.startAgain,
      speedBadge: SpeedPitchFormat(AppLocalizations.of(context)).badge(
        speed: speedPitch.speed,
        pitchSemitones: speedPitch.pitchHeard,
        isSpeedNormal: speedPitch.isSpeedNormal,
        isPitchNormal: speedPitch.isPitchNormal,
      ),
      onSpeedBadgeTap: onOpenSpeedPitch,
      coverPlace: ref.watch(miniCoverPlaceProvider),
    );
  }
}
