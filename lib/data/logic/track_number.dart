/// Android keeps the disc and the track of a song in one number, disc × 1000 + track: 2003 is track 3
/// of disc 2, and 3 is track 3 of a file without a disc tag. The songs table keeps it like that.
const int _tracksPerDisc = 1000;

/// The disc in a song row's [trackNumber]; 0 when the file names none.
int discOf(int? trackNumber) => (trackNumber ?? 0) ~/ _tracksPerDisc;

/// The track number on its disc, as the file's own tag has it; null when it has none.
int? trackOnDisc(int? trackNumber) {
  final track = (trackNumber ?? 0) % _tracksPerDisc;
  return track == 0 ? null : track;
}

/// The number a song row keeps for [track] of [disc] (0: no disc); null without a track.
int? trackNumberOf({required int disc, required int? track}) =>
    track == null || track == 0 ? null : disc * _tracksPerDisc + track;

/// After every track number: a song without one goes last on its album.
const int _afterAllTracks = 1 << 40;

/// Where a song with [trackNumber] stands on its album. A song without a disc counts to disc 1, so an
/// album with that tag on some of its songs only stays in order.
int albumOrderOf(int? trackNumber) {
  final track = trackOnDisc(trackNumber);
  if (track == null) return _afterAllTracks;
  final disc = discOf(trackNumber);
  return (disc == 0 ? 1 : disc) * _tracksPerDisc + track;
}
