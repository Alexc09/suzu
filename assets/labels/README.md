# Style labels the AI knows

`discogs400_styles.json` lists every style the tagging model can guess, so the "Wrong tag?" sheet can offer any of them in its style search, not only the styles already in the library.

- Source: the `classes` list of Essentia's Genre Discogs400 model, `genre_discogs400-discogs-effnet-1.json` (https://essentia.upf.edu/models/classification-heads/genre_discogs400/). Only the label names are stored here. The model and its labels are CC BY-NC-SA 4.0 (non-commercial use only).
- Format: `{"model": "<which model the list is from>", "styles": ["Group---Style", ...]}`.
- Each entry is a group and a style joined by `---` (for example `Electronic---Trip Hop`). The app shows the part after `---`; a style under two groups (`Electronic---Trip Hop`, `Hip Hop---Trip Hop`) shows as one label.
- Keep the model's exact spelling: the saved tags use the same names, and a changed name no longer matches them.
- When the app switches to another model, replace the whole list with that model's labels and update `model`.
- Checked by `test/data/labels/style_catalogue_test.dart` (400 entries, each `Group---Style`, no repeats). A bad entry is skipped at run time; a missing or broken file gives an empty list, and the app still starts.
