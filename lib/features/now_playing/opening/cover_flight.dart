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

  /// Where [_to] was last seen.
  CoverSpot? _aim;
  double _progress = 0;

  /// False once a newer flight has taken the cover over.
  bool get isFlying => _from != null && mini.isTakenBy(this);

  /// Where the cover is now.
  CoverSpot? get spot {
    final from = _from;
    final aim = _aim;
    return from == null || aim == null ? from : CoverSpot.lerp(from, aim, _progress);
  }

  /// From the mini player, or from where a closing Now playing still has the cover.
  void startOpening() => _start(mini.currentSpot, big);

  /// From Now playing's cover, or from where the opening has brought it.
  void startClosing() => _start(isFlying ? spot : big.spot, mini);

  void _start(CoverSpot? from, CoverPlace to) {
    if (from == null) return end();
    _from = from;
    _to = to;
    _aim = null;
    _progress = 0;
    mini.take(this, () => spot);
    big.take(this, () => spot);
  }

  /// With nowhere to land, the cover stays in the page and fades with it.
  void advance(double progress) {
    if (!isFlying) return;
    final aim = _to.spot;
    if (progress > 0 && aim == null) return end();
    if (aim != null && _aim != null && aim != _aim) _turnTo(aim);
    _aim = aim;
    _progress = progress;
  }

  /// Nearly there, the cover just goes to the new place.
  static const double _lastTurn = 0.95;

  /// The place it flies to moved meanwhile (the song's tags loaded, the phone was turned): the rest
  /// of the way leads there from where the cover is, without a jump.
  void _turnTo(CoverSpot aim) {
    if (_progress < _lastTurn) _from = CoverSpot.lerp(aim, spot!, 1 / (1 - _progress));
  }

  void end() {
    _from = null;
    mini.giveBack(this);
    big.giveBack(this);
  }
}
