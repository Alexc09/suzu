import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;

import '../../platform/models.dart';
import '../config/tuning.dart';
import 'eq_math.dart';

/// The Sound page's edits as pure functions over one output's settings (design tonal-sound.js,
/// spec §6.16). Every edit by hand turns the preset into Custom, unless it ends at just what a preset
/// has; choosing a preset resets Bass and Treble. Each returns new settings; the caller sends them in one call.
class SoundEdits {
  const SoundEdits(this.tuning);

  final SoundTuning tuning;

  /// A gain on the slider grid: rounded to the step, inside ±limit, and 0 when within the snap
  /// distance of 0 (design `Math.abs(v) <= 0.5 → 0`).
  double snapSliderDb(double db, {double? min, double? max}) {
    final stepped = (db / tuning.gainStepDb).round() * tuning.gainStepDb;
    final clamped = stepped.clamp(min ?? -tuning.gainLimitDb, max ?? tuning.gainLimitDb);
    return clamped.abs() <= tuning.snapToZeroWithinDb ? 0 : clamped.toDouble();
  }

  /// A point's gain while dragged on the graph: rounded to the step inside ±limit (the graph
  /// has no snap distance; the design ticks once when it reaches 0).
  double snapPointDb(double db) => ((db / tuning.gainStepDb).round() * tuning.gainStepDb)
      .clamp(-tuning.gainLimitDb, tuning.gainLimitDb)
      .toDouble();

  /// Whole hertz inside the graph.
  double snapFrequency(double hz) => hz.clamp(EqMath.lowestHz, EqMath.highestHz).roundToDouble();

  /// Q rounded to 0.01 inside the allowed range.
  double snapQ(double q) => (q.clamp(tuning.minQ, tuning.maxQ) * 100).roundToDouble() / 100;

  /// The Width (Q) slider is logarithmic: position 0…1 from widest to narrowest.
  double qFromPosition(double position) =>
      snapQ(tuning.minQ * math.pow(tuning.maxQ / tuning.minQ, position.clamp(0, 1)));

  double positionOfQ(double q) =>
      math.log(q.clamp(tuning.minQ, tuning.maxQ) / tuning.minQ) /
      math.log(tuning.maxQ / tuning.minQ);

  List<EqPoint> presetPoints(String presetId) => [
    for (final point in tuning.presetById(presetId)?.points ?? const [])
      EqPoint(frequencyHz: point.frequencyHz, gainDb: point.gainDb, q: point.q),
  ];

  OutputSound setEqOn(OutputSound sound, bool isOn) => sound.copyWith(isEqOn: isOn);

  /// The preset's points, Bass and Treble back to 0, and the equalizer on.
  OutputSound choosePreset(OutputSound sound, String presetId) => sound.copyWith(
    preset: presetId,
    points: presetPoints(presetId),
    bassDb: 0,
    trebleDb: 0,
    isEqOn: true,
  );

  /// A value that snaps to the one already set changes nothing (the preset stays).
  OutputSound setBass(OutputSound sound, double db) =>
      snapSliderDb(db) == sound.bassDb ? sound : _named(sound.copyWith(bassDb: snapSliderDb(db)));

  OutputSound setTreble(OutputSound sound, double db) => snapSliderDb(db) == sound.trebleDb
      ? sound
      : _named(sound.copyWith(trebleDb: snapSliderDb(db)));

  bool canAddPoint(OutputSound sound) => sound.points.length < tuning.maxPoints;

  /// A new point at [frequencyHz] and [gainDb] with the new-point Q, at the end of the list.
  OutputSound addPoint(OutputSound sound, double frequencyHz, double gainDb) {
    if (!canAddPoint(sound)) {
      throw StateError('An output has at most ${tuning.maxPoints} points.');
    }
    final point = EqPoint(
      frequencyHz: snapFrequency(frequencyHz),
      gainDb: snapPointDb(gainDb),
      q: tuning.newPointQ,
    );
    return _named(sound.copyWith(points: [...sound.points, point]));
  }

  OutputSound movePoint(OutputSound sound, int index, double frequencyHz, double gainDb) =>
      _replacePoint(
        sound,
        index,
        sound.points[index].copyWith(
          frequencyHz: snapFrequency(frequencyHz),
          gainDb: snapPointDb(gainDb),
        ),
      );

  OutputSound setPointQ(OutputSound sound, int index, double q) =>
      _replacePoint(sound, index, sound.points[index].copyWith(q: snapQ(q)));

  OutputSound removePoint(OutputSound sound, int index) =>
      _named(sound.copyWith(points: [...sound.points]..removeAt(index)));

  /// A point that lands where it was changes nothing (the preset stays).
  OutputSound _replacePoint(OutputSound sound, int index, EqPoint point) =>
      point == sound.points[index]
      ? sound
      : _named(sound.copyWith(points: [...sound.points]..[index] = point));

  /// [sound] after an edit by hand, with the name of the preset it plays just like, else Custom.
  OutputSound _named(OutputSound sound) {
    final isPlain = sound.bassDb == 0 && sound.trebleDb == 0;
    final same = isPlain
        ? tuning.presets.where((preset) => listEquals(presetPoints(preset.id), sound.points))
        : const <SoundPresetTuning>[];
    return sound.copyWith(preset: same.firstOrNull?.id ?? OutputSound.customPreset);
  }

  /// Moving the preamp slider turns Auto off.
  OutputSound setPreamp(OutputSound sound, double db) => sound.copyWith(
    isPreampAuto: false,
    preampDb: snapSliderDb(db, min: tuning.preampMinDb, max: tuning.preampMaxDb),
  );

  /// Turning Auto off keeps the preamp where Auto had it.
  OutputSound togglePreampAuto(OutputSound sound) => sound.isPreampAuto
      ? sound.copyWith(isPreampAuto: false, preampDb: EqMath.preampOf(sound))
      : sound.copyWith(isPreampAuto: true);

  /// "Lower preamp": lowers it by the overshoot rounded up to 0.5 dB, never below the lowest
  /// preamp, and turns Auto off. Null when nothing clips.
  OutputSound? lowerPreamp(OutputSound sound) {
    final clip = EqMath.clipInfoOf(sound);
    if (clip == null) return null;
    final lowered = math.max(tuning.preampMinDb, EqMath.preampOf(sound) - clip.lowerByDb);
    return sound.copyWith(isPreampAuto: false, preampDb: lowered);
  }

  /// The model's filters copied in, and the equalizer on.
  OutputSound applyAutoEq(OutputSound sound, String id, List<EqFilter> filters) =>
      sound.withAutoEq(id, filters).copyWith(isEqOn: true);

  OutputSound removeAutoEq(OutputSound sound) => sound.withAutoEq(null, const []);

  OutputSound setLevelling(OutputSound sound, bool isOn) => sound.copyWith(isLevellingOn: isOn);

  OutputSound setTarget(OutputSound sound, double lufs) => sound.copyWith(targetLufs: lufs);

  OutputSound setSoftening(OutputSound sound, bool isOn) => sound.copyWith(isSofteningOn: isOn);

  /// [now] without the change from [before] to [after]: what was changed since stays, also the other
  /// points when the change took one away. A ready-made sound that no longer plays as it was is
  /// Custom.
  OutputSound takeBack({
    required OutputSound before,
    required OutputSound after,
    required OutputSound now,
  }) {
    T kept<T>(T Function(OutputSound) of) => of(before) == of(after) ? of(now) : of(before);
    final isAutoEqKept =
        before.autoEqId == after.autoEqId && listEquals(before.autoEqFilters, after.autoEqFilters);
    final correction = isAutoEqKept ? now : before;
    final restored = now
        .withAutoEq(correction.autoEqId, correction.autoEqFilters)
        .copyWith(
          isEqOn: kept((s) => s.isEqOn),
          preset: kept((s) => s.preset),
          bassDb: kept((s) => s.bassDb),
          trebleDb: kept((s) => s.trebleDb),
          points: _pointsTakenBack(before, after, now.points),
          isPreampAuto: kept((s) => s.isPreampAuto),
          preampDb: kept((s) => s.preampDb),
          isLevellingOn: kept((s) => s.isLevellingOn),
          targetLufs: kept((s) => s.targetLufs),
          isSofteningOn: kept((s) => s.isSofteningOn),
        );
    bool soundsAs(OutputSound other) =>
        restored.preset == other.preset &&
        restored.bassDb == other.bassDb &&
        restored.trebleDb == other.trebleDb &&
        listEquals(restored.points, other.points);
    return soundsAs(before) || soundsAs(now)
        ? restored
        : restored.copyWith(preset: OutputSound.customPreset);
  }

  List<EqPoint> _pointsTakenBack(OutputSound before, OutputSound after, List<EqPoint> now) {
    if (listEquals(before.points, after.points)) return now;
    final removed = _removedIndex(before.points, after.points);
    return removed == null || now.length >= tuning.maxPoints
        ? before.points
        : ([...now]..insert(math.min(removed, now.length), before.points[removed]));
  }

  /// Where the one point was that [after] does not have; null for any other change.
  static int? _removedIndex(List<EqPoint> before, List<EqPoint> after) {
    if (after.length != before.length - 1) return null;
    for (var i = 0; i < before.length; i++) {
      if (listEquals([...before]..removeAt(i), after)) return i;
    }
    return null;
  }

  /// The settings [output] starts with (Kotlin `DefaultOutputSounds`): levelling on for every
  /// output (user 2026-12-06); Phone speaker Vocal; Wired flat; USB with the equalizer off; any
  /// other device flat. "Reset this output" goes back to these.
  OutputSound defaultsFor(SoundOutput output) {
    final flat = OutputSound(
      isEqOn: true,
      preset: _flatPreset,
      bassDb: 0,
      trebleDb: 0,
      points: const [],
      isPreampAuto: true,
      preampDb: 0,
      autoEqId: null,
      autoEqFilters: const [],
      isLevellingOn: true,
      targetLufs: tuning.loudnessTargetsLufs[_normalTargetIndex],
      isSofteningOn: false,
    );
    return switch (output.kind) {
      SoundOutputKind.phoneSpeaker => choosePreset(flat, _vocalPreset),
      SoundOutputKind.usb => flat.copyWith(isEqOn: false),
      SoundOutputKind.wired || SoundOutputKind.bluetooth || SoundOutputKind.other => flat,
    };
  }

  static const String _flatPreset = 'flat';
  static const String _vocalPreset = 'vocal';

  /// Quiet, Normal, Loud: Normal is the starting target.
  static const int _normalTargetIndex = 1;
}
