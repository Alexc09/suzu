package dev.musicplayer.music_player.trim

import android.content.Context
import android.media.MediaFormat
import android.net.Uri
import android.os.Looper
import androidx.media3.inspector.MediaExtractorCompat
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.tageditor.CoverPicture
import dev.musicplayer.music_player.tageditor.FileTagSnapshot
import dev.musicplayer.music_player.tageditor.TagWriter
import java.io.File
import java.nio.ByteBuffer
import java.util.concurrent.CompletableFuture
import java.util.concurrent.ExecutionException
import java.util.concurrent.TimeUnit
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.shadows.ShadowMediaExtractor
import org.robolectric.shadows.util.DataSource

/**
 * Media3's own cut of an M4A in fragments (a made-up tone of 131 AAC frames), whose length Android
 * does not give. Only Android's reader is made up here, and the tags are not written.
 */
@RunWith(RobolectricTestRunner::class)
class FragmentedMp4CutTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val context = ApplicationProvider.getApplicationContext<Context>()

    private object NoTags : TagWriter {
        override fun read(file: File) = FileTagSnapshot(emptyMap(), 0, emptyList())

        override fun write(file: File, properties: Map<String, List<String>>, pictures: List<CoverPicture>?) = true
    }

    private val wholeFile: ByteArray =
        checkNotNull(javaClass.getResourceAsStream("/playback/fragmented.m4a")).use { it.readBytes() }

    /** As ffmpeg writes it with `+skip_trailer`: then Media3 can't seek in it. */
    private val withoutFragmentList =
        wholeFile.copyOf(String(wholeFile, Charsets.ISO_8859_1).lastIndexOf("mfra") - BOX_SIZE_BYTES)

    private fun song(bytes: ByteArray, mime: String = MediaFormat.MIMETYPE_AUDIO_AAC, declaredUs: Long? = null): File {
        val file = File(temp.newFolder(), "song.m4a").apply { writeBytes(bytes) }
        val format = MediaFormat().apply {
            setString(MediaFormat.KEY_MIME, mime)
            declaredUs?.let { setLong(MediaFormat.KEY_DURATION, it) }
        }
        ShadowMediaExtractor.addTrack(DataSource.toDataSource(file.path), format, ByteArray(0))
        return file
    }

    /** Transformer runs on the main thread, which is this test's own. */
    private fun cut(source: File, range: TrimRange, songMs: Long? = SONG_MS): Pair<CutLength, File> {
        val target = File(temp.newFolder(), "cut.m4a")
        val cut = CompletableFuture.supplyAsync { Mp4AudioCutter(context, NoTags).cut(source, target, range) { songMs } }
        val until = System.nanoTime() + TimeUnit.SECONDS.toNanos(MAX_SECONDS)
        while (!cut.isDone && System.nanoTime() < until) {
            Thread.sleep(1)
            shadowOf(Looper.getMainLooper()).idleFor(STEP_MS, TimeUnit.MILLISECONDS)
        }
        assertTrue("the cut never ended", cut.isDone)
        try {
            return cut.get() to target
        } catch (e: ExecutionException) {
            throw checkNotNull(e.cause)
        }
    }

    private fun framesOf(file: File): List<List<Byte>> {
        val extractor = MediaExtractorCompat(context)
        try {
            extractor.setDataSource(Uri.fromFile(file), 0)
            extractor.selectTrack(0)
            val buffer = ByteBuffer.allocate(MAX_FRAME_BYTES)
            return buildList {
                while (true) {
                    buffer.clear()
                    val size = extractor.readSampleData(buffer, 0)
                    if (size < 0) break
                    add(buffer.array().take(size))
                    extractor.advance()
                }
            }
        } finally {
            extractor.release()
        }
    }

    /** The number of frames in the table of a plain MP4 (`stsz`). */
    private fun storedFrames(file: File): Int {
        val bytes = file.readBytes()
        return ByteBuffer.wrap(bytes).getInt(String(bytes, Charsets.ISO_8859_1).lastIndexOf("stsz") + STSZ_COUNT_OFFSET)
    }

    private fun assertKeeps(range: TrimRange, bytes: ByteArray) {
        val source = song(bytes)
        val frames = framesOf(source)
        assertEquals(FRAMES, frames.size)
        val (length, target) = cut(source, range)
        assertEquals((range.endMs ?: SONG_MS) - range.startMs, length.durationMs)
        val kept = framesOf(target)
        val first = frames.indexOf(kept.first())
        assertEquals(range.startMs.toDouble(), first * FRAME_MS, FRAME_MS)
        assertEquals((range.endMs ?: SONG_MS).toDouble(), (first + kept.size) * FRAME_MS, 2 * FRAME_MS)
        assertEquals(frames.subList(first, first + kept.size), kept)
        // Media3's reader skips frames that the file only hides, and other players would play them.
        assertEquals("nothing else is in the file", kept.size, storedFrames(target))
        assertEquals("no copy stays", listOf(target.name), target.parentFile!!.list()!!.toList())
    }

    @Test
    fun keepsTheChosenPart() {
        assertKeeps(TrimRange(2000, 5000), wholeFile)
        assertKeeps(TrimRange(3000, null), wholeFile)
        assertKeeps(TrimRange(0, 4000), wholeFile)
    }

    @Test
    fun keepsTheChosenPartWithoutTheListOfFragments() {
        assertKeeps(TrimRange(2000, 5000), withoutFragmentList)
        assertKeeps(TrimRange(3000, null), withoutFragmentList)
        assertKeeps(TrimRange(0, 4000), withoutFragmentList)
    }

    @Test
    fun aLengthOfZeroIsNotKnownEither() {
        assertEquals(2000, cut(song(wholeFile, declaredUs = 0), TrimRange(1000, 3000)).first.durationMs)
    }

    @Test
    fun saysWhyItCutsNothing() {
        val other = assertThrows(TrimCutException::class.java) { cut(song(wholeFile, "audio/alac"), TrimRange(1000, null)) }
        assertEquals("Not one AAC track", other.message)
    }

    @Test
    fun aSongThatNobodyCanMeasureIsNotCut() {
        val unknown = assertThrows(TrimCutException::class.java) { cut(song(wholeFile), TrimRange(1000, null), songMs = null) }
        assertEquals("The song's length is not known", unknown.message)
        assertThrows(TrimTooShortException::class.java) { cut(song(wholeFile), TrimRange(SONG_MS - 500, null)) }
    }

    private companion object {
        const val FRAMES = 131
        const val FRAME_MS = 1024 * 1000.0 / 22_050
        const val SONG_MS = 6083L
        const val BOX_SIZE_BYTES = 4

        /** After the box's name: version and flags, then the size that all frames share (0: a table). */
        const val STSZ_COUNT_OFFSET = 12
        const val MAX_FRAME_BYTES = 8192
        const val STEP_MS = 10L
        const val MAX_SECONDS = 30L
    }
}
