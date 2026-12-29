import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/speed_pitch_store.dart';

void main() {
  const tuning = SpeedPitchTuning();

  group('SpeedPitch.snappedTo', () {
    test('rounds speed to a 0.05 step without float noise', () {
      expect(const SpeedPitch(speed: 1.26, pitchSemitones: 0).snappedTo(tuning).speed, 1.25);
      // 0.5 + 15 × 0.05 is 1.2500000000000002 in floating point.
      expect(
        const SpeedPitch(speed: 0.5 + 15 * 0.05, pitchSemitones: 0).snappedTo(tuning).speed,
        1.25,
      );
      expect(
        const SpeedPitch(speed: 1.0000001, pitchSemitones: 0).snappedTo(tuning).isSpeedNormal,
        isTrue,
      );
    });

    test('keeps speed and pitch inside the ranges: the pitch as far as the speed can take it', () {
      final snapped = const SpeedPitch(speed: 3, pitchSemitones: -20).snappedTo(tuning);
      expect(snapped, const SpeedPitch(speed: 2, pitchSemitones: -12));
      expect(
        const SpeedPitch(speed: 0.1, pitchSemitones: 20).snappedTo(tuning),
        const SpeedPitch(speed: 0.5, pitchSemitones: 12),
      );
    });

    test('is normal only at 1× and 0 st', () {
      expect(SpeedPitch.normal.isNormal, isTrue);
      expect(const SpeedPitch(speed: 1.25, pitchSemitones: 0).isNormal, isFalse);
      expect(const SpeedPitch(speed: 1, pitchSemitones: 2).isNormal, isFalse);
    });
  });

  group('SpeedPitch.recordPitchOf', () {
    test('is the pitch of a record played at that speed', () {
      expect(SpeedPitch.recordPitchOf(0.85), closeTo(-2.81, 0.005));
      expect(SpeedPitch.recordPitchOf(1.25), closeTo(3.86, 0.005));
      expect(SpeedPitch.recordPitchOf(0.75), closeTo(-4.98, 0.005));
      expect(SpeedPitch.recordPitchOf(1), 0);
      for (final speed in [0.75, 0.85, 1.25]) {
        final ratio = math.pow(2, SpeedPitch.recordPitchOf(speed) / 12);
        expect(ratio, closeTo(speed, 1e-12), reason: 'the frequency ratio is the speed');
      }
    });

    test('snapping keeps its decimals', () {
      final record = SpeedPitch(speed: 0.85, pitchSemitones: SpeedPitch.recordPitchOf(0.85));
      expect(record.snappedTo(tuning), record);
    });
  });

  group('the sound and the user\'s own', () {
    const own = SpeedPitch(speed: 0.8, pitchSemitones: 2);
    SpeedPitch nightcoreOn(SpeedPitch own) => own
        .lentTo(const SoundSpeedPitch(speed: 1.25, pitchFollowsSpeed: true))
        .withLoansPlaying(true);

    test('1× in the sound is heard and no part of it, and the own speed still comes back', () {
      final normal = nightcoreOn(own).withSoundSpeed(1);
      expect(normal.speed, 1);
      expect(normal.ofSound.isNone, isTrue);
      expect(normal.withSoundSpeed(1.5).givenBack, own, reason: 'a drag through the middle');
      expect(
        normal.settled,
        const SpeedPitch(speed: 1, pitchSemitones: 2, pitchFollowsSpeed: true),
      );
    });

    test('loans that hold nothing back end at the normal values', () {
      const plain = SpeedPitch.normal;
      expect(plain.withSoundSpeed(1.5).withSoundSpeed(1), plain);
      expect(plain.withSoundPitch(3).withSoundPitch(0), plain);
    });

    test('a pitch set in the sound is heard: it no longer follows the speed', () {
      final value = nightcoreOn(own).withSoundPitch(-1);
      expect(value.ofSound, const SoundSpeedPitch(speed: 1.25, pitchSemitones: -1));
      expect(value.pitchHeard, -1);
      expect(value.givenBack, own);
    });

    test('switched off, the own values change and the sound keeps its own', () {
      final off = nightcoreOn(own).withLoansPlaying(false);
      final changed = off
          .withOwnSpeed(0.9, areLoansPlaying: false)
          .withOwnPitch(1, areLoansPlaying: false)
          .withOwnPitchFollowsSpeed(true, areLoansPlaying: false);
      expect(changed.speed, 0.9);
      expect(changed.ofSound, off.ofSound);
      final on = changed.withLoansPlaying(true);
      expect((on.speed, on.pitchHeard), (1.25, SpeedPitch.recordPitchOf(1.25)));
      expect(
        on.givenBack,
        const SpeedPitch(speed: 0.9, pitchSemitones: 1, pitchFollowsSpeed: true),
      );
    });

    test('an own speed beside a pitch of the sound leaves that pitch', () {
      final value = own.withSoundPitch(-3).withOwnSpeed(1.1);
      expect(value.ofSound, const SoundSpeedPitch(pitchSemitones: -3));
      expect(value.givenBack, const SpeedPitch(speed: 1.1, pitchSemitones: 2));
    });
  });

  group('SpeedPitchStore', () {
    test('saves and reads back', () async {
      final store = SpeedPitchStore(KeyValueSettingsForTest.fresh());
      await store.save(const SpeedPitch(speed: 1.25, pitchSemitones: -2));
      expect(await store.read(), const SpeedPitch(speed: 1.25, pitchSemitones: -2));
    });

    test('a record pitch and its loan keep their decimals through the file', () async {
      final saved = InMemorySettingsStore();
      final value = SpeedPitch(
        speed: 0.85,
        pitchSemitones: SpeedPitch.recordPitchOf(0.85),
        speedLoan: (own: 1.25, lent: 0.85),
        pitchLoan: (own: 2, lent: SpeedPitch.recordPitchOf(0.85)),
      );
      await SpeedPitchStore(KeyValueSettings(saved)).save(value);
      // The settings file and a backup are JSON text.
      final file = jsonDecode(jsonEncode(saved.saved)) as Map<String, Object?>;
      expect(await SpeedPitchStore(KeyValueSettingsForTest.withSaved(file)).read(), value);
    });

    test('whole pitches saved as whole numbers read as before', () async {
      final store = SpeedPitchStore(
        KeyValueSettingsForTest.withSaved({
          SpeedPitchStore.speedKey: 0.85,
          SpeedPitchStore.pitchSemitonesKey: -3,
          SpeedPitchStore.ownSpeedKey: 1,
          SpeedPitchStore.lentSpeedKey: 0.85,
          SpeedPitchStore.ownPitchKey: 2,
          SpeedPitchStore.lentPitchKey: -3,
        }),
      );
      expect(
        await store.read(),
        const SpeedPitch(
          speed: 0.85,
          pitchSemitones: -3,
          speedLoan: (own: 1, lent: 0.85),
          pitchLoan: (own: 2, lent: -3),
        ),
      );
    });

    test('a damaged value reads as nothing saved', () async {
      for (final saved in [
        {SpeedPitchStore.speedKey: 'fast', SpeedPitchStore.pitchSemitonesKey: 0},
        {SpeedPitchStore.speedKey: 0, SpeedPitchStore.pitchSemitonesKey: 0},
        {SpeedPitchStore.speedKey: 1.5, SpeedPitchStore.pitchSemitonesKey: 'high'},
        {SpeedPitchStore.speedKey: 1.5},
      ]) {
        final store = SpeedPitchStore(KeyValueSettingsForTest.withSaved(saved));
        expect(await store.read(), isNull, reason: '$saved');
      }
    });
  });

  group('SpeedPitchController', () {
    late InMemorySettingsStore settings;
    late List<SpeedPitch> sent;

    ProviderContainer container() {
      final c = ProviderContainer(
        overrides: [
          sharedSettingsStoreProvider.overrideWithValue(settings),
          sendSpeedPitchProvider.overrideWithValue((value) async => sent.add(value)),
        ],
      );
      addTearDown(c.dispose);
      c.listen(speedPitchProvider, (_, _) {});
      return c;
    }

    setUp(() {
      settings = InMemorySettingsStore();
      sent = [];
    });

    test('starts normal and sends that once when nothing is saved', () async {
      final c = container();
      await pumpEventQueue();
      expect(c.read(speedPitchProvider), SpeedPitch.normal);
      expect(sent, [SpeedPitch.normal]);
    });

    test('restores the saved value after a restart and sends it once', () async {
      settings = InMemorySettingsStore({
        SpeedPitchStore.speedKey: 1.5,
        SpeedPitchStore.pitchSemitonesKey: 2,
      });
      final c = container();
      await pumpEventQueue();
      expect(c.read(speedPitchProvider), const SpeedPitch(speed: 1.5, pitchSemitones: 2));
      expect(sent, [const SpeedPitch(speed: 1.5, pitchSemitones: 2)]);
    });

    test('a slider drag sends one call per step and saves once at the end', () async {
      final c = container();
      await pumpEventQueue();
      sent.clear();
      final controller = c.read(speedPitchProvider.notifier);
      final writesBefore = settings.writeCount;

      await controller.setSpeed(1.04, save: false); // snaps to 1.05
      await controller.setSpeed(1.06, save: false); // still 1.05: no call
      await controller.setSpeed(1.1, save: false);
      await controller.setSpeed(1.1); // drag end

      expect(sent.map((v) => v.speed), [1.05, 1.1]);
      expect(settings.writeCount - writesBefore, 1);
      expect(settings.saved[SpeedPitchStore.speedKey], 1.1);
    });

    test('pitch keeps the speed, and each reset goes back to normal', () async {
      final c = container();
      await pumpEventQueue();
      final controller = c.read(speedPitchProvider.notifier);
      await controller.setSpeed(1.25);
      await controller.setPitch(3);
      expect(c.read(speedPitchProvider), const SpeedPitch(speed: 1.25, pitchSemitones: 3));

      await controller.setSpeed(1);
      expect(c.read(speedPitchProvider), const SpeedPitch(speed: 1, pitchSemitones: 3));
      await controller.setPitch(0);
      expect(c.read(speedPitchProvider).isNormal, isTrue);
      expect(sent.last, SpeedPitch.normal);
      expect(settings.saved[SpeedPitchStore.pitchSemitonesKey], 0);
    });

    test('every pitch is on a step of 0.1, always as the same number, and is saved so', () async {
      final c = container();
      await pumpEventQueue();
      final controller = c.read(speedPitchProvider.notifier);
      for (var tenths = -60; tenths <= 60; tenths++) {
        final step = double.parse((tenths / 10).toStringAsFixed(1));
        // As a slider gives it: a share of the whole, with float noise.
        expect(controller.snappedPitch(-6 + (tenths + 60) / 120 * 12), step);
        expect(controller.snappedPitch(step + 0.04), step == 6 ? 6 : step);
      }
      expect(controller.snappedPitch(-0.04).isNegative, isFalse, reason: 'no −0');
      expect((controller.snappedPitch(-9), controller.snappedPitch(9)), (-6, 6));

      await controller.setPitch(0.1 + 0.2);
      expect(c.read(speedPitchProvider), const SpeedPitch(speed: 1, pitchSemitones: 0.3));
      expect(sent.last.pitchHeard, 0.3);
      expect(settings.saved[SpeedPitchStore.pitchSemitonesKey], 0.3);
      await controller.setPitch(0.04);
      expect(c.read(speedPitchProvider).isNormal, isTrue);
    });

    test('a ready-made sound lends Pitch follows speed: the record pitch of the snapped speed is '
        'sent, the own pitch is kept, and both come back over a restart', () async {
      var c = container();
      await pumpEventQueue();
      final controller = c.read(speedPitchProvider.notifier);
      await controller.setPitch(2);
      await controller.lend(const SoundSpeedPitch(speed: 0.86, pitchFollowsSpeed: true));
      final record = SpeedPitch.recordPitchOf(0.85);
      final lent = c.read(speedPitchProvider);
      expect(lent.speed, 0.85, reason: 'on its step');
      expect((lent.pitchFollowsSpeed, lent.pitchHeard, lent.pitchSemitones), (true, record, 2));
      expect(sent.last.pitchHeard, record);
      expect(lent.followLoan, (own: false, lent: true));
      expect(lent.pitchLoan, isNull, reason: 'the switch is lent, not a pitch');
      expect(settings.saved[SpeedPitchStore.lentFollowsKey], isTrue);

      c.dispose();
      sent.clear();
      c = container();
      await pumpEventQueue();
      expect(c.read(speedPitchProvider), lent);
      expect(sent.single.pitchHeard, record, reason: 'sent again at the start');

      await c.read(speedPitchProvider.notifier).giveBack();
      expect(c.read(speedPitchProvider), const SpeedPitch(speed: 1, pitchSemitones: 2));
      expect(sent.last.pitchHeard, 2);
    });

    test('the switch by hand: the pitch follows the speed, stays where it is when off, and is '
        'saved', () async {
      var c = container();
      await pumpEventQueue();
      final controller = c.read(speedPitchProvider.notifier);
      await controller.setPitch(-1);
      await controller.setSpeed(0.75);
      await controller.setPitchFollowsSpeed(isOn: true);
      expect(sent.last.pitchHeard, SpeedPitch.recordPitchOf(0.75));
      expect(settings.saved[SpeedPitchStore.followsKey], isTrue);
      await controller.setSpeed(1.25);
      expect(sent.last.pitchHeard, SpeedPitch.recordPitchOf(1.25), reason: 'moves with the speed');
      final sentCount = sent.length;
      await controller.setPitchFollowsSpeed(isOn: false);
      final record = SpeedPitch.recordPitchOf(1.25);
      expect(sent, hasLength(sentCount), reason: 'nothing changes in the ear');
      expect(c.read(speedPitchProvider), SpeedPitch(speed: 1.25, pitchSemitones: record));
      expect(settings.saved[SpeedPitchStore.followsKey], isFalse);
      await controller.setSpeed(1.5);
      expect(sent.last.pitchHeard, record, reason: 'no longer moves with the speed');

      c.dispose();
      c = container();
      await pumpEventQueue();
      expect(c.read(speedPitchProvider), SpeedPitch(speed: 1.5, pitchSemitones: record));
      await c.read(speedPitchProvider.notifier).setPitchFollowsSpeed(isOn: true);
      expect(sent.last.pitchHeard, SpeedPitch.recordPitchOf(1.5), reason: 'on again');
    });

    for (final (speed, pitch) in [(0.5, -12.0), (2.0, 12.0)]) {
      test('switched off at $speed×: $pitch st stays, beyond the slider, also after a restart; the '
          'slider then moves inside its own range', () async {
        var c = container();
        await pumpEventQueue();
        await c.read(speedPitchProvider.notifier).setSpeed(speed);
        await c.read(speedPitchProvider.notifier).setPitchFollowsSpeed(isOn: true);
        await c.read(speedPitchProvider.notifier).setPitchFollowsSpeed(isOn: false);
        c.dispose();
        c = container();
        await pumpEventQueue();
        expect(c.read(speedPitchProvider), SpeedPitch(speed: speed, pitchSemitones: pitch));
        await c.read(speedPitchProvider.notifier).setPitch(pitch.round());
        expect(sent.last.pitchHeard, pitch / 2);
      });
    }

    test('switched off at 1×: 0 st stays, not a pitch set long before', () async {
      final c = container();
      await pumpEventQueue();
      final controller = c.read(speedPitchProvider.notifier);
      await controller.setPitch(3);
      await controller.setPitchFollowsSpeed(isOn: true);
      await controller.setPitchFollowsSpeed(isOn: false);
      expect(c.read(speedPitchProvider), SpeedPitch.normal);
    });

    test('a value saved before Pitch follows speed reads with the switch off', () async {
      settings = InMemorySettingsStore({
        SpeedPitchStore.speedKey: 0.85,
        SpeedPitchStore.pitchSemitonesKey: -3,
      });
      final c = container();
      await pumpEventQueue();
      expect(c.read(speedPitchProvider), const SpeedPitch(speed: 0.85, pitchSemitones: -3));
    });

    test('a change made before the saved value is read wins', () async {
      settings = InMemorySettingsStore({
        SpeedPitchStore.speedKey: 1.5,
        SpeedPitchStore.pitchSemitonesKey: 0,
      });
      final c = container();
      await c.read(speedPitchProvider.notifier).setPitch(-2);
      await pumpEventQueue();
      expect(c.read(speedPitchProvider), const SpeedPitch(speed: 1, pitchSemitones: -2));
    });
  });

  group('tuning.json speed and pitch, battery helper', () {
    final text = File(Tuning.assetPath).readAsStringSync();

    test('match the design and the built-in defaults', () {
      final t = Tuning.parse(text).tuning;
      expect(t.speedPitch.minSpeed, 0.5);
      expect(t.speedPitch.maxSpeed, 2.0);
      expect(t.speedPitch.speedStep, 0.05);
      expect(t.speedPitch.speedMarks, [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]);
      expect(t.speedPitch.minPitchSemitones, -6);
      expect(t.speedPitch.maxPitchSemitones, 6);
      expect((t.speedPitch.pitchStep, const SpeedPitchTuning().pitchStep), (0.1, 0.1));
      expect(t.speedPitch.pitchMarks, [-6, -3, 0, 3, 6]);
      expect((t.speedPitch.tileStartSpeed, t.speedPitch.tileStartPitch), (0.85, 2));
      expect((t.speedPitch.bigSpeedStep, t.speedPitch.bigPitchStep), (0.25, 3));
      expect(t.batteryHelper.xiaomiMakers, const BatteryHelperTuning().xiaomiMakers);
      expect(t.batteryHelper.samsungMakers, ['samsung']);
      expect(t.batteryHelper.pixelMakers, ['google']);
    });

    test('a first tap that would set nothing falls back and is reported', () {
      final result = Tuning.parse(
        '{"version": 1, "speedPitch": {"tileStartSpeed": 1, "tileStartPitch": 0}}',
      );
      expect(
        (result.tuning.speedPitch.tileStartSpeed, result.tuning.speedPitch.tileStartPitch),
        (0.85, 2),
      );
      expect(result.problems, contains(startsWith('speedPitch.tileStartSpeed')));
    });

    test('a mark outside the range falls back and is reported', () {
      final result = Tuning.parse(
        '{"version": 1, "speedPitch": {"maxSpeed": 1.5, "speedMarks": [0.5, 3]}}',
      );
      expect(result.tuning.speedPitch.maxSpeed, 1.5);
      // The default marks, without the ones past the new maximum.
      expect(result.tuning.speedPitch.speedMarks, [0.5, 0.75, 1.0, 1.25, 1.5]);
      expect(result.problems, contains(startsWith('speedPitch.speedMarks')));
    });

    test('a missing section uses the defaults', () {
      final result = Tuning.parse('{"version": 1}');
      expect(result.tuning.speedPitch.pitchMarks, [-6, -3, 0, 3, 6]);
      expect(result.problems, contains('batteryHelper is missing or not an object'));
    });
  });
}

/// KeyValueSettings over an in-memory store, for the store tests.
abstract final class KeyValueSettingsForTest {
  static KeyValueSettings fresh() => KeyValueSettings(InMemorySettingsStore());
  static KeyValueSettings withSaved(Map<String, Object?> saved) =>
      KeyValueSettings(InMemorySettingsStore(saved));
}
