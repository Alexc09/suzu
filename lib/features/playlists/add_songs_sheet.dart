import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/option_rows.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/search_hint.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/providers.dart';
import '../../data/queries/library_song.dart';
import 'add_songs_view_model.dart';

/// Opens Add songs for a playlist (design tonal-plmenu.js `openAddSongs`) and adds what was
/// ticked at its end, with Undo.
Future<void> showAddSongsSheet(
  BuildContext context, {
  required int playlistId,
  required String name,
}) async {
  final playlists = ProviderScope.containerOf(context).read(playlistRepositoryProvider);
  final hostContext = Navigator.of(context).context;
  final songIds = await showAppBottomSheet<List<int>>(
    context: context,
    builder: (_) => AddSongsSheet(playlistId: playlistId, name: name),
  );
  if (songIds == null || songIds.isEmpty) return;
  if (!hostContext.mounted) return;
  final entryIds = await saveOrTell(
    hostContext,
    () => playlists.addSongsReturningEntryIds(playlistId, songIds),
  );
  if (entryIds == null || !hostContext.mounted) return;
  showAppSnackBar(
    hostContext,
    message: AppLocalizations.of(hostContext).addSongsDone(songIds.length, name),
    onUndo: () => playlists.removeEntries(playlistId, entryIds),
  );
}

class AddSongsSheet extends ConsumerWidget {
  const AddSongsSheet({super.key, required this.playlistId, required this.name});

  final int playlistId;
  final String name;

  /// Design `.pm-add-top { padding: 4px 16px 10px }`.
  static const EdgeInsets _fieldPadding = EdgeInsets.fromLTRB(16, 4, 16, 10);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final provider = addSongsViewModelProvider(playlistId);
    final state = ref.watch(provider);
    final viewModel = ref.read(provider.notifier);
    final pickedCount = state.pickedIds.length;
    final muted = context.appText.note.copyWith(color: colors.onSurfaceVariant);
    return BottomSheetFrame(
      title: l10n.addSongsTitle(name),
      subtitle: l10n.addSongsCount(state.entryCount),
      pinned: Padding(
        padding: _fieldPadding,
        child: TextField(
          onChanged: viewModel.search,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hint: SearchHint(l10n.addSongsSearch),
            filled: true,
            fillColor: colors.surfaceContainerHigh,
            prefixIcon: const Icon(AppIcons.search),
            border: const OutlineInputBorder(
              borderRadius: AppRadii.pillRadius,
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ),
      footer: SizedBox(
        width: double.infinity,
        child: PillButton(
          label: pickedCount == 0 ? l10n.addSongsPick : l10n.addSongsAdd(pickedCount),
          onPressed: pickedCount == 0 ? null : () => Navigator.of(context).pop(state.pickedIds),
        ),
      ),
      child: state.isLoading
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator(semanticsLabel: l10n.loading)),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OptionList(
                  top: 0,
                  bottom: 0,
                  children: [
                    for (final song in state.shown)
                      _SongPickRow(
                        song: song,
                        isAlreadyIn: state.songIdsInPlaylist.contains(song.id),
                        isPicked: state.pickedIds.contains(song.id),
                        onTap: () => viewModel.toggle(song.id),
                      ),
                  ],
                ),
                if (state.shown.length < state.matchCount || state.shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                      vertical: AppSpacing.md,
                    ),
                    child: Text(
                      state.shown.isEmpty
                          ? l10n.addSongsNone(state.query)
                          : l10n.addSongsMore(state.shown.length, state.matchCount),
                      style: muted,
                    ),
                  ),
              ],
            ),
    );
  }
}

class _SongPickRow extends StatelessWidget {
  const _SongPickRow({
    required this.song,
    required this.isAlreadyIn,
    required this.isPicked,
    required this.onTap,
  });

  final LibrarySong song;
  final bool isAlreadyIn;
  final bool isPicked;
  final VoidCallback onTap;

  /// Design `.pm-pick .cover`.
  static const double _coverSize = 44;
  static const double _coverRadius = 10;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isTicked = isAlreadyIn || isPicked;
    final artist = shownArtist(song.artist, l10n.unknownArtist);
    return MergeSemantics(
      child: Semantics(
        checked: isTicked,
        enabled: !isAlreadyIn,
        child: OptionRow(
          mark: SongCover(
            art: CoverArt(seedKey: '${song.id}', title: song.title),
            size: _coverSize,
            radius: _coverRadius,
          ),
          title: song.title,
          subtitle: isAlreadyIn ? l10n.addSongsAlreadyIn(artist) : artist,
          isDimmed: isAlreadyIn,
          isOneLine: true,
          isChoice: true,
          onTap: isAlreadyIn ? null : onTap,
          trailing: Icon(
            isTicked ? AppIcons.checkCircle : AppIcons.radioButtonUnchecked,
            fill: isTicked ? 1 : 0,
            color: isPicked && !isAlreadyIn ? colors.primary : colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
