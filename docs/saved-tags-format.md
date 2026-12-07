# Saved-tags file format (version 1)

Milestone 1 imports tags made on a computer (Essentia models) until the phone can tag songs itself. The user picks the file in the app; `lib/data/saved_tags/` reads it. A tags file is the owner's private data: never put one in this repo or in app assets.

## File
One UTF-8 JSON object:

```json
{
  "format": "music-player-saved-tags",
  "version": 1,
  "embedding": {
    "model": "Essentia discogs-effnet-bs64-1, mean over the song",
    "size": 1280,
    "encoding": "base64-float32-le"
  },
  "songs": [ { ...one song, below... } ]
}
```

| Key | Required | Meaning |
|---|---|---|
| `format` | yes | Always `music-player-saved-tags`. |
| `version` | yes | 1. The app refuses a higher version. |
| `embedding.size` | yes | Values per embedding; must be 1280. |
| `embedding.encoding` | yes | `base64-float32-le`: little-endian float32 values, then base64. |
| `embedding.model` | no | Free text, for people. |
| `songs` | yes | One object per song. |

## One song

```json
{
  "relativePath": "K-Pop/",
  "fileName": "Example Song.mp3",
  "styles": [
    {"label": "Pop---K-pop", "score": 0.63},
    {"label": "Electronic---Synth-pop", "score": 0.2},
    {"label": "Pop---Ballad", "score": 0.08}
  ],
  "vocals": {"hasVocals": true, "probability": 0.78},
  "language": {"code": "ko", "probability": 0.91},
  "bpm": {"value": 128.0, "confidence": 1.7},
  "key": {"value": "Eb major", "strength": 0.78},
  "danceability": 0.62,
  "moods": {"happy": 0.4, "sad": 0.2, "relaxed": 0.3, "aggressive": 0.1},
  "party": 0.91,
  "acoustic": 0.024,
  "electronic": 0.868,
  "instruments": {"accordion": 0.0, "bass": 0.12, "drums": 0.64, "piano": 0.08, "synthesizer": 0.71, "...": 0.0},
  "embedding": "pd7LO3BpATzA..."
}
```

| Key | Required | Meaning |
|---|---|---|
| `relativePath` | yes | Folder of the file relative to the tagged music folder, `/`-separated, ending in `/`. Empty for the top level. |
| `fileName` | yes | File name with extension. |
| `styles` | yes | Up to 3 Discogs-400 style guesses, best first. `label` is `Group---Style`; `score` is 0–1. May be empty. |
| `vocals.hasVocals` | yes | True when the song has singing. |
| `vocals.probability` | yes | Probability of singing, 0–1. |
| `language` | no | Whisper language code and its probability. `null` or missing for instrumentals or when unknown. |
| `bpm` | no | Tempo and the detector's confidence (not 0–1; higher is surer). |
| `key` | no | Key name (`C major`, `F# minor` …) and strength 0–1. |
| `danceability` | yes | 0–1. |
| `moods` | yes | `happy`, `sad`, `relaxed`, `aggressive`, each 0–1. |
| `party`, `acoustic`, `electronic` | no | Scores, each 0–1 (Essentia's party, acoustic and electronic classifiers). Party and acoustic are moods; electronic is saved but not shown. Missing means the AI gives the song neither mood. |
| `instruments` | no | All 40 Jamendo instrument labels with their score, 0–1 (3 decimals). Missing means the song has no Instrument tags. |
| `embedding` | yes | `embedding.size` float32 values, encoded as `embedding.encoding` says. |

## How the app reads it
- **Matching:** a song on the phone matches an entry when the file names are equal and the song's folder ends with the entry's `relativePath`, by whole folder names (`Music/K-Pop/` ends with `K-Pop/`, not with `Pop/`). Case, Latin accents and Unicode composition are ignored, because macOS often stores names decomposed. If several entries fit a song, the one with the longest `relativePath` wins. An entry that fits two songs equally well is not used, so a wrong song never gets tags.
- **Writing:** matched songs get a `song_analysis` row with `source = imported`. A second import replaces earlier imported rows. Songs tagged on the phone (`source = phone`) keep their tags, and the user's label fixes are never touched.
- **Moods and instruments:** the raw scores are stored, so the rules can be retuned later (`labels` in `assets/config/tuning.json`). A mood (relaxed, happy, sad, aggressive, party, acoustic) shows when its score is at least 0.7, and the strongest of the first four always shows; a song can have several. An Instrument tag shows when its label is among the song's 3 highest of the 40 scores and scores at least 0.3: `piano` is Piano, `synthesizer` Synth, `drums` Drums, `violin` Violin, and `guitar`, `electricguitar`, `acousticguitar` and `classicalguitar` are all Guitar (shown once). Other labels show nothing. The user's fixes win over these rules.
- **Report:** entries in the file, songs matched, entries with no song, entries that fit several songs, malformed entries skipped (with the first reasons), and songs that kept their phone tags.
- **Errors:** a file that is not JSON, has another `format`, a higher `version`, or another embedding size or encoding is refused with a message. A malformed song entry is skipped and counted; the rest still import.

## Growing the format
Within version 1, new keys are optional only: a missing key means the old behaviour, and the app ignores keys it does not know. A change that old apps cannot read bumps `version`.

## Making a file
In the private music-lora project: `uv run --with numpy python tagger/export_app_tags.py` builds `results/full/app-tags.json` from `results/full/tags.csv`, `embeddings.npy` and `embeddings_index.csv`.
