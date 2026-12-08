import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/oklch.dart';
import 'package:music_player/features/sound/sound_styles.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';

SoundOutput _output(String id, SoundOutputKind kind) =>
    SoundOutput(id: id, name: id, kind: kind, isNew: false, sound: FakeSoundService.flat);

void main() {
  // Colours inside sRGB; a clipped one (a strong yellow) reads back a few degrees off.
  test('oklchHueOf reads back the hue oklch() was given', () {
    for (final hue in [10.0, 95.0, 250.0, 330.0]) {
      expect(oklchHueOf(oklch(0.6, 0.05, hue)), closeTo(hue, 0.5));
    }
  });

  test('each fixed output has the design hue offset; devices get a steady one', () {
    expect(SoundAccent.hueOffsetOf(_output('phone', SoundOutputKind.phoneSpeaker)), 0);
    expect(SoundAccent.hueOffsetOf(_output('wired', SoundOutputKind.wired)), 38);
    expect(SoundAccent.hueOffsetOf(_output('usb', SoundOutputKind.usb)), 84);
    final buds = _output('bt:Buds', SoundOutputKind.bluetooth);
    expect(SoundAccent.deviceOffsets, contains(SoundAccent.hueOffsetOf(buds)));
    expect(SoundAccent.hueOffsetOf(buds), SoundAccent.hueOffsetOf(buds));
  });

  test('the line colour is the design g-line at the theme hue plus the offset', () {
    final primary = oklch(0.6, 0.05, 200);
    expect(
      SoundAccent.lineColor(primary, Brightness.light, 38, isPastel: false),
      _near(oklch(0.5, 0.14, 238)),
    );
    expect(
      SoundAccent.lineColor(primary, Brightness.dark, 0, isPastel: false),
      _near(oklch(0.84, 0.11, 200)),
    );
  });
}

Matcher _near(Color expected) => predicate<Color>(
  (actual) =>
      (actual.r - expected.r).abs() < 0.01 &&
      (actual.g - expected.g).abs() < 0.01 &&
      (actual.b - expected.b).abs() < 0.01,
  'close to $expected',
);
