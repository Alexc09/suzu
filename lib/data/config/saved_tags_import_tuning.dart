part of 'tuning.dart';

/// Settings › Import saved tags.
class SavedTagsImportTuning {
  const SavedTagsImportTuning({this.maxFileMegabytes = 256});

  factory SavedTagsImportTuning._read(_Reader r) {
    const d = SavedTagsImportTuning();
    return SavedTagsImportTuning(
      maxFileMegabytes: r.integer('maxFileMegabytes', d.maxFileMegabytes, min: 1, max: 1024),
    );
  }

  /// A bigger file is no saved-tags file (35,000 songs take about 256 MB): it is not read, so it can't
  /// fill the phone's memory.
  final int maxFileMegabytes;

  int get maxFileBytes => maxFileMegabytes * 1024 * 1024;
}
