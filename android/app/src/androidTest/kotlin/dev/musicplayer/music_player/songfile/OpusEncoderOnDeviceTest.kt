package dev.musicplayer.music_player.songfile

import android.os.Build
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.filters.SdkSuppress
import dev.musicplayer.music_player.trim.OggLayout
import java.io.File
import java.nio.ByteBuffer
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

/** Writes Opus files with the phone's own encoder. The log (tag SongFile) has the lengths and the times. */
@RunWith(AndroidJUnit4::class)
@SdkSuppress(minSdkVersion = Build.VERSION_CODES.Q)
class OpusEncoderOnDeviceTest {
    private val kit = EncodedSongKit("opus") { file, _, channels ->
        OpusEncoder.open(file, channels, bitsPerSecond = if (channels == 1) 96_000 else 192_000)
    }

    @Test
    fun theSoundIsHeardAtItsPlace() {
        for (channels in 1..2) {
            kit.withSong(EncoderSilence.testSound(channels), channels, RATE_HZ) { kit.assertHeardAtItsPlace(it, channels, RATE_HZ) }
        }
    }

    /** Around the 960 frames of a packet. From the file itself, as Android's reader counts in milliseconds. */
    @Test
    fun everyLengthIsExact() {
        for (channels in 1..2) for (frames in listOf(1, 959, 960, 961, 4_097)) {
            kit.withSong(kit.tones(frames, channels, RATE_HZ), channels, RATE_HZ) { song ->
                kit.assertLength(song, frames, RATE_HZ)
                assertPlayedFrames(frames, song)
            }
        }
    }

    /** For the time in the log: five minutes, as a usual song. */
    @Test
    fun aWholeSong() {
        val frames = 300 * RATE_HZ
        for (channels in 1..2) {
            kit.withSong(kit.tones(frames, channels, RATE_HZ), channels, RATE_HZ) { song ->
                kit.assertLength(song, frames, RATE_HZ)
                assertPlayedFrames(frames, song)
            }
        }
    }

    @Test
    fun titleArtistAndCoverComeIntoTheFile() {
        for (channels in 1..2) {
            kit.withSong(EncoderSilence.testSound(channels), channels, RATE_HZ) { song ->
                kit.withTags(song, EncoderSilence.TEST_FRAMES, RATE_HZ) { _, _ -> }
                assertPlayedFrames(EncoderSilence.TEST_FRAMES, song)
                kit.assertHeardAtItsPlace(song, channels, RATE_HZ)
            }
        }
    }

    private fun assertPlayedFrames(frames: Int, song: File) =
        assertEquals(frames.toLong(), OggLayout.read(ByteBuffer.wrap(song.readBytes())).playedSamples)

    private companion object {
        const val RATE_HZ = OpusEncoder.RATE_HZ
    }
}
