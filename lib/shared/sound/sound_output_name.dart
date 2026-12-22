import '../../core/l10n/app_localizations.dart';
import '../../platform/models.dart';

/// An output's name: translated for the fixed outputs, the device's own [name] otherwise.
String soundOutputName(AppLocalizations l10n, SoundOutputKind kind, String name) => switch (kind) {
  SoundOutputKind.phoneSpeaker => l10n.soundOutputPhone,
  SoundOutputKind.wired => l10n.soundOutputWired,
  SoundOutputKind.usb => l10n.soundOutputUsb,
  SoundOutputKind.bluetooth || SoundOutputKind.other => name,
};
