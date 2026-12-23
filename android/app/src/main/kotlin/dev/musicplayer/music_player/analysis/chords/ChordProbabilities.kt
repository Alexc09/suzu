package dev.musicplayer.music_player.analysis.chords

/** What the detailed network says about [frames] frames, 25 a second: rows of the classes of [TsumugiVocabulary]. */
class ChordProbabilities private constructor(
    val frames: Int,
    val detail: FloatArray,
    val bass: FloatArray,
    /** How likely a chord change is in each frame. */
    val boundary: FloatArray,
) {
    constructor(frames: Int) : this(
        frames, FloatArray(frames * TsumugiVocabulary.DETAILS), FloatArray(frames * TsumugiVocabulary.BASSES), FloatArray(frames),
    )

    /** The first [count] rows, without a copy: the tables are the same ones, longer than its [frames]. */
    fun first(count: Int) = ChordProbabilities(count, detail, bass, boundary)

    /** Copies [count] rows. The two may be the same table. */
    fun copyFrom(from: ChordProbabilities, fromFrame: Int, toFrame: Int, count: Int) {
        fun copy(source: FloatArray, target: FloatArray, width: Int) =
            System.arraycopy(source, fromFrame * width, target, toFrame * width, count * width)
        copy(from.detail, detail, TsumugiVocabulary.DETAILS)
        copy(from.bass, bass, TsumugiVocabulary.BASSES)
        copy(from.boundary, boundary, 1)
    }
}
