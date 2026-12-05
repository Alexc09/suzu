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
- `analysis/`: on-phone song analysis (`SongAnalyser`: platform decode → Essentia's linear resample to 16 kHz → log-mel → ONNX Runtime Discogs-EffNet + 11 heads; then, as tag.py does, the sung language and BPM/key). The models (CC BY-NC-SA 4.0) are read from `assets/models/`, which is not in git.
  - Language: Whisper base q5_1 (`assets/models/ggml-base-q5_1.bin`, 60 MB, MIT; `tool/get_whisper_model.sh`) through whisper.cpp v1.9.6 (fetched by `src/main/cpp/CMakeLists.txt`, pinned by hash) and JNI (`WhisperNative`, `WhisperLanguageDetector`). Detection only, on the middle 30 s of the 16 kHz audio, only for songs the voice head calls sung. On arm64 ggml's Android CPU variants are built and the best one the phone supports is loaded. Without the model file the version is 0 and languages stay empty. Mac parity (same C++ code, 28 vocal songs): same shown label on 27/28 vs the computer's tags, the one difference a 0.63 → 0.72 Khmer guess.
  - BPM and key: the `TempoKeyDetector` seam (`TempoKeyDetectors.create()`, a no-op returning null with version 0 for now). It gets the song's mono audio at the file's own rate, only the middle 600 s of longer songs (`MiddleWindow`, kept only when the detector's version is above 0), and resamples itself.
- `analysis/job/`: the background analysis job (see "Song analysis on the phone" below).
- `lyrics/`: a song's `.lrc` file and tag lyrics (see "Lyrics on the phone" below).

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

## Speed and pitch, battery helper (milestone 2)
- Speed and pitch (Flutter → Kotlin): `PlayerHostApi.setSpeedAndPitch(speed, pitchSemitones)`, one call per change. Kotlin sets Media3 `PlaybackParameters(speed, 2^(semitones/12))` on the controller (`playback/SpeedAndPitch`); ExoPlayer keeps them for every following song, and pitch never changes the speed. Dart owns the value: `speedPitchProvider` (`lib/data/playback/`) snaps it to the steps in tuning.json `speedPitch`, saves it in `settings.json` (`SpeedPitchStore`, so it stays until reset, also after a restart) and sends it once at start (the shell reads the provider) and on each change, through `sendSpeedPitchProvider` (filled in by `lib/app/wiring/player_wiring.dart`). A slider drag sends one call per step and saves once when the drag ends.
- Battery helper: `BatteryHostApi.getBatteryHelperInfo() → {batteryUse: optimised|unrestricted|restricted|unknown, manufacturer}` and `openBatterySettings()`. Kotlin (`battery/`): `ActivityManager.isBackgroundRestricted()` (Android 9+) → restricted; else `PowerManager.isIgnoringBatteryOptimizations()` → unrestricted / optimised; no answer → unknown. The button opens the app's own Settings page (`ACTION_APPLICATION_DETAILS_SETTINGS`), falling back to `ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS`, then Settings. The app does not use `ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` (needs a permission Google Play limits to apps whose core function needs it). Dart: `BatteryService` (+ `FakeBatteryService`), `lib/features/settings/battery_helper/`; the brand comes from `Build.MANUFACTURER` through tuning.json `batteryHelper`, the user's pick is saved; the page reads the state again when the app resumes.

## Lyrics on the phone (milestone 5)
Flutter → Kotlin, `LyricsHostApi` (all async), wrapped by `SongLyricsService` (`PigeonSongLyricsService`, `FakeSongLyricsService`, `songLyricsServiceProvider`). Kotlin returns raw text only; LRC parsing is in Dart. Nothing uses the network.
- `readLyrics(mediaStoreId, path) → SongLyricsFound{lrcFileText?, embeddedText?, embeddedTimedLines?: List<LyricsTimedLine{startMs, text}>}`. A missing, unreadable, empty or too big source is null, never an error.
- `canReadLyricsFiles() → bool`, `requestLyricsFilesAccess() → bool` (error `picker-busy`, a `StateError` in Dart).

Sources (Kotlin `lyrics/`):
- Tags: Media3 `MetadataRetriever` (`media3-inspector`, the same extractors that play the song) on `content://media/external/audio/media/<id>`. ID3 (MP3, and ID3 tags on other files): USLT and SYLT come undecoded from Media3 and are parsed in `Id3LyricsFrames` (also ID3v2.2 ULT/SLT, and a `TXXX` named LYRICS/UNSYNCEDLYRICS). SYLT is read only with millisecond timing (MPEG-frame timing is skipped) and only for content types 0–2; line text is as stored (often starting with "\n"). MP4/M4A `©lyr` (Media3 gives a text frame with id USLT), FLAC/Ogg/Opus `LYRICS` or `UNSYNCEDLYRICS` comments. The first non-empty entry of each kind wins.
- `.lrc` file: same base name, `.lrc` ending in any case, in the song's folder; at most 512 KB (`LyricsText.MAX_LRC_FILE_BYTES`); UTF-8 (byte order mark dropped) or UTF-16 with a byte order mark. Read first through its path, then through any phone storage folder the app keeps a Storage Access Framework read grant for that holds the song's folder (`PickedFolderLrcFileSource`, matched by volume and folder path).
- Access finding (emulator, Android 16, the app holding only `READ_MEDIA_AUDIO`): the app could read a `.lrc` (and `.LRC`) file another app put next to a song, through its path. The media store files it as a subtitle (`application/lrc`, media type 5), which the audio permission covers. A `.txt` file in the same folder stayed hidden, and the `.lrc` file was hidden too once the audio permission was taken back. So `canReadLyricsFiles` is true with the audio permission on every Android version except 10, which has no subtitle media type (Android 10–15 were not checked on a device). On Android 10, or if a phone hides the file anyway, `requestLyricsFilesAccess` opens the system folder picker in Music (read-only, persistable grant, remembered in SharedPreferences `lyrics_folders`); a picked export folder that covers the songs is used too, but does not make `canReadLyricsFiles` true.

## Data (`lib/data/`, drift / SQLite)
Tables (first version):
- `songs`: our id, `mediaStoreId`, path, relative path, file name, title, artist, album, album artist, album id, genre, track, year, duration, size, date added, date modified, `isMissing` (file gone after a rescan).
- `music_folders`: folders the user picked.
- `song_analysis`: one row per analysed song. `source` column (`imported` = saved tags from the computer, `phone` = tagged on the phone). Schema v2 added the raw Sound scores (`soundParty`, `soundAcoustic`, `soundElectronic`) and the 40 instrument scores (`instrumentScoresJson`), all nullable. Style guesses (top 3 with scores), vocal or instrumental with its probability, language with its probability, BPM with confidence, key with strength, danceability, mood happy/sad/relaxed/aggressive, and the embedding (1,280 float32 numbers as a blob).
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
- Search, two rules. Label pickers, filters and tag sheets (`SearchIndex`): word-start matches first, then matches inside a word, then by count; accents ignored. The Search tab (`FuzzySearchIndex`, spec §6.6): text folded close to NFKC (case, Latin accents, full and half width, katakana → hiragana, punctuation → spaces); every typed word must match the title, artist, album, folder or (Lyrics group) a lyric line; per word a field start scores 4, a word start 3, inside a word 2, a whole word one typo away 1, a word start one typo away 0.8 (typos only for words of 4+ letters), +0.5 in the title, folder matches × 0.5 (all in tuning.json `search`); results by step (word start, inside a word, typo), then count, score, text. Romaji also matches kana ("hotaru" → ほたる; kanji need a dictionary, not done), Korean initials match syllables ("ㅅㄹ" → 사랑). The index lives in a long-lived background isolate (`IsolateSearchBackend`; only the newest waiting query of each kind runs); lyrics are searched `search.lyricsDelayMs` after typing stops. Lyric lines come in through `searchLyricsSourceProvider`; a tapped line calls `SearchActions.onPlayFromLyricLine`.

## Song analysis on the phone
Analysis (Flutter → Kotlin, `AnalysisHostApi`, all async):
- `analyseSong(mediaStoreId) → SongAnalysisResult`: one song now (developer smoke screen). Error codes `analysis-models-missing`, `analysis-decode-failed`, `analysis-too-short`.
- `startJob(mediaStoreIds, onlyWhileCharging)`: adds songs to the background job (songs already waiting, analysed but not yet taken, or known to fail are skipped) and schedules it; `startFillIn(languageIds, tempoKeyIds, onlyWhileCharging)` adds fill-ins (below); `partVersions() → AnalysisPartVersions{language, tempoKey}` says which detectors this build has (0 = none); `setOnlyWhileCharging`, `pauseJob`, `resumeJob`, `cancelJob` (forgets waiting songs, keeps analysed ones), `getJobStatus`.
- `takeResults(maxCount) → List<PhoneAnalysisResult{mediaStoreId, result?, extras: SongExtras}>` (result null for a fill-in; extras = language, BPM, key and the detector version of each) and `confirmResults(mediaStoreIds)`: Flutter takes analysed songs, saves them, then confirms; until then they stay on the Kotlin side.
- `AnalysisEvents.onJobStatusChanged(AnalysisJobStatus{activity idle|running|waitingForCharging|paused, doneCount, totalCount, waitingResultCount, failedCount, fillInCount, waitingFillInCount})` (Kotlin → Flutter), sent on every change. done/total count full analyses only.

The job, as built (Kotlin `analysis/job/`):
- WorkManager 2.12 unique work `song-analysis` (`AnalysisJobScheduler`), so it survives the app closing, restarts and reboots. "Only while charging" is the work's `requiresCharging` constraint; WorkManager starts and stops the worker as the charger comes and goes. The work is kept (`KEEP`) unless the charging rule changed (`REPLACE`).
- `AnalysisWorker` (CoroutineWorker) analyses the queue one song at a time on one thread at background priority, ONNX Runtime with 2 threads, so playback keeps its CPU. It asks to run as a foreground service (type `mediaProcessing` on Android 15+, `dataSync` before; a silent low-importance notification "Analysing songs · N songs to go", which Android requires for a foreground service). When Android refuses that (the app is in the background when the work starts, for example when the charger is plugged in later), the worker runs as normal background work: WorkManager stops it after about 10 minutes and runs it again later. On Android 16 long workers count against the app's job quota; the job then simply continues later.
- State (`AnalysisJobRepository`, one per process because WorkManager creates the worker): the queue, failed songs (never retried), run counts, the charging rule and pause, in SharedPreferences `analysis_job`. Analysed songs wait as files in `noBackupFilesDir/analysis-results/<mediaStoreId>.bin` (`SongAnalysisCodec`), because Flutter may not be running.
- Rules in `AnalysisJobPlan` (pure, unit tested).

Dart side:
- `AnalysisJobService` (`lib/platform/`, Pigeon implementation and `FakeAnalysisJobService`).
- `AnalysisJobController` (`lib/app/analysis/`): queues present songs without any `song_analysis` row (songs with imported tags are skipped), follows Settings (`AnalysisStart` now / only while charging / not now, the AI switch) and library changes (drift updates of `songs`), saves results through `PhoneAnalysisWriter` (`lib/data/analysis/`) in batches of `analysis.saveBatchSongCount` (tuning.json, 20), everything that waited at app start, and the rest when a run stops. After each batch it invalidates `SoundRepository` and ticks `analysisResultsRevisionProvider`, so Home and the mixes reload; the Styles screens follow the drift table updates.
- Rows are written with `source = phone` and the same columns as the importer, plus `languageVersion` and `tempoKeyVersion` (schema v3): which phone detector worked out the language and BPM/key, 0 = not yet. Songs with imported tags keep them; user fixes live in their own tables and always win.
- Fill-in pass: whenever the controller queues songs, it also compares `partVersions()` with each phone row. Instrumental rows below the language version are marked done in Dart (nothing to detect); sung rows below it, and rows below the BPM/key version, go to `startFillIn`. The worker decodes those songs once and runs only the missing detectors (EffNet never loads for a run of fill-ins); results wait in their own inbox (`analysis-fill-ins`) and the writer updates only those columns. A fill-in that fails is saved with its version and empty values, so it is not retried. A new detector version (the real BPM/key detector, or a better Whisper) therefore triggers the pass by itself. Fill-ins never count as songs to analyse: when only fill-ins are left, progress shows done (or paused), with every song counted as analysed.
- Screens read `analysisProgressProvider` (`AnalysisProgress`: running / waitingForCharging / notRunning / done, with counts over the present songs) and act through `analysisControlsProvider` (`lib/data/analysis/analysis_running.dart`).

## Saved tags
Besides analysing on the phone, the app imports tags that were made on a computer. The importer reads a JSON file the user picks (format: `docs/saved-tags-format.md`) and matches songs by relative path and file name. These tags are the owner's private data: never put a tags file in this repo or in app assets.

## Lyrics (milestone 5): data
Pure Dart in `lib/data/lyrics/`, no screens. The phone side is `SongLyricsService.readLyrics` (`lib/platform/song_lyrics_service.dart`): the `.lrc` file next to the song, unsynced tag text and ID3 SYLT lines.
- `LyricsRepository.lyricsFor(track)` never uses the network. Order: `.lrc` file (LRC, else plain) → tag text read as LRC → SYLT → tag text as plain → lyrics found online earlier. `lyricsTrackOf(song)` turns a library `Song` into a `LyricsTrack`.
- `findOnline(track, {bypassNotFound})` is the one online call ("Find lyrics online" / "Search again"). It answers `OnlineLyricsTurnedOff` unless Settings › online lyrics lookups is on (default off), else found synced or plain, not found (instrumental marked), no internet, or LRCLIB unreachable.
- LRCLIB (`LrclibClient`, https://lrclib.net/docs): `/api/get` with title, artist, album and length; on 404 `/api/search` with title and artist, matched by our own rules (`bestSearchMatch`: same title and artist words, length within 3 s, synced first). One request at a time, 500 ms apart, `Retry-After` honoured with jitter, a User-Agent naming the app only. The network sits behind `LyricsHttp` (`IoLyricsHttp` on dart:io); it is the app's only network use and the reason for the `INTERNET` permission.
- Parsing rules (never throw): LRC times `[mm:ss]`, `[mm:ss.x]`, `[mm:ss.xx]`, `[mm:ss.xxx]`, several per line, `[offset:±ms]` (+ = sooner), metadata tags ignored, lines sorted. Enhanced LRC `<mm:ss.xx>` word times. Translation: the second line with the same time is the first one's translation. Instrumental gaps: an empty line lasting at least `gaps.minGapMs`, a silence after a line whose end is known, and a late first line (intro). SYLT entries starting with "\n" start a new line, so word-level SYLT gives karaoke timings.
- Karaoke timing (`lyrics_timing.dart`, pure): current line = last line started by now + 60 ms; word fill = (now − start)/(end − start); gap progress; a tapped line seeks 50 ms early; following pauses 3.5 s after a scroll; the current line sits at 42% of the height.
- Saved online results: `<app support>/lyrics/<songId>.json` (`LyricsCache`), keyed by song id plus a title/artist/length signature, so an edited tag misses. "Not found" is remembered for 14 days. `allStoredLines()` lists every saved line (song id, text, start) for Search, from memory after the first call.
- Settings (`lyricsSettingsProvider`, saved in settings.json): online lookups (off), show translation (on), karaoke word by word (on).
- Tunables: `assets/config/lyrics.json` (README in `assets/config/`).
- Wiring: `lyricsRepositoryProvider` (a `FutureProvider`, it waits for lyrics.json) needs `lyricsFilesServiceProvider`, which lib/app overrides with the platform's `songLyricsServiceProvider`; it has no default and throws until wired.

## Lyrics (milestone 5): screens
- Now playing › "Lyrics" quick action (`secondaryContainer` when on) switches the page to lyrics mode (`lib/features/now_playing/lyrics/`); each opening starts without lyrics, except `NowPlayingPage.route(startsInLyrics: true)` (a Lyrics result in Search). Lyrics mode: 64 dp cover beside the title, the Karaoke and Translation chips (only when the lyrics have word timing / a translation; they switch the same settings as Settings › Lyrics), the lyrics, then seek, controls and quick actions. Switching modes is a cross-fade (420 ms, 200 ms under Android's "Remove animations"); the cover does not morph.
- `lyricsViewProvider(songId)` (`LyricsViewModel`): `LyricsShown(lyrics)` or `LyricsMissing(OnlineLookup notSearched | searching | notFound | instrumental | noInternet | unreachable)`. Reading never uses the network; `findOnline` runs only on a tap and only while online lyrics are on. "Search again" and "Try again" ask LRCLIB again even after a remembered "not found".
- Synced view (`SyncedLyricsView`): position = the player's last update moved on by the time since (at the playback speed, at most `maxPositionLead` 750 ms) with a ticker that runs only while playing and visible. Current line `onSurface`, others 34%, past 26%, edge fade, current line at the tuned height (`lyrics.json` karaoke), word fill on the current line, gaps as three filling dots (pulse off under reduced motion), tap a line to seek, following pauses after a user scroll. Drags inside the lyrics never close the page. Plain lyrics: a still list.
- Settings › Lyrics (`lyrics_section.dart`): the three switches; on Android 10 a placeholder "Read lyrics files" row (folder picker) through `settingsLyricsFilesProvider`. About credits LRCLIB.
- Wiring (`lib/app/wiring/lyrics_wiring.dart`): `lyricsFilesServiceProvider` and `settingsLyricsFilesProvider` → `songLyricsServiceProvider`; `searchLyricsSourceProvider` → `RepositorySearchLyrics` (saved online lines, sent again on `LyricsRepository.savedChanges`); `SearchActions.onPlayFromLyricLine` → `playFromLyricLine` (plays the song from the line with `PlayerController.playSongs(startPositionMs:)`, then opens Now playing in lyrics mode). Lyrics read from `.lrc` files and tags are not searchable yet.
