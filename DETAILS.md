# How Suzu works

This page is the technical side of the [README](README.md). It says how each part of Suzu works and where the code is.
Every number here is a constant in the code or in `assets/config/tuning.json`.

Paths that start with `K/` are under `android/app/src/main/kotlin/dev/musicplayer/music_player/`.
Paths that start with `lib/` are Dart (Flutter). Paths that start with `cpp/` are under `android/app/src/main/cpp/`.

Contents:

1. [How the app is split](#how-the-app-is-split)
2. [Song analysis (the AI tags)](#song-analysis-the-ai-tags)
3. [From model scores to the tags you see](#from-model-scores-to-the-tags-you-see)
4. [Beats, tempo and key](#beats-tempo-and-key)
5. [Chords: Fast and Detailed](#chords-fast-and-detailed)
6. [How chords and lyrics follow the playing position](#how-chords-and-lyrics-follow-the-playing-position)
7. [Music similarity](#music-similarity)
8. [Music map](#music-map)
9. [Search and smart playlist rules](#search-and-smart-playlist-rules)
10. [Loudness levelling](#loudness-levelling)
11. [The equalizer](#the-equalizer)
12. [The effects chain](#the-effects-chain)
13. [Save as a song file](#save-as-a-song-file)
14. [Hi-res audio](#hi-res-audio)
15. [Long mixes](#long-mixes)
16. [The queue and "Playing from"](#the-queue-and-playing-from)
17. [Suzu on your desk](#suzu-on-your-desk)
18. [Trim song](#trim-song)
19. [Memories (Your stats)](#memories-your-stats)
20. [Backups and what is stored where](#backups-and-what-is-stored-where)

## How the app is split

The screens are Flutter (Dart). Playback, the music library, the song analysis and the sound engine are Kotlin and C++.
Playback is a Media3 `MediaLibraryService` with ExoPlayer, so music keeps playing when the Flutter screen is closed.
Flutter and Kotlin talk through generated Pigeon bridges (`K/bridge/`, `lib/platform/`).
The database is SQLite through [drift](https://drift.simonbinder.eu) (`lib/data/database/`).
The AI models run on the phone with [ONNX Runtime](https://onnxruntime.ai) (CPU only). Whisper runs through
[whisper.cpp](https://github.com/ggml-org/whisper.cpp). The beat and key code is a small build of Essentia.
For the layers and the contracts between them, see [docs/architecture.md](docs/architecture.md).

The app is in 11 languages: English, German, Spanish, French, Hindi, Indonesian, Japanese, Korean, Portuguese, Russian
and Chinese. The screens take their words from `lib/core/l10n/*.arb`. Notifications, widgets and the car also run
without the screens, so Kotlin has its own words (`res/values*/strings.xml`). The app sends Kotlin the picked language,
which Kotlin keeps and uses for both (`K/language/AppLanguage.kt`).

Every Undo message has the same look and time: it fills up over 5 s, waits while you touch it, and a sideways swipe
sends it away (`lib/core/widgets/undo_snackbar.dart`).

Messages show near the bottom of the screen: above the small player and the bar on a page, and above the system bar
over a sheet, where they stay when it closes. A message over a sheet lies outside the sheet's glass scope
(`lib/core/widgets/over_sheets.dart`), so its glass shows the sheet and not the page under it. Now playing shows its own (after Shuffle or the heart) over the lower
edge of the cover, the lyrics or the chords, so they cover no button (`lib/features/now_playing/snack_bar_place.dart`).

A damaged song file must not close the app. The readers of song files are wrapped (`K/songfile/SafeExtractors.kt`): an
MP3 whose chapters lie inside each other without end counts as a damaged file, which the player skips.

Other apps can hand Suzu an audio file ("Open with"). It plays like a song but never joins the library or the play
history (see [The queue and "Playing from"](#the-queue-and-playing-from)).

## Song analysis (the AI tags)

Where in the code: `K/analysis/SongAnalyser.kt`, `PatchTagger.kt`, `MelSpectrogram.kt`, `LinearResampler.kt`,
`EssentiaModels.kt`, `HeadLabels.kt`, `LanguageDetector.kt`, `AudioDecoder.kt`, `MediaCodecReader.kt`,
`SideBySideReader.kt`, `SideBySidePlan.kt`; the job in `K/analysis/job/`.

### The steps for one song

1. **Decode.** MP3 files are decoded in the app's own process by `libmp3decoder.so` (dr_mp3; `cpp/mp3decoder/`).
   The notes in that folder say a 4-minute song took about 8 s with Android's MediaCodec and about 0.23 s with this
   library, on a Galaxy S23. Every other format, and any MP3 the library cannot open, goes to MediaCodec.
   Only the first packet goes to MediaCodec with time 0 (`DecoderInputTimes.kt`): Android's Opus decoder drops its
   pre-skip again at every packet with time 0, so an Opus song with a long pre-skip would lose part of its start.
   The audio is float and stays at the file's own sample rate.
   The background job reads M4A (AAC) and Opus songs in sections of 10 s with 3 decoders side by side
   (`SideBySideReader.kt`), because one decoder mostly waits while Android passes each packet to another process and
   back. The sections are handed on in song order, and at most 5 are held. Each decoder starts 1 s before its section and
   goes on 0.25 s into the next one. The next section is used only when both decoders gave the same samples, bit for bit,
   for that 0.25 s. Silence proves nothing, so there the overlap goes on until its sound changes, for at most 2 s.
   When a section fails or does not join, or when a jump lands more than a section too early (a file that can only be
   read from its start), the rest of the song comes from one read from start to end.
   So the later steps get the same chunks either way, with one exception: some AAC encoders (ffmpeg's does) replace
   noise by a mark, and the decoder then makes up its own noise, which differs a little with where it started. When no
   such noise falls on a join, the song is read side by side and its results can differ very slightly from one read: on
   7 songs made with ffmpeg, no score changed by more than 0.0008 and the top 3 styles stayed the same. That is too
   little to analyse songs again, so the version numbers of the parts stay as they are. Songs
   shorter than two sections, with no declared length or with a sample rate too high for sections of 6 s (at most
   1,000,000 samples each) are read from start to end. So are the songs whose decoders never agree:
   HE-AAC, and AAC files with such made-up noise on a join.
   Long Opus songs, from about 20 to 30 minutes, also end up with one read: Android keeps only 512 jump points for an
   Ogg file, so its jumps land too far off. Some types always have one read. FLAC and WAV have few, big packets, and
   several decoders were not faster. In Ogg Vorbis, Android gives the first two packets of every page the same time, so
   sections can't be joined. A raw `.aac` (ADTS) file is scanned whole each time it is opened, so once per section; the
   app takes AAC side by side only when the file's first bytes say MP4.
   Two of Android's decoders are always left for the player. The numbers are `analysis.decoders` and `analysis.sectionSeconds` in `assets/config/tuning.json`.
2. **Mix to mono.** The channels are averaged, (L+R)/2.
3. **Resample to 16 kHz.** `LinearResampler` copies Essentia's `MonoLoader` resampler (libsamplerate "linear"):
   straight-line interpolation with no low-pass filter. This is on purpose. The models were trained on audio made
   this way, and a filtered resampler would give different tags. The ratio is kept as a float32, as Essentia does.
4. **Log-mel spectrogram.** This follows Essentia's `TensorflowInputMusiCNN` front end: frames of 512 samples, hop 256,
   a symmetric Hann window, the power spectrum (257 bins), 96 Slaney-mel triangles from 0 to 8000 Hz, and
   `log10(1 + 10000 · energy)`. Frame k is centred on sample 256·k, with zero padding at both ends.
5. **Cut into patches.** EffNet reads patches of 128 frames, one patch every 62 frames (`MelPatches`). The last
   incomplete patch is dropped. A song shorter than one patch (about 2 s) fails with "too short".
6. **Run EffNet in batches of 16 patches.** Each patch gives an embedding of 1,280 numbers.
7. **Run the 11 heads on each batch's embeddings.** Each head is a small model on top of the embedding
   (`Head` in `EssentiaModels.kt`): the 400 Discogs styles, voice or instrumental, danceability, the moods
   happy, sad, relaxed, aggressive, party, acoustic and electronic, and the 40 MTG-Jamendo instruments.
8. **Average over all patches.** The song's embedding is the mean of its patch embeddings, and each head's output is
   the mean of its outputs. `PatchTagger` keeps only running sums, so memory does not depend on the song's length.
   It holds at most 10 minutes of log-mel (37,500 frames) and drops the frames no later patch needs. The comments in
   the code give the reason: a 103-minute song once held 149 MB of log-mel and ran out of the phone's heap.

The 12 models in the README are EffNet and these 11 heads. Electronic runs but is not shown.

### The other parts of the same pass

| Part | What it does | Detail |
| --- | --- | --- |
| Language | Whisper "base" (`ggml-base-q5_1.bin`) through whisper.cpp. It only detects the language; it does not transcribe. | It hears the middle 30 s of the 16 kHz audio (15 s on each side of the middle). It runs only for songs whose voice head says "voice". |
| Tempo and key | Essentia, see [Beats, tempo and key](#beats-tempo-and-key). | Starts as soon as its audio window is ready, on its own thread, so it runs beside EffNet and Whisper. |
| Loudness | EBU R128, see [Loudness levelling](#loudness-levelling). | Measured while the song is decoded, so it costs no second decode. |

Each part has a version number (`SongPart`, `AnalysisPartVersions.kt`). A song is analysed again for one part when the
app has a newer version of that part. For example a better language detector only redoes the language. A part that
fails or comes back empty keeps version 0 and the other parts are still saved.
If a file declares a wrong length, the song is decoded a second time with the real length to cut the right middle.

### The background job

`K/analysis/job/`. The job runs in WorkManager, now or only while charging, as the user chooses
(`AnalysisJobScheduler.kt`). It runs one song at a time. The model runs use 2 threads (`JOB_INTRA_OP_THREADS`),
Whisper uses 2 threads (`JOB_WHISPER_THREADS`), and tempo and key run on a third thread, so playback keeps room.
Every model leaves two of the phone's cores free (`ModelThreads.kt`): with 4 cores none uses more than 2 threads.
On battery the threads run at background priority. Results are saved 20 songs at a time (`analysis.saveBatchSongCount`),
so the labels, mixes and Home update in steps. The first steps of a new library are smaller (1, 1, 2, 4, 8 … songs), so its
first styles show at once. Results that waited while the app was closed
are saved after the scan at its start, as Android may have given the songs other ids. The job's state is kept in a private `SharedPreferences` file.
A song that fails is not tried again until the app is updated or its file changes. Two kinds are also tried once more
after each app start: a song whose file could not be opened (an SD card that was out), and a song in which Android finds
no length, as only the analysis measures it. A result of a file that has changed since, by
a trim for example, is dropped, and the song is analysed again. When the storage is full, the job tries again later. A song the app crashed on twice counts as failed, so it can't
close the app at every start (`AnalysisJobPlan.diedOn`; on Android 10 and older, where Android does not say why the app
ended, after 5 ends during the same song).

ONNX Runtime telemetry is switched off (`OrtTelemetryOff.kt`).

## From model scores to the tags you see

Where in the code: `lib/data/logic/labels.dart`, `mood_instrument_tags.dart`, `song_facts.dart`;
the numbers are in `assets/config/tuning.json` under `labels`.

- **Style.** The 3 best of the 400 styles are saved (`STYLE_COUNT` in `SongAnalyser.kt`). A song counts under a style
  when the style is among its 3 best and its score is at least 0.1. 16 style names exist under two groups, such as
  Disco under Electronic and under Funk / Soul. The app shows each as one style, and every fix covers both.
  Genres show in plain words everywhere ("Film, games and stage" for Stage & Screen; `genreName` in
  `lib/core/l10n/genre_name.dart`). Saved labels, rules and backups keep the model's names, and the search boxes for
  styles find a genre by both.
- **Voice.** The song "has vocals" when the voice head's best class is `voice`.
- **Moods.** The six moods each show when the score is at least 0.7. The strongest of relaxed, happy, sad and
  aggressive always shows, even under 0.7. A song that is both Sad and Relaxed shows only Sad, because nearly
  every sad song also scores as relaxed.
- **Instruments.** A tag shows when it is among the 3 highest of the 40 scores and the score is at least 0.3.
  The four guitar kinds all count as Guitar.
- **Language.** Shows only for songs with singing, and only when Whisper's probability is at least 0.7.
- **Energy.** `(danceability + happy + aggressive) / 3 − relaxed / 3`. Song info says "Calm" below 0.0 and
  "Energetic" above 0.25. BPM is not part of it.
- **Tempo words.** "slow" below 90 BPM, "medium" below 130, "fast" from 130.
- **Your stats** counts the songs under each mood that shows, most songs first. A song can count under several moods.
- **Fixes.** When the user taps "Wrong?", the fix is saved on its own (tables `LabelFixes` and `TagFamilyFixes`).
  The raw model scores stay in the database. Every screen reads the tags after the fixes.

## Beats, tempo and key

Where in the code: `cpp/tempokey/` (the native library), `K/analysis/EssentiaTempoKeyDetector.kt`,
`K/analysis/EssentiaSound.kt` (one sound inside the library), `K/analysis/TempoKeyNative.kt` (its functions),
`K/analysis/MiddleWindow.kt`, `K/analysis/chords/EssentiaBeatFinder.kt`, `K/analysis/chords/SongBeats.kt`,
`lib/data/chords/beat_grid.dart`, `steady_tempo.dart`, `smooth_tempo.dart`.

### Where the beats come from

`libtempokey.so` is a small build of Essentia 2.1b6 (AGPL-3.0) with KissFFT. Only the 32 algorithms it needs are
compiled (`cpp/tempokey/README.md`). The app gives it a mono signal block by block while the song is decoded, so no
array of the whole song is made in the Java heap; the library holds the sound at 44.1 kHz until it is freed. It does
three things:

1. Resample to 44.1 kHz with Essentia's `Resample` (libsamplerate, sinc medium quality), as `MonoLoader` does.
2. For BPM and key only: keep the middle 600 s when the song is longer than 600 s (`TempoKeyDetector.MAX_SECONDS`).
3. `RhythmExtractor2013` with `method="multifeature"` gives the beats ("ticks"), the BPM and a confidence.
   `KeyExtractor` with `profileType="edma"` gives the key and its strength.

It always gives an answer, also for silence (738 BPM, "A minor" with strength 0). So a song analysed on the phone gets
no tempo when the number is outside 20 to 400 BPM, no key when its strength is 0 (no pitch was heard), and neither
when it is silent (`TempoKey.isUsable`, `lib/data/queries/unusable_tempo_keys.dart`).

Essentia's [multi-feature beat tracker](https://essentia.upf.edu/reference/std_BeatTrackerMultiFeature.html) listens to the song in several ways, for example for where the sound gets louder and
where new notes start. Each way gives its own guess of the beats. The tracker keeps the guess that the others agree
with most.

Songs longer than 600 s are cut for the chord beats in pieces (`SongBeats.kt`): pieces of 600 s that overlap by 10 s.
Two pieces meet at the beat nearest to the middle of their overlap that both heard (within 70 ms), so no beat is lost or
there twice. The song's key is the key that most of its time has. A piece is at most as many samples as 600 s at
48,000 Hz, so a long hi-res file gets shorter pieces. One piece at a time is in native memory: at most 106 MB (600 s at
44.1 kHz).

### Tidying the beats for the chord views

The tracker's beats are not perfectly even. `beatGrid` in `lib/data/chords/beat_grid.dart` makes a grid of beats for the
chord boxes and the position bar:

1. Drop beats before 0 or after the song's end. Drop a beat that is less than 200 ms after the one before
   (more than 300 beats a minute is a mistake).
2. **Mend slips.** The tracker can lose a beat for a few beats or find one too many. There the gaps are about 1/n
   longer or shorter than the tempo around them (more than 10% off the median gap of the 16 beats on each side).
   If the stretch is a whole number of beats within 10%, the tempo before and after it is the same within 3%
   (median of 8 gaps on each side), the stretch is filled with that many even beats. A real change of tempo stays.
3. **Steady or drifting?** The grid tries `steadyBeats` first and falls back to `smoothBeats`, which also gives the
   beats at a start or end where the music leaves the steady tempo.
4. Fill any hole with even beats in the tempo near it (holes longer than 2 s between beats are not used to work out
   the tempo; with no usable gap the beat is 600 ms).

**A song that keeps one tempo** (`steady_tempo.dart`). A straight line `time = start + number × period` is fitted to 24
beats, then to twice as many around them until it holds the whole song, each time to the beats within 40 ms of it. This
is done from 12 places of the song, and the line with the most beats in **runs** wins. A run is at least 8 beats in a
row on the line: single beats near it, as in an ending where the tracker slides past it, do not count. The tracker often
goes over to the off-beats for a long part of a song, and back. Such a part keeps the tempo, so a run half a beat off the
line counts too, but only when no more than 8 beats lie between it and the runs beside it: a band that slides away from
the line needs longer. The beats of the line are where the tracker found most of them. The steady part
starts with the longest run and goes on to both sides as long as the beats between the runs, or up to the start or end of
the song, are only a mistake of the tracker. The song is steady when all of these hold:

- at least 16 beats were heard;
- the steady part is at least half of all the beats;
- at least 80% of it is in runs, and no more than 2% of its beats are a little out of step (more than 40 ms, but in a
  stretch that never gets a quarter of a beat off);
- it does not drift around the line: the mean distance of 48 beats from it is at most 8 ms for half of such groups.

Then every beat of the steady part is put exactly on the line, so every bar takes the same time.

**Mistake or music?** (`loose_beats.dart`). Beats off the line are the music itself, and follow what was heard, when:

- the song slows down: at least 4 gaps that grow steadily, by 8% or more, without one big jump (not at the start);
- they have another tempo, more than 6% from the song's, that is regular for 32 beats of the song (eight bars of four);
- they are played freely at the start or the end: half the gaps differ from the one before by more than 6% of a beat;
- they leave the line for more than 16 beats but never get a quarter of a beat off it (slow drift);
- they go on for more than 64 beats of the song.

All else is a mistake of the tracker, and the line goes on through it: wandering, or a tempo of its own in an intro, a
break or a fade-out. The heard beats alone cannot tell a fade-out from a real short ending in another
tempo. Under eight bars it counts as a mistake, so such an ending gets even beats in the tempo of the song.

**A song that speeds up, slows down or drifts** (`smooth_tempo.dart`). Each beat is moved onto the steady tempo of the
beats around it: a window of 8 beats on each side (17 beats), the nearest weighing most (tricube weights), fitted
three times with weights that drop to 0 for a beat 60 ms or more from the fitted line (bisquare weights). The shift is
scaled by how many beats of the window follow one tempo ("support"): with less than 0.4 of the weight the music is
moving freely (rubato) and the heard beat stays; from 0.8 the beat is fully on the tempo; in between it is part of
the way, so the two meet smoothly. A beat never moves out of order. Slow drift and sudden changes of tempo stay.

## Chords: Fast and Detailed

Where in the code: `K/analysis/chords/` (`ChordAnalyser.kt`, `FastChords.kt`, `ChordMiniNetwork.kt`, `DetailedChords.kt`,
`TsumugiNetwork.kt`, `TsumugiDecoder.kt`, `ChordGrid.kt`, `ChordSearch.kt`, `RepeatedBars.kt`, `ChordTiming.kt`,
`ChordJobs.kt`), `lib/data/chords/`. How the two model files are made: `tool/chords/`.

Both models run under ONNX Runtime. The user picks Fast or Detailed in the app, per song (table
`SongChordPicks`) or as the default. Without its own pick a song shows Detailed once it has it, also while Fast is the default. Chord jobs run one at a time, in the order asked, but a Fast job goes before a Detailed one:
a running Detailed song pauses for it and goes on after. If Android stops the work, a Detailed song goes on from its
finished windows. Chords that finish while the app is closed are kept in memory and saved when it opens again; if Android
ended the process first, they are worked out again on the next press. Results are saved per song and model (table `SongChordResults`), together with the model's version
and the song's length. A trim deletes the song's chords, so they are made again. When the file changes while its chords are being
worked out (also only its tags or cover), nothing of that work is saved and the song starts again by itself.

**All songs at once** (`K/analysis/chords/library/`, `lib/data/library_chords/`, `lib/features/settings/all_chords/`):
Settings > AI features > "Analyse chords for all songs" works out the Fast or Detailed chords of every song that has none
of that kind. Songs over 1 hour (`libraryChords.longestSongMinutes` in `tuning.json`) and songs without a known length are
left out; playing one and opening Chords still analyses it. The list of songs is on disk and each result is a file until the app has saved it, so the run goes on
after the app is swiped away, ended by Android or the phone restarts. It makes room, also in the middle of a song, for the
chords of a song the user opens and for the song analysis, and keeps "Analyse only while charging". A song that can't be
analysed is tried once per run. A song on which the app crashes twice is left out until the next app update. The time in the
sheet is the length of the music x this phone's measured speed (after 3 songs), before that x `fastWorkPerMusic` or
`detailedWorkPerMusic`.

Both start the same way: decode, find the beats and the key with Essentia (see above), and resample with a clean
Kaiser-windowed sinc resampler (`SincResampler.kt`, about 100 dB). This is not the unfiltered resampler of the song
analysis: the chord models were trained on well-filtered audio.

### Fast: ChordMini BTC

- Sound: mono at 22,050 Hz. A stereo song is averaged and then multiplied by √2, because the model was checked with
  (L+R)/√2 and the decoder's mono is (L+R)/2.
- Features: a constant-Q transform (the same maths as librosa's `cqt`, from C1) with 6 octaves of 24 bins = 144 bins,
  hop 2,048 samples, then `ln(value + 1e-6)`, then scaled with the model's training mean (−2.3697538) and spread
  (1.9627079).
- The network takes 108 frames at a time and gives a score for each of 170 classes in every frame. Classes 0 to 167 are
  12 roots × 14 kinds (`m`, major, `dim`, `aug`, `m6`, `6`, `m7`, `mM7`, `M7`, `7`, `dim7`, `m7-5`, `sus2`, `sus4`).
  168 is "unknown chord" and 169 is "no chord". Both look the same on screen.
- Windows overlap by half (stride 54 frames). Each window's scores are smoothed in time with a Gaussian over 9 frames,
  the second half is added to the next window's first half, and each frame takes its best class.
- The network runs while the song is decoded, a window as soon as its features are there, and the features are then freed.
  The note changes that the snapping needs are worked out as soon as a piece of beats is known, and their table is freed
  too. So a song of any length needs the same memory, and gets the same chords as with everything kept.
- Equal neighbours are joined into segments. A frame is centred on its time, so a segment starts half a frame earlier.
  Chords shorter than 0.5 s are dropped, and their time goes to the chord after them.
- **Snapping to the beat** (`ChordTiming.snap`). The places where a chord may change are the beats and the middle of
  each beat. Each change moves to the place within 0.3 s that has the best score: the amount the notes change there
  (from a chroma table, `NoteTable.kt`: how different the notes are just before and after) times
  `exp(−(distance / 0.2 s)²)`, so a nearer place wins over a farther one. Chords that are shorter than 50 ms after the
  move are removed.
- The ONNX session uses 2 threads, so the music keeps playing. Its memory arena is off, so memory goes back after each run.
- A song takes seconds. The progress is 99% listening, network and beats, and 1% the song's last windows (`FAST_LISTEN_PART`).

### Detailed: Tsumugi Chords

- Sound: stereo at 25,600 Hz (left and right resampled on their own), in frames of 1,024 samples = 25 frames a second.
  A mono song uses the same sound for both sides.
- The network takes a window of 250 frames (10 s). Only the middle 168 frames (6.7 s) are used, because the network
  knows least about a window's edges: 41 frames on each side are left out.
- Besides the sound it is told about the beats and the key, for every frame: 11 numbers for the beats and 25 for the key.
  The beat numbers are a 1 on the frames of a beat and of a bar's first beat, the phase between two beats (sine and
  cosine), and how long ago the last beat was and how long until the next one (on a log scale up to 8 s). The key numbers
  are a 1 for the key (12 major, then 12 minor) and one for "known".
- **First beats of bars are guessed.** Essentia gives no downbeats, so every 4th beat is taken, starting with the one of
  the first four beats where the notes change the most on average (`SongRhythm.guessDownbeats`).
- The network gives three outputs per frame: `detail` (62 qualities × 12 roots + "no chord"), `bass` (12 notes + none)
  and `boundary` (how likely a change is).
- **Bars that repeat share what was heard** (`RepeatedBars.kt`). Two bars match when they sound alike and the two bars
  on each side of them do too, also in another key. Each bar is mixed with the bars that repeat it.
- **Where a chord may change** (`ChordGrid.kt`). The candidates are every beat, every beat cut in halves, thirds and
  quarters, and every frame where the network's `boundary` is a local peak above 0.2. Each candidate also gets a place
  in the bar (4 beats × 7 places in a beat, or "off the grid").
- **Searching the best row of chords** (`ChordSearch.kt`, a semi-Markov search). A chord runs from one candidate to
  another. Its score is what the network heard in its frames, how common its length is (in 12 length steps) and its
  place in the bar, how well it follows the chord before it (a table from the model), and how well the bass fits.
  Bass notes that are not in the chord cost extra. The search uses Tsumugi's own settings.
- A chord is spelled with one of the 62 qualities (such as `m7(9)`, `7(b9)` or `M7(9,#11)`). Qualities that have the
  same notes share a family; the root and quality that the frames favour are picked inside the family.
  For `aug` and `dim7` the roots that give the same notes (Caug = Eaug = G#aug) are compared.
- **Cleaning up.** A chord that opens with another bass for less than 1.25 beats and then moves to its root is joined
  into the plain chord. Two chords in a row over the same bass, with different roots, where one has all the notes of
  the other, are joined into the one that the frames favour.
- When the bass differs from the root it is a slash chord, such as C/E.
- A song up to 10 minutes (15,000 frames) is decoded in one piece. Longer songs are cut into pieces of 10 minutes that
  overlap by 30 s (750 frames), and two pieces meet at the chord change nearest to the middle of the overlap that both
  have. Memory stays the same.
- The ONNX session uses 4 threads (2 on a phone with 4 cores): 6 or 8 were no faster on a phone with 8 cores, only
  hotter. Its arena and memory pattern optimisation are off: with them on, one window
  takes 1.4 GB instead of 0.8 GB (the comment in `TsumugiNetwork.kt`). The network file is read straight from the APK
  (kept uncompressed there) so it is not copied into the heap.
- The Detailed decode needs the beats at each window, so the song is decoded twice: once for the beats and the key,
  and once for the network. A song takes a few minutes. The progress is shared 10% for the first decode and 90% for the rest.

### From chords to the boxes on screen

`lib/data/chords/chord_timeline.dart` makes a `ChordTimeline` from the saved chords and the beat grid: no holes, no
overlaps, from the start to the end, and never the same chord twice in a row. A chord or a hole shorter than a quarter
of a beat (0.25) goes to the chord before it. Each chord keeps its real start and end in beats (2.5 is half way through
the third beat). For the Table style, a chord takes the boxes from the beat nearest to its start; half way between two
beats goes to the earlier box.

Shapes for guitar, ukulele, bass and piano come from tables (`lib/data/chords/chord_shape_tables.dart`,
`chord_shapes.dart`). The chords move with the Pitch setting: with Pitch at +2 semitones, a C is shown as a D. A capo
then takes its frets off what the hand holds (`shown_chords.dart`, `chords_settings.dart`).

**Numbers in the table.** "In the table" in the sheet Chords view (Overview › Table) has three choices: "Chords" (at
first), "Both", with each chord's Roman numeral under its name, and "Numbers", with the numeral in the name's place
(`lib/data/chords/chord_numerals.dart`): upper case for major, lower case for minor and diminished, then the kind of
chord, such as V7, ii7, vii° or ii7♭5. The bass note of a slash chord is left out. They
count from the same key as the numbers of the chord progressions below: in C minor, Cm is i, E♭ is III and A is ♯VI.
Where those count from a key a fifth away, which the line under the seek bar names ("in C major"), the table does too.
Pitch never changes them. A song without a key has none, and its table shows the names.

**Notation.** "Notation" in the same sheet is for every chord name and numeral of the app (`ChordNotation` in
`lib/data/chords/chord_quality.dart`): "Cmaj7, Cdim" (at first) or "CM7, C°", the short signs of jazz: maj7 is M7, dim is
°, m7♭5 is ø and aug is +. The rest, such as m7, sus4 and 6, is the same in both, and so is what the screen reader says.

### Chord progressions

Where in the code: `lib/data/chords/progression_finder.dart`, `progression_phrases.dart`, `progression_steps.dart`,
`progression_times.dart`, `progression_numbers.dart`, `known_progressions.dart`; the names in
`assets/config/chord_progressions.json`; the numbers under `chordProgressions` in `tuning.json`.

The chords view names the chord progression that a song repeats, for example "1-6-2-5 · Turnaround": a loop, a chain or
a phrase. It is worked out from the song's saved chords when they are shown; no analysis starts. The rules are strict on
purpose, because a wrong name is worse than none.

- **Steps of the scale.** Each chord is counted as a step of the major scale. A minor key is counted from the major key
  with the same notes (A minor as C major), because the key finder often mixes the two up; this way the names stay
  the same. Without a key nothing shows. The same chord again with another bass or a 7th is one step, and a chord
  shorter than 1 beat (`shortestChordBeats`) counts as part of the chord before it.
- **The key a fifth off** (`progression_key.dart`). The key finder sometimes gives the key a fifth too high or too low.
  When a song has no progression in its own key and at least 10% more of the chord time fits that other key, a
  progression with a usual name there shows. The progressions, their numbers and the sentence "Each
  number is a step of the … scale" use it. Example: a song that repeats Gm–C–F–Dm and was detected as C major gets
  1-6-2-5 in F major. The key is named in brackets ("1-6-2-5 · Turnaround (in F major)"), and the sheet says why. The key
  shown for the song stays C major, and a key with other notes in Song info always counts.
- **Numbers on the screen** (`progression_numbers.dart`). They count from the key that Song info shows, also after the
  user corrected it; without one, from the key found with the chords. In a minor key 1 is its own first note and the
  steps are those of the natural minor scale: Cm–A♭–E♭–B♭ in C minor is 1-6-3-7, and an A major chord there is ♯6. In a
  minor key a progression is written from 1 where its name allows that start; the circle of fifths and a loop without a
  usual name always are. A corrected key changes neither the names nor which loops show. Lists that belong to no song
  (Filter songs, smart playlist rules) keep the major numbers.
- **One way to write each progression.** A song shows a progression as the page "Chord progressions" lists it, also when
  it starts the loop from another chord: Am–F–C–G in C major is 1-5-6-4, "Axis progression". Its marks still begin where
  the song starts the loop, on the Am. The written form is the first entry of the name in the file that is the same loop
  (`mainFormOf`). The list (`progressionFormsOf`) has a second one, after "Also", only for more or other chords, such as
  the royal road with 2-5-1 after it, and the same forms in a minor key. It leaves out minor forms that have no 1 and
  need a ♭ or ♯, such as the Mixolydian vamp's. A loop of the song's own is written from where the song starts it.
- **Loops.** A loop has 3 to 8 chords. It counts where it goes round at least twice in a row, with at most one wrong,
  missing or extra chord a round.
- **Chains.** A stretch of a chain, such as the circle of fifths, has at least 5 chords. It is always
  written as in the list, 1-4-7-3-6-2-5, and each stretch plays from the chord where it is heard.
- **Enough of the song.** One loop shows when it covers at least 45% of the song's time with chords (`minShare`). When
  none does, two loops (a verse and a chorus) show when each covers at least 25% (`minSecondShare`) and both together at
  least 65% (`minShareTogether`). At most two show.
- **Phrases.** Only when no loop or chain shows. A phrase is a progression with a usual name that has 4 or more chords,
  or is a 2-5-1 (also the minor one, and 2-♭2-1). A chain and a progression with a fixed number of bars, such as the blues, are
  none. It shows when it comes back at least 4 times whole without a mistake (`phraseMinRounds`) and these rounds cover
  enough of the time with chords: 10% for one of 4 or more chords (`longPhraseMinShare`), 20% for a 2-5-1
  (`phraseMinShare`). The one that covers most shows, but a longer one that contains it wins when it has more than half
  as many places: 6-2-5-1 with 9 places wins against 2-5-1 with 14. At most one shows, and each round has its own mark.
- **Names.** `chord_progressions.json` has 42 names in 64 entries, for example the axis progression (1-5-6m-4), the
  turnaround, the canon, the 12-bar blues and stretches of the circle of fifths (at least 5 chords). One loop can have
  other names from other starting chords, so where the loop starts decides the name. When another start is about as
  likely, only the numbers show, as the list writes the likeliest name. Each name has a group, such as jazz, and can
  belong to more, for a list of all of them; groups decide no names. The source of each name is in
  `assets/config/README.md`.
- **The heart of a loop** (`progression_hearts.dart`). A loop of the song's own that has a whole progression with a usual
  name in it shows as that one: 4-1-2-5-1 as 2-5-1, "Two-five-one". Each whole round then has its own mark, as for a
  phrase, and the limits are those of a phrase. The progression must be at least 60% of the loop's chords, and have a
  chord besides 1, 4, 5 and 6m: loops play those four in all orders, so 1-5-6m-4 is in many by chance. One that the user
  made stays, and no name shows twice.
- **Common loops without a usual name.** 21 more, such as 1-4-6m-5 and 1-5-4, have only an id
  (`hasUsualName` is false), and the screen shows only their numbers. The finder looks at them last, when the loop it
  picked has no name, and from any starting chord; the song shows it as the list has it. So they never take a song from a name; they only make such a loop
  one that Filter songs and smart playlists can find. On its card such a loop has "No name". Of the loops with a chord outside the key only those of this list show, such as 1-♭3-4. One that is on no list
  says instead that it is this song's own loop; one with chords outside the key does not, because its key may be wrong.
- **Outside the key.** A loop without a name shows under the seek bar only when all its chords fit the song's key. When
  they don't, the key is often wrong. The sheet "Chord progression" and Song info then still show the loop with its
  numbers, counted from the song's key with flats and sharps, and say that the key may be wrong, so the numbers may be
  off. That sentence goes once the user has corrected the key to one that all the chords fit. A phrase shows instead.

The progression shows on one line between the two times under the seek bar, where nothing else moves for it. A tap on
the line opens the sheet "Chord progression", and Song info has a card with the same content: of two loops, the one
heard first is on top. A song with both Fast and Detailed chords shows what either of them has, so up to four loops, and
the page scrolls (`songDetectionProvider`). A loop that both have is there once; one that only one of them has says
"Detected with Fast chords only". The line under the seek bar goes by the chords on screen, and by the other ones only
when those on screen have no progression. Each loop has a thin line of the whole song with a mark for each place where it plays. A tap on a
mark, or near it, plays the song from the start of that place, also when it is paused. If another song plays, the tap
starts this one there: at its nearest copy in the queue, or alone when it is not in the queue. The loop that plays has
"Playing now"; where there is only one card, only the words under the line say it, such as "Playing from 0:00". The card
also says that nothing repeats or that the chords are not analysed yet, when there is no line to tap. It reads the saved
chords once the sheet has stopped moving and never starts an analysis. Where the line does not fit, the name goes first,
then the whole line. It follows the song (`ProgressionTimes`): other chords for up to 12 beats (`longestBreakBeats`)
keep the progression before them (at the start of the song, the one after them); a longer part with other chords shows
none. No break around a phrase is filled: it shows only while one of its rounds plays. The chords view tells the line
which chord plays now, so the two change in the same frame.

**The user's own progressions** (table `own_progressions`; `own_progression.dart`, `own_progression_finder.dart`,
`own_progressions_repository.dart`) are a name and 3 to 8 steps, each major, minor or either, counted on the major
scale. They are looked for only in what the progressions with a usual name leave of a song, so they never take a song
away from one. They are looked for before phrases. They may have chords outside the key. The same chord twice in a row
is one step. A loop with a usual name can't be added, from any starting chord. One that the user made
before a new version of the list knew its loop keeps its name and its songs: it takes the place of the usual one. A common loop without a name can: the
song then has both ids, so older rules on that loop keep their songs. A change of the steps works all songs out again,
as a change of the known progressions does; a new name does not. A rule or filter that only holds deleted ones matches
no song, also with "is not", and says why. They show by their name everywhere, with "Yours" on a song; a deleted one
that a rule or filter still holds is "Deleted progression". The page "Chord progressions" (`lib/shared/progressions/`)
lists them before all that Suzu knows, with their numbers and how many songs have each. Buttons at its top pick genres
(`GenreButtons`, not saved): a progression shows once, under its main genre, or under the first picked one it belongs to
(`alsoIn` in the file). With genres picked the user's own do not show, as they have no genre. Every group starts with
those that most songs have, then goes from A to Z (`sortedBySongs`); the counts from when the page opened decide, so no
entry moves while songs are worked out, and one made meanwhile goes on top. A change and a delete have Undo; Undo of a
change never overwrites a later one and never takes a name or a loop that another own one got since.
The editor checks the loop at each tap and counts the songs that would repeat it; the next tap cancels that count.
While songs still wait for their progressions, no page says that none has one.
Home's tile "Chord progressions" opens the page without a song. The tile and the page show the same number, how many
progressions with a usual name the songs have (`detectedProgressionCountProvider`), and the tile stays without one until
it is known. Home asks for it only after its first picture. While no song has chords, the page has a row that opens
"Analyse chords for all songs"; with the AI features off that run waits, so the row is not there.

**Finding songs by progression.** Filter songs and the smart playlist rule "Chord progression" need the names of every
song with chords. Working them out for 650 made-up songs takes about 0.8 s on a laptop, reading stored ones about 0.01 s,
so the names are stored (table `song_progression_results`; `library_progressions.dart`,
`library_progressions_repository.dart`). A background isolate fills in what is missing. New chords delete the old names,
and a change of the finder, the known progressions or their numbers makes all songs count as missing. They keep their
old names until the new ones are there, so counts, filters and rules don't go empty after a change of the user's own
progressions; one that was just made shows no count yet, and "is not" it matches no waiting song. Until a song has any
names, neither "is" nor "is not" matches it. Meanwhile the lists say that more songs may come. Export waits for the
names. The car keeps its last list of a smart playlist that needs them, also after a restart, and gets all other changes
meanwhile. Play takes the songs on screen, which all match. A song that can't be worked through counts as
one without chords: neither "is" nor "is not" matches it, and nothing waits for it. If the whole update fails, nothing waits for it. The next change of
songs or chords, the next start and an export try again; the car never does. When an export's try fails too, it writes no
file. A song has the progressions of both its Fast and its Detailed chords, whichever it shows. Only songs whose chords were already worked out can match. The list has all
of the user's own first (the newest on top), then those of `chord_progressions.json` that songs have: the ones with a
name, then the common loops as their numbers alone ("1-4-6-5"; two loops with the same numbers add "major 3" or "minor
3"). In both parts the one most songs of the whole library have is first, also in a playlist. One that shows never moves
while the sheet is open, so one that is worked out meanwhile comes last (`ProgressionOrder`). The page and the editor open
over the sheet (`progressionPagesProvider`), so its picks are still there after Back.

## How chords and lyrics follow the playing position

Where in the code: `lib/features/now_playing/lyrics/lyrics_position.dart` (`FollowedPosition`),
`lib/features/now_playing/chords/song_follower.dart`, `lib/features/now_playing/lyrics/synced_lyrics_view.dart`.

The player sends its position on every change and every 500 ms while playing. The chord box and the lyrics need it on
every frame. Following each report would make beats and words go fast, slow, fast. The code comments say why: the
position comes through a `MediaController`, which only hears the real position every 3 s and guesses in between.
It jumps about 30 to 75 ms ahead every 3 s and falls back about 200 to 240 ms every 15 s or so.

So the view runs its own steady clock at the playback speed, and each report only nudges it:

- **Between reports** the view moves on at the playback speed, but never further than 750 ms past the last report
  (`maxPositionLead`), so a late report cannot let the lyrics run ahead.
- **Nudging.** Each report moves the clock's "idea" of the song position by the share of the difference that the time
  since the last report is of 6 s (`reportTrustTime`). So one noisy report moves it very little.
- **Catching up.** The shown position closes the gap to that idea at the pace of one frame's share of 2 s
  (`catchUpTime`), and never runs more than 1.5% faster or slower than the song (`maxCatchUpRate`, under 8 ms on a beat
  of half a second), and never backwards.
- **Jumps.** Play, pause, another song, a seek, a speed change and a difference bigger than 300 ms
  (`maxEasedCorrection`) jump at once.
- **Settling.** For 1.5 s after a jump (`settleTime`) the reports are trusted more and closed quickly (within 500 ms,
  at one frame's share of 250 ms, up to 50% faster or slower), because the first report after play can be 300 ms off.
- **Clocks.** The time of a report is put on the animation ticker's clock by their monotonic time stamps. If the two
  differ by more than 2 s, the report counts as read at the last frame.

The same `FollowedPosition` is used by the chord views and the lyrics view, with the playback speed from the speed and
pitch setting. The chord progression line under the seek bar takes the chord view's current chord, so it needs no
clock of its own. It shows all through the song: in a part without a progression the last one that played stays
(`ProgressionTimes.nearest`).

The lyrics view finds the current line as the last line that starts at or before the position, plus a small tolerance
(`lyrics_timing.dart`). A word fills from 0 to 1 as `(now − start) / (end − start)`. A tap on a line seeks a little
before its start so the first word is heard from the beginning.

### Where lyrics come from

`lib/data/lyrics/`, `K/lyrics/`. Lyrics can come from the file's own tags (for MP3, the ID3 frames USLT for plain lyrics
and SYLT for timed ones), from an `.lrc` file with the same name in the same folder, or from the online lookup the
user starts with "Find lyrics online". The numbers are in `assets/config/lyrics.json`.

The online lookup is [LRCLIB](https://lrclib.net) (`lrclib_client.dart`). It sends at most 4 requests per lookup
(`maxRequestsPerLookup`), waits at least 500 ms between requests, and honours `Retry-After`. With an artist tag it
first asks for the exact song by title, artist, album and length, then it searches. What leaves the phone is the
title, the artist, the album tag and the length. A file without an album tag gets its folder's name as the album from
Android; that name can be private, so it is used only on the phone, to judge the answers.

Many files carry a video or download title, such as "Artist - Song (Official Video)", "01 Song", "Song | Film OST" or
"Song by Artist". Rules clean these names (`title_parts.dart`, `title_readings.dart`): they drop noise words
("official", "lyrics", "hd" and others, in several languages), guests and track numbers, and split the names at
separators, quotes, brackets and words such as "OP". A title can be read in more than one way, best first. A reading
that cuts a name in two ("Stand" by "Me") counts only while no record has the whole name. Names are read up to 300
letters, so a very long name cannot hold the lookup up.

A record must have the song's exact name and one more thing (`title_match.dart`, `song_judge.dart`). The name is checked
the same way with and without an artist tag: "Home" never gets the words of "Coming Home", "Song (Japanese Ver.)" never
those of "Song", and "Song (Pt. 2)" never those of "Song" or "Song (Pt. 1)" ("Pt. 2", "Part 2" and "Part II" are the same).
The one more thing is:

- its artist is named in the title or in the artist tag, or its album is the film or game that the title names; its
  length may then differ by up to 90 s, but its times are used only within 3 s;
- or its length is within 3 s, and its album or artist is the song's album tag or folder (general folder names such
  as "Greatest Hits" or "Disc 1" never count);
- or no artist is named anywhere, the name is long enough to be rare (at least 10 letters, where an Asian letter counts
  3), its length is within 3 s, and at least 60% of the records with that name, and 80% of those that also have the
  length, are the same song.

When the artist tag names somebody else, the film, the album and the folder count for nothing. An instrumental title
("Song (Instrumental)") never gets the words of the sung song.

Word times are read under a 3 s deadline. They are not used when more than 20% of their lines start more than 500 ms
away from the nearest line of the same record's line-timed lyrics; the line times are used then.

## Music similarity

Where in the code: `lib/data/logic/embedding_codec.dart`, `similarity.dart`, `more_like_this.dart`, `sound_mixes.dart`,
`kmeans.dart`, `shuffle_orders.dart`, `mix_guesses.dart`, `home_mix_pick.dart`,
`lib/features/player_bar/player_controller.dart`; numbers in `tuning.json`
(`moreLikeThis`, `mixes`, `queue`).

### Embeddings

The embedding is the mean of EffNet's patch embeddings, 1,280 numbers per song. It is saved as little-endian float32
(5,120 bytes) in the database. It is named `discogs-effnet-bsdynamic-1`, and backups carry that name: results of two
models cannot be compared.

All embeddings are loaded into one flat block (`EmbeddingMatrix`). Each row is scaled to length 1, so the dot product of
two rows is their cosine similarity. One pass over the block gives a song's similarity to every other song. Heavy work
runs in a background isolate, so the screen stays smooth. The block is kept in memory. It is loaded again when it does
not hold exactly the songs that are present, so a deleted song is never offered and comes back with Undo.

### More like this

`buildMoreLikeThisQueue`. Each next song gets the score

`0.5 × similarity to the song you started from + 0.5 × similarity to the last song in the queue + a random amount up to 0.02`

and the best score wins (`seedWeight`, `lastSongWeight`, `randomness`). Songs among the last 5 played are skipped
(`recentlyPlayedSongCount`). The next song never shares an artist or an album with the last one, unless no other song
is left. The "More like this" sheet shows 5 songs (`sheetSongCount`). The empty queue's "Play more like this" adds 20.
The words next to a song in the sheet come from the similarity: "Very close match" from 0.85, "Close match" from 0.70,
"Loosely similar" below.

### Sound mixes

`buildSoundMixes`. Spherical k-means on the unit-length embeddings, with 8 groups (`mixCount`) and 50 rounds (`iterations`):

1. Pick 8 start centres. The first is a random song, and each next one is picked with a chance proportional to its
   squared distance from the nearest centre so far (k-means++). A fixed random seed (`randomSeed`, 0) keeps the mixes the
   same between runs.
2. Put each song in the group of its most similar centre.
3. Move each centre to the normalised mean of its songs. A group that ends up empty keeps its old centre.

Each mix is then described: its songs are sorted by closeness to the centre, its energy is the mean energy of its songs,
and it is "Calm" when that is below 0.0, otherwise "Energetic". Up to 3 example songs are taken from the most central
ones. An example is skipped when it is longer than 600 s, when its file name has a medley word ("medley"), or when it is
0.97 or more similar to an example already taken. A mix with fewer than 3 songs is shown nowhere. A style or language is
named on a mix only when at least 5 of its songs have it.

Home picks mixes by how close each is to the mean of the last 5 songs played, with a bonus for calm mixes late at night
(22:00 to 06:00: +0.1 for calm, −0.1 for energetic) and a penalty of 0.15 for a mix Home showed yesterday.

### Shuffle by similarity

`similarityOrder`. The order starts with the song you name (`startSongId`), goes on from the songs that play before it
(`followsSongIds`: the one playing now and the ones added after it, which are not part of the order), or starts with a
random song that has tags. It is built in three steps:

1. Each next song is picked at random among the 3 remaining songs most similar to the one before
   (`similarityShuffleTopCount`; 1 would always take the most similar). This goes on until 30% of the songs are left
   (`similarityShuffleFitInPercent`). Many of those fitted nowhere so far, and in one row at the end they would jump
   between unlike songs.
2. The songs left over are taken in random order. Each goes between the two neighbours where it fits best: where its
   similarity to both, minus the similarity those two have to each other, is highest. None goes after the last song, so
   the odd songs do not gather at the end.
3. Copies of songs that have a place go in last, far from them (see below).

Almost no jumps between unlike songs are left. A song that is unlike everything else goes where it disturbs least, and
that can be beside another such song.

The same song listed twice, or two files of one recording, are kept far apart, also from the song playing now. Nothing
sounds as similar to a song as its own copy, so a copy that was only kept from coming next would often come two songs
later and feel like a repeat. Two songs count as one recording from a similarity of 0.97 (`duplicateSimilarity`, the
limit the mixes use too). Such a copy is set aside as soon as the first of them has its place. At the end it goes to the
place where it fits best among those that are at least half as far from the others as the farthest place there is. So a
second file of the song playing now comes in the second half of the list. No song is left out.

Ties go to the earlier song in the list, so one random seed always gives one order. Songs without AI tags go at the end
in random order. Plain shuffle is a random order with each song once.

To stay fast with thousands of songs, all songs are first compared through a short version of each embedding: 128
numbers, made by adding up its 1,280 values in groups with fixed random signs. Only the 48 best are then compared with
the full embeddings. `tool/shuffle_benchmark.dart` measures how smooth, how varied and how fast the orders are.

The whole order is built once, when shuffle starts, in a background isolate (`similarityOrderInBackground`), and sent
to the player in one call.

Turning shuffle on in the middle of a list mixes the whole list (`PlayerController.setShuffle`): the song that plays goes
on, the songs the user added to play next stay right after it, and then come all other songs of the list, also those that
stood before it. Shuffle by similarity goes on from the last song in front of them. Switching between the two kinds of
shuffle puts only the songs still to come in a new order, so the songs heard in this shuffle do not come again. A song
the user removed from the queue stays away. A song that is not in the list and was already heard stays before the one
that plays; a song never comes right after itself when another one can stand between.

Working out the order can take a moment, and the queue can change meanwhile: you add a song, or the next one starts. So
the app looks at the queue again before it changes it (`shuffle_work.dart`). When it is no longer
the same, it works the order out again, at most 3 times; after that it keeps the last order, leaves out the songs that
are gone and puts new ones last. The last look and the change happen in one go: anything else that changes the queue waits its
turn (`queue_edits.dart`), so no edit is lost or hits another song. Songs you add while a list you play shuffled is being prepared come along into that
list. When you start another list meanwhile, the order is dropped and that list plays.

Turning shuffle off puts the list's own order around the song that plays (`list_order.dart`): the songs before it in the
list stand before it, the later ones follow, whichever were heard. This also holds for a list that was started shuffled.
A song that is in the list twice goes back to both of its places; the one that plays counts as the first copy not heard
yet. When a song plays that is not in the list, the list goes on after the last song of it that was heard; with none
heard, all of it follows. Songs the user added to the end stay after the list.

Both changes set the songs before and after the current one with one call (`replaceAroundCurrent`), and the current one
is not loaded again.

## Music map

Where in the code: `lib/data/music_map/` (the rules), `lib/features/music_map/` (the town and the list),
`lib/data/settings/map_parts_store.dart`; the numbers under `musicMap` and `moreLikeThis` in `tuning.json`.

The map shows the library as a small town. Each neighbourhood is one kind of music: a style (such as J-pop) or a whole
genre (such as Pop). It needs the AI features, because it is built from the tags of the song analysis.

### Which neighbourhoods there are

A song belongs by its best style (the AI's first guess, or what is left of it after your fix). Long mixes and songs that
could not be analysed have no place; songs still to analyse wait. A song with no style, or of the genre "Non-Music", is
in "Other music".

- A style gets a neighbourhood of its own when it has at least 3 songs and at least 3% of the songs on the map
  (`partFromSongs`, `partFromShare`). Every other song is in the neighbourhood of its genre. A style with the same name
  as its genre never gets its own.
- A style that has a neighbourhood keeps it while it has 2 songs and 2% (`partStaysFromSongs`, `partStaysFromShare`),
  so the town does not change with every new song.
- The town has at most 24 neighbourhoods (`mostNeighbourhoods`). Genres with songs left over always have one, and styles
  get the places that remain. In a full town, a waiting style takes the place of the smallest one when it has 3 times
  its songs (`partSwapTimes`).
- While more than 10% of the songs are still to analyse (`splitMostNotYetShare`), this choice stays as it was. So with
  nothing saved yet, the town has genres only.

The choice is made once each time the map opens. While it is open, songs can move between neighbourhoods (after a scan,
a delete or a tag fix), but the set of styles stays. A card "New in your town" names the styles that got a
neighbourhood since you last saw it; the first town has no news.

### The town

- **Where things are.** Each genre has a fixed spot it would like to be at, and a style sits beside its genre, in a
  direction that comes from its name (`town_tuning.dart`). The patches are then moved until none touches another. All
  random shapes use fixed seeds, so the same music gives the same town.
- **Sizes and houses.** A patch with more songs is larger. It has 2 to 12 houses, and never more than it has songs. The
  houses stand for its most played songs, and the house of the song playing lights up.
- **Order of songs.** The most played songs come first. Songs with the same number of plays are ordered by a fixed hash
  of their id, so one album does not fill the front.
- **Inside a neighbourhood.** A tap shows at most 24 of its songs as floating round covers, at least 48 dp wide, and
  "and N more", which opens all of them as a list. Fewer covers show when they would not fit. The covers can be dragged
  and push each other.
- **Playing.** A tap on a cover plays that song at once, then adds up to 39 songs like it from the whole library
  (`moreLikeThis.mapSongCount`, 40 with the first), chosen as in "More like this", without long mixes.

### Walks

A walk plays songs from several neighbourhoods in turn. Draw a line over the town, or pick the stops in a list. A stop
is added where the line enters a neighbourhood. The stops give one song each in turn, most played first, until the walk
has 60 songs (`walkSongs`) or they run out. So a walk has at most 20 stops (60 / `walkLeastSongsPerStop`), and two or
more are needed. A tap on a cover of a song in the shown walk plays the walk from that song. A walk can be saved as a
playlist.

### What is stored

The town is not stored; it is built from the tags and play counts each time. The settings keep two lists of style names:
the styles with their own neighbourhood (`musicMap.parts`) and the ones you were told of (`musicMap.seenParts`), so a
backup carries the town to a new phone. "Playing from" keeps the name of the neighbourhood, or the names of the walk's
stops.

With the AI features off, the card on Home is hidden and nothing is loaded for the map. Before any song is analysed, the
page says so and shows how far the analysis is. With only one neighbourhood there is no walk.

## Search and smart playlist rules

### Search

Where in the code: `lib/data/logic/fuzzy_search.dart`, `search.dart`, `search_fold.dart`, `romaji_kana.dart`,
`typo_distance.dart`; numbers under `search` in `tuning.json`.

- Every typed word must match a word of some field (title, artist, album, folder, playlist or label name, lyric line).
- Text is folded first: accents and case are ignored, also an accent stored as a sign of its own after its letter (names
  from a Mac). Japanese and Korean letters stored in parts are joined, here, in the Library's name filter, in "Add songs"
  and in sorting (`joined_letters.dart`). Matching files to playlist files and backups ignores only the common accents, so that
  fewer files with different names look the same.
- Per typed word, the best match counts: a word start (the start of the whole field scores 4, a word inside the field
  scores 3), then a match inside a word (2), then a word one typo away (1; at the start of a word 0.8).
  The typo rule only applies to typed words of 4 or more letters and allows 1 edit: a wrong, missing, extra or
  swapped-neighbour letter. A typo match on the start of a longer word covers at least 3 letters.
- A match in the main field (title, name, lyric line) gets +0.5. A match in a song's folder name counts for half
  (`folderWeight`).
- Romaji also matches kana ("hotaru" finds ほたる). Korean initial consonants match whole syllables ("ㅅㄹ" finds 사랑),
  and a Korean last syllable that is still being typed matches too.
- Results are ordered: all words at a word start first, then inside a word, then typo matches, and then by count, score
  and text.
- It is fast because each distinct word of the library is folded once and kept with where it occurs. A query checks
  every distinct word once, not every song. Typo checks run only after a cheap check of the letters.
- When the library changes while Search is open, the results stay until the new ones are there. Deleted songs leave at
  once.
- Lyrics are searched 600 ms after the last key press, and show at most 200 lines.

### Smart playlist rules

Where in the code: `lib/data/logic/smart_rules.dart`, `smart_rule_matching.dart`.

- A smart playlist is a list of rules. A song must match every finished rule. An unfinished rule is ignored. With no
  finished rule every song matches.
- There are 17 rule fields: the AI tags first (style, mood, energy, instrument, tempo, key, vocals, language), then chord
  progression, then the user's files and listening (artist, album, folder, year, length, rating, favourite, plays). While no
  song has chords, chord progression is greyed in the sheet "Add a rule".
- Inside one rule, any of its values is enough, unless the rule asks for all of them. "is not", "has no" and "is not in"
  match the songs that have none of the values.
- A rule on AI tags only matches analysed songs, and it uses the tags after the user's fixes. A song with no value for
  a number rule (no BPM, no year) never matches it. A rule on chord progressions only matches songs with chords, also
  with "is not". A progression this app does not know stays in the rule and matches no song.
- While the AI features are off, a smart playlist without an AI rule works as always. One with an AI rule stays on the
  Playlists tab, greyed out: its page and menu let the user edit, rename or delete it, but it does not play or export, and
  the car, Search and "Export all playlists" leave it out (`SmartPlaylist.worksWith`).
- The rule "Length" is one slider with two handles (`length_scale.dart`, numbers under `smartLength` in `tuning.json`):
  15-second steps up to 10 minutes, 5-minute steps up to an hour. A handle at its end sets no limit. "Longer than" and
  "Shorter than" leave out the time they name; "3:00 to 5:00" includes both. Lengths count in whole seconds, as shown. A
  song of unknown length never matches.
- The rule sheet lists every value the rule has, also one that no song has any more (with 0 songs), so it can be
  unticked.
- The rules are saved as JSON in the `smart_playlists.rules_json` column: `{"version":1,"rules":[…]}`.
  A rule never names a song by its id: styles are full labels or a whole family, languages are codes, folders are the
  song's `relativePath`. So rules survive rescans and backups. A rule this app cannot read (a newer field) is dropped.
- The matching code is pure, so it can run in a background isolate. The matches keep title order.

## Loudness levelling

Where in the code: `K/analysis/R128Loudness.kt` (the measurement), `K/sound/SongLevelling.kt`,
`K/sound/ReplayGainTags.kt`, `K/sound/SongLoudnessLookup.kt` (the gain), `K/sound/SongLoudnessStore.kt`,
`lib/app/wiring/song_loudness_sync.dart`.

**Measuring.** While a song is analysed, `R128Loudness` computes its integrated loudness in LUFS (ITU-R BS.1770-4 /
EBU R128). It is plain Kotlin, not libebur128. It follows libebur128 and pyloudnorm:

- K-weighting: a high shelf (1681.97 Hz, +4.0 dB) and a high-pass (38.1 Hz), designed for the song's own sample rate.
- Blocks of 400 ms every 100 ms. Only one number per 100 ms is kept, so the song is never held in memory.
- Channel weights: 1.0 for left, right and centre, 1.41 for surround channels, and the LFE channel is left out.
- An absolute gate at −70 LUFS, and a relative gate 10 LU below the mean of the blocks above the absolute gate.
- A silent song, one shorter than a block, or one with NaN samples gives no loudness.

**Levelling during playback.** For each song the player takes the first value that exists:

1. the ReplayGain track gain from the file's tags (ID3 TXXX, a Vorbis comment, or an iTunes atom), as
   `−18 LUFS − track gain`;
2. the loudness the phone measured;
3. an assumed −14 LUFS, so an unknown song changes little.

The gain is `target − song loudness`, limited to between −20 dB and +10 dB. The targets are Quiet −18, Normal −14 and
Loud −11 LUFS (`sound.loudnessTargetsLufs`). Each output has its own setting. A gain change glides over 30 ms, so it
never clicks. The peak limiter catches the peaks of any boost (see below).

**Soften loud parts** (`K/sound/LoudPartSoftener.kt`, off by default, per output, only with levelling on). Levelling
gives a song one gain, so a chorus that is 8 dB louder than the verse stays 8 dB louder. This switch listens to the
loudness of about the last 1.5 s (K-weighted, as in the measurement) and turns down what is more than 0.5 dB above the
target: 4 dB above that become 1 dB. It turns down over about 0.5 s and comes back over about 3 s, so it does not follow
single drum hits or the beat. It never makes anything louder, both channels get the same gain, and what is below the
target comes out bit for bit as without it. Preamp, equalizer and effects don't change what counts as loud. A new song,
a repeat and a seek start afresh; a new speed goes on. All its numbers are in `SofteningRule`, each with its reason.

Because loud parts weigh most in a song's average, a long chorus is only 2 to 3 dB above the target and comes down by
about 1 dB. A short loud part in a softer song is further above it and comes down by 3 to 4 dB.

**What Song info shows.** The Loudness card says how loud the song is and what levelling does to it on the output in
use: "−22.5 LUFS. Loudness levelling makes it 8.5 dB louder on Phone speaker, to reach your target of −14 LUFS
(Normal)." It speaks only of levelling, with a note under it while Soften loud parts is on. What is heard can differ, because the equalizer changes the volume too (see
Auto preamp below). Kotlin works the numbers out with
the player's own rules (`K/sound/LevelledSongReader.kt`), also for a song that is not playing: it reads the file's tag
with Media3's extractors, then uses the same loudness lookup and gain as playback. A test plays a tone through the
player's sound step, with the equalizer flat, and checks that the gain shown is what levelling does to it.

The player looks a song's loudness up when the song starts, so a song measured while it plays keeps its old gain until
it starts again, and the card says so when the difference is 0.05 dB or more. "Can’t be measured" comes from the
analysis job, which remembers the songs and parts that failed in this build of the app (`failed` and `failedParts` in
`K/analysis/job/AnalysisJobPlan.kt`). It does not remember why, so the card names every reason: silent, too short or
damaged. A failed song that waits to be measured again shows "Not measured yet". Such a song has no tags either, so in
place of them the sheet says "Can’t be analysed", not "Not analysed yet". The card asks again when the output,
the switch or the target changes, and when this song is measured, fails, is queued again after it failed, or gets
another file; not for other songs. It is there before the answer, at the usual height for a song the phone has measured
or has not. It still grows for a song that has a ReplayGain tag but was not measured, because only the answer knows of
the tag. Its words are in `lib/features/now_playing/song_loudness_wording.dart`, its look in `song_loudness_card.dart`
and `song_loudness_scale.dart`.

**Where the player finds the measured loudness.** The playback service also runs while Flutter does not, so it keeps
its own copy of each song's loudness, by the song's MediaStore id, in `SharedPreferences` (`SongLoudnessStore`). The
analysis writes it as soon as a song is measured, and a restored backup fills it in. The database keeps a copy too
(table `SongAnalysis`). `SongLoudnessSync` sends the database's values to the player when the app starts and whenever
the tables `Songs` or `SongAnalysis` change, and it sends only the values that differ from the last ones sent. So when
Android gives a song a new MediaStore id, the player gets the song's loudness under the new id, and the song is not
measured again. An id that no longer has a loudness in the database is removed from the player's copy, because Android
may give it to another song. After a trim the old loudness is taken out of both copies, because it was the whole song's;
until the song is measured again it counts as not measured. `song_tempo_sync.dart` does the same for each song's BPM (the analysis's, or the one the user set),
which the delay effect uses; it also listens to the user's tag fixes, and it sends the whole list when any value
changed.

## The equalizer

Where in the code: `K/sound/` (`SoundAudioProcessor.kt`, `EqCurve.kt`, `Biquad.kt`, `FilterCascade.kt`,
`PeakLimiter.kt`, `SoundAudioProcessorChain.kt`, `OutputRules.kt`), `lib/data/sound/`
(`eq_math.dart`, `autoeq_index.dart`, `sound_edits.dart`).

### The audio chain

The sound step is the last step of ExoPlayer's audio chain: silence skipping, then Sonic (speed and pitch), then the
sound engine. For each frame it does:

preamp and levelling gain → equalizer filters → effects → peak limiter

"Skip silence" works only at a song's start and in its last 15 s. Silence is what stays under -60 dBFS for at least 1 s
(of the song, at any speed), so soft music, fades and the rests between notes are played in full; 1 s of each silence stays
(up to 2 s at the start of a song that follows another one). The values and their reasons: `sound/SkippedSilence.kt` and
`playback/EdgeSilence.kt`.

It reads 16-bit or float audio at any rate and any number of channels, and it always sends float, so boosts keep
their detail until the limiter. It is always on, even when it has nothing to do, because switching it off would need a
reconfigure and that is a gap in the music. New settings come from any thread and are picked up at the next buffer.
Gains glide over 30 ms, and a new curve crossfades from the old one over 20 ms.

### The curve

The filters run in this order (`EqCurve.filtersOf`): the AutoEq headphone correction, the Bass shelf, the Treble shelf,
then the user's points.

- **Bass** is a low shelf at 105 Hz and **Treble** is a high shelf at 8 kHz. Both have Q 0.7.
  Each goes from −12 to +12 dB in steps of 0.5 dB (`gainLimitDb`, `gainStepDb`).
- **Advanced** points are peaking filters, up to 10 (`maxPoints`), with a Q from 0.3 to 10. A new point starts at Q 1.4.
- A filter within 0.001 dB of 0 changes nothing, so it is left out.
- Filters are biquads from Robert Bristow-Johnson's "Audio EQ Cookbook". They run in transposed direct form II with
  double-precision state, because float state hisses and drifts on low shelves at 44.1 kHz.
- **Auto preamp.** The curve is measured at 181 log-spaced points from 20 Hz to 20 kHz at 48 kHz, whatever the song's
  rate. The preamp is minus the curve's peak, rounded up to 0.5 dB, so the loudest frequency stays at 0 dB. A peak under
  0.05 dB needs none. The user can set it by hand (−15 to +6 dB). The same maths gives the "may clip" warning on the page.
- The presets (Flat, Bass boost, Vocal, Treble boost, Classical, Late night) are lists of points in `tuning.json`.
  An edit by hand makes the preset Custom, unless it ends at just what a preset has.

### Per output

The settings belong to the output the music plays on (`OutputRules.kt`): the phone speaker, wired headphones, USB,
and each Bluetooth device by its name (so two pairs of headphones are tuned apart), plus any other kind of output.
Switching output switches the settings.

### AutoEq headphone corrections

`assets/autoeq/autoeq.json` holds 8,850 headphone models from the [AutoEq](https://github.com/jaakkopasanen/AutoEq)
project (MIT), built by `tool/autoeq/build_autoeq_asset.py` from one commit of AutoEq. Each model has a name, a maker or
source, a kind (over-ear, in-ear or earbud), a preamp and a list of filters (`PK` peak, `LSC` low shelf, `HSC` high
shelf). The file is read only when "Find your headphones" opens, in a background isolate. The search shows at most 50
results. The chosen model's filters run first in the curve.

### The peak limiter

`PeakLimiter.kt` is a look-ahead limiter that never lets a sample past full scale. Each frame gets the gain it needs on
its own (ceiling divided by its peak). The smallest of those over the next 2 ms is held, may only rise slowly (release
100 ms), drops at once, and is averaged over the 2 ms. The output is the input delayed by 2 ms times that average.
Every value in the average was at most the delayed frame's own needed gain, so the output stays at or under the ceiling.

### Speed and pitch

Speed goes from 0.5 to 2.0 in steps of 0.05 (`speedPitch.speedStep`), and pitch from −6 to +6 semitones in
steps of 0.1 (`speedPitch.pitchStep`); the − and + beside the Pitch slider move it one step. Pitch never changes the speed. They run in Sonic, before the sound engine.

With "Pitch follows speed" on, the pitch moves with the speed, like a record: 12 × log2(speed) semitones, so 0.85× is
−2.81 semitones (`SpeedPitch.recordPitchOf` in `lib/data/playback/speed_pitch.dart`). Then the player resamples and
does not time-stretch.

Switched off, the pitch stays where it was, exactly (−2.81, shown as "−2.8 st"), and no longer moves with the speed. The
Pitch slider then moves it in its steps of 0.1. At 0.5× that is −12 semitones, further than the slider goes: its drop
stays at the end, and the number says the real pitch.

## The effects chain

Where in the code: `cpp/effects/` (read `cpp/effects/README.md`), `K/sound/EffectsStep.kt`, `EffectsEngine.kt`,
`TileMeanings.kt`, `lib/data/sound/effects_*.dart`; numbers under `effects` in `tuning.json`.

The effects are native code in `libeffects.so`. They run between the equalizer and the limiter. The order is:

compressor → lower the vocals → stereo width → lo-fi → chorus → flanger → phaser → 8D → delay → reverb → filter →
loudness correction

The reasons for the order (from the folder's notes): the compressor comes first so it evens the song itself and not the
echoes the others add; 8D comes before the echoes and the reverb, so the sound moves inside the room instead of the room
moving; the filter comes last, on the whole sound with its echoes and reverb, like a DJ's filter. An effect that is off
does not run, so the sound is bit for bit as it was.

- **Libraries.** [DaisySP](https://github.com/electro-smith/DaisySP) (MIT) gives the chorus, the flanger, the one-pole
  filter and the delay line. [CloudSeedCore](https://github.com/GhostNoteAudio/CloudSeedCore) (MIT) gives the reverb.
  Both are changed a little (the notes list how, for example buffers sized by the settings and no use of `rand()`).
  The compressor, 8D, filter, phaser and the rest are the app's own code.
- **Any sample rate.** Every effect is tuned in seconds and Hz, for any rate from 8 to 384 kHz.
- **Reverb.** Three rooms (small room, stage, hall) with standard decays of 0.2, 1.2 and 3.1 s. The decay can go from 0.2
  to 8 s. A new decay, pre-delay or size builds a new reverb that crossfades in; the other settings glide while playing.
- **Delay in time with the beat.** The delay time is counted in beats (1/4 to 1 beat in the screens), so it uses the
  song's BPM from the analysis (`SongTempoStore`). 8D can also be rounded to whole bars of the song, at least one bar
  (4 beats) a circle. The notes say that a tempo that is no number, or outside 20 to 400 BPM at half to twice the
  speed, is played as 120 BPM.
- **Loudness correction.** Each effect makes the song a bit louder or quieter, so a table or a measured formula
  (`loudness_correction.h`) takes that back. The notes say that at the end of every setting the level stays within
  1.5 dB of the plain sound on a test song and on pink noise.
- **Ready-made sounds** (Slowed + reverb, Nightcore, Vaporwave, Lo-fi, Old radio, Dreamy, Cathedral, Sing along) are
  lists of effect amounts, knob values and a speed in `tuning.json` (`effects.readyMade`). Slowed + reverb (0.85×),
  Nightcore (1.25×) and Vaporwave (0.75×) change speed with "Pitch follows speed" on: like a record, the pitch moves
  with the speed, so the player resamples and never time-stretches.
- **8D** in a mono file: a file with one channel plays with one channel, except while 8D is on. Then the channel goes to
  both ears and the steps work on two channels. Because Media3 fixes the channel count when it is set up, switching 8D
  on during a mono file asks the output to configure again, which makes a short break in the music, only at that switch
  (`StereoSwitchingSink` in `SoundRenderersFactory.kt`). A song counts as mono when it has one channel, or two that
  stay the same for 3 s (`MonoDetector.kt`).

### Your sounds

Where in the code: `lib/data/sound/own_sound.dart`, `own_sounds.dart`, `own_sounds_codec.dart`, `effects_state.dart`,
`effects_controller.dart`, `lib/data/playback/speed_pitch.dart`, `lib/features/sound/effects/`; the numbers under
`effects.ownSounds` in `tuning.json`.

In "EQ & FX" the user can save what is set as a sound of their own, under "Your sounds". A sound holds the effects that
are on, with their rooms and knobs, and a speed and pitch. It never holds the equalizer, because the equalizer belongs
to each output.

- **Speed and pitch.** The sheet sets them with the same sliders as the player (`speed_pitch_sliders.dart`). 1× and
  0 st are no part of a sound: a slider moved back there takes the value out of the sound. A sound's speed and pitch
  play in place of the user's own, which are kept: the user's own play while the main switch is off, and they come
  back when another sound is picked that sets no speed or pitch (`SpeedPitch.lentTo`).
- **Saving.** What the save button does depends on what is set (`SaveMode` in `effects_state.dart`). A ready-made sound
  as it is can be copied ("Copy"). A ready-made sound that was changed, or effects set by hand, can only become a new
  sound; the ready-made one stays as it is. One of Your sounds that was changed can be saved into it or as a new sound.
- **Changed, and back.** A sound that was changed has a dot. Once everything it sets is back as it was (amounts, knobs,
  room, speed and pitch), the dot goes and the sound is the picked one again (`_withKnownSource` in
  `effects_controller.dart`); after a drag, when the finger lets go. The mark on an effect's tile compares its knobs with
  the sound's too, or with the standard when the sound does not use that effect.
- **Rename and delete** come with Undo, which still works after the sheet is closed. A name has at most 30 letters
  (`mostNameLength`), and its length shows from 20 letters (`nameCountFrom`).
- **Where they are kept.** In the app's settings, so they are in backups too. A restore takes the backup's sounds; a
  backup made before Your sounds existed keeps the phone's own (`backup_service.dart`).
- **The main switch.** There is no Clear button. With the switch off, the song plays with none of the effects and at
  the user's own speed and pitch; the sound's effects, speed and pitch stay set for when it is on again (`setOn` in
  `effects_controller.dart`). Picking another sound replaces what is set. A tap on the sound that is picked clears it,
  or, while the switch is off, turns the switch on.

## Save as a song file

Where in the code: `K/songfile/` (`SongFileMaker.kt`, `SongFilePipeline.kt`, `SongFileKind.kt`, `SongFileTags.kt`,
`SongFilePublisher.kt`, `SongFileTail.kt`, `SongFileRoom.kt`), `cpp/mp3encoder/`, `lib/features/song_file/`.

It makes a new file that sounds like the song plays now: the effects, speed and pitch, and, if you tick "Add your
equalizer too", the equalizer of the output in use. Levelling, softening of loud parts and Skip silence stay out,
because they are ways of playing. The sound is taken when the save starts, so later changes do not reach the file. The
original song is only read.

### The steps

1. **Decode** the song, in pieces.
2. **Change the sound** with the same code as the player: speed and pitch (Sonic), then the equalizer, the effects and
   the peak limiter, as fast as the phone can.
3. **Ring out.** Echoes and reverb that still sound at the song's end go on until they are quiet, at most 10 s in all,
   with a 0.2 s fade at the end. With lo-fi (whose hiss never gets quiet) the length is worked out from the settings.
4. **Encode** into a file in the app's private storage.
5. **Copy the tags** into it, then copy it into the folder.

### What comes out

There is no quality choice: each type has one setting.

| The song | The new file |
| --- | --- |
| MP3 | MP3, 320 kbps (written by [LAME](https://lame.sourceforge.io), because Android has no MP3 encoder) |
| FLAC, or M4A with ALAC | FLAC |
| WAV | WAV |
| M4A with AAC | M4A, 256 kbps (mono: 128) |
| Ogg Vorbis or Opus | Opus, 192 kbps (mono: 96), 48 kHz; Android has no Vorbis encoder |

- **Sample rate.** FLAC and WAV keep the song's rate. MP3 and M4A keep 32, 44.1 and 48 kHz; another rate becomes
  44.1 kHz when that is a whole multiple of it, else 48 kHz.
- **Bits.** A FLAC or WAV made from more than 16 bits stays at 24. When the phone's decoder or encoder can't do that,
  the save starts again with 16. M4A with ALAC always gives 16 bits.
- **Not saved:** surround (more than 2 channels), other types, Ogg songs on Android 9 and older or without an Opus
  encoder, FLAC and ALAC on Android 8.1 and older (its FLAC encoder loses the last block). A song whose decoder stops
  more than 0.5 s before its stated end fails, so a damaged song is never "Saved".

### Tags and cover

Tags and pictures are copied with the new title (the file name). Values that would be wrong for the new sound are left
out: ReplayGain and other loudness values, fingerprints, ISRC and encoder names, the tempo when the speed changed and
the key when the pitch changed. Times in synced lyrics are moved to match the speed. After writing, the app checks that
Android can still play the file and that the sound was not touched; if not, it tries with fewer tags. A WAV gets no
tags.

### The file name and the folder

The file goes to Music/Suzu, or to a folder you pick. Android 9 and older need a picked folder. The sheet fills in the
title plus "(Edited)" (in the app's language), or "(Edited 2)" and so on when that is taken. A name has at most 120
characters and 255 bytes, and no file is ever written over. The sheet says whether the library looks in the folder.

### No half files

The file is made in private storage, after a note of it is on disk. It is copied into the folder under a temporary name
and gets its own name only when whole. A failed encode or a cancel removes everything. When only the copy failed, the
finished file is kept, so "Try again" only copies (unless the song changed). What an ended app left behind is deleted
before the next save or at the next start, and you are told once.

The save runs in WorkManager, one at a time, so it goes on when you leave the app.

### Length, room and memory

- A WAV holds at most 4 GB. An M4A holds at most 3 hours at 48 kHz, because its index stays in memory until the end. A
  card formatted as FAT32 takes no file of 4 GB or more.
- The phone needs room for twice the new file plus 16 MB; a card needs it once.
- The song is never whole in memory: it goes through in blocks of at most 4,096 frames.

## Hi-res audio

Where in the code: `K/sound/HiResAudioRenderer.kt`, `FloatDecoderRule.kt`, `SoundRenderersFactory.kt`.

- The audio sink takes float, so a 24-bit, 32-bit or float song reaches every step as float. A 16-bit song stays
  16-bit until the sound step.
- Float is asked from a decoder only for FLAC files with more than 16 bits per sample, and only from Android's own
  software FLAC decoders (`c2.android.flac.decoder`, `OMX.google.flac.decoder`). The comment in the code gives the
  reason: some other decoders claim float but still send 16-bit (seen on a Galaxy S23 with Android 16:
  `c2.sec.flac.decoder`), and that played as float is loud noise.
- If a decoder sends sound that no FLAC decoder can make, the song fails before it is heard, the decoder is remembered
  (it survives restarts) and gets 16-bit from then on, and playback goes on.
- MP3, AAC and 16-bit FLAC have nothing above 16 bits to keep, so they play bit for bit as before. WAV and AIFF need no
  decoder: the sink gets the file's own samples.

## Long mixes

Where in the code: `lib/data/logic/long_mix.dart`; the numbers under `longMixes` in `tuning.json`.

A file that holds many songs (an hour-long mix) cannot be given one tempo, key or style. A file is a **mix** when it is
longer than 20 minutes (`minMinutes`) and its title or file name also has a mix word ("mix", "medley", "playlist", "bgm",
"album", "collection", and about two dozen more, in English, Japanese, Korean and Chinese). A word covers its longer
forms ("mix" covers "mixes"). The word "ost" counts only as a whole word, because it hides in "most" and "ghost".
The user's answer to "Mix or one piece?" in "Wrong tag?" always wins over the rule.

For a mix, Tempo and Key show "Mix". Tempo and key filters and smart rules skip it, the delay effect uses its usual
120 BPM, and Home rows never use it.

The analysis keeps memory flat for long files: tags use the streaming patch tagger, tempo and key use only the middle
600 s, the language uses the middle 30 s, and loudness streams.

## The queue and "Playing from"

Where in the code: `K/playback/SavedQueue.kt`, `SavedQueueKeeper.kt`, `QueueResumption.kt`, `SavedQueueRestoreLink.kt`,
`PlaybackService.kt`; `lib/features/player_bar/player_controller.dart`, `lib/data/settings/playback_session_store.dart`,
`lib/app/wiring/playing_playlist.dart`, `lib/core/navigation/list_place.dart`, `lib/features/mixes/mix_wording.dart`.

The queue lives in the Kotlin playback service, so it outlives the Flutter screens. The app keeps what only it knows
about the queue ("Playing from", the kind of shuffle, the list's own order and the songs the user added) in its
settings (`PlaybackSessionStore`, key `player.session`). This stays on the phone: a restore does not bring it.

### A song picked outside a list

A tap on a song in Search (also a line of lyrics), in Recently played, Most played or "More like what you played" on
Home, or on the top song in Your stats plays that song in the middle of the whole library
(`PlayerController.playFromLibrary`). So does Play on a song file you just saved, and a chord progression of a song
that is not in the queue any more. "Playing from" says "Whole library", the next songs follow by title, and both kinds
of shuffle take every song. The library is read once and goes to the player in one call. A list with a name of its own
keeps its songs: a playlist, Favourites (also its row on Home), a sound mix, an album, an artist, a folder, a style, a
filtered Library, a neighbourhood of the music map, Memories and Your notes. In the car, a song found by search still
plays alone, and a song of Recently played goes on through that list.

### Lists started from the car

Android Auto and the widget's Shuffle all fill the queue in the service, also while the app is closed. The service then
tells the app which list it was (`K/extras/QueueReplacements.kt`), so "Playing from" and shuffle work as if you had
started it in the app. When the app is not running, it gets this at its next start. Until then it is kept in a small
file, `queue_replacement.json`, because Android can end the service in the meantime.

### After Android ends the app

Android can end the whole app to free memory while the music is paused, and the media card can stay. So the service
saves the queue in a small file, `saved_queue.json` in the app's `noBackupFilesDir` (`SavedQueueStore`): the songs in
queue order, the current song, the position and the repeat mode. It saves when the queue, the song, play or pause or
the repeat mode changes, and after a seek, but never while a song just plays on (`SavedQueueKeeper`). Shuffle needs
nothing of its own, because the queue is already in its shuffled order. An opened file and a song whose details are
hidden are never saved, and while one of them plays nothing is.

- **Play on the media card or a headset key** finds no queue, so Media3 asks for the saved one
  (`onPlaybackResumption`). `QueueResumption` builds it from the library list the car also uses, because Flutter does
  not run then. Songs that are gone or in the trash are left out; when the current song is gone, the next one starts
  from its beginning. A song also counts as gone when Android gave its file a new id meanwhile: the old id can be
  another song's file by now, so the path must match too (`K/playback/SongsOnPhone.kt`).
- **Opening the app** with no queue in the player puts the saved queue back, paused (`restoreSavedQueue`, through
  `SavedQueueRestoreLink`). The app then puts back "Playing from" and the shuffle from its settings, if the queue holds
  songs of that list (`_restoreSaved` in `PlayerController`). So the app shows the queue, the song, the position and
  the repeat mode as they were, with the same "Playing from" and shuffle. When Android gave every file a new id, none
  of the songs is found at first. The app then asks once more after its start-up scan (`startUpScanProvider`), if
  nothing was played meanwhile.
- **Next and Previous** on the media card or a headset bring the saved queue back too, skip in it, and play. With no
  saved queue they do nothing.
- **Play, Next and Previous on a home-screen widget** go on with the saved queue too (`PlaybackService.goOnForWidget`),
  as on the media card. With no saved queue, or none of its songs left, they start Shuffle all. After Android ended the
  app, the widget shows the saved song, its position and Play, also when the music was playing at that moment.
- **A song that ends the app.** A decoder can crash while a saved song opens, and the same queue would come back at
  every start. So a mark is written before the queue goes into the player, and removed 3 s after the song is ready (or
  when it fails in the usual way, or another queue replaces it). After two marks in a row, that song is left out of the
  queue (`K/playback/SavedQueueTry.kt`, `SavedQueue.kt`).
- **Forgetting it.** The saved queue is deleted when the media card goes: the card is dismissed, the queue is
  emptied, or the app is closed from the recent apps while the music is paused (the service then ends). The next start
  does not bring it back.
- **Keep the queue** (Settings › Playback, off by default) changes that: after a swipe out of the recent apps or a
  dismissed media card, the app opens on the same song, place, repeat mode and queue, paused. Closing the app and turning
  the phone off save the exact place, also in the middle of a song. If Android ends the app without a word while a song
  plays (an app update), that song starts from its last saved place. A queue the user emptied stays empty, and a file
  opened from another app does not come back.

### The row under the title in Now playing

It holds the style chip and, beside it, the user's own note on the song, on one line and cut with "…". A tap on the note
opens "Change note". The row is there when the song has one of the two, and is as high with one as with both; with AI
features off, or for a song without tags, the note stands alone. When large text leaves less than 48 beside the chip,
the note is not drawn; Song info has it too (`now_playing_tag_row.dart`).

### What "Playing from" opens

A tap on "Playing from" in Now playing closes the player and opens the page of the list the music plays from, in that
page's tab (`playingListPageProvider`). If that page is already the one under the player, the player only closes.

| The music plays from | The page opens in |
| --- | --- |
| A playlist, a smart playlist or Favourites | Playlists |
| An album, an artist, a folder, a style, a language, a mood or an instrument | Library |
| A sound mix | Home |
| Library, the whole library, a voice search in the car, or a file opened from another app | Nothing opens: these have no page of their own |

Styles, languages, moods, instruments and sound mixes need the AI features to be on. A list that is gone opens nothing.
Each page's route carries which list it shows (`ListPlace`, or `PlaylistPlace` for playlists), so the app can see
whether it is open already. For a sound mix, "Playing from" shows only the mix's mood, for example "Energetic", or the
mood and a style ("Energetic K-pop") when another mix has the same mood (`moodName`); the song names of the mix's full
title are left out.

### Files opened from other apps

Where in the code: `K/openfile/`, `lib/platform/models/opened_file.dart`. More detail is in
[docs/architecture.md](docs/architecture.md) ("Files opened from other apps").

"Open with › Suzu" in a file manager or chat app takes an audio file from a `content:` address. A file that is in the
library plays as that song: the same MediaStore id, or else the same file name and size. Any other file gets a song id
below zero, which no row of the database has. It plays and shows like a song, but it is never saved, never in the
library, never in the play history and never in the saved queue. The heart, Add, Chords, Lyrics, Song info, More like
this, Edit tags, Trim song and Delete from phone are left out for it.

## Suzu on your desk

Where in the code: `lib/features/desk/`.

Now playing > ⋮ > "Suzu on your desk" shows the playing song over the whole screen, for a phone on a stand. The screen
stays on and the phone's own bars are hidden while the page is open. There are six scenes: Record player, Cassette deck,
Old radio, "Computer, 1990s", Neon night and Calm.

- **Buttons:** Close, Night and Choose a scene. They hide after 5 seconds (3 at night), and a tap on an empty place shows
  or hides them. With a screen reader they stay. Previous, Play or Pause and Next are parts of every scene.
- **Keyboard:** Tab goes from part to part (a ring shows where it is), Enter and Space press it, and the arrows move the
  part "Position in song" by 5 seconds. With no part chosen Space plays or pauses and the arrows change the scene.
- **Scenes:** swipe sideways (or use the arrow keys), or pick one in the sheet "Scenes".
- **Night:** "Dim at night" (on at first) darkens the scene from 22:00 to 7:00. The Night button overrides it until that
  changes.
- **Touching a scene:** in Calm and Neon night a tap on the cover plays or pauses, and a tap or a drag on the line jumps
  in the song. No part of a scene shows or hides the buttons. While a finger drags, the scene shows its place, and the player jumps
  when the finger leaves (`desk_song_place.dart`). A swipe that starts on the line never changes the scene; one that
  starts on the cover does. The parts for this are in `desk_touch.dart`.
- **Burn-in:** the picture shifts a few pixels every 8 minutes.
- **Record player:** a tap on the record plays or pauses, as Start · Stop does. The arm drags through the song, also from
  beside the record while paused.
- **Cassette deck:** ▶ stays down while playing and ❚❚ while paused; pressed again they do nothing. ◀◀ and ▶▶ skip, or wind
  at 8 times the speed while held; the player jumps when the key is let go. Winding on stops a second before the end.
- **Old radio:** the needle follows a finger on the dial, and the Tune knob moves through the song by a drag to the
  right or up (260 dp for the whole song). The left knob plays and pauses, the two ivory keys skip.
- **Computer, 1990s:** a tap on the seek bar jumps there and its thumb drags. Play and Pause are two keys: the one that
  would change nothing does nothing. X closes the page, and "Suzu" in the task bar opens the list of scenes.
- **Bars that follow the music:** the twelve bars of "Computer, 1990s" show how loud the sound is that is heard at that
  moment, from low notes (left) to high ones (right), after the equalizer, the effects and fades. A small line stays at
  each peak for 0.6 seconds. Paused the bars sink; with "Remove animations" they are a flat low row. The sound is measured
  only while that scene moves on the screen. On a platform that does not measure it the bars move by themselves.
- **Standing still:** the scene stops moving while the song is paused, while something covers the page, in the
  background and with "Remove animations" (which also stops the shifting). In the background the app also stops
  following the clock and the playing position.
- **Adding a scene:** one file in `lib/features/desk/scenes/`, one entry in `desk_scenes.dart` and one name in the
  app's texts (`lib/core/l10n/app_en.arb`).
- **No rebuilds inside the stage:** `DeskStage` uses a `LayoutBuilder`, so a widget that rebuilds below it lays out and
  paints the whole stage again. Movement therefore only paints (`CustomPainter` with `repaint:`, `DeskTurning`), driven
  by the timer of `DeskSteps` at a few steps a second, not at every screen refresh.

## Trim song

Where in the code: `K/trim/` (`SafeTrim.kt`, `TrimFileTypes.kt`, `DecoderTrimAudio.kt`, `WaveformCache.kt`, the
cutters), `K/songwrite/` (`SafeSongWrite.kt`, `SongFileType.kt`), `K/bridge/TrimBridge.kt`; the numbers under
`trimSong` in `tuning.json`.

Trim song cuts the start or the end off a song and writes the shorter song over the file. The song keeps its file name,
its extension and its place in the library. No copy of the old song is kept after a trim. Timed lyrics in the song's
tags or `.lrc` file are not changed; after a cut at the start the app shows them that much sooner.

### Which files can be cut

The file is cut without changing its type, and the sound is not encoded again (`TrimFileTypes.kt`):

- MP3 and WAV, always, by the app's own code;
- M4A and MP4 with one AAC audio track and no video, through Media3 Transformer, which copies the AAC frames;
  An M4A in fragments that does not say how long it is can be cut too: the app measures it by decoding it;
- FLAC and Ogg (`.ogg`, `.oga`, `.opus`), by the app's own code, after a check of the file, because some of these files
  can't be cut safely.

Other types (WMA, ALAC and the rest) are not cut; the trim page says so.

**The real file type.** Some files carry the wrong extension, for example an M4A file named `.mp3`. So the app reads the
type from the file's first bytes (`SongFileType.kt`), looking past any ID3 tags at the start. When the bytes show
another type than the name, the bytes win. When they say nothing clear, the name decides. A name of the same kind of
file is kept: `.oga` or `.opus` for an Ogg file, and for an MP4 file the names of audiobooks, ringtones, phone
recordings and videos (such as `.m4b` or `.3gp`), so Trim song and Edit tags still refuse those. The cutters and the
tag library pick the format by the name, so they get work copies named by the real type. Edit tags does the same
(`K/tageditor/SafeTagWrite.kt`). The song itself keeps its name and extension.

### The waveform

The trim page decodes the song once to draw its waveform: one byte for each block of 1024 frames. MP3 songs are decoded
by the app's own MP3 decoder from start to end. Other songs longer than 20 s (`MIN_PARTED_US`) are read in parts at the
same time, each part by its own MediaCodec decoder: the number of the phone's cores × 3 decoders
(`trimSong.decodersPerCore`), at most 12 (`trimSong.maxDecoders`). If that fails (Android may not give that many
decoders at once), the app tries again with half as many, and halves again while at least 2 are left; the last try
reads the song from start to end. The waveforms
of the last 8 songs are kept (`CACHED_SONGS` in `TrimBridge.kt`), by the song's MediaStore id, file size and the time
the file was last written (`WaveformCache.kt`). So a song opened again shows at once, and a file that was written again
is read again.

### Saving a trim safely

`SafeTrim.kt` makes sure the song is either fully cut or left as it was.

1. **Checks first.** It refuses a range shorter than 1 s (`TrimRange.MIN_KEPT_MS`), storage the app can't write to,
   and less free space than twice the song's file size.
2. **Cut into a work file.** The cutter writes the cut song into a work file in the app's cache folder and says how
   long it should play.
3. **Check what was shown.** The trim page uses the length of the decoded sound when Android's length for the song is
   more than 250 ms off. If the song is still more than 0.5 s longer or shorter than the page showed
   (`SHOWN_TOLERANCE_MS`), the song is left as it is, so no sound is cut away that the user never saw. When the end is
   cut, the length the cutter finds in the file itself counts too, because a decoder can stop early in a damaged song.
4. **Check the work file.** The work file is decoded the same way as for the waveform, counting the frames. Its
   length must be within 100 ms of what the cutter expected (`LENGTH_TOLERANCE_MS`), and it must fill the range that
   was asked for, so a cutter that skips sound is caught. The song's own length comes from the kept waveform, so the song is not
   decoded again.
5. **Write over the song** (`SafeSongWrite.kt`). Before the song is touched, a whole copy of it and a note are saved in
   the app's `noBackupFilesDir`, which Android never empties. They are deleted only once the new file is known to be
   whole. If the app is ended half-way, it finds the note at its next start and can write the old song back from the
   copy.
6. **Tell the library.** The song's row gets the new length, and tempo, key and loudness are measured again. If the app
   is ended before that, its next scan knows the shorter file by a note with the new length, made before the cut
   (`unfinished_trims_store.dart`), so the song keeps its tags.

## Memories (Your stats)

Memories looks back at the plays on this phone, one page per month. While Suzu has plays for under a month, a page is a
week from Monday. A page without plays is left out.

- **The album.** One swipe goes to the next older page. Each page has a dot; when there are more pages than dots that fit,
  the dots are a window around the open page and get smaller where more follow. Only the pages in sight and one on each
  side are loaded.
- **A tap on a photo** plays the most played songs of that month (or of that day a year ago) from the one on the photo, as
  many as the Top song card plays.
- **What counts as played** is the rule of Most played: at least 30 seconds or half of the song. Listening time also
  counts the seconds of skipped songs.
- **When.** A play belongs to the day and month it started in. Its listening time is split at midnight.
- **Played most:** of songs with equally many plays, the one that came into the library first. **Again and again:** the
  song with the most plays on one day, at least 2; of equal ones the earliest day.
- **Heard for the first time:** the first play of the song that counts, ever, was in this month.
- **A year ago today** shows once the first play is a year old: the song played most on that date, and its note if it
  was written that day. On 29 February it looks at 28 February.
- A song whose file is gone is not shown, but its listening time stays. Plays dated after today or before 2025 come
  from a wrong clock and are left out.
- Each page is read when it is opened. A finished song loads only the current page again
  (`lib/data/repositories/memories_repository.dart`, `lib/features/stats/memories_view_model.dart`).

**Notes on songs.** One note per song, at most 140 characters, on one line. Song info has it under the rating
(`song_info_note.dart`); the sheet and its messages are in `lib/shared/notes/`. A change keeps the day the note was written.
"Note changed" and "Note deleted" have Undo, "Note saved" has none. Enter saves. Back, Cancel and a tap outside drop the words.

**Your notes** (`lib/features/stats/your_notes.dart`), under the album, lists every note whose song is here, the last
written first. A tap plays that song from the list "Your notes" (all songs with a note); the pencil, and a tap on a note in
the album, open the sheet. Without notes there is "Add a note to the song playing", off while no song of the library plays.

## Backups and what is stored where

Where in the code: `lib/data/backup/`, `lib/data/database/tables.dart`. The file format is in
[docs/backup-format.md](docs/backup-format.md).

### What is stored where

| What | Where |
| --- | --- |
| Songs, folders, playlists, favourites, ratings, notes on songs, plays, smart playlists, label fixes, pinned labels | SQLite database (drift), `lib/data/database/tables.dart` |
| AI tags, scores and the 1,280-number embedding | table `SongAnalysis` (the embedding is a blob). It also holds the version of each part, the BPM and key, and the measured loudness. |
| Chords | table `SongChordResults` (one row per song and model, as JSON), and `SongChordPicks` for the songs where the user chose a model |
| Sound settings: equalizer and levelling per output, and one set of effects for all outputs | one JSON file written by the Kotlin side (`K/sound/SoundSettingsStore.kt`), because the playback service applies them |
| Each song's BPM for the delay effect | `SharedPreferences` (`K/sound/SongTempoStore.kt`), so the delay keeps the beat also while Flutter is not running |
| Each song's measured loudness for levelling | `SharedPreferences`, by MediaStore id (`K/sound/SongLoudnessStore.kt`), so songs are levelled also while Flutter is not running; the database keeps its own copy in `SongAnalysis` |
| Your sounds | the app's settings file (`settings.json`, key `effects.ownSounds`), so they are in backups |
| "Playing from", the kind of shuffle and the songs the user added | the app's settings file (key `player.session`), kept on this phone only |
| The queue for a Play after Android ended the app | `saved_queue.json` in `noBackupFilesDir` (`K/playback/SavedQueue.kt`) |
| The list last started from the car, until the app has it | `queue_replacement.json` in `noBackupFilesDir` (`K/extras/QueueReplacements.kt`) |
| The analysis job's state | a private `SharedPreferences` file (`K/analysis/job/PrefsAnalysisJobStorage.kt`) |
| Lyrics found online | a `lyrics/` folder in the app's support folder, not shown to the user |
| Tuning numbers | the files in `assets/config/`, read once at start; a missing or wrong value falls back to the built-in default |

### The backup file

A backup is a zip named `backup-YYYY-MM-DD-HHMM.zip` in a folder the user picks, made daily or weekly in the background
(a periodic WorkManager task, `K/backup/`) or on request. It holds `backup.json` (playlists, favourites, ratings, notes, plays, fixes, smart
playlists, settings and sound settings), and when songs are analysed also `analysis.json` and `embeddings.bin` (the AI
results), and `chords.json`. The music files are only in it when the user asks for them (next section). A song is named by
its path and file details, never by a database id, because ids differ per phone.

- The folder keeps the newest 10 backups (`backup.keepCount`). The app deletes only files named like its own backups.
- A backup that unpacks to more than 64 MB (`backup.json`), 128 MB (the AI results) or 64 MB (the chords) is refused
  as damaged, so a broken file cannot fill the phone's memory. The AI results are about 7 KB a song, and the chords
  about 12 KB a song with Fast and Detailed.
- **Restore on another phone** matches each song by its path, then by its folder and file name, and then by title and
  artist when exactly one such song has a length within 2 s (`backup.restoreDurationToleranceSeconds`).
- A backup names the embedding model that made the AI results (`discogs-effnet-bsdynamic-1`), because results of two
  models cannot be compared. The README says that with the saved results a new phone does not have to listen to
  everything again.
- **Results from the computer.** A file with only AI results and chords, and none of the user's keys, comes from Suzu's
  computer program. It gets its own question, "Add results from your computer?", only fills in songs that have none, and
  ends with a message that counts the songs that got something (`BackupService.addResults`).
- **No file when nothing is new.** A backup holds something of the user's only when it has playlists, smart playlists,
  favourites, ratings, notes, plays, label fixes, tag family fixes, pinned labels, chord picks, AI results, saved chords or
  Your sounds (`holdsUserData` in `backup_content.dart`). Settings alone don't count, because a new app has them too.
  `backUpNow` (`backup_service.dart`) writes no file when the app holds nothing of the user's, or when the last backup
  it saved holds the same and is still in the folder. Both count as a backup for the schedule
  (`backup_schedule.dart`). "The same" is a fingerprint (`encodeBackup` in `backup_zip.dart`): a SHA-256 hash over
  every file in the zip, with the backup's time, the app version and when each output last connected left out, so two
  backups that hold the same have the same fingerprint. The app saves the fingerprint of the last backup with its file name.
- A copy is saved just before a restore, and that copy deletes no older backups. It is skipped in the same two cases:
  when the app holds nothing of the user's, or when the last backup is the same and still in the folder (that file is
  the copy).

### A backup with the songs in it

With "Include your songs" on, "Back up now" makes `full-backup-YYYY-MM-DD-HHMM.zip` (`K/fullbackup/`,
`lib/data/backup/full_backup_service.dart`): the usual backup, then every song of the library below `music/` in its own
folders, then `music.json`, the list of them. Automatic backups never have songs.

- **Making one** runs as a WorkManager job with a notification, so the app can be left. Songs are copied piece by piece
  and not made smaller, so memory use does not grow with the library. The room is checked first, and on the phone's own
  storage 500 MB stay free. The finished zip is read again before it gets its name; a stopped or failed one is deleted. A
  song that can't be read is left out and named.
- **Restoring one** first counts what would happen: songs to add, songs that are here already, and songs whose place
  another file has. No music file is ever changed, replaced or deleted. Songs go back into their old folders; those whose
  folder Android doesn't let apps write to go to Music, below the same folders. Each one is checked with its size and
  checksum.
- **The playlists come after the songs.** Suzu looks for the new songs until Android lists them, then restores the usual
  backup with the paths that the songs have on this phone (`placed_songs.dart`). When the app is closed in between, the
  playlists wait, and Suzu asks at the next start. A folder that got new songs is switched on in Music folders.
- "Undo restore" brings back the playlists and settings from before. The songs that were added stay.
- Adding songs needs Android 10 or newer. Older versions restore everything else, after the user has unzipped the songs
  into Music.
