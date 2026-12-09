package dev.musicplayer.music_player.analysis.chords

/** What the detailed network says about [frames] frames, 25 a second: rows of the classes of [TsumugiVocabulary]. */
class ChordProbabilities(val frames: Int) {
    val detail = FloatArray(frames * TsumugiVocabulary.DETAILS)
    val bass = FloatArray(frames * TsumugiVocabulary.BASSES)

    /** How likely a chord change is in each frame. */
    val boundary = FloatArray(frames)

    /** Copies [count] rows. The two may be the same table. */
    fun copyFrom(from: ChordProbabilities, fromFrame: Int, toFrame: Int, count: Int) {
        fun copy(source: FloatArray, target: FloatArray, width: Int) =
            System.arraycopy(source, fromFrame * width, target, toFrame * width, count * width)
        copy(from.detail, detail, TsumugiVocabulary.DETAILS)
        copy(from.bass, bass, TsumugiVocabulary.BASSES)
        copy(from.boundary, boundary, 1)
    }
}
