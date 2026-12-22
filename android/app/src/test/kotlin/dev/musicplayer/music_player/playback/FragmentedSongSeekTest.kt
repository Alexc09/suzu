package dev.musicplayer.music_player.playback

import android.content.Context
import android.net.Uri
import android.os.Looper
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.Timeline
import androidx.media3.datasource.DataSource
import androidx.media3.datasource.DataSpec
import androidx.media3.datasource.FileDataSource
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.session.MediaController
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import java.io.File
import java.io.InterruptedIOException
import java.util.concurrent.CountDownLatch
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf

/**
 * An M4A in fragments (a made-up tone), whose length nobody knows before it is read to its end. The
 * app's seeks go through a MediaController, as in PlayerBridge.
 */
@RunWith(RobolectricTestRunner::class)
class FragmentedSongSeekTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val player = pacedPlayer(context)
    private val session = MediaSession.Builder(context, player).build()
    private val connecting = MediaController.Builder(context, session.token).buildAsync()

    @After
    fun tearDown() {
        MediaController.releaseFuture(connecting)
        session.release()
        player.release()
        shadowOf(Looper.getMainLooper()).idle()
    }

    /**
     * A file that is never read to its end: who reads on from an earlier place waits at [stopAt] until
     * the loading is cancelled. The places after it can still be opened, as the search for the list of
     * fragments does. Otherwise a quick reader comes to the end before the player, which has no decoder
     * for this song here, cancels the loading, and then the length is known.
     */
    private class UnfinishedFile(
        private val stopAt: Long,
        private val file: FileDataSource = FileDataSource(),
    ) : DataSource by file {
        private var position = 0L

        override fun open(dataSpec: DataSpec): Long {
            position = dataSpec.position
            return file.open(dataSpec)
        }

        override fun read(buffer: ByteArray, offset: Int, length: Int): Int {
            if (position == stopAt) waitForCancel()
            val allowed = if (position < stopAt) minOf(length.toLong(), stopAt - position).toInt() else length
            return file.read(buffer, offset, allowed).also { if (it > 0) position += it }
        }

        private fun waitForCancel(): Nothing {
            try {
                CountDownLatch(1).await()
            } catch (_: InterruptedException) {
                // The player's way to cancel.
            }
            throw InterruptedIOException()
        }
    }

    private fun stepUntil(isDone: () -> Boolean) {
        repeat(MAX_STEPS) { if (!isDone()) player.step(STEP_MS) }
        assertTrue(isDone())
        repeat(FEW_STEPS) { player.step(STEP_MS) }
    }

    /** The app's controller, with the song loaded and at [START_MS]. */
    private fun load(bytes: ByteArray): MediaController {
        stepUntil { connecting.isDone }
        val song = File(temp.root, "fragmented.m4a").apply { writeBytes(bytes) }
        val lastFragmentAt = bytes.toString(Charsets.ISO_8859_1).lastIndexOf("moof") - BOX_SIZE_BYTES
        val sources = DefaultMediaSourceFactory(DataSource.Factory { UnfinishedFile(lastFragmentAt.toLong()) })
        player.setMediaSource(sources.createMediaSource(MediaItem.fromUri(Uri.fromFile(song))), START_MS)
        player.prepare()
        stepUntil { !player.currentTimeline.isEmpty && !player.currentTimeline.getWindow(0, Timeline.Window()).isPlaceholder }
        assertEquals(C.TIME_UNSET, player.duration)
        return connecting.get()
    }

    private fun MediaController.seekAndSettle(positionMs: Long): Long {
        seekTo(positionMs)
        repeat(FEW_STEPS) { player.step(STEP_MS) }
        assertEquals(player.currentPosition, currentPosition)
        return currentPosition
    }

    private val wholeFile: ByteArray =
        checkNotNull(javaClass.getResourceAsStream("/playback/fragmented.m4a")).use { it.readBytes() }

    @Test
    fun aSongWithItsListOfFragmentsAtTheEndGoesToTheChosenPlace() {
        val controller = load(wholeFile)
        assertTrue(controller.isCommandAvailable(Player.COMMAND_SEEK_IN_CURRENT_MEDIA_ITEM))
        assertEquals(4_000, controller.seekAndSettle(4_000))
    }

    @Test
    fun aSongWithoutThatListStaysWhereItIsInsteadOfStartingAgain() {
        val listAt = String(wholeFile, Charsets.ISO_8859_1).indexOf("mfra") - BOX_SIZE_BYTES
        val controller = load(wholeFile.copyOf(listAt))
        assertFalse(controller.isCommandAvailable(Player.COMMAND_SEEK_IN_CURRENT_MEDIA_ITEM))
        val before = controller.currentPosition
        assertEquals(before, controller.seekAndSettle(4_000))
        // What the player itself would do.
        player.seekTo(4_000)
        repeat(FEW_STEPS) { player.step(STEP_MS) }
        assertEquals(0, player.currentPosition)
    }

    private companion object {
        const val MAX_STEPS = 500
        const val FEW_STEPS = 5
        const val STEP_MS = 10L
        const val START_MS = 2_000L
        const val BOX_SIZE_BYTES = 4
    }
}
