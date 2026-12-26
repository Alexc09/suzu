package dev.musicplayer.music_player.songfile

import android.content.Context
import android.net.Uri
import android.os.Looper
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.Metadata
import androidx.media3.datasource.DataSpec
import androidx.media3.datasource.FileDataSource
import androidx.media3.exoplayer.source.BundledExtractorsAdapter
import androidx.media3.extractor.DefaultExtractorsFactory
import androidx.media3.extractor.DiscardingTrackOutput
import androidx.media3.extractor.Extractor
import androidx.media3.extractor.ExtractorOutput
import androidx.media3.extractor.ExtractorsFactory
import androidx.media3.extractor.ForwardingTrackOutput
import androidx.media3.extractor.PositionHolder
import androidx.media3.extractor.SeekMap
import androidx.media3.extractor.TrackOutput
import androidx.media3.extractor.metadata.id3.ChapterFrame
import androidx.media3.extractor.metadata.id3.ChapterTocFrame
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.lyrics.EmbeddedLyrics
import dev.musicplayer.music_player.lyrics.Media3EmbeddedLyricsReader
import dev.musicplayer.music_player.sound.Media3ReplayGainReader
import dev.musicplayer.music_player.trim.TestMp3
import dev.musicplayer.music_player.trim.TrimPreview
import java.io.File
import java.io.IOException
import java.time.Duration
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.shadows.ShadowSystemClock

@RunWith(RobolectricTestRunner::class)
class SafeExtractorsTest {
    @get:Rule
    val folder = TemporaryFolder()
    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val lyricsReader = Media3EmbeddedLyricsReader(context)
    private val gainReader = Media3ReplayGainReader(context)

    /** What would have ended the app: errors that a thread of Media3 did not catch. */
    private val crashes = CopyOnWriteArrayList<Throwable>()
    private val oldHandler = Thread.getDefaultUncaughtExceptionHandler()

    @Before
    fun setUp() = Thread.setDefaultUncaughtExceptionHandler { _, error -> crashes += error }

    @After
    fun tearDown() = Thread.setDefaultUncaughtExceptionHandler(oldHandler)

    @Test
    fun `a player can't play chapters inside each other without end, and nothing crashes`() {
        val hasEnded = AtomicBoolean()
        val preview = TrimPreview(context, object : TrimPreview.Listener {
            override fun onPlaying(isPlaying: Boolean, positionMs: Long) = Unit

            override fun onEnded() = hasEnded.set(true)
        })
        preview.start(uriOf(ChapterMp3.nested()), 0, 1_000)
        val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(15)
        while (!hasEnded.get() && crashes.isEmpty() && System.nanoTime() < endAt) {
            shadowOf(Looper.getMainLooper()).idleFor(5, TimeUnit.MILLISECONDS)
            Thread.sleep(5)
        }
        assertNoCrash()
        assertTrue(hasEnded.get())
        preview.release()
    }

    @Test
    fun `such a file has no lyrics and no gain`() {
        val song = uriOf(ChapterMp3.nested())
        whileTheClockRuns {
            assertEquals(EmbeddedLyrics.NONE, runBlocking { lyricsReader.read(song) })
            assertNoCrash()
            assertThrows(IOException::class.java) { runBlocking { gainReader.trackGainDb(song) } }
        }
        assertNoCrash()
    }

    @Test
    fun `an audiobook keeps its lyrics and its gain`() {
        val song = uriOf(audiobook())
        assertEquals("made up words", runBlocking { lyricsReader.read(song) }.text)
        assertEquals(-7.32, runBlocking { gainReader.trackGainDb(song) }!!, 0.0)
    }

    @Test
    fun `only the chapters are taken out of the tags`() {
        val asMedia3 = entriesOf(read(audiobook(), DefaultExtractorsFactory()).audio)
        val chapters = asMedia3.filter { it is ChapterFrame || it is ChapterTocFrame }
        assertEquals(4, chapters.size)
        assertEquals(asMedia3 - chapters.toSet(), entriesOf(read(audiobook(), SafeExtractors()).audio))
    }

    @Test
    fun `the silence to skip for gapless playback stays the same`() {
        val song = audiobook(TestMp3.infoFrame(audioFrames = 50))
        val asMedia3 = read(song, DefaultExtractorsFactory()).audio
        val safe = read(song, SafeExtractors()).audio
        assertTrue("the song says how much", asMedia3.encoderDelay > TestMp3.ENCODER_DELAY)
        assertEquals(asMedia3.encoderDelay, safe.encoderDelay)
        assertEquals(asMedia3.encoderPadding, safe.encoderPadding)
    }

    @Test
    fun `an AAC file's tag does not reach the player as a track`() {
        val song = ChapterMp3.honestTag() + aacFrames(50)
        assertEquals(setOf(C.TRACK_TYPE_AUDIO, C.TRACK_TYPE_METADATA), read(song, DefaultExtractorsFactory()).formats.keys)
        assertEquals(setOf(C.TRACK_TYPE_AUDIO), read(song, SafeExtractors()).formats.keys)
    }

    private fun audiobook(start: ByteArray = ByteArray(0)) = ChapterMp3.honestTag(
        ChapterMp3.frame("USLT", "\u0000eng\u0000made up words".toByteArray()),
        ChapterMp3.frame("TXXX", "\u0000replaygain_track_gain\u0000-7.32 dB".toByteArray()),
    ) + start + TestMp3.frames(50)

    /** AAC-LC, 44.1 kHz, stereo, with ADTS headers. */
    private fun aacFrames(count: Int): ByteArray {
        val size = 200
        val header = intArrayOf(0xFF, 0xF1, 0x50, 0x80 or (size shr 11), (size shr 3) and 0xFF, ((size and 7) shl 5) or 0x1F, 0xFC)
        val frame = ByteArray(size) { if (it < header.size) header[it].toByte() else 0 }
        return ByteArray(size * count) { frame[it % size] }
    }

    private fun uriOf(bytes: ByteArray): Uri = Uri.fromFile(fileOf(bytes))

    private fun fileOf(bytes: ByteArray): File = folder.newFile().apply { writeBytes(bytes) }

    private fun assertNoCrash() = assertEquals(emptyList<String>(), crashes.map { it.javaClass.name })

    private fun entriesOf(format: Format): List<Metadata.Entry> = format.metadata!!.let { List(it.length(), it::get) }

    private fun read(bytes: ByteArray, factory: ExtractorsFactory): FoundTracks {
        val file = fileOf(bytes)
        val uri = Uri.fromFile(file)
        val found = FoundTracks()
        val source = FileDataSource()
        val reader = BundledExtractorsAdapter(factory)
        source.open(DataSpec(uri))
        reader.init(source, uri, emptyMap(), 0, file.length(), found)
        while (reader.read(PositionHolder()) == Extractor.RESULT_CONTINUE) Unit
        reader.release()
        source.close()
        return found
    }

    /** The formats that the player gets, by the type of their track. */
    private class FoundTracks : ExtractorOutput {
        val formats = mutableMapOf<Int, Format>()
        val audio get() = formats.getValue(C.TRACK_TYPE_AUDIO)

        override fun track(id: Int, type: Int): TrackOutput = object : ForwardingTrackOutput(DiscardingTrackOutput()) {
            override fun format(format: Format) {
                formats[type] = format
            }
        }

        override fun endTracks() = Unit

        override fun seekMap(seekMap: SeekMap) = Unit
    }

    /** Media3 looks for a failure in a delayed message, and Robolectric's clock stands still. */
    private fun whileTheClockRuns(test: () -> Unit) {
        val isDone = AtomicBoolean()
        val clock = thread {
            while (!isDone.get()) {
                ShadowSystemClock.advanceBy(Duration.ofMillis(100))
                Thread.sleep(1)
            }
        }
        try {
            test()
        } finally {
            isDone.set(true)
            clock.join()
        }
    }
}
