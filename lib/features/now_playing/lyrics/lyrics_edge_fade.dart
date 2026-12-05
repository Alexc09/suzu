import 'package:flutter/widgets.dart';

/// Fades a scrolling lyrics list out at its top and bottom edges (design `.lyr-scroll` mask).
class LyricsEdgeFade extends StatelessWidget {
  const LyricsEdgeFade({super.key, required this.child, this.isStill = false});

  final Widget child;

  /// Lyrics without timing fade less (design `.lyr-scroll.still`).
  final bool isStill;

  static const List<double> _syncedStops = [0, 0.12, 0.84, 1];
  static const List<double> _stillStops = [0, 0.06, 0.90, 1];

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (bounds) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0x00000000),
        Color(0xFF000000),
        Color(0xFF000000),
        Color(0x00000000),
      ],
      stops: isStill ? _stillStops : _syncedStops,
    ).createShader(bounds),
    child: child,
  );
}
