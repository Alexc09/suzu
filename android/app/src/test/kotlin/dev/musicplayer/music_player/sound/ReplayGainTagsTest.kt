package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.Metadata
import androidx.media3.common.util.UnstableApi
import androidx.media3.extractor.metadata.id3.InternalFrame
import androidx.media3.extractor.metadata.id3.TextInformationFrame
import androidx.media3.extractor.metadata.vorbis.VorbisComment
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

@OptIn(UnstableApi::class)
class ReplayGainTagsTest {
    @Test
    fun `gain values are read with or without dB and a sign`() {
        assertEquals(-7.32, ReplayGainTags.parseGainDb("-7.32 dB")!!, 0.0)
        assertEquals(1.5, ReplayGainTags.parseGainDb("+1.5dB")!!, 0.0)
        assertEquals(3.0, ReplayGainTags.parseGainDb(" 3 ")!!, 0.0)
        assertEquals(-0.5, ReplayGainTags.parseGainDb("-0.50 DB")!!, 0.0)
        assertNull(ReplayGainTags.parseGainDb("loud"))
        assertNull(ReplayGainTags.parseGainDb(""))
        assertNull(ReplayGainTags.parseGainDb("-7.32 dB extra"))
    }

    @Test
    fun `an ID3 TXXX frame is found whatever the letter case`() {
        val metadata = Metadata(
            TextInformationFrame("TXXX", "replaygain_album_gain", listOf("-9.00 dB")),
            TextInformationFrame("TXXX", "replaygain_track_gain", listOf("-7.32 dB")),
        )
        assertEquals(-7.32, ReplayGainTags.trackGainDb(metadata)!!, 0.0)
    }

    @Test
    fun `a Vorbis comment and an MP4 atom are found`() {
        assertEquals(2.1, ReplayGainTags.trackGainDb(Metadata(VorbisComment("REPLAYGAIN_TRACK_GAIN", "+2.10 dB")))!!, 0.0)
        val mp4 = Metadata(InternalFrame("com.apple.iTunes", "REPLAYGAIN_TRACK_GAIN", "-4.2 dB"))
        assertEquals(-4.2, ReplayGainTags.trackGainDb(mp4)!!, 0.0)
    }

    @Test
    fun `no tag, another tag or an unreadable value gives null`() {
        assertNull(ReplayGainTags.trackGainDb(null))
        assertNull(ReplayGainTags.trackGainDb(Metadata(VorbisComment("ARTIST", "-3 dB"))))
        assertNull(ReplayGainTags.trackGainDb(Metadata(VorbisComment("REPLAYGAIN_TRACK_GAIN", "n/a"))))
    }
}
