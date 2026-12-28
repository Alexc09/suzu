import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/photo_paper.dart';
import '../../core/widgets/pressable.dart';
import 'stats_cover.dart';
import 'stats_seams.dart';
import 'stats_view_model.dart';

/// A cover with a tap that plays the most played songs of its time from this one, as the Top song
/// card of Your stats does.
class _PlayableCover extends ConsumerWidget {
  const _PlayableCover({
    required this.song,
    required this.queue,
    required this.radius,
    required this.child,
  });

  final StatsSong song;
  final List<StatsSong> queue;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void play() => ref.read(statsPlaySongsProvider)([
      for (final played in queue) played.id,
    ], listName: l10n.memoriesTitle);
    return Semantics(
      button: true,
      label: l10n.homePlaySong(song.title),
      excludeSemantics: true,
      onTap: play,
      child: Pressable(onTap: play, borderRadius: BorderRadius.circular(radius), child: child),
    );
  }
}

/// `.mm-photo`
class TopSongPhoto extends StatelessWidget {
  const TopSongPhoto({
    super.key,
    required this.queue,
    required this.tiltDegrees,
    required this.roomWidth,
  });

  /// The most played songs of the page; the first is on the photo.
  final List<StatsSong> queue;
  final double tiltDegrees;

  /// The width inside the page.
  final double roomWidth;

  static const double _widest = 216;
  static const double _frame = 10;
  static const double _radius = 3;
  static const double _coverRadius = 2;

  /// From this text size on, one line is too short for most titles.
  static const double _twoLineTextScale = 1.5;

  /// About the paper's height, kept free while the page loads.
  static const double usualHeight = 264;

  @override
  Widget build(BuildContext context) {
    final song = queue.first;
    final width = math.min(_widest, roomWidth);
    final isLargeText = textScaleOf(context) >= _twoLineTextScale;
    return Transform.rotate(
      angle: _radians(tiltDegrees),
      child: Container(
        width: width,
        padding: const EdgeInsets.fromLTRB(_frame, _frame, _frame, 12),
        decoration: BoxDecoration(
          color: PhotoPaper.of(Theme.of(context).brightness),
          borderRadius: BorderRadius.circular(_radius),
          boxShadow: PhotoPaper.largeShadows,
        ),
        child: Column(
          children: [
            _PlayableCover(
              song: song,
              queue: queue,
              radius: _coverRadius,
              child: StatsCover(song: song, size: width - 2 * _frame, radius: _coverRadius),
            ),
            const SizedBox(height: 10),
            Text(
              song.title,
              maxLines: isLargeText ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppMemoriesText.photoTitle.copyWith(color: PhotoPaper.ink),
            ),
            const SizedBox(height: 2),
            Text(
              AppLocalizations.of(context).memoriesPlayedMost(song.playCount),
              textAlign: TextAlign.center,
              style: AppMemoriesText.photoPlays.copyWith(color: PhotoPaper.fadedInk),
            ),
          ],
        ),
      ),
    );
  }
}

/// `.mm-ago-cov`
class YearAgoPhoto extends StatelessWidget {
  const YearAgoPhoto({super.key, required this.queue});

  /// The most played songs of that day; the first is on the photo.
  final List<StatsSong> queue;

  static const double _side = 84;
  static const EdgeInsets _frame = EdgeInsets.fromLTRB(5, 5, 5, 14);
  static const double _radius = 4;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: _radians(-3),
    child: _PlayableCover(
      song: queue.first,
      queue: queue,
      radius: _radius,
      child: Container(
        width: _side,
        height: _side,
        padding: _frame,
        decoration: BoxDecoration(
          color: PhotoPaper.of(Theme.of(context).brightness),
          borderRadius: BorderRadius.circular(_radius),
          boxShadow: PhotoPaper.mediumShadows,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: FittedBox(
            fit: BoxFit.cover,
            child: StatsCover(
              song: queue.first,
              size: _side - _frame.horizontal,
              radius: 0,
              artworkPx: StatsCover.smallArtworkPx,
            ),
          ),
        ),
      ),
    ),
  );
}

/// `.mm-snaps`: each lies over the one before it. Screen readers get the words beside them.
class FirstHeardSnaps extends StatelessWidget {
  const FirstHeardSnaps({super.key, required this.songs});

  final List<StatsSong> songs;

  static const double _side = 38;
  static const double _frame = 3;
  static const double _step = 28;
  static const List<double> _tiltsDegrees = [-5, 3, -2];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: songs.isEmpty ? 0 : _step * (songs.length - 1) + _side,
      height: _side,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (i, song) in songs.indexed)
            PositionedDirectional(
              start: _step * i,
              child: Transform.rotate(
                angle: _radians(_tiltsDegrees[i % _tiltsDegrees.length]),
                child: Container(
                  padding: const EdgeInsets.all(_frame),
                  decoration: BoxDecoration(
                    color: PhotoPaper.of(Theme.of(context).brightness),
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: PhotoPaper.smallShadows,
                  ),
                  child: StatsCover(
                    song: song,
                    size: _side - 2 * _frame,
                    radius: 1,
                    artworkPx: StatsCover.smallArtworkPx,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// How much larger than normal the user's text is.
double textScaleOf(BuildContext context) {
  const measure = 16.0;
  return MediaQuery.textScalerOf(context).scale(measure) / measure;
}

double _radians(double degrees) => degrees * math.pi / 180;
