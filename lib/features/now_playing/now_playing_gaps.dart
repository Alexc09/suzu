import '../../core/widgets/ai_tag_chip.dart';

/// Now playing's gaps from the design (tonal-app.css `.np-*`, tonal-liquid.css, tonal-nowplaying.css).
abstract final class NowPlayingGaps {
  /// `.np-content` side padding.
  static const double pageSide = 16;

  /// The title, tags and seek bar sit 8 inside the page padding (`.np-meta`, `.np-tags`, `.seek`).
  static const double partInset = 8;

  /// `.np-cover-wrap { padding: 8px 8px 0 }`.
  static const double coverSide = 8;

  /// `.np-meta { padding-top: 20px }`.
  static const double title = 20;

  /// `.np-tags { padding-top: 8px }`, which the chip's own touch room takes up.
  static const double tagTouch = 8 - AiTagChip.touchRoom;

  /// `.seek { padding-top: 14px }`; lyrics mode 6.
  static const double seek = 14;
  static const double lyricsSeek = 6;

  /// Room for a finger above the line.
  static const double landscapeSeek = 12;

  /// `.lq .np-controls { margin-top: 16px }`. Play stands 4 out of the capsule on both sides.
  static const double controls = 16;
  static const double landscapeControls = 10;

  /// `.np-actions { padding-top: 14px }`, `.np-quick { padding-top: 10px }`, and 10 below the
  /// quick actions.
  static const double pills = 14;
  static const double quick = 10;
  static const double bottom = 10;
}
