# assets/config

Editable files the app reads once at start. Code holds only the logic and the defaults.

## tuning.json

Tunable numbers for the AI features. Read by `lib/data/config/tuning.dart`.

- A missing, wrong-type or out-of-range value falls back to its built-in default (the same numbers as below). The app still starts; the problems are listed in the load result.
- A different `version` than the app knows makes the app use all defaults.
- `test/data/tuning_content_test.dart` fails if this file has any problem. Run `flutter test test/data/tuning_content_test.dart` after editing.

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
| `labels.styleTopGuesses` | 3 | 1–3 | A song counts under a style among its first this-many guesses… |
| `labels.styleMinScore` | 0.1 | 0–1 | …with at least this score. |
| `labels.languageMinConfidence` | 0.7 | 0–1 | A language shows only for songs with singing and at least this confidence. |
