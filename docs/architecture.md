# Architecture

A free, offline Android music player in Flutter. Playback and the music library live in our own Kotlin code on Media3; the screens are Flutter. This file is the contract between the parts, so they can be built in parallel. Change it before you change a contract.

## Why our own Kotlin playback code
- Android 17 blocks background audio that is not started from a media foreground service. Google says apps on Media3's `MediaSessionService` are not likely to be affected.
- The common Flutter plugin `audio_service` still uses the older `MediaBrowserService` (its "use media3" issue has been open since 2022).
- Later milestones need Media3 anyway: our own `AudioProcessor`s for the equalizer and loudness levelling, and `MediaLibraryService` for Android Auto.
- So the queue and the player live in a Kotlin `MediaLibraryService` with ExoPlayer. It keeps playing when the Flutter screen is closed. Flutter only sends commands and shows state.

## Layers (Dart, under `lib/`)
| Folder | What it holds | May import |
|---|---|---|
| `lib/core/` | theme and design tokens, shared widgets, small utils, `Clock` | nothing in `features/`, `data/` or `platform/` |
| `lib/platform/` | Dart side of the Kotlin bridge (Pigeon generated code), plus `LibraryService` and `PlayerService` interfaces, their real implementations and fakes for tests | `core/` |
| `lib/data/` | database (drift), repositories, saved-tag import, similarity, mixes, search | `core/`, `platform/` models only |
| `lib/features/<name>/` | one folder per area: `onboarding`, `home`, `library`, `styles`, `playlists`, `search`, `now_playing`, `queue`, `settings` | `core/`, `data/`, `platform/`; never another feature |
| `lib/app/` | app start, routes, providers that wire real services | everything |

- State: Riverpod. View models (`Notifier` classes) hold the logic; widgets only show state and pass on taps.
- A layering test in `test/architecture_test.dart` fails if `core/` imports `features/`, or one feature imports another.
- Tunable numbers (similarity weights, label thresholds, energy cut-offs) live in `assets/config/tuning.json`, read once at start, with a README, a content test and safe defaults.

## Kotlin side (`android/app/src/main/kotlin/dev/musicplayer/music_player/`)
- `playback/PlaybackService`: a Media3 `MediaLibraryService` with ExoPlayer. It owns the queue, the notification, lock-screen and headset controls, and audio focus. Bluetooth auto-play is off by default (no playback resume on connect unless the user turns it on later).
- `library/MediaStoreScanner`: reads songs from Android's MediaStore with `READ_MEDIA_AUDIO`, limited to the folders the user picked. It never asks for "All files access".
- `bridge/`: Pigeon host APIs that Flutter calls, and a Flutter API that sends player state back.

## The bridge contract (Pigeon, defined in `pigeons/bridge.dart`)
Library (Flutter → Kotlin):
- `hasAudioPermission() → bool`, `requestAudioPermission() → bool`
- `listMusicFolders() → List<MusicFolder{path, relativePath, songCount}>`: every folder that holds audio, for the folder picker.
- `scanSongs(List<String> folderPaths) → List<SongRecord>`. `SongRecord` = `mediaStoreId (int)`, `path`, `relativePath` (from the storage root, e.g. `Music/K-Pop/`), `fileName`, `title`, `artist`, `album`, `albumArtist`, `albumId (int)`, `genre?`, `trackNumber?`, `year?`, `durationMs`, `sizeBytes`, `mimeType`, `dateAddedSec`, `dateModifiedSec`.
- `loadArtwork(int mediaStoreId, int sizePx) → Uint8List?`: embedded cover or album art, scaled; null when there is none.

Player (Flutter → Kotlin):
- `setQueue(List<QueueItem>, int startIndex, int startPositionMs, bool playWhenReady)`. `QueueItem` = `songId` (our database id), `mediaStoreId`, `uri`, `title`, `artist`, `album`, `durationMs`.
- `play()`, `pause()`, `seekTo(int positionMs)`, `skipToNext()`, `skipToPrevious()`, `skipToIndex(int index)`
- `insertNext(List<QueueItem>)`, `append(List<QueueItem>)`, `moveItem(int from, int to)`, `removeItem(int index)`
- `replaceUpcoming(int fromIndex, List<QueueItem> items)`: replaces every song from `fromIndex` to the end in one change (Media3 `replaceMediaItems`). `fromIndex` must be after the current song (0 for an empty queue), so the current song keeps playing. Use it for any edit of many songs (shuffle on/off, shuffle the whole library, play several next): each queue command re-posts the media notification and sends the whole state back, and a loop of ~650 single moves made Android drop notification updates ("Media noti enqueue rate ... Shedding") and lagged the app. The session admits the new items through `onAddMediaItems`, like any add.
- `setRepeatMode(RepeatMode off|all|one)`. Shuffle order is worked out in Dart and sent with one `setQueue` or `replaceUpcoming`: "Shuffle" is plain random; "Shuffle by similarity" picks each next song among the `queue.similarityShuffleTopCount` most similar to the last one (embedding matrix, background isolate), untagged songs last. Each covers the list it was started from; only Library › Songs with no filter (and the empty Queue's "Shuffle whole library") is the whole library (`PlaybackSession.shuffleKind` and `isWholeLibrary`). Every way into shuffle goes through `lib/app/wiring/shuffle_wiring.dart`.
- `getState() → PlayerState`

Player events (Kotlin → Flutter, `PlayerEvents` Flutter API):
- `onStateChanged(PlayerState)`: `isPlaying`, `currentIndex`, `currentSongId?`, `positionMs`, `durationMs`, `bufferedMs`, `repeatMode`, `queueSongIds`, `errorMessage?`. Sent on every change, and every 500 ms while playing.
- `onSongCompleted(int songId, int playedMs)` and `onSongSkipped(int songId, int playedMs)`, for play stats.

As built (Media3 1.11.1, Pigeon 30):
- Pigeon API names: `LibraryHostApi`, `PlayerHostApi` (host) and `PlayerEvents` (Flutter). Every host method except `hasAudioPermission` is async.
- Library calls without the permission throw `AudioPermissionDeniedException` (Kotlin error code `permission-denied`); they never return an empty list instead.
- `listMusicFolders` lists folders that hold songs directly, and `songCount` counts only those. `scanSongs` includes subfolders; an empty folder list finds nothing.
- MediaStore's `<unknown>` artist, album and album artist become an empty string.
- Play stats: when the queue is replaced or the current song is removed, that song counts as skipped only if it played for more than 0 ms.
- Dart `PlayerService.setQueue` has named options (`startIndex = 0`, `startPositionMs = 0`, `playWhenReady = true`) and adds `state`, `states`, `playEvents` (`SongPlayEvent`, completed or skipped) and `dispose()`. `QueueItem.fromSong(...)` builds the uri `content://media/external/audio/media/<id>`.
- Bluetooth: no MediaButtonReceiver in the manifest, so a headset can't start a closed app; while the service runs, a play key within 5 s of a Bluetooth output connecting is ignored.

`PlayerService` and `LibraryService` in `lib/platform/` wrap this with Dart streams. Each has a fake (`FakePlayerService`, `FakeLibraryService`) that behaves like the real one, for widget tests and screen work before the Kotlin side lands.

## Data (`lib/data/`, drift / SQLite)
Tables (first version):
- `songs`: our id, `mediaStoreId`, path, relative path, file name, title, artist, album, album artist, album id, genre, track, year, duration, size, date added, date modified, `isMissing` (file gone after a rescan).
- `music_folders`: folders the user picked.
- `song_analysis`: one row per analysed song. `source` column (`imported` = saved tags from the computer, `phone` = tagged on the phone later). Style guesses (top 3 with scores), vocal or instrumental with its probability, language with its probability, BPM with confidence, key with strength, danceability, mood happy/sad/relaxed/aggressive, and the embedding (1,280 float32 numbers as a blob).
- `label_fixes`: the user's own corrections ("Not K-pop", "Instrumental", hidden labels). User fixes always win over the AI and are never overwritten by a new analysis.
- `playlists`, `playlist_songs` (ordered).
- `play_events`: song id, started at, played ms, completed or skipped. Feeds Recently played, Most played and Stats.
- `favourites` (song id, added at) and `ratings` (song id, 1–5).
- `pinned_labels`: the labels the user pinned to the Styles tab, in order.

Pure logic, unit tested without the device:
- Similarity: cosine over normalised embeddings, run in a background isolate.
- "Play more like this" queue: score = 0.5 × similarity to the seed song + 0.5 × similarity to the last song played; skip recently played songs; no same album or artist twice in a row; a little randomness.
- Sound mixes: k-means (k = 8) on normalised embeddings; mood word from energy = (danceability + happy + aggressive)/3 − relaxed/3 (below 0 is "Calm"); Home picks 2 mixes by closeness to recent listening, +0.1 for calm after 22:00 (−0.1 for energetic), −0.15 if shown yesterday, skip the mix of Row 1's song.
- Labels: a song counts under a style if the style is in its top 3 guesses with a score of at least 0.1; a language shows only for songs with singing and a language confidence of at least 0.7.
- Search: word-start matches first, then matches inside a word, then by count; accents ignored.

## Saved tags (milestone 1 only)
Until the phone can tag songs itself, the app imports tags that were made on a computer. The importer reads a JSON file the user picks (format: `docs/saved-tags-format.md`) and matches songs by relative path and file name. These tags are the owner's private data: never put a tags file in this repo or in app assets.
