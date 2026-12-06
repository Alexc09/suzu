# Backup format

Settings › Backup saves the user's own data (not the music files) in a folder they pick. This
file describes the backup file so other tools, and later versions of the app, can read it.
Code: `lib/data/backup/` (format: `backup_codec.dart`, zip: `backup_zip.dart`).

## The file
- Name: `backup-YYYY-MM-DD-HHMM.zip` in the phone's local time, for example
  `backup-2026-12-06-0930.zip`. When that name is already in the folder, `-2`, `-3` … is added
  (`backup-2026-12-06-0930-2.zip`), so a backup never replaces another file.
- A zip file holding one entry, `backup.json` (UTF-8 JSON).
- The folder keeps the newest `backup.keepCount` (tuning.json, 10) files with such names. The app
  deletes only files named like this, never anything else in the folder.

## `backup.json`
```json
{
  "format": "dev.musicplayer.music_player-backup",
  "version": 1,
  "createdAt": "2026-12-06T08:30:00.000Z",
  "appVersion": "1.0.0 (1)",
  "songs": [
    {"path": "/storage/emulated/0/Music/Pop/one.mp3", "relativePath": "Music/Pop/",
     "fileName": "one.mp3", "title": "One", "artist": "Someone", "album": "First",
     "durationMs": 200000}
  ],
  "playlists": [{"name": "Road trip", "createdAt": "…", "updatedAt": "…", "songs": [0, 0]}],
  "favourites": [{"song": 0, "addedAt": "…"}],
  "ratings": [{"song": 0, "stars": 4, "ratedAt": "…"}],
  "playEvents": [{"song": 0, "startedAt": "…", "playedMs": 180000, "outcome": "completed",
                  "playKey": "…"}],
  "labelFixes": [{"song": 0, "field": "style", "action": "remove", "value": "Pop---K-pop",
                  "createdAt": "…"}],
  "tagFamilyFixes": [{"family": "instrument", "action": "hide", "value": "violin",
                      "createdAt": "…"}],
  "pinnedLabels": [{"kind": "style", "label": "Rock"}],
  "settings": {"themeMode": "dark", "lyrics.onlineLookup": true}
}
```
- `format` marks the file as this app's backup. A file without it is "not a backup from this app".
- `version` is 1. A file with a higher version is refused ("from a newer version of the app").
- Times are ISO 8601 in UTC.
- `songs` lists each song something refers to, once. Other entries name a song by its place in
  this list (`"song": 0`). A song is never named by database id, because ids differ per phone.
- `playlists[].songs` is the playlist in order; a song may appear more than once.
- `playEvents[].outcome` is `completed` or `skipped`; `playKey` is missing for plays saved before
  the playback service gave keys.
- Fixes: `field` is one of `style`, `language`, `vocals`, `mood`, `bpm`, `key`; `family` is
  `sound` or `instrument`; `action` is `remove`, `set`, `clear` or `hide`. `song` is missing for
  library-wide fixes ("Hide this label"); `value` is missing only for `clear`.
- `pinnedLabels` is in the user's order; `kind` is `style`, `language`, `sound` or `instrument`.
- `settings` is the app's settings file (`settings.json`) without the keys kept per phone (below).
  New settings are included automatically.

## Growing the format
- New data goes in new optional keys; `version` stays 1. A key that is missing means "this backup
  says nothing about it": a restore leaves that part of the app as it is.
- An entry with a value this version does not know (a new fix field, say) is skipped; the rest of
  the backup still restores.
- Only a change that older apps would misread gets a new `version`.

## Settings kept per phone
These keys are never saved in a backup, and a restore never replaces them:
- `backup.*`: the backup folder (its access grant works only on the phone that picked it),
  automatic backup on or off, how often, and when the last backup was made or failed.
- `onboardingFinished`: whether this phone finished the first-start screens.
- `batteryHelper.pickedMaker`: the phone brand picked in the Battery helper.
- `home.mixesShownByDay`: which Home mixes this phone showed lately (it depends on this phone's
  analysis).

The list lives in `lib/features/settings/backup/per_phone_settings.dart`.

## Restoring
- Nothing changes until the user confirms "Restore this backup?". The app first makes a backup of
  how things are now: kept in memory for "Undo restore", and also saved in the backup folder when
  one is picked.
- Playlists, favourites, ratings, tag fixes, pinned labels and settings are replaced in one
  database transaction. Plays are added to the history: a play whose `playKey` is already saved
  (or, without a key, a play of the same song at the same start time) is not added again.
- Songs are found on this phone by full path; else by `relativePath` + `fileName`; else by title
  and artist with a length within `backup.restoreDurationToleranceSeconds` (tuning.json, 2 s).
  Names compare without case or accents. When a step finds several songs, the one whose file is
  present wins if there is exactly one; otherwise the next step is tried. Entries whose song is
  not found are left out and listed in "Backup restored".
- A file that is not a zip, has no `backup.json`, or has another `format` is "not a backup from
  this app"; a cut-short zip, bad JSON or a broken entry is "damaged". In both cases nothing is
  changed. A `backup.json` over `backup.maxBackupMegabytes` (64) is refused as damaged.
