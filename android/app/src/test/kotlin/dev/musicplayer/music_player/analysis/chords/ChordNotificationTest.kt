package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.job.StringsXml.textOf
import dev.musicplayer.music_player.extras.OpenRequests
import org.junit.Assert.assertEquals
import org.junit.Test

class ChordNotificationTest {
    private val detailed = ChordStatus(7, "Paper Lanterns", ChordModel.DETAILED, percent = 40, othersWaiting = 0)

    @Test
    fun `the title has the percent, then the song, so folded Android still shows both`() {
        assertEquals("40% · Paper Lanterns", textOf(ChordNotification.titleOf(detailed)))
        assertEquals("40% · Paper Lanterns", textOf(ChordNotification.titleOf(detailed.copy(model = ChordModel.FAST))))
    }

    @Test
    fun `the text names the model`() {
        assertEquals("Analysing chords with Detailed.", textOf(ChordNotification.textOf(detailed)))
        assertEquals("Analysing chords with Fast.", textOf(ChordNotification.textOf(detailed.copy(model = ChordModel.FAST))))
    }

    @Test
    fun `songs that wait are counted after the model, one song or several`() {
        assertEquals("Analysing chords with Detailed. 2 more songs waiting.", textOf(ChordNotification.textOf(detailed.copy(othersWaiting = 2))))
        assertEquals("Analysing chords with Fast. 1 more song waiting.", textOf(ChordNotification.textOf(detailed.copy(model = ChordModel.FAST, othersWaiting = 1))))
    }

    @Test
    fun `a tap asks for the chords of that song`() {
        assertEquals("chords:7", OpenRequests.chordsOf(7))
    }
}
