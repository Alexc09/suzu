part of 'tuning.dart';

/// How far one effect goes, and its amount when it is first switched on.
typedef EffectRange = ({int min, int max, int start});

/// A ready-made sound: effects with some of their own settings, and for some a speed and a pitch.
@immutable
class ReadyMadeSound {
  const ReadyMadeSound(
    this.id,
    this.effects, {
    this.speed,
    this.pitchSemitones,
    this.pitchFollowsSpeed = false,
  }) : assert(!pitchFollowsSpeed || (speed != null && pitchSemitones == null));

  /// One of [EffectsTuning.readyMadeIds]; the wording is in the ARB file.
  final String id;

  /// Its [SoundEffects.settings] are only the knobs it sets; picking it sets every other knob back
  /// to the standard.
  final SoundEffects effects;

  /// Null leaves the user's own.
  final double? speed;
  final int? pitchSemitones;

  /// "Like a record": it switches Pitch follows speed on (lent, like [speed]) instead of setting
  /// [pitchSemitones]; the pitch then moves with [speed] (0.85× is −2.8 st).
  final bool pitchFollowsSpeed;

  /// It switches [effect] on, so that effect's settings are the ones it set ("Set by …").
  bool uses(SoundEffect effect) => effect.amountIn(effects) != 0;

  @override
  bool operator ==(Object other) =>
      other is ReadyMadeSound &&
      other.id == id &&
      other.effects == effects &&
      other.speed == speed &&
      other.pitchSemitones == pitchSemitones &&
      other.pitchFollowsSpeed == pitchFollowsSpeed;

  @override
  int get hashCode => Object.hash(id, effects, speed, pitchSemitones, pitchFollowsSpeed);
}

/// One of an effect's own settings: its range, its step and its standard. The reverb's standard is its
/// room's.
@immutable
class SettingTuning {
  const SettingTuning({
    required this.min,
    required this.max,
    required this.step,
    required this.standard,
    this.byRoom,
  });

  final double min;
  final double max;
  final double step;
  final double standard;
  final Map<ReverbRoom, double>? byRoom;

  double standardIn(ReverbRoom room) => byRoom?[room] ?? standard;

  /// The nearest step inside the range, counted from [min].
  double snapped(num value) {
    final steps = ((value.clamp(min, max) - min) / step).round();
    // Without the rounding, 0.1 steps would give numbers such as 0.30000000000000004.
    return double.parse((min + steps * step).clamp(min, max).toStringAsFixed(6));
  }
}

/// The sheet "EQ & FX": how far each effect goes and the ready-made sounds. To be set by ear.
class EffectsTuning {
  const EffectsTuning({
    this.step = 5,
    this.widthCatch = 10,
    this.startRoom = ReverbRoom.stage,
    this.ranges = _defaultRanges,
    this.readyMade = _defaultReadyMade,
    this.settings = defaultSettings,
    this.mostNameLength = 30,
    this.nameCountFrom = 20,
  });

  factory EffectsTuning._read(_Reader r) {
    const d = EffectsTuning();
    final ranges = r.section('ranges');
    final settings = r._settings(d.settings);
    final ownSounds = r.section('ownSounds');
    final mostNameLength = ownSounds.integer('mostNameLength', d.mostNameLength, min: 10, max: 60);
    return EffectsTuning(
      step: r.integer('step', d.step, min: 1, max: 25),
      widthCatch: r.integer('widthCatch', d.widthCatch, min: 0, max: 40),
      startRoom: r._room('startRoom') ?? d.startRoom,
      ranges: {
        for (final effect in SoundEffect.values)
          effect: ranges._effectRange(effect, d.ranges[effect]!),
      },
      readyMade: r._readyMade('readyMade', d.readyMade, settings),
      settings: settings,
      mostNameLength: mostNameLength,
      nameCountFrom: ownSounds.integer(
        'nameCountFrom',
        d.nameCountFrom.clamp(1, mostNameLength),
        min: 1,
        max: mostNameLength,
      ),
    );
  }

  /// The ready-made sounds the app has names for.
  static const List<String> readyMadeIds = [
    'slowed',
    'nightcore',
    'vaporwave',
    'lofi',
    'oldRadio',
    'dreamy',
    'cathedral',
    'singAlong',
  ];

  static const _defaultRanges = <SoundEffect, EffectRange>{
    SoundEffect.reverb: (min: 0, max: 100, start: 35),
    SoundEffect.delay: (min: 0, max: 100, start: 30),
    SoundEffect.chorus: (min: 0, max: 100, start: 40),
    SoundEffect.flanger: (min: 0, max: 100, start: 40),
    SoundEffect.lofi: (min: 0, max: 100, start: 50),
    SoundEffect.compressor: (min: 0, max: 100, start: 50),
    SoundEffect.eightD: (min: 0, max: 100, start: 70),
    SoundEffect.filter: (min: 0, max: 100, start: 50),
    SoundEffect.phaser: (min: 0, max: 100, start: 40),
    SoundEffect.lowerVocals: (min: 0, max: 100, start: 80),
    SoundEffect.stereoWidth: (min: -100, max: 100, start: 40),
  };

  /// The design's starting points (§1j "Ready-made"), moved to what producers and tools use
  /// (research 2026-12-10), to be set by ear. Settings that equal the
  /// room's or the effect's standard are left out, as the controller keeps them.
  static const _defaultReadyMade = [
    ReadyMadeSound(
      'slowed',
      SoundEffects(
        reverb: 40,
        room: ReverbRoom.hall,
        // Low-pass at about 8 kHz (FilterCutoff), flat: it hides what slowing brings up top.
        filter: 20,
        settings: {
          EffectSetting.reverbDecay: 3,
          EffectSetting.reverbHighCut: 3000,
          EffectSetting.filterResonance: 0,
        },
      ),
      speed: 0.85,
      pitchFollowsSpeed: true,
    ),
    ReadyMadeSound(
      'nightcore',
      SoundEffects(reverb: 15, settings: {EffectSetting.reverbHighCut: 12000}),
      speed: 1.25,
      pitchFollowsSpeed: true,
    ),
    ReadyMadeSound(
      'vaporwave',
      SoundEffects(
        reverb: 40,
        room: ReverbRoom.hall,
        delay: 25,
        chorus: 40,
        lofi: 30,
        settings: {
          EffectSetting.reverbDecay: 5,
          EffectSetting.delayFeedback: 45,
          EffectSetting.delayPingPong: 1,
          EffectSetting.chorusRate: 0.2,
          EffectSetting.lofiWowFlutter: 70,
          EffectSetting.lofiDrive: 0,
        },
      ),
      speed: 0.75,
      pitchFollowsSpeed: true,
    ),
    ReadyMadeSound(
      'lofi',
      SoundEffects(
        lofi: 60,
        settings: {
          // About 8.5 kHz: the low-pass goes with the Lo-fi amount, 12 kHz × (2.8 / 12)^(amount ×
          // Low-pass / 50) (effect_stages.h, Lofi), so 26 at 45%.
          EffectSetting.lofiCutoff: 20,
          EffectSetting.lofiWowFlutter: 35,
          EffectSetting.lofiDrive: 0,
          EffectSetting.lofiCrackle: 25,
          EffectSetting.lofiHiss: 10,
          // Bus "glue": about 3 dB less at -15 dBFS RMS.
          EffectSetting.compressorThreshold: -21,
          EffectSetting.compressorRatio: 2,
          EffectSetting.compressorAttack: 30,
          EffectSetting.compressorRelease: 300,
        },
        compressor: 100,
      ),
    ),
    ReadyMadeSound(
      'oldRadio',
      SoundEffects(
        lofi: 70,
        stereoWidth: -100,
        compressor: 100,
        // Band-pass about 200 Hz to 3.5 kHz (FilterCutoff).
        filter: 65,
        settings: {
          // About 3.5 kHz at 70% (see Lo-fi).
          EffectSetting.lofiCutoff: 60,
          EffectSetting.lofiWowFlutter: 10,
          EffectSetting.lofiDrive: 8,
          EffectSetting.lofiHiss: 30,
          // Broadcast limiting: about 10 dB less at -15 dBFS RMS.
          EffectSetting.compressorThreshold: -27,
          EffectSetting.compressorRatio: 8,
          EffectSetting.compressorAttack: 2,
          EffectSetting.compressorRelease: 100,
          EffectSetting.filterType: 2,
        },
      ),
    ),
    ReadyMadeSound(
      'dreamy',
      SoundEffects(
        reverb: 45,
        room: ReverbRoom.hall,
        chorus: 40,
        delay: 30,
        // A slow swirl, one sweep every 10 s; 4 stages, so 2 soft notches.
        phaser: 30,
        settings: {
          EffectSetting.reverbDecay: 5,
          EffectSetting.chorusDepth: 70,
          EffectSetting.delayFeedback: 50,
          EffectSetting.delayPingPong: 1,
          EffectSetting.phaserRate: 0.1,
          EffectSetting.phaserFeedback: 20,
          EffectSetting.phaserStages: 4,
        },
      ),
    ),
    ReadyMadeSound(
      'cathedral',
      SoundEffects(
        reverb: 65,
        room: ReverbRoom.hall,
        settings: {
          EffectSetting.reverbDecay: 7,
          EffectSetting.reverbPreDelay: 35,
          EffectSetting.reverbHighCut: 3000,
          EffectSetting.reverbSize: 100,
        },
      ),
    ),
    ReadyMadeSound(
      'singAlong',
      SoundEffects(lowerVocals: 80, settings: {EffectSetting.vocalsBand: 2}),
    ),
  ];

  /// The engine's own ranges (effect_settings.h) and its standards; the reverb's per room are measured.
  static const defaultSettings = <EffectSetting, SettingTuning>{
    EffectSetting.reverbDecay: SettingTuning(
      min: 0.2,
      max: 8,
      step: 0.1,
      standard: 1.2,
      byRoom: {ReverbRoom.smallRoom: 0.2, ReverbRoom.stage: 1.2, ReverbRoom.hall: 3.1},
    ),
    EffectSetting.reverbPreDelay: SettingTuning(
      min: 0,
      max: 120,
      step: 1,
      standard: 18,
      byRoom: {ReverbRoom.smallRoom: 0, ReverbRoom.stage: 18, ReverbRoom.hall: 45},
    ),
    EffectSetting.reverbHighCut: SettingTuning(
      min: 2000,
      max: 16000,
      step: 100,
      standard: 7000,
      byRoom: {ReverbRoom.smallRoom: 14000, ReverbRoom.stage: 7000, ReverbRoom.hall: 3800},
    ),
    EffectSetting.reverbSize: SettingTuning(
      min: 0,
      max: 100,
      step: 1,
      standard: 50,
      byRoom: {ReverbRoom.smallRoom: 20, ReverbRoom.stage: 50, ReverbRoom.hall: 85},
    ),
    EffectSetting.delayTime: SettingTuning(min: 0.25, max: 1, step: 0.25, standard: 0.75),
    EffectSetting.delayFeedback: SettingTuning(min: 5, max: 90, step: 1, standard: 35),
    EffectSetting.delayPingPong: SettingTuning(min: 0, max: 1, step: 1, standard: 0),
    EffectSetting.delayTone: SettingTuning(min: 0, max: 100, step: 1, standard: 50),
    EffectSetting.chorusRate: SettingTuning(min: 0.1, max: 2, step: 0.05, standard: 0.4),
    EffectSetting.chorusDepth: SettingTuning(min: 0, max: 100, step: 1, standard: 50),
    EffectSetting.flangerRate: SettingTuning(min: 0.05, max: 0.5, step: 0.01, standard: 0.14),
    EffectSetting.flangerDepth: SettingTuning(min: 0, max: 100, step: 1, standard: 50),
    EffectSetting.flangerFeedback: SettingTuning(min: 0, max: 95, step: 1, standard: 35),
    EffectSetting.lofiCutoff: SettingTuning(min: 0, max: 100, step: 1, standard: 50),
    EffectSetting.lofiWowFlutter: SettingTuning(min: 0, max: 100, step: 1, standard: 50),
    EffectSetting.lofiDrive: SettingTuning(min: 0, max: 100, step: 1, standard: 50),
    EffectSetting.lofiCrackle: SettingTuning(min: 0, max: 100, step: 1, standard: 0),
    EffectSetting.lofiHiss: SettingTuning(min: 0, max: 100, step: 1, standard: 0),
    EffectSetting.vocalsBand: SettingTuning(min: 0, max: 2, step: 1, standard: 1),
    EffectSetting.vocalsCut: SettingTuning(min: 3, max: 24, step: 1, standard: 18),
    EffectSetting.widthMonoBass: SettingTuning(min: 0, max: 400, step: 10, standard: 150),
    EffectSetting.compressorThreshold: SettingTuning(min: -60, max: 0, step: 1, standard: -24),
    EffectSetting.compressorRatio: SettingTuning(min: 1.5, max: 20, step: 0.5, standard: 4),
    EffectSetting.compressorAttack: SettingTuning(min: 1, max: 100, step: 1, standard: 10),
    EffectSetting.compressorRelease: SettingTuning(min: 20, max: 1000, step: 10, standard: 150),
    EffectSetting.compressorDetector: SettingTuning(min: 0, max: 1, step: 1, standard: 1),
    EffectSetting.eightDRate: SettingTuning(min: 0.05, max: 1, step: 0.01, standard: 0.15),
    EffectSetting.eightDSync: SettingTuning(min: 0, max: 1, step: 1, standard: 0),
    EffectSetting.eightDBeats: SettingTuning(min: 1, max: 64, step: 1, standard: 16),
    EffectSetting.eightDDepth: SettingTuning(min: 0, max: 100, step: 1, standard: 100),
    EffectSetting.filterType: SettingTuning(min: 0, max: 2, step: 1, standard: 0),
    EffectSetting.filterCutoff: SettingTuning(min: 20, max: 20000, step: 1, standard: 1000),
    EffectSetting.filterResonance: SettingTuning(min: 0, max: 100, step: 1, standard: 20),
    EffectSetting.phaserRate: SettingTuning(min: 0.05, max: 2, step: 0.01, standard: 0.3),
    EffectSetting.phaserDepth: SettingTuning(min: 0, max: 100, step: 1, standard: 60),
    EffectSetting.phaserFeedback: SettingTuning(min: 0, max: 80, step: 1, standard: 30),
    EffectSetting.phaserStages: SettingTuning(min: 4, max: 8, step: 2, standard: 6),
    EffectSetting.phaserSpread: SettingTuning(min: 0, max: 100, step: 1, standard: 50),
  };

  /// Each effect's own settings.
  final Map<EffectSetting, SettingTuning> settings;

  SettingTuning settingOf(EffectSetting setting) => settings[setting]!;

  /// A drag and the screen reader move in steps of this size.
  final int step;

  /// Under a finger, Stereo width stays on the original this near to it.
  final int widthCatch;
  final ReverbRoom startRoom;
  final Map<SoundEffect, EffectRange> ranges;

  /// In the order of the chips.
  final List<ReadyMadeSound> readyMade;

  /// In characters, for the user's own sounds. From [nameCountFrom] on, the length is shown.
  final int mostNameLength;
  final int nameCountFrom;

  EffectRange rangeOf(SoundEffect effect) => ranges[effect]!;

  ReadyMadeSound? readyMadeOf(String? id) => readyMade.where((sound) => sound.id == id).firstOrNull;

  /// The nearest step inside the range of [effect].
  int snapped(SoundEffect effect, num amount) {
    final range = rangeOf(effect);
    return ((amount / step).round() * step).clamp(range.min, range.max);
  }

  /// A saved sound inside today's ranges: they can have been wider when it was saved.
  SoundEffects fitted(SoundEffects effects) {
    var fitted = effects;
    for (final effect in SoundEffect.values) {
      final range = rangeOf(effect);
      fitted = effect.withAmount(fitted, effect.amountIn(effects).clamp(range.min, range.max));
    }
    final settings = <EffectSetting, double>{};
    for (final MapEntry(key: setting, :value) in effects.settings.entries) {
      final tuning = settingOf(setting);
      final snapped = tuning.snapped(value);
      if (snapped != tuning.standardIn(effects.room)) settings[setting] = snapped;
    }
    return fitted.copyWith(settings: Map.unmodifiable(settings));
  }
}

extension on _Reader {
  /// What the sound engine takes.
  static const int _mostAmount = 100;

  /// The engine's ranges are the outer limits; a setting that is not right keeps its default whole.
  Map<EffectSetting, SettingTuning> _settings(Map<EffectSetting, SettingTuning> fallback) {
    if (_map['settings'] == null) return fallback;
    final r = section('settings');
    return {
      for (final setting in EffectSetting.values) setting: r._setting(setting, fallback[setting]!),
    };
  }

  SettingTuning _setting(EffectSetting setting, SettingTuning d) {
    if (_map[setting.name] == null) return d;
    final r = section(setting.name);
    final min = r.number('min', d.min, min: d.min, max: d.max);
    final max = r.number('max', d.max, min: min, max: d.max);
    final step = r.number('step', d.step, min: 0.001, max: max - min);
    if (d.byRoom == null) {
      return SettingTuning(
        min: min,
        max: max,
        step: step,
        standard: r.number('standard', d.standard, min: min, max: max),
      );
    }
    final rooms = r.section('standard');
    final byRoom = {
      for (final room in ReverbRoom.values)
        room: rooms.number(room.name, d.byRoom![room]!, min: min, max: max),
    };
    return SettingTuning(
      min: min,
      max: max,
      step: step,
      standard: byRoom[ReverbRoom.stage]!,
      byRoom: byRoom,
    );
  }

  EffectRange _effectRange(SoundEffect effect, EffectRange fallback) {
    final r = section(effect.name);
    final isWidth = effect == SoundEffect.stereoWidth;
    final min = isWidth ? r.integer('min', fallback.min, min: -_mostAmount, max: 0) : 0;
    final max = r.integer('max', fallback.max, min: 5, max: _mostAmount);
    final start = r.integer('start', fallback.start, min: min, max: max);
    if (start == 0) {
      r._note('start', start, fallback.start, null, null);
      return fallback;
    }
    return (min: min, max: max, start: start);
  }

  ReverbRoom? _room(String key) {
    final room = ReverbRoom.values.asNameMap()[_map[key]];
    if (room == null) _note(key, _map[key], ReverbRoom.stage.name, null, null);
    return room;
  }

  /// Every sound the app has a name for at most once. One bad entry falls back to the whole default
  /// list, so a sound is never half of what was meant.
  List<ReadyMadeSound> _readyMade(
    String key,
    List<ReadyMadeSound> fallback,
    Map<EffectSetting, SettingTuning> settings,
  ) {
    final value = _map[key];
    if (value is List) {
      final sounds = [for (final entry in value) _readyMadeSound(entry, settings)];
      final ids = {for (final sound in sounds) sound?.id};
      if (!ids.contains(null) && ids.length == sounds.length) {
        return List.unmodifiable(sounds.nonNulls);
      }
    }
    _note(key, value, 'the built-in list', null, null);
    return fallback;
  }

  ReadyMadeSound? _readyMadeSound(Object? entry, Map<EffectSetting, SettingTuning> settings) {
    if (entry is! Map<String, Object?>) return null;
    final id = entry['id'];
    final speed = entry['speed'];
    final pitch = entry['pitchSemitones'];
    final followsSpeed = entry['pitchFollowsSpeed'] ?? false;
    final room = entry['room'];
    if (id is! String || !EffectsTuning.readyMadeIds.contains(id)) return null;
    if (speed is! num? || (speed != null && speed <= 0) || pitch is! int?) return null;
    // A record's pitch needs a speed to follow, and is the only pitch.
    if (followsSpeed is! bool || (followsSpeed && (speed == null || pitch != null))) return null;
    final rooms = ReverbRoom.values.asNameMap();
    if (room != null && !rooms.containsKey(room)) return null;
    var effects = SoundEffects(room: rooms[room] ?? ReverbRoom.stage);
    for (final effect in SoundEffect.values) {
      final amount = entry[effect.name] ?? 0;
      final least = effect == SoundEffect.stereoWidth ? -_mostAmount : 0;
      if (amount is! int || amount < least || amount > _mostAmount) return null;
      effects = effect.withAmount(effects, amount);
    }
    final own = _readyMadeSettings(entry['settings'], effects, settings);
    if (own == null) return null;
    effects = effects.copyWith(settings: own);
    return ReadyMadeSound(
      id,
      effects,
      speed: speed?.toDouble(),
      pitchSemitones: pitch,
      pitchFollowsSpeed: followsSpeed,
    );
  }

  /// The knobs a sound sets, on their steps, for effects it switches on; a knob at its standard is
  /// left out. Null: an unknown knob, a value outside its range, or a knob of an effect it leaves off.
  static Map<EffectSetting, double>? _readyMadeSettings(
    Object? value,
    SoundEffects effects,
    Map<EffectSetting, SettingTuning> tunings,
  ) {
    if (value == null) return const {};
    if (value is! Map<String, Object?>) return null;
    final names = EffectSetting.values.asNameMap();
    final own = <EffectSetting, double>{};
    for (final MapEntry(key: name, :value) in value.entries) {
      final setting = names[name];
      final tuning = tunings[setting];
      if (setting == null || tuning == null || value is! num) return null;
      if (value < tuning.min || value > tuning.max || setting.effect.amountIn(effects) == 0) {
        return null;
      }
      final snapped = tuning.snapped(value);
      if (snapped != tuning.standardIn(effects.room)) own[setting] = snapped;
    }
    return Map.unmodifiable(own);
  }
}
