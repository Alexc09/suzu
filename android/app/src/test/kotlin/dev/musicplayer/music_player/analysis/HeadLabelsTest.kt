package dev.musicplayer.music_player.analysis

import org.junit.Assert.assertEquals
import org.junit.Test

class HeadLabelsTest {
    private val labels = HeadLabels(
        classes = mapOf(
            Head.PARTY to listOf("non_party", "party"),
            Head.SAD to listOf("non_sad", "sad"),
            Head.DANCEABILITY to listOf("danceable", "not_danceable"),
            Head.STYLES to listOf("Pop---K-pop", "Rock---Indie Rock", "Jazz---Fusion", "Classical---Baroque"),
        ),
        scores = mapOf(
            Head.PARTY to doubleArrayOf(0.2, 0.8),
            Head.SAD to doubleArrayOf(0.9, 0.1),
            Head.DANCEABILITY to doubleArrayOf(0.7, 0.3),
            Head.STYLES to doubleArrayOf(0.1, 0.5, 0.05, 0.3),
        ),
    )

    @Test
    fun positiveIsTheClassNotStartingWithNonOrNot() {
        assertEquals(0.8, labels.positive(Head.PARTY), 0.0)
        assertEquals(0.1, labels.positive(Head.SAD), 0.0)
        assertEquals(0.7, labels.positive(Head.DANCEABILITY), 0.0)
    }

    @Test
    fun topListsTheBestClassesFirst() {
        assertEquals(
            listOf("Rock---Indie Rock" to 0.5, "Classical---Baroque" to 0.3, "Pop---K-pop" to 0.1),
            labels.top(Head.STYLES, 3),
        )
    }
}
