package dev.musicplayer.music_player.songfile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class SongFileKindTest {
    private val codecs = MadeUpCodecs()

    private fun kindOf(type: String, channels: Int = 2, sdkInt: Int = 34, trackMimeType: String = "", rateHz: Int = 44_100) =
        SongFileKind.of(SongHeader(type, trackMimeType, rateHz, channels, lengthUs = null), codecs, sdkInt)

    @Test
    fun `mp3, flac and wav stay what they are`() {
        assertEquals(SongFileKind.MP3, kindOf("mp3"))
        assertEquals(SongFileKind.FLAC, kindOf("flac"))
        assertEquals(SongFileKind.WAV, kindOf("wav", channels = 1))
        assertEquals(listOf("mp3", "flac", "wav", "m4a", "opus"), SongFileKind.entries.map { it.ending })
        assertEquals(listOf(320, null, null, 256, 192), SongFileKind.entries.map { it.kbpsFor(2) })
        assertEquals(listOf(320, null, null, 128, 96), SongFileKind.entries.map { it.kbpsFor(1) })
    }

    @Test
    fun `only a kind that loses nothing keeps more than 16 bits`() {
        for ((realBits, bits) in listOf(8 to 16, 16 to 16, 24 to 24, 32 to 24)) {
            val song = SongHeader("", "", 44_100, 2, lengthUs = null, realBits)
            for (kind in SongFileKind.entries) {
                val expected = if (kind == SongFileKind.FLAC || kind == SongFileKind.WAV) bits else 16
                assertEquals("$kind of $realBits bits", expected, kind.bitsFor(song).count)
            }
        }
    }

    @Test
    fun `an m4a goes by the sound in it`() {
        assertEquals(SongFileKind.M4A, kindOf("m4a", trackMimeType = AAC))
        assertEquals("ALAC", SongFileKind.FLAC, kindOf("m4a", trackMimeType = ALAC))
        for (other in listOf("", "audio/ac3", "audio/opus")) assertNull(other, kindOf("m4a", trackMimeType = other))
    }

    @Test
    fun `alac needs Android 9 and a decoder`() {
        assertNull(kindOf("m4a", trackMimeType = ALAC, sdkInt = 27))
        assertEquals(SongFileKind.M4A, kindOf("m4a", trackMimeType = AAC, sdkInt = 27))
        codecs.decoders = emptySet()
        assertNull(kindOf("m4a", trackMimeType = ALAC))
        assertEquals(SongFileKind.FLAC, kindOf("flac"))
    }

    @Test
    fun `an m4a needs an encoder for what the new file gets, also for the two channels that 8D makes`() {
        val asked = ArrayList<Triple<Int, Int, Int>>()
        codecs.encodesAac = { rateHz, channels, bitsPerSecond ->
            asked += Triple(rateHz, channels, bitsPerSecond)
            channels == 1
        }
        assertNull(kindOf("m4a", channels = 1, trackMimeType = AAC, rateHz = 96_000))
        assertEquals(listOf(Triple(48_000, 1, 128_000), Triple(48_000, 2, 256_000)), asked)
        asked.clear()
        assertNull(kindOf("m4a", trackMimeType = AAC))
        assertEquals(listOf(Triple(44_100, 2, 256_000)), asked)
    }

    @Test
    fun `ogg vorbis and opus become opus, from Android 10`() {
        for (sound in listOf(VORBIS, OPUS)) {
            assertEquals(sound, SongFileKind.OPUS, kindOf("ogg", trackMimeType = sound, sdkInt = 29))
            assertNull(sound, kindOf("ogg", trackMimeType = sound, sdkInt = 28))
        }
        for (other in listOf("", "audio/flac", AAC)) assertNull(other, kindOf("ogg", trackMimeType = other))
    }

    @Test
    fun `an opus file needs an encoder, also for the two channels that 8D makes`() {
        val asked = ArrayList<Pair<Int, Int>>()
        codecs.encodesOpus = { channels, bitsPerSecond ->
            asked += channels to bitsPerSecond
            channels == 1
        }
        assertNull(kindOf("ogg", channels = 1, trackMimeType = VORBIS))
        assertEquals(listOf(1 to 96_000, 2 to 192_000), asked)
        asked.clear()
        assertNull(kindOf("ogg", trackMimeType = OPUS))
        assertEquals(listOf(2 to 192_000), asked)
    }

    @Test
    fun `an opus file always has 48 kHz`() {
        for (rate in listOf(8_000, 22_050, 32_000, 44_100, 48_000, 96_000)) assertEquals(48_000, SongFileKind.OPUS.sampleRateFor(rate))
    }

    @Test
    fun `other songs are not supported`() {
        assertNull(kindOf(""))
        for (channels in listOf(0, 3, 6)) assertNull("$channels", kindOf("ogg", channels = channels, trackMimeType = OPUS))
        for (kind in SongFileKind.entries) {
            assertNull(kindOf(kind.ending, channels = 3, trackMimeType = AAC))
            assertNull(kindOf(kind.ending, channels = 0, trackMimeType = AAC))
        }
    }

    @Test
    fun `flac needs Android 9`() {
        assertNull(kindOf("flac", sdkInt = 27))
        assertEquals(SongFileKind.FLAC, kindOf("flac", sdkInt = 28))
        assertEquals(SongFileKind.WAV, kindOf("wav", sdkInt = 27))
    }

    @Test
    fun `an mp3 and an m4a with a low rate go up to one that has room for their kbps`() {
        val rates = mapOf(
            8_000 to 48_000, 11_025 to 44_100, 12_000 to 48_000, 16_000 to 48_000, 22_050 to 44_100, 24_000 to 48_000,
            32_000 to 32_000, 44_100 to 44_100, 48_000 to 48_000,
        )
        assertEquals(rates, rates.mapValues { SongFileKind.MP3.sampleRateFor(it.key) })
        assertEquals(rates, rates.mapValues { SongFileKind.M4A.sampleRateFor(it.key) })
        for (rate in listOf(88_200, 96_000, 192_000)) assertEquals(48_000, SongFileKind.M4A.sampleRateFor(rate))
        for (rate in listOf(8_000, 22_050, 96_000)) {
            assertEquals(rate, SongFileKind.FLAC.sampleRateFor(rate))
            assertEquals(rate, SongFileKind.WAV.sampleRateFor(rate))
        }
    }

    private companion object {
        const val AAC = "audio/mp4a-latm"
        const val VORBIS = "audio/vorbis"
        const val OPUS = "audio/opus"
        const val ALAC = "audio/alac"
    }
}
