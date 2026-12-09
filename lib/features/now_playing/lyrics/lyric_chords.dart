import '../../../data/chords/chord_timeline.dart';
import '../../../data/lyrics/lyrics_models.dart';

/// A part of a line of lyrics, with the chords (indexes in [ChordTimeline.items]) that start in it.
typedef LyricPiece = ({LyricWord word, List<int> chords});

/// A line's words with the chords above them, and [tail]: those that start after the last word.
typedef LyricLineChords = ({List<LyricPiece> pieces, List<int> tail});

/// The chords' times come from the sound and the lyrics' times from a file, so a chord on the first beat
/// of a line or word can start a moment before it. It still belongs to that line or word.
const int _earlyChordMs = 100;

/// Puts every chord that starts in [line] above the word sung at that moment. [endMs] is when the line
/// stops. A gap has only a tail.
LyricLineChords chordsInLine(LyricLine line, ChordTimeline timeline, {required int endMs}) {
  final words = line.isGap
      ? const <LyricWord>[]
      : line.hasWordTiming
      ? line.words
      : _estimatedWords(line, endMs);
  final above = [for (final _ in words) <int>[]];
  final tail = <int>[];
  for (final (index, item) in timeline.items.indexed) {
    final heardMs = item.chord.start.inMilliseconds + _earlyChordMs;
    if (item.isNoChord || heardMs < line.startMs || heardMs >= endMs) continue;
    if (words.isEmpty || heardMs >= words.last.endMs) {
      tail.add(index);
      continue;
    }
    final sung = words.lastIndexWhere((word) => word.startMs <= heardMs);
    above[sung < 0 ? 0 : sung].add(index);
  }
  return (
    pieces: [for (final (index, word) in words.indexed) (word: word, chords: above[index])],
    tail: tail,
  );
}

/// A word with the space after it. Scripts without spaces between words (Japanese, Chinese) count
/// letter by letter.
final RegExp _word = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]\s*'
  r'|[^\s\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]+\s*|\s+',
  unicode: true,
);

/// Without word times in the file: as if every letter of the line takes equally long.
List<LyricWord> _estimatedWords(LyricLine line, int endMs) {
  final length = line.text.length;
  int timeAt(int letter) => line.startMs + (endMs - line.startMs) * letter ~/ length;
  return [
    for (final match in _word.allMatches(line.text))
      LyricWord(text: match[0]!, startMs: timeAt(match.start), endMs: timeAt(match.end)),
  ];
}
