package dev.musicplayer.music_player.playback

import android.content.Context
import android.net.Uri
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.Timeline
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.source.ShuffleOrder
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
        player = pacedPlayer(ApplicationProvider.getApplicationContext<Context>())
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

    /** At 192 kbit/s Media3 loads up to 87 s ahead. */
    @Test
    fun aNextSongThatIsOpenLongBeforeTheEndIsLetGo() {
        val files = (1..2).map { newFile(it, wav(300, sampleRate = 12_000)) }
        start(files, startMs = 222_000)
        waitFor { hasOpened(1) }
        assertTrue("more than 70 s to go", player.duration - player.currentPosition > 70_000)
        hold.hold(fileOf(2))
        assertEquals(Player.STATE_IDLE, player.playbackState)
        hold.release()
        waitFor { player.playbackState == Player.STATE_READY }
        assertEquals("1", player.currentMediaItem?.mediaId)
        assertTrue(player.playWhenReady)
    }

    @Test
    fun theSongAfterAShortNextOneIsLetGoToo() {
        start(listOf(200, 20, 200, 200).mapIndexed { i, seconds -> newFile(i + 1, wav(seconds)) }, startMs = 195_000)
        waitFor { hasOpened(2) }
        hold.hold(fileOf(4))
        assertEquals("song 4 is far away", Player.STATE_READY, player.playbackState)
        hold.hold(fileOf(3))
        assertEquals(Player.STATE_IDLE, player.playbackState)
    }

    @Test
    fun aFileThatThePlayerOpensDuringTheWriteIsLetGo() {
        start((1..2).map { newFile(it, wav(300, sampleRate = 12_000)) }, startMs = 150_000)
        waitFor { player.playbackState == Player.STATE_READY }
        hold.hold(fileOf(2))
        assertEquals("not read yet", Player.STATE_READY, player.playbackState)
        waitFor(stepMs = 50) { player.playbackState == Player.STATE_IDLE || hasOpened(1) }
        waitFor { player.playbackState == Player.STATE_IDLE }
        assertEquals("1", player.currentMediaItem?.mediaId)
    }

    @Test
    fun onlyTheSongThatReallyComesNextCounts() {
        val files = (1..3).map { newFile(it) }
        start(files, startMs = 190_000) {
            player.setShuffleOrder(ShuffleOrder.DefaultShuffleOrder(intArrayOf(0, 2, 1), 0))
            player.shuffleModeEnabled = true
        }
        waitFor { hasOpened(2) }
        hold.hold(fileOf(2))
        assertEquals("third in the shuffled order", Player.STATE_READY, player.playbackState)
        hold.hold(fileOf(3))
        assertEquals(Player.STATE_IDLE, player.playbackState)
        hold.release()

        start(files, startMs = 190_000) { player.repeatMode = Player.REPEAT_MODE_ONE }
        waitFor { player.playbackState == Player.STATE_READY }
        hold.hold(fileOf(3))
        assertEquals("song 1 comes again, not song 3", Player.STATE_READY, player.playbackState)
        hold.release()

        player.shuffleModeEnabled = false
        player.repeatMode = Player.REPEAT_MODE_ALL
        player.seekTo(2, 190_000)
        waitFor { player.playbackState == Player.STATE_READY }
        hold.hold(fileOf(1))
        assertEquals("the first song follows the last", Player.STATE_IDLE, player.playbackState)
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
        val files = (1..songCount).map { newFile(it) }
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

    private fun start(files: List<File>, startMs: Long, prepare: () -> Unit = {}) {
        player.setMediaItems(files.mapIndexed { i, file -> item(i + 1, file) }, 0, startMs)
        prepare()
        player.playWhenReady = true
        player.prepare()
    }

    /** Only the file itself tells the player its length. */
    private fun hasOpened(index: Int) =
        player.currentTimeline.run { index < windowCount && !getWindow(index, Timeline.Window()).isPlaceholder }

    private fun assertStillAt(songId: Int, index: Int, positionMs: Long, isPlaying: Boolean) {
        assertNull(player.playerError)
        assertEquals(songId.toString(), player.currentMediaItem?.mediaId)
        assertEquals(index, player.currentMediaItemIndex)
        assertEquals(isPlaying, player.playWhenReady)
        assertTrue(positionMs >= START_MS)
        assertTrue("${player.currentPosition} after $positionMs", player.currentPosition - positionMs in 0..1_000)
    }

    private fun waitFor(stepMs: Long = 5, condition: () -> Boolean) {
        val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
        while (!condition()) {
            check(System.nanoTime() < endAt) { "Timed out: state ${player.playbackState}, ${player.playerError}" }
            player.step(stepMs)
        }
    }

    private fun queueIds() = (0 until player.mediaItemCount).map { player.getMediaItemAt(it).mediaId }

    private fun item(songId: Int, file: File) =
        MediaItem.Builder().setMediaId(songId.toString()).setUri(Uri.fromFile(file)).build()

    private fun newFile(songId: Int, content: ByteArray = wav(LENGTH_S)) =
        File(temp.root, "$songId.wav").apply { writeBytes(content) }

    private fun fileOf(songId: Int) = songId + MEDIA_STORE_OFFSET

    /** Silence: mono, 16 bits. */
    private fun wav(seconds: Int, sampleRate: Int = 8_000): ByteArray {
        val bytesPerSecond = sampleRate * 2
        val dataSize = seconds * bytesPerSecond
        return ByteBuffer.allocate(44 + dataSize).order(ByteOrder.LITTLE_ENDIAN)
            .put("RIFF".toByteArray()).putInt(36 + dataSize).put("WAVEfmt ".toByteArray()).putInt(16)
            .putShort(1).putShort(1).putInt(sampleRate).putInt(bytesPerSecond).putShort(2).putShort(16)
            .put("data".toByteArray()).putInt(dataSize).array()
    }

    private companion object {
        const val MEDIA_STORE_OFFSET = 1_000L
        const val LENGTH_S = 200
        const val START_MS = 42_000L
    }
}
