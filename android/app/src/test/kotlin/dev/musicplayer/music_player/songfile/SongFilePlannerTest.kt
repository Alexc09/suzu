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
    private var header = SongHeader("mp3", 44_100, 2, lengthUs = 200_000_000)
    private var songBytes = 5_000_000L
    private var freeBytes = 100_000_000_000L
    private var isClosed = false

    private val song = object : OpenSong {
        override fun stamp() = SongStamp(songBytes, 0)
        override fun header() = this@SongFilePlannerTest.header
        override fun decode(isCancelled: () -> Boolean, onLength: (DeclaredLength?) -> Unit, onPiece: (SoundPiece) -> Unit) =
            error("A plan must not decode")
        override fun tags() = error("A plan needs no tags")
        override fun close() {
            isClosed = true
        }
    }
    private var open: () -> OpenSong = { song }

    private fun plan(sound: SongFileSound = plain, treeUri: Uri? = null): SongFilePlan {
        val room = SongFileRoom(File("/private/song-file"), { freeBytes }, { "/dev/x /mnt/media_rw/1234-5678 vfat rw" })
        return SongFilePlanner({ open() }, room::check, sdkInt = 34).plan(songUri, treeUri, sound)
    }

    @Test
    fun `an mp3 has 320 kbps for its new length`() {
        assertEquals(
            SongFilePlan(SongFileKind.MP3, 200_000, 8_000_000, 2 * 8_000_000 + SongFileRoom.SPARE_BYTES, freeBytes, null),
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
        header = SongHeader("wav", 48_000, 1, lengthUs = 10_000_000)
        assertEquals(44L + 480_000 * 2, plan().bytes)
        assertEquals(44L + 480_000 * 4, plan(plain.copy(targets = EffectTargets(eightD = 1f))).bytes)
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
        header = SongHeader("wav", 44_100, 2, lengthUs = 24_347_000_000)
        assertNull(plan().problem)
        header = header.copy(lengthUs = 24_349_000_000)
        assertEquals(SongFileProblem.TOO_LARGE, plan().problem)
        header = header.copy(lengthUs = 13_000_000_000)
        assertEquals(SongFileProblem.TOO_LARGE, plan(plain.copy(playback = PlaybackParameters(0.5f, 1f))).problem)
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
        assertEquals(SongFilePlan(SongFileKind.MP3, null, null, 2 * songBytes + SongFileRoom.SPARE_BYTES, freeBytes, null), plan())
    }

    @Test
    fun `an unreadable song and one that can't be saved`() {
        for (error in listOf(FileNotFoundException(), SecurityException(), IOException(), IllegalArgumentException())) {
            open = { throw error }
            assertEquals(SongFilePlan(problem = SongFileProblem.SONG_UNREADABLE), plan())
        }
        open = { song }
        header = header.copy(type = "m4a")
        assertEquals(SongFilePlan(problem = SongFileProblem.NOT_SUPPORTED), plan())
    }
}
