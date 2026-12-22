package dev.musicplayer.music_player.trim

import android.content.Context
import android.media.MediaFormat
import android.net.Uri
import android.os.Looper
import androidx.media3.inspector.MediaExtractorCompat
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.bridge.TrimProblem
import dev.musicplayer.music_player.songwrite.FakeRescuedSongs
import dev.musicplayer.music_player.songwrite.FakeSongFileStore
import dev.musicplayer.music_player.songwrite.SafeSongWrite
import dev.musicplayer.music_player.songwrite.SongWriteNotes
import dev.musicplayer.music_player.tageditor.CoverPicture
import dev.musicplayer.music_player.tageditor.FileTagSnapshot
import dev.musicplayer.music_player.tageditor.TagWriter
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.CompletableFuture
import java.util.concurrent.TimeUnit
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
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
 * A decoder that stops early in a damaged song makes the trim page show a shorter song. Moving the
 * end then must not cut away the sound after it: [SafeTrim] with the real cutters and made-up tones
 * of 6 s. Only the decoded lengths, Android's MP4 reader and the tags are made up.
 */
@RunWith(RobolectricTestRunner::class)
class UnseenEndTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val context = ApplicationProvider.getApplicationContext<Context>()

    private object NoTags : TagWriter {
        override fun read(file: File) = FileTagSnapshot(emptyMap(), 0, emptyList())

        override fun write(file: File, properties: Map<String, List<String>>, pictures: List<CoverPicture>?) = true
    }

    private fun resource(name: String) = checkNotNull(javaClass.getResourceAsStream(name)).use { it.readBytes() }

    /** By ffmpeg: 1024 samples of encoder delay and some padding, which an edit list hides. */
    private val tone = resource("/trim/tone.m4a")

    /** By Apple's encoder: 2112 samples of delay and some padding, told only by `iTunSMPB`. */
    private val appleTone = resource("/trim/tone-apple.m4a")

    /** The same as HE-AAC: the file counts at 16 kHz, and decoders give 32 kHz. */
    private val heTone = resource("/trim/tone-apple-he.m4a")

    /** [tone] with its table before the sound. */
    private val tableFirst = resource("/trim/tone-table-first.m4a")

    /** Silence at 8 kHz, 16 bits, mono. */
    private val wav = ByteBuffer.allocate(44 + (SONG_MS * 16).toInt()).order(ByteOrder.LITTLE_ENDIAN).apply {
        put("RIFF".toByteArray()).putInt(limit() - 8).put("WAVEfmt ".toByteArray()).putInt(16)
        putShort(1).putShort(1).putInt(8000).putInt(16_000).putShort(2).putShort(16)
        put("data".toByteArray()).putInt(limit() - 44)
    }.array()

    private val fragmented = resource("/playback/fragmented.m4a")
    private val withoutFragmentList = fragmented.copyOf(fragmented.lastPlaceOf("mfra") - BOX_SIZE_BYTES)

    private fun ByteArray.lastPlaceOf(box: String) = String(this, Charsets.ISO_8859_1).lastIndexOf(box)

    private fun ByteArray.withInt(at: Int, value: Int) = copyOf().also { ByteBuffer.wrap(it).putInt(at, value) }

    private class Trimmed(val problem: TrimProblem?, val reason: String?, val isUntouched: Boolean)

    /** Trims [bytes], a song that decodes to [shownMs], the length on the trim page. */
    private fun trim(
        bytes: ByteArray,
        range: TrimRange,
        shownMs: Long,
        extension: String = "m4a",
        declaredMs: Long? = SONG_MS,
    ): Trimmed {
        val folder = temp.newFolder()
        val store = FakeSongFileStore(bytes, ID).apply { displayName = "song.$extension" }
        val notes = SongWriteNotes(File(folder, "notes"))
        val workDir = File(folder, "work")
        val format = MediaFormat().apply {
            setString(MediaFormat.KEY_MIME, MediaFormat.MIMETYPE_AUDIO_AAC)
            declaredMs?.let { setLong(MediaFormat.KEY_DURATION, it * 1000) }
        }
        ShadowMediaExtractor.addTrack(DataSource.toDataSource(notes.originalFile(ID, extension).path), format, ByteArray(0))
        val cutter: SongCutter = when (extension) {
            "m4a" -> Mp4AudioCutter(context, NoTags)
            "wav" -> WavCutter()
            else -> OggCutter()
        }
        // The cut file decodes to all it holds.
        val decoder = DecodedLength { file -> if (file.parentFile == workDir) heldMs(file) else shownMs }
        val procedure = SafeTrim(store, { cutter }, decoder, SafeSongWrite(store, notes, FakeRescuedSongs()), workDir) { Long.MAX_VALUE }
        val trimming = CompletableFuture.supplyAsync { procedure.trim(ID, range, shownMs) }
        val until = System.nanoTime() + TimeUnit.SECONDS.toNanos(MAX_SECONDS)
        // Transformer runs on the main thread, which is this test's own.
        while (!trimming.isDone && System.nanoTime() < until) {
            Thread.sleep(1)
            shadowOf(Looper.getMainLooper()).idleFor(STEP_MS, TimeUnit.MILLISECONDS)
        }
        assertTrue("the trim never ended", trimming.isDone)
        val outcome = trimming.get()
        assertTrue("no work file stays", workDir.listFiles().isNullOrEmpty())
        return Trimmed(outcome.problem, outcome.reason, store.bytes.contentEquals(bytes) && store.overwriteCount == 0)
    }

    private fun heldMs(file: File): Long {
        val extractor = MediaExtractorCompat(context)
        try {
            extractor.setDataSource(Uri.fromFile(file), 0)
            extractor.selectTrack(0)
            val first = extractor.sampleTime
            var last = first
            while (extractor.advance()) last = extractor.sampleTime
            return (last - first) / 1000
        } finally {
            extractor.release()
        }
    }

    private fun assertRefused(trimmed: Trimmed) {
        assertEquals(TrimProblem.VERIFY_FAILED, trimmed.problem)
        assertTrue("the song is as it was", trimmed.isUntouched)
    }

    private fun assertTrimmed(trimmed: Trimmed) {
        assertNull(trimmed.reason, trimmed.problem)
        assertTrue("the song is cut", !trimmed.isUntouched)
    }

    @Test
    fun anM4aWhoseDecoderStopsEarlyKeepsItsEnd() {
        for (song in listOf(tone, appleTone, heTone)) assertRefused(trim(song, movedEnd, STOPPED_AT_MS))
    }

    @Test
    fun anM4aInFragmentsWhoseDecoderStopsEarlyKeepsItsEnd() {
        for (song in listOf(fragmented, withoutFragmentList)) {
            assertRefused(trim(song, movedEnd, STOPPED_AT_MS, declaredMs = null))
        }
    }

    @Test
    fun soundAfterAFrameOfAnImpossibleSizeCounts() {
        // Media3 can't read past such a frame either, but the table shows more frames after it.
        val sizes = tone.lastPlaceOf("stsz") + STSZ_SIZES_OFFSET
        assertRefused(trim(tone.withInt(sizes + 200 * Int.SIZE_BYTES, 1 shl 28), movedEnd, STOPPED_AT_MS))
    }

    @Test
    fun soundAfterADamagedFragmentIsNotCutAway() {
        val lastFragment = fragmented.lastPlaceOf("moof") - BOX_SIZE_BYTES
        for (song in listOf(fragmented, withoutFragmentList)) {
            val trimmed = trim(song.withInt(lastFragment, 3), movedEnd, STOPPED_AT_MS, declaredMs = null)
            assertTrue("refused", trimmed.problem != null)
            assertTrue("the song is as it was", trimmed.isUntouched)
        }
    }

    @Test
    fun ordinaryM4asAreTrimmed() {
        for (song in listOf(tone, appleTone, heTone)) {
            for (range in ordinaryRanges) assertTrimmed(trim(song, range, SONG_MS))
        }
        for (song in listOf(fragmented, withoutFragmentList)) {
            for (range in ordinaryRanges) assertTrimmed(trim(song, range, FRAGMENTED_MS, declaredMs = null))
        }
    }

    @Test
    fun aHeaderLengthThatIsALittleOffDoesNotStopTheTrim() {
        for (declaredMs in listOf(SONG_MS - 400, SONG_MS + 400)) {
            assertTrimmed(trim(tone, TrimRange(1000, 5000), SONG_MS, declaredMs = declaredMs))
        }
    }

    @Test
    fun aMovedStartKeepsTheUnseenEnd() {
        assertTrimmed(trim(tone, TrimRange(1000, null), STOPPED_AT_MS))
    }

    @Test
    fun aCutOffM4aIsTrimmedInWhatIsLeft() {
        // Its table comes first and lists 6 s, but the bytes end after about 3 s.
        assertTrimmed(trim(tableFirst.copyOf(tableFirst.size / 2), TrimRange(500, 2000), CUT_OFF_MS))
    }

    @Test
    fun aWavOrOggWhoseDecoderStopsEarlyKeepsItsEnd() {
        assertRefused(trim(wav, movedEnd, STOPPED_AT_MS, "wav"))
        assertRefused(trim(TestOgg.join(TestOgg.opusPages(300)), movedEnd, STOPPED_AT_MS, "opus"))
        assertRefused(trim(resource("/trim/tone.ogg"), TrimRange(0, 1500), 2000, "ogg"))
    }

    private companion object {
        const val ID = 42L
        const val SONG_MS = 6000L
        const val FRAGMENTED_MS = 6083L

        /** Where the made-up decoder gives up, and so the length on the trim page. */
        const val STOPPED_AT_MS = 3000L
        const val CUT_OFF_MS = 2800L
        val movedEnd = TrimRange(0, 2500)
        val ordinaryRanges = listOf(TrimRange(1000, 5000), TrimRange(0, 5900), TrimRange(2000, null))
        const val BOX_SIZE_BYTES = 4

        /** After the box's name: version and flags, the size all frames share (0), their number. */
        const val STSZ_SIZES_OFFSET = 16
        const val STEP_MS = 10L
        const val MAX_SECONDS = 30L
    }
}
