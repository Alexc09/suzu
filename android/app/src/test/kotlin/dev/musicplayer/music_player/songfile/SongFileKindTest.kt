package dev.musicplayer.music_player.songfile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class SongFileKindTest {
    private fun kindOf(type: String, channels: Int = 2, sdkInt: Int = 34) =
        SongFileKind.of(SongHeader(type, 44_100, channels, lengthUs = null), sdkInt)

    @Test
    fun `mp3, flac and wav stay what they are`() {
        assertEquals(SongFileKind.MP3, kindOf("mp3"))
        assertEquals(SongFileKind.FLAC, kindOf("flac"))
        assertEquals(SongFileKind.WAV, kindOf("wav", channels = 1))
        assertEquals(listOf("mp3", "flac", "wav"), SongFileKind.entries.map { it.ending })
        assertEquals(listOf(320, null, null), SongFileKind.entries.map { it.kbps })
    }

    @Test
    fun `other songs are not supported`() {
        for (type in listOf("m4a", "ogg", "")) assertNull(type, kindOf(type))
        for (kind in SongFileKind.entries) {
            assertNull(kindOf(kind.ending, channels = 3))
            assertNull(kindOf(kind.ending, channels = 0))
        }
    }

    @Test
    fun `flac needs Android 9`() {
        assertNull(kindOf("flac", sdkInt = 27))
        assertEquals(SongFileKind.FLAC, kindOf("flac", sdkInt = 28))
        assertEquals(SongFileKind.WAV, kindOf("wav", sdkInt = 27))
    }

    @Test
    fun `an mp3 with a low rate goes up to one that 320 kbps has`() {
        val rates = mapOf(
            8_000 to 48_000, 11_025 to 44_100, 12_000 to 48_000, 16_000 to 48_000, 22_050 to 44_100, 24_000 to 48_000,
            32_000 to 32_000, 44_100 to 44_100, 48_000 to 48_000,
        )
        assertEquals(rates, rates.mapValues { SongFileKind.MP3.sampleRateFor(it.key) })
        for (rate in listOf(8_000, 22_050, 96_000)) {
            assertEquals(rate, SongFileKind.FLAC.sampleRateFor(rate))
            assertEquals(rate, SongFileKind.WAV.sampleRateFor(rate))
        }
    }
}
