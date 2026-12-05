import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the phone is analysing songs right now. Screens use it to say
/// "Analysing X of Y" only while that is true.
abstract interface class AnalysisRunningFlag {
  bool get isRunning;

  /// The current value first, then every change.
  Stream<bool> watchIsRunning();
}

/// Milestone 1: the phone never analyses. Imported saved tags are not a
/// running analysis, even when only some songs have them.
class NoAnalysisRunning implements AnalysisRunningFlag {
  const NoAnalysisRunning();

  @override
  bool get isRunning => false;

  @override
  Stream<bool> watchIsRunning() => Stream.value(false);
}

/// Overridden when on-phone analysis lands.
final analysisRunningFlagProvider =
    Provider<AnalysisRunningFlag>((ref) => const NoAnalysisRunning());

/// Whether analysis runs now, following every change. False until the flag says otherwise.
final isAnalysisRunningProvider = StreamProvider<bool>(
  (ref) => ref.watch(analysisRunningFlagProvider).watchIsRunning(),
);
