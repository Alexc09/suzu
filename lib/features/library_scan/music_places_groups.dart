import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/settings_group.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/platform/music_folder_rules.dart';

import 'music_folder_label.dart';
import 'music_folder_picker_state.dart';
import 'music_place_changes.dart';

/// How a place reads on screen: `Audio/Old CDs/` gives "Audio › Old CDs".
String musicPlaceName(AppLocalizations l10n, String place) {
  final label = musicFolderLabel(place);
  return [label.topFolder, ...label.subFolders].join(l10n.libraryScanFolderSeparator);
}

/// Settings › Music folders › "Places to look for music" (design M8): Music, Download and every
/// added folder, each with a × and Undo, and "Add a folder" (Android's folder picker). A removed
/// Music or Download gets its own row to add it back, because Android's picker refuses the
/// Download folder (Android 11 and later). A place change scans the library again at once.
class MusicPlacesGroup extends StatelessWidget {
  const MusicPlacesGroup({super.key, required this.loaded});

  final MusicFolderPickerLoaded loaded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final actions = _PlaceActions(context, isFirstStart: false);
    String songs(String place) {
      final count = loaded.songsInPlace(place);
      return count == 0 ? l10n.musicPlacesInternalNone : l10n.musicPlacesInternalSongs(count);
    }

    return SettingsGroup(
      label: l10n.musicPlacesHeader,
      children: [
        for (final place in defaultMusicPlaces)
          if (!loaded.removedDefaults.contains(place))
            OptionRow(
              icon: _defaultPlaceIcon(place),
              title: musicPlaceName(l10n, place),
              subtitle: songs(place),
              trailing: _RemoveButton(place: place, onRemove: () => actions.remove(place)),
            ),
        for (final place in loaded.addedPlaces)
          _AddedPlaceRow(
            place: place,
            icon: AppIcons.folder,
            songCount: loaded.songsInPlace(place),
            onRemove: () => actions.remove(place),
          ),
        OptionRow(
          icon: AppIcons.createNewFolder,
          title: l10n.musicPlacesAdd,
          subtitle: l10n.musicPlacesAddHint,
          isAction: true,
          onTap: actions.add,
        ),
        for (final place in loaded.removedDefaults)
          OptionRow(
            icon: _defaultPlaceIcon(place),
            title: l10n.musicPlacesAddBack(musicPlaceName(l10n, place)),
            subtitle: l10n.musicPlacesAddBackHint,
            isAction: true,
            onTap: () => actions.addBack(place),
          ),
      ],
    );
  }

  static IconData _defaultPlaceIcon(String place) =>
      place == defaultMusicPlaces.first ? AppIcons.folder : AppIcons.download;
}

/// First start › Pick music folders › "Other places" (design M9): the folders the user added,
/// each with a × and Undo, and "Add folder".
class OtherPlacesGroup extends StatelessWidget {
  const OtherPlacesGroup({super.key, required this.loaded});

  final MusicFolderPickerLoaded loaded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final actions = _PlaceActions(context, isFirstStart: true);
    return SettingsGroup(
      label: l10n.musicPlacesOtherHeader,
      children: [
        for (final place in loaded.addedPlaces)
          _AddedPlaceRow(
            place: place,
            icon: AppIcons.sdCard,
            songCount: loaded.songsInPlace(place),
            onRemove: () => actions.remove(place),
          ),
        OptionRow(
          icon: AppIcons.createNewFolder,
          title: l10n.musicPlacesOtherAdd,
          subtitle: l10n.musicPlacesAddHint,
          isAction: true,
          onTap: actions.add,
        ),
      ],
    );
  }
}

class _AddedPlaceRow extends StatelessWidget {
  const _AddedPlaceRow({
    required this.place,
    required this.icon,
    required this.songCount,
    required this.onRemove,
  });

  final String place;
  final IconData icon;
  final int songCount;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OptionRow(
      icon: icon,
      title: musicPlaceName(l10n, place),
      subtitle: songCount == 0 ? l10n.musicPlacesNoneYet : l10n.libraryScanFolderSongs(songCount),
      trailing: _RemoveButton(place: place, onRemove: onRemove),
    );
  }
}

/// The × of a place.
class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.place, required this.onRemove});

  final String place;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      icon: const Icon(AppIcons.close),
      tooltip: l10n.musicPlacesStop(musicPlaceName(l10n, place)),
      onPressed: onRemove,
    );
  }
}

/// What the rows do: pick a folder, remove one, and the snackbars that say so (with Undo). A
/// message outlives the page, so all it needs is read now: the app-wide changes, and the
/// navigator's context, which stays.
class _PlaceActions {
  _PlaceActions(BuildContext context, {required this.isFirstStart})
    : _hostContext = Navigator.of(context).context,
      _changes = ProviderScope.containerOf(context, listen: false).read(musicPlaceChangesProvider);

  final BuildContext _hostContext;
  final MusicPlaceChanges _changes;

  /// At the first start the message says only what was found in the folder.
  final bool isFirstStart;

  Future<void> add() async => _say(await _changes.pick());

  Future<void> addBack(String place) async => _say(await _changes.add(place));

  void _say(PlacePick pick) {
    if (!_hostContext.mounted) return;
    final l10n = AppLocalizations.of(_hostContext);
    switch (pick.outcome) {
      case PlacePickOutcome.cancelled:
        return;
      case PlacePickOutcome.notSupported:
        _sayPickAgain(l10n.musicPlacesNotSupported);
      case PlacePickOutcome.alreadyListed:
        _sayPickAgain(l10n.musicPlacesAlready(musicPlaceName(l10n, pick.place!)));
      case PlacePickOutcome.added:
        final place = pick.place!;
        final name = musicPlaceName(l10n, place);
        showAppSnackBar(
          _hostContext,
          message: isFirstStart
              ? l10n.musicPlacesAddedSnackFirstStart(name, pick.songCount)
              : l10n.musicPlacesAddedSnack(name, pick.songCount),
          onUndo: () => _changes.remove(place),
        );
    }
  }

  void _sayPickAgain(String message) => showAppSnackBar(
    _hostContext,
    message: message,
    actionLabel: AppLocalizations.of(_hostContext).musicPlacesPickAgain,
    onUndo: add,
  );

  Future<void> remove(String place) async {
    await _changes.remove(place);
    if (!_hostContext.mounted) return;
    final l10n = AppLocalizations.of(_hostContext);
    showAppSnackBar(
      _hostContext,
      message: l10n.musicPlacesStoppedSnack(musicPlaceName(l10n, place)),
      onUndo: () => _changes.add(place),
    );
  }
}
