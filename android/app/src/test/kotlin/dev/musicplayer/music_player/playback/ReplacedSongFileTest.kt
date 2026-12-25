package dev.musicplayer.music_player.playback

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.content.pm.ProviderInfo
import android.net.Uri
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import android.system.Os
import android.system.StructStat
import androidx.media3.common.Player
import androidx.media3.common.Timeline
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.car.CarTestKit
import java.io.EOFException
import java.io.File
import java.io.FileDescriptor
import java.io.FileInputStream
import java.io.FileNotFoundException
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.util.concurrent.ConcurrentHashMap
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
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import org.robolectric.shadows.ShadowLog
import org.robolectric.util.ReflectionHelpers

/**
 * Another app writes a different song over the file of the paused song, whose layout the player has read
 * already. The songs are made-up silent MP4 files with plain samples, which need no decoder.
 */
@RunWith(RobolectricTestRunner::class)
@Config(shadows = [ReplacedSongFileTest.FileSizes::class])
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
        Robolectric.buildContentProvider(SongFiles::class.java)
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

    /** Robolectric's own says 0 for the size of every open file. */
    @Implements(Os::class)
    object FileSizes {
        @Implementation
        @JvmStatic
        fun fstat(file: FileDescriptor): StructStat {
            val sizeBytes = FileInputStream(file).channel.size()
            return StructStat(0, 0, 0, 0, 0, 0, 0, sizeBytes, 0, 0, 0, 0, 0)
        }
    }

    class SongFiles : ContentProvider() {
        override fun onCreate() = true

        override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
            val id = uri.lastPathSegment!!.toLong()
            opens.merge(id, 1, Int::plus)
            val file = files[id] ?: throw FileNotFoundException("No file with id $id")
            return ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
        }

        override fun getType(uri: Uri) = "audio/mp4"
        override fun query(uri: Uri, projection: Array<String>?, selection: String?, args: Array<String>?, order: String?) = null
        override fun insert(uri: Uri, values: ContentValues?) = null
        override fun delete(uri: Uri, selection: String?, args: Array<String>?) = 0
        override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<String>?) = 0
    }

    private companion object {
        val files = ConcurrentHashMap<Long, File>()
        val opens = ConcurrentHashMap<Long, Int>()
    }
}

/** An MP4 file with 16-bit mono samples as they are ("sowt"). */
private object PlainMp4 {
    private const val SAMPLE_BYTES = 2

    fun silence(seconds: Int, rate: Int): ByteArray {
        val samples = seconds * rate
        val type = box("ftyp", "M4A ".toByteArray(), int(0))
        val soundAt = type.size + movie(samples, rate, 0).size + BOX_HEADER_BYTES
        return type + movie(samples, rate, soundAt) + box("mdat", ByteArray(samples * SAMPLE_BYTES))
    }

    private fun movie(samples: Int, rate: Int, soundAt: Int): ByteArray {
        val description = box(
            "sowt", ByteArray(6), short(1), ByteArray(8), short(1), short(8 * SAMPLE_BYTES), int(0), int(rate shl 16),
        )
        val table = box(
            "stbl",
            box("stsd", int(0), int(1), description),
            box("stts", int(0), int(1), int(samples), int(1)),
            box("stsc", int(0), int(1), int(1), int(samples), int(1)),
            box("stsz", int(0), int(SAMPLE_BYTES), int(samples)),
            box("stco", int(0), int(1), int(soundAt)),
        )
        val media = box(
            "mdia",
            box("mdhd", int(0), int(0), int(0), int(rate), int(samples), int(0)),
            box("hdlr", int(0), int(0), "soun".toByteArray(), ByteArray(13)),
            box("minf", box("smhd", int(0), int(0)), table),
        )
        val track = box("trak", box("tkhd", int(1), int(0), int(0), int(1), int(0), int(samples), ByteArray(60)), media)
        return box("moov", box("mvhd", int(0), int(0), int(0), int(rate), int(samples), ByteArray(80)), track)
    }

    private const val BOX_HEADER_BYTES = 8

    private fun box(name: String, vararg parts: ByteArray): ByteArray {
        val content = parts.fold(ByteArray(0), ByteArray::plus)
        return int(BOX_HEADER_BYTES + content.size) + name.toByteArray() + content
    }

    private fun int(value: Int): ByteArray = ByteBuffer.allocate(4).putInt(value).array()

    private fun short(value: Int): ByteArray = ByteBuffer.allocate(2).putShort(value.toShort()).array()
}
