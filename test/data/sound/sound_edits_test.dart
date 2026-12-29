import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/sound/eq_math.dart';
import 'package:music_player/data/sound/sound_edits.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';

void main() {
  const edits = SoundEdits(SoundTuning());
  final flat = FakeSoundService.flat;

  group('snapping', () {
    test('sliders: 0.5 dB steps inside ±12, and ±0.5 snaps to 0', () {
      expect(edits.snapSliderDb(0.5), 0);
      expect(edits.snapSliderDb(-0.5), 0);
      expect(edits.snapSliderDb(0.74), 0);
      expect(edits.snapSliderDb(1.2), 1.0);
      expect(edits.snapSliderDb(-2.3), -2.5);
      expect(edits.snapSliderDb(13), 12);
      expect(edits.snapSliderDb(-20, min: -15, max: 6), -15);
    });

    test('graph points: 0.5 dB steps with no snap distance, whole hertz inside the graph', () {
      expect(edits.snapPointDb(0.5), 0.5);
      expect(edits.snapPointDb(12.8), 12);
      expect(edits.snapFrequency(1234.6), 1235);
      expect(edits.snapFrequency(5), 20);
    });

    test('the Width slider is logarithmic from Q 0.3 to Q 10', () {
      expect(edits.qFromPosition(0), 0.3);
      expect(edits.qFromPosition(1), 10);
      expect(edits.qFromPosition(0.5), 1.73);
      expect(edits.positionOfQ(1.4), closeTo(0.4393, 0.0001));
    });
  });

  group('presets and custom', () {
    test('choosing a preset sets its points, resets Bass and Treble and turns the EQ on', () {
      final edited = flat.copyWith(isEqOn: false, bassDb: 3, trebleDb: -2);
      final vocal = edits.choosePreset(edited, 'vocal');
      expect(vocal.preset, 'vocal');
      expect(vocal.points, FakeSoundService.phoneDefault.points);
      expect((vocal.bassDb, vocal.trebleDb, vocal.isEqOn), (0.0, 0.0, true));
    });

    test('every edit by hand turns the preset into Custom', () {
      final vocal = edits.choosePreset(flat, 'vocal');
      expect(edits.setBass(vocal, 3).preset, OutputSound.customPreset);
      expect(edits.setTreble(vocal, 3).preset, OutputSound.customPreset);
      expect(edits.movePoint(vocal, 0, 210, -1).preset, OutputSound.customPreset);
      expect(edits.setPointQ(vocal, 0, 2).preset, OutputSound.customPreset);
      expect(edits.removePoint(vocal, 0).preset, OutputSound.customPreset);
      expect(edits.addPoint(vocal, 500, 1).preset, OutputSound.customPreset);
    });

    test('an edit that ends at what a preset has is that preset again', () {
      final vocal = edits.choosePreset(flat, 'vocal');
      final first = vocal.points.first;
      for (final back in [
        edits.setBass(edits.setBass(vocal, 3), 0),
        edits.setTreble(edits.setTreble(vocal, 3), 0),
        edits.movePoint(edits.movePoint(vocal, 0, 210, -1), 0, first.frequencyHz, first.gainDb),
        edits.setPointQ(edits.setPointQ(vocal, 0, 2), 0, first.q),
        edits.removePoint(edits.addPoint(vocal, 500, 1), vocal.points.length),
      ]) {
        expect(back, vocal);
      }
      expect(edits.removePoint(edits.addPoint(flat, 500, 1), 0).preset, 'flat');
    });

    test('Undo of the last point removed keeps the one added since', () {
      final one = edits.addPoint(flat, 500, 1);
      final none = edits.removePoint(one, 0);
      final now = edits.addPoint(none, 900, 2);
      final undone = edits.takeBack(before: one, after: none, now: now);
      expect([for (final point in undone.points) point.frequencyHz], [500, 900]);
      expect(undone.preset, OutputSound.customPreset);
    });
  });

  group('points', () {
    test('a new point gets Q 1.4 and snapped values', () {
      final added = edits.addPoint(flat, 1234.4, 2.3);
      expect(added.points.single, const EqPoint(frequencyHz: 1234, gainDb: 2.5, q: 1.4));
    });

    test('no more than 10 points', () {
      var sound = flat;
      for (var i = 0; i < 10; i++) {
        sound = edits.addPoint(sound, 100.0 + i * 100, 1);
      }
      expect(edits.canAddPoint(sound), isFalse);
      expect(() => edits.addPoint(sound, 50, 1), throwsStateError);
    });
  });

  group('preamp', () {
    final boosted = flat.copyWith(
      points: const [EqPoint(frequencyHz: 64, gainDb: 4.5, q: 1.0)],
      isPreampAuto: false,
      preampDb: 0,
    );

    test('Lower preamp lowers by the overshoot rounded up to 0.5 dB and turns Auto off', () {
      final lowered = edits.lowerPreamp(boosted.copyWith(preampDb: -1))!;
      expect(lowered.isPreampAuto, isFalse);
      expect(lowered.preampDb, -1 - EqMath.clipInfoOf(boosted.copyWith(preampDb: -1))!.lowerByDb);
      expect(EqMath.clipInfoOf(lowered), isNull);
    });

    test('Lower preamp never goes below −15 dB, and does nothing when nothing clips', () {
      final huge = boosted.copyWith(
        points: const [
          EqPoint(frequencyHz: 64, gainDb: 12, q: 1.0),
          EqPoint(frequencyHz: 70, gainDb: 12, q: 1.0),
        ],
        preampDb: -10,
      );
      expect(edits.lowerPreamp(huge)!.preampDb, -15);
      expect(edits.lowerPreamp(boosted.copyWith(isPreampAuto: true)), isNull);
    });

    test('turning Auto off keeps the preamp where Auto had it; moving the slider turns it off', () {
      final phone = FakeSoundService.phoneDefault;
      final manual = edits.togglePreampAuto(phone);
      expect((manual.isPreampAuto, manual.preampDb), (false, -4.0));
      expect(edits.togglePreampAuto(manual).isPreampAuto, isTrue);
      expect(edits.setPreamp(phone, -2.2).isPreampAuto, isFalse);
      expect(edits.setPreamp(phone, -2.2).preampDb, -2.0);
    });
  });

  test('AutoEq: applying copies the filters and turns the EQ on; removing clears both', () {
    const filters = [EqFilter(type: EqFilterType.lowShelf, frequencyHz: 105, gainDb: 6.5, q: 0.7)];
    final applied = edits.applyAutoEq(flat.copyWith(isEqOn: false), 'hd600', filters);
    expect((applied.autoEqId, applied.isEqOn), ('hd600', true));
    expect(applied.autoEqFilters, filters);
    final removed = edits.removeAutoEq(applied);
    expect(removed.autoEqId, isNull);
    expect(removed.autoEqFilters, isEmpty);
  });

  test('defaults match the Kotlin starting settings for each kind of output', () {
    final fixed = FakeSoundService.fixedOutputs();
    for (final output in fixed) {
      expect(edits.defaultsFor(output), output.sound, reason: output.id);
    }
    const buds = SoundOutput(
      id: 'bt:Buds',
      name: 'Buds',
      kind: SoundOutputKind.bluetooth,
      isNew: true,
      sound: FakeSoundService.flat,
    );
    expect(edits.defaultsFor(buds), FakeSoundService.flat);
  });

  test('Soften loud parts starts off, and Undo of another change keeps it', () {
    const before = FakeSoundService.flat;
    final after = before.copyWith(bassDb: 3);
    final now = edits.setSoftening(after, true);
    expect(before.isSofteningOn, isFalse);
    expect(now == after, isFalse);
    expect(
      edits.takeBack(before: before, after: after, now: now),
      before.copyWith(isSofteningOn: true),
    );
    expect(edits.takeBack(before: after, after: now, now: now), after);
  });

  test('loudness levelling starts on for every kind of output (user decision)', () {
    for (final kind in SoundOutputKind.values) {
      final output = SoundOutput(
        id: 'any:${kind.name}',
        name: kind.name,
        kind: kind,
        isNew: true,
        sound: FakeSoundService.flat,
      );
      expect(edits.defaultsFor(output).isLevellingOn, isTrue, reason: kind.name);
    }
  });
}
