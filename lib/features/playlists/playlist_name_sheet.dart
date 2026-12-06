import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/providers.dart';
import 'playlist_names.dart';

/// Opens "New playlist" or "Rename playlist" (spec §4.29). Returns the trimmed name, or null when
/// the user cancels. A name another playlist already has is refused; pass [renamingPlaylistId]
/// when renaming, so the playlist's own name doesn't count as taken.
Future<String?> showPlaylistNameSheet(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String initialName,
  required String confirmLabel,
  int? renamingPlaylistId,
}) => showAppBottomSheet<String>(
  context: context,
  builder: (context) => PlaylistNameSheet(
    title: title,
    subtitle: subtitle,
    initialName: initialName,
    confirmLabel: confirmLabel,
    renamingPlaylistId: renamingPlaylistId,
  ),
);

/// Every playlist's id and name, for the taken-name check.
final playlistNamesProvider = StreamProvider.autoDispose<List<({int id, String name})>>(
  (ref) => ref
      .watch(playlistRepositoryProvider)
      .watchPlaylists()
      .map((summaries) => [for (final s in summaries) (id: s.playlist.id, name: s.playlist.name)]),
);

class PlaylistNameSheet extends ConsumerStatefulWidget {
  const PlaylistNameSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.initialName,
    required this.confirmLabel,
    this.renamingPlaylistId,
  });

  final String title;
  final String subtitle;
  final String initialName;
  final String confirmLabel;

  /// The playlist being renamed, or null for a new one.
  final int? renamingPlaylistId;

  @override
  ConsumerState<PlaylistNameSheet> createState() => _PlaylistNameSheetState();
}

class _PlaylistNameSheetState extends ConsumerState<PlaylistNameSheet> {
  // The name starts selected, so typing replaces it (spec: "preselected").
  late final TextEditingController _name = TextEditingController(text: widget.initialName)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initialName.length);
  // Only "empty" waits for a tap on Create; "taken" shows as the user types.
  bool _showEmpty = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// The other playlists' names (not the one being renamed), and the built-in Favourites.
  List<String> get _takenNames => [
    AppLocalizations.of(context).playlistsFavourites,
    for (final p in ref.watch(playlistNamesProvider).value ?? const <({int id, String name})>[])
      if (p.id != widget.renamingPlaylistId) p.name,
  ];

  PlaylistNameProblem? _problemNow() => checkPlaylistName(_name.text, takenNames: _takenNames);

  void _confirm() {
    final problem = _problemNow();
    if (problem == PlaylistNameProblem.empty) {
      setState(() => _showEmpty = true);
      return;
    }
    if (problem != null) return;
    Navigator.of(context).pop(_name.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final problem = _problemNow();
    final errorText = switch (problem) {
      PlaylistNameProblem.taken => l10n.playlistsNameTaken(
        existingPlaylistName(_name.text, _takenNames)!,
      ),
      PlaylistNameProblem.empty when _showEmpty => l10n.playlistsNameEmpty,
      _ => null,
    };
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
                onChanged: (_) => setState(() => _showEmpty = false),
                decoration: InputDecoration(
                  labelText: l10n.playlistsNameField,
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(AppRadii.cover)),
                  ),
                  errorText: errorText,
                  errorMaxLines: 3,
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
                  PillButton(
                    label: widget.confirmLabel,
                    onPressed: problem == PlaylistNameProblem.taken ? null : _confirm,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
