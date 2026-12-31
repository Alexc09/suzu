/// The songs really heard, the last one at the end, also across lists: a swipe back from the first
/// song of the queue goes there (user, 2027-01-01). Going back takes a song off the trail, so that
/// swiping on leads further back. It lives as long as the app does.
class HeardTrail {
  static const int _maxLength = 100;

  final List<int> _before = [];
  int? _playing;

  /// The song heard before the one that plays; null when none was.
  int? get before => _before.lastOrNull;

  /// [songId] plays now. The same song again changes nothing.
  void onPlaying(int songId) {
    final left = _playing;
    if (songId == left) return;
    _playing = songId;
    if (songId == before) {
      _before.removeLast();
    } else if (left != null) {
      _before.add(left);
      if (_before.length > _maxLength) _before.removeAt(0);
    }
  }
}
