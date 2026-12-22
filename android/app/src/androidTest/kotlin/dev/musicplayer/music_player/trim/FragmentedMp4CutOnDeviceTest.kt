package dev.musicplayer.music_player.trim

import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.songwrite.SafeSongWrite
import dev.musicplayer.music_player.songwrite.SongWriteNotes
import dev.musicplayer.music_player.tageditor.SongFileInfo
import dev.musicplayer.music_player.tageditor.SongFileStore
import dev.musicplayer.music_player.tageditor.TagLibTagWriter
import java.io.File
import java.io.InputStream
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Trims an M4A in fragments, in which Android finds no length, with the phone's own media reader and
 * decoder, Media3 and TagLib. The song is a made-up 12 s tone that rises from 200 Hz by 150 Hz each
 * second (ffmpeg, `-movflags frag_keyframe+empty_moov`, once with `+skip_trailer`), so its pitch
 * tells the place in the song.
 */
@RunWith(AndroidJUnit4::class)
class FragmentedMp4CutOnDeviceTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext
    private val dir = File(context.cacheDir, "fragmented-cut-test").apply { mkdirs() }
    private val song = File(dir, "song.m4a")
    private val workDir = File(dir, "work")
    private val decoder = AudioDecoder(context)
    private val audio = DecoderTrimAudio(decoder, PartDecoder(context))
    private val tags = TagLibTagWriter()

    @After
    fun tearDown() {
        dir.listFiles()?.forEach { file ->
            file.listFiles()?.forEach { it.delete() }
            file.delete()
        }
        dir.delete()
    }

    @Test fun startAndEndOfAFileWithAListOfFragments() = keeps(WITH_LIST, TrimRange(3000, 9000))

    @Test fun startOfAFileWithAListOfFragments() = keeps(WITH_LIST, TrimRange(3000, null))

    @Test fun startAndEndOfAFileWithoutAListOfFragments() = keeps(WITHOUT_LIST, TrimRange(3000, 9000))

    @Test fun startOfAFileWithoutAListOfFragments() = keeps(WITHOUT_LIST, TrimRange(3000, null))

    @Test fun endOfAFileWithoutAListOfFragments() = keeps(WITHOUT_LIST, TrimRange(0, 9000))

    private fun keeps(asset: String, range: TrimRange) {
        instrumentation.context.assets.open(asset).use { bytes -> song.outputStream().use { bytes.copyTo(it) } }
        val oldBytes = song.readBytes()
        val oldTags = tags.read(song)!!.properties
        assertEquals("Android finds no length", 0L, declaredMs())
        val shownMs = audio.waveform(Uri.fromFile(song)).durationMs
        assertEquals(SONG_MS, shownMs.toDouble(), LENGTH_TOLERANCE_MS)

        // A song that is longer than the page showed stays as it is.
        assertTrue(trim(range, shownMs = shownMs - 2000).problem != null)
        assertArrayEquals(oldBytes, song.readBytes())

        val outcome = trim(range, shownMs)
        assertEquals("${outcome.problem} ${outcome.reason}", null, outcome.problem)
        val keptMs = ((range.endMs ?: shownMs) - range.startMs).toDouble()
        assertEquals(keptMs, outcome.durationMs.toDouble(), LENGTH_TOLERANCE_MS)
        assertEquals("Android finds the new length", keptMs, declaredMs().toDouble(), LENGTH_TOLERANCE_MS)
        assertEquals(oldTags, tags.read(song)!!.properties)
        assertTrue("no work file stays", workDir.listFiles().isNullOrEmpty())
        assertPitchFrom(range.startMs / MS_PER_SECOND, keptMs / MS_PER_SECOND)
    }

    private fun trim(range: TrimRange, shownMs: Long): SafeTrim.Outcome {
        val songWrite = SafeSongWrite(OneSong(), SongWriteNotes(File(dir, "notes")), { _, _, _ -> null })
        return SafeTrim(OneSong(), { Mp4AudioCutter(context, tags) }, audio, songWrite, workDir) { Long.MAX_VALUE }
            .trim(ID, range, shownMs)
    }

    private fun declaredMs(): Long {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(song.path)
            val format = extractor.getTrackFormat(0)
            return if (format.containsKey(MediaFormat.KEY_DURATION)) format.getLong(MediaFormat.KEY_DURATION) / 1000 else 0
        } finally {
            extractor.release()
        }
    }

    /** The song's sound starts with the old one's from [startSeconds] on, and rises as it did to its end. */
    private fun assertPitchFrom(startSeconds: Double, keptSeconds: Double) {
        val samples = ArrayList<Float>()
        val rate = decoder.decode(
            Uri.fromFile(song),
            onFormat = {},
            onMono = { chunk, count -> for (i in 0 until count) samples += chunk[i] },
        )
        for (at in listOf(SETTLED_SECONDS, keptSeconds / 2, keptSeconds - SETTLED_SECONDS - WINDOW_SECONDS)) {
            val from = (at * rate).toInt()
            val window = samples.subList(from, from + (WINDOW_SECONDS * rate).toInt())
            val rises = window.zipWithNext().count { (a, b) -> a < 0 && b >= 0 }
            val place = startSeconds + at + WINDOW_SECONDS / 2
            assertEquals("pitch at $at s", START_HZ + HZ_PER_SECOND * place, rises / WINDOW_SECONDS, PITCH_TOLERANCE_HZ)
        }
    }

    private inner class OneSong : SongFileStore {
        private val info get() = SongFileInfo(ID, song.name, song.path, song.length())

        override fun find(mediaStoreId: Long) = info

        override fun findByPath(dataPath: String) = info

        override fun isStorageWritable(song: SongFileInfo) = true

        override fun open(song: SongFileInfo): InputStream = this@FragmentedMp4CutOnDeviceTest.song.inputStream()

        override fun checkWritable(song: SongFileInfo) = Unit

        override fun overwrite(song: SongFileInfo, source: File) {
            source.copyTo(this@FragmentedMp4CutOnDeviceTest.song, overwrite = true)
        }
    }

    private companion object {
        const val WITH_LIST = "made-up-sweep-fragments.m4a"
        const val WITHOUT_LIST = "made-up-sweep-fragments-without-list.m4a"
        const val ID = 1L
        const val SONG_MS = 12_000.0
        const val MS_PER_SECOND = 1000.0
        const val LENGTH_TOLERANCE_MS = 100.0
        const val START_HZ = 200.0
        const val HZ_PER_SECOND = 150.0
        const val SETTLED_SECONDS = 0.2
        const val WINDOW_SECONDS = 0.5

        /** 0.1 s of the rise, and one wave more or less in the window. */
        const val PITCH_TOLERANCE_HZ = 17.0
    }
}
