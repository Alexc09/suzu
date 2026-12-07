import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'sound_mixes.dart';

/// What is saved of a sound mix the user hid from Home: its centre, one byte per number. A mix's
/// number changes when the songs are grouped again (new songs, another phone), and song ids
/// differ between phones, but the same songs keep nearly the same centre. So a hidden mix stays
/// hidden, also after a restored backup.
String hiddenMixCode(SoundMix mix) {
  final largest = mix.centre.fold(0.0, (largest, value) => math.max(largest, value.abs()));
  return base64Encode(
    Int8List.fromList([
      for (final value in mix.centre) largest == 0 ? 0 : (value / largest * _byteMax).round(),
    ]).buffer.asUint8List(),
  );
}

const int _byteMax = 127;

/// The mixes the saved [codes] stand for now, by mix number, in the order they were hidden. Each
/// code is the mix nearest to it that no earlier code took. A code that can't be read, or comes
/// from another sound model, is left out.
Map<int, String> matchHiddenMixes(List<SoundMix> mixes, List<String> codes) {
  final matched = <int, String>{};
  for (final code in codes) {
    final centre = _centreOf(code);
    if (centre == null) continue;
    SoundMix? nearest;
    var best = double.negativeInfinity;
    for (final mix in mixes) {
      if (matched.containsKey(mix.mixIndex) || mix.centre.length != centre.length) continue;
      final closeness = _cosine(mix.centre, centre);
      if (closeness <= best) continue;
      best = closeness;
      nearest = mix;
    }
    if (nearest != null) matched[nearest.mixIndex] = code;
  }
  return matched;
}

Int8List? _centreOf(String code) {
  try {
    return base64Decode(code).buffer.asInt8List();
  } on FormatException {
    return null; // Not ours: a damaged or hand-edited settings file.
  }
}

double _cosine(Float32List a, Int8List b) {
  var dot = 0.0;
  var lengthA = 0.0;
  var lengthB = 0.0;
  for (var i = 0; i < a.length; i++) {
    dot += a[i] * b[i];
    lengthA += a[i] * a[i];
    lengthB += b[i] * b[i];
  }
  return lengthA == 0 || lengthB == 0 ? 0 : dot / math.sqrt(lengthA * lengthB);
}
