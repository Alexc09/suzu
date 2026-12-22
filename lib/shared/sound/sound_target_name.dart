import '../../core/l10n/app_localizations.dart';

/// Quiet, Normal, Loud by their place in tuning's targets.
String soundTargetName(AppLocalizations l10n, int index) => switch (index) {
  0 => l10n.soundTargetQuiet,
  1 => l10n.soundTargetNormal,
  _ => l10n.soundTargetLoud,
};
