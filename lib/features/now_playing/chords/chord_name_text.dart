import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/chord_sign.dart';
import '../../../core/widgets/chord_sign_text.dart';
import '../../../data/chords/chord_names.dart';
import 'spoken_chord.dart';

export '../../../core/widgets/chord_sign_text.dart';

/// A chord's name: the root at [size], the rest smaller. Too wide for its place, it gets smaller.
class ChordNameText extends StatelessWidget {
  const ChordNameText(
    this.name, {
    super.key,
    required this.size,
    required this.color,
    this.alignment = Alignment.center,
    this.restShare = 0.46,
    this.isStacked = false,
    this.shorterNames = const [],
  });

  final ChordName name;
  final double size;
  final Color color;
  final Alignment alignment;

  /// How large the rest is beside the root (`.ch-qual { font-size: .46em }`).
  final double restShare;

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
        _widthOf(name.rest, size * restShare, chordSignHeight) +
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
          text: TextSpan(text: part, style: AppChordsText.name(size)),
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
