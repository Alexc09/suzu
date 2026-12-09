package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.BASSES
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.DETAILS
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.NOTES

/** Tables without opinions: every length, place, bass and order of chords is as good as the others. */
fun neutralTables(): TsumugiTables {
    val notes = mapOf(
        "" to listOf(0, 4, 7), "m" to listOf(0, 3, 7), "6" to listOf(0, 4, 7, 9), "m7" to listOf(0, 3, 7, 10), "m7(9)" to listOf(0, 2, 3, 7, 10),
    )
    val tones = FloatArray(TsumugiVocabulary.QUALITIES.size * NOTES)
    TsumugiVocabulary.QUALITIES.forEachIndexed { i, name -> (notes[name] ?: listOf(0)).forEach { tones[i * NOTES + it] = 1f } }
    return TsumugiTables(
        FloatArray(TsumugiVocabulary.STATES * TsumugiVocabulary.STATES), FloatArray(ChordGrid.LENGTHS), FloatArray(ChordGrid.LENGTHS),
        FloatArray(ChordGrid.PLACES), FloatArray(ChordGrid.PLACES), FloatArray(TsumugiVocabulary.MEMBERS.size * NOTES), tones,
    )
}

fun detailOf(root: Int, quality: String): Int = TsumugiVocabulary.QUALITIES.indexOf(quality) * NOTES + root

/** The network is sure of this chord and bass in this frame. */
fun ChordProbabilities.hear(frame: Int, detail: Int, bassNote: Int, isChange: Boolean) {
    this.detail.fill(0.1f / DETAILS, frame * DETAILS, (frame + 1) * DETAILS)
    this.detail[frame * DETAILS + detail] = 0.9f
    for (i in 0 until BASSES) bass[frame * BASSES + i] = if (i == bassNote) 0.88f else 0.01f
    boundary[frame] = if (isChange) 0.9f else 0.01f
}
