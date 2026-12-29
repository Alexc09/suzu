# Backup format

Settings › Backup saves the user's own data in a folder they pick, and the music files too when the
user asks for that ([Full backups](#full-backups); all other backups have no music in them). This
file describes the backup file so other tools, and later versions of the app, can read it.
Code: `lib/data/backup/` (format: `backup_codec.dart`; zip: written in
`backup_file_writer.dart`, read in `backup_zip.dart`).

## The file
- Name: `backup-YYYY-MM-DD-HHMM.zip` in the phone's local time, for example
  `backup-2026-12-06-0930.zip`. When that name is already in the folder, `-2`, `-3` … is added
  (`backup-2026-12-06-0930-2.zip`), so a backup never replaces another file.
- A zip file holding `backup.json` (UTF-8 JSON) and, when songs are analysed, their AI results in
  `analysis.json` and `embeddings.bin` (AI results, below) and their chords in `chords.json`
  (Chords, below). Apps from before 2026-12-08 read only `backup.json`; an app that does not know
  one of the other files leaves it out.
- In the zip, the JSON files are compressed and have their sizes after the data (a data descriptor,
  general purpose flag bit 3); `embeddings.bin` is stored as it is, with its size before the data.
  In files from versions up to 1.3.0 every size comes before the data. The app reads both.
- The folder keeps the newest `backup.keepCount` (tuning.json, 10) files with such names. The app
  deletes only files named like this, never anything else in the folder, and only after a normal
  backup: the copy saved just before a restore deletes nothing. A backup that could not be written
  to its end is deleted.
- No file is written when it would hold nothing of the user's: no playlists, smart playlists,
  favourites, ratings, notes, plays, tag fixes, pinned labels, chord picks, own sounds, AI results or
  chords (settings and sound settings alone don't count). Nor when it would hold the same as the
  last backup the app saved (same files in the zip, `createdAt`, `appVersion` and the outputs'
  `lastConnectedMs` aside) and that
  file is still in the folder. Both count as a backup made for the automatic schedule. The copy
  before a restore follows the same two rules: Undo restore works from memory, and the last backup
  is then that copy.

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
  "notes": [{"song": 0, "words": "By the sea.", "writtenAt": "…"}],
  "playEvents": [{"song": 0, "startedAt": "…", "playedMs": 180000, "outcome": "completed",
                  "playKey": "…"}],
  "labelFixes": [{"song": 0, "field": "style", "action": "remove", "value": "Pop---K-pop",
                  "createdAt": "…"}],
  "tagFamilyFixes": [{"family": "instrument", "action": "hide", "value": "violin",
                      "createdAt": "…"}],
  "pinnedLabels": [{"kind": "style", "label": "Rock"}],
  "smartPlaylists": [{"name": "Quiet focus", "createdAt": "…", "updatedAt": "…",
                      "rules": [{"field": "vocals", "op": "is", "values": ["no"]},
                                {"field": "bpm", "op": "below", "number": 110}]}],
  "chordPicks": [{"song": 0, "model": "detailed"}],
  "lyricShifts": [{"song": 0, "times": "9f2c…", "ms": 10000}],
  "ownProgressions": [{"id": "own-1", "name": "Rainy day", "steps": ["1*", "b7*", "4m"], "createdAt": "…"}],
  "settings": {"themeMode": "dark", "lyrics.onlineLookup": true},
  "soundSettings": {"version": 1, "outputs": [{"id": "bt:Test Buds", "name": "Test Buds",
                    "kind": "BLUETOOTH", "isNew": false, "lastConnectedMs": 1765000000000,
                    "sound": {"isEqOn": true, "preset": "bass", "bassDb": 4.5, "…": "…"}}]}
}
```
- `format` marks the file as this app's backup. A file without it is "not a backup from this app".
- `version` is 1. A file with a higher version is refused ("from a newer version of the app").
- Times are ISO 8601 in UTC.
- `songs` lists each song something refers to, once. Other entries name a song by its place in
  this list (`"song": 0`). A song is never named by database id, because ids differ per phone.
- `playlists[].songs` is the playlist in order; a song may appear more than once.
- `playlists[].sort` and `smartPlaylists[].sort` (optional, added 2026-12-07): how the playlist's page
  is sorted, `{"by": "year", "descending": true}`. `by` is `myOrder` (only `playlists`), `title`,
  `artist`, `album`, `dateAdded`, `year` or `length`. Missing or unknown: no sort was picked, so the
  page starts in the playlist's own order, or by title for a smart playlist.
- `playEvents[].outcome` is `completed` or `skipped`; `playKey` is missing for plays saved before
  the playback service gave keys.
- Fixes: `field` is one of `style`, `language`, `vocals`, `bpm`, `key`, `longFile` (the answer to
  "Mix or one piece?": action `set`, value `mix` or `onePiece`; an older app skips it); `family` is
  `mood` or `instrument`; `action` is `remove`, `set`, `clear` or `hide`. `song` is missing for
  library-wide fixes ("Hide this label"); `value` is missing only for `clear`.
  A mood `clear` may have the value `firstFour` (relaxed, happy, sad, aggressive) or
  `partyAndAcoustic`: it then clears only those moods.
- `pinnedLabels` is in the user's order; `kind` is `style`, `language`, `mood` or `instrument`.
- `smartPlaylists` (optional, added with smart playlists) holds each smart playlist's name, times
  and rules, in creation order, but no songs: its songs are worked out from the rules on the phone
  that restores it. A rule is `field` + `op` and either `values` (any of them matches; with
  `"all": true`, on `mood` rules only, all of them must), `number`,
  or `from` and `to` (both included) for `between`. Fields and their operators: `style`, `mood`,
  `energy`, `language`, `key`, `artist`, `album`, `progression` (`is`, `isNot`); `instrument` (`has`,
  `hasNo`); `folder` (`isIn`, `isNotIn`); `vocals`, `liked`, `rating` (`is`, one value); `bpm`
  (`below`, `orMore`, `between`); `year` (`before`, `from`, `between`); `plays` (`moreThan`,
  `fewerThan`); `length`, in seconds (`longerThan`, `shorterThan`, `between`; an app before 1.4.0 does
  not know it and drops it). Values never name a song: styles are full labels (`Classical---Baroque`) or a
  whole family (`Electronic---`), languages
  codes (`ja`), instruments their names (`violin`), moods `relaxed`, `happy`, `sad`,
  `aggressive`, `party`, `acoustic`, energy `calm`, `steady`, `energetic`, keys like `C major`,
  chord progressions the ids in `assets/config/chord_progressions.json` (`axis`; an unknown one is kept
  and matches no song), folders a
  song's `relativePath` (`Music/K-Pop/`), `vocals` and `liked` `yes` or `no`, `rating` one of
  `fiveStars`, `fourOrMore`, `threeOrMore`, `twoOrMore`, `rated`, `notRated`. A rule this version
  does not know is dropped; a smart playlist left with no rule is skipped. The same rule JSON is
  stored in the app's database (`smart_playlists.rules_json`, inside `{"version": 1, "rules": […]}`).
- Backups made before 2026-12-07 have a `sound` kind (`party`, `acoustic`, `electronic`) in fixes,
  pins and rules, and `mood` as a fix `field` (one mood per song). They still restore: Party and
  Acoustic become moods, a one-mood fix replaces only the first four moods, a rule on Electronic
  becomes the Electronic style family ("party or electronic" becomes the mood Party only), and Electronic pins and fixes are left out.
- `chordPicks` (optional, added 2026-12-09): the songs for which the user picked Fast (`fast`) or
  Detailed (`detailed`) chords; every other song follows the setting `chords.model`. A damaged or
  unknown pick is skipped, and a pick whose song is not on the phone is not listed as missing.
- `lyricShifts` (optional, added 2026-12-27): how many milliseconds Trim song cut off a song's start,
  for the timed lyrics with these line times (`times`, a SHA-256 hash). Missing when there are none. It
  is a fact about the file: a restore adds it only to a song that has no shift yet and whose length is
  within 2 s of the backup's, never replaces the phone's own, and Undo restore leaves it. A damaged one
  is skipped.
- `notes` (optional, added 2026-12-28): the user's notes on songs, at most one per song. A new backup
  always has the list, empty when there are none, and a restore replaces the phone's notes with it;
  without the key the phone keeps its own. A note without words is skipped.
- `ownProgressions` (optional, added 2026-12-23): the chord progressions the user made, each with `id`
  (begins with `own-`; `progression` rules hold it), `name`, `createdAt` and 3 to 8 `steps`: `1` to `7` on
  the major scale, after `b` or `#` when flat or sharp, then nothing for major, `m` for minor or `*` for
  either. They replace the ones on the phone; without the key the phone keeps its own. An entry that can't be
  read is skipped.
- `settings` is the app's settings file (`settings.json`) without the keys kept per phone (below).
  New settings are included automatically. Settings the app no longer has (`nowPlaying.style`,
  `colourSource`; `retiredSettingsKeys`) are left out of a restore.
- `settings["effects.ownSounds"]` (added 2026-12-20): "Your sounds" of "EQ & FX", the last used first.
  A new backup always has the list, empty when there are no sounds, and a restore replaces the phone's
  sounds with it. When it is missing or not a list (a backup from before Your sounds), the phone keeps
  its own, and the app shows no "Your sounds" row for that backup. Code: `own_sounds_codec.dart`.
  ```json
  {"version": 1, "id": "own-1766223000000000", "name": "Gym",
   "effects": {"reverb": 40, "compressor": 60}, "room": "stage",
   "settings": {"compressorRatio": 8.0}, "speed": 1.2, "pitchFollowsSpeed": true}
  ```
  `effects` has the amount of each effect that is on, and `settings` the knobs that are not standard.
  `room` is there with a reverb; `speed`, `pitchSemitones` and `pitchFollowsSpeed` only when the sound
  sets them. The equalizer is no part of a sound. A broken entry, or one with a part or a `version`
  this app does not know, never stops a restore: it is not shown or counted, and is kept and saved
  again as it is. When the sound in use is such a one, what plays stays, without a name.
- `settings["musicMap.parts"]` (added 2026-12-24): the styles that have a neighbourhood of their
  own on the music map, by their full label: `["Pop---J-pop", "Rock---Indie Rock"]`. What is not a
  style of a known genre is ignored. A restore replaces them; a backup without the key clears them, and the map chooses afresh.
- `settings["musicMap.seenParts"]` (added 2026-12-24): the styles whose own neighbourhood on the
  music map the user was told of, by name, also those that have none now. The map tells only of the
  others ("New in your town"). A restore replaces them. A backup without the key clears them: the
  next opening then takes the whole town as known and tells nothing.
- `settings["desk.scene"]`, `settings["desk.dimAtNight"]`, `settings["desk.hintSeen"]`: Suzu on your desk.
  `desk.scene` is the scene shown last: `record`, `cassette`, `radio`, `computer`, `neon` or `calm`. A missing
  or unknown one shows `record`. `desk.dimAtNight` (`true` or `false`, missing means `true`) is the switch "Dim
  at night". `desk.hintSeen` (`true` or `false`, missing means `false`) says that the scene was changed
  once, so the swipe hint is no longer needed.
- `soundSettings` (optional, added after the first release of the format) is the sound engine's
  own file, `sound_settings.json`, as the playback service keeps it: each output's equalizer,
  AutoEq model, preamp, loudness levelling and "Soften loud parts" (`isSofteningOn`; missing means
  off) for Phone speaker, Wired, USB, and each Bluetooth or other device by name. Its format is Kotlin's `SoundSettingsCodec`
  (`android/.../sound/SoundSettingsCodec.kt`), with its own `version` (1). A restore replaces
  every output's settings with it, through the sound bridge (`SoundHostApi.importSoundSettings`),
  and the output playing now changes at once. Settings the sound engine can't read (no `outputs`
  list, or a newer `version`) stop the restore before anything else changes. Backups made before
  this key existed leave the sound as it is.

## AI results
Added 2026-12-08, so a new phone or a reinstall need not analyse every song again. Code:
`backup_analysis_codec.dart`.
```json
{
  "version": 1,
  "model": "discogs-effnet-bsdynamic-1",
  "songs": [
    {"song": {"path": "…", "relativePath": "Music/Pop/", "fileName": "one.mp3", "title": "One",
              "artist": "Someone", "album": "First", "durationMs": 200000},
     "source": "phone", "style1": "Pop---K-pop", "style1Score": 0.52, "hasVocals": true,
     "voiceProbability": 0.93, "languageCode": "ko", "languageVersion": 1, "bpm": 128.0,
     "tempoKeyVersion": 1, "loudnessLufs": -9.1, "loudnessVersion": 1, "…": "…",
     "analysedAt": "2026-12-06T08:30:00.000Z"}
  ]
}
```
- `analysis.json` has every column of the `song_analysis` table under its own name, but the song id
  and the embedding. Values are exact, not rounded; an empty column is left out.
- `embeddings.bin` holds the embeddings in the same order as `songs`: 1,280 little-endian float32
  values (5,120 bytes) a song, nothing in between. It is stored in the zip without compression.
- Each entry has its own song key and is not in `backup.json`'s `songs`, so a song with only AI
  results never counts as "not on this phone".
- Only songs whose files are on the phone are saved. Results with a broken value are left out.
- `model` names the tagging model. Results of another model, or a newer `version`, are left out.
- A restore only fills gaps: a song that has results keeps them. Songs are found as below, but the
  length must fit (`backup.restoreDurationToleranceSeconds`) also when the path or file name is the
  same: a trimmed or replaced file is analysed afresh. When two entries are found as one song, the
  surer match wins (path, then folder and file name, then title).
- The player's own copy of the loudness is filled in too. Undo restore keeps the added results.
- A damaged or too large part (`backup.maxAnalysisMegabytes`, 128, for both files unpacked) is left
  out and the rest of the backup restores. One broken song is skipped. A new backup stops adding
  songs at the same limit.

## Chords
Added 2026-12-09: the chords worked out by either model. Code: `backup_chords_codec.dart`.
```json
{
  "version": 1,
  "songs": [
    {"song": {"path": "…", "relativePath": "Music/Pop/", "fileName": "one.mp3", "title": "One",
              "artist": "Someone", "album": "First", "durationMs": 200000},
     "results": [
       {"model": "detailed", "modelVersion": 1, "songDurationMs": 200000,
        "analysedAt": "2026-12-09T08:30:00.000Z",
        "chords": {"key": 7, "minor": false, "beats": [0, 500, 1000, 1500],
                   "chords": [[0, 1000, 0, "", 4], [1000, 1500, 9, "m7", null],
                              [1500, 2000, null, "", null]]}}
     ]}
  ]
}
```
- `results` has at most one entry for each `model` (`fast`, `detailed`). `songDurationMs` is the
  song's length when it was analysed.
- `chords` is the text saved in the app's database (`song_chord_results.chords_json`). Times are in
  milliseconds, notes 0 (C) to 11 (B). A chord is `[start, end, root, kind, bass]`: root null = no
  chord, bass null = the root. The kinds are `chordQualityNames` in `chord_quality.dart`; `""` is
  major. `key` is null when it is not known.
- Saved are the chords the app would show: of this version of the model, for a song that is on the
  phone and as long as it was then.
- A restore only fills gaps, for each model on its own, and finds songs as for the AI results. Chords
  the app no longer shows (older model, other length) count as a gap. Undo restore keeps the added
  chords; it puts back the picks, which are in `backup.json`.
- A damaged result is skipped, and so is one that can't be: a kind or note that does not exist, a
  time below 0 or over a day, no chord before the end of the song. The same for another
  `modelVersion`. A file that is no JSON, of a newer `version` or too large
  (`backup.maxChordsMegabytes`, 64) is left out whole. The rest of the backup always restores.

## Full backups
A full backup is a usual backup with the user's songs in it. Only "Back up now" makes one, when the
user has switched the songs on. Automatic backups and the copy before a restore never have songs.

### The file
- Name: `full-backup-YYYY-MM-DD-HHMM.zip` in the phone's local time, then `-2`, `-3` … when the name is
  taken. The app never deletes a finished one, and it does not count for `backup.keepCount`.
- In the zip, in this order:
  1. `backup.json` and, when there are any, `analysis.json`, `embeddings.bin` and `chords.json`: the same
     files as in a usual backup, described in the other sections. `version` in `backup.json` stays 1.
  2. The songs, below `music/`, each followed by its lyrics file when there is one.
  3. `music.json`, the list of the songs. A zip without it is not a full backup.
- Songs are not made smaller: they are written with the deflate method at level 0. Sizes and checksums
  come after the data (a data descriptor, general purpose flag bit 3), so read them from the
  list at the end of the zip. A large file has Zip64 fields.

### Names in `music/`
- `music/` + the song's folders on the phone or card + its file name:
  `/storage/emulated/0/Music/Pop/one.mp3` is `music/Music/Pop/one.mp3`. A song in no folder is
  `music/one.mp3`.
- Songs that would get the same name, compared without letter case, go below `music (2)/`, `music (3)/`
  and so on: one on the phone and one on an SD card, for example. A song in the phone's own storage goes first.
- Control characters, `\` and halves of a surrogate pair become `_`. So does each dot of a folder named
  `.` or `..`. A name over 255 bytes of UTF-8 is cut before its ending. With more than 30 folders only the
  first 30 are kept. `path` in `music.json` always has the unchanged path.

### `music.json`
```json
{
  "version": 1,
  "songs": [
    {"entry": "music/Music/Pop/one.mp3", "path": "/storage/emulated/0/Music/Pop/one.mp3",
     "relativePath": "Music/Pop/", "fileName": "one.mp3", "sizeBytes": 5242880, "crc32": 305419896}
  ],
  "leftOut": [
    {"path": "/storage/emulated/0/Music/Pop/two.mp3", "title": "Two", "reason": "unreadable"}
  ]
}
```
- `version`: 1. The app refuses a higher one as made by a newer version. `version` and `songs` are
  required.
- `songs`: the songs that are whole in the zip. Every field is required.
  - `entry`: the name in the zip.
  - `path`: the full path on the phone that made the backup. It is the same text as `path` in `songs` of
    `backup.json`, so it says which song of the playlists this file is. Never write to this path.
  - `relativePath`: the folders, with `/` at the end; empty for a song in no folder.
  - `fileName`: the file's name. `entry` is always the top folder + `/` + `relativePath` + `fileName`.
  - `sizeBytes` and `crc32`: the size and the CRC-32 of the song, as whole numbers (the checksum is not
    hexadecimal).
  - `lyrics`: only there when the song has a lyrics file, a `.lrc` file with the song's name in the song's folder:
    `{"entry": "music/Music/Pop/one.lrc", "sizeBytes": 2048, "crc32": 12345}`. The file is copied unchanged and has
    at most 512 KB. Two songs can name the same file (`one.mp3` and `one.flac` in one folder). Take its name from
    `entry`, as it can be below another top folder than the song. When this part is wrong, only the lyrics are
    left out, not the song.
  - `kind`: not written by version 1. An entry that has it is something other than a song: skip it.
- `leftOut`: songs that are not in the backup, with `path`, `title` and `reason`. `unreadable` is the only
  reason so far: the file could not be read, it changed while it was read, or it is none that a restore takes
  (its ending is none of a song, or its first bytes are clearly those of something else).
- Skip keys you don't know.

### Reading one
- Take only the songs that `songs` lists. When the reading of a song breaks off, a cut file stays in the zip:
  it is not in `songs`, but its path is in `leftOut`.
- Compare the size and the checksum of what you unpack with `music.json`.
- Treat the names as a stranger's. The app does not restore an entry whose name has an empty part, `.`, `..`,
  `\`, a control character, a part over 255 bytes or more than 32 parts, whose top folder is not `music`
  or `music (2)` and so on, that doesn't fit its `relativePath` and `fileName`, or that is there twice
  without letter case. It doesn't restore files that are not songs either.
- Limits of the app (`backup.maxFullBackup…` in tuning.json): 200,000 files in the zip, 64 MB for the
  zip's list of files, 64 MB for `music.json`, and 200,000 entries of `songs` and `leftOut` together. The limits of
  the other files are the same as in a usual backup. The size of the whole zip has no limit.

### Names and lyrics files on Android
- Android decides the endings of new sound files. A song called `one.mp4` becomes `one.mp4.m4a`, as `.mp4` is a
  video to Android. The app knows such a song again when the same backup is restored once more.
- Lyrics files are put back on Android 11 and newer, beside their song and with its new name, only in the folders
  Music and Download (also Movies and Documents): Android refuses them in the others. A lyrics file that is there
  already stays as it is.
- Android takes the place out of the copy of an M4A file that has one (it writes blanks there), as the app doesn't
  ask for the permission to read places. The sound is the same.

### In versions that don't know full backups
Up to version 1.6.0 the app doesn't look at `music/` and `music.json`. It refuses a backup file over 256 MB as
"not a backup from this app"; from a smaller full backup it restores everything but the songs. To use
a larger one there, make a zip of only `backup.json`, `analysis.json`, `embeddings.bin` and `chords.json`, and
unzip the songs into the phone's Music folder first.

## Growing the format
- New data goes in new optional keys; `version` stays 1. A key that is missing means "this backup
  says nothing about it": a restore leaves that part of the app as it is.
- An entry with a value this version does not know (a new fix field, say) is skipped; the rest of
  the backup still restores.
- Only a change that older apps would misread gets a new `version`.

## Settings kept per phone
These keys are never saved in a backup, and a restore never replaces them:
- `backup.*`: the backup folder (its access grant works only on the phone that picked it),
  automatic backup on or off, how often, when the last backup was made, failed or was not needed,
  and the name and fingerprint (SHA-256) of the last backup file the app saved.
- `onboardingFinished`: whether this phone finished the first-start screens.
- `batteryHelper.pickedMaker`: the phone brand picked in the Battery helper.
- `library.deleteWithoutAsking`: Delete without asking (it works on top of this phone's Android
  permission, and a restore must never make deletes silent).
- `home.mixesShownByDay`: which Home mixes this phone showed lately (it depends on this phone's
  analysis).
- `player.session`: "Playing from", shuffle and "Added by you" of the queue in this phone's
  player.
- `export.folder`: the folder playlists are exported to (its access grant works only on the
  phone that picked it).
- `musicFolders.unticked`: the music folders the user unticked (folders differ per phone).
- `musicPlaces.added`: the folders added to "Places to look for music" (paths differ per phone).
- `musicPlaces.removed`: Music or Download, when the user removed them from those places.
- `trimSong.unfinished`: trims that the end of the app cut short (path and new length of the file).

The list lives in `lib/features/settings/backup/per_phone_settings.dart`.

## Restoring
- Nothing changes until the user confirms "Restore this backup?". The app first makes a backup of
  how things are now: kept in memory for "Undo restore", and also saved in the backup folder when
  one is picked.
- Sound settings are replaced first (see `soundSettings`). Then playlists, smart playlists, favourites,
  ratings, notes, tag fixes, pinned labels, chord picks and settings are replaced in one database transaction. Plays are added to the history: a play whose `playKey` is already saved
  (or, without a key, a play of the same song at the same start time) is not added again.
- Songs are found on this phone by full path; else by `relativePath` + `fileName`; else by title
  and artist with a length within `backup.restoreDurationToleranceSeconds` (tuning.json, 2 s).
  Names compare without case or accents. When a step finds several songs, the one whose file is
  present wins if there is exactly one; otherwise the next step is tried. All steps are tried for
  songs that are present first, and only then for rows of missing files (a moved file leaves such a
  row at its old path). Undo restore does not look for songs again: it puts the same rows back. Entries whose song is
  not found are left out and listed in "Backup restored".
- A file that is not a zip, has no `backup.json`, or has another `format` is "not a backup from
  this app"; a cut-short zip, bad JSON or a broken entry is "damaged". In both cases nothing is
  changed. A `backup.json` over `backup.maxBackupMegabytes` (64) is refused as damaged, and so is a
  backup that holds a symbolic link, which the app never writes.

## Results from the computer
Suzu's computer program makes a file with only song analysis and chords:
`suzu-results-YYYY-MM-DD-HHMM.zip`. It has this same format, but its `backup.json` has none of the
user's keys (`playlists` to `soundSettings`), not even as empty lists.
- The app knows it by that, not by its name (`BackupDocument.holdsOnlyResults`), and asks "Add results
  from your computer?".
- Add gives results only to songs on the phone that have none, and chords only to songs without usable
  chords of that model. Nothing is replaced, so no copy is saved first and there is no Undo; the copy
  and the Undo of an earlier restore stay as they are (`BackupService.addResults`).
- The message at the end counts the songs that got something. When a part can't be saved, nothing is.

## Tag backups
Before the tag editor changes any song file, it saves the old tags of every song about to
change in the same backup folder. Code: `lib/data/backup/tag_backup_file.dart`; the save steps
are in `lib/features/tag_editor/tag_save_service.dart`.
- Name: `tags-YYYY-MM-DD-HHMM.zip` in the phone's local time, with `-2`, `-3` … added when the
  name is taken. These files are never deleted by the app (the backup clean-up deletes only
  `backup-….zip` files).
- A zip file holding `tags.json` (UTF-8 JSON) and, for songs that had covers, one
  `covers/N.jpg|png|…` entry per different picture (songs of one album share one entry). If
  this file can't be written (no folder chosen, folder gone, storage full), no song file is
  changed.
- Undo writes the old values back the same way, so it makes its own `tags-….zip` first.

```json
{
  "format": "dev.musicplayer.music_player-tags",
  "version": 1,
  "createdAt": "2026-12-06T08:30:00.000Z",
  "songs": [
    {"mediaStoreId": 1234, "path": "/storage/emulated/0/Music/Pop/one.mp3",
     "tags": {"TITLE": ["One"], "ARTIST": ["Someone", "Someone else"], "DATE": ["2016-05-01"]}}
  ]
}
```
- `format` marks the file; `version` grows only when an older reader would get it wrong. New
  keys are optional and an older reader ignores them.
- `songs[].tags`: the song's editable tags as read from its file before the edit: `TITLE`,
  `ARTIST`, `ALBUM`, `ALBUMARTIST`, `GENRE`, `DATE` and `TRACKNUMBER` (TagLib names), each with
  every value the file held. A missing name means the file had no such tag. When a file's tags
  could not be read, the song is not in the backup, because it is not changed.
- `songs[].pictures` (optional): each picture the file held, in file order:
  `{"file": "covers/1.jpg", "mimeType": "image/jpeg", "pictureType": "Front Cover",
  "description": ""}`, the bytes being the zip entry `file`. Read by `decodeTagBackupZip`; a
  backup without this key, or whose entry is missing, still loads (tags only).
- `mediaStoreId` and `path` say which file it was when the backup was made. There is no restore
  screen for this file yet: it is there so the old tags are never lost.
