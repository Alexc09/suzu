import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../data/logic/song_filter.dart';
import '../../data/providers.dart' show tuningProvider;
import 'filter_parts.dart';
import 'filter_words.dart';
import 'song_filter_scope.dart';

/// "Tempo" in Filter songs: the range in words, a slider with two ends, and three presets.
class FilterTempoPicker extends ConsumerWidget {
  const FilterTempoPicker({
    super.key,
    required this.bounds,
    required this.selected,
    required this.notifier,
  });

  final BpmRange bounds;
  final BpmRange? selected;
  final SongFilterNotifier notifier;

  static const double _lineMinHeight = 32;

  /// Design `.flt-ends { margin: -6px 0 10px }` under a 44 high slider. Ours is 48 high, so the
  /// words go 2 further up to lie as close to its line.
  static const double _endsUp = 8;
  static const double _endsBottom = 10 - _endsUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final range = selected ?? bounds;
    final hasRange = bounds.high > bounds.low;
    final endStyle = textTheme.bodySmall?.copyWith(color: context.colors.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        FilterSizes.side,
        0,
        FilterSizes.side,
        FilterSizes.blockBottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _lineMinHeight),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tempoRangeText(l10n, range, bounds),
                    style: textTheme.bodyLarge?.copyWith(
                      fontSize: FilterSizes.lineTextSize,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                // As high as the line, so the slider stays under the finger when it appears.
                if (selected != null)
                  FilterLink(label: l10n.libraryTempoAny, onPressed: () => notifier.setBpm(null)),
              ],
            ),
          ),
          if (hasRange) ...[
            GlassRangeSlider(
              surface: context.colors.surfaceContainer,
              min: bounds.low.toDouble(),
              max: bounds.high.toDouble(),
              divisions: bounds.high - bounds.low,
              values: RangeValues(range.low.toDouble(), range.high.toDouble()),
              semanticFormatterCallback: (value) => l10n.libraryTempoBpm(value.round()),
              onChanged: (values) {
                final picked = BpmRange(values.start.round(), values.end.round());
                notifier.setBpm(picked == bounds ? null : picked);
              },
            ),
            // The slider's ends: "70" and "185 BPM".
            Padding(
              padding: const EdgeInsets.only(bottom: _endsBottom),
              child: Transform.translate(
                offset: const Offset(0, -_endsUp),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${bounds.low}', style: endStyle),
                    Text(l10n.libraryTempoBpm(bounds.high), style: endStyle),
                  ],
                ),
              ),
            ),
          ],
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final preset in tempoPresets(bounds, ref.watch(tuningProvider).songTags))
                SteadyFilterChip(
                  label: preset.name(l10n),
                  smallText: preset.rangeText(l10n),
                  isSelected: selected == preset.range,
                  onSelected: () => notifier.togglePreset(preset.range),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
