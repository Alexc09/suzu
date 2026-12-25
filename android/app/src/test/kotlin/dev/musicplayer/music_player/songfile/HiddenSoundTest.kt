package dev.musicplayer.music_player.songfile

import android.media.MediaFormat
import android.net.Uri
import java.io.File
import java.io.RandomAccessFile
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowMediaExtractor
import org.robolectric.shadows.util.DataSource

/**
 * An M4A whose edit list hides seconds of its sound, as programs that cut without encoding anew write it. Only what
 * Android says about the file is made up: its reader's own sums, with the numbers that are in the file.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class HiddenSoundTest {
    @get:Rule val folder = TemporaryFolder()

    @Before
    fun setUp() = DataSource.setFileDescriptorTransform { _, _ -> SONG }

    @After
    fun tearDown() {
        ShadowMediaExtractor.reset()
    }

    private fun m4a(): File = File(folder.root, "cut.m4a").also { path ->
        RandomAccessFile(path, "rw").use { file ->
            val codec = MadeUpPacketCodec(CHANNELS, HIDDEN_FRAMES, byteArrayOf(0x12, 0x10))
            PacketEncoder("AAC", RATE_HZ, CHANNELS, M4aFile(file.channel, RATE_HZ, CHANNELS, 256_000, HIDDEN_FRAMES)) { codec }.apply {
                write(SongFileSounds.stereoSong(SONG_FRAMES.toDouble() / RATE_HZ), SONG_FRAMES)
                finish()
            }
        }
    }

    /** What MPEG4Extractor.cpp says up to Android 15, or from 16 on. */
    private fun formatOf(m4a: Mp4Boxes, isNewAndroid: Boolean): MediaFormat {
        val (heard, start) = m4a.edits.single()
        return MediaFormat.createAudioFormat("audio/raw", RATE_HZ, CHANNELS).apply {
            setLong(MediaFormat.KEY_DURATION, (if (isNewAndroid) m4a.trackLength else m4a.mediaLength) * 1_000_000 / RATE_HZ)
            setInteger(MediaFormat.KEY_ENCODER_DELAY, start.toInt())
            setInteger(MediaFormat.KEY_ENCODER_PADDING, (m4a.mediaLength - start - heard).toInt())
        }
    }

    /** The frames that the song still lacks at its end, by its declared length, when the decoder gives [heardFrames]. */
    private fun missingFrames(heardFrames: Int, isNewAndroid: Boolean): Long {
        val path = m4a()
        val sound = ByteArray(heardFrames * CHANNELS * Short.SIZE_BYTES)
        ShadowMediaExtractor.addTrack(DataSource.toDataSource(SONG), formatOf(Mp4Boxes(path.readBytes()), isNewAndroid), sound)
        var declared: DeclaredLength? = null
        var frames = 0L
        AndroidSongs(RuntimeEnvironment.getApplication()).open(Uri.fromFile(path)).use { song ->
            song.decode(SampleBits.SIXTEEN, { false }, { declared = it }) { frames += it.frames }
        }
        assertEquals(heardFrames.toLong(), frames)
        assertEquals(true, declared!!.isExact)
        return declared!!.frames - frames
    }

    @Test
    fun `a whole song lacks nothing, however much its file hides`() {
        // Whole packets are hidden behind the song too, so a frame may be lost in the sums.
        assertEquals(0.0, missingFrames(SONG_FRAMES, isNewAndroid = false).toDouble(), 1.0)
    }

    @Test
    fun `a song that ends too early still does`() {
        assertEquals(RATE_HZ.toDouble(), missingFrames(SONG_FRAMES - RATE_HZ, isNewAndroid = false).toDouble(), 1.0)
    }

    @Test
    fun `newer Androids do not count what is hidden, and a whole song is whole there too`() {
        assertEquals(true, missingFrames(SONG_FRAMES, isNewAndroid = true) <= 0)
    }

    private companion object {
        const val SONG = "made-up-song"
        const val RATE_HZ = 44_100
        const val CHANNELS = 2

        /** 2 s. */
        const val HIDDEN_FRAMES = 88_200
        const val SONG_FRAMES = 5 * RATE_HZ
    }
}
