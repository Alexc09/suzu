package dev.musicplayer.music_player.songfile

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessingPipeline
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import androidx.media3.common.audio.BaseAudioProcessor
import androidx.media3.common.util.UnstableApi
import com.google.common.collect.ImmutableList
import org.junit.Assert.assertThrows
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** Steps that take no sound are an error, never a loop without end. */
@OptIn(UnstableApi::class)
class PipelineFeedingTest {
    private val sound = ByteBuffer.allocateDirect(800).order(ByteOrder.nativeOrder())

    @Test(timeout = 10_000)
    fun `steps that are not set up`() {
        val pipeline = AudioProcessingPipeline(ImmutableList.of<AudioProcessor>())
        assertThrows(IllegalStateException::class.java) { pipeline.feed(sound) {} }
    }

    @Test(timeout = 10_000)
    fun `a step that takes nothing`() {
        val stuck = object : BaseAudioProcessor() {
            override fun onConfigure(inputAudioFormat: AudioFormat) = inputAudioFormat
            override fun queueInput(inputBuffer: ByteBuffer) = Unit
        }
        val pipeline = AudioProcessingPipeline(ImmutableList.of<AudioProcessor>(stuck))
        pipeline.configure(AudioFormat(44_100, 2, C.ENCODING_PCM_FLOAT))
        pipeline.flush(AudioProcessor.StreamMetadata.DEFAULT)
        assertThrows(IllegalStateException::class.java) { pipeline.feed(sound) {} }
    }
}
