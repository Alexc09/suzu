import 'dart:typed_data';

import '../../platform/trim_service.dart';

/// One bar of the waveform: its middle in dp from the left side, its width and its level (0–1).
typedef WaveformBar = ({double x, double width, double level});

/// A song's waveform for every zoom step: the blocks read from the file, then the same song in
/// slices twice as long, four times as long, and so on. A bar always stands for the same moment
/// of the song, so scrolling only moves the bars.
class WaveformBars {
  WaveformBars(TrimWaveformLevels waveform)
    : _blockMs = waveform.blockMs,
      _steps = _halved(waveform.levels);

  /// Bars stand at least this far apart.
  static const double minStepDp = 3;
  static const double _barShare = 0.62;
  static const double _maxBarWidth = 5;
  static const int _fewestSlices = 16;
  static const int _fullLevel = 255;

  final double _blockMs;
  final List<Uint8List> _steps;

  static List<Uint8List> _halved(Uint8List blocks) {
    final steps = [blocks];
    while (steps.last.length > _fewestSlices) {
      final fine = steps.last;
      final coarse = Uint8List((fine.length + 1) ~/ 2);
      for (var i = 0; i < coarse.length; i++) {
        final first = fine[2 * i];
        final second = 2 * i + 1 < fine.length ? fine[2 * i + 1] : first;
        final louder = first > second ? first : second;
        // Half the loudest, half the average: with the loudest alone, a whole song is one block.
        coarse[i] = (2 * louder + first + second) ~/ 4;
      }
      steps.add(coarse);
    }
    return steps;
  }

  /// The bars of the part from [fromMs], [spanMs] long, drawn [width] dp wide.
  Iterable<WaveformBar> between({
    required double fromMs,
    required double spanMs,
    required double width,
  }) sync* {
    if (width <= 0 || spanMs <= 0) return;
    final dpPerMs = width / spanMs;
    var step = 0;
    var sliceMs = _blockMs;
    while (step < _steps.length - 1 && sliceMs * dpPerMs < minStepDp) {
      step++;
      sliceMs *= 2;
    }
    final slices = _steps[step];
    final stepDp = sliceMs * dpPerMs;
    final barWidth = (stepDp * _barShare).clamp(0.0, _maxBarWidth);
    for (var i = fromMs ~/ sliceMs; i < slices.length; i++) {
      final left = (i * sliceMs - fromMs) * dpPerMs;
      if (left >= width) return;
      yield (x: left + stepDp / 2, width: barWidth, level: slices[i] / _fullLevel);
    }
  }
}
