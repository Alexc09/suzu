import 'package:flutter/widgets.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';

typedef Feature = ({IconData icon, String name, String line});
typedef FeatureGroup = ({String label, List<Feature> features});

/// What the page "All features" lists (prototype `GROUPS` in tonal-tour.js).
List<FeatureGroup> featureGroups(AppLocalizations l10n) => [
  (
    label: l10n.featureGroupUnderstands,
    features: [
      (
        icon: AppIcons.autoAwesome,
        name: l10n.featureSongAnalysisName,
        line: l10n.featureSongAnalysisLine,
      ),
      (icon: AppIcons.search, name: l10n.featureSearchName, line: l10n.featureSearchLine),
      (
        icon: AppIcons.playlistAddCheck,
        name: l10n.featureSmartPlaylistsName,
        line: l10n.featureSmartPlaylistsLine,
      ),
      (
        icon: AppIcons.bubbleChart,
        name: l10n.featureSoundMixesName,
        line: l10n.featureSoundMixesLine,
      ),
      (
        icon: AppIcons.holidayVillage,
        name: l10n.featureMusicMapName,
        line: l10n.featureMusicMapLine,
      ),
      (
        icon: AppIcons.joinInner,
        name: l10n.featureMoreLikeThisName,
        line: l10n.featureMoreLikeThisLine,
      ),
      (
        icon: AppIcons.shuffle,
        name: l10n.featureShuffleSimilarityName,
        line: l10n.featureShuffleSimilarityLine,
      ),
    ],
  ),
  (
    label: l10n.featureGroupSound,
    features: [
      (icon: AppIcons.headphones, name: l10n.featureEqualizerName, line: l10n.featureEqualizerLine),
      (icon: AppIcons.volumeUp, name: l10n.featureLoudnessName, line: l10n.featureLoudnessLine),
      (icon: AppIcons.tune, name: l10n.featureEffectsName, line: l10n.featureEffectsLine),
      (icon: AppIcons.audioFile, name: l10n.songFileTitle, line: l10n.featureSongFileLine),
      (icon: AppIcons.speed, name: l10n.featureSpeedPitchName, line: l10n.featureSpeedPitchLine),
    ],
  ),
  (
    label: l10n.featureGroupPlayAlong,
    features: [
      (icon: AppIcons.musicNote, name: l10n.featureChordsName, line: l10n.featureChordsLine),
      (
        icon: AppIcons.repeat,
        name: l10n.featureProgressionsName,
        line: l10n.featureProgressionsLine,
      ),
      (icon: AppIcons.lyrics, name: l10n.featureLyricsName, line: l10n.featureLyricsLine),
    ],
  ),
  (
    label: l10n.featureGroupLibrary,
    features: [
      (icon: AppIcons.contentCut, name: l10n.featureTrimName, line: l10n.featureTrimLine),
      (icon: AppIcons.editNote, name: l10n.featureEditTagsName, line: l10n.featureEditTagsLine),
      (icon: AppIcons.insights, name: l10n.featureStatsName, line: l10n.featureStatsLine),
      (icon: AppIcons.favorite, name: l10n.featureFavouritesName, line: l10n.featureFavouritesLine),
      (
        icon: AppIcons.swapVert,
        name: l10n.featurePlaylistFilesName,
        line: l10n.featurePlaylistFilesLine,
      ),
      (icon: AppIcons.backup, name: l10n.featureBackupName, line: l10n.featureBackupLine),
      (icon: AppIcons.delete, name: l10n.featureDeleteName, line: l10n.featureDeleteLine),
    ],
  ),
  (
    label: l10n.featureGroupPhone,
    features: [
      (icon: AppIcons.directionsCar, name: l10n.featureCarName, line: l10n.featureCarLine),
      (icon: AppIcons.widgets, name: l10n.featureWidgetsName, line: l10n.featureWidgetsLine),
      (icon: AppIcons.bedtime, name: l10n.featureSleepTimerName, line: l10n.featureSleepTimerLine),
      (icon: AppIcons.palette, name: l10n.featureThemesName, line: l10n.featureThemesLine),
      (icon: AppIcons.translate, name: l10n.featureLanguagesName, line: l10n.featureLanguagesLine),
    ],
  ),
];
