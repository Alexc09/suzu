import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pill_button.dart';
import 'playlist_names.dart';

/// Opens "New playlist" or "Rename playlist" (spec §4.29). Returns the trimmed name, or null when
/// the user cancels.
Future<String?> showPlaylistNameSheet(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String initialName,
  required String confirmLabel,
}) => showAppBottomSheet<String>(
  context: context,
  builder: (context) => PlaylistNameSheet(
    title: title,
    subtitle: subtitle,
    initialName: initialName,
    confirmLabel: confirmLabel,
  ),
);

class PlaylistNameSheet extends StatefulWidget {
  const PlaylistNameSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.initialName,
    required this.confirmLabel,
  });

  final String title;
  final String subtitle;
  final String initialName;
  final String confirmLabel;

  @override
  State<PlaylistNameSheet> createState() => _PlaylistNameSheetState();
}

class _PlaylistNameSheetState extends State<PlaylistNameSheet> {
  // The name starts selected, so typing replaces it (spec: "preselected").
  late final TextEditingController _name =
      TextEditingController(text: widget.initialName)
        ..selection = TextSelection(
          baseOffset: 0,
          extentOffset: widget.initialName.length,
        );
  PlaylistNameProblem? _problem;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _confirm() {
    final problem = checkPlaylistName(_name.text);
    if (problem != null) {
      setState(() => _problem = problem);
      return;
    }
    Navigator.of(context).pop(_name.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: BottomSheetFrame(
        title: widget.title,
        subtitle: widget.subtitle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _name,
                autofocus: true,
                maxLength: maxPlaylistNameLength,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _confirm(),
                onChanged: (_) {
                  if (_problem != null) setState(() => _problem = null);
                },
                decoration: InputDecoration(
                  labelText: l10n.playlistsNameField,
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadii.cover),
                    ),
                  ),
                  errorText: _problem == PlaylistNameProblem.empty
                      ? l10n.playlistsNameEmpty
                      : null,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  PillButton(
                    label: l10n.playlistsCancel,
                    style: PillButtonStyle.outline,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  PillButton(label: widget.confirmLabel, onPressed: _confirm),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
