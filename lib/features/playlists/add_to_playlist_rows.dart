import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/option_rows.dart';
import 'add_to_playlist_view_model.dart';
import 'add_to_playlist_writer.dart';

/// Favourites or a playlist in the Add to playlist sheet: "13 songs · Already in" and a round tick
/// at the end. Screen readers hear a checkbox, "mixed" when only some of the songs are in.
class AddToPlaylistRow extends StatelessWidget {
  const AddToPlaylistRow({
    super.key,
    required this.target,
    required this.name,
    required this.songCount,
    required this.state,
    required this.onToggle,
  });

  final AddTarget target;
  final String name;

  /// How many songs the list has.
  final int songCount;
  final AddToPlaylistState state;
  final ValueChanged<AddTarget> onToggle;

  String _subtitle(AppLocalizations l10n) {
    final songs = l10n.playlistsRowSongs(songCount);
    final inCount = state.inCountOf(target);
    if (inCount == 0) return songs;
    if (state.songCount == 1) return l10n.playlistsCountAlreadyIn(songCount);
    return l10n.libraryJoined(
      songs,
      state.holdsAll(target)
          ? l10n.addManyAllIn(state.songCount)
          : l10n.addManySomeIn(inCount, state.songCount),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTicked = state.isTicked(target);
    final canChange = state.canChange(target);
    final isFavourites = target == null;
    return MergeSemantics(
      child: Semantics(
        checked: isTicked,
        mixed: !isTicked && state.inCountOf(target) > 0 && !state.holdsAll(target) ? true : null,
        enabled: canChange,
        child: OptionRow(
          tileChild: Icon(
            isFavourites ? AppIcons.favorite : AppIcons.queueMusic,
            fill: isFavourites ? 1 : 0,
          ),
          title: name,
          subtitle: _subtitle(AppLocalizations.of(context)),
          isChoice: true,
          onTap: canChange ? () => onToggle(target) : null,
          trailing: Icon(
            isTicked ? AppIcons.checkCircle : AppIcons.radioButtonUnchecked,
            fill: isTicked ? 1 : 0,
            color: isTicked ? colors.primary : colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
