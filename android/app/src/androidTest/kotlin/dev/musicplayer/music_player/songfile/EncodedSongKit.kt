package dev.musicplayer.music_player.songfile

import android.net.Uri
import android.util.Log
import androidx.test.platform.app.InstrumentationRegistry
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.tageditor.CoverPicture
import dev.musicplayer.music_player.tageditor.MediaExtractorAudioReader
import dev.musicplayer.music_player.tageditor.TagFileRules
import dev.musicplayer.music_player.tageditor.TagLibTagWriter
import java.io.File
import java.io.RandomAccessFile
import java.nio.channels.FileChannel
import kotlin.math.PI
import kotlin.math.sin
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue

/** Writes made-up sound with one of the phone's encoders that lose sound, and looks at the file as the app does. */
internal class EncodedSongKit(
    private val ending: String,
    private val open: (file: FileChannel, sampleRateHz: Int, channels: Int) -> SongEncoder,
) {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext

    /** Another tone in each ear. */
    fun tones(frames: Int, channels: Int, rateHz: Int) = FloatArray(frames * channels) { i ->
        (0.4 * sin(2 * PI * (if (i % channels == 0) 440.0 else 610.0) * (i / channels) / rateHz)).toFloat()
    }

    fun withSong(sound: FloatArray, channels: Int, rateHz: Int, check: (File) -> Unit) {
        val path = File(context.cacheDir, "encoder-test.$ending")
        path.delete()
        try {
            val startedNs = System.nanoTime()
            RandomAccessFile(path, "rw").use { file ->
                open(file.channel, rateHz, channels).use { encoder ->
                    for (from in sound.indices step PIECE_FRAMES * channels) {
                        val piece = sound.copyOfRange(from, minOf(sound.size, from + PIECE_FRAMES * channels))
                        encoder.write(piece, piece.size / channels)
                    }
                    encoder.finish()
                }
            }
            val ms = (System.nanoTime() - startedNs) / 1_000_000
            Log.i(TAG, "$ending, ${sound.size / channels} frames, $rateHz Hz, $channels ch: $ms ms, ${path.length()} bytes")
            check(path)
        } finally {
            path.delete()
        }
    }

    /** Android's media reader must say the song's length, as the save checks it. */
    fun assertLength(song: File, frames: Int, rateHz: Int) {
        val given = MediaExtractorAudioReader().audioTrackLengthMs(song)
        Log.i(TAG, "$ending of $frames frames at $rateHz Hz: Android says $given ms")
        assertNotNull("$frames frames at $rateHz Hz: no sound", given)
        assertTrue("$frames frames at $rateHz Hz: $given ms", TagFileRules.stillPlaysOnAndroid(lengthMs(frames, rateHz), given))
    }

    /** [song] holds [EncoderSilence.testSound]: its noise must be heard at its place, and no sound may miss at the end. */
    fun assertHeardAtItsPlace(song: File, channels: Int, rateHz: Int) {
        val heard = decoded(song, channels, rateHz)
        Log.i(TAG, "$ending, $rateHz Hz, $channels ch: ${heard.size / channels} of ${EncoderSilence.TEST_FRAMES} frames are heard")
        assertEquals("$rateHz Hz, $channels ch", 0, EncoderSilence.framesInFront(heard, channels))
        assertTrue("$rateHz Hz, $channels ch: ${heard.size / channels} frames", heard.size / channels >= EncoderSilence.TEST_FRAMES)
    }

    private fun decoded(song: File, channels: Int, rateHz: Int): ShortArray {
        val pieces = ArrayList<ShortArray>()
        AudioDecoder(context).decode(Uri.fromFile(song), onFormat = { assertEquals(rateHz, it.sampleRate) }, onMono = { _, _ -> }) { samples, frames, given ->
            assertEquals(channels, given)
            pieces += ShortArray(frames * given) { (samples[it] * Short.MAX_VALUE).toInt().toShort() }
        }
        val all = ShortArray(pieces.sumOf { it.size })
        var at = 0
        for (piece in pieces) {
            piece.copyInto(all, at)
            at += piece.size
        }
        return all
    }

    /** Title, artist and a cover through the app's own writer and all its checks. [check] gets the file before and after. */
    fun withTags(song: File, frames: Int, rateHz: Int, check: (before: File, after: File) -> Unit) {
        val before = File(context.cacheDir, "encoder-test-before.$ending")
        val workFolder = File(context.cacheDir, "encoder-test-tags")
        try {
            song.copyTo(before, overwrite = true)
            val cover = CoverPicture(instrumentation.context.assets.open(COVER).use { it.readBytes() }, "image/png", CoverPicture.FRONT_COVER)
            val source = object : SourceTags {
                override fun texts() = mapOf("ARTIST" to listOf(ARTIST))
                override fun pictures() = listOf(cover)
            }
            val result = SongFileTags(TagLibTagWriter(), MediaExtractorAudioReader(), workFolder)
                .copyTo(song, "$TITLE.$ending", source, SoundChange(1.0, isPitchChanged = false), lengthMs(frames, rateHz))
            // First, as it says why the tags are missing.
            check(before, song)
            assertEquals(SongFileTagResult(isPlayable = true), result)
            assertTrue("the sound changed", SoundBetweenTags.isSame(before, song))
            val found = checkNotNull(TagLibTagWriter().read(song))
            assertEquals(listOf(TITLE), found.properties["TITLE"])
            assertEquals(listOf(ARTIST), found.properties["ARTIST"])
            assertEquals(1, found.pictures.size)
            assertArrayEquals(cover.data, found.pictures.single().data)
        } finally {
            before.delete()
            workFolder.deleteRecursively()
        }
    }

    private fun lengthMs(frames: Int, rateHz: Int) = frames * 1_000L / rateHz

    companion object {
        /** The tag that the app's own notes about a save have in the log. */
        const val TAG = "SongFile"
        private const val PIECE_FRAMES = 4_096
        private const val COVER = "made-up-cover.png"
        private const val TITLE = "Größer 新しい"
        private const val ARTIST = "Made-up artist"
    }
}
