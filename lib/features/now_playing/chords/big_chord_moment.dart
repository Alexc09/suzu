import 'chord_moment.dart';

/// Sizes of the names in the big chord view, and of the next chord's tile.
enum BigChordSizes {
  normal(now: 96, nowHeight: 104, next: 44, nextHeight: 48),
  low(now: 80, nowHeight: 84, next: 44, nextHeight: 48),
  lowPiano(now: 80, nowHeight: 84, next: 32, nextHeight: 34, isNextTight: true),
  largeText(now: 112, nowHeight: 122, next: 56, nextHeight: 60),
  letters(now: 144, nowHeight: 156, next: 64, nextHeight: 70),
  lowLetters(now: 104, nowHeight: 113, next: 64, nextHeight: 70),
  largeTextLetters(now: 120, nowHeight: 130, next: 56, nextHeight: 60),
  landscape(now: 96, nowHeight: 104, next: 56, nextHeight: 60),
  lowLandscape(now: 96, nowHeight: 104, next: 44, nextHeight: 48, isNextTight: true),
  lowestLandscape(now: 80, nowHeight: 84, next: 44, nextHeight: 48),
  landscapeLetters(now: 144, nowHeight: 156, next: 56, nextHeight: 60),
  lowLandscapeLetters(now: 144, nowHeight: 156, next: 44, nextHeight: 48, isNextTight: true);

  const BigChordSizes({
    required this.now,
    required this.nowHeight,
    required this.next,
    required this.nextHeight,
    this.isNextTight = false,
  });

  final double now;
  final double nowHeight;
  final double next;
  final double nextHeight;
  final bool isNextTight;
}

/// What the parts of the big chord view show at one moment, and how large.
class BigChordMoment extends ChordMoment {
  const BigChordMoment({
    required super.chords,
    required super.song,
    required super.index,
    required this.sizes,
  });

  final BigChordSizes sizes;
}
