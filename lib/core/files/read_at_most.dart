import 'dart:typed_data';

/// All bytes of a picked file, or null when it holds more than [maxBytes]: then it can't be what
/// the user meant to pick, and reading it whole could fill the phone's memory. [length] is what the
/// file is said to hold (null: not known); [openRead] is stopped as soon as there is more.
Future<Uint8List?> readAtMost({
  required int maxBytes,
  required int? length,
  required Stream<List<int>> Function() openRead,
}) async {
  if (length != null && length > maxBytes) return null;
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in openRead()) {
    if (bytes.length + chunk.length > maxBytes) return null;
    bytes.add(chunk);
  }
  return bytes.takeBytes();
}
