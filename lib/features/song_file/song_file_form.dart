import 'package:flutter/material.dart';

import '../../core/glass/glass_switch.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/settings_group.dart';
import 'song_file_name.dart';
import 'song_file_name_box.dart';
import 'song_file_note.dart';
import 'song_file_state.dart';
import 'song_file_view_model.dart';
import 'song_file_words.dart';

/// Name, equalizer, folder and size of the new file, and Save.
class SongFileFormView extends StatelessWidget {
  const SongFileFormView({
    super.key,
    required this.state,
    required this.model,
    required this.subtitle,
    required this.heard,
    required this.isInLibrary,
    required this.onCancel,
  });

  final SongFileState state;
  final SongFileViewModel model;
  final String subtitle;
  final String heard;
  final SongFileFolderCheck isInLibrary;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final words = SongFileWords(l10n);
    final blocked = words.blocked(state);
    // Without a folder, the folder row says what to do.
    final save = blocked == null && !state.needsFolder ? model.save : null;
    final problem = state.shownNameProblem;
    return BottomSheetFrame(
      title: l10n.songFileTitle,
      subtitle: subtitle,
      footer: SheetActions(
        children: [
          PillButton(label: l10n.songFileCancel, style: PillButtonStyle.tonal, onPressed: onCancel),
          PillButton(label: l10n.songFileSave, onPressed: save),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SongFileNameBox(
            name: state.name,
            extension: state.extension,
            problem: problem == null ? null : words.nameProblem(problem, folder: state.folderLabel),
            freeName: problem is SongFileNameTaken ? problem.freeName : null,
            onChanged: model.typeName,
            onSubmitted: () => save?.call(),
            onUseFreeName: model.useFreeName,
          ),
          OptionList(
            top: AppSpacing.xs,
            bottom: 0,
            children: [
              OptionRow(icon: AppIcons.tune, title: heard, subtitle: l10n.songFileInsideNote),
              _equalizer(l10n),
              _folder(context, l10n),
              if (blocked == null || state.otherSave != null) _size(l10n, words),
            ],
          ),
          Semantics(
            liveRegion: true,
            child: blocked == null
                ? const SizedBox.shrink()
                : SongFileNote(blocked, color: context.colors.onSurface),
          ),
        ],
      ),
    );
  }

  Widget _equalizer(AppLocalizations l10n) => state.canAddEqualizer
      ? SettingsSwitchRow(
          icon: AppIcons.equalizer,
          title: l10n.songFileEqualizer,
          subtitle: l10n.songFileEqualizerNote,
          value: state.withEqualizer,
          onChanged: model.setWithEqualizer,
        )
      : MergeSemantics(
          child: OptionRow(
            icon: AppIcons.equalizer,
            title: l10n.songFileEqualizer,
            subtitle: l10n.songFileEqualizerOff,
            isDimmed: true,
            trailing: const GlassSwitch(value: false, onChanged: null),
          ),
        );

  Widget _folder(BuildContext context, AppLocalizations l10n) {
    final (title, spoken, note) = state.needsFolder
        ? (l10n.songFileChooseFolder, null, l10n.songFileChooseFolderNote)
        : (
            state.folderLabel,
            l10n.songFileFolderLabel(state.folderLabel),
            isInLibrary(state.folder) ? l10n.songFileFolderInLibrary : l10n.songFileFolderOutside,
          );
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: OptionRow(
          icon: AppIcons.folder,
          title: title,
          spokenTitle: spoken,
          subtitle: note,
          trailing: Icon(AppIcons.chevronRight, color: context.colors.onSurfaceVariant),
          onTap: () {
            // An iPhone brings the keyboard back after its folder picker, over whatever is there then.
            FocusManager.instance.primaryFocus?.unfocus();
            model.pickFolder();
          },
        ),
      ),
    );
  }

  Widget _size(AppLocalizations l10n, SongFileWords words) {
    final plan = state.plan;
    return OptionRow(
      icon: AppIcons.storage,
      title: plan == null ? l10n.loading : l10n.songFileSize(words.size(plan.expectedBytes)),
      subtitle: plan == null ? null : words.sizeNote(plan),
    );
  }
}
