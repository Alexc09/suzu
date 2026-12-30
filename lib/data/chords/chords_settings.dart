import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/models.dart' show ChordModel;
import '../settings/key_value_settings.dart';
import '../settings/settings_providers.dart';
import 'chord_quality.dart' show ChordNotation;
import 'chord_shapes.dart';

export 'chord_quality.dart' show ChordNotation;

/// How the shapes are shown.
enum ChordStyle { bigChord, cards, table }

/// How Overview (only the chords, no shapes) is shown.
enum ChordOverview { table, bigLetters }

/// What the table of Overview writes for a chord: its name, its Roman numeral in the key, or both.
enum ChordTableLabels { chords, both, numbers }

/// Capo: 0 is off.
const int maxCapoFret = 7;

/// Everything the user can choose about chords.
@immutable
class ChordsSettings {
  const ChordsSettings({
    this.isOverview = false,
    this.instrument = ChordInstrument.guitar,
    this.style = ChordStyle.bigChord,
    this.overview = ChordOverview.table,
    this.tableLabels = ChordTableLabels.chords,
    this.notation = ChordNotation.full,
    this.guitarCapo = 0,
    this.ukuleleCapo = 0,
    this.isLeftHanded = false,
    this.isWithLyrics = false,
    this.model = ChordModel.fast,
  });

  /// Overview instead of Shapes. [instrument] stays, so Shapes goes back to it.
  final bool isOverview;
  final ChordInstrument instrument;
  final ChordStyle style;
  final ChordOverview overview;
  final ChordTableLabels tableLabels;
  final ChordNotation notation;
  final int guitarCapo;
  final int ukuleleCapo;
  final bool isLeftHanded;

  /// Lyrics › "With chords".
  final bool isWithLyrics;
  final ChordModel model;

  /// The capo of what is shown now. Overview shows the chords as they sound.
  int get capo => isOverview
      ? 0
      : switch (instrument) {
          ChordInstrument.guitar => guitarCapo,
          ChordInstrument.ukulele => ukuleleCapo,
          ChordInstrument.piano || ChordInstrument.bass => 0,
        };

  /// With the capo of the instrument shown now at [fret]; unchanged when it takes none.
  ChordsSettings withCapo(int fret) {
    if (isOverview) return this;
    final kept = fret.clamp(0, maxCapoFret);
    return switch (instrument) {
      ChordInstrument.guitar => copyWith(guitarCapo: kept),
      ChordInstrument.ukulele => copyWith(ukuleleCapo: kept),
      ChordInstrument.piano || ChordInstrument.bass => this,
    };
  }

  ChordsSettings copyWith({
    bool? isOverview,
    ChordInstrument? instrument,
    ChordStyle? style,
    ChordOverview? overview,
    ChordTableLabels? tableLabels,
    ChordNotation? notation,
    int? guitarCapo,
    int? ukuleleCapo,
    bool? isLeftHanded,
    bool? isWithLyrics,
    ChordModel? model,
  }) => ChordsSettings(
    isOverview: isOverview ?? this.isOverview,
    instrument: instrument ?? this.instrument,
    style: style ?? this.style,
    overview: overview ?? this.overview,
    tableLabels: tableLabels ?? this.tableLabels,
    notation: notation ?? this.notation,
    guitarCapo: guitarCapo ?? this.guitarCapo,
    ukuleleCapo: ukuleleCapo ?? this.ukuleleCapo,
    isLeftHanded: isLeftHanded ?? this.isLeftHanded,
    isWithLyrics: isWithLyrics ?? this.isWithLyrics,
    model: model ?? this.model,
  );

  Map<String, Object> _toEntries() => {
    'chords.isOverview': isOverview,
    'chords.instrument': instrument.name,
    'chords.style': style.name,
    'chords.overview': overview.name,
    'chords.tableLabels': tableLabels.name,
    'chords.notation': notation.name,
    'chords.guitarCapo': guitarCapo,
    'chords.ukuleleCapo': ukuleleCapo,
    'chords.isLeftHanded': isLeftHanded,
    'chords.isWithLyrics': isWithLyrics,
    'chords.model': model.name,
  };

  @override
  bool operator ==(Object other) =>
      other is ChordsSettings && mapEquals(other._toEntries(), _toEntries());

  @override
  int get hashCode => Object.hashAll(_toEntries().values);
}

/// Saves [ChordsSettings] in the app's settings file. A missing or wrong value reads as its default.
class ChordsSettingsStore {
  ChordsSettingsStore(this._settings);

  final KeyValueSettings _settings;

  Future<ChordsSettings> read() async {
    final saved = await _settings.readAll();
    bool? flag(String key) => switch (saved[key]) {
      final bool value => value,
      _ => null,
    };
    int? fret(String key) => switch (saved[key]) {
      final int value => value.clamp(0, maxCapoFret),
      _ => null,
    };
    T? choice<T extends Enum>(String key, List<T> values) =>
        values.where((value) => value.name == saved[key]).firstOrNull;
    return const ChordsSettings().copyWith(
      isOverview: flag('chords.isOverview'),
      instrument: choice('chords.instrument', ChordInstrument.values),
      style: choice('chords.style', ChordStyle.values),
      overview: choice('chords.overview', ChordOverview.values),
      tableLabels: choice('chords.tableLabels', ChordTableLabels.values),
      notation: choice('chords.notation', ChordNotation.values),
      guitarCapo: fret('chords.guitarCapo'),
      ukuleleCapo: fret('chords.ukuleleCapo'),
      isLeftHanded: flag('chords.isLeftHanded'),
      isWithLyrics: flag('chords.isWithLyrics'),
      model: choice('chords.model', ChordModel.values),
    );
  }

  Future<void> save(ChordsSettings value) => _settings.writeAll(value._toEntries());
}

final chordsSettingsStoreProvider = Provider<ChordsSettingsStore>(
  (ref) => ChordsSettingsStore(ref.watch(keyValueSettingsProvider)),
);

/// The user's choices; the defaults until the saved ones are read.
class ChordsSettingsController extends Notifier<ChordsSettings> {
  late Future<void> _restoring;

  @override
  ChordsSettings build() {
    _restoring = _restore();
    return const ChordsSettings();
  }

  Future<void> _restore() async {
    final saved = await ref.read(chordsSettingsStoreProvider).read();
    if (ref.mounted) state = saved;
  }

  /// After a restore wrote the settings file. The old values stay until the new ones are read: with
  /// the defaults in between, a running detailed analysis would stop.
  Future<void> reloadSaved() => _restoring = _restore();

  /// Waits for the saved values first, so an early change never saves defaults over them.
  Future<void> change(ChordsSettings Function(ChordsSettings settings) update) async {
    await _restoring;
    if (!ref.mounted) return;
    state = update(state);
    await ref.read(chordsSettingsStoreProvider).save(state);
  }
}

final chordsSettingsProvider = NotifierProvider<ChordsSettingsController, ChordsSettings>(
  ChordsSettingsController.new,
);
