import 'package:flutter/foundation.dart';

/// What kind of output a [SoundOutput] is.
enum SoundOutputKind { phoneSpeaker, wired, usb, bluetooth, other }

/// One parametric equalizer point: a peaking filter.
@immutable
class EqPoint {
  const EqPoint({required this.frequencyHz, required this.gainDb, required this.q});

  final double frequencyHz;
  final double gainDb;
  final double q;

  EqPoint copyWith({double? frequencyHz, double? gainDb, double? q}) => EqPoint(
    frequencyHz: frequencyHz ?? this.frequencyHz,
    gainDb: gainDb ?? this.gainDb,
    q: q ?? this.q,
  );

  @override
  bool operator ==(Object other) =>
      other is EqPoint &&
      other.frequencyHz == frequencyHz &&
      other.gainDb == gainDb &&
      other.q == q;

  @override
  int get hashCode => Object.hash(frequencyHz, gainDb, q);

  @override
  String toString() => 'EqPoint($frequencyHz Hz, $gainDb dB, Q $q)';
}

enum EqFilterType { lowShelf, peak, highShelf }

/// One biquad filter: an AutoEq correction's filter, a shelf or a point.
@immutable
class EqFilter {
  const EqFilter({
    required this.type,
    required this.frequencyHz,
    required this.gainDb,
    required this.q,
  });

  final EqFilterType type;
  final double frequencyHz;
  final double gainDb;
  final double q;

  @override
  bool operator ==(Object other) =>
      other is EqFilter &&
      other.type == type &&
      other.frequencyHz == frequencyHz &&
      other.gainDb == gainDb &&
      other.q == q;

  @override
  int get hashCode => Object.hash(type, frequencyHz, gainDb, q);
}

/// The sound settings of one output (design tonal-sound.js `defaults`). Kotlin owns and saves
/// them; Dart edits a copy and sends each change.
@immutable
class OutputSound {
  const OutputSound({
    required this.isEqOn,
    required this.preset,
    required this.bassDb,
    required this.trebleDb,
    required this.points,
    required this.isPreampAuto,
    required this.preampDb,
    required this.autoEqId,
    required this.autoEqFilters,
    required this.isLevellingOn,
    required this.targetLufs,
    required this.isSofteningOn,
  });

  /// The preset id that means "edited by hand".
  static const String customPreset = 'custom';

  final bool isEqOn;

  /// `flat`, `bass`, `vocal`, `treble`, `classical`, `night` or [customPreset].
  final String preset;

  /// Low shelf at 105 Hz and high shelf at 8 kHz, Q 0.7.
  final double bassDb;
  final double trebleDb;

  /// The user's peaking points.
  final List<EqPoint> points;

  /// Auto: minus the curve's peak, rounded up to 0.5 dB (design §6.16).
  final bool isPreampAuto;

  /// Used when [isPreampAuto] is false.
  final double preampDb;

  /// Id of the AutoEq model in the bundled index, or null for none.
  final String? autoEqId;

  /// That model's filters, applied before the user's own. Empty for none.
  final List<EqFilter> autoEqFilters;

  final bool isLevellingOn;

  /// −18, −14 or −11 LUFS.
  final double targetLufs;

  /// "Soften loud parts": works only while levelling is on.
  final bool isSofteningOn;

  bool get hasAutoEq => autoEqId != null;

  OutputSound copyWith({
    bool? isEqOn,
    String? preset,
    double? bassDb,
    double? trebleDb,
    List<EqPoint>? points,
    bool? isPreampAuto,
    double? preampDb,
    bool? isLevellingOn,
    double? targetLufs,
    bool? isSofteningOn,
  }) => OutputSound(
    isEqOn: isEqOn ?? this.isEqOn,
    preset: preset ?? this.preset,
    bassDb: bassDb ?? this.bassDb,
    trebleDb: trebleDb ?? this.trebleDb,
    points: points ?? this.points,
    isPreampAuto: isPreampAuto ?? this.isPreampAuto,
    preampDb: preampDb ?? this.preampDb,
    autoEqId: autoEqId,
    autoEqFilters: autoEqFilters,
    isLevellingOn: isLevellingOn ?? this.isLevellingOn,
    targetLufs: targetLufs ?? this.targetLufs,
    isSofteningOn: isSofteningOn ?? this.isSofteningOn,
  );

  /// The same settings with [id]'s correction, or none when [id] is null.
  OutputSound withAutoEq(String? id, List<EqFilter> filters) => OutputSound(
    isEqOn: isEqOn,
    preset: preset,
    bassDb: bassDb,
    trebleDb: trebleDb,
    points: points,
    isPreampAuto: isPreampAuto,
    preampDb: preampDb,
    autoEqId: id,
    autoEqFilters: id == null ? const [] : List.unmodifiable(filters),
    isLevellingOn: isLevellingOn,
    targetLufs: targetLufs,
    isSofteningOn: isSofteningOn,
  );

  @override
  bool operator ==(Object other) =>
      other is OutputSound &&
      other.isEqOn == isEqOn &&
      other.preset == preset &&
      other.bassDb == bassDb &&
      other.trebleDb == trebleDb &&
      listEquals(other.points, points) &&
      other.isPreampAuto == isPreampAuto &&
      other.preampDb == preampDb &&
      other.autoEqId == autoEqId &&
      listEquals(other.autoEqFilters, autoEqFilters) &&
      other.isLevellingOn == isLevellingOn &&
      other.targetLufs == targetLufs &&
      other.isSofteningOn == isSofteningOn;

  @override
  int get hashCode => Object.hash(
    isEqOn,
    preset,
    bassDb,
    trebleDb,
    Object.hashAll(points),
    isPreampAuto,
    preampDb,
    autoEqId,
    Object.hashAll(autoEqFilters),
    isLevellingOn,
    targetLufs,
    isSofteningOn,
  );
}

/// One output the phone has played on, with its own settings.
@immutable
class SoundOutput {
  const SoundOutput({
    required this.id,
    required this.name,
    required this.kind,
    required this.isNew,
    required this.sound,
  });

  /// The fixed outputs' ids.
  static const String phoneId = 'phone';
  static const String wiredId = 'wired';
  static const String usbId = 'usb';

  /// `phone`, `wired`, `usb`, or `bt:<Bluetooth name>` / `other:<device name>`.
  final String id;

  /// The device's own name for Bluetooth and other devices; empty for the fixed outputs (the
  /// app shows their translated names).
  final String name;
  final SoundOutputKind kind;

  /// Connected for the first time and still on its starting settings (Flat).
  final bool isNew;
  final OutputSound sound;

  /// Phone speaker, Wired and USB can't be forgotten.
  bool get isFixed =>
      kind == SoundOutputKind.phoneSpeaker ||
      kind == SoundOutputKind.wired ||
      kind == SoundOutputKind.usb;

  SoundOutput copyWith({bool? isNew, OutputSound? sound}) => SoundOutput(
    id: id,
    name: name,
    kind: kind,
    isNew: isNew ?? this.isNew,
    sound: sound ?? this.sound,
  );

  @override
  bool operator ==(Object other) =>
      other is SoundOutput &&
      other.id == id &&
      other.name == name &&
      other.kind == kind &&
      other.isNew == isNew &&
      other.sound == sound;

  @override
  int get hashCode => Object.hash(id, name, kind, isNew, sound);
}

/// Every output the phone knows and the one music plays on now.
@immutable
class SoundState {
  const SoundState({required this.activeOutputId, required this.outputs});

  /// The output music plays on now.
  final String activeOutputId;

  /// Phone speaker, Wired and USB first, then the other devices, most recently connected first.
  final List<SoundOutput> outputs;

  SoundOutput? outputById(String id) => outputs.where((output) => output.id == id).firstOrNull;

  SoundOutput? get activeOutput => outputById(activeOutputId);

  @override
  bool operator ==(Object other) =>
      other is SoundState &&
      other.activeOutputId == activeOutputId &&
      listEquals(other.outputs, outputs);

  @override
  int get hashCode => Object.hash(activeOutputId, Object.hashAll(outputs));
}

/// Where a song's loudness comes from: the file's ReplayGain tag or the phone's measurement. The
/// other three have neither, so a typical loudness is assumed: the song was not measured yet, the
/// meter heard nothing it can measure (silent or too short), or the song's analysis failed.
enum LoudnessOrigin { tag, measured, notMeasuredYet, cantBeMeasured }

/// How loud a song is and what loudness levelling does to it on the output in use. Kotlin works
/// it out with the player's own rules.
@immutable
class LevelledSong {
  const LevelledSong({
    required this.loudnessLufs,
    required this.origin,
    required this.isLevellingOn,
    required this.targetLufs,
    required this.gainDb,
    required this.missingDb,
    required this.isFromNextStart,
    required this.outputKind,
    required this.outputName,
    this.isSofteningOn = false,
  });

  final double loudnessLufs;
  final LoudnessOrigin origin;

  /// False: [loudnessLufs] is only assumed.
  bool get isLoudnessKnown => origin == LoudnessOrigin.tag || origin == LoudnessOrigin.measured;

  /// The switch and target of the output in use.
  final bool isLevellingOn;
  final double targetLufs;

  /// How much the player turns the song up (above 0) or down; 0 while levelling is off.
  final double gainDb;

  /// Above 0: the song stays that much softer than the target, because the gain has a limit.
  /// Below 0: that much louder. 0 when it reaches the target or levelling is off.
  final double missingDb;

  /// The song is in the player with an older loudness, so this gain comes the next time it starts.
  final bool isFromNextStart;

  /// The output in use, named as in [SoundOutput].
  final SoundOutputKind outputKind;
  final String outputName;

  /// Levelling and "Soften loud parts" are on: loud parts are turned down on top of [gainDb].
  final bool isSofteningOn;

  LevelledSong copyWith({
    double? loudnessLufs,
    LoudnessOrigin? origin,
    bool? isLevellingOn,
    double? targetLufs,
    double? gainDb,
    double? missingDb,
    bool? isFromNextStart,
    SoundOutputKind? outputKind,
    String? outputName,
    bool? isSofteningOn,
  }) => LevelledSong(
    loudnessLufs: loudnessLufs ?? this.loudnessLufs,
    origin: origin ?? this.origin,
    isLevellingOn: isLevellingOn ?? this.isLevellingOn,
    targetLufs: targetLufs ?? this.targetLufs,
    gainDb: gainDb ?? this.gainDb,
    missingDb: missingDb ?? this.missingDb,
    isFromNextStart: isFromNextStart ?? this.isFromNextStart,
    outputKind: outputKind ?? this.outputKind,
    outputName: outputName ?? this.outputName,
    isSofteningOn: isSofteningOn ?? this.isSofteningOn,
  );
}
