import 'package:flutter/widgets.dart';

import '../../core/l10n/app_localizations.dart';
import 'memories_photos.dart' show largeTextScale, textScaleOf;

/// "Paper Lanterns · Dec 2" under a note. A long title is cut, never the day.
class SongAndDay extends StatelessWidget {
  const SongAndDay({super.key, required this.title, required this.day, required this.style});

  final String title;
  final String day;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final song = Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    // The same words without the title: " · Dec 2".
    final date = Text(l10n.memoriesNoteSong('', day), maxLines: 1, style: style);
    return Semantics(
      label: l10n.memoriesNoteSong(title, day),
      excludeSemantics: true,
      child: textScaleOf(context) >= largeTextScale
          ? Wrap(children: [song, date])
          : Row(
              children: [
                Flexible(child: song),
                date,
              ],
            ),
    );
  }
}
