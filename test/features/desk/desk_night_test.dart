import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_night.dart';

void main() {
  test('it is dim from 22:00 to 7:00', () {
    final hours = {
      (21, 59): false,
      (22, 0): true,
      (23, 59): true,
      (0, 0): true,
      (6, 59): true,
      (7, 0): false,
      (12, 0): false,
    };
    for (final MapEntry(key: (hour, minute), value: isDim) in hours.entries) {
      expect(isDeskDimHour(DateTime(2026, 3, 1, hour, minute)), isDim, reason: '$hour:$minute');
    }
  });

  test('the Night button wins until the hour or the switch says something else', () {
    const evening = DeskNight(isAutomaticallyOn: false);
    expect(evening.isNight, isFalse);

    final dark = evening.toggled();
    expect(dark.isNight, isTrue);
    expect(dark.toggled().isNight, isFalse);
    expect(dark.follow(isAutomaticallyOn: false).isNight, isTrue, reason: 'a minute later');

    final atTen = dark.toggled().follow(isAutomaticallyOn: true);
    expect(atTen.isNight, isTrue, reason: 'light by hand in the evening, dim at 22:00');

    final light = atTen.toggled();
    expect(light.isNight, isFalse);
    expect(light.follow(isAutomaticallyOn: true).isNight, isFalse);
    final nextNight = light.follow(isAutomaticallyOn: false).follow(isAutomaticallyOn: true);
    expect(nextNight.isNight, isTrue, reason: 'the choice was for one night');
  });

  test('the scene takes four places, 8 minutes each', () {
    final start = DateTime.fromMillisecondsSinceEpoch(0);
    Offset after(int minutes) => deskDriftAt(start.add(Duration(minutes: minutes)));
    expect(
      [after(0), after(7), after(8), after(16), after(24), after(31), after(32)],
      const [
        Offset.zero,
        Offset.zero,
        Offset(5, -4),
        Offset(-4, 5),
        Offset(-5, -3),
        Offset(-5, -3),
        Offset.zero,
      ],
    );
  });
}
