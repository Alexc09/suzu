import 'package:flutter/foundation.dart';

/// The place the reverb puts the music in.
enum ReverbRoom { smallRoom, stage, hall }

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
  );

  List<Object> get _values => [
    isOn, reverb, room, delay, chorus, flanger, lowerVocals, stereoWidth, lofi, //
  ];

  @override
  bool operator ==(Object other) => other is SoundEffects && listEquals(other._values, _values);

  @override
  int get hashCode => Object.hashAll(_values);

  @override
  String toString() => 'SoundEffects($_values)';
}
