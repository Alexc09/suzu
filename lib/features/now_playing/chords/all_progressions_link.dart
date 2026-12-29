import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/whole_words.dart';
import '../../../shared/song_lists/progression_pages.dart';

/// "All chord progressions" (`.pg-all`).
class AllProgressionsLink extends ConsumerWidget {
  const AllProgressionsLink({super.key});

  /// The text starts where the sentences above do: 24.
  static const double _inset = AppSpacing.xs;
  static const EdgeInsetsDirectional _margin = EdgeInsetsDirectional.only(start: 20, end: 16);
  static const double _arrowSize = 20;
  static const double _arrowGap = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: _margin,
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, AppSizes.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: _inset),
          textStyle: AppChordsText.progressionChords.copyWith(fontWeight: FontWeight.w600),
        ),
        onPressed: () => ref.read(progressionPagesProvider).openAll(context),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: _arrowGap,
          children: [
            Flexible(child: WholeWords(child: Text(AppLocalizations.of(context).progressionAll))),
            const Icon(AppIcons.chevronRight, size: _arrowSize),
          ],
        ),
      ),
    ),
  );
}
