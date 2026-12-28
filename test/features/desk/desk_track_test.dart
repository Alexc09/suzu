import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_track.dart';

void main() {
  test('a line counts the way along it, also backwards and upright', () {
    const area = Size(200, 100);
    expect(const DeskLineTrack().shareAt(const Offset(50, 90), area), 0.25);
    expect(const DeskLineTrack().shareAt(const Offset(-20, 0), area), -0.1);
    const up = DeskLineTrack(start: Alignment.bottomCenter, end: Alignment.topCenter);
    expect(up.shareAt(const Offset(0, 25), area), 0.75);
  });

  test('a scale begins and ends inside its area', () {
    const scale = DeskInsetLineTrack(inset: 20);
    const area = Size(240, 88);
    expect(scale.shareAt(const Offset(20, 0), area), 0);
    expect(scale.shareAt(const Offset(70, 88), area), 0.25);
    expect(scale.shareAt(const Offset(220, 0), area), 1);
    expect(scale.shareAt(const Offset(0, 0), area), -0.1);
  });

  test('a knob turns by the way to the right and up, wherever it is grabbed', () {
    const knob = DeskKnobTrack(travel: 260);
    const from = Offset(12, 40);
    double turn(Offset way) => knob.shareAt(from + way, Size.zero) - knob.shareAt(from, Size.zero);
    expect(turn(const Offset(130, 0)), closeTo(0.5, 1e-9));
    expect(turn(const Offset(0, -130)), closeTo(0.5, 1e-9));
    expect(turn(const Offset(-26, 26)), closeTo(-0.2, 1e-9));
  });

  test('an arc counts the angle around its pivot', () {
    const pivot = Offset(300, 40);
    Offset at(double angle, [double radius = 120]) => pivot + Offset.fromDirection(angle, radius);
    const down = math.pi / 2;
    const arc = DeskArcTrack(pivot: pivot, startAngle: down, endAngle: down + 0.6);
    double share(double angle) => arc.shareAt(at(angle), Size.zero);
    expect(share(down), closeTo(0, 1e-9));
    expect(share(down + 0.3), closeTo(0.5, 1e-9));
    expect(share(down + 0.6), closeTo(1, 1e-9));
    expect(arc.shareAt(at(down + 0.3, 20), Size.zero), closeTo(0.5, 1e-9));
    expect(share(down - 0.3), closeTo(-0.5, 1e-9));
  });

  test('an arc may cross the left, where angles jump, and run backwards', () {
    const arc = DeskArcTrack(
      pivot: Offset.zero,
      startAngle: math.pi + 0.5,
      endAngle: math.pi - 0.5,
    );
    double share(double angle) => arc.shareAt(Offset.fromDirection(angle, 50), Size.zero);
    expect(share(math.pi + 0.5), closeTo(0, 1e-9));
    expect(share(math.pi - 0.25), closeTo(0.75, 1e-9));
    expect(share(math.pi + 0.25), closeTo(0.25, 1e-9));
  });
}
