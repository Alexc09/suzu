package dev.musicplayer.music_player.songfile

import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import java.io.File
import java.io.RandomAccessFile
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Writes M4A files with the phone's own AAC encoder. The log (tag SongFile) has the lengths, the times and the boxes. */
@RunWith(AndroidJUnit4::class)
class AacEncoderOnDeviceTest {
    private val kit = EncodedSongKit("m4a") { file, rateHz, channels -> SongFileKind.M4A.openEncoder(file, rateHz, channels) }

    private fun forEachFormat(check: (rateHz: Int, channels: Int) -> Unit) {
        for (rateHz in listOf(44_100, 48_000)) for (channels in 1..2) check(rateHz, channels)
    }

    @Test
    fun theSoundIsHeardAtItsPlace() = forEachFormat { rateHz, channels ->
        kit.withSong(EncoderSilence.testSound(channels), channels, rateHz) { kit.assertHeardAtItsPlace(it, channels, rateHz) }
    }

    /** From the file itself, as Android's reader counts in milliseconds. */
    @Test
    fun everyLengthIsExact() = forEachFormat { rateHz, channels ->
        for (frames in listOf(1, 1_023, 1_024, 1_025, 4_097)) {
            kit.withSong(kit.tones(frames, channels, rateHz), channels, rateHz) { song ->
                kit.assertLength(song, frames, rateHz)
                RandomAccessFile(song, "r").use { file ->
                    val header = Mp4Box.whole(file.channel).needed("moov").needed("mvhd").bytesAt(MOVIE_TIME_OFFSET, 2 * Int.SIZE_BYTES)
                    assertEquals(rateHz, header.getInt())
                    assertEquals(frames, header.getInt())
                }
            }
        }
    }

    /** For the time in the log: five minutes, as a usual song. */
    @Test
    fun aWholeSong() = forEachFormat { rateHz, channels ->
        val frames = 300 * rateHz
        kit.withSong(kit.tones(frames, channels, rateHz), channels, rateHz) { kit.assertLength(it, frames, rateHz) }
    }

    /** The edit list must survive the tags too, else the noise is heard late. */
    @Test
    fun titleArtistAndCoverComeIntoTheFile() = forEachFormat { rateHz, channels ->
        kit.withSong(EncoderSilence.testSound(channels), channels, rateHz) { song ->
            kit.withTags(song, EncoderSilence.TEST_FRAMES, rateHz) { before, after ->
                Log.i(EncodedSongKit.TAG, "Boxes before the tags: ${boxesOf(before)}")
                Log.i(EncodedSongKit.TAG, "Boxes after the tags: ${boxesOf(after)}")
            }
            assertTrue("no tags in ${boxesOf(song)}", "udta" in boxesOf(song))
            kit.assertHeardAtItsPlace(song, channels, rateHz)
        }
    }

    /** The file's boxes in their order with their sizes, and those in "moov". */
    private fun boxesOf(song: File): String = RandomAccessFile(song, "r").use { boxesIn(it, 0, it.length()) }

    private fun boxesIn(file: RandomAccessFile, from: Long, to: Long): String {
        val names = ArrayList<String>()
        var at = from
        while (at < to) {
            file.seek(at)
            val shortSize = file.readInt().toLong() and 0xFFFFFFFFL
            val name = String(ByteArray(4).also(file::readFully), Charsets.ISO_8859_1)
            // Android's writer gives the sound's box its size in the 8 bytes behind the name, and 1 here.
            val size = if (shortSize == 1L) file.readLong() else shortSize
            check(size >= BOX_HEADER_BYTES) { "$names, then $name with a size of $size" }
            names += if (name == "moov") "moov(${boxesIn(file, at + BOX_HEADER_BYTES, at + size)})" else "$name $size"
            at += size
        }
        return names.joinToString()
    }

    private companion object {
        const val BOX_HEADER_BYTES = 8

        /** In "mvhd": behind the version and the two dates come the movie's time unit and its length. */
        const val MOVIE_TIME_OFFSET = 12L
    }
}
