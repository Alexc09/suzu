import 'dart:math';

/// True when [a] and [b] are at most [maxEdits] typos apart. A typo is one wrong, missing or extra
/// letter, or two neighbouring letters swapped (Damerau–Levenshtein, optimal string alignment).
bool isWithinTypos(String a, String b, int maxEdits) {
  if (maxEdits <= 0) return a == b;
  if ((a.length - b.length).abs() > maxEdits) return false;
  if (maxEdits == 1) return _isWithinOneTypo(a, b);
  return _typoDistance(a, b, maxEdits) <= maxEdits;
}

/// The fast path for one typo.
bool _isWithinOneTypo(String a, String b) {
  final la = a.length;
  final lb = b.length;
  if (la == lb) {
    var first = -1;
    var second = -1;
    for (var i = 0; i < la; i++) {
      if (a.codeUnitAt(i) == b.codeUnitAt(i)) continue;
      if (first < 0) {
        first = i;
      } else if (second < 0) {
        second = i;
      } else {
        return false;
      }
    }
    if (second < 0) return true; // equal, or one wrong letter
    return second == first + 1 &&
        a.codeUnitAt(first) == b.codeUnitAt(second) &&
        a.codeUnitAt(second) == b.codeUnitAt(first);
  }
  final shorter = la < lb ? a : b;
  final longer = la < lb ? b : a;
  var j = 0;
  var skipped = 0;
  for (var i = 0; i < longer.length && j < shorter.length; i++) {
    if (longer.codeUnitAt(i) == shorter.codeUnitAt(j)) {
      j++;
    } else if (++skipped > 1) {
      return false;
    }
  }
  return true;
}

/// Optimal string alignment distance, stopping early once every path passes [limit].
int _typoDistance(String a, String b, int limit) {
  final la = a.length;
  final lb = b.length;
  var before = List<int>.filled(lb + 1, 0);
  var previous = List<int>.generate(lb + 1, (j) => j);
  var current = List<int>.filled(lb + 1, 0);
  for (var i = 1; i <= la; i++) {
    current[0] = i;
    var rowBest = current[0];
    for (var j = 1; j <= lb; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      var value = min(
        min(previous[j] + 1, current[j - 1] + 1),
        previous[j - 1] + cost,
      );
      if (i > 1 &&
          j > 1 &&
          a.codeUnitAt(i - 1) == b.codeUnitAt(j - 2) &&
          a.codeUnitAt(i - 2) == b.codeUnitAt(j - 1)) {
        value = min(value, before[j - 2] + 1);
      }
      current[j] = value;
      rowBest = min(rowBest, value);
    }
    if (rowBest > limit) return limit + 1;
    final spare = before;
    before = previous;
    previous = current;
    current = spare;
  }
  return previous[lb];
}
