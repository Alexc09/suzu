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
    settings: settings ?? this.settings,
  );

  List<Object> get _values => [
    isOn, reverb, room, delay, chorus, flanger, lowerVocals, stereoWidth, lofi, //
  ];

  @override
  bool operator ==(Object other) =>
      other is SoundEffects && listEquals(other._values, _values) && mapEquals(other.settings, settings);

  @override
  int get hashCode => Object.hash(Object.hashAll(_values), settings.length);

  @override
  String toString() => 'SoundEffects($_values, $settings)';
}
