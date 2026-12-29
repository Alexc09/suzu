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
| `moreLikeThis.recentlyPlayedSongCount` | 5 | 0–10000 | The queue skips this many most recently played songs. |
| `moreLikeThis.sheetSongCount` | 5 | 1–100 | Now playing › More like this shows and queues this many songs. |
| `moreLikeThis.emptyQueueSongCount` | 20 | 1–1000 | The empty queue's "Play more like this" adds this many songs. |
| `moreLikeThis.mapSongCount` | 40 | 1–1000 | A tap on a song in the music map plays this many songs: that song, then songs that sound like it. |
| `mixes.mixCount` | 8 | 1–100 | How many sound mixes the library is split into (k in k-means). |
| `mixes.randomSeed` | 0 | ≥ 0 | Seed for the first mix centres, so mixes stay the same between runs. |
| `mixes.iterations` | 50 | 1–1000 | k-means rounds. |
| `mixes.exampleSongCount` | 3 | 1–10 | Example songs per mix (the first 2 name the mix). |
| `mixes.maxExampleSeconds` | 600 | ≥ 1 | Files longer than this are never examples. |
| `mixes.duplicateSimilarity` | 0.97 | 0–1 | Two songs this similar are never both examples, and "Shuffle by similarity" keeps them far apart. |
| `mixes.medleyWords` | `["medley"]` | non-empty strings | A file name with one of these words (any case) is never an example. |
| `mixes.calmEnergyBelow` | 0.0 | −1–1 | A mix whose mean energy is below this is "Calm", else "Energetic". Energy = (danceability + happy + aggressive)/3 − relaxed/3. |
| `mixes.homeMixCount` | 2 | 0–20 | Mixes shown on Home. |
| `mixes.minSongs` | 3 | 1–10000 | A mix with fewer songs than this is shown nowhere: not on Home, All sound mixes, in Search or in the car. |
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
| `labels.moodMinScore` | 0.7 | 0–1 | Each of the six moods shows when its score is at least this. A song can have several. The strongest of Relaxed, Happy, Sad and Aggressive always shows. A song that is both Sad and Relaxed shows only Sad. |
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
| `songTags.energyCalmBelow` | 0.0 | −1–1 | Song info energy word: "Calm" below this. Energy = (danceability + happy + aggressive)/3 − relaxed/3. |
| `songTags.energyEnergeticAbove` | 0.25 | −1–1 | "Energetic" above this; "Steady" in between. |
| `songTags.matchVeryCloseFrom` | 0.85 | 0–1 | More like this: "Very close match" from this similarity. |
| `songTags.matchCloseFrom` | 0.70 | 0–1 | "Close match" from this similarity, "Loosely similar" below it. |
| `queue.pageSize` | 30 | 1–1000 | Queue › Up next shows this many songs; "Show 30 more" adds as many again. |
| `queue.similarityShuffleTopCount` | 3 | 1–100 | "Shuffle by similarity" picks each next song at random among this many songs most similar to the one before. 1 always takes the most similar. |
| `queue.similarityShuffleFitInPercent` | 30 | 0–100 | "Shuffle by similarity" picks songs that way until this percentage of them is left. Those are the songs that fitted nowhere yet, and each is put between the two songs where it fits best. 0 leaves them in a row at the end, where they jump between unlike songs; a higher number spreads them more evenly, but two shuffles are then more alike. |
| `analysis.saveBatchSongCount` | 20 | 1–1000 | On-phone song analysis saves its results this many songs at a time, so labels, mixes and Home update in steps (about every 3 minutes at 8 s a song) instead of redrawing for every song. In a new library the first steps are smaller (1, 1, 2, 4, 8 … songs), so the first styles show within seconds. |
| `analysis.decoders` | 3 | 1–8 | On-phone song analysis reads an M4A (AAC) or Opus song with this many of Android's decoders side by side (other types are not split). 1 reads from start to end. Read by the Android side (`SideBySidePlan.kt`), as the analysis also runs while the screens do not. |
| `analysis.sectionSeconds` | 10 | 5–60 | Each decoder reads this many seconds of the song at a time. Longer sections waste less, but more sound waits in memory. |
| `speedPitch.minSpeed` | 0.5 | 0.1–1 | Speed and pitch: slowest speed. |
| `speedPitch.maxSpeed` | 2.0 | 1–4 | Fastest speed. |
| `speedPitch.speedStep` | 0.05 | 0.01–0.5 | The speed slider moves in steps of this size. |
| `speedPitch.speedMarks` | `[0.5, 0.75, 1.0, 1.25, 1.5, 2.0]` | numbers within the speed range | Labelled ticks under the speed slider. |
| `speedPitch.minPitchSemitones` | −6 | −12–0 | Lowest pitch, in semitones. Pitch never changes the speed. |
| `speedPitch.maxPitchSemitones` | 6 | 0–12 | Highest pitch, in semitones. |
| `speedPitch.pitchStep` | 0.1 | 0.01–1 | The pitch slider and its − and + buttons move in steps of this size, in semitones. |
| `speedPitch.pitchMarks` | `[-6, -3, 0, 3, 6]` | numbers within the pitch range | Labelled ticks under the pitch slider. |
| `speedPitch.tileStartSpeed` | 0.85 | within the speed range, not 1 | "EQ & FX": what the first tap on the tile Speed sets. Later taps go back to the last speed. |
| `speedPitch.tileStartPitch` | 2 | within the pitch range, not 0 | As `tileStartSpeed`, for the tile Pitch. |
| `speedPitch.bigSpeedStep` | 0.25 | 0.05–1 | Page Up and Page Down on the tile Speed. |
| `speedPitch.bigPitchStep` | 3 | 1–12 | Page Up and Page Down on the tile Pitch, in semitones. |
| `batteryHelper.samsungMakers` | `["samsung"]` | non-empty strings | Settings › Battery helper: phones whose maker (Android's `Build.MANUFACTURER`, any case) is one of these open on the Samsung steps. |
| `batteryHelper.xiaomiMakers` | `["xiaomi", "redmi", "poco"]` | non-empty strings | …the Xiaomi steps. |
| `batteryHelper.pixelMakers` | `["google"]` | non-empty strings | …the Pixel steps. Any other maker opens on "Other". |
| `plays.countMinSeconds` | 30 | 1–3600 | A finished or skipped song counts as a play (Recently played, Most played, Stats, the AI rows) when it played at least this long (Spotify's rule)… |
| `plays.countMinPercent` | 50 | 1–100 | …or at least this share of its length, so short songs count too. Pauses and seeks are left out. Applied when the stats are read, so a change also re-counts past listening. Listening time adds up every second played. |
| `stats.listeningWeekCount` | 4 | 1–52 | Stats › Listening covers this many times 7 days, today included; one column each on the Listening time card. |
| `stats.mostPlayedSongCount` | 5 | 1–100 | Songs that play from Stats' "Top song" card and from a photo in Memories, the most played first. |
| `stats.topArtistCount` | 4 | 1–100 | Artists on Stats' "Top artist" card. |
| `search.typoMaxEdits` | 1 | 0–2 | Search forgives this many typos per word: a wrong, missing, extra or swapped-neighbour letter ("lantren" finds "Lantern"). 0 turns it off. |
| `search.typoMinWordLength` | 4 | 2–20 | Only typed words at least this long forgive typos, so short words don't match everything. |
| `search.typoMinPrefixLength` | 3 | 1–20 | A typo match on the start of a longer word ("paepr" → "Papers") covers at least this many letters. |
| `search.scoreFieldStart` | 4 | 0–100 | Score of a typed word when the title, artist, album or folder name starts with it. Results with every word at a word start come first, then words inside a word, then typo matches; the score orders results within those steps. |
| `search.scoreWordStart` | 3 | 0–100 | …when a word inside the field starts with it. |
| `search.scoreInsideWord` | 2 | 0–100 | …when it is inside a word. |
| `search.scoreTypoWord` | 1 | 0–100 | …when a whole word is a typo away. |
| `search.scoreTypoWordStart` | 0.8 | 0–100 | …when the start of a word is a typo away. |
| `search.titleBonus` | 0.5 | 0–10 | Added when the match is in the title (or the name of an artist, album, playlist, style or lyric line). |
| `search.folderWeight` | 0.5 | 0–1 | A match in a song's folder name scores this share of a title, artist or album match. |
| `search.songsShown` | 4 | 1–100 | Search › Songs shows this many results before "See all". |
| `search.artistsShown` | 3 | 1–100 | …Artists. |
| `search.albumsShown` | 3 | 1–100 | …Albums. |
| `search.playlistsShown` | 3 | 1–100 | …Playlists. |
| `search.labelsShown` | 3 | 1–100 | …Styles and languages. |
| `search.lyricsShown` | 3 | 1–100 | …Lyrics. |
| `search.lyricsDelayMs` | 600 | 0–5000 | Lyrics are searched this many milliseconds after the last key press; "Searching lyrics…" shows meanwhile. |
| `search.maxLyricResults` | 200 | 1–10000 | Search › Lyrics lists at most this many lines. |
| `car.snapshotDelayMs` | 2000 | 0–60000 | Android Auto: after a change to the library, playlists, favourites, play history or mixes, the app waits this many milliseconds for more changes, then sends the car's browse tree to the playback service once. |
| `car.recentSongCount` | 50 | 1–500 | Android Auto › Recently played shows this many songs, newest first. |
| `library.rescanOnResumeMinGapSeconds` | 30 | 0–86400 | Each time the app comes back to the front it looks for new songs in the ticked music folders, unless the last scan finished less than this many seconds ago (so quick app switches don't scan again and again). 0 scans on every return. |
| `library.sameSongToleranceSeconds` | 2 | 0–60 | A scan that finds a file of another size, whose length differs by more than this many seconds from the song it knew under that name, takes it for another song and analyses it again. A renamed or moved file of another size must keep its title and be within this many seconds of its length to keep its favourites, ratings and plays. A file copied to another folder and deleted in the old one must have the same name and size and be within this many seconds. |
| `playback.pauseFadeMs` | 300 | 0–5000 | Settings › Playback › "Fade on pause and play": the volume eases out and in over this many milliseconds. |
| `tagFixes.rareLanguageSongLimit` | 30 | 1–100000 | After fixing a wrong language, "Fix similar songs too?" is offered only when the AI guessed that language for fewer songs than this (wrong tags cluster in rare languages). |
| `trimSong.closestViewSeconds` | 5 | 1–60 | Trim song: zoomed in all the way, the waveform shows this many seconds. |
| `trimSong.previewLastSeconds` | 3 | 1–60 | "Play the last 3 s" plays this many seconds before the end handle (the button shows the number). |
| `trimSong.smallStepMs` | 100 | 10–10000 | The small fine-adjust step ("−0.1 s", "+0.1 s"), in milliseconds; also a handle's keyboard and screen-reader step and the grid a dragged handle snaps to. The buttons show the number. |
| `trimSong.bigStepMs` | 1000 | 10–60000 | The big fine-adjust step ("−1 s", "+1 s"), in milliseconds. |
| `trimSong.decodersPerCore` | 3 | 1–8 | Trim song: reading a song for its waveform, and checking a cut before it is saved, uses this many of Android's decoders side by side per core of the phone (MP3 uses the app's own decoder and is not split). More than one per core helps, as each decoder mostly waits for Android to pass it the song. |
| `trimSong.maxDecoders` | 12 | 1–32 | At most this many decoders side by side for one song. |
| `longMixes.minMinutes` | 20 | 1–600 | A file longer than this many minutes is a "long file". It is a mix (many songs in one file: Tempo and Key show "Mix", tempo and key filters and smart rules skip it, Home rows never use it) when its title or file name also has a mix word below. The user's "Mix or one piece?" answer in "Wrong tag?" always wins. |
| `longMixes.mixWords` | mix, medley, playlist, bgm, album, collection … (29 words) | non-empty texts | Mix words, found in any case anywhere in the name ("ChillJazzMix" counts). One word covers its longer forms: "mix" covers "mixes", "album" covers "full album", "睡眠" covers "睡眠用", "모음" covers "노래모음". Only files over `minMinutes` count, so "relax" in a 3-minute song's name changes nothing. |
| `longMixes.wholeMixWords` | ost | non-empty texts | Mix words found only as a whole word, with no letter or digit next to them, because they hide inside other words ("ost" in "most", "ghost"). |
| `chordProgressions.minShare` | 0.45 | 0.1–1 | Chords view: a repeating chord progression shows alone only when it covers at least this share of the song's time with chords. Higher = fewer names, and fewer wrong ones. |
| `chordProgressions.minSecondShare` | 0.25 | 0.1–1 | The same for a second progression, counted without the chords of the first one. |
| `chordProgressions.minShareTogether` | 0.65 | 0.1–1 | Two progressions that each reach `minSecondShare`, but not `minShare`, show when they cover at least this share together (a verse and a chorus of 40% each). Higher = fewer names, and fewer wrong ones. |
| `chordProgressions.phraseMinRounds` | 4 | 1–100 | When no repeating progression shows, a named one that comes back with other chords in between, such as a 2-5-1 now and then, shows when the song plays it whole at least this many times. Lower = more names, but also wrong ones. |
| `chordProgressions.phraseMinShare` | 0.2 | 0.05–1 | The share of the song's time with chords that those whole rounds must cover together, for a progression of 3 chords such as 2-5-1. At 0.1 a made-up song with shuffled chords already got a name. |
| `chordProgressions.longPhraseMinShare` | 0.1 | 0.05–1 | The same for a progression of 4 or more chords. It can be lower, because so many chords hardly ever come back in the same order by chance: none of 600 made-up songs with shuffled chords had one 4 times. |
| `chordProgressions.shortestChordBeats` | 1 | 0–8 | A chord shorter than this many beats is only passing: it counts as part of the chord before it. |
| `chordProgressions.longestBreakBeats` | 12 | 0–64 | The progression under the seek bar stays over other chords for up to this many beats (12 = three bars of four), so a few wrong chords do not make it flicker. Over a longer part with other chords nothing shows. |
| `libraryChords.longestSongMinutes` | 60 | 1–600 | Settings › "Analyse chords for all songs" leaves out songs longer than this. Playing one and opening Chords still works it out. |
| `libraryChords.fastWorkPerMusic` | 0.053 | 0.001–10 | How long Fast works for each second of music (0.053 = 9 s for a song of 2:49), for the time the sheet shows until the phone has measured its own speed on 3 songs. |
| `libraryChords.detailedWorkPerMusic` | 0.86 | 0.001–10 | The same for Detailed (0.86 = 2 min 25 s for a song of 2:49). |
| `libraryChords.saveBatchFastSongCount` | 5 | 1–100 | Fast chords of all songs are saved this many songs at a time, so the chord progressions of smart playlists update in steps. Detailed chords are saved song by song. |
| `smartLength.fineStepSeconds` | 15 | 5–60 | Smart playlist rule "Length": the slider's step, in seconds, up to `fineUpToSeconds`, where most songs are. |
| `smartLength.fineUpToSeconds` | 600 | 60–3600 | …up to this length. |
| `smartLength.coarseStepSeconds` | 300 | 60–3600 | The slider's step above it. |
| `smartLength.upToSeconds` | 3600 | 3600–36000 | The highest limit that can be picked. One place further right means no upper limit. |
| `musicMap.mostNeighbourhoods` | 24 | 15–59 | Music map: the town has at most this many neighbourhoods. Every genre with songs that are in no neighbourhood of a style gets one ("Rock"), and so do the songs without a style ("Other music"); the places left go to single styles ("J-pop"), the one with the most songs first. |
| `musicMap.partFromSongs` | 3 | 1–10000 | A style gets a neighbourhood of its own when it has at least this many songs, and also `partFromShare` of the songs on the map. How big its genre is does not matter. Until then its songs are in the neighbourhood of the genre. |
| `musicMap.partFromShare` | 0.03 | 0–1 | The share of the songs on the map a style needs for a neighbourhood of its own: 3 of 50 songs, 20 of 640, 150 of 5,000. |
| `musicMap.partStaysFromSongs` | 2 | 1–10000 | A style that has a neighbourhood goes back into its genre when it has fewer songs than this. Keep it below `partFromSongs`, or neighbourhoods come and go with a few songs. |
| `musicMap.partStaysFromShare` | 0.02 | 0–1 | It also goes back when it has less than this share of the songs on the map. Keep it below `partFromShare`, for the same reason. |
| `musicMap.partSwapTimes` | 3 | 1.1–100 | When the town is full, a waiting style with at least this many times the songs of the smallest style that shows takes its place. A style whose genre has no other songs keeps its place, because without it the genre would need one. Near 1 the town changes often. |
| `musicMap.splitMostNotYetShare` | 0.1 | 0–1 | While more than this share of the songs is not analysed yet, no style gets or loses its neighbourhood. |
| `musicMap.walkSongs` | 60 | 20–500 | A walk over the music map has at most this many songs, shared out over its stops. |
| `musicMap.walkLeastSongsPerStop` | 3 | 1–10 | Each stop of a walk gets at least this many songs, if its neighbourhood has them. So a walk has at most `walkSongs` ÷ this many stops (20); later ones are ignored. |
| `musicMap.walkLineGap` | 3 | 1–20 | Drawing a walk: a point of the line counts when it is this many dp from the last one. |
| `musicMap.walkLinePoints` | 2000 | 100–10000 | At this many points every second point of the line is dropped, so a long scribble can't grow without limit. |
| `musicMap.bubbleFriction` | 0.9 | 0–0.98 | Inside a neighbourhood: a cover that slides after a flick or a push keeps this share of its speed every 1/60 s. Higher slides further; 0 does not slide at all. |
| `musicMap.bubblePush` | 0.35 | 0–1 | A cover that is pushed aside takes this share of the push as speed and slides on. 0 only makes room. |
| `musicMap.bubbleBounce` | 0.6 | 0–1 | A cover that slides into the edge of the ground comes back with this share of its speed. 0 stops there. |
| `musicMap.bubbleGap` | 8 | 0–24 | The smallest gap between two covers, in dp, also before anything is dragged. The coloured rings are 4 dp wide, so below 8 they overlap. A big gap can mean that fewer covers show. |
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
| `effects.step` | 5 | 1–25 | EQ & FX: a drag on a tile, and the screen reader, move in steps of this many %. |
| `effects.widthCatch` | 10 | 0–40 | A finger on Stereo width stays on the original this near to it. |
| `effects.startRoom` | `"stage"` | `smallRoom`, `stage`, `hall` | Reverb's room until the user picks one, and after Clear. |
| `effects.ownSounds.mostNameLength` | 30 | 10–60 | How many characters the name of one of Your sounds may have. 30 fit one chip on a phone 360 wide. |
| `effects.ownSounds.nameCountFrom` | 20 | 1–`mostNameLength` | From this length on, the name field shows it ("24 / 30"). |
| `effects.ranges.<effect>.max` | 100 | 5–100 | The amount at the right end of the tile. The effects: `reverb`, `delay`, `chorus`, `flanger`, `lofi`, `compressor`, `eightD` (8D), `filter`, `phaser`, `lowerVocals`, `stereoWidth`. On `filter` the amount is the cutoff (more cuts more away); on `compressor` and `phaser` the mix; on `eightD` how far round the head. |
| `effects.ranges.stereoWidth.min` | −100 | −100–0 | The amount at the left end: −100 is mono. The others start at 0. |
| `effects.ranges.<effect>.start` | 35, 30, 40, 40, 50, 50, 100, 100, 50, 80, 40 | not 0, up to `max` | The amount when a tile is first switched on (in the order above). |
| `effects.readyMade` | 8 sounds | see below | The chips under "Ready-made", in this order. Each has an `id` (`slowed`, `nightcore`, `vaporwave`, `lofi`, `oldRadio`, `dreamy`, `cathedral`, `singAlong`: the app's names for them), any of the effects with an amount, `room` for Reverb, and if it changes them `speed` (1 is normal) and either `pitchSemitones` (whole) or `"pitchFollowsSpeed": true` (switches "Pitch follows speed" on, lent like the speed: like a record, the pitch moves with the speed, 0.85× is −2.8 st, so the player resamples and never time-stretches; needs a `speed`). Lo-fi's Low-pass (`lofiCutoff`) goes with the Lo-fi amount: 12 kHz × (2.8 / 12)^(amount × cutoff / 50), so 20 at 60% is about 8.5 kHz and 60 at 70% about 3.5 kHz. A `filter` amount is its cutoff (`FilterCutoff`): "Slowed + reverb" 20 is a low-pass at about 8 kHz, "Old radio" 65 with `filterType` 2 a band-pass from about 200 Hz to 3.5 kHz. `compressor` and `phaser` amounts are the mix (100 is the compressed sound alone). One bad entry means the built-in list. |
| `effects.readyMade[].settings` | see the file | each inside its `effects.settings` range | The knobs the sound sets, named as in `effects.settings` (e.g. `"reverbDecay": 7`), only for effects it switches on. Picking the sound sets every other knob back to the standard; a value is put on its step, and one equal to the standard (for the reverb: its room's) counts as not set. An unknown knob, a value outside its range or a knob of an effect the sound leaves off means the built-in list. Starting points from the design, moved to what producers and tools use (2026-12-10), to be set by ear. |
| `effects.settings.<setting>.min`, `.max` | the engine's | inside the engine's range | Each effect's own settings ("More controls"), named after the knob: `reverbDecay` (s a click rings), `reverbPreDelay` (ms), `reverbHighCut` (Hz), `reverbSize` (%), `delayTime` (beats), `delayFeedback` (%), `delayPingPong` (0 off, 1 on), `delayTone` (0 dark to 100 bright), `chorusRate` (Hz), `chorusDepth` (%), `flangerRate` (Hz), `flangerDepth` (%), `flangerFeedback` (%), `lofiCutoff`, `lofiWowFlutter`, `lofiDrive` (% of what the amount brings, 50 standard), `lofiCrackle`, `lofiHiss` (%), `vocalsBand` (0 narrow, 1 normal, 2 wide), `vocalsCut` (dB), `widthMonoBass` (Hz, 0 off), `compressorThreshold` (dB), `compressorRatio` (n:1), `compressorAttack`, `compressorRelease` (ms), `eightDRate` (turns a second), `eightDSync` (0 off, 1 on: the Rate is rounded to whole bars of the song), `filterType` (0 low-pass, 1 high-pass, 2 band-pass), `filterResonance` (%: 0 flat, 100 the most), `phaserRate` (Hz), `phaserDepth`, `phaserFeedback` (%), `phaserStages` (4, 6 or 8). `compressorDetector`, `eightDBeats`, `eightDDepth`, `filterCutoff` and `phaserSpread` have no knob on the screen; the engine keeps them at its standard. The engine's ranges are the limits (android/app/src/main/cpp/effects/effect_settings.h); a value outside them means the default. |
| `effects.settings.<setting>.step` | see the file | more than 0 | The steps a slider moves in, counted from `min`. |
| `effects.settings.<setting>.standard` | see the file | inside `min`–`max` | The engine's standard: change it only with the engine (effect_settings.h, kSettingRanges and kRooms), or the screens show "own settings" for the standard sound. The four `reverb…` have one per room: `smallRoom`, `stage`, `hall`. |
| `playlistImport.durationToleranceSeconds` | 2 | 0–60 | Playlists › Import playlist: when a line of the file gives only a file name that several songs share, the song whose length is within this many seconds of the line's `#EXTINF` length is taken. If none or several are that close, the song counts as not on this phone. |
| `playlistImport.maxFileMegabytes` | 16 | 1–256 | A picked file bigger than this is no playlist (100,000 songs take about 15 MB): it is not read into memory, and the app says that it couldn't be read. |
| `backup.keepCount` | 10 | 1–1000 | Settings › Backup: the backup folder keeps this many backups. After each new backup, older files named `backup-…zip` are deleted; other files in the folder are never touched. |
| `backup.restoreDurationToleranceSeconds` | 2 | 0–60 | Restore from backup on another phone: a song not found by path or by folder and file name is matched by title and artist when exactly one such song is within this many seconds of its length. |
| `backup.maxBackupMegabytes` | 64 | 1–1024 | A backup whose `backup.json` unpacks to more than this is refused as damaged, so a broken file can't fill the phone's memory. |
| `backup.maxAnalysisMegabytes` | 128 | 1–1024 | The same for a backup's AI results (`analysis.json` and `embeddings.bin` together, about 7 KB a song). Bigger ones are left out and the rest restores; a new backup stops adding songs' results at this size. |
| `backup.maxChordsMegabytes` | 64 | 1–1024 | The same for a backup's saved chords (`chords.json`, about 12 KB a song with Fast and Detailed, a quarter of that in the zip). |
| `backup.maxFullBackupFiles` | 200000 | 1000–1000000 | A backup with all songs in it: the most files its zip may hold. A damaged or hostile file could otherwise fill the phone's memory. |
| `backup.maxFullBackupListMegabytes` | 64 | 1–256 | The same for the size of the zip's list of files. |
| `backup.maxFullBackupNameBytes` | 255 | 64–255 | The longest name of one file or folder in such a backup. Android's storage allows 255 bytes. |
| `backup.maxFullBackupNameParts` | 32 | 8–128 | How many folders may be above each other in such a backup, counted with the file itself. |
| `backup.maxFullBackupMusicListMegabytes` | 64 | 1–256 | The size of the list of songs (`music.json`) in such a backup. |
| `backup.restoredSongsScans` | 10 | 1–100 | How often a restore scans for the songs it brought back, before it says which ones are missing. |
| `backup.restoredSongsScanGapSeconds` | 3 | 1–60 | The wait between two of these scans. |

## not_music_folders.json

Folder names that look like audiobooks, podcasts, ringtones or voice notes. On the first start, "Pick music folders" shows these folders unticked, with "looks like …" under them. Read by `lib/features/library_scan/not_music_folder_hints.dart`.

- `version`: file format version; must be 1.
- `folderNamePatterns`: a list of regular expressions (Dart syntax), matched without regard to case against each folder's path from the storage root (for example `Music/Audiobooks/`). The matched text is shown in the row: a folder `Ringtones` reads "looks like ringtones".
- A pattern that is not a valid regular expression is skipped. A broken file, or a different `version` than 1, means no folder starts unticked; the app still starts.
- `test/features/library_scan/not_music_folder_hints_test.dart` fails if this file has any problem.

## whats_new.json

What Settings › What's new lists: each version's changes, newest version first. Read by `lib/features/settings/whats_new/whats_new.dart`. Add a release at the top of `releases` with every user-visible change of that version, in the app's plain words.

- `version`: file format version; must be 1.
- `releases`: a list, newest first. Each has `version` (as shown, such as `"1.0"`; the newest one is also the Settings row's subtitle) and `changes`, a list of texts in the order shown.
- Each change is an object of texts by language code: `{"en": "…", "de": "…"}`. `en` is required; a language without a text shows the English one.
- A bad change or release is skipped; a broken file, or a different `version` than 1, shows no versions (the promise card still shows, and the app still starts).
- `test/features/settings/whats_new_test.dart` fails if this file has any problem.

## credits.json

The open-source libraries About › "Libraries" lists, with their licences. Read by `lib/features/settings/credits.dart`. The full licence texts of every Flutter package are on About › "All open-source licences" (Flutter collects them itself).

- `version`: 1.
- `libraries`: in the order shown. Each entry has `name` (shown as written: library names are not translated), `licence` (one of `mit`, `apache-2.0`, `bsd-3-clause`, `bsd-2-clause`, `mpl-2.0`, `lgpl-2.1`, `agpl-3.0`, `isc`, `public-domain`; the shown words are in the ARB file) and the dependencies it covers: `flutterPackages` (names from `pubspec.yaml` › dependencies) `androidLibraries` (`group:artifact` from `android/app/build.gradle.kts`) and/or `nativeLibraries` (`FetchContent_Declare` names and `add_subdirectory` folders in `android/app/src/main/cpp/CMakeLists.txt`). Several entries may cover the same native library (the Essentia build `tempokey` holds Essentia, KissFFT, Mersenne Twister, libsamplerate and Eigen).
- `licenceFile` (optional): the asset path of the library's licence text, also listed under `flutter: assets:` in `pubspec.yaml`. Its text is shown on About › "All open-source licences". Give it for everything but Flutter packages (native code, Android libraries, data) whose licence asks for its notice to ship with the app (MIT, BSD, MPL, LGPL, AGPL; TagLib ships inside its Android library, so its LGPL text is given there too); Flutter packages are listed there by Flutter itself. Vendored libraries point at their upstream licence file under `android/app/src/main/cpp/`; a notice that only exists inside a source file, or in a library fetched at build time (whisper.cpp), is copied to `assets/licences/`. The bundled fonts' licence texts are not in this file: they are listed in `fontLicences` in `lib/features/settings/credits.dart` (About shows the fonts in their own group).
- A bad entry is skipped; a broken file shows no library rows (the app still starts).
- `test/features/settings/credits_test.dart` fails if an entry is bad, if a dependency in `pubspec.yaml`, `build.gradle.kts` or `CMakeLists.txt` is not covered, if an entry without a Flutter package under an MIT, BSD, MPL or AGPL licence has no `licenceFile`, if a `licenceFile` is missing or not listed in `pubspec.yaml`, or if a font in `pubspec.yaml` has no licence text in `fontLicences`.
- When you add a dependency, add it here with its licence (from its LICENSE file or Maven POM).
## lyrics.json

Lyrics: the LRCLIB online lookup, the saved results and the lyrics view's timing. Read by `lib/data/lyrics/lyrics_config.dart`.

- A missing, wrong-type or out-of-range value falls back to its built-in default (the same values as below). The app still starts; the problems are listed in debug builds.
- A different `version` than 1 makes the app use all defaults.
- `test/data/lyrics/lyrics_config_test.dart` fails if this file has any problem. Run `flutter test test/data/lyrics/lyrics_config_test.dart` after editing.
- `titles` is how titles from videos ("Artist - Song (Official Video)") are read. Capitals, accents and punctuation don't matter in its word lists ("m v" is "M/V"), except in `channelEndings`. A missing or bad word list falls back to a very short one.
- LRCLIB's rules (https://lrclib.net/docs): name the app in the User-Agent, send requests one at a time with 200–500 ms between them, and honour `Retry-After` on 429.

| Key | Default | Allowed | What it does |
|---|---|---|---|
| `version` | 1 | 1 | File format version. |
| `lrclib.baseUrl` | `https://lrclib.net` | an `https://` URL | LRCLIB's address. Plain `http://` is refused. |
| `lrclib.getPath` | `/api/get` | a path starting with `/` | Exact lookup by title, artist, album and length. |
| `lrclib.searchPath` | `/api/search` | a path starting with `/` | Search, used when the exact lookup finds nothing. |
| `lrclib.userAgent` | `music_player 1.0.0 (open-source Android music player)` | non-empty text | Names the app to LRCLIB. App name only: never a person's name or email. |
| `lrclib.connectTimeoutMs` | 8000 | 500–120000 | Give up connecting after this long ("Couldn't reach LRCLIB"). |
| `lrclib.requestTimeoutMs` | 15000 | 500–300000 | Give up on the whole request after this long. |
| `lrclib.minGapBetweenRequestsMs` | 500 | 0–60000 | Wait at least this long between two requests. |
| `lrclib.retryAfterJitter` | 0.3 | 0–1 | Extra random wait on top of `Retry-After`, as a fraction of it. |
| `lrclib.longestRetryWaitSec` | 10 | 0–600 | A `Retry-After` up to this long is waited out and the request sent once more; a longer one ends the lookup and no request is sent until it has passed. |
| `lrclib.maxDurationSec` | 3600 | ≥ 1 | LRCLIB's longest allowed `duration`; longer songs are looked up without a length. |
| `lrclib.searchMaxDurationDifferenceSec` | 3 | 0–600 | A search result whose length differs from the song's by more than this is not used. |
| `lrclib.maxRequestsPerLookup` | 4 | 1–10 | One lookup sends at most this many requests and stops at the first good match. |
| `lrclib.wordTimesDeadlineMs` | 3000 | 100–60000 | Stop reading the word times in one LRCLIB answer after this long and use its line times or plain lyrics. Guards against broken or hostile files (anyone can publish to LRCLIB); normal ones take milliseconds. |
| `lrclib.wordTimesMaxDifferenceMs` | 500 | 0–60000 | A word-timed line is far off when it starts more than this from the nearest line in the same record's line-timed lyrics. |
| `lrclib.wordTimesMaxFarLinesShare` | 0.2 | 0–1 | Word times are not used when more than this share of their lines is far off; the line times are. In 45 records checked (December 2026), good ones had 0–17% far lines and bad ones 25–95%. 1 turns the check off. |
| `lrclib.creditLabels` | see the file | non-empty texts, lower case | What stands before a colon in lines that only say who made a song ("Artist: …"). A text with only such lines is no lyrics. |
| `titles.maxDurationDifferenceSec` | 90 | 0–3600 | Videos have intros and endings: a record with the right song and artist may differ this much from the song's length. Beyond `lrclib.searchMaxDurationDifferenceSec` its text is shown without times. In about 100 video titles checked (December 2026) the right records were up to 55 s off; one famous video is 72 s longer than its album version. |
| `titles.nameAloneMinWeight` | 10 | 1–100 | A title with only a song name (no artist, film or folder that helps) is matched by name and length only from this many Latin letters; shorter names belong to many songs. |
| `titles.nameAloneMinAgreement` | 0.6 | 0–1 | … and only used when this share of the records with that name are the same song (same artist or same words) … |
| `titles.sameLengthMinAgreement` | 0.8 | 0–1 | … and this share of those that also have the song's length. |
| `titles.closeLengthSec` | 1.0 | 0–60 | A shorter name, or one that several songs have, may differ in length only this much (never enough for a name in Chinese, Japanese or Korean). |
| `titles.closeLengthMinRecords` | 3 | 1–20 | … and it needs this many records of one song within `titles.closeLengthSec`. |
| `titles.sameWordsMinShare` | 0.6 | 0–1 | Two records have the same words when they share this much of the shorter one's. |
| `titles.asianLetterWeight` | 3 | 1–10 | One Chinese, Japanese or Korean letter counts as this many Latin ones. |
| `titles.partNameMinWeight` | 3 | 1–100 | An artist or film name shorter than this must be equal, not just part of a longer name. |
| `titles.originNameMinWeight` | 6 | 1–100 | A film or game name in a title ("Film OP Song") counts only from this many Latin letters: a short one is also a word in other names. |
| `titles.noiseWords` | see the file | non-empty texts | Brackets that hold only these words and numbers are dropped: "(Official Video)", "[4K]". |
| `titles.noisePhrases` | see the file | non-empty texts | Dropped at the start and end of a name outside brackets: "Song Official MV". Whole phrases, because "music" or "video" alone can be a song's word. |
| `titles.featuringWords` | `feat`, `ft`, `featuring`, `vo.` | non-empty texts | Start a list of guests, which is dropped. One with a dot needs it: "vo." is a guest, "Vo" is a word in other languages. |
| `titles.channelEndings` | see the file | non-empty texts, lower case | What YouTube adds to an artist's channel name: " - topic", "vevo". |
| `titles.contextWords` | see the file | non-empty texts | Mark a name as a film, game or series, not an artist: "Film OST". |
| `titles.bracketContextWords` | `from`, `from the` | non-empty texts | The same, but only in brackets: "(From Film)". "Letter from Home" is a song. |
| `titles.folderWords` | see the file | non-empty texts | The folder of a song (or its album tag) helps to find it: "Song" in the folder "Film". A name made only of these words, `noiseWords`, years and numbers says nothing ("Music", "Greatest Hits 2"). The folder's name never leaves the phone. |
| `titles.folderNameMinWeight` | 4 | 1–100 | Nor does a folder name shorter than this many Latin letters. |
| `titles.instrumentalMarks` | see the file | non-empty texts | A title with one of these gets no lyrics: nobody sings. |
| `titles.instrumentalAsides` | `karaoke`, `カラオケ` | non-empty texts | The same, but only in brackets or after a dash: "Song (Karaoke)". "Karaoke Night" is a song. |
| `titles.instrumentalBrackets` | see the file | non-empty texts | The same when it is all a bracket holds: "Song (Piano)", not "Song (Piano Version)". |
| `titles.languageVersions` | see the file | lists of non-empty texts | One list per language, with the ways titles name a version sung in it. "Song (Japanese ver.)" only gets a record with the same mark, and "Song" only records without one. |
| `cache.notFoundRememberDays` | 14 | 0–3650 | After LRCLIB had nothing, "Find lyrics online" answers "not found" without asking again for this many days. "Search again" always asks. |
| `karaoke.seekLeadMs` | 50 | 0–2000 | Tapping a line seeks to this long before its start. |
| `karaoke.currentLineToleranceMs` | 60 | 0–2000 | A line counts as current this long before it starts. Keep it above `seekLeadMs`, so a tapped line is current while paused. |
| `karaoke.followPauseMs` | 3500 | 0–60000 | After the user scrolls the lyrics, they stop following the song for this long. |
| `karaoke.currentLinePosition` | 0.42 | 0–1 | The current line's centre sits at this fraction of the lyrics view's height. |
| `gaps.minGapMs` | 4000 | 0–600000 | An empty LRC line, or a silence after a line whose end is known, shows as an instrumental gap (three dots) when it lasts at least this long. |
| `gaps.introMinMs` | 4000 | 0–600000 | When the first line starts at least this late, the song's start shows as a gap. |

## chord_progressions.json

The chord progressions the Chords view knows by name. Read by `lib/data/chords/known_progressions.dart`. A bad entry is skipped; without the file the app shows only the numbers. Run `flutter test test/data/chords/known_progressions_test.dart` after editing.

- `name`: the id of the name on screen. The words are in `chordProgressionName` in `lib/core/l10n/app_en.arb`; a new id needs its words there. Several entries can have the same name.
- `id`, instead of `name`: a common loop that musicians have no usual name for (see "Common loops without a usual name" below). It starts with `loop-`. Never change an `id` or a `name`: the user's smart playlists and backups hold it.
- `group`: where a list of all known progressions shows the name: `pop`, `japanesePop`, `cityPop`, `jazz`, `gospelSoul`, `bluesRock` or `classical` (classical and baroque). All entries with one name have the same group. It decides no names, so another group does not make the app work out all songs again.
- `alsoIn` (optional): further groups the name belongs to, such as `["cityPop"]` for the turnaround, whose `group` is `jazz`. The page "Chord progressions" shows each name once: under its `group`, or, when only some genres are picked there, under the first picked one it belongs to. All entries with one name or `id` have the same `alsoIn`. Which genres one belongs to is our reading of the sources, not a count of songs.
- A new group needs a value in `ProgressionGroup` (`known_progressions.dart`; the order there is the order on the page), its name in `progressionsPageGroup` in `app_en.arb`, and at least one entry here that has it as its `group` or in `alsoIn`.
- `steps`: the chords in the order to show, as steps of the major scale, 3 to 8 of them: `5` is major, `6m` is minor, `3*` is either, `b7` is a half step lower. Count a minor key from its relative major (A minor from C): Am–G–F–E is `6m 5 4 3`. All starting points of a loop are the same loop. Add a second entry of a name for more or other chords; the list then shows it after "Also". One that is only the same loop from another chord shows nowhere: the app writes the loop as the first such entry, and the second one only says that the name also counts when a song starts there.
- `isChain` (optional): `true` when a stretch of at least 5 steps counts too, from any step, as in the circle of fifths.
- `bars` (optional): how long each step lasts in relation to the others. Without it, any length fits. Two entries may have the same steps only with other `bars`.

### Where the names come from

Every name needs a published source that gives both the name and the chords. Add a row for a new one. The steps are counted as in the file. Compare the names of many songs before and after: a short loop such as 4-5-6m (the Aeolian cadence) is part of many others and takes their names, so it has only an `id`.

| `name` | Steps | Source |
|---|---|---|
| `axis` | 1-5-6m-4, from any of its steps | [I–V–vi–IV progression](https://en.wikipedia.org/wiki/I%E2%80%93V%E2%80%93vi%E2%80%93IV_progression) |
| `fifties` | 1-6m-4-5, 4-5-1-6m | [Open Music Theory, "Doo-wop"](https://viva.pressbooks.pub/openmusictheory/chapter/intro-to-pop-schemas/) |
| `canon` | 1-5-6m-3m-4-1-4-5 | [List of chord progressions](https://en.wikipedia.org/wiki/List_of_chord_progressions) |
| `hopscotch` | 4-5-6m-1 | [Open Music Theory, "Hopscotch"](https://viva.pressbooks.pub/openmusictheory/chapter/intro-to-pop-schemas/) |
| `marioCadence` | ♭6-♭7-1; in a minor key with a major 1: 4-5-6 | [Open Music Theory, "Aeolian cadence"](https://viva.pressbooks.pub/openmusictheory/chapter/modal-schemas/) |
| `royalRoad` | 4-5-3m-6m, also with 3 and with 2m-5-1 after it | [Royal road progression](https://en.wikipedia.org/wiki/Royal_road_progression) |
| `komuro` | 6m-4-5-1 | [Flat, J-pop chord progressions](https://blog.flat.io/jpop-anime-chord-progressions/) |
| `junjo` | 1-5-6m-3m-4-1-2m-5 (純情, "pure heart": the canon with another ending) | [亀田音楽専門学校, note 6](https://ja.wikipedia.org/wiki/%E4%BA%80%E7%94%B0%E9%9F%B3%E6%A5%BD%E5%B0%82%E9%96%80%E5%AD%A6%E6%A0%A1) |
| `turnaround` | 1-6-2-5, 3m-6-2-5 | [Turnaround](https://en.wikipedia.org/wiki/Turnaround_(music)) |
| `circleOfFifths` | 6-2-5-1; 1-4-7-3-6-2-5 | [Open Music Theory, "Circle-of-fifths"](https://viva.pressbooks.pub/openmusictheory/chapter/intro-to-pop-schemas/) |
| `twoFiveOne` | 2m-5-1 | [ii–V–I progression](https://en.wikipedia.org/wiki/Ii%E2%80%93V%E2%80%93I_progression) |
| `ragtime` | 3-6-2-5, all major | [Ragtime progression](https://en.wikipedia.org/wiki/Ragtime_progression) |
| `backdoor` | 4m-♭7-1 | [Backdoor progression](https://en.wikipedia.org/wiki/Backdoor_progression) |
| `dameronTurnaround` | 1-♭3-♭6-♭2 | [Tadd Dameron turnaround](https://en.wikipedia.org/wiki/Tadd_Dameron_turnaround) |
| `coltraneChanges` | 1-♭3-♭6-7-3-5 (C E♭7 A♭ B7 E G7) | [List of chord progressions](https://en.wikipedia.org/wiki/List_of_chord_progressions) |
| `justTheTwoOfUs` | 4-3-6m-5m-1, 4-3-6m-1 | [FaChords](https://www.fachords.com/chord-progression/just-the-two-of-us-progression/) |
| `minorTwoFiveOne` | 7m-3-6m; gospel players call it 7-3-6 | [Hear and Play](https://hearandplay.com/main/7-3-6-chord-progression-vs-minor-2-5-1-chord-progression/) |
| `threeChords` | 1-4-5 | [MuseScore](https://musescore.com/tools/chord-progression-player/i-iv-v) |
| `andalusian` | 6m-5-4-3 | [Andalusian cadence](https://en.wikipedia.org/wiki/Andalusian_cadence) |
| `mixolydian` | 1-♭7-4 | [MusicScene](https://musicscene.com.au/lessons/theory/progressions/i-bvii-iv/) |
| `aeolianShuttle` | 6m-5-4-5 | [Open Music Theory, "Aeolian shuttle"](https://viva.pressbooks.pub/openmusictheory/chapter/modal-schemas/) |
| `lament` | 6m-5-4-3m (with a major 3 it is the Andalusian cadence) | [Open Music Theory, "Lament"](https://viva.pressbooks.pub/openmusictheory/chapter/modal-schemas/) |
| `extendedPlagal` | ♭6-♭3-♭7-4-1; in a minor key with a major 1: 4-1-5-2-6 | [Open Music Theory, "Extended Plagal"](https://viva.pressbooks.pub/openmusictheory/chapter/blues-based-schemas/) |
| `twelveBarBlues` | three usual forms | [Twelve-bar blues](https://en.wikipedia.org/wiki/Twelve-bar_blues) |
| `minorBlues` | 6m-2m-6m-4-3, also with 3 at the end; 6m-2m-6m-3m-2m | [FaChords](https://www.fachords.com/chord-progression/12-bar-minor-blues/), [Premier Guitar](https://www.premierguitar.com/lessons/beyond-blues-playing-the-right-minor-blues-changes) (with 3m-2m) |
| `eightBarBlues` | 1-5-4-1-5-1-5, 1-5-4-1-5-4-1-5 | [Eight-bar blues](https://en.wikipedia.org/wiki/Eight-bar_blues) |
| `sixteenBarBlues` | 1-4-1-5-4, 1-4-1-4-1-5-4 | [Sixteen-bar blues](https://en.wikipedia.org/wiki/Sixteen-bar_blues) |
| `cityPopDescent` | 4-3m-6m-2m, also with 5 | [Chordprogressions.org](https://chordprogressions.org/progressions/ivmaj7-iii7-vi7-ii7/), [Tab-Logic](https://tab-logic.com/genres/city-pop) (with 5) |
| `stepwiseDescent` | 4-3m-2m-1 | [FaChords](https://www.fachords.com/chord-progression/stepwise-descent-to-i/) |
| `plagalSigh` | 4-4m-1 | [Open Music Theory, "Plagal"](https://viva.pressbooks.pub/openmusictheory/chapter/intro-to-pop-schemas/) |
| `creep` | 1-3-4-4m | [FaChords](https://www.fachords.com/chord-progression/creep-progression/) |
| `lydianCadence` | 2-4-1 | [Open Music Theory, "Lydian cadence"](https://viva.pressbooks.pub/openmusictheory/chapter/modal-schemas/) |
| `chromaticDescent` | 1-5-♭7-4 | [List of chord progressions](https://en.wikipedia.org/wiki/List_of_chord_progressions), "Chromatic descending 5–6 sequence" |
| `risingSun` | 6m-1-2-4 | [FaChords](https://www.fachords.com/chord-progression/house-of-the-rising-sun-progression/) |
| `folia` | 6m-3-6m-5-1-5-6m-3 (the later folia) | [Folia](https://en.wikipedia.org/wiki/Folia) |
| `romanesca` | 1-5-6m-3 (with a minor 3 it is the start of the canon) | [Romanesca](https://en.wikipedia.org/wiki/Romanesca) |
| `passamezzoAntico` | 6m-5-6m-3-1-5-6m-3 | [Passamezzo antico](https://en.wikipedia.org/wiki/Passamezzo_antico) |
| `neapolitanCadence` | ♭7-3-6m; in a minor key ♭2-5-1 | [Neapolitan chord](https://en.wikipedia.org/wiki/Neapolitan_chord) |
| `tritoneTwoFiveOne` | 2m-♭2-1 | [List of chord progressions](https://en.wikipedia.org/wiki/List_of_chord_progressions) |
| `tritoneTurnaround` | 1-♭3-2-♭2; the source has a major 2 | [Turnaround](https://en.wikipedia.org/wiki/Turnaround_(music)) |
| `aTrain` | 1-2-2m-5 | [FaChords](https://www.fachords.com/chord-progression/take-the-a-train-changes/) |
| `minorTurnaround` | 6m-4-7m-3 (in the minor key 1m-♭6-2m-5) | [Jazz Piano Master](https://jazzpianomaster.com/progressions/minor-turnaround/), the chords also on [Learn Jazz Standards](https://www.learnjazzstandards.com/blog/minor-chord-progressions/) |

Not in the list: 1-4-2-5 (Montgomery-Ward bridge) took songs from the 2-5-1; 1-4-1-5 (passamezzo moderno) and 1-3m-4 (Puff) are common chords that many songs play by chance.

### Common loops without a usual name

These have an `id` instead of a `name`, and the app shows only their numbers. They rank below every name: the finder looks at them only when the loop it picked has no name, so they take no song away from one, however short they are. A song that starts one on another step still has it. Each needs a source that lists the loop as a common one. Pages call 1-4-5-4 after different songs and styles, so it has no usual name here. Not in the list: 1-7m-3-6m-5m-1-4, common in anime songs, because it is found as the circle of fifths or the minor two-five-one in it; 1-4-5m-4, because 5m is outside the key and the same chords are 5-1-2m-1 in another key; 1-2m-4-5, because no source was found.

| `id` | Steps | Source |
|---|---|---|
| `loop-1-5-4` | 1-5-4 | [Chordsonic, count of loops in uploaded songs](https://chordsonic.com/blog/what-is-the-most-common-chord-progression) |
| `loop-4-5-6m` | 4-5-6m | [Chordsonic, count of loops in uploaded songs](https://chordsonic.com/blog/what-is-the-most-common-chord-progression) |
| `loop-6m-4-1` | 6m-4-1 | [Chordsonic, count of loops in uploaded songs](https://chordsonic.com/blog/what-is-the-most-common-chord-progression) |
| `loop-6m-5-4` | 6m-5-4 | [Chordsonic, count of loops in uploaded songs](https://chordsonic.com/blog/what-is-the-most-common-chord-progression) |
| `loop-2m-3-6m` | 2m-3-6m | [Chordsonic, count of loops in uploaded songs](https://chordsonic.com/blog/what-is-the-most-common-chord-progression) |
| `loop-1-5-6m` | 1-5-6m | [Chordsonic, count of loops in uploaded songs](https://chordsonic.com/blog/what-is-the-most-common-chord-progression) |
| `loop-6m-5-4-1` | 6m-5-4-1; the same loop as 1-6m-5-4 | [Chordsonic, count of loops in uploaded songs](https://chordsonic.com/blog/what-is-the-most-common-chord-progression) |
| `loop-1-4-6m-5` | 1-4-6m-5 | [Chordsonic, count of loops in uploaded songs](https://chordsonic.com/blog/what-is-the-most-common-chord-progression) |
| `loop-1-3-6m-4` | 1-3-6m-4 | [Chordsonic, count of loops in uploaded songs](https://chordsonic.com/blog/what-is-the-most-common-chord-progression) |
| `loop-1-3m-6m-4` | 1-3m-6m-4 | [Chordsonic, count of loops in uploaded songs](https://chordsonic.com/blog/what-is-the-most-common-chord-progression) |
| `loop-1-4-5-4` | 1-4-5-4 | [FaChords](https://www.fachords.com/chord-progression/wild-thing-loop/) |
| `loop-1-5-4-5` | 1-5-4-5 | [FaChords](https://www.fachords.com/chord-progression/i-v-iv-v/) |
| `loop-1-3m-4-5` | 1-3m-4-5 | [FaChords](https://www.fachords.com/chord-progression/i-iii-iv-v/) |
| `loop-6m-1-5-2` | 6m-1-5-2; in the major key a fifth higher the same chords are 2m-4-1-5, the loop 1-5-2m-4 | [FaChords](https://www.fachords.com/chord-progression/dorian-i-biii-bvii-iv/), [Wikipedia](https://en.wikipedia.org/wiki/Dorian_mode) |
| `loop-1-5-2m-4` | 1-5-2m-4 | [FaChords](https://www.fachords.com/chord-progression/i-v-ii-iv/) |
| `loop-1-2m-3m-4` | 1-2m-3m-4 | [FaChords](https://www.fachords.com/chord-progression/i-ii-iii-iv/), [J-Sounds](https://j-sounds.com/piano-chords/progressions/) |
| `loop-1-6m-4-2m` | 1-6m-4-2m | [FaChords](https://www.fachords.com/chord-progression/i-vi-iv-ii/) |
| `loop-3m-4-5-6m` | 3m-4-5-6m | [sakky (3456)](https://sakky.tokyo/post-3586/), [tableaf](https://tableaf.app/howto/chord-progressions/) |
| `loop-4-4m-3m-6m` | 4-4m-3m-6m or 6 | [otomo](https://otomo-music.com/chord/shinkou/), [hikigatarisuto-labo](https://hikigatarisuto-labo.jp/chord-progression/) |
| `loop-6m-2m-3m` | 6m-2m-3m | [core-ms](https://core-ms.net/2026/04/25/vocaloid-chord-progression-patterns-10/) |
| `loop-1-b3-4` | 1-♭3-4 | [FaChords](https://www.fachords.com/chord-progression/i-biii-iv/), [chordprogressions.org](https://chordprogressions.org/progressions/i-biii-iv/) |
