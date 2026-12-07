package dev.musicplayer.music_player.playback

import android.content.Context
import android.net.Uri
import android.os.Looper
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.test.core.app.ApplicationProvider
import kotlinx.coroutines.Dispatchers
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.TimeUnit

/** A real player on real (silent, made-up) WAV files, whose file is written over while it is current. */
@RunWith(RobolectricTestRunner::class)
class PlayingFileHoldTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val keepAwake = object : KeepAwake {
        var isOn = false

        override fun start() {
            isOn = true
        }

        override fun stop() {
            isOn = false
        }
    }
    private lateinit var player: ExoPlayer
    private lateinit var hold: PlayingFileHold
    private val songChanges = mutableListOf<Int>()

    @Before
    fun setUp() {
        player = ExoPlayer.Builder(ApplicationProvider.getApplicationContext<Context>()).build()
        hold = PlayingFileHold(player, { it + MEDIA_STORE_OFFSET }, keepAwake)
        player.addListener(hold)
    }

    @After
    fun tearDown() = player.release()

    @Test
    fun theSongGoesOnAtTheSamePlaceInTheSameQueue() {
        for (isPlaying in listOf(true, false)) {
            val file = load(songCount = 3, index = 1, isPlaying = isPlaying)
            hold.hold(fileOf(2))
            val heldAt = player.currentPosition
            assertEquals(Player.STATE_IDLE, player.playbackState)
            assertEquals(isPlaying, keepAwake.isOn)
            file.writeBytes(wav(LENGTH_S))
            hold.release()
            waitFor { player.playbackState == Player.STATE_READY }
            assertStillAt(songId = 2, index = 1, heldAt, isPlaying)
            assertEquals(listOf("1", "2", "3"), queueIds())
            assertEquals(emptyList<Int>(), songChanges)
            assertFalse(keepAwake.isOn)
        }
    }

    @Test
    fun aQueueOfOneSongGoesOnToo() {
        load(songCount = 1, index = 0, isPlaying = true)
        hold.hold(fileOf(1))
        val heldAt = player.currentPosition
        assertEquals(Player.STATE_IDLE, player.playbackState)
        hold.release()
        waitFor { player.playbackState == Player.STATE_READY }
        assertStillAt(songId = 1, index = 0, heldAt, isPlaying = true)
    }

    @Test
    fun anotherSongsFileIsWrittenWithoutASound() {
        load(songCount = 3, index = 0, isPlaying = true)
        hold.hold(fileOf(3))
        assertEquals(Player.STATE_READY, player.playbackState)
        // The next song, with a long way to go in this one.
        hold.hold(fileOf(2))
        assertEquals(Player.STATE_READY, player.playbackState)
        // Near the end the player already reads the next song's file.
        player.seekTo((LENGTH_S - 20) * 1000L)
        assertEquals(Player.STATE_IDLE, player.playbackState)
        hold.release()
        assertTrue(player.playbackState != Player.STATE_IDLE)
    }

    @Test
    fun playAndSkipDuringTheWriteWaitForItsEnd() {
        load(songCount = 2, index = 1, isPlaying = false)
        hold.hold(fileOf(2))
        player.prepare()
        player.play()
        assertEquals(Player.STATE_IDLE, player.playbackState)
        hold.release()
        waitFor { player.playbackState == Player.STATE_READY }
        assertTrue(player.playWhenReady)
        hold.hold(fileOf(2))
        player.seekTo(0, 0L)
        hold.release()
        waitFor { player.playbackState == Player.STATE_READY }
        assertEquals("1", player.currentMediaItem?.mediaId)
    }

    @Test
    fun aPlayerThatWasNotReadingStaysAsItIs() {
        player.setMediaItems(listOf(item(1, newFile(1))))
        hold.hold(fileOf(1))
        hold.release()
        assertEquals(Player.STATE_IDLE, player.playbackState)
        hold.hold(fileOf(1))
        player.clearMediaItems()
        hold.release()
        assertEquals(0, player.mediaItemCount)
    }

    @Test
    fun theLinkLetsThePlayerGoOnAfterAFailedWriteAndWorksWithoutAPlayer() {
        val link = PlayingFileHoldLink(Dispatchers.Unconfined)
        assertEquals("written", link.whileOff(fileOf(1)) { "written" })
        load(songCount = 1, index = 0, isPlaying = true)
        link.link(hold)
        val failure = runCatching {
            link.whileOff(fileOf(1)) {
                assertEquals(Player.STATE_IDLE, player.playbackState)
                throw IOException("disk full")
            }
        }
        assertTrue(failure.exceptionOrNull() is IOException)
        waitFor { player.playbackState == Player.STATE_READY }
        assertTrue(player.playWhenReady)
    }

    private fun load(songCount: Int, index: Int, isPlaying: Boolean): File {
        val files = (1..songCount).map(::newFile)
        player.setMediaItems(files.mapIndexed { i, file -> item(i + 1, file) }, index, START_MS)
        player.playWhenReady = isPlaying
        player.prepare()
        waitFor { player.playbackState == Player.STATE_READY }
        songChanges.clear()
        player.addListener(object : Player.Listener {
            override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                songChanges.add(reason)
            }
        })
        return files[index]
    }

    private fun assertStillAt(songId: Int, index: Int, positionMs: Long, isPlaying: Boolean) {
        assertNull(player.playerError)
        assertEquals(songId.toString(), player.currentMediaItem?.mediaId)
        assertEquals(index, player.currentMediaItemIndex)
        assertEquals(isPlaying, player.playWhenReady)
        assertTrue(positionMs >= START_MS)
        assertTrue("${player.currentPosition} after $positionMs", player.currentPosition - positionMs in 0..1_000)
    }

    private fun waitFor(condition: () -> Boolean) {
        val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
        while (!condition()) {
            check(System.nanoTime() < endAt) { "Timed out: state ${player.playbackState}, ${player.playerError}" }
            // Moves the test's clock on for the player's own thread too.
            shadowOf(Looper.getMainLooper()).idleFor(5, TimeUnit.MILLISECONDS)
            Thread.sleep(5)
        }
    }

    private fun queueIds() = (0 until player.mediaItemCount).map { player.getMediaItemAt(it).mediaId }

    private fun item(songId: Int, file: File) =
        MediaItem.Builder().setMediaId(songId.toString()).setUri(Uri.fromFile(file)).build()

    private fun newFile(songId: Int) = File(temp.root, "$songId.wav").apply { writeBytes(wav(LENGTH_S)) }

    private fun fileOf(songId: Int) = songId + MEDIA_STORE_OFFSET

    /** Silence: 8 kHz, mono, 16 bits. */
    private fun wav(seconds: Int): ByteArray {
        val dataSize = seconds * 16_000
        return ByteBuffer.allocate(44 + dataSize).order(ByteOrder.LITTLE_ENDIAN)
            .put("RIFF".toByteArray()).putInt(36 + dataSize).put("WAVEfmt ".toByteArray()).putInt(16)
            .putShort(1).putShort(1).putInt(8_000).putInt(16_000).putShort(2).putShort(16)
            .put("data".toByteArray()).putInt(dataSize).array()
    }

    private companion object {
        const val MEDIA_STORE_OFFSET = 1_000L
        const val LENGTH_S = 200
        const val START_MS = 42_000L
    }
}
