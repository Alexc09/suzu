import 'package:flutter/foundation.dart';

/// The place the reverb puts the music in.
enum ReverbRoom { smallRoom, stage, hall }

/// Each effect's own settings ("More controls"), named after the knob, in the units the screens show.
/// The names are the bridge's and the settings file's; Kotlin and the C++ engine keep the same list.
enum EffectSetting {
  /// Seconds a click rings.
  reverbDecay,

  /// Milliseconds before the reverb starts.
  reverbPreDelay,

  /// Hz where its highs fall away (damping).
  reverbHighCut,

  /// 0 to 100 %.
  reverbSize,

  /// Echo time in beats of the song.
  delayTime,

  /// % of each echo that comes back.
  delayFeedback,

  /// 0 off, 1 on: the echoes jump from ear to ear.
  delayPingPong,

  /// 0 dark to 100 bright.
  delayTone,

  /// Hz.
  chorusRate,
  chorusDepth,

  /// Hz.
  flangerRate,
  flangerDepth,
  flangerFeedback,

  /// % of the muffling (low-pass) that the amount brings; also [lofiWowFlutter] and [lofiDrive].
  lofiCutoff,
  lofiWowFlutter,
  lofiDrive,
  lofiCrackle,
  lofiHiss,

  /// 0 narrow, 1 normal, 2 wide.
  vocalsBand,

  /// dB at 100 %.
  vocalsCut,

  /// Hz below which the bass stays in the middle; 0 is off.
  widthMonoBass,

  /// dB above which the compressor turns the sound down.
  compressorThreshold,

  /// How much it turns down what is above the threshold (4 = 4:1).
  compressorRatio,

  /// Milliseconds.
  compressorAttack,
  compressorRelease,

  /// 0 peak, 1 RMS (the average level).
  compressorDetector,

  /// Hz: turns a second at 1.
  eightDRate,

  /// 0 off, 1 on: a turn takes [eightDBeats] beats of the song instead of [eightDRate].
  eightDSync,
  eightDBeats,

  /// 0 to 100 %: how far the sound moves to each ear.
  eightDDepth,

  /// 0 low-pass, 1 high-pass, 2 band-pass.
  filterType,

  /// Hz.
  filterCutoff,

  /// Q: 0.7 is flat, higher rings at the cutoff.
  filterResonance,

  /// Hz.
  phaserRate,

  /// 0 to 100 %; also [phaserFeedback] (to 90) and [phaserSpread] (how far the ears differ).
  phaserDepth,
  phaserFeedback,

  /// 4, 6 or 8.
  phaserStages,
  phaserSpread,
}

/// The sound effects: one set for every song and output, until switched off; kept over a restart.
@immutable
class SoundEffects {
  const SoundEffects({
    this.isOn = false,
    this.reverb = 0,
    this.room = ReverbRoom.stage,
    this.delay = 0,
    this.chorus = 0,
    this.flanger = 0,
    this.lowerVocals = 0,
    this.stereoWidth = 0,
    this.lofi = 0,
    this.compressor = 0,
    this.eightD = 0,
    this.filter = 0,
    this.phaser = 0,
    this.settings = const {},
  });

  /// False plays the original and keeps the amounts.
  final bool isOn;

  /// 0 to 100, 0 = off; also [delay], [chorus], [flanger], [lowerVocals] and [lofi].
  final int reverb;
  final ReverbRoom room;
  final int delay;
  final int chorus;
  final int flanger;
  final int lowerVocals;

  /// -100 (mono) to 100 (twice as wide), 0 = original.
  final int stereoWidth;
  final int lofi;

  /// 0 to 100, 0 = off; also [eightD], [filter] and [phaser].
  final int compressor;
  final int eightD;
  final int filter;
  final int phaser;

  /// Only the settings that differ from the standard; one that is not here is standard.
  final Map<EffectSetting, double> settings;

  SoundEffects copyWith({
    bool? isOn,
    int? reverb,
    ReverbRoom? room,
    int? delay,
    int? chorus,
    int? flanger,
    int? lowerVocals,
    int? stereoWidth,
    int? lofi,
    int? compressor,
    int? eightD,
    int? filter,
    int? phaser,
    Map<EffectSetting, double>? settings,
  }) => SoundEffects(
    isOn: isOn ?? this.isOn,
    reverb: reverb ?? this.reverb,
    room: room ?? this.room,
    delay: delay ?? this.delay,
    chorus: chorus ?? this.chorus,
    flanger: flanger ?? this.flanger,
    lowerVocals: lowerVocals ?? this.lowerVocals,
    stereoWidth: stereoWidth ?? this.stereoWidth,
    lofi: lofi ?? this.lofi,
    compressor: compressor ?? this.compressor,
    eightD: eightD ?? this.eightD,
    filter: filter ?? this.filter,
    phaser: phaser ?? this.phaser,
    settings: settings ?? this.settings,
  );

  List<Object> get _values => [
    isOn,
    reverb,
    room,
    delay,
    chorus,
    flanger,
    lowerVocals,
    stereoWidth,
    lofi,
    compressor,
    eightD,
    filter,
    phaser, //
  ];

  @override
  bool operator ==(Object other) =>
      other is SoundEffects &&
      listEquals(other._values, _values) &&
      mapEquals(other.settings, settings);

  @override
  int get hashCode => Object.hash(Object.hashAll(_values), settings.length);

  @override
  String toString() => 'SoundEffects($_values, $settings)';
}
