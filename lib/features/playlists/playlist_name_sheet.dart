import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/own_route.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/providers.dart';
import '../../data/smart_playlist_providers.dart';
import 'playlist_names.dart';

/// Opens "New playlist" or "Rename playlist" (spec §4.29). Returns the trimmed name, or null when
/// the user cancels. A name another playlist already has, normal or smart, is refused (user
/// decision 2026-12-06); pass [renamingPlaylistId] when renaming, so the playlist's own name
/// doesn't count as taken.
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

class _PlaylistNameSheetState extends ConsumerState<PlaylistNameSheet> with OneActionAtATime {
  // The name starts selected, so typing replaces it (spec: "preselected").
  late final TextEditingController _name = TextEditingController(text: widget.initialName)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initialName.length);
  // Only "empty" waits for a tap on Create; "taken" shows as the user types.
  bool _showEmpty = false;

  /// "You already have a playlist called …" in any language at the largest text.
  static const int _errorMaxLines = 10;

  /// A clash the repository found on Create that the live list had not shown yet.
  String? _clashOnConfirm;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// The other playlists' names (not the one being renamed), the smart playlists' names, and
  /// the built-in Favourites.
  List<String> get _takenNames => [
    AppLocalizations.of(context).playlistsFavourites,
    for (final p in ref.watch(playlistNamesProvider).value ?? const <({int id, String name})>[])
      if (p.id != widget.renamingPlaylistId) p.name,
    for (final p in ref.watch(smartPlaylistsProvider).value ?? const <SmartPlaylist>[]) p.name,
  ];

  PlaylistNameProblem? _problemNow() => checkPlaylistName(_name.text, takenNames: _takenNames);

  Future<void> _confirm() async {
    final problem = _problemNow();
    if (problem == PlaylistNameProblem.empty) {
      setState(() => _showEmpty = true);
      return;
    }
    if (problem != null) return;
    // The repository has the final say, across normal and smart playlists.
    final typed = _name.text;
    final check = await ref
        .read(smartPlaylistRepositoryProvider)
        .checkName(
          typed,
          exceptPlaylistId: widget.renamingPlaylistId,
          alsoTaken: [AppLocalizations.of(context).playlistsFavourites],
        );
    if (!mounted || _name.text != typed) return;
    if (check.problem == AnyPlaylistNameProblem.taken) {
      setState(() => _clashOnConfirm = check.clashingName);
      return;
    }
    closeOwnRoute(context, typed.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final problem = _problemNow();
    final errorText = switch (problem) {
      PlaylistNameProblem.taken => l10n.playlistsNameTaken(
        existingPlaylistName(_name.text, _takenNames)!,
      ),
      PlaylistNameProblem.empty when _showEmpty => l10n.playlistsNameEmpty,
      _ when _clashOnConfirm != null => l10n.playlistsNameTaken(_clashOnConfirm!),
      _ => null,
    };
    return BottomSheetFrame(
      title: widget.title,
      subtitle: widget.subtitle,
      // Landscape with the keyboard up has room for the field and buttons only (review R3-A01).
      keepsEndInView: true,
      footer: SheetActions(
        children: [
          PillButton(
            label: l10n.playlistsCancel,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(),
          ),
          PillButton(
            label: widget.confirmLabel,
            onPressed: problem == PlaylistNameProblem.taken ? null : () => runAlone(_confirm),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Design `.pl-field`: 8 below the subtitle, 24 from the sides.
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, 0),
            child: TextField(
              controller: _name,
              autofocus: true,
              maxLength: maxPlaylistNameLength,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => runAlone(_confirm),
              onChanged: (_) => setState(() {
                _showEmpty = false;
                _clashOnConfirm = null;
              }),
              decoration: InputDecoration(
                labelText: l10n.playlistsNameField,
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(AppRadii.cover)),
                ),
                errorText: errorText,
                errorMaxLines: _errorMaxLines,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
