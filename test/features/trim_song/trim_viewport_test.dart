import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/trim_song/trim_viewport.dart';

void main() {
  final whole = TrimViewport.whole(durationMs: 200000, closestMs: 5000);
  TrimViewport view(double fromMs, double spanMs) => whole.show(fromMs: fromMs, spanMs: spanMs);

  test('the view stays inside the song, from the whole song down to 5 s', () {
    expect((whole.isZoomed, whole.canZoomIn), (false, true));
    expect(view(-500, 20000).fromMs, 0);
    expect(view(195000, 20000).fromMs, 180000);
    expect(view(0, 900000).spanMs, 200000);
    final closest = view(10000, 100);
    expect((closest.spanMs, closest.canZoomIn, closest.isZoomed), (5000, false, true));
  });

  test('a song shorter than 5 s always shows whole', () {
    final short = TrimViewport.whole(durationMs: 3000, closestMs: 5000);
    expect((short.isZoomed, short.canZoomIn), (false, false));
    expect(short.show(fromMs: 1000, spanMs: 1000).spanMs, 3000);
  });

  test('a pinch keeps the moment between the fingers under them', () {
    final pinched = whole.holding(80000, fraction: 0.4, spanMs: 50000);
    expect((pinched.fromMs, pinched.msAt(0.4)), (60000, 80000));
    // Fingers that also move sideways scroll.
    expect(pinched.holding(80000, fraction: 0.6, spanMs: 50000).fromMs, 50000);
    // Past the closest zoom the moment still stays.
    expect(whole.holding(80000, fraction: 0.4, spanMs: 10).fromMs, 78000);
  });

  test('a zoom button goes twice as close, with a moment at the side moved inwards', () {
    final fromStart = TrimZoomMove(view(50000, 80000), aroundMs: 50000, isZoomingIn: true);
    expect(fromStart.at(0), view(50000, 80000));
    final zoomed = fromStart.at(1);
    expect(zoomed.spanMs, closeTo(40000, 0.001));
    expect(zoomed.fractionOf(50000), closeTo(0.2, 0.0001));
    final out = TrimZoomMove(zoomed, aroundMs: 50000, isZoomingIn: false).at(1);
    expect((out.spanMs.round(), out.fractionOf(50000).toStringAsFixed(3)), (80000, '0.200'));
    // The middle of the move is the middle factor, not the middle length.
    expect(fromStart.at(0.5).spanMs, closeTo(80000 / 1.41421, 1));
  });

  test('a zoom button goes round the middle when the handle is out of view', () {
    final move = TrimZoomMove(view(50000, 80000), aroundMs: 10, isZoomingIn: true).at(1);
    expect(move.fromMs, closeTo(70000, 0.001));
  });

  test('the page turns when the playhead passes 94%, not at the end of the song', () {
    final page = view(20000, 10000);
    expect(page.following(29300), page);
    expect(page.following(29500).fromMs, 28500);
    expect(view(190000, 10000).following(199900).fromMs, 190000);
    expect(whole.following(199000), whole);
  });

  test('a handle out of view comes to the middle; one in view moves nothing', () {
    final page = view(20000, 10000);
    expect(page.revealing(25000), page);
    expect(page.revealing(60000).fromMs, 55000);
    expect(page.startingAt(60000).fromMs, 59000);
  });

  test('the times show tenths once less than a minute is in view', () {
    expect(whole.formatTime(200000, 'en'), '3:20');
    expect(view(0, 60000).formatTime(13800, 'en'), '0:13');
    expect(view(0, 59000).formatTime(13800, 'en'), '0:13.8');
  });
}
