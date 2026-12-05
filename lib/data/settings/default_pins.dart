import '../database/enums.dart';
import '../logic/labels.dart';
import '../repositories/labels_repository.dart';
import 'key_value_settings.dart';

/// A label pinned to the Styles tab on first use: a short style name or a
/// language code.
class DefaultPin {
  const DefaultPin(this.kind, this.name);
  final LabelKind kind;

  /// Short style name ("Soundtrack"), Whisper language code ("ja"), or a
  /// Sound or Instrument tag name ("piano").
  final String name;
}

/// The Styles tab's default pins (spec §6.7: J-pop, K-pop, Soundtrack,
/// Ambient, Japanese). The one place this list lives; it may move to an
/// editable file in `assets/config/` later.
const List<DefaultPin> defaultPins = [
  DefaultPin(LabelKind.style, 'J-pop'),
  DefaultPin(LabelKind.style, 'K-pop'),
  DefaultPin(LabelKind.style, 'Soundtrack'),
  DefaultPin(LabelKind.style, 'Ambient'),
  DefaultPin(LabelKind.language, 'ja'),
];

/// The stored labels for [pins] that the library has songs for, in [pins]
/// order: a style becomes its full label ("Stage & Screen---Soundtrack").
List<(LabelKind, String)> resolveDefaultPins(
  List<DefaultPin> pins,
  LibraryLabels labels,
) {
  return [
    for (final pin in pins)
      if (_storedLabel(pin, labels) case final label?) (pin.kind, label),
  ];
}

String? _storedLabel(DefaultPin pin, LibraryLabels labels) =>
    switch (pin.kind) {
      LabelKind.style => labels.styleCountFor(pin.name)?.label,
      LabelKind.language =>
        labels.allLanguageCounts
            .where((c) => c.label == pin.name)
            .firstOrNull
            ?.label,
      LabelKind.sound => _familyLabel(labels.families.allSoundCounts, pin),
      LabelKind.instrument => _familyLabel(
        labels.families.allInstrumentCounts,
        pin,
      ),
    };

String? _familyLabel(List<FamilyLabelCount> counts, DefaultPin pin) =>
    counts.where((c) => c.label == pin.name).firstOrNull?.label;

/// Pins [defaultPins] once, the first time the library has tags. Later the
/// user's own pins and unpins are never touched again.
class DefaultPinsSeeder {
  DefaultPinsSeeder(this._settings, this._labels);

  final KeyValueSettings _settings;
  final LabelsRepository _labels;

  static const String isSeededKey = 'styles.defaultPinsSeeded';

  /// Returns true when it pinned now; false when already done, or when no
  /// song has tags yet (it tries again next time).
  Future<bool> seedOnce() async {
    if (await _settings.read(isSeededKey) == true) return false;
    final labels = await _labels.libraryLabels();
    final hasTags =
        labels.allStyleCounts.isNotEmpty || labels.allLanguageCounts.isNotEmpty;
    if (!hasTags) return false;
    for (final (kind, label) in resolveDefaultPins(defaultPins, labels)) {
      await _labels.pin(kind, label);
    }
    await _settings.write(isSeededKey, true);
    return true;
  }
}
