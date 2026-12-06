import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/sound/eq_math.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';

/// Expected values were computed outside the app (Python, complex arithmetic on the RBJ
/// coefficients: 20·log10|H(e^-jw)|), not with this code.
void main() {
  const tolerance = 1e-6;

  EqFilter peak(double hz, double db, double q) =>
      EqFilter(type: EqFilterType.peak, frequencyHz: hz, gainDb: db, q: q);

  double sumAt(List<EqFilter> filters, double hz) =>
      filters.fold(0.0, (sum, filter) => sum + BiquadCoefficients.of(filter).magnitudeDb(hz));

  final vocal = [peak(200, -2, 0.9), peak(1800, 2.5, 1.0), peak(4000, 3, 1.2)];

  test('the grid is the design\'s 181 log-spaced points from 20 Hz to 20 kHz', () {
    expect(EqMath.grid, hasLength(181));
    expect(EqMath.grid.first, closeTo(20, tolerance));
    expect(EqMath.grid[90], closeTo(632.455532, tolerance));
    expect(EqMath.grid.last, closeTo(20000, 1e-9 * 20000));
  });

  test('the Vocal points sum to the independently computed response', () {
    expect(sumAt(vocal, 100), closeTo(-0.700657, tolerance));
    expect(sumAt(vocal, 1000), closeTo(1.010327, tolerance));
    expect(sumAt(vocal, 3000), closeTo(3.098492, tolerance));
    expect(sumAt(vocal, 10000), closeTo(0.362107, tolerance));
  });

  test('Bass and Treble shelves match the independently computed response', () {
    final shelves = EqMath.filtersOf(FakeSoundService.flat.copyWith(bassDb: 6, trebleDb: -4));
    expect(shelves.map((f) => (f.type, f.frequencyHz, f.q)), [
      (EqFilterType.lowShelf, 105.0, 0.7),
      (EqFilterType.highShelf, 8000.0, 0.7),
    ]);
    expect(sumAt(shelves, 20), closeTo(5.986969, tolerance));
    expect(sumAt(shelves, 105), closeTo(2.999988, tolerance));
    expect(sumAt(shelves, 1000), closeTo(0.000408, tolerance));
    expect(sumAt(shelves, 8000), closeTo(-1.999982, tolerance));
    expect(sumAt(shelves, 20000), closeTo(-3.995663, tolerance));
  });

  test('a peaking filter gives exactly its gain at its own frequency', () {
    expect(sumAt([peak(1000, 7.5, 2)], 1000), closeTo(7.5, 1e-9));
  });

  test(
    'the phone speaker\'s Vocal default peaks at 3.603 dB, so Auto sets −4.0 dB (as Kotlin)',
    () {
      final curve = EqMath.curveOf(FakeSoundService.phoneDefault);
      expect(EqMath.peakOfCurve(curve), closeTo(3.603, 0.0005));
      expect(EqMath.preampOf(FakeSoundService.phoneDefault), -4.0);
    },
  );

  test('auto preamp: 0 up to 0.05 dB, then minus the peak rounded up to 0.5 dB', () {
    expect(EqMath.autoPreampDb(-3), 0);
    expect(EqMath.autoPreampDb(0.05), 0);
    expect(EqMath.autoPreampDb(0.06), -0.5);
    expect(EqMath.autoPreampDb(0.55), -0.5);
    expect(EqMath.autoPreampDb(0.56), -1.0);
    expect(EqMath.autoPreampDb(4.497922), -4.5);
  });

  group('clip info', () {
    // The design's ?clip=1 example: a boosted curve with the preamp set to 0 by hand.
    final boosted = FakeSoundService.flat.copyWith(
      preset: OutputSound.customPreset,
      points: const [
        EqPoint(frequencyHz: 64, gainDb: 4.5, q: 1.0),
        EqPoint(frequencyHz: 3200, gainDb: 2.5, q: 1.4),
        EqPoint(frequencyHz: 12000, gainDb: 3.5, q: 0.9),
      ],
      isPreampAuto: false,
      preampDb: 0,
    );

    test('a manual preamp below the peak clips by the overshoot', () {
      final clip = EqMath.clipInfoOf(boosted)!;
      expect(clip.overDb, closeTo(4.497922, tolerance));
      expect(clip.lowerByDb, 4.5);
    });

    test('the auto preamp never clips', () {
      expect(EqMath.clipInfoOf(boosted.copyWith(isPreampAuto: true)), isNull);
    });

    test('an equalizer that is off never clips', () {
      expect(EqMath.clipInfoOf(boosted.copyWith(isEqOn: false)), isNull);
    });

    test('an overshoot of up to 0.05 dB is not clipping', () {
      expect(EqMath.clipInfoOf(boosted.copyWith(preampDb: -4.45)), isNull);
      expect(EqMath.clipInfoOf(boosted.copyWith(preampDb: -4.4))!.lowerByDb, 0.5);
    });
  });

  test('filters run AutoEq first, then Bass, Treble and the points; silent ones are left out', () {
    final sound = FakeSoundService.flat
        .copyWith(trebleDb: 2, points: const [EqPoint(frequencyHz: 500, gainDb: 1, q: 1)])
        .withAutoEq('model', [peak(3000, -2, 4), peak(50, 0.0005, 1)]);
    expect(EqMath.filtersOf(sound).map((f) => (f.type, f.frequencyHz)), [
      (EqFilterType.peak, 3000.0),
      (EqFilterType.highShelf, 8000.0),
      (EqFilterType.peak, 500.0),
    ]);
  });
}
