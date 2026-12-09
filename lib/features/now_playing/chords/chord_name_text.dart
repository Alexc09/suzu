import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/chords/chord_names.dart';
import 'chord_sign.dart';
import 'spoken_chord.dart';

/// How high a ♯ or ♭ is, as a share of the text's size.
const double _signHeight = 0.76;

/// A chord's name: the root at [size], the rest smaller. Too wide for its place, it gets smaller.
class ChordNameText extends StatelessWidget {
  const ChordNameText(
    this.name, {
    super.key,
    required this.size,
    required this.color,
    this.alignment = Alignment.center,
    this.restShare = 0.46,
    this.weight,
    this.isStacked = false,
    this.shorterNames = const [],
  });

  final ChordName name;
  final double size;
  final Color color;
  final Alignment alignment;

  /// How large the rest is beside the root (`.ch-qual { font-size: .46em }`).
  final double restShare;
  final FontWeight? weight;

  /// The rest stands under the root, so that the root stays large where there is little width.
  final bool isStacked;

  /// Shown instead where [name] would be under [smallestText]: the first one that fits, else the last.
  /// The screen reader always says [name].
  final List<ChordName> shorterNames;

  static const double smallestText = 12;

  /// `.ch-qual { margin-left: .04em }`, or stacked `margin-top: -.12em`.
  static const double _stackedRise = 0.12;
  static const double _restGap = 0.04;
  static const double _restLetterSpacing = -0.01;

  /// `.ch-root .ch-sign`: the root's sign is smaller and stands higher.
  static const double _rootSignHeight = 0.56;
  static const double _rootSignRise = 0.24;

  @override
  Widget build(BuildContext context) => Semantics(
    label: spokenChord(AppLocalizations.of(context), name),
    excludeSemantics: true,
    child: shorterNames.isEmpty
        ? _drawn(name)
        : LayoutBuilder(
            builder: (context, constraints) => _drawn(
              [name, ...shorterNames].firstWhere(
                (name) => _isReadable(name, constraints.maxWidth),
                orElse: () => shorterNames.last,
              ),
            ),
          ),
  );

  bool _isReadable(ChordName name, double room) {
    final smallest = name.rest.isEmpty ? size : size * restShare;
    final width =
        _widthOf(name.root, size, _rootSignHeight) +
        _widthOf(name.rest, size * restShare, _signHeight) +
        size * restShare * _restGap;
    return smallest * min(1, room / width) >= min(smallestText, smallest);
  }

  double _widthOf(String text, double size, double signHeight) {
    var width = 0.0;
    for (final part in ChordSign.partsOf(text)) {
      if (ChordSign.of(part) case final sign?) {
        width += size * (signHeight * sign.width / ChordSign.height + 2 * ChordSign.gap);
      } else {
        final painter = TextPainter(
          text: TextSpan(
            text: part,
            style: AppChordsText.name(size).copyWith(fontWeight: weight),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        width += painter.width;
        painter.dispose();
      }
    }
    return width;
  }

  Widget _drawn(ChordName name) {
    final style = AppChordsText.name(size).copyWith(color: color, fontWeight: weight);
    final restSize = size * restShare;
    final restStyle = style.copyWith(
      fontSize: restSize,
      letterSpacing: restSize * _restLetterSpacing,
    );
    final root = chordTextSpans(
      name.root,
      size: size,
      color: color,
      signHeight: _rootSignHeight,
      signRise: _rootSignRise,
    );
    final rest = chordTextSpans(name.rest, size: restSize, color: color);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: isStacked && name.rest.isNotEmpty
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _line(root, style),
                Transform.translate(
                  offset: Offset(0, -restSize * _stackedRise),
                  child: _line(rest, restStyle),
                ),
              ],
            )
          : _line([
              ...root,
              if (name.rest.isNotEmpty) ...[
                WidgetSpan(child: SizedBox(width: restSize * _restGap)),
                TextSpan(style: restStyle, children: rest),
              ],
            ], style),
    );
  }

  static Widget _line(List<InlineSpan> spans, TextStyle style) => Text.rich(
    TextSpan(style: style, children: spans),
    maxLines: 1,
    softWrap: false,
    textScaler: TextScaler.noScaling,
  );
}

/// [text] with its ♯ and ♭ drawn, because the app's fonts have none. Give the [size] and [color] the
/// text has, and show it without text scaling. The screen reader needs the plain text as a label.
List<InlineSpan> chordTextSpans(
  String text, {
  required double size,
  required Color color,
  double signHeight = _signHeight,
  double signRise = 0,
}) => [
  for (final part in ChordSign.partsOf(text))
    if (ChordSign.of(part) case final sign?)
      WidgetSpan(
        alignment: PlaceholderAlignment.aboveBaseline,
        baseline: TextBaseline.alphabetic,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            size * ChordSign.gap,
            0,
            size * ChordSign.gap,
            size * signRise,
          ),
          child: CustomPaint(
            size: Size(size * signHeight * sign.width / ChordSign.height, size * signHeight),
            painter: _SignPainter(sign, color),
          ),
        ),
      )
    else
      TextSpan(text: part),
];

class _SignPainter extends CustomPainter {
  const _SignPainter(this.sign, this.color);

  final ChordSign sign;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..scale(size.height / ChordSign.height)
    ..drawPath(sign.path, Paint()..color = color);

  @override
  bool shouldRepaint(_SignPainter oldDelegate) =>
      oldDelegate.sign != sign || oldDelegate.color != color;
}
