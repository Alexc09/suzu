import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/delete/place_undo_card.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/widgets/save_or_tell.dart';
import 'package:music_player/core/widgets/settings_group.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/platform/music_folder_rules.dart';

import '../../core/widgets/double_tap_guard.dart';
import 'add_folder_note_sheet.dart';
import 'music_folder_label.dart';
import 'music_folder_picker_state.dart';
import 'music_place_changes.dart';

/// How a place reads on screen: `Audio/Old CDs/` gives "Audio › Old CDs".
String musicPlaceName(AppLocalizations l10n, String place) {
  final label = musicFolderLabel(place);
  return [label.topFolder, ...label.subFolders].join(l10n.libraryScanFolderSeparator);
}

/// Settings › Music folders › "Places to look for music" (design M8): Music, Download and every
/// added folder, each with a ×, then the dashed "Add a folder" under the card (design 2026-12-21).
/// A removed Music or Download comes back through the sheet that "Add a folder" shows first
/// (Android's picker refuses the Download folder on Android 11 and later); the user dropped the
/// separate "Add Download back" row (2026-12-21). A place change scans the library again at
/// once.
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A removed place's row folds out of the card (design 2026-12-21: 200 ms).
        _Folding(
          child: SettingsGroup(
            label: l10n.musicPlacesHeader,
            bottom: ActionRows.gapToCard,
            children: [
              for (final place in defaultMusicPlaces)
                if (!loaded.removedDefaults.contains(place))
                  OptionRow(
                    icon: defaultPlaceIcon(place),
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
            ],
          ),
        ),
        ActionRows(
          children: [
            ActionRowButton(
              icon: AppIcons.createNewFolder,
              title: l10n.musicPlacesAdd,
              subtitle: l10n.musicPlacesAddHint,
              onTap: () => actions.add(removedDefaults: loaded.removedDefaults),
            ),
          ],
        ),
      ],
    );
  }

  /// Music's folder icon, Download's download icon.
  static IconData defaultPlaceIcon(String place) =>
      place == defaultMusicPlaces.first ? AppIcons.folder : AppIcons.download;
}

/// First start › Pick music folders › "Other places" (design M9): the folders the user added,
/// each with a ×, and under them the dashed "Add folder". The card shows only once a folder was
/// added.
class OtherPlacesGroup extends StatelessWidget {
  const OtherPlacesGroup({super.key, required this.loaded});

  final MusicFolderPickerLoaded loaded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final actions = _PlaceActions(context, isFirstStart: true);
    final hasAdded = loaded.addedPlaces.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasAdded)
          SettingsGroup(
            label: l10n.musicPlacesOtherHeader,
            bottom: ActionRows.gapToCard,
            children: [
              for (final place in loaded.addedPlaces)
                _AddedPlaceRow(
                  place: place,
                  icon: AppIcons.sdCard,
                  songCount: loaded.songsInPlace(place),
                  onRemove: () => actions.remove(place),
                ),
            ],
          ),
        ActionRows(
          top: hasAdded ? 0 : AppSpacing.sm,
          children: [
            ActionRowButton(
              icon: AppIcons.createNewFolder,
              title: l10n.musicPlacesOtherAdd,
              subtitle: l10n.musicPlacesAddHint,
              onTap: actions.add,
            ),
          ],
        ),
      ],
    );
  }
}

/// The card shrinks to fit when a row leaves it; under reduced motion it changes at once.
class _Folding extends StatelessWidget {
  const _Folding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // A zero-length AnimatedSize re-dirties its own layout, so reduced motion skips it.
    if (AppMotion.isReduced(context)) return child;
    return AnimatedSize(
      duration: AppMotion.placeFold,
      curve: AppMotion.standard.curve,
      alignment: Alignment.topCenter,
      child: child,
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

/// What the rows do: pick a folder, remove one, and the messages that say so (with Undo). A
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

  /// Opens Android's folder picker. While Music or Download is among [removedDefaults], a sheet
  /// first offers them back (the only way back, user 2026-12-21).
  Future<void> add({List<String> removedDefaults = const []}) async {
    if (removedDefaults.isNotEmpty) {
      final l10n = AppLocalizations.of(_hostContext);
      final isMusicOff = removedDefaults.any((place) => isSamePlace(place, defaultMusicPlaces[0]));
      final isDownloadOff = removedDefaults.any(
        (place) => isSamePlace(place, defaultMusicPlaces[1]),
      );
      final choice = await showAddFolderNoteSheet(
        _hostContext,
        line: isMusicOff && isDownloadOff
            ? l10n.musicPlacesBothOff
            : isMusicOff
            ? l10n.musicPlacesMusicOffLine
            : l10n.musicPlacesDownloadOff,
        removed: [
          for (final place in removedDefaults) (place: place, name: musicPlaceName(l10n, place)),
        ],
      );
      if (choice == null) return;
      final place = choice.place;
      if (place != null) return addBack(place);
    }
    await _sayOf(_changes.pick);
  }

  Future<void> addBack(String place) => _sayOf(() => _changes.add(place));

  Future<void> _sayOf(Future<PlacePick> Function() change) async {
    if (!_hostContext.mounted) return;
    final pick = await saveOrTell(_hostContext, change);
    if (pick != null) _say(pick);
  }

  void _say(PlacePick pick) {
    if (!_hostContext.mounted) return;
    final l10n = AppLocalizations.of(_hostContext);
    switch (pick.outcome) {
      case PlacePickOutcome.cancelled:
        return;
      case PlacePickOutcome.notSupported:
        _sayPickAgain(l10n.musicPlacesNotSupported);
      case PlacePickOutcome.alreadyListed:
        _sayPickAgain(l10n.musicPlacesAlready(musicPlaceName(l10n, pick.place!), pick.songCount));
      case PlacePickOutcome.broughtBack:
        showAppSnackBar(
          _hostContext,
          message: l10n.musicPlacesBackSnack(musicPlaceName(l10n, pick.place!)),
        );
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

    action: (label: AppLocalizations.of(_hostContext).musicPlacesPickAgain, onPressed: add),
  );

  /// Stops looking in [place], with the Undo card that fills up (design 2026-12-21).
  Future<void> remove(String place) async {
    DoubleTapGuard.ignoreSecondTap(_hostContext);
    final undo = await saveOrTell(_hostContext, () => _changes.removeWithUndo(place));
    if (undo == null || !_hostContext.mounted) return;
    final l10n = AppLocalizations.of(_hostContext);
    final name = musicPlaceName(l10n, place);
    final message = l10n.musicPlacesStoppedSnack(name);
    final isDefault = defaultMusicPlaces.any((entry) => isSamePlace(entry, place));
    showIconUndoCard(
      _hostContext,
      icon: isDefault ? MusicPlacesGroup.defaultPlaceIcon(place) : AppIcons.folder,
      message: spanWithBoldName(message, name),
      spoken: l10n.musicPlacesStoppedAnnounce(name),
      undoLabel: l10n.musicPlacesUndoLabel(name),
      onUndo: undo,
    );
  }
}
