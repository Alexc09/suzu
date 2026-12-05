package dev.musicplayer.music_player.analysis

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AudioDecoderFloatTest {
    @Test
    fun floatOutputIsAskedForOnlyFromDecodersThatReallySendIt() {
        assertTrue(AudioDecoder.asksForFloat("audio/mpeg"))
        assertTrue(AudioDecoder.asksForFloat("audio/mp4a-latm"))
        // These report float when asked but send 16-bit samples (a Galaxy S23), so they must not be asked.
        assertFalse(AudioDecoder.asksForFloat("audio/raw"))
        assertFalse(AudioDecoder.asksForFloat("audio/flac"))
    }
}
