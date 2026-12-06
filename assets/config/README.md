# assets/config

Editable files the app reads once at start. Code holds only the logic and the defaults.

## tuning.json

Tunable numbers for the AI features and the Sound page. Read by `lib/data/config/tuning.dart`.

- A missing, wrong-type or out-of-range value falls back to its built-in default (the same numbers as below). The app still starts; the problems are listed in the load result.
- A different `version` than the app knows makes the app use all defaults.
- `test/data/tuning_test.dart` fails if this file has any problem. Run `flutter test test/data/tuning_test.dart` after editing.

| Key | Default | Allowed | What it does |
|---|---|---|---|
| `version` | 1 | 1 | File format version. |
| `moreLikeThis.seedWeight` | 0.5 | 0–1 | "Play more like this": weight of the similarity to the song the queue started from. |
| `moreLikeThis.lastSongWeight` | 0.5 | 0–1 | Weight of the similarity to the last song in the queue. |
| `moreLikeThis.randomness` | 0.02 | 0–1 | Largest random amount added to a score, so the queue is not always the same. 0 turns it off. |
| `moreLikeThis.recentlyPlayedSongCount` | 30 | 0–10000 | The queue skips this many most recently played songs. |
| `mixes.mixCount` | 8 | 1–100 | How many sound mixes the library is split into (k in k-means). |
| `mixes.randomSeed` | 0 | ≥ 0 | Seed for the first mix centres, so mixes stay the same between runs. |
| `mixes.iterations` | 50 | 1–1000 | k-means rounds. |
| `mixes.exampleSongCount` | 3 | 1–10 | Example songs per mix (the first 2 name the mix). |
| `mixes.maxExampleSeconds` | 600 | ≥ 1 | Files longer than this are never examples. |
| `mixes.duplicateSimilarity` | 0.97 | 0–1 | Two songs this similar are never both examples. |
| `mixes.medleyWords` | `["medley"]` | non-empty strings | A file name with one of these words (any case) is never an example. |
| `mixes.calmEnergyBelow` | 0.0 | −1–1 | A mix whose mean energy is below this is "Calm", else "Energetic". Energy = (danceability + happy + aggressive)/3 − relaxed/3. |
| `mixes.homeMixCount` | 2 | 0–20 | Mixes shown on Home. |
| `mixes.recentSongsForCloseness` | 5 | 1–100 | Home compares each mix with the mean of this many last-played songs. |
| `mixes.lateNightStartHour` | 22 | 0–23 | Night starts at this hour: calm mixes get the bonus below. |
| `mixes.lateNightEndHour` | 6 | 0–23 | Night ends at this hour (runs past midnight when it is smaller than the start). |
| `mixes.lateNightCalmBonus` | 0.1 | 0–1 | Added to calm mixes late at night. |
| `mixes.lateNightEnergeticPenalty` | 0.1 | 0–1 | Subtracted from energetic mixes late at night. |
| `mixes.shownYesterdayPenalty` | 0.15 | 0–1 | Subtracted from a mix Home showed yesterday. |
| `mixes.guessMinSongs` | 5 | 1–10000 | A style or language shows on a mix ("Sounds like" chips, guess line) only if at least this many of its songs have it. |
| `labels.styleTopGuesses` | 3 | 1–3 | A song counts under a style among its first this-many guesses… |
| `labels.styleMinScore` | 0.1 | 0–1 | …with at least this score. |
| `labels.languageMinConfidence` | 0.7 | 0–1 | A language shows only for songs with singing and at least this confidence. |
| `labels.soundMinScore` | 0.7 | 0–1 | Each Sound tag (Party, Acoustic, Electronic) shows when its score is at least this. A song can have none, one or several. |
| `labels.instrumentTopRank` | 3 | 1–40 | An Instrument tag (Piano, Synth, Drums, Guitar, Violin) shows only when its label is among the song's this-many highest of the 40 instrument scores… |
| `labels.instrumentMinScore` | 0.3 | 0–1 | …and its score is at least this. The four guitar kinds all count as Guitar (shown once). |
| `home.recentlyPlayedCount` | 10 | 1–100 | Songs in Home's "Recently played" carousel. |
| `home.favouritesCount` | 20 | 1–100 | Songs in Home's Favourites strip. |
| `home.mostPlayedCount` | 10 | 1–100 | Songs in "Most played this month". |
| `home.moreLikeCount` | 8 | 1–100 | Songs in Row 1, "More like what you played". |
| `home.mixStripSongCount` | 8 | 1–100 | Songs in each sound mix strip on Home (the 3 examples count towards it). |
| `home.row1SearchDepth` | 30 | 1–1000 | Recently played songs searched for Row 1's song (the newest one with sound tags). The mix pages use the same number. |
| `home.mixStripMaxSongSeconds` | 600 | ≥ 1 | Files longer than this (medleys) are left out of mix strips. |
| `songTags.styleSureFrom` | 0.40 | 0–1 | Top style score from which the style reads "Sounds like: …". |
| `songTags.styleMaybeFrom` | 0.20 | 0–1 | From this score it reads "Maybe …"; below it "Style: unsure". |
| `songTags.tempoMediumFromBpm` | 90 | 1–400 | Tempo is "slow" below this BPM. |
| `songTags.tempoFastFromBpm` | 130 | 1–400 | Tempo is "medium" below this BPM and "fast" from it. |
| `songTags.moodVeryFrom` | 0.90 | 0–1 | The strongest mood reads "Very …" from this score. |
| `songTags.moodPlainFrom` | 0.70 | 0–1 | It reads plain ("Relaxed") from this score, "A bit …" below it. |
| `songTags.energyCalmBelow` | 0.0 | −1–1 | Song info energy word: "Calm" below this. Energy = (danceability + happy + aggressive)/3 − relaxed/3. |
| `songTags.energyEnergeticAbove` | 0.25 | −1–1 | "Energetic" above this; "Steady" in between. |
| `songTags.matchVeryCloseFrom` | 0.85 | 0–1 | More like this: "Very close match" from this similarity. |
| `songTags.matchCloseFrom` | 0.70 | 0–1 | "Close match" from this similarity, "Loosely similar" below it. |
| `queue.pageSize` | 30 | 1–1000 | Queue › Up next shows this many songs; "Show 30 more" adds as many again. |
| `queue.similarityShuffleTopCount` | 3 | 1–100 | "Shuffle by similarity" picks each next song at random among this many songs most similar to the one before. 1 always takes the most similar. |
| `analysis.saveBatchSongCount` | 20 | 1–1000 | On-phone song analysis saves its results this many songs at a time, so labels, mixes and Home update in steps (about every 3 minutes at 8 s a song) instead of redrawing for every song. |
| `speedPitch.minSpeed` | 0.5 | 0.1–1 | Speed and pitch: slowest speed. |
| `speedPitch.maxSpeed` | 2.0 | 1–4 | Fastest speed. |
| `speedPitch.speedStep` | 0.05 | 0.01–0.5 | The speed slider moves in steps of this size. |
| `speedPitch.speedMarks` | `[0.5, 0.75, 1.0, 1.25, 1.5, 2.0]` | numbers within the speed range | Labelled ticks under the speed slider. |
| `speedPitch.minPitchSemitones` | −6 | −12–0 | Lowest pitch, in semitones. Pitch moves in whole semitones and never changes the speed. |
| `speedPitch.maxPitchSemitones` | 6 | 0–12 | Highest pitch, in semitones. |
| `speedPitch.pitchMarks` | `[-6, -3, 0, 3, 6]` | numbers within the pitch range | Labelled ticks under the pitch slider. |
| `batteryHelper.samsungMakers` | `["samsung"]` | non-empty strings | Settings › Battery helper: phones whose maker (Android's `Build.MANUFACTURER`, any case) is one of these open on the Samsung steps. |
| `batteryHelper.xiaomiMakers` | `["xiaomi", "redmi", "poco"]` | non-empty strings | …the Xiaomi steps. |
| `batteryHelper.pixelMakers` | `["google"]` | non-empty strings | …the Pixel steps. Any other maker opens on "Other". |
| `plays.countMinSeconds` | 30 | 1–3600 | A finished or skipped song counts as a play (Recently played, Most played, Stats, the AI rows) when it played at least this long (Spotify's rule)… |
| `plays.countMinPercent` | 50 | 1–100 | …or at least this share of its length, so short songs count too. Pauses and seeks are left out. Applied when the stats are read, so a change also re-counts past listening. Listening time adds up every second played. |
| `stats.listeningWeekCount` | 4 | 1–52 | Stats › Listening covers this many 7-day spans back from now ("Last 4 weeks"); one bar each. |
| `stats.mostPlayedSongCount` | 5 | 1–100 | Songs in Stats' "Most played songs". |
| `stats.topArtistCount` | 4 | 1–100 | Artists in Stats' "Top artists". |
| `sound.presets` | Flat, Bass boost, Vocal, Treble boost, Classical, Late night (spec §6.16) | each of `flat`, `bass`, `vocal`, `treble`, `classical`, `night` once, in that order; points `[Hz 20–20000, dB −24–24, Q > 0]` | Sound page presets: the peaking points each one sets. Kotlin keeps its own copy of the phone speaker's starting Vocal points. |
| `sound.gainLimitDb` | 12 | 1–24 | Bass, Treble and each point go from −this to +this dB. |
| `sound.gainStepDb` | 0.5 | 0.1–2 | …in steps of this size. |
| `sound.snapToZeroWithinDb` | 0.5 | 0–2 | A slider value this close to 0 snaps to 0 (with a short vibration). |
| `sound.preampMinDb` | −15 | −30–0 | Lowest preamp; "Lower preamp" never goes below it. |
| `sound.preampMaxDb` | 6 | 0–12 | Highest preamp. |
| `sound.maxPoints` | 10 | 1–20 | Most points in Advanced. |
| `sound.minQ` | 0.3 | 0.1–1 | Widest a point can be (Width (Q) slider and pinch). |
| `sound.maxQ` | 10 | 2–30 | Narrowest a point can be. |
| `sound.newPointQ` | 1.4 | `minQ`–`maxQ` | Width of a point added by a tap. |
| `sound.loudnessTargetsLufs` | `[-18, -14, -11]` | three rising numbers, −30–0 | Loudness levelling targets Quiet, Normal and Loud, in LUFS. |
| `sound.autoEqResultLimit` | 50 | 5–500 | "Find your headphones" shows at most this many results; typing more narrows the list. |
| `sound.autoEqPopularIds` | 8 well-known models | ids from `assets/autoeq/autoeq.json` | "Popular models", shown when the search is empty, in this order. The content test checks each id is in the AutoEq file. |

## not_music_folders.json

Folder names that look like audiobooks, podcasts, ringtones or voice notes. On the first start, "Pick music folders" shows these folders unticked, with "looks like …" under them. Read by `lib/features/library_scan/not_music_folder_hints.dart`.

- `version`: file format version; must be 1.
- `folderNamePatterns`: a list of regular expressions (Dart syntax), matched without regard to case against each folder's path from the storage root (for example `Music/Audiobooks/`). The matched text is shown in the row: a folder `Ringtones` reads "looks like ringtones".
- A pattern that is not a valid regular expression is skipped. A broken file, or a different `version` than 1, means no folder starts unticked; the app still starts.
- `test/features/library_scan/not_music_folder_hints_test.dart` fails if this file has any problem.

## credits.json

The open-source libraries About › "Libraries" lists, with their licences. Read by `lib/features/settings/credits.dart`. The full licence texts of every Flutter package are on About › "All open-source licences" (Flutter collects them itself).

- `version`: 1.
- `libraries`: in the order shown. Each entry has `name` (shown as written: library names are not translated), `licence` (one of `mit`, `apache-2.0`, `bsd-3-clause`, `bsd-2-clause`, `mpl-2.0`, `agpl-3.0`, `public-domain`; the shown words are in the ARB file) and the dependencies it covers: `flutterPackages` (names from `pubspec.yaml` › dependencies) `androidLibraries` (`group:artifact` from `android/app/build.gradle.kts`) and/or `nativeLibraries` (`FetchContent_Declare` names and `add_subdirectory` folders in `android/app/src/main/cpp/CMakeLists.txt`). Several entries may cover the same native library (the Essentia build `tempokey` holds Essentia, KissFFT, Mersenne Twister, libsamplerate and Eigen).
- `licenceFile` (optional): the asset path of the library's licence text, also listed under `flutter: assets:` in `pubspec.yaml`. Its text is shown on About › "All open-source licences". Give it for native code whose licence asks for its notice to ship with the app (BSD, MPL, AGPL); Flutter packages are listed there by Flutter itself. Vendored libraries point at their upstream licence file under `android/app/src/main/cpp/`; a notice that only exists inside a source file is copied to `assets/licences/`.
- A bad entry is skipped; a broken file shows no library rows (the app still starts).
- `test/features/settings/credits_test.dart` fails if an entry is bad, if a dependency in `pubspec.yaml`, `build.gradle.kts` or `CMakeLists.txt` is not covered, if a native-library entry under a BSD, MPL or AGPL licence has no `licenceFile`, or if a `licenceFile` is missing or not listed in `pubspec.yaml`.
- When you add a dependency, add it here with its licence (from its LICENSE file or Maven POM).
