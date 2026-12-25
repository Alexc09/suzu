package dev.musicplayer.music_player.songfile

import android.net.Uri
import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.sound.EffectTargets
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongFilePlannerTest {
    private val songUri = Uri.parse("content://media/external/audio/media/7")
    private val card = Uri.parse("content://com.android.externalstorage.documents/tree/1234-5678%3AMusic")
    private val plain = SongFileSound(EffectTargets.OFF, PlaybackParameters.DEFAULT, bpm = null)
    private var header = SongHeader("mp3", "audio/mpeg", 44_100, 2, lengthUs = 200_000_000)
    private var songBytes = 5_000_000L
    private var freeBytes = 100_000_000_000L
    private var isClosed = false

    private val song = object : OpenSong {
        override fun stamp() = SongStamp(songBytes, 0)
        override fun header() = this@SongFilePlannerTest.header
        override fun decode(bits: SampleBits, isCancelled: () -> Boolean, onLength: (DeclaredLength?) -> Unit, onPiece: (SoundPiece) -> Unit) =
            error("A plan must not decode")
        override fun tags() = error("A plan needs no tags")
        override fun close() {
            isClosed = true
        }
    }
    private var open: () -> OpenSong = { song }

    private fun plan(sound: SongFileSound = plain, treeUri: Uri? = null): SongFilePlan {
        val room = SongFileRoom(File("/private/song-file"), { freeBytes }, { "/dev/x /mnt/media_rw/1234-5678 vfat rw" })
        return SongFilePlanner({ open() }, room::check, MadeUpCodecs(), sdkInt = 34).plan(songUri, treeUri, sound)
    }

    @Test
    fun `an mp3 has 320 kbps for its new length`() {
        assertEquals(
            SongFilePlan(SongFileKind.MP3, 320, 200_000, 8_000_000, 2 * 8_000_000 + SongFileRoom.SPARE_BYTES, freeBytes, null),
            plan(),
        )
        val fast = plan(plain.copy(playback = PlaybackParameters(1.25f, 1f)))
        assertEquals(160_000L, fast.lengthMs)
        assertEquals(6_400_000L, fast.bytes)
        assertTrue(isClosed)
    }

    @Test
    fun `echoes count with their longest time`() {
        assertEquals(210_000L, plan(plain.copy(targets = EffectTargets(reverb = 0.5f))).lengthMs)
    }

    @Test
    fun `a wav has the exact size, also with two channels made of one`() {
        header = SongHeader("wav", "audio/raw", 48_000, 1, lengthUs = 10_000_000)
        assertEquals(44L + 480_000 * 2, plan().bytes)
        assertEquals(44L + 480_000 * 4, plan(plain.copy(targets = EffectTargets(eightD = 1f))).bytes)
    }

    @Test
    fun `a wav of more than 16 bits stays at 24, and is too large sooner`() {
        header = SongHeader("wav", "audio/raw", 48_000, 2, lengthUs = 10_000_000, realBits = 32)
        assertEquals(44L + 480_000 * 6, plan().bytes)
        // 48 kHz stereo: 4 GB are 14913 s with 24 bits and 22369 s with 16.
        header = header.copy(lengthUs = 15_000_000_000)
        assertEquals(SongFileProblem.TOO_LARGE, plan().problem)
        header = header.copy(realBits = 16)
        assertNull(plan().problem)
    }

    @Test
    fun `a flac is guessed from the song's own size`() {
        header = header.copy(type = "flac")
        songBytes = 20_000_000
        assertEquals(40_000_000L, plan(plain.copy(playback = PlaybackParameters(0.5f, 1f))).bytes)
    }

    @Test
    fun `a wav over 4 GB is too large`() {
        // 44.1 kHz stereo: 4 GB are 24347.9 s.
        header = SongHeader("wav", "audio/raw", 44_100, 2, lengthUs = 24_347_000_000)
        assertNull(plan().problem)
        header = header.copy(lengthUs = 24_349_000_000)
        assertEquals(SongFileProblem.TOO_LARGE, plan().problem)
        header = header.copy(lengthUs = 13_000_000_000)
        assertEquals(SongFileProblem.TOO_LARGE, plan(plain.copy(playback = PlaybackParameters(0.5f, 1f))).problem)
    }

    @Test
    fun `an m4a has 256 kbps, and 128 with one channel`() {
        header = SongHeader("m4a", "audio/mp4a-latm", 44_100, 2, lengthUs = 200_000_000)
        assertEquals(256 to 6_400_000L, plan().run { kbps to bytes })
        header = header.copy(channels = 1)
        assertEquals(128 to 3_200_000L, plan().run { kbps to bytes })
        val in8D = plain.copy(targets = EffectTargets(eightD = 1f))
        assertEquals(256, plan(in8D).kbps)
        header = header.copy(lengthUs = null)
        assertEquals("without a length", 128 to null, plan().run { kbps to bytes })
        assertEquals("without a length", 256 to null, plan(in8D).run { kbps to bytes })
    }

    @Test
    fun `an m4a of more than three hours at 48 kHz is too large, by the new file's length and rate`() {
        val threeHoursUs = 3L * 3_600_000_000
        for (rate in listOf(48_000, 96_000, 24_000)) {
            header = SongHeader("m4a", "audio/mp4a-latm", rate, 2, lengthUs = threeHoursUs)
            assertNull("$rate", plan().problem)
            header = header.copy(lengthUs = threeHoursUs + 1_000)
            assertEquals("$rate", SongFileProblem.TOO_LARGE, plan().problem)
        }
        header = header.copy(sampleRateHz = 44_100)
        assertNull("44.1 kHz has fewer frames", plan().problem)
        header = header.copy(lengthUs = threeHoursUs / 2 + 1_000, sampleRateHz = 48_000)
        assertEquals(SongFileProblem.TOO_LARGE, plan(plain.copy(playback = PlaybackParameters(0.5f, 1f))).problem)
        for (other in listOf("mp3", "flac", "wav")) {
            header = SongHeader(other, "", 48_000, 2, lengthUs = threeHoursUs + 1_000)
            assertNull(other, plan().problem)
        }
    }

    @Test
    fun `an ogg song is planned as an opus of 192 kbps, 96 with one channel, and is never too long`() {
        header = SongHeader("ogg", "audio/vorbis", 44_100, 2, lengthUs = 200_000_000)
        assertEquals(Triple(SongFileKind.OPUS, 192, 4_800_000L), plan().run { Triple(kind, kbps, bytes) })
        header = header.copy(channels = 1)
        assertEquals(96 to 2_400_000L, plan().run { kbps to bytes })
        assertEquals(192, plan(plain.copy(targets = EffectTargets(eightD = 1f))).kbps)
        header = header.copy(lengthUs = 10L * 3_600_000_000)
        assertNull(plan().problem)
    }

    @Test
    fun `an m4a that says mono needs the room of a stereo one, as its decoder may give two channels`() {
        header = SongHeader("m4a", "audio/mp4a-latm", 44_100, 1, lengthUs = 200_000_000)
        val stereoRoom = 2 * 6_400_000L + SongFileRoom.SPARE_BYTES
        freeBytes = stereoRoom
        assertEquals(SongFilePlan(SongFileKind.M4A, 128, 200_000, 3_200_000, stereoRoom, freeBytes, null), plan())
        freeBytes = stereoRoom - 1
        assertEquals(SongFileProblem.NO_SPACE, plan().problem)
    }

    @Test
    fun `an alac is planned as a flac`() {
        header = header.copy(type = "m4a", trackMimeType = "audio/alac")
        songBytes = 20_000_000
        val plan = plan()
        assertEquals(SongFileKind.FLAC, plan.kind)
        assertNull(plan.kbps)
        assertEquals(20_000_000L, plan.bytes)
    }

    @Test
    fun `the room and the card are asked`() {
        freeBytes = 2 * 8_000_000 + SongFileRoom.SPARE_BYTES - 1
        assertEquals(SongFileProblem.NO_SPACE, plan().problem)
        freeBytes = 100_000_000_000
        // 30 hours of 320 kbps are 4.32 GB: more than FAT holds, though an MP3 itself has no limit.
        header = header.copy(lengthUs = 30L * 3_600_000_000)
        assertNull(plan().problem)
        assertEquals(SongFileProblem.TOO_LARGE, plan(treeUri = card).problem)
    }

    @Test
    fun `a song without a length is planned without numbers for it`() {
        header = header.copy(lengthUs = null)
        assertEquals(SongFilePlan(SongFileKind.MP3, 320, null, null, 2 * songBytes + SongFileRoom.SPARE_BYTES, freeBytes, null), plan())
    }

    @Test
    fun `an unreadable song and one that can't be saved`() {
        for (error in listOf(FileNotFoundException(), SecurityException(), IOException(), IllegalArgumentException())) {
            open = { throw error }
            assertEquals(SongFilePlan(problem = SongFileProblem.SONG_UNREADABLE), plan())
        }
        open = { song }
        header = header.copy(type = "")
        assertEquals(SongFilePlan(problem = SongFileProblem.NOT_SUPPORTED), plan())
    }
}
