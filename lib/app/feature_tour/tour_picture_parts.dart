import 'package:flutter/material.dart';

/// The parts of a picture below each other (prototype `.tr-art { gap: 14px }`).
class TourPictureParts extends StatelessWidget {
  const TourPictureParts(this.children, {super.key});

  final List<Widget> children;

  static const double _gap = 14;

  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, spacing: _gap, children: children);
}
