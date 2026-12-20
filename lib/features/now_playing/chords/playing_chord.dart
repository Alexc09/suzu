import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/chords/chord_timeline.dart';
import 'song_follower.dart';

/// Where the chord that the chords view of a song shows as playing starts, for parts of the page
/// outside that view. Null until the view has told it.
final playingChordStartProvider = NotifierProvider.autoDispose
    .family<PlayingChordStart, Duration?, int>((_) => PlayingChordStart());

class PlayingChordStart extends Notifier<Duration?> {
  @override
  Duration? build() => null;

  void tell(Duration start) => state = start;
}

/// Tells [playingChordStartProvider] each new chord of [song], in the frame in which the view shows it.
class PlayingChordTeller extends ConsumerStatefulWidget {
  const PlayingChordTeller({
    super.key,
    required this.songId,
    required this.timeline,
    required this.song,
    required this.child,
  });

  final int songId;
  final ChordTimeline timeline;
  final SongFollower song;
  final Widget child;

  @override
  ConsumerState<PlayingChordTeller> createState() => _PlayingChordTellerState();
}

class _PlayingChordTellerState extends ConsumerState<PlayingChordTeller> {
  late final SongFollower _song = widget.song;

  @override
  void initState() {
    super.initState();
    // Keeps what was told while nobody else listens.
    ref.listenManual(playingChordStartProvider(widget.songId), (_, _) {});
    _song.chordIndex.addListener(_tell);
    _tellAfterFrame();
  }

  @override
  void dispose() {
    _song.chordIndex.removeListener(_tell);
    super.dispose();
  }

  void _tell() {
    // A provider must not change while widgets are being built.
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      _tellAfterFrame();
      return;
    }
    ref
        .read(playingChordStartProvider(widget.songId).notifier)
        .tell(widget.timeline.items[_song.chordIndex.value].chord.start);
  }

  void _tellAfterFrame() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _tell();
  });

  @override
  Widget build(BuildContext context) => widget.child;
}
