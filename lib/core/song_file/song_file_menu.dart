import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_icons.dart';
import '../widgets/app_menu.dart';
import 'song_file_seam.dart';

/// What "Save as a song file…" in a song's ⋮ does. Null, the default, hides it. The app fills this
/// in (`lib/app/wiring/song_file_menu_wiring.dart`).
final songFileMenuProvider = Provider<OpenSongFile?>((ref) => null);

/// "Save as a song file…", after Trim song in the ⋮ of one library song. Null while [open], from
/// [songFileMenuProvider], is null. Does nothing once the widget of [context] is gone.
AppMenuItem? songFileMenuItem(BuildContext context, OpenSongFile? open, int songId) => open == null
    ? null
    : AppMenuItem(
        icon: AppIcons.audioFile,
        label: AppLocalizations.of(context).songFileMenu,
        onSelected: () {
          if (context.mounted) open(context, songId);
        },
      );
