package dev.musicplayer.music_player.analysis.chords

import android.app.Notification
import androidx.core.app.NotificationCompat
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.analysis.job.StringsXml.textOf
import dev.musicplayer.music_player.extras.OpenRequests
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class ChordNotificationTest {
    private val lanterns = ChordJobStatus(7, "Paper Lanterns", ChordModel.DETAILED, ChordJobState.RUNNING, percent = 40)
    private val ferry = ChordJobStatus(8, "Night Ferry", ChordModel.FAST, ChordJobState.WAITING, percent = 0)
    private val river = ChordJobStatus(9, "Glass River", ChordModel.DETAILED, ChordJobState.WAITING, percent = 0)

    private fun title(vararg jobs: ChordJobStatus) = textOf(ChordNotification.lookOf(jobs.toList())!!.title)
    private fun text(vararg jobs: ChordJobStatus) = textOf(ChordNotification.lookOf(jobs.toList())!!.text)

    @Test
    fun `the title has the percent, then the song, so folded Android still shows both`() {
        assertEquals("40% · Paper Lanterns", title(lanterns))
        assertEquals("40% · Paper Lanterns", title(lanterns.copy(model = ChordModel.FAST)))
    }

    @Test
    fun `the text names the model`() {
        assertEquals("Analysing chords with Detailed.", text(lanterns))
        assertEquals("Analysing chords with Fast.", text(lanterns.copy(model = ChordModel.FAST)))
    }

    @Test
    fun `songs that wait are counted after the model, one song or several`() {
        assertEquals("Analysing chords with Detailed. 2 more songs waiting.", text(lanterns, ferry, river))
        assertEquals("Analysing chords with Fast. 1 more song waiting.", text(lanterns.copy(model = ChordModel.FAST), river))
    }

    @Test
    fun `Detailed paused by Fast of another song is still counted, and the running song is shown`() {
        val paused = lanterns.copy(state = ChordJobState.PAUSED)
        val running = ferry.copy(state = ChordJobState.RUNNING, percent = 30)
        val look = ChordNotification.lookOf(listOf(running, paused, river))!!
        assertEquals(8L, look.songId)
        assertEquals("30% · Night Ferry", textOf(look.title))
        assertEquals("Analysing chords with Fast. 2 more songs waiting.", textOf(look.text))
        assertEquals(30, look.percent)
    }

    @Test
    fun `both models of one song count it once, and without a running song the first in line shows`() {
        val look = ChordNotification.lookOf(listOf(ferry, lanterns.copy(state = ChordJobState.PAUSED), ferry.copy(model = ChordModel.DETAILED)))!!
        assertEquals("0% · Night Ferry", textOf(look.title))
        assertEquals("Analysing chords with Fast. 1 more song waiting.", textOf(look.text))
        assertNull(ChordNotification.lookOf(emptyList()))
    }

    @Test
    fun `the notification shows at once, as Fast is done before Android would show a held-back one`() {
        val context = ApplicationProvider.getApplicationContext<android.content.Context>()
        val notification = ChordNotification.fill(NotificationCompat.Builder(context, "test"), "40% · Paper Lanterns", "Analysing chords with Fast.", 40).build()
        // Android's own check (hidden from apps) that decides whether a foreground service's notification is held back.
        val showsAtOnce = Notification::class.java.getMethod("shouldShowForegroundImmediately").invoke(notification) as Boolean
        assertTrue(showsAtOnce)
        assertEquals("40% · Paper Lanterns", notification.extras.getString(Notification.EXTRA_TITLE))
        assertEquals(40, notification.extras.getInt(Notification.EXTRA_PROGRESS))
    }

    @Test
    fun `a tap asks for the chords of that song`() {
        assertEquals("chords:7", OpenRequests.chordsOf(7))
    }
}
