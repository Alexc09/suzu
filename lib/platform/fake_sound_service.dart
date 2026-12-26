import 'dart:async';

import 'package:flutter/services.dart';

import 'models.dart';
import 'sound_service.dart';

/// In-memory [SoundService] that behaves like the Kotlin SoundBridge: the same starting settings
/// (`DefaultOutputSounds`), the same order (fixed outputs first, then devices most recently
/// connected first), `isNew` until a save, forgetting refused for the fixed outputs and the one
/// that plays now, and a forgotten device brought back in its old place by a save. Tests drive
/// the "phone" with [connect] and [playOn], and read [saved] and [forgotten].
class FakeSoundService implements SoundService {
  FakeSoundService({this.activeOutputId = SoundOutput.phoneId, List<SoundOutput>? outputs})
    : _outputs = outputs ?? fixedOutputs();

  /// The Kotlin starting settings: equalizer on, flat, auto preamp, levelling off, −14 LUFS.
  static const OutputSound flat = OutputSound(
    isEqOn: true,
    preset: 'flat',
    bassDb: 0,
    trebleDb: 0,
    points: [],
    isPreampAuto: true,
    preampDb: 0,
    autoEqId: null,
    autoEqFilters: [],
    isLevellingOn: true,
    targetLufs: -14,
    isSofteningOn: false,
  );

  /// Phone speaker: the Vocal preset (levelling is on for every output).
  static final OutputSound phoneDefault = flat.copyWith(
    preset: 'vocal',
    points: const [
      EqPoint(frequencyHz: 200, gainDb: -2, q: 0.9),
      EqPoint(frequencyHz: 1800, gainDb: 2.5, q: 1.0),
      EqPoint(frequencyHz: 4000, gainDb: 3, q: 1.2),
    ],
  );

  /// USB: equalizer off.
  static final OutputSound usbDefault = flat.copyWith(isEqOn: false);

  static List<SoundOutput> fixedOutputs() => [
    SoundOutput(
      id: SoundOutput.phoneId,
      name: '',
      kind: SoundOutputKind.phoneSpeaker,
      isNew: false,
      sound: phoneDefault,
    ),
    const SoundOutput(
      id: SoundOutput.wiredId,
      name: '',
      kind: SoundOutputKind.wired,
      isNew: false,
      sound: flat,
    ),
    SoundOutput(
      id: SoundOutput.usbId,
      name: '',
      kind: SoundOutputKind.usb,
      isNew: false,
      sound: usbDefault,
    ),
  ];

  /// The output music plays on; change it with [playOn] so the page hears about it.
  String activeOutputId;
  final List<SoundOutput> _outputs;
  final Map<String, int> _forgottenPlaces = {};
  final _states = StreamController<SoundState>.broadcast();

  /// A full phone: [save] keeps and plays the settings, and fails.
  bool isFull = false;

  /// Every [save] call, in order.
  final List<SoundOutput> saved = [];

  /// Every successful [forget] call, in order.
  final List<String> forgotten = [];

  int readCount = 0;

  SoundState get state =>
      SoundState(activeOutputId: activeOutputId, outputs: List.unmodifiable(_outputs));

  @override
  Future<SoundState> read() async {
    readCount++;
    return state;
  }

  @override
  Stream<SoundState> get states => _states.stream;

  @override
  Future<void> save(SoundOutput output) async {
    saved.add(output);
    final kept = output.copyWith(isNew: false);
    final index = _outputs.indexWhere((known) => known.id == output.id);
    if (index >= 0) {
      _outputs[index] = kept;
    } else {
      final place = _forgottenPlaces.remove(output.id) ?? _outputs.length;
      _outputs.insert(place.clamp(_fixedCount, _outputs.length), kept);
    }
    if (isFull) throw PlatformException(code: 'IOException');
  }

  /// What [exportSettings] answers, standing in for Kotlin's settings file.
  Map<String, Object?> exportedSettings = const {'version': 1, 'outputs': <Object?>[]};

  /// Each [importSettings] call's settings.
  final List<Map<String, Object?>> imported = [];

  @override
  Future<Map<String, Object?>> exportSettings() async => exportedSettings;

  /// Refuses what Kotlin refuses (no `outputs` list, or an unknown version); else the settings
  /// become what [exportSettings] answers.
  @override
  Future<void> importSettings(Map<String, Object?> settings) async {
    final version = settings['version'];
    if (version is! int || version != 1 || settings['outputs'] is! List) {
      throw PlatformException(code: 'invalid-sound-settings', message: 'not sound settings');
    }
    imported.add(settings);
    exportedSettings = settings;
  }

  /// The loudness the player has, by MediaStore id.
  final Map<int, double> measuredLoudness = {};

  /// Set to make [saveMeasuredLoudness] fail, like a full disk.
  bool isLoudnessRefused = false;

  @override
  Future<void> saveMeasuredLoudness(Map<int, double?> lufsByMediaStoreId) async {
    if (isLoudnessRefused) throw PlatformException(code: 'IOException');
    for (final MapEntry(key: id, value: lufs) in lufsByMediaStoreId.entries) {
      lufs == null ? measuredLoudness.remove(id) : measuredLoudness[id] = lufs;
    }
  }

  /// Each [replaceSongTempos] call's tempos.
  final List<Map<int, double>> sentTempos = [];

  @override
  Future<void> replaceSongTempos(Map<int, double> bpmByMediaStoreId) async =>
      sentTempos.add(bpmByMediaStoreId);

  /// What [levelledSong] answers, by song id; a song that is not here can't be read. Kotlin works
  /// the gain out, so this fake does not: change it with [setLevelledSong].
  final Map<int, LevelledSong> levelledSongs = {};
  final _levellingChanges = StreamController<int?>.broadcast();

  @override
  Future<LevelledSong?> levelledSong({required int songId, required int mediaStoreId}) async {
    levelledSongCalls++;
    await levelledSongDelay;
    return levelledSongs[songId];
  }

  @override
  Stream<int?> get levellingChanges => _levellingChanges.stream;

  /// How often [levelledSong] was asked: each time Kotlin reads the file's tags.
  int levelledSongCalls = 0;

  /// While set, [levelledSong] answers only once this is done, as when a file is slow to read.
  Future<void>? levelledSongDelay;

  /// Kotlin has another answer for [songId] now, and says so: for that song alone when
  /// [mediaStoreId] is given, else for any song.
  void setLevelledSong(int songId, LevelledSong song, {int? mediaStoreId}) {
    levelledSongs[songId] = song;
    _levellingChanges.add(mediaStoreId);
  }

  @override
  Future<void> forget(String outputId) async {
    final index = _outputs.indexWhere((known) => known.id == outputId);
    if (index < 0) return;
    if (_outputs[index].isFixed || outputId == activeOutputId) {
      throw PlatformException(
        code: 'sound-forget-refused',
        message: '$outputId can\'t be forgotten',
      );
    }
    _outputs.removeAt(index);
    _forgottenPlaces[outputId] = index;
    forgotten.add(outputId);
  }

  /// A Bluetooth device named [name] connects: new ones start flat and marked new, at the front
  /// of the devices; music then plays on it. Sends the state like Kotlin.
  void connect(String name, {SoundOutputKind kind = SoundOutputKind.bluetooth}) {
    final id = '${kind == SoundOutputKind.bluetooth ? 'bt' : 'other'}:$name';
    final index = _outputs.indexWhere((known) => known.id == id);
    final output = index >= 0
        ? _outputs.removeAt(index)
        : SoundOutput(id: id, name: name, kind: kind, isNew: true, sound: flat);
    _outputs.insert(_fixedCount, output);
    playOn(id);
  }

  /// Music moves to the known output [outputId]; sends the state like Kotlin.
  void playOn(String outputId) {
    activeOutputId = outputId;
    _states.add(state);
  }

  int get _fixedCount => _outputs.where((output) => output.isFixed).length;

  void dispose() {
    _states.close();
    _levellingChanges.close();
  }
}
