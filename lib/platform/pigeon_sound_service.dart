import 'dart:async';
import 'dart:convert';

import 'bridge/bridge.g.dart' as pg;
import 'models.dart';
import 'sound_service.dart';

/// [SoundService] backed by the Kotlin SoundBridge.
class PigeonSoundService implements SoundService {
  PigeonSoundService({pg.SoundHostApi? hostApi}) : _hostApi = hostApi ?? pg.SoundHostApi() {
    pg.SoundEvents.setUp(_SoundEventsReceiver(_states.add, _levellingChanges.add));
  }

  final pg.SoundHostApi _hostApi;
  final _states = StreamController<SoundState>.broadcast();
  final _levellingChanges = StreamController<int?>.broadcast();

  @override
  Future<SoundState> read() async => soundStateFromBridge(await _hostApi.getSoundState());

  @override
  Stream<SoundState> get states => _states.stream;

  @override
  Future<void> save(SoundOutput output) => _hostApi.setOutputSound(soundOutputToBridge(output));

  @override
  Future<void> forget(String outputId) => _hostApi.forgetOutput(outputId);

  @override
  Future<Map<String, Object?>> exportSettings() async =>
      jsonDecode(await _hostApi.exportSoundSettings()) as Map<String, Object?>;

  @override
  Future<void> importSettings(Map<String, Object?> settings) =>
      _hostApi.importSoundSettings(jsonEncode(settings));

  @override
  Future<void> saveMeasuredLoudness(Map<int, double?> lufsByMediaStoreId) =>
      _hostApi.saveMeasuredLoudness(lufsByMediaStoreId);

  @override
  Future<void> replaceSongTempos(Map<int, double> bpmByMediaStoreId) =>
      _hostApi.replaceSongTempos(bpmByMediaStoreId);

  @override
  Future<LevelledSong?> levelledSong({required int songId, required int mediaStoreId}) async {
    final song = await _hostApi.getLevelledSong(songId, mediaStoreId);
    return song == null ? null : levelledSongFromBridge(song);
  }

  @override
  Stream<int?> get levellingChanges => _levellingChanges.stream;

  void dispose() {
    pg.SoundEvents.setUp(null);
    _states.close();
    _levellingChanges.close();
  }
}

class _SoundEventsReceiver implements pg.SoundEvents {
  _SoundEventsReceiver(this._onState, this._onLevelling);

  final void Function(SoundState) _onState;
  final void Function(int?) _onLevelling;

  @override
  void onSoundStateChanged(pg.SoundState state) => _onState(soundStateFromBridge(state));

  @override
  void onLevellingChanged(int? mediaStoreId) => _onLevelling(mediaStoreId);
}

LevelledSong levelledSongFromBridge(pg.LevelledSong song) => LevelledSong(
  loudnessLufs: song.loudnessLufs,
  origin: switch (song.origin) {
    pg.LoudnessOrigin.tag => LoudnessOrigin.tag,
    pg.LoudnessOrigin.measured => LoudnessOrigin.measured,
    pg.LoudnessOrigin.notMeasuredYet => LoudnessOrigin.notMeasuredYet,
    pg.LoudnessOrigin.cantBeMeasured => LoudnessOrigin.cantBeMeasured,
  },
  isLevellingOn: song.isLevellingOn,
  targetLufs: song.targetLufs,
  gainDb: song.gainDb,
  missingDb: song.missingDb,
  isFromNextStart: song.isFromNextStart,
  outputKind: _outputKindFromBridge(song.outputKind),
  outputName: song.outputName,
  isSofteningOn: song.isSofteningOn,
);

SoundOutputKind _outputKindFromBridge(pg.SoundOutputKind kind) => switch (kind) {
  pg.SoundOutputKind.phoneSpeaker => SoundOutputKind.phoneSpeaker,
  pg.SoundOutputKind.wired => SoundOutputKind.wired,
  pg.SoundOutputKind.usb => SoundOutputKind.usb,
  pg.SoundOutputKind.bluetooth => SoundOutputKind.bluetooth,
  pg.SoundOutputKind.other => SoundOutputKind.other,
};

SoundState soundStateFromBridge(pg.SoundState state) => SoundState(
  activeOutputId: state.activeOutputId,
  outputs: List.unmodifiable(state.outputs.map(soundOutputFromBridge)),
);

SoundOutput soundOutputFromBridge(pg.SoundOutput output) => SoundOutput(
  id: output.id,
  name: output.name,
  kind: _outputKindFromBridge(output.kind),
  isNew: output.isNew,
  sound: _soundFromBridge(output.sound),
);

pg.SoundOutput soundOutputToBridge(SoundOutput output) => pg.SoundOutput(
  id: output.id,
  name: output.name,
  kind: switch (output.kind) {
    SoundOutputKind.phoneSpeaker => pg.SoundOutputKind.phoneSpeaker,
    SoundOutputKind.wired => pg.SoundOutputKind.wired,
    SoundOutputKind.usb => pg.SoundOutputKind.usb,
    SoundOutputKind.bluetooth => pg.SoundOutputKind.bluetooth,
    SoundOutputKind.other => pg.SoundOutputKind.other,
  },
  isNew: output.isNew,
  sound: _soundToBridge(output.sound),
);

OutputSound _soundFromBridge(pg.OutputSound sound) => OutputSound(
  isEqOn: sound.isEqOn,
  preset: sound.preset,
  bassDb: sound.bassDb,
  trebleDb: sound.trebleDb,
  points: List.unmodifiable([
    for (final point in sound.points)
      EqPoint(frequencyHz: point.frequencyHz, gainDb: point.gainDb, q: point.q),
  ]),
  isPreampAuto: sound.isPreampAuto,
  preampDb: sound.preampDb,
  autoEqId: sound.autoEqId,
  autoEqFilters: List.unmodifiable([
    for (final filter in sound.autoEqFilters)
      EqFilter(
        type: switch (filter.type) {
          pg.EqFilterType.lowShelf => EqFilterType.lowShelf,
          pg.EqFilterType.peak => EqFilterType.peak,
          pg.EqFilterType.highShelf => EqFilterType.highShelf,
        },
        frequencyHz: filter.frequencyHz,
        gainDb: filter.gainDb,
        q: filter.q,
      ),
  ]),
  isLevellingOn: sound.isLevellingOn,
  targetLufs: sound.targetLufs,
  isSofteningOn: sound.isSofteningOn,
);

pg.OutputSound _soundToBridge(OutputSound sound) => pg.OutputSound(
  isEqOn: sound.isEqOn,
  preset: sound.preset,
  bassDb: sound.bassDb,
  trebleDb: sound.trebleDb,
  points: [
    for (final point in sound.points)
      pg.EqPoint(frequencyHz: point.frequencyHz, gainDb: point.gainDb, q: point.q),
  ],
  isPreampAuto: sound.isPreampAuto,
  preampDb: sound.preampDb,
  autoEqId: sound.autoEqId,
  autoEqFilters: [
    for (final filter in sound.autoEqFilters)
      pg.EqFilter(
        type: switch (filter.type) {
          EqFilterType.lowShelf => pg.EqFilterType.lowShelf,
          EqFilterType.peak => pg.EqFilterType.peak,
          EqFilterType.highShelf => pg.EqFilterType.highShelf,
        },
        frequencyHz: filter.frequencyHz,
        gainDb: filter.gainDb,
        q: filter.q,
      ),
  ],
  isLevellingOn: sound.isLevellingOn,
  targetLufs: sound.targetLufs,
  isSofteningOn: sound.isSofteningOn,
);
