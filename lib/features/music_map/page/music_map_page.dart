import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/glass_top_buttons.dart';
import '../../../core/widgets/page_bar.dart';
import '../../../data/music_map/map_kind.dart';
import 'map_page_frame.dart';
import 'map_stage.dart';

/// "Music map": the user's songs as a little town.
class MusicMapPage extends StatelessWidget {
  const MusicMapPage({
    super.key,
    this.openAt,
    this.onPlaySong,
    this.onPlayKind,
    this.onShowKindList,
    this.onWalk,
    this.onShowNotYet,
    this.onShowList,
  });

  /// The saved name of the neighbourhood the page opens at. Null, or one without songs: the town.
  final String? openAt;

  /// A tap on a song of the open neighbourhood, with the song's id. Null: its cover only says which
  /// song it is.
  final void Function(MapKind kind, int songId)? onPlaySong;

  /// Null hides the open neighbourhood's Play button.
  final ValueChanged<MapKind>? onPlayKind;

  /// "and N more" in the open neighbourhood. Null: it only says how many there are.
  final ValueChanged<MapKind>? onShowKindList;

  /// Null hides "Walk between neighbourhoods".
  final VoidCallback? onWalk;

  /// A tap on the note about songs that are not on the map yet. Null: the note is only text.
  final VoidCallback? onShowNotYet;

  /// Null hides "Show as a list".
  final VoidCallback? onShowList;

  @override
  Widget build(BuildContext context) => MapPageFrame(
    button: switch (onShowList) {
      final showList? => TopButton(
        icon: AppIcons.list,
        tooltip: AppLocalizations.of(context).mapShowAsList,
        onPressed: (_) => showList(),
      ),
      null => null,
    },
    body: (map) => PageStillContent(
      child: MapStage(
        map: map,
        openAt: openAt,
        onPlaySong: onPlaySong,
        onPlayKind: onPlayKind,
        onShowKindList: onShowKindList,
        onShowNotYet: onShowNotYet,
        onWalk: onWalk,
        hasListButton: onShowList != null,
      ),
    ),
  );
}
