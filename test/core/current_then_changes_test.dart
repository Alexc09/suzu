import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/current_then_changes.dart';

void main() {
  late StreamController<int> changes;
  late int current;
  late ProviderContainer container;
  late StreamProvider<int> provider;

  void change(int value) {
    current = value;
    changes.add(value);
  }

  setUp(() {
    changes = StreamController<int>.broadcast();
    current = 90;
    provider = StreamProvider<int>((ref) => currentThenChanges(() => current, changes.stream));
    container = ProviderContainer();
    addTearDown(container.dispose);
    addTearDown(changes.close);
  });

  test('a page that is covered before the first value came gets what changed meanwhile', () async {
    final page = container.listen(provider, (_, _) {})..pause();
    await pumpEventQueue();
    change(82);
    await pumpEventQueue();
    page.resume();
    await pumpEventQueue();

    expect(container.read(provider).value, 82);
  });

  test('a page that is covered later gets what changed meanwhile', () async {
    final page = container.listen(provider, (_, _) {});
    await pumpEventQueue();
    page.pause();
    change(82);
    await pumpEventQueue();
    page.resume();
    await pumpEventQueue();

    expect(container.read(provider).value, 82);
  });

  test('a change while the first value is on its way comes after it', () async {
    final values = <int>[];
    final subscription = currentThenChanges(() => current, changes.stream).listen(values.add);
    addTearDown(subscription.cancel);
    change(82);
    await pumpEventQueue();

    expect(values, [90, 82]);
  });

  test('each listener starts with what is current then, and leaving stops listening', () async {
    final stream = currentThenChanges(() => current, changes.stream);
    expect(await stream.first, 90);
    change(82);
    expect(await stream.first, 82);
    expect(changes.hasListener, isFalse);
  });
}
