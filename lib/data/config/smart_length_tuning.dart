part of 'tuning.dart';

/// The slider of the smart playlist rule "Length" (lib/features/playlists/smart/length_scale.dart).
class SmartLengthTuning {
  const SmartLengthTuning({
    this.fineStepSeconds = 15,
    this.fineUpToSeconds = 600,
    this.coarseStepSeconds = 300,
    this.upToSeconds = 3600,
  });

  factory SmartLengthTuning._read(_Reader r) {
    const d = SmartLengthTuning();
    return SmartLengthTuning(
      fineStepSeconds: r.integer('fineStepSeconds', d.fineStepSeconds, min: 5, max: 60),
      fineUpToSeconds: r.integer('fineUpToSeconds', d.fineUpToSeconds, min: 60, max: 3600),
      coarseStepSeconds: r.integer('coarseStepSeconds', d.coarseStepSeconds, min: 60, max: 3600),
      upToSeconds: r.integer('upToSeconds', d.upToSeconds, min: 3600, max: 36000),
    );
  }

  /// The slider's steps up to [fineUpToSeconds], where most songs are.
  final int fineStepSeconds;
  final int fineUpToSeconds;

  /// The steps from there to [upToSeconds], the highest limit that can be picked.
  final int coarseStepSeconds;
  final int upToSeconds;
}
