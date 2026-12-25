package dev.musicplayer.music_player.playback

import android.content.Context
import android.content.pm.ProviderInfo
import android.os.Looper
import android.provider.MediaStore
import androidx.media3.common.Player
import androidx.media3.common.Timeline
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.car.CarTestKit
import dev.musicplayer.music_player.playback.PlainSongFiles.Companion.files
import dev.musicplayer.music_player.playback.PlainSongFiles.Companion.opens
import java.io.EOFException
import java.io.File
import java.io.RandomAccessFile
import java.util.concurrent.TimeUnit
import dev.musicplayer.music_player.language.AppLanguage
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ServiceController
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowLog
import org.robolectric.util.ReflectionHelpers

/**
 * Another app writes a different song over the file of the paused song, whose layout the player has read
 * already. The songs are made-up silent MP4 files with plain samples, which need no decoder.
 */
@RunWith(RobolectricTestRunner::class)
@Config(shadows = [OpenFileSizes::class])
class ReplacedSongFileTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val mainLooper = shadowOf(Looper.getMainLooper())
    private val failures = mutableListOf<SongFailure>()
    private val failureListener = PlaybackFailures.Listener { failures += it }
    private lateinit var service: ServiceController<PlaybackService>
    private lateinit var player: Player

    @Before
    fun setUp() {
        forgetStores()
        files.clear()
        for (id in 101L..103L) files[id] = File(temp.root, "$id.m4a").also { write(it, seconds = 300) }
        Robolectric.buildContentProvider(PlainSongFiles::class.java)
            .create(ProviderInfo().apply { authority = MediaStore.AUTHORITY })
        service = Robolectric.buildService(PlaybackService::class.java).create()
        mainLooper.idle()
        player = ReflectionHelpers.getField<MediaSession>(service.get(), "session").player
        PlaybackFailures.inThisProcess.addListener(failureListener)
    }

    @After
    fun tearDown() {
        PlaybackFailures.inThisProcess.removeListener(failureListener)
        service.destroy()
        forgetStores()
    }

    private fun forgetStores() {
        ReflectionHelpers.setStaticField(SavedQueueStore::class.java, "shared", null)
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
    }

    private fun waitFor(what: String, condition: () -> Boolean) {
        val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(15)
        while (!condition()) {
            check(System.nanoTime() < endAt) {
                "Timed out: $what; song ${player.currentMediaItemIndex} at ${player.currentPosition} of ${player.duration}, $failures"
            }
            mainLooper.idleFor(5, TimeUnit.MILLISECONDS)
            Thread.sleep(5)
        }
    }

    private fun isOpened() = !player.currentTimeline.isEmpty &&
        !player.currentTimeline.getWindow(player.currentMediaItemIndex, Timeline.Window()).isPlaceholder

    /** Songs 1 to 3, the first one paused near its beginning. */
    private fun pauseInTheFirstSong() {
        player.setMediaItems(CarTestKit.songs.take(3).map { LibrarySongItem.of(AppLanguage.inThisProcess(context), it) }, 0, 9_000L)
        player.prepare()
        waitFor("the first song") { isOpened() && player.duration == 300_000L }
    }

    /** Writes over [file], as another app does through Android's MediaStore: the same file, other bytes. */
    private fun write(file: File, seconds: Int, rate: Int = 8_000) {
        val sound = PlainMp4.silence(seconds, rate)
        RandomAccessFile(file, "rw").use {
            it.setLength(0)
            it.write(sound)
        }
    }

    @Test
    fun theNewFilePlaysFromItsStartWhenTheOldPlaceIsPastItsEnd() {
        pauseInTheFirstSong()
        write(files.getValue(101), seconds = 40)
        // Past what is loaded: the player reads on at the place that the old file's layout gives.
        player.seekTo(200_000)
        waitFor("the new file") { player.duration == 40_000L || failures.isNotEmpty() }
        mainLooper.idleFor(100, TimeUnit.MILLISECONDS)

        assertEquals(emptyList<SongFailure>(), failures)
        assertEquals(0, player.currentMediaItemIndex)
        assertEquals(0L, player.currentPosition)
        assertEquals("nobody pressed Play", false, player.playWhenReady)
    }

    /** The old layout asks for sound that begins in the new file and goes on after its end. */
    @Test
    fun aNewFileThatEndsInsideAPieceOfTheOldOnePlaysToo() {
        pauseInTheFirstSong()
        write(files.getValue(101), seconds = 201)
        player.seekTo(200_950)
        waitFor("the new file") { player.duration == 201_000L || failures.isNotEmpty() }
        assertTrue(ShadowLog.getLogs().any { log -> generateSequence(log.throwable, Throwable::cause).any { it is EOFException } })
        assertEquals(emptyList<SongFailure>(), failures)
        assertEquals(0, player.currentMediaItemIndex)
    }

    @Test
    fun theNewFileGoesOnAtTheOldPlaceWhenItIsLongEnough() {
        // Also with the same length, as after a change of its tags.
        for (seconds in listOf(280, 300)) {
            write(files.getValue(101), seconds = 300)
            pauseInTheFirstSong()
            // Half the bytes for each second, so the old layout leads past its end.
            write(files.getValue(101), seconds, rate = 4_000)
            val opensBefore = opens.getValue(101)
            player.seekTo(200_000)
            waitFor("the old place in the new file") {
                failures.isNotEmpty() || (player.playbackState == Player.STATE_READY && opens.getValue(101) > opensBefore + 2)
            }
            assertEquals(emptyList<SongFailure>(), failures)
            assertEquals(0, player.currentMediaItemIndex)
            assertEquals(seconds * 1_000L, player.duration)
            waitFor("the old place") { player.currentPosition == 200_000L }
        }
    }

    @Test
    fun aFileThatIsGoneOrCantBeReadIsSkippedAtOnce() {
        for (isGone in listOf(true, false)) {
            failures.clear()
            write(files.getValue(101), seconds = 300)
            pauseInTheFirstSong()
            if (isGone) files.remove(101) else files.getValue(101).writeBytes(ByteArray(3_000))
            val opensBefore = opens.getValue(101)
            player.seekTo(200_000)
            waitFor("the skip") { player.currentMediaItemIndex == 1 }
            assertEquals(listOf(SongFailure(1, isSkipped = true)), failures)
            assertTrue("${opens.getValue(101) - opensBefore} opens", opens.getValue(101) - opensBefore < 12)
            files.putIfAbsent(101, File(temp.root, "101.m4a"))
        }
    }

    @Test
    fun aListOfFilesThatWereAllReplacedByBrokenOnesStopsOnRepeat() {
        player.repeatMode = Player.REPEAT_MODE_ALL
        pauseInTheFirstSong()
        files.values.forEach { it.writeBytes(ByteArray(3_000)) }
        player.seekTo(200_000)
        waitFor("the last try") { failures.any { !it.isSkipped } }
        assertEquals(listOf(1L, 2L, 3L), failures.map { it.songId })
    }
}
