<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/suzu-header-dark.png"><img src="docs/images/suzu-header-light.png" alt="Suzu"></picture>

<h1 align="center">Suzu</h1>

<h3 align="center">The Music Player that Knows</h3>

<p align="center">
  A liquid-glass, offline music player for Android that analyzes your songs. AI models run locally. No ads, no account. 
</p>

<p align="center">
  Android 7.0 or newer · Open source (GPL-3.0) · <a href="https://github.com/Alexc09/suzu/releases/latest">Download the APK</a> or <a href="#build-it-yourself">build it yourself</a>
</p>

<p align="center">
  <img src="docs/images/hero.webp" alt="Three screens of Suzu: Home with recently played covers, the Now playing page with a sunset cover, and a playlist called Last train home with four covers across its top.">
</p>

## Sound familiar?

- **Ads and sign-ups, just to play your own files?** Suzu has no ads and no account, and your music plays offline.
- **Playlists you have to keep up by hand?** Set the rules once, and new songs that fit join by themselves.
- **Can't remember a song's name, only its mood?** Suzu listens to your songs, so you can search for happy, relaxed or party ones.
- **Reaching for the volume button between songs?** Loudness levelling plays them at a similar volume.
- **Equalizer and effects behind a paywall?** In Suzu they are all there, free and open source.

## Smart tagging.

Suzu uses [Essentia](https://essentia.upf.edu/models.html)'s models (27 MB across 12 models) to analyze each song once and note the style, mood, tempo, key, instruments, and whether anyone sings. 
- OpenAI's [Whisper](https://huggingface.co/openai/whisper-base) (60 MB) detects which language the song is in.
- "More like this" finds songs that sound close, via cosine similarity from Essentia's [Discogs-EffNet](https://essentia.upf.edu/models.html#discogs-effnet) (18 MB) embeddings. Each next song is close to both the song you started from and the last one, skips the last 5 songs you played, and avoids the artist and album of the song before it.

| Model | What it tells Suzu |
| --- | --- |
| [Discogs-EffNet](https://essentia.upf.edu/models.html#discogs-effnet) | A fingerprint of the song's sound. The models below read it, and "More like this" and sound mixes compare it. |
| [Discogs 400 styles](https://essentia.upf.edu/models.html#genre-discogs400) | Up to three styles out of 400, such as K-pop or Trance. |
| [Moods](https://essentia.upf.edu/models.html#mood-happy): happy, sad, relaxed, aggressive, party, acoustic | Each mood the song clearly has, and always its strongest of happy, sad, relaxed and aggressive. A song that is both sad and relaxed shows only sad. |
| [Danceability](https://essentia.upf.edu/models.html#danceability) | With the moods, how calm or energetic the song is. |
| [Voice or instrumental](https://essentia.upf.edu/models.html#voice-instrumental) | Whether anyone sings. |
| [Instruments](https://essentia.upf.edu/models.html#mtg-jamendo-instrument) | Up to three of piano, synth, drums, guitar and violin. |
| [Whisper](https://huggingface.co/openai/whisper-base) (base size) | The language, from the middle 30 seconds of songs with singing. It shows only when Whisper is fairly sure. |

A twelfth Essentia model, Electronic, also runs, but its tag is not shown, because the style already says it.
Tempo and key need no model: Essentia's own code finds the beats (see [Play along with chords](#play-along-with-chords)),
and it finds the key by comparing the notes it hears with the notes that each key typically uses.

Sound mixes group your whole library by similar traits: songs with close fingerprints go into up to eight groups,
each named Calm or Energetic, often with a style its songs share. When a tag is off, tap "Wrong?" and fix it. Turn off AI features with a single switch.

<img src="docs/images/ai.webp" alt="Song info with a song's stars, a place to add a note, and its style, voice, language, tempo, key and mood, each with a Wrong? button. Next to it, More like this with five similar songs, and the page with all sound mixes.">

## Your music as a little town.

The music map turns your library into a town. Each neighbourhood is one of your own styles or genres, such as Trance or Pop, so
everyone's town looks different. Step into one and its songs float around as covers: tap one to play it, followed by songs
that sound like it. Or draw a line with your finger from one neighbourhood to another, and Suzu plays you a walk along the
way. Like the walk? Save it as a playlist.

<img src="docs/images/map.webp" alt="The music map: a little town with twelve neighbourhoods such as City pop, Folk and Ambient, the inside of City pop with a round cover for each song, and a walk drawn through four neighbourhoods that makes a list of 50 songs.">

## Dresses for the song.

The colours follow the cover of the song that is playing. Or not. Select from multiple themes, including light, dark,
pure black, pastel Candy, Sky, and Cloud.

<img src="docs/images/colours.webp" alt="The Now playing page for three songs: orange and cream for a cover with painted arches, pale green for lanterns over a lake, and pale teal for paper waves.">

## Put it on your desk.

Lean your phone against something and let the playing song fill the screen, upright or sideways: as a record player, a
cassette deck, an old radio, a 1990s computer, a neon night, or a calm page with a clock. They work like the real thing:
press the deck's keys, move the record player's arm, tune the radio. The computer's bars move with the sound you hear.
Swipe to change the scene. The screen stays on, and dims at night if you like. It is called "Suzu on your desk", in the
player's menu.

<img src="docs/images/desk.webp" alt="One song in the six scenes of Suzu on your desk, sideways: a record player with the cover on the label, a cassette deck with the title on the tape, a wooden radio, a 1990s computer with green level bars, a neon night with a striped sun, and a calm page with a clock.">

## Mumble along with confidence.

Find lyrics for your songs using the "Find lyrics online" feature, which searches [LRCLIB](https://lrclib.net), a free and open lyrics database. Lyrics follow the song line by line, word by word when the lyrics have word timings. A translation sits under each line if there is one. Tap a line to jump to it.

Already have the lyrics? Suzu also shows lyrics that are saved inside the music file, or in an `.lrc` file (a text file with timed lyrics) with the same name in the same folder, such as `My Song.mp3` and `My Song.lrc`.

<img src="docs/images/lyrics.webp" alt="Lyrics in two songs: Japanese lines with an English translation under each, and English lines. The words sung so far are highlighted.">

## Play along with chords.

Want to play a song but don't know its chords? See the chords as the song plays, with shapes for guitar, ukulele, bass or piano. Pick Shapes in Big chord, Cards or Table style, or Overview for just the chord names, their numbers in the key (I, IV, ii7), or both. Prefer jazz notation? CM7 and C° can stand for Cmaj7 and Cdim. The chords follow your speed and pitch, and with a capo they show the shapes you hold. Your phone works them out with one of two models: Fast uses [ChordMini BTC](https://github.com/ptnghia-j/ChordMini) (MIT) for basic chords in seconds, and Detailed uses [Tsumugi Chords](https://github.com/anime-song/Tsumugi-Chords) (code MIT, weights CC BY-NC 4.0) for more chord types and slash chords in a few minutes. The beats come from Essentia, the models run with [ONNX Runtime](https://onnxruntime.ai), and the chords are saved, so each song is analysed only once. You can also work out the chords of all your songs up to 1 hour long in one go from Settings.

When a song keeps repeating the same few chords, Suzu shows them as numbers that work in any key, with a name when it is a
well-known one, such as "1-5-6-4 · Axis progression". It shows in the chords view, under the seek bar, and in "Song info". Suzu
knows 42 by name and 21 more common loops, from pop and K-pop to city pop, jazz, Latin, film and classical music, and you can pick the genres to see. You can add your own by
tapping its numbers, such as "1-3-7-4", and giving it a name. Marks on a line show where in the song a progression plays:
tap one to jump there. "Chord progressions" on Home lists them all, with how many of your songs repeat each one. Filter songs and build smart playlists by any of them,
among the songs whose chords have been worked out.

<img src="docs/images/progressions.webp" alt="The chords view with 4-5-3-6, Royal road, under the seek bar, the sheet Chord progression with a song's two loops and where they play, and the page Chord progressions with how many songs repeat each one.">

Suzu tidies the beats so a song that keeps one tempo gets one even tempo, and the chord box and the karaoke lyrics run on
their own steady clock that the player only nudges, so they don't jump.

Fast knows 14 kinds of chord on each of the 12 notes, such as minor, seventh and sus4. It moves each chord change to a
beat or half beat nearby. Detailed knows 62 kinds, up to chords with added 9ths, 11ths and 13ths, and it hears the bass
note, so it can show slash chords such as C/E. Its chord changes fall on a beat, a half, third or quarter
of a beat, or where the model hears a change.

<img src="docs/images/chords.webp" alt="Chords of a song that changes chords often: the Chords view sheet with guitar, piano, bass and ukulele, the big chord Cmaj9 with its guitar shape and the next chord F#m7, and the overview table with a box for each beat, up to three chord names in a row.">

## Search for a feeling.

Stack up moods, styles, languages, voices and instruments, joined with "and" or "or" rules. In the Library, "Filter songs" can also narrow the list by the chord progression a song repeats.

<img src="docs/images/search.webp" alt="Search with two blocks, Party and Synth, and the line: Songs that are good for a party and with synth, 25 songs. Next to it, the Styles tab with pinned styles and languages.">

## Playlists that keep themselves up to date.

Set rules once, such as relaxed, calm and under 100 beats per minute. New songs that fit join by themselves. Rules
can also use the chord progression, artist, album, folder, year, rating, favourites or how often you played a song.
A rule for a song's length has a range slider: shorter than, longer than or in between.

<img src="docs/images/smart-playlists.webp" alt="A smart playlist called Quiet evening with its rules above the songs, the page where its three rules are edited, and the Add a rule list: style, mood, energy, instrument, tempo, key, vocals and language from the AI tags, then chord progression, your files and listening.">

## Advanced Eq

**Simple** gives you presets, bass and treble. **Advanced** is a parametric equalizer: add up to ten points that you drag to the
pitch and strength you want. The phone speaker, wired, USB and each Bluetooth device
keep their own sound. There are 8,850 headphone corrections from the [AutoEq](https://github.com/jaakkopasanen/AutoEq) project on board. Loudness levelling analyzes the waveform of each song and plays each one at a similar volume.
It measures how loud each song sounds the way broadcasters do ([EBU R128](https://tech.ebu.ch/docs/r/r128.pdf)), or
uses the file's ReplayGain tag when it has one. Then it turns the song up or down to your Quiet, Normal or Loud level,
and a limiter keeps a song that is turned up from clipping. If a chorus is still much louder than the rest of its song, switch
on "Soften loud parts". Song info shows how loud a song is and what loudness
levelling does to it.

<img src="docs/images/equalizer.webp" alt="The Equalizer page three times: Simple with a curve, presets and the bass and treble sliders, Advanced with the same curve and its five points, and further down Loudness levelling with Soften loud parts switched on.">

## Add effects to any song.

The "EQ & FX" sheet has eleven effects: Reverb (Small room, Stage or Hall), Delay in time with the beat, Chorus, Flanger, Lower the vocals, Stereo width, Lo-fi, Compressor, 8D, Filter and Phaser. Tap a tile to turn it on and drag it sideways for how much; each effect also has its own settings. Ready-made sounds set several at once: Slowed + reverb, Nightcore, Vaporwave, Lo-fi, Old radio, Dreamy, Cathedral and Sing along. The effects run in the app's own sound engine on your phone, built on [DaisySP](https://github.com/electro-smith/DaisySP) and [CloudSeedCore](https://github.com/GhostNoteAudio/CloudSeedCore)'s reverb (both MIT), with no added delay.

The same sheet sets speed and pitch. Save what you have set as your own sound, then change it, rename it or delete it whenever you like.

Want your slowed version outside Suzu too? "Save as a song file" makes a new file with your effects, speed and pitch in it,
and your equalizer if you like. It works for MP3, M4A, FLAC, WAV, Ogg and Opus songs (FLAC from Android 9 on; Ogg and
Opus from Android 10 on, saved as Opus), and the original song stays as it is.

<img src="docs/images/effects.webp" alt="EQ & FX with the ready-made sound Dreamy picked, the settings of its Delay effect, and the sheet Save as a song file with the new file's name, folder and size.">

## Your own Spotify Wrapped

Your stats show the last four weeks: how long you listened, when, and to whom. Suzu never sends them anywhere. 

<img src="docs/images/stats.webp" alt="Three cards of Your stats: listening time per week, the busiest time of day, and the top artist with a list of the four most played.">

Below them is "Memories", a photo album of your music with a page for each month: the song you played most, the one you
played over and over on a single day, and the songs you heard for the first time. You can write a note on any song, such as
where you were when you heard it. It comes back in the player whenever the song does, and only you see it.

<img src="docs/images/memories.webp" alt="Memories in Your stats: A year ago today with a song and its note, and the page for December below it. Next to it, the page for October with the cover of the most played song as a photo, a song played 7 times on one day, 6 songs heard for the first time and a note about a rainy Sunday. Last, the Now playing page with the note Breakfast with Mika beside the song's style.">

## Skip the quiet and the noise.

A song that starts with a long silence, or ends in a minute of applause? Trim songs with a built-in waveform editor that directly edits your files. MP3, WAV,
M4A (AAC), FLAC, Ogg Vorbis and Opus files are cut without encoding them again, so the sound
stays the same.

<img src="docs/images/trim.webp" alt="Trim song with a waveform, a handle at each end of the part to keep, the new length of the song, and buttons to fine-tune both ends.">

## Also in there

- **Shuffle by similarity.** Each next song sounds close to the last one, by the same fingerprints as "More like this".
  Plain shuffle is there too.
- **Edit tags.** Title, artist, album, cover, lyrics and more, for one song or a whole album, with Undo. Written with
  [TagLib](https://taglib.org).
- **In the car.** Android Auto with your playlists, sound mixes, folders and artists, plus its search.
- **On the home screen.** Two widgets: a small one with play and next, and a large one with previous and Like as well.
- **Sleep timer.** Fades out after some minutes, or stops at the end of the song.
- **Speed and pitch.** From half to double speed, and six semitones up or down in steps of 0.1.
- **Gapless playback**, or a short or long fade between songs.
- **Loudness levelling.** Plays every song at a similar volume: quiet, normal or loud. Each output has its own setting.
- **Favourites and star ratings.** Both work as playlist rules.
- **Playlists in and out.** Import M3U and M3U8 files. Export a playlist alone, or as one zip with its songs.
- **Backup.** Playlists, settings, your notes, your own sounds, chords and the song analysis, into a folder you choose, daily or weekly. A new phone doesn't
  have to listen to everything again. Want your music in it too? Switch on "Include your songs", and one zip file holds everything, with
  each song in its own folder. Suzu puts it all back on a new phone (songs need Android 10 or newer).
- **Delete with Undo.** On Android 11 or newer, songs go to the phone's trash first.

## Others

| | |
| --- | --- |
| Internet | Used for one thing: finding lyrics on [LRCLIB](https://lrclib.net). It is off until you turn it on, and then runs only when you tap "Find lyrics online". It sends the song's title, artist, album and length. |
| Song analysis | Runs on the phone, now, only while charging, or not at all. |
| Ads, accounts, tracking | None. |
| Phone backup | If Android's own backup to your Google account is on, it can include Suzu's data, as for most apps. |
| Plays | MP3, M4A (AAC), FLAC, Ogg Vorbis, Opus and WAV files, as far as your Android version can decode them. |
| Android version | 7.0 or newer. Editing tags and trimming songs need Android 11. |
| Trim song | MP3, WAV, M4A (AAC), FLAC, Ogg Vorbis and Opus. |
| App language | English, Chinese (Simplified), French, German, Hindi, Indonesian, Japanese, Korean, Portuguese (Brazil), Russian and Spanish. The ten translations were made with AI. |
| Download | An [APK](https://github.com/Alexc09/suzu/releases/latest) of about 240 MB for 64-bit ARM phones, with the AI models in it. For non-commercial use only, because of [their licence](#licence). |

---

# Build it yourself

Suzu is written in [Flutter](https://flutter.dev), with Kotlin and [Media3](https://developer.android.com/media/media3)
for playback and some C++ for the song analysis.

You need:

- Flutter 3.44 (it brings Dart 3.12.1)
- JDK 17 or newer
- The Android SDK with platform 36, NDK 28.2.13676358 and CMake 3.22.1

Clone this repository, then run this in its folder, with a phone connected:

```bash
flutter build apk --release --target-platform android-arm64
flutter install --release
```

The first build needs the internet: it downloads the packages and the source of
[whisper.cpp](https://github.com/ggml-org/whisper.cpp). All generated code is already in the repository.

## Add the AI models

The models are not in this repository, because they have their own licence. Without them Suzu builds, and plays
music as usual, but it can't analyse songs. So there are no AI tags, no sound mixes, no "More like this" and no chords.
In that case choose "Not now" when Suzu asks about song analysis, or Home keeps saying that it is starting.

To add them, run all three steps in the repository's folder, then build again. The first and the third need
[uv](https://docs.astral.sh/uv/).

**1. Style, mood, voice and instruments (about 27 MB).** These are [Essentia's models](https://essentia.upf.edu/models.html).
Essentia has the style model only in TensorFlow's format, so the last command converts it. `shasum` checks that each file arrived whole and unchanged.

```bash
mkdir -p android/app/src/main/assets/models
(
  cd android/app/src/main/assets/models
  E=https://essentia.upf.edu/models
  H=$E/classification-heads
  set -- $E/feature-extractors/discogs-effnet/discogs-effnet-bsdynamic-1.onnx \
    $H/genre_discogs400/genre_discogs400-discogs-effnet-1.json \
    $H/genre_discogs400/genre_discogs400-discogs-effnet-1.pb
  for h in voice_instrumental danceability mood_happy mood_sad mood_relaxed mood_aggressive \
           mood_party mood_acoustic mood_electronic mtg_jamendo_instrument; do
    set -- "$@" $H/$h/$h-discogs-effnet-1.json $H/$h/$h-discogs-effnet-1.onnx
  done
  curl -fL --remote-name-all "$@" &&
  shasum -a 256 -c ../../../../../../tool/essentia_models.sha256 &&
  uv run --no-project --python 3.11 --with tensorflow==2.15.1 --with tf2onnx --with onnx==1.16.2 --with "numpy<2" \
    python -m tf2onnx.convert --graphdef genre_discogs400-discogs-effnet-1.pb \
    --inputs serving_default_model_Placeholder:0 --outputs PartitionedCall:0 \
    --output genre_discogs400-discogs-effnet-1.onnx --opset 13 &&
  rm genre_discogs400-discogs-effnet-1.pb
)
```

**2. The language sung (about 60 MB).** This is OpenAI's [Whisper](https://huggingface.co/openai/whisper-base), in its "base" size. Without it, songs get no language.

```bash
tool/get_whisper_model.sh
```

**3. The chords (about 80 MB).** These are the models behind Fast ([ChordMini](https://github.com/ptnghia-j/ChordMini)) and Detailed ([Tsumugi Chords](https://github.com/anime-song/Tsumugi-Chords)). The script fetches both and converts them. Without them, songs get no chords and no chord progressions.

```bash
tool/chords/get_chord_models.sh
```

Tempo and key need no model: that code is part of Suzu.

## Look inside

- [docs/architecture.md](docs/architecture.md): how it is built
- [docs/backup-format.md](docs/backup-format.md): what is in a backup file
- [DETAILS.md](DETAILS.md): how it works in detail

`flutter test` runs the tests and `flutter analyze` checks the code.

## Licence

Suzu's code is under the [GNU General Public License v3](LICENSE).

Some parts have their own licence:

- **Essentia's models** (in the APK, not in this repository):
  [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/), so the APK, and any app built with them, is for
  non-commercial use only. The style model is converted to ONNX, otherwise they are unchanged. Music analysis by Essentia, Music Technology Group,
  Universitat Pompeu Fabra.
- **The [Whisper](https://huggingface.co/openai/whisper-base) model** (in the APK, not in this repository): MIT.
- **The [ChordMini](https://github.com/ptnghia-j/ChordMini) chord model** (in the APK, not in this repository): MIT.
- **The [Tsumugi Chords](https://github.com/anime-song/Tsumugi-Chords) model** (in the APK, not in this repository):
  [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/), converted to ONNX.
- **The tempo and key code** in `android/app/src/main/cpp/tempokey` builds on Essentia: AGPL-3.0. Its
  [LICENCES.md](android/app/src/main/cpp/tempokey/LICENCES.md) lists every part.
- **The [DaisySP](https://github.com/electro-smith/DaisySP) effects code** in `android/app/src/main/cpp/effects`: MIT.
- **The [CloudSeedCore](https://github.com/GhostNoteAudio/CloudSeedCore) reverb code** in `android/app/src/main/cpp/effects`: MIT.
- **The [AutoEq](https://github.com/jaakkopasanen/AutoEq) headphone corrections**: MIT.
- **The [LAME](https://lame.sourceforge.io) MP3 encoder**: LGPL-2.0-or-later. It makes the MP3 files of "Save as a song file".

Suzu lists all its libraries and their licences under Settings › About and credits.

<sub>The songs, artists, covers and lyrics in the pictures are made up, except "Destiny" by Lovelyz in the chords picture.</sub>
