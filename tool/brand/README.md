# Icon and README header

Suzu's icon is "Bell on a cord": a white bell on Bright orange #ff6200. These scripts build every
file of it from the brand design's numbers.

`make_icon.py` writes the Android icon files:
- `drawable/ic_launcher_foreground.xml`, `drawable/ic_launcher_monochrome.xml` and
  `values/ic_launcher_colors.xml`: the adaptive icon (`mipmap-anydpi-v26/ic_launcher.xml`), with
  the one-colour layer for themed icons (Android 13+).
- `mipmap-*/ic_launcher.png`: the icon for Android 7.0 and 7.1, which have no adaptive icons.
- `drawable/ic_notification.xml`: the white notification icon.

It also writes preview pictures of each layer, the launcher masks, the themed icon and the
notification icon to the folder you give it.

```
uv run --no-project --with skia-python python tool/brand/make_icon.py . /tmp/suzu-icon-previews
python3 -I tool/brand/make_readme_header.py .
```

`make_readme_header.py` writes `docs/images/suzu-header-light.png` and `-dark.png` (1280 × 320)
for the top of the README. It needs Google Chrome. The app draws the same icon itself in
`lib/core/widgets/suzu_icon.dart`; change both together.
