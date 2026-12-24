import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/music_map/bubbles/bubble_field.dart';
import 'package:music_player/features/music_map/bubbles/bubble_tuning.dart';
import 'package:music_player/features/music_map/layout/disc.dart';
import 'package:music_player/features/music_map/layout/song_spots.dart';
import 'package:music_player/features/music_map/layout/stable_random.dart';

const _tuning = BubbleTuning();
const _frame60 = Duration(microseconds: 16667);
const _frames120 = [Duration(microseconds: 8333), Duration(microseconds: 8334)];
const _label = Size(92, 24);

/// A field and the discs it moves.
class _Patch {
  _Patch(this.discs, this.oval, {bool reduceMotion = false})
    : field = BubbleField(discs: discs, oval: oval, reduceMotion: reduceMotion);

  /// A neighbourhood as it opens: 24 songs and "and N more", the last bubble.
  factory _Patch.full(Size box, {int seed = 1, bool reduceMotion = false}) {
    final spots = layoutSpots(songCount: 24, box: box, seed: seed, moreLabel: _label);
    return _Patch(
      [
        for (final s in spots.songs) _disc(s.centre, s.diameter / 2),
        _disc(spots.more!.centre, spots.more!.diameter / 2, label: _label),
      ],
      spots.oval,
      reduceMotion: reduceMotion,
    );
  }

  final List<Disc> discs;
  final PatchOval oval;
  final BubbleField field;

  Offset at(int i) => Offset(discs[i].x, discs[i].y);
  List<Offset> get places => [for (var i = 0; i < discs.length; i++) at(i)];

  void drag(int index, Iterable<Offset> ways, {bool release = true}) {
    final from = at(index);
    field.grab(index, from);
    for (final way in ways) {
      field
        ..dragTo(from + way)
        ..advance(_frame60);
    }
    if (release) field.release();
  }

  /// Frames until nothing moves; fails when that takes more than [most].
  int settle({int most = 200}) {
    var frames = 0;
    while (field.isActive) {
      field.advance(_frame60);
      expect(++frames, lessThanOrEqualTo(most), reason: 'still moving');
    }
    return frames;
  }

  void expectClear() {
    for (final (i, p) in discs.indexed) {
      for (final (k, q) in discs.indexed.skip(i + 1)) {
        expect(moveClear(p, q, _tuning.gap), isNull, reason: '$i and $k are too close');
        expect(
          (at(i) - at(k)).distance,
          greaterThanOrEqualTo(p.radius + q.radius + _tuning.gap - 1e-6),
        );
      }
    }
  }

  void expectInside() {
    for (final (i, d) in discs.indexed) {
      final reach = Offset(
        d.x / (oval.halfWidth - d.radius),
        d.y / (oval.halfHeight - d.radius),
      ).distance;
      expect(reach, lessThan(1.001), reason: 'bubble $i is outside');
      if (d.hasLabel) {
        expect(
          d.y + d.radius + d.labelHeight,
          lessThan(oval.halfHeight + oval.labelEdge + 0.01),
          reason: 'the words are below the patch',
        );
      }
    }
  }
}

Disc _disc(Offset centre, double radius, {Size label = Size.zero}) => Disc(
  x: centre.dx,
  y: centre.dy,
  radius: radius,
  labelWidth: label.width,
  labelHeight: label.height,
);

PatchOval _oval(double halfWidth, double halfHeight) =>
    PatchOval(halfWidth: halfWidth, halfHeight: halfHeight, labelEdge: 12);

_Patch _two({bool reduceMotion = false}) => _Patch(
  [_disc(const Offset(-100, 0), 30), _disc(Offset.zero, 30)],
  _oval(400, 400),
  reduceMotion: reduceMotion,
);

/// A made-up finger: [frames] moves in a wild curve through the whole patch.
List<Offset> _wild(int seed, PatchOval oval, {int frames = 90}) {
  final random = SeededRandom(seed);
  final a = 1 + random.next() * 3;
  final b = 1 + random.next() * 3;
  return [
    for (var i = 1; i <= frames; i++)
      Offset(
        math.sin(i / 14 * a) * oval.halfWidth * 1.2,
        math.sin(i / 17 * b) * oval.halfHeight * 1.2,
      ),
  ];
}

void main() {
  for (final reduceMotion in [false, true]) {
    final how = reduceMotion ? 'with Remove animations' : 'with sliding';
    test('after any drag all come to rest, apart and inside, $how', () {
      for (final box in const [Size(332, 390), Size(383, 550), Size(772, 200), Size(292, 230)]) {
        for (var seed = 0; seed < 15; seed++) {
          final patch = _Patch.full(box, seed: seed, reduceMotion: reduceMotion);
          patch.drag(seed % 2 == 0 ? 24 : seed, _wild(seed, patch.oval));
          patch
            ..settle()
            ..expectClear()
            ..expectInside();
        }
      }
    });

    test('a patch without room comes to rest too, held or let go, $how', () {
      final discs = [
        for (var i = 0; i < 25; i++) _disc(Offset(i % 5 * 20.0 - 40, i ~/ 5 * 20.0 - 40), 30),
      ];
      final patch = _Patch(discs, _oval(110, 110), reduceMotion: reduceMotion);
      patch.drag(3, _wild(3, patch.oval), release: false);
      for (var i = 0; i < 200; i++) {
        patch.field.advance(_frame60);
      }
      final held = patch.places;
      patch.field.advance(_frame60);
      expect(patch.places, held);
      patch.field.release();
      patch
        ..settle()
        ..expectInside();
    });
  }

  test('a push makes the next bubble slide on, and it slows down', () {
    final patch = _two()..drag(0, [for (var i = 1; i <= 5; i++) Offset(i * 10, 0)], release: false);
    final atOnce = patch.at(1).dx;
    for (var i = 0; i < 60; i++) {
      patch.field.advance(_frame60);
    }
    expect(patch.at(0).dx, closeTo(-50, 0.001), reason: 'it stays under the finger');
    expect(patch.at(1).dx, greaterThan(atOnce + 5));
  });

  test('a flick glides on for its speed and friction, a hold of 90 ms does not', () {
    final ways = [for (var i = 1; i <= 20; i++) Offset(0, i * 10)];
    final flicked = _two()..drag(0, ways);
    final from = flicked.at(0).dy;
    flicked.settle();
    // 10 a step, less a tenth each step: 10 / (1 − 0.9) in all.
    expect(flicked.at(0).dy - from, closeTo(100, 2));

    final held = _two()..drag(0, ways, release: false);
    held.field
      ..advance(const Duration(milliseconds: 90))
      ..release();
    held.settle();
    expect(held.at(0).dy, from);
  });

  test('no flick is faster than the limit, and it bounces softly off the edge', () {
    final far = _Patch([_disc(Offset.zero, 30)], _oval(5000, 5000))
      ..drag(0, [for (var i = 1; i <= 20; i++) Offset(i * 100, 0)]);
    final from = far.at(0).dx;
    far.settle();
    expect(far.at(0).dx - from, closeTo(280, 3));

    final near = _Patch([_disc(Offset.zero, 30)], _oval(130, 130))
      ..drag(0, [for (var i = 1; i <= 4; i++) Offset(i * 20, 0)]);
    near.settle();
    expect(near.at(0).dx, inExclusiveRange(0, 50));
  });

  test('a cancelled touch leaves the bubble where it is', () {
    final patch = _two()..drag(0, [for (var i = 1; i <= 5; i++) Offset(0, i * 20)], release: false);
    expect(patch.field.release(cancelled: true), isTrue);
    patch.settle();
    expect(patch.at(0), const Offset(-100, 100));
  });

  test('Remove animations: no flick, and pushed bubbles are clear at once', () {
    final patch = _two(reduceMotion: true);
    patch.field.grab(0, patch.at(0));
    for (var i = 1; i <= 10; i++) {
      patch.field
        ..dragTo(Offset(-100 + i * 10, 0))
        ..advance(_frame60);
      patch.expectClear();
    }
    patch.field.release();
    final places = patch.places;
    patch.settle(most: 1);
    expect(patch.places, places);
  });

  test('a finger that hardly moves is a tap', () {
    final patch = _two()..field.grab(0, const Offset(-90, 5));
    patch.field.dragTo(const Offset(-84, 5));
    expect(patch.field.dragged, isNull);
    expect(patch.field.release(), isFalse);
    expect(patch.at(0), const Offset(-100, 0));
    patch.field
      ..grab(0, const Offset(-90, 5))
      ..dragTo(const Offset(-82, 5));
    expect(patch.field.dragged, 0);
    expect(patch.field.release(), isTrue);
    expect(patch.field.release(), isFalse);
  });

  test('no bubble slides under the words of "and N more"', () {
    final patch = _Patch([
      _disc(Offset.zero, 25, label: _label),
      _disc(const Offset(40, 150), 25),
    ], _oval(400, 400));
    // Up beside the button, over the end of its words.
    patch
      ..drag(1, [for (var i = 1; i <= 20; i++) Offset(0, i * -5)], release: false)
      ..field.release(cancelled: true)
      ..settle();
    final words = Rect.fromLTWH(patch.at(0).dx - 46, patch.at(0).dy + 25, 92, 24);
    final cover = patch.at(1);
    final nearest = Offset(
      cover.dx.clamp(words.left, words.right),
      cover.dy.clamp(words.top, words.bottom),
    );
    expect((cover - nearest).distance, greaterThanOrEqualTo(25 + _tuning.gap - 1e-6));
  });

  test('the same finger gives the same path, at 60 and at 120 frames a second', () {
    List<Offset> path(List<Duration> frames) {
      final patch = _Patch.full(const Size(332, 390));
      final from = patch.at(5);
      final path = <Offset>[];
      patch.field.grab(5, from);
      for (final (i, way) in _wild(5, patch.oval, frames: 40).indexed) {
        for (final (k, frame) in frames.indexed) {
          // At 120 the finger is also seen halfway.
          final before = i == 0 ? Offset.zero : _wild(5, patch.oval, frames: 40)[i - 1];
          patch.field
            ..dragTo(from + Offset.lerp(before, way, (k + 1) / frames.length)!)
            ..advance(frame);
        }
        path.addAll(patch.places);
      }
      patch.field.release();
      for (var i = 0; i < 200; i++) {
        frames.forEach(patch.field.advance);
        path.addAll(patch.places);
      }
      expect(patch.field.isActive, isFalse);
      return path;
    }

    final at60 = path(const [_frame60]);
    expect(path(const [_frame60]), at60);
    expect(path(_frames120), at60);
  });

  test('between two steps a bubble is drawn on its way, at rest where it is', () {
    final patch = _two()..drag(0, [for (var i = 1; i <= 5; i++) Offset(0, i * 20)]);
    patch.field.advance(_frame60);
    final before = patch.field.positionOf(0).dy;
    patch.field.advance(_frames120.first);
    final halfway = patch.field.positionOf(0).dy;
    patch.field.advance(_frames120.last);
    expect(halfway, inExclusiveRange(before, patch.field.positionOf(0).dy));
    patch.settle();
    expect(patch.field.positionOf(0), patch.at(0));
  });

  test('a very slow frame moves the bubbles by three steps at most', () {
    final slow = _two()..drag(0, [for (var i = 1; i <= 5; i++) Offset(0, i * 20)]);
    final even = _two()..drag(0, [for (var i = 1; i <= 5; i++) Offset(0, i * 20)]);
    slow.field.advance(const Duration(seconds: 2));
    for (var i = 0; i < 3; i++) {
      even.field.advance(_frame60);
    }
    expect(slow.places, even.places);
  });

  test('a step of 25 bubbles costs well under 1 ms', () {
    for (final reduceMotion in [false, true]) {
      final patch = _Patch.full(const Size(332, 390), reduceMotion: reduceMotion);
      final ways = _wild(2, patch.oval, frames: 600);
      patch.drag(2, ways.take(100));
      final watch = Stopwatch()..start();
      patch.drag(2, ways);
      final perStep = watch.elapsedMicroseconds / ways.length;
      printOnFailure('$perStep µs a step');
      expect(perStep, lessThan(1000));
    }
  });
}
