package dev.musicplayer.music_player.songfile

import android.app.Application
import android.app.Notification
import android.content.ComponentName
import androidx.core.app.NotificationCompat
import dev.musicplayer.music_player.analysis.job.StringsXml.textOf
import dev.musicplayer.music_player.songfile.SongFileJobsKit.Companion.running
import java.io.File
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.yield
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongFileNotificationTest {
    private val app: Application = RuntimeEnvironment.getApplication()
    private val cancel = SongFileNotification.cancelIntent(app)

    private fun title(percent: Int?) = textOf(SongFileNotification.lookOf(running(percent, "Paper Lanterns (Slowed).mp3"))?.title)

    private fun notification(percent: Int?): Notification =
        SongFileNotification.fill(NotificationCompat.Builder(app, "test"), "Saving “Song.mp3”", percent, "Stop it", cancel).build()

    @Test
    fun `the title has the file's name, and the percent when it is known`() {
        assertEquals("Saving “Paper Lanterns (Slowed).mp3” · 37%", title(37))
        assertEquals("Saving “Paper Lanterns (Slowed).mp3”", title(null))
    }

    @Test
    fun `there is nothing to show without a save at work`() {
        assertNull(SongFileNotification.lookOf(null))
        assertNull(SongFileNotification.lookOf(SongFileState.Cancelled(7, "Song", "Song.mp3", treeUri = null, withEqualizer = false)))
    }

    @Test
    fun `the bar shows the percent, or only moves`() {
        val known = notification(37).extras
        assertEquals(37, known.getInt(Notification.EXTRA_PROGRESS))
        assertEquals(false, known.getBoolean(Notification.EXTRA_PROGRESS_INDETERMINATE))
        assertEquals(true, notification(null).extras.getBoolean(Notification.EXTRA_PROGRESS_INDETERMINATE))
    }

    @Test
    fun `the notification shows at once`() {
        // Android's own check (hidden from apps) that decides whether a foreground service's notification is held back.
        assertTrue(Notification::class.java.getMethod("shouldShowForegroundImmediately").invoke(notification(1)) as Boolean)
    }

    @Test
    fun `the button reaches the app's own receiver`() {
        val action = notification(37).actions.single()
        assertEquals("Stop it", action.title)
        val intent = shadowOf(action.actionIntent)
        assertTrue(intent.isBroadcast)
        assertEquals(ComponentName(app, SongFileCancelReceiver::class.java), intent.savedIntent.component)
        // Without its entry in the manifest the button does nothing. Robolectric gets no manifest here.
        val entry = Regex("""<receiver\s+android:name="\.songfile\.SongFileCancelReceiver"\s+android:exported="false"""")
        assertTrue(File("src/main/AndroidManifest.xml").readText().contains(entry))
    }

    @Test
    fun `it is updated at most once a second, with the newest percent`() = runBlocking {
        val states = MutableStateFlow<SongFileState?>(running(0))
        val shown = ArrayList<Int?>()
        val pauses = ArrayList<Long>()
        var secondIsOver = CompletableDeferred<Unit>()
        val showing = launch {
            SongFileNotification.showEach(states, pause = { pauses += it; secondIsOver.await() }) { shown += it.percent }
        }
        yield()
        for (percent in 1..30) {
            states.value = running(percent)
            yield()
        }
        assertEquals(listOf<Int?>(0), shown)

        secondIsOver.also { secondIsOver = CompletableDeferred() }.complete(Unit)
        repeat(3) { yield() }
        assertEquals(listOf<Int?>(0, 30), shown)
        assertEquals(listOf(1_000L, 1_000L), pauses)
        showing.cancel()
    }
}
