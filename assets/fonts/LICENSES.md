# Bundled fonts and their licences

The app bundles its fonts so it works offline. Each font below was downloaded from Google's
official GitHub repository on 2026-12-04 and cut down with fontTools' instancer to the axes and
weights the design uses (all glyphs kept). Cutting a font down makes a "Modified Version" under
the OFL; none of these fonts has a Reserved Font Name, so the family names stay.

| File | Font | Licence | Source | Kept |
|---|---|---|---|---|
| `Figtree-Variable.ttf` | Figtree, © 2022 The Figtree Project Authors | SIL Open Font License 1.1 (`OFL-Figtree.txt`) | github.com/google/fonts `ofl/figtree/Figtree[wght].ttf` | weight 500–800 |
| `RobotoFlex-Variable.ttf` | Roboto Flex, © 2017 The Roboto Flex Project Authors | SIL Open Font License 1.1 (`OFL-RobotoFlex.txt`) | github.com/google/fonts `ofl/robotoflex/RobotoFlex[GRAD,opsz,slnt,wdth,wght].ttf` | weight 300–700; optical size 14, grade 0, width 100, slant 0 fixed |
| `MaterialSymbolsRounded-Variable.ttf` | Material Symbols Rounded, © Google | Apache License 2.0 (`LICENSE-MaterialSymbols.txt`) | github.com/google/material-design-icons `variablefont/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf` | fill 0–1, weight 400–500; grade 0 and optical size 24 fixed |

The icon codepoints used in `lib/core/theme/app_icons.dart` come from the `.codepoints` file next
to the Material Symbols font in the same repository. The licence files here ship with the app: they
are listed in `pubspec.yaml` and shown on About › "All open-source licences" (`fontLicences` in
`lib/features/settings/credits.dart`).
