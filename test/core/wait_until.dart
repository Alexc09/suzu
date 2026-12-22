import 'package:flutter_test/flutter_test.dart';

/// Waits in real time until [isDone], for work in an isolate or the database that takes longer on a
/// busy computer. Fails after [_longestWait]. In a widget test, call it inside `tester.runAsync`.
Future<void> waitUntil(bool Function() isDone, String what) async {
  final watch = Stopwatch()..start();
  while (!isDone()) {
    if (watch.elapsed > _longestWait) fail('Waited ${_longestWait.inSeconds} s for: $what');
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

const _longestWait = Duration(seconds: 10);
