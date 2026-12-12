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

    private fun look(vararg jobs: ChordJobStatus, done: Int = 0) = ChordNotification.lookOf(ChordRun(jobs.toList(), done))!!
    private fun title(vararg jobs: ChordJobStatus, done: Int = 0) = textOf(look(*jobs, done = done).title)
    private fun lines(vararg jobs: ChordJobStatus, done: Int = 0) = look(*jobs, done = done).lines.map { textOf(it) }

    @Test
    fun `one song, the title has the percent, then the song, so folded Android still shows both`() {
        assertEquals("40% · Paper Lanterns", title(lanterns))
        assertEquals("40% · Paper Lanterns", title(lanterns.copy(model = ChordModel.FAST)))
        assertEquals(emptyList<String>(), lines(lanterns))
    }

    @Test
    fun `one song, the text names the model`() {
        assertEquals("Analysing chords with Detailed.", textOf(look(lanterns).text))
        assertEquals("Analysing chords with Fast.", textOf(look(lanterns.copy(model = ChordModel.FAST)).text))
    }

    @Test
    fun `one song left after others are done goes back to the one-song form`() {
        val left = river.copy(state = ChordJobState.RUNNING, percent = 62)
        assertEquals("62% · Glass River", title(left, done = 3))
        assertEquals(62, look(left, done = 3).percent)
    }

    @Test
    fun `several songs, the bar is the mean of all, the title counts done of all, a line per song`() {
        val ferryRunning = ferry.copy(state = ChordJobState.RUNNING, percent = 70)
        val tide = ChordJobStatus(10, "Low Tide", ChordModel.FAST, ChordJobState.WAITING, percent = 0)
        // (40 + 70 + 0 + 0) / 4 = 27.5, rounded down.
        val several = look(lanterns, ferryRunning, river, tide)
        assertEquals("27% · 0 of 4 songs", textOf(several.title))
        assertEquals(27, several.percent)
        assertEquals(
            listOf("40% · Paper Lanterns · Detailed", "70% · Night Ferry · Fast", "Waiting · Glass River · Detailed", "Waiting · Low Tide · Fast"),
            several.lines.map { textOf(it) },
        )
        assertEquals("40% · Paper Lanterns · Detailed", textOf(several.text))
        // One done counts 100%: (100 + 40 + 0) / 3 = 46.
        assertEquals("46% · 1 of 3 songs", title(lanterns, river, done = 1))
    }

    @Test
    fun `Detailed paused by Fast of another song keeps its line, as waiting, and its percent in the bar`() {
        val paused = lanterns.copy(state = ChordJobState.PAUSED)
        val running = ferry.copy(state = ChordJobState.RUNNING, percent = 30)
        val several = look(running, paused)
        assertEquals(8L, several.songId)
        assertEquals("35% · 0 of 2 songs", textOf(several.title))
        assertEquals(listOf("30% · Night Ferry · Fast", "Waiting · Paper Lanterns · Detailed"), several.lines.map { textOf(it) })
    }

    @Test
    fun `at most five song lines, then how many more wait`() {
        val queue = listOf(lanterns) + (1..7).map { ChordJobStatus(20L + it, "Song $it", ChordModel.FAST, ChordJobState.WAITING, 0) }
        val shown = lines(*queue.toTypedArray())
        assertEquals(6, shown.size)
        assertEquals("Waiting · Song 4 · Fast", shown[4])
        assertEquals("and 3 more waiting", shown[5])
        assertNull(ChordNotification.lookOf(ChordRun.NONE))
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
    fun `several songs, the lines are the opened text, and the bar stays`() {
        val context = ApplicationProvider.getApplicationContext<android.content.Context>()
        val lines = listOf("40% · Paper Lanterns · Detailed", "Waiting · Glass River · Detailed")
        val notification = ChordNotification.fill(NotificationCompat.Builder(context, "test"), "20% · 0 of 2 songs", lines[0], 20, lines).build()
        assertEquals(lines.joinToString("\n"), notification.extras.getCharSequence(Notification.EXTRA_BIG_TEXT).toString())
        assertEquals(20, notification.extras.getInt(Notification.EXTRA_PROGRESS))
    }

    @Test
    fun `a tap asks for the chords of that song`() {
        assertEquals("chords:7", OpenRequests.chordsOf(7))
    }
}
