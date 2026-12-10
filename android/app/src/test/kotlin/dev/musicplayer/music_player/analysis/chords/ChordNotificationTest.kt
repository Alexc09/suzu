package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.extras.OpenRequests
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.junit.Assert.assertEquals
import org.junit.Test
import org.w3c.dom.Element

class ChordNotificationTest {
    @Test
    fun `the text names the song, the model and the percent`() {
        val status = ChordStatus(7, "Paper Lanterns", ChordModel.DETAILED, percent = 40, othersWaiting = 0)
        assertEquals("Paper Lanterns · Detailed · 40%", textOf(ChordNotification.textOf(status)))
    }

    @Test
    fun `songs that wait are counted after the percent`() {
        val status = ChordStatus(7, "Paper Lanterns", ChordModel.DETAILED, percent = 40, othersWaiting = 2)
        assertEquals("Paper Lanterns · Detailed · 40% · 2 more waiting", textOf(ChordNotification.textOf(status)))
    }

    @Test
    fun `fast chords say Fast`() {
        val status = ChordStatus(7, "Paper Lanterns", ChordModel.FAST, percent = 40, othersWaiting = 0)
        assertEquals("Paper Lanterns · Fast · 40%", textOf(ChordNotification.textOf(status)))
        val waiting = status.copy(othersWaiting = 2)
        assertEquals("Paper Lanterns · Fast · 40% · 2 more waiting", textOf(ChordNotification.textOf(waiting)))
    }

    @Test
    fun `a tap asks for the chords of that song`() {
        assertEquals("chords:7", OpenRequests.chordsOf(7))
    }

    /** The words as strings.xml has them, with the values filled in. */
    private fun textOf(words: ChordNotification.Words): String {
        val name = R.string::class.java.fields.first { it.getInt(null) == words.id }.name
        val strings = DocumentBuilderFactory.newInstance().newDocumentBuilder()
            .parse(File("src/main/res/values/strings.xml")).getElementsByTagName("string")
        val text = (0 until strings.length).map { strings.item(it) as Element }.first { it.getAttribute("name") == name }.textContent
        return text.format(*words.values.toTypedArray())
    }
}
