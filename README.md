<!-- "Music Player" is a working title. The name is only in this heading. -->
<h1 align="center">Music Player</h1>

<h3 align="center">It has listened to every song you own.</h3>

<p align="center">
  A free, offline music player for Android that works out how your songs sound,<br>
  on the phone itself. No ads, no account, no streaming.
</p>

<p align="center">
  Android 7.0 or newer · Open source (GPL-3.0) · <a href="https://github.com/Alexc09/music-player/releases/latest">Download the APK</a> or <a href="#build-it-yourself">build it yourself</a>
</p>

<p align="center">
  <img src="docs/images/hero.webp" alt="Three screens of the app: Home with recently played covers, the Now playing page with a sunset cover, and a playlist called Last train home with four covers across its top.">
</p>

## It knows what your songs sound like.

The app listens to each song once and notes the style, mood, tempo, key and instruments, whether anyone sings, and in
which language. "More like this" then finds songs that sound close, and sound mixes group your whole library by ear.
When a tag is off, tap "Wrong?" and fix it. If you want none of this, one switch hides it all.

**How:** [Essentia](https://essentia.upf.edu/models.html)'s models and code hear everything but the language, which OpenAI's
Whisper recognises. "More like this" compares the sound fingerprints from Essentia's Discogs-EffNet model.

<img src="docs/images/ai.webp" alt="Song info with a song's style, voice, language, tempo, key, mood and instruments, each with a Wrong? button. Next to it, More like this with five similar songs, and the page with all sound mixes.">

## Dresses for the song.

The colours follow the cover of the song that is playing. Prefer one look? Switch that off. The themes are light, dark,
pure black for an OLED screen, and the pastel Candy, Sky and Cloud.

**How:** the app finds the cover's main hue in the OKLCH colour space and builds the theme's colours from it. The pastel
themes keep their own pages and cards, and only the buttons, the highlights and Now playing's background follow the cover.

<img src="docs/images/colours.webp" alt="The Now playing page for three songs: orange and cream for a cover with painted arches, pale green for lanterns over a lake, and pale teal for paper waves.">

## Mumble along with confidence.

Lyrics follow the song line by line, and word by word when the lyrics have word times. A translation sits under each
line if there is one. Tap a line to jump to it. The words come from the song's tags or from an `.lrc` file next to it
(a text file with a time for each line).

**How:** "Find lyrics online" searches [LRCLIB](https://lrclib.net), a free and open lyrics database.

<img src="docs/images/lyrics.webp" alt="Lyrics in two songs: Japanese lines with an English translation under each, and English lines. The words sung so far are highlighted.">

## Search for a feeling.

Stack up moods, styles, languages, voices and instruments, joined with "and" or "or". Plain typing works too: search
forgives a typo and finds Japanese kana when you type in Latin letters. Pin the styles and languages you like, and they
wait for you in the library.

**How:** the filters use the tags from the song analysis, and typed words go through the app's own search code.

<img src="docs/images/search.webp" alt="Search with two blocks, Party and Synth, and the line: Songs that are good for a party and with synth, 11 songs. Next to it, the Styles tab with pinned styles and languages.">

## Playlists that keep themselves up to date.

Set the rules once, such as relaxed, calm and under 100 beats per minute. New songs that fit join by themselves. Rules
can also use the artist, album, folder, year, rating or how often you played a song.

**How:** the rules check the song analysis, your files' tags and your plays in an SQLite database on the phone.

<img src="docs/images/smart-playlists.webp" alt="A smart playlist called Quiet evening with its rules above the songs, and the page where its three rules are edited.">

## Two sliders or ten points.

Simple gives you presets, bass and treble. Advanced is a parametric equalizer: up to ten points that you drag to the
pitch and strength you want, and pinch to make wider or narrower. The phone speaker, wired, USB and each Bluetooth device
keep their own sound. There are 8,850 headphone corrections from the AutoEq project on board, and loudness levelling
plays every song at a similar volume.

**How:** the app's own filters inside [Media3](https://developer.android.com/media/media3), Google's playback library,
[AutoEq](https://github.com/jaakkopasanen/AutoEq)'s headphone data, and loudness measured by the EBU R128 standard.

<img src="docs/images/equalizer.webp" alt="The Sound page twice: Advanced with a curve of five points, and Simple with the same curve, presets and the bass and treble sliders.">

## It noticed your evenings.

Your stats show the last four weeks: how long you listened, when, and to whom. They are counted on the phone, for you.

**How:** every play is saved in the app's SQLite database, and the charts are counted from it.

<img src="docs/images/stats.webp" alt="Three cards of Your stats: listening time per week, the busiest time of day, and the top artist with a list of the four most played.">

## Skip the applause for good.

Trim song shows the waveform with two handles. Keep the part between them and the rest is cut from the file. MP3, WAV and
M4A (AAC) files are cut without encoding them again, so the sound stays the same. The app asks first, because the cut
can't be undone.

**How:** the app's own code cuts MP3 and WAV files, and Media3 Transformer cuts M4A files.

<img src="docs/images/trim.webp" alt="Trim song with a waveform, a handle at each end of the part to keep, the new length of the song, and buttons to fine-tune both ends.">

## Also in there

- **Shuffle by similarity.** Each next song sounds close to the last one, by the same fingerprints as "More like this".
  Plain shuffle is there too.
- **Edit tags.** Title, artist, album, cover, lyrics and more, for one song or a whole album, with Undo. Written with
  [TagLib](https://taglib.org).
- **In the car.** Android Auto with your playlists, sound mixes, folders and artists, plus its search.
- **On the home screen.** Two widgets, with Like and Shuffle.
- **Sleep timer.** Stops after some minutes or at the end of the song, and fades out first.
- **Speed and pitch.** From half to double speed, and six semitones up or down.
- **Gapless playback**, or a short or long fade between songs.
- **Favourites and star ratings.** Both work as playlist rules.
- **Playlists in and out.** Import M3U and M3U8 files. Export a playlist alone, or as one zip with its songs.
- **Backup.** Playlists, settings and the song analysis, into a folder you choose, daily or weekly. A new phone doesn't
  have to listen to everything again.
- **Delete with Undo.** On Android 11 or newer, songs go to the phone's trash first.

## The small print, in normal print

| | |
| --- | --- |
| Internet | Used for one thing: finding lyrics on [LRCLIB](https://lrclib.net). It is off until you turn it on, and then runs only when you tap "Find lyrics online". It sends the song's title, artist, album and length. |
| Song analysis | Runs on the phone, now, only while charging, or not at all. |
| Ads, accounts, tracking | None. |
| Phone backup | If Android's own backup to your Google account is on, it can include the app's data, as for most apps. |
| Plays | MP3, M4A (AAC), FLAC, Ogg Vorbis, Opus and WAV files, as far as your Android version can decode them. |
| Android version | 7.0 or newer. Editing tags and trimming songs need Android 11. |
| Trim song | MP3, WAV and M4A (AAC). Not FLAC, Ogg or Opus. |
| App language | English. |
| Download | An [APK](https://github.com/Alexc09/music-player/releases/latest) of about 160 MB for 64-bit ARM phones, with the AI models in it. For non-commercial use only, because of [their licence](#licence). |

---

# Build it yourself

The app is written in [Flutter](https://flutter.dev), with Kotlin and [Media3](https://developer.android.com/media/media3)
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

The models are not in this repository, because they have their own licence. Without them the app builds, and plays
music as usual, but it can't analyse songs. So there are no AI tags, no sound mixes and no "More like this".
In that case choose "Not now" when the app asks about song analysis, or Home keeps saying that it is starting.

To add them, run both steps in the repository's folder, then build again. The first one needs
[uv](https://docs.astral.sh/uv/).

**1. Style, mood, voice and instruments (about 27 MB).** These are [Essentia's models](https://essentia.upf.edu/models.html).
Essentia has the style model only in TensorFlow's format, so the last command converts it.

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
  uv run --no-project --python 3.11 --with tensorflow==2.15.1 --with tf2onnx --with onnx==1.16.2 --with "numpy<2" \
    python -m tf2onnx.convert --graphdef genre_discogs400-discogs-effnet-1.pb \
    --inputs serving_default_model_Placeholder:0 --outputs PartitionedCall:0 \
    --output genre_discogs400-discogs-effnet-1.onnx --opset 13 &&
  rm genre_discogs400-discogs-effnet-1.pb
)
```

**2. The language sung (about 60 MB).** This is OpenAI's Whisper, in its "base" size. Without it, songs get no language.

```bash
tool/get_whisper_model.sh
```

Tempo and key need no model: that code is part of the app.

## Look inside

- [docs/architecture.md](docs/architecture.md): how it is built
- [docs/backup-format.md](docs/backup-format.md): what is in a backup file

`flutter test` runs the tests and `flutter analyze` checks the code.

## Licence

The app's code is under the [GNU General Public License v3](LICENSE).

Some parts have their own licence:

- **Essentia's models** (in the APK, not in this repository):
  [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/), so the APK, and any app built with them, is for
  non-commercial use only. The style model is converted to ONNX, otherwise they are unchanged. Music analysis by Essentia, Music Technology Group,
  Universitat Pompeu Fabra.
- **The Whisper model** (in the APK, not in this repository): MIT.
- **The tempo and key code** in `android/app/src/main/cpp/tempokey` builds on Essentia: AGPL-3.0. Its
  [LICENCES.md](android/app/src/main/cpp/tempokey/LICENCES.md) lists every part.
- **The AutoEq headphone corrections**: MIT.

The app lists all its libraries and their licences under Settings › About and credits.

<sub>The songs, artists, covers and lyrics in the pictures are made up.</sub>
