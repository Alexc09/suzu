package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.NOTES
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * What the decoder knows about chords in general, as scores (logarithms): made by tool/chords/export_tsumugi.py from the
 * counts published with the model.
 */
class TsumugiTables(
    /** How well state b follows state a, at a · STATES + b, with the roots counted from the key's major tonic. */
    val follows: FloatArray,
    /** Per [ChordGrid.LENGTHS] step: how common a chord of that length is, after a new chord or after only a new bass. */
    val chordLength: FloatArray,
    val bassLength: FloatArray,
    /** Per [ChordGrid.PLACES]: how common a change is at that place in the bar. */
    val chordPlace: FloatArray,
    val bassPlace: FloatArray,
    /** How common a bass that many semitones above the root is, at family · 12 + semitones. */
    val bassInterval: FloatArray,
    /** 1 where a quality on C has the note, at quality · 12 + note. */
    private val tones: FloatArray,
) {
    /** Whether [note] is in the chord of this [quality] on [root]. */
    fun hasTone(quality: Int, root: Int, note: Int): Boolean = tones[quality * NOTES + (note - root + NOTES) % NOTES] > 0.5f

    companion object {
        fun read(bytes: ByteArray): TsumugiTables {
            val families = TsumugiVocabulary.MEMBERS.size
            val sizes = intArrayOf(
                TsumugiVocabulary.STATES * TsumugiVocabulary.STATES, ChordGrid.LENGTHS, ChordGrid.LENGTHS, ChordGrid.PLACES,
                ChordGrid.PLACES, families * NOTES, TsumugiVocabulary.QUALITIES.size * NOTES,
            )
            require(bytes.size == sizes.sum() * Float.SIZE_BYTES) { "The chord tables have ${bytes.size} bytes" }
            val values = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN).asFloatBuffer()
            val parts = sizes.map { size -> FloatArray(size).also { values.get(it) } }
            return TsumugiTables(parts[0], parts[1], parts[2], parts[3], parts[4], parts[5], parts[6])
        }
    }
}
