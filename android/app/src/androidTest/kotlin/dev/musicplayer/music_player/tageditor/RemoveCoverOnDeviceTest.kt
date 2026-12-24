package dev.musicplayer.music_player.tageditor

import android.media.MediaExtractor
import android.media.MediaFormat
import android.os.ParcelFileDescriptor
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.kyant.taglib.TagLib
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * New covers and "Remove cover" on a real phone: TagLib writes the file, then Android's own media reader must
 * still find the audio. The made-up test songs (androidTest/assets) are 2-second tones made with
 * ffmpeg; all but the Opus one carry a 64x64 cover.
 */
@RunWith(AndroidJUnit4::class)
class RemoveCoverOnDeviceTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val workDir = File(instrumentation.targetContext.cacheDir, "remove-cover-test").apply { mkdirs() }
    private val writer = TagLibTagWriter()

    @Test fun m4aKeepsItsAudioTrack() = removesCoverAndKeepsAudio("m4a")

    @Test fun mp3KeepsItsAudioTrack() = removesCoverAndKeepsAudio("mp3")

    @Test fun flacKeepsItsAudioTrack() = removesCoverAndKeepsAudio("flac")

    @Test fun opusKeepsItsAudioTrack() = removesCoverAndKeepsAudio("opus")

    @Test fun m4aCoverCanBeAddedAgainAfterRemoving() {
        val song = copyAsset("made-up-tone.m4a")
        val before = readTags(song)
        assertTrue(writer.write(song, before.properties, emptyList()))
        assertTrue(writer.write(song, before.properties, listOf(cover())))
        assertEquals(1, writer.read(song)!!.pictureCount)
        assertHasAudioOfLength(song, TONE_LENGTH_MS)
    }

    @Test fun m4aCoverPassesTheReadBackCheck() = newCoversPassTheReadBackCheck("m4a")

    @Test fun mp3CoverPassesTheReadBackCheck() = newCoversPassTheReadBackCheck("mp3")

    @Test fun flacCoverPassesTheReadBackCheck() = newCoversPassTheReadBackCheck("flac")

    @Test fun opusCoverPassesTheReadBackCheck() = newCoversPassTheReadBackCheck("opus")

    /** A new cover, one of a kind that an M4A has no name for, and the old pictures back (Undo). */
    private fun newCoversPassTheReadBackCheck(extension: String) {
        val song = copyAsset("made-up-tone.$extension")
        val old = readTags(song)
        val unnamedInM4a = CoverPicture(byteArrayOf(1, 2, 3, 0, -1), "image/webp")
        for (pictures in listOf(listOf(cover()), listOf(unnamedInM4a), old.pictures)) {
            val before = readTags(song)
            assertTrue(writer.write(song, before.properties, pictures))
            assertTrue(TagFileRules.readsBackAsExpected(song.name, TagsBeforeWrite(before), readTags(song), emptyMap(), pictures))
            assertHasAudioOfLength(song, TONE_LENGTH_MS)
        }
        val before = readTags(song)
        val edits = mapOf("TITLE" to listOf("Only the title changes"))
        assertTrue(writer.write(song, TagFileRules.merged(before.properties, edits), null))
        assertTrue(TagFileRules.readsBackAsExpected(song.name, TagsBeforeWrite(before), readTags(song), edits))
    }

    /** Three saves: TagLib alone adds the first comment again at each. */
    @Test fun mp3CommentsStayAsTheyAreAtEverySave() {
        for (comments in listOf(listOf("one"), listOf("one", "two"), listOf("one", "two", "one"), listOf("one", "two", "three", "four"))) {
            val song = copyAsset("made-up-tone.mp3")
            assertTrue(writer.write(song, readTags(song).properties + ("COMMENT" to comments), null))
            repeat(3) {
                assertEquals(comments, readTags(song).properties["COMMENT"])
                assertTrue(writer.write(song, readTags(song).properties, null))
            }
            assertEquals(comments, readTags(song).properties["COMMENT"])
        }
    }

    /** What TagLib alone does: the damage the post-write check must catch. */
    @Test fun theAndroidCheckCatchesAnM4aWithAnEmptyCoverBox() {
        val song = copyAsset("made-up-tone.m4a")
        assertHasAudioOfLength(song, TONE_LENGTH_MS)
        ParcelFileDescriptor.open(song, ParcelFileDescriptor.MODE_READ_WRITE).use { pfd ->
            assertTrue(TagLib.savePictures(pfd.dup().detachFd(), emptyArray()))
        }
        assertNull(MediaExtractorAudioReader().audioTrackLengthMs(song))
    }

    private fun removesCoverAndKeepsAudio(extension: String) {
        val song = copyAsset("made-up-tone.$extension")
        val before = readTags(song)
        if (before.pictureCount == 0) assertTrue(writer.write(song, before.properties, listOf(cover())))
        assertEquals(1, writer.read(song)!!.pictureCount)

        assertTrue(writer.write(song, before.properties, emptyList()))

        val after = readTags(song)
        assertEquals(0, after.pictureCount)
        assertEquals(before.properties["TITLE"], after.properties["TITLE"])
        assertHasAudioOfLength(song, TONE_LENGTH_MS)
    }

    private fun assertHasAudioOfLength(song: File, expectedMs: Long) {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(song.path)
            val audio = (0 until extractor.trackCount).map(extractor::getTrackFormat)
                .firstOrNull { it.getString(MediaFormat.KEY_MIME).orEmpty().startsWith("audio/") }
            assertNotNull("Android's reader found no audio track in ${song.name}", audio)
            val lengthMs = audio!!.getLong(MediaFormat.KEY_DURATION) / 1000
            assertTrue("${song.name} is $lengthMs ms", kotlin.math.abs(lengthMs - expectedMs) < LENGTH_TOLERANCE_MS)
        } finally {
            extractor.release()
        }
    }

    private fun copyAsset(name: String): File {
        val target = File(workDir, name)
        instrumentation.context.assets.open(name).use { input -> target.outputStream().use(input::copyTo) }
        return target
    }

    private fun cover() = CoverPicture(
        instrumentation.context.assets.open("made-up-cover.png").use { it.readBytes() },
        "image/png",
    )

    private fun readTags(song: File): FileTagSnapshot =
        writer.read(song) ?: throw AssertionError("TagLib could not read ${song.name}")

    private companion object {
        const val TONE_LENGTH_MS = 2000L
        const val LENGTH_TOLERANCE_MS = 150L
    }
}
