import '../l10n/app_localizations.dart';
import 'shuffle_choice.dart';

/// The on-screen name of [kind]: "Off", "Shuffle" or "Shuffle by similarity".
String shuffleKindName(AppLocalizations l10n, ShuffleKind kind) =>
    switch (kind) {
      ShuffleKind.off => l10n.shuffleKindOff,
      ShuffleKind.random => l10n.shuffleKindRandom,
      ShuffleKind.similarity => l10n.shuffleKindSimilarity,
    };
