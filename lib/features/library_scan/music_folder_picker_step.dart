import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/pill_button.dart';

import 'music_folder_checklist.dart';
import 'music_folder_picker_state.dart';
import 'music_folder_picker_view_model.dart';

/// Onboarding's "Pick music folders" step body: [header], the checklist, and a button that
/// saves the ticked folders, starts the first scan and calls [onSaved].
class MusicFolderPickerStep extends ConsumerWidget {
  const MusicFolderPickerStep({
    super.key,
    required this.header,
    required this.continueLabel,
    required this.onSaved,
  });

  final Widget header;
  final String continueLabel;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(musicFolderPickerProvider);
    final isNothingTicked =
        state is MusicFolderPickerLoaded &&
        state.folders.isNotEmpty &&
        state.tickedPaths.isEmpty;
    final canContinue = state is MusicFolderPickerLoaded && !isNothingTicked;
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: header),
              const MusicFolderChecklist(),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            AppSpacing.sm,
            AppSpacing.listSide,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isNothingTicked)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    AppLocalizations.of(context).libraryScanNoFolderTicked,
                    textAlign: TextAlign.center,
                    style: context.appText.note.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ),
              PillButton(
                label: continueLabel,
                onPressed: canContinue
                    ? () async {
                        await ref
                            .read(musicFolderPickerProvider.notifier)
                            .saveAndScan();
                        onSaved();
                      }
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
