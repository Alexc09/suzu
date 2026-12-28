import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../core/l10n/app_localizations.dart';

/// Where the song is, as a scene shows it.
@immutable
class DeskProgress {
  const DeskProgress(this.position, this.length);

  static const none = DeskProgress(Duration.zero, Duration.zero);

  final Duration position;
  final Duration length;

  /// From 0 at the start to 1 at the end; 0 while the length is not known.
  double get share => length <= Duration.zero
      ? 0
      : (position.inMilliseconds / length.inMilliseconds).clamp(0.0, 1.0);

  @override
  bool operator ==(Object other) =>
      other is DeskProgress && other.position == position && other.length == length;

  @override
  int get hashCode => Object.hash(position, length);
}

/// All that a scene of "Suzu on your desk" may know. A scene reads no provider.
@immutable
class DeskSceneData {
  const DeskSceneData({
    required this.title,
    required this.artist,
    required this.coverBytes,
    required this.hue,
    required this.progress,
    required this.clock,
    required this.isPlaying,
    required this.isNight,
    required this.isMoving,
    required this.isUpright,
    this.levels,
  });

  final String title;

  /// Empty when it is not known; the scene then leaves the line out.
  final String artist;

  /// Null when the song has no cover; the scene then shows its own empty one.
  final Uint8List? coverBytes;

  /// The hue of the cover, for `oklch`.
  final double hue;

  /// Changes at most once a second.
  final ValueListenable<DeskProgress> progress;

  /// Changes once a minute.
  final ValueListenable<DateTime> clock;

  final bool isPlaying;

  /// The page darkens the whole scene at night by itself.
  final bool isNight;

  /// False while paused, covered, in the background, in a small picture, and with animations removed.
  final bool isMoving;

  /// Whether the canvas is 412 x 915; otherwise it is 915 x 412.
  final bool isUpright;

  /// How loud twelve bands of the sound are, from low to high, each 0 to 1. Listen to it with
  /// `DeskLevels` only. Null in a small picture and on a platform that does not measure the sound.
  final Stream<List<double>>? levels;
}

/// One look of "Suzu on your desk".
@immutable
class DeskScene {
  const DeskScene({
    required this.id,
    required this.name,
    required this.backdrop,
    required this.build,
  });

  /// Saved with the app's settings: never change it.
  final String id;

  final String Function(AppLocalizations l10n) name;

  /// Fills the whole window behind the canvas.
  final Decoration Function(DeskSceneData data) backdrop;

  /// Lays the scene out on the canvas, in the canvas's own measures.
  final Widget Function(BuildContext context, DeskSceneData data) build;
}
