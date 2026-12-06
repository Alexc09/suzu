import 'dart:convert';
import 'dart:typed_data';

/// Turns the bytes of an M3U or M3U8 file into text.
///
/// Order: a UTF-8, UTF-16 LE or UTF-16 BE byte order mark wins; then valid UTF-8 (what .m3u8
/// files and most modern .m3u files hold); anything else is read as Windows-1252, the single-byte
/// code page older Windows players wrote .m3u files in (a superset of Latin-1 for printable
/// text). Never throws.
String decodePlaylistBytes(List<int> bytes) {
  if (_startsWith(bytes, _utf8Bom)) {
    return utf8.decode(bytes.sublist(_utf8Bom.length), allowMalformed: true);
  }
  if (_startsWith(bytes, _utf16LeBom)) {
    return _decodeUtf16(bytes, _utf16LeBom.length, isLittleEndian: true);
  }
  if (_startsWith(bytes, _utf16BeBom)) {
    return _decodeUtf16(bytes, _utf16BeBom.length, isLittleEndian: false);
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return _decodeWindows1252(bytes);
  }
}

const List<int> _utf8Bom = [0xEF, 0xBB, 0xBF];
const List<int> _utf16LeBom = [0xFF, 0xFE];
const List<int> _utf16BeBom = [0xFE, 0xFF];

bool _startsWith(List<int> bytes, List<int> prefix) {
  if (bytes.length < prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[i] != prefix[i]) return false;
  }
  return true;
}

/// UTF-16 code units straight into a Dart string (Dart strings are UTF-16, so surrogate pairs
/// stay pairs). A last odd byte is dropped.
String _decodeUtf16(List<int> bytes, int start, {required bool isLittleEndian}) {
  final unitCount = (bytes.length - start) ~/ 2;
  final units = Uint16List(unitCount);
  for (var i = 0; i < unitCount; i++) {
    final first = bytes[start + 2 * i];
    final second = bytes[start + 2 * i + 1];
    units[i] = isLittleEndian ? first | (second << 8) : (first << 8) | second;
  }
  return String.fromCharCodes(units);
}

/// The first byte value that Windows-1252 maps away from Latin-1.
const int _windows1252SpecialFirst = 0x80;

/// Windows-1252's characters for bytes 0x80–0x9F, in order. The five bytes the code page leaves
/// undefined (0x81, 0x8D, 0x8F, 0x90, 0x9D) keep their Latin-1 value.
const List<int> _windows1252Specials = [
  0x20AC, 0x0081, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021, // 80–87
  0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, 0x008D, 0x017D, 0x008F, // 88–8F
  0x0090, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, // 90–97
  0x02DC, 0x2122, 0x0161, 0x203A, 0x0153, 0x009D, 0x017E, 0x0178, // 98–9F
];

String _decodeWindows1252(List<int> bytes) {
  final buffer = StringBuffer();
  for (final byte in bytes) {
    final special = byte - _windows1252SpecialFirst;
    buffer.writeCharCode(
      special >= 0 && special < _windows1252Specials.length ? _windows1252Specials[special] : byte,
    );
  }
  return buffer.toString();
}
