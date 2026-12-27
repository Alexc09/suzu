import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/glass_top_buttons.dart';
import '../../../core/widgets/page_bar.dart';
import '../../../data/music_map/map_kind.dart';
import '../walk/map_walk_cleared_message.dart';
import 'map_page_frame.dart';
import 'map_stage.dart';

/// "Music map": the user's songs as a little town.
class MusicMapPage extends StatefulWidget {
  const MusicMapPage({
    super.key,
    this.openAt,
    this.onPlaySong,
    this.onPlayKind,
    this.onShowKindList,
    this.onChooseFromList,
    this.onShowNotYet,
    this.onShowList,
  });

  /// The key of the list that is playing: the page opens at that neighbourhood, or in the town with
  /// that walk. Null, or a place without songs: the town.
  final String? openAt;

  /// A tap on a song of the open neighbourhood, with the song's id. Null: its cover only says which
  /// song it is.
  final void Function(MapKind kind, int songId)? onPlaySong;

  /// Null hides the open neighbourhood's Play button.
  final ValueChanged<MapKind>? onPlayKind;

  /// "and N more" in the open neighbourhood. Null: it only says how many there are.
  final ValueChanged<MapKind>? onShowKindList;

  /// "Choose from a list" while a walk is drawn. Null hides it.
  final VoidCallback? onChooseFromList;

  /// A tap on the note about songs that are not on the map yet. Null: the note is only text.
  final VoidCallback? onShowNotYet;

  /// Null hides "Show as a list".
  final VoidCallback? onShowList;

  @override
  State<MusicMapPage> createState() => _MusicMapPageState();
}

class _MusicMapPageState extends State<MusicMapPage> {
  /// A walk is being drawn over the town.
  bool _isDrawing = false;

  void _setDrawing(bool isDrawing) => setState(() => _isDrawing = isDrawing);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MapPageFrame(
      buttons: (map) => [
        if (map.hasPlacesToWalk)
          TopButton(
            icon: AppIcons.route,
            tooltip: l10n.mapWalkButton,
            isOn: _isDrawing,
            onPressed: (_) => _setDrawing(!_isDrawing),
          ),
        if (widget.onShowList case final showList?)
          TopButton(icon: AppIcons.list, tooltip: l10n.mapShowAsList, onPressed: (_) => showList()),
      ],
      body: (map) => PageStillContent(
        child: MapWalkClearedMessage(
          child: MapStage(
            map: map,
            openAt: widget.openAt,
            onPlaySong: widget.onPlaySong,
            onPlayKind: widget.onPlayKind,
            onShowKindList: widget.onShowKindList,
            onShowNotYet: widget.onShowNotYet,
            onChooseFromList: widget.onChooseFromList,
            hasListButton: widget.onShowList != null,
            isDrawing: _isDrawing,
            onStopDrawing: () => _setDrawing(false),
          ),
        ),
      ),
    );
  }
}
