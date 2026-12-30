import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/chord_sign.dart';
import '../../../core/widgets/chord_sign_text.dart';
import '../../../data/chords/chord_names.dart';
import 'spoken_chord.dart';

export '../../../core/widgets/chord_sign_text.dart';

/// A chord's name, always on one line: the root at [size], the rest smaller. Too wide for its place, it
/// gets smaller.
class ChordNameText extends StatelessWidget {
  const ChordNameText(
    this.name, {
    super.key,
    required this.size,
    required this.color,
    this.alignment = Alignment.center,
    this.restShare = 0.46,
    this.shorterNames = const [],
    this.spoken,
  });

  final ChordName name;
  final double size;
  final Color color;
  final Alignment alignment;

  /// How large the rest is beside the root (`.ch-qual { font-size: .46em }`).
  final double restShare;

  /// Shown instead where [name] would be under [smallestText]: the first one that fits, else the last.
  final List<ChordName> shorterNames;

  /// For the screen reader, when [name] is a numeral. Null: [name] in full.
  final String? spoken;

  static const double smallestText = 12;

  /// `.ch-qual { margin-left: .04em }`.
  static const double _restGap = 0.04;
  static const double _restLetterSpacing = -0.01;

  /// ° and ø are low letters without a stem: as small as the rest they are hard to read, and ° hangs
  /// half way down the root.
  static const double _smallSignGrowth = 1.45;
  static final RegExp _smallSign = RegExp('^[°ø]');

  /// `.ch-root .ch-sign`: the root's sign is smaller and stands higher.
  static const double _rootSignHeight = 0.56;
  static const double _rootSignRise = 0.24;

  @override
  Widget build(BuildContext context) => Semantics(
    label: spoken ?? spokenChord(AppLocalizations.of(context), name),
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
        widthOf(name.root, AppChordsText.name(size), signHeight: _rootSignHeight) +
        widthOf(_signOf(name), AppChordsText.name(_signSize)) +
        widthOf(_afterSign(name), AppChordsText.name(size * restShare)) +
        size * restShare * _restGap;
    return smallest * min(1, room / width) >= min(smallestText, smallest);
  }

  static String _signOf(ChordName name) => _smallSign.stringMatch(name.rest) ?? '';
  static String _afterSign(ChordName name) => name.rest.substring(_signOf(name).length);
  double get _signSize => min(size, size * restShare * _smallSignGrowth);

  /// How wide [text] is in one line, with its signs drawn.
  static double widthOf(String text, TextStyle style, {double signHeight = chordSignHeight}) {
    var width = 0.0;
    for (final part in ChordSign.partsOf(text)) {
      if (ChordSign.of(part) case final sign?) {
        width += style.fontSize! * (signHeight * sign.width / ChordSign.height + 2 * ChordSign.gap);
      } else {
        final painter = TextPainter(
          text: TextSpan(text: part, style: style),
          textDirection: TextDirection.ltr,
        )..layout();
        width += painter.width;
        painter.dispose();
      }
    }
    return width;
  }

  Widget _drawn(ChordName name) {
    final style = AppChordsText.name(size).copyWith(color: color);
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
    final rest = chordTextSpans(_afterSign(name), size: restSize, color: color);
    final sign = _signOf(name);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text.rich(
        TextSpan(
          style: style,
          children: [
            ...root,
            if (name.rest.isNotEmpty) ...[
              WidgetSpan(child: SizedBox(width: restSize * _restGap)),
              if (sign.isNotEmpty)
                TextSpan(
                  text: sign,
                  style: restStyle.copyWith(fontSize: _signSize),
                ),
              TextSpan(style: restStyle, children: rest),
            ],
          ],
        ),
        maxLines: 1,
        softWrap: false,
        textScaler: TextScaler.noScaling,
      ),
    );
  }
}
