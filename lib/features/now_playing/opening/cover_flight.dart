import '../../../core/cover_flight/cover_place.dart';

/// The cover on its way between the mini player and Now playing (design `flight()`). While it
/// flies, both places are empty.
class CoverFlight {
  CoverFlight(this.mini);

  /// The mini player's cover, shared by all flights.
  final CoverPlace mini;

  /// Now playing's cover: the big one, or the small one beside the title in lyrics mode.
  final CoverPlace big = CoverPlace();

  CoverSpot? _from;
  late CoverPlace _to;
  double _progress = 0;

  /// False once a newer flight has taken the cover over.
  bool get isFlying => _from != null && mini.isTakenBy(this);

  /// Where the cover is now. The place it flies to may move meanwhile (tags that load, a turned
  /// phone), so it is looked up each time.
  CoverSpot? get spot {
    final from = _from;
    if (from == null) return null;
    final to = _to.spot;
    return to == null ? from : CoverSpot.lerp(from, to, _progress);
  }

  /// From the mini player, or from where a closing Now playing still has the cover.
  void startOpening() => _start(mini.currentSpot, big);

  /// From Now playing's cover, or from where the opening has brought it.
  void startClosing() => _start(isFlying ? spot : big.spot, mini);

  void _start(CoverSpot? from, CoverPlace to) {
    if (from == null) return end();
    _from = from;
    _to = to;
    _progress = 0;
    mini.take(this, () => spot);
    big.take(this, () => spot);
  }

  /// With nowhere to land, the cover stays in the page and fades with it.
  void advance(double progress) {
    if (!isFlying) return;
    if (progress > 0 && _to.spot == null) return end();
    _progress = progress;
  }

  void end() {
    _from = null;
    mini.giveBack(this);
    big.giveBack(this);
  }
}
