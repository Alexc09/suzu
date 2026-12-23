import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/glass/glass.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/providers.dart' show tuningProvider;
import '../../../shared/song_lists/range_slider_block.dart';
import 'length_scale.dart';
import 'rule_draft.dart';
import 'smart_wording.dart';

/// The Length rule's slider with two handles, looking like Tempo in Filter songs. The handles alone
/// say "Longer than 3:00", "Shorter than 5:00" or "3:00 to 5:00".
class LengthRangePicker extends ConsumerWidget {
  const LengthRangePicker({super.key, required this.draft, required this.onChanged});

  final SmartRuleDraft draft;
  final ValueChanged<SmartRuleDraft> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wording = SmartWording.of(context, ref);
    final l10n = wording.l10n;
    final scale = LengthScale(ref.watch(tuningProvider).smartLength);
    final places = scale.placesOf(draft.lengthLimits);
    String spokenPlace(int place) => place <= LengthScale.noLowerLimit
        ? l10n.smartLengthNoShortest
        : place >= scale.noUpperLimit
        ? l10n.smartLengthNoLongest
        : wording.spokenLength(scale.stopSeconds[place]);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xs,
        AppSpacing.xl,
        AppSpacing.sm,
      ),
      child: RangeSliderBlock(
        words: wording.lengthWords(draft.rule),
        lowEnd: formatSongDuration(Duration.zero),
        highEnd: l10n.smartLengthAndMore(
          formatSongDuration(Duration(seconds: scale.stopSeconds.last)),
        ),
        slider: GlassRangeSlider(
          surface: context.colors.surfaceContainer,
          max: scale.noUpperLimit.toDouble(),
          divisions: scale.noUpperLimit,
          values: RangeValues(places.low.toDouble(), places.high.toDouble()),
          semanticFormatterCallback: (value) => spokenPlace(value.round()),
          onChanged: (values) {
            final limits = scale.moved(
              draft.lengthLimits,
              low: values.start.round(),
              high: values.end.round(),
            );
            if (limits != draft.lengthLimits) onChanged(draft.withLengthLimits(limits));
          },
        ),
      ),
    );
  }
}
