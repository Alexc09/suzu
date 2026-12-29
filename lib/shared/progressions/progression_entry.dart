import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/whole_words.dart';
import '../song_lists/progression_words.dart' show spokenProgression;
import 'loop_numbers.dart';

/// One progression of the page "Chord progressions" (prototype `.pi-entry`): the name, how many songs
/// have it, the numbers in each order that songs can show, also in a minor key. The screen reader reads it as one.
class ProgressionEntry extends StatelessWidget {
  const ProgressionEntry({
    super.key,
    required this.name,
    required this.numbers,
    required this.songCount,
    this.otherNumbers = const [],
    this.difference,
    this.minorNumbers = const [],
    this.onTap,
    this.onEdit,
  });

  /// Null: the numbers stand in its place.
  final String? name;
  final List<String> numbers;

  /// The same progression in the other orders that songs show.
  final List<List<String>> otherNumbers;

  /// Null: nobody knows yet.
  final int? songCount;

  /// What tells it from another one with the same numbers.
  final String? difference;

  /// How songs in a minor key write it.
  final List<List<String>> minorNumbers;

  /// Opens its songs. Null: it has none, or nobody knows yet.
  final VoidCallback? onTap;

  /// Only for the user's own.
  final VoidCallback? onEdit;

  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(20, 12, 8, 12);
  static const double _lineGap = 2;
  static const double _topMinHeight = 24;
  static const double _chevronSize = 20;
  static const double _topEnd = 8;

  /// The pencil is 48 wide, 12 from the card's end, and 8 from the count.
  static const double _editEnd = 12;
  static const double _topEndBesideEdit = _editEnd + AppSizes.minTouchTarget;

  /// `.pi-entry.none .pi-nums`: the numbers of one that no song has are a little paler.
  static const double _noSongsShare = 0.78;

  /// With larger text the count goes under the name.
  static const double _oneLineMaxScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final name = this.name;
    final difference = this.difference;
    final songCount = this.songCount;
    final small = ProgressionText.small.copyWith(color: colors.onSurfaceVariant);
    final numbersColor = songCount == 0
        ? Color.lerp(colors.surfaceContainer, colors.onSurface, _noSongsShare)
        : null;
    final content = Padding(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: _lineGap,
        children: [
          _top(
            context,
            title: name == null
                ? LoopNumbers(numbers, style: ProgressionText.numbersAsName, color: numbersColor)
                : WholeWords(
                    child: Text(
                      name,
                      style: ProgressionText.name.copyWith(color: colors.onSurface),
                    ),
                  ),
            count: songCount == null
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          l10n.progressionsPageSongs(songCount),
                          style: songCount == 0
                              ? small
                              : small.copyWith(color: colors.primary, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (onTap != null)
                        Icon(
                          AppIcons.chevronRight,
                          size: _chevronSize,
                          color: colors.onSurfaceVariant,
                        ),
                    ],
                  ),
          ),
          if (name != null)
            LoopNumbers(numbers, style: ProgressionText.numbers, color: numbersColor),
          if (difference != null) Text(difference, style: small),
          if (otherNumbers.isNotEmpty)
            _FormsLine(otherNumbers, sentence: l10n.progressionsPageAlso),
          if (minorNumbers.isNotEmpty)
            _FormsLine(minorNumbers, sentence: l10n.progressionsPageInMinor),
        ],
      ),
    );
    final onEdit = this.onEdit;
    String spokenForms(List<List<String>> forms) =>
        forms.map((numbers) => spokenProgression(l10n, numbers, null)).join('; ');
    return Stack(
      children: [
        Semantics(
          container: true,
          excludeSemantics: true,
          button: onTap != null,
          onTap: onTap,
          label: _sentences([
            spokenProgression(l10n, numbers, name),
            if (songCount != null) l10n.progressionsPageSongs(songCount),
            ?difference,
            if (otherNumbers.isNotEmpty) l10n.progressionsPageAlso(spokenForms(otherNumbers)),
            if (minorNumbers.isNotEmpty) l10n.progressionsPageInMinor(spokenForms(minorNumbers)),
          ]),
          child: InkWell(
            onTap: onTap,
            child: SizedBox(width: double.infinity, child: content),
          ),
        ),
        if (onEdit != null)
          PositionedDirectional(
            top: 0,
            end: _editEnd,
            child: IconButton(
              tooltip: l10n.progressionsPageEdit(name ?? ''),
              icon: Icon(AppIcons.edit, color: colors.onSurface),
              onPressed: onEdit,
            ),
          ),
      ],
    );
  }

  /// ".", "。" in Chinese and Japanese, "।" in Hindi.
  static final RegExp _fullStop = RegExp(r'[.。।]$');

  /// Some of [parts] end with a full stop already.
  static String _sentences(List<String> parts) => [
    for (final (index, part) in parts.indexed)
      index == parts.length - 1 || _fullStop.hasMatch(part) ? part : '$part.',
  ].join(' ');

  Widget _top(BuildContext context, {required Widget title, required Widget? count}) {
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > _oneLineMaxScale;
    return Padding(
      padding: EdgeInsetsDirectional.only(end: onEdit == null ? _topEnd : _topEndBesideEdit),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _topMinHeight),
        child: isLargeText
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, ?count])
            : Row(
                spacing: AppSpacing.sm,
                children: [
                  Expanded(
                    child: Align(alignment: AlignmentDirectional.centerStart, child: title),
                  ),
                  ?count,
                ],
              ),
      ),
    );
  }
}

/// "Also 6-4-1-5, 4-1-5-6" or "In a minor key 1-6-3-7", the numbers bolder.
class _FormsLine extends StatelessWidget {
  const _FormsLine(this.forms, {required this.sentence});

  final List<List<String>> forms;
  final String Function(String numbers) sentence;

  /// Stands for the numbers, to see where the translation has them.
  static const String _place = '\uFFFC';

  /// Keep the numbers from left to right, also inside a sentence that runs from right to left.
  static const TextSpan _isolateStart = TextSpan(text: '\u2066');
  static const TextSpan _isolateEnd = TextSpan(text: '\u2069');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = scaledForSigns(context, ProgressionText.small);
    final parts = sentence(_place).split(_place);
    return Text.rich(
      TextSpan(
        children: [
          for (final (index, part) in parts.indexed) ...[
            if (index > 0)
              TextSpan(
                style: const TextStyle(fontWeight: FontWeight.w600),
                children: [
                  // `.pi-mnums { margin-left: 2px }`.
                  const WidgetSpan(child: SizedBox(width: 2)),
                  _isolateStart,
                  for (final (form, numbers) in forms.indexed) ...[
                    if (form > 0) const TextSpan(text: ', '),
                    ...loopNumberSpans(
                      numbers,
                      size: style.fontSize!,
                      color: colors.onSurface,
                      dashColor: colors.onSurfaceVariant,
                    ),
                  ],
                  _isolateEnd,
                ],
              ),
            TextSpan(text: part),
          ],
        ],
      ),
      style: style.copyWith(color: colors.onSurfaceVariant),
      textScaler: TextScaler.noScaling,
    );
  }
}
