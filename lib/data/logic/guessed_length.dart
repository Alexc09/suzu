/// The decoded length and Android's differ by less than this in a song whose header is right. Kotlin's
/// `SafeTrim.SHOWN_TOLERANCE_MS` must be larger.
const int _sameLengthMs = 250;

/// Whether Android only guesses a file's length ([androidMs]; the sound decodes to [decodedMs]), as
/// it does for an MP3 without a length header.
bool isLengthGuessed({required int androidMs, required int decodedMs}) =>
    (decodedMs - androidMs).abs() > _sameLengthMs;

/// [androidMs] when it is only a guess, to keep beside the decoded length; null when the decoded
/// length says it all, or when Android has none.
int? guessedLengthOf({required int? androidMs, required int decodedMs}) =>
    androidMs != null &&
        androidMs > 0 &&
        isLengthGuessed(androidMs: androidMs, decodedMs: decodedMs)
    ? androidMs
    : null;
