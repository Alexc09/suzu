package dev.musicplayer.music_player.songfile

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessingPipeline
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import androidx.media3.common.util.UnstableApi
import com.google.common.collect.ImmutableList
import dev.musicplayer.music_player.sound.EffectsEngine
import dev.musicplayer.music_player.sound.EffectsStep
import dev.musicplayer.music_player.sound.SongLevelling
import dev.musicplayer.music_player.sound.SoundAudioProcessor
import dev.musicplayer.music_player.sound.SoundAudioProcessorChain
import dev.musicplayer.music_player.sound.SoundChainSpec
import dev.musicplayer.music_player.sound.StreamSong
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.Executors

/** What the player's own chain ([SoundAudioProcessorChain]) sends to the speaker for [song], set up as its sink does. */
@OptIn(UnstableApi::class)
fun playerSound(song: FloatArray, sound: SongFileSound, engine: EffectsEngine, spec: SoundChainSpec = SoundChainSpec.UNCHANGED): FloatArray {
    val channels = 2
    val samplesPerBuffer = 1_152 * channels
    val worker = Executors.newSingleThreadScheduledExecutor()
    try {
        val step = SoundAudioProcessor(
            spec,
            streamSongOf = { StreamSong(7L, SongLevelling.loudnessOf(null, null), sound.bpm) },
            effects = EffectsStep(worker, sound.targets) { engine },
        )
        val chain = SoundAudioProcessorChain(step)
        val pipeline = AudioProcessingPipeline(ImmutableList.copyOf(chain.audioProcessors))
        chain.applyPlaybackParameters(sound.playback)
        chain.applySkipSilenceEnabled(false)
        pipeline.configure(AudioFormat(SongFileSounds.RATE_HZ, channels, C.ENCODING_PCM_FLOAT))
        pipeline.flush(AudioProcessor.StreamMetadata.DEFAULT)
        val heard = ArrayList<Float>()
        fun hear() {
            var output = pipeline.output
            while (output.hasRemaining()) {
                while (output.hasRemaining()) heard.add(output.float)
                output = pipeline.output
            }
        }
        for (start in song.indices step samplesPerBuffer) {
            val end = minOf(song.size, start + samplesPerBuffer)
            val buffer = ByteBuffer.allocateDirect((end - start) * Float.SIZE_BYTES).order(ByteOrder.nativeOrder())
            for (i in start until end) buffer.putFloat(song[i])
            buffer.flip()
            while (buffer.hasRemaining()) {
                pipeline.queueInput(buffer)
                hear()
            }
        }
        pipeline.queueEndOfStream()
        while (!pipeline.isEnded) hear()
        return heard.toFloatArray()
    } finally {
        worker.shutdownNow()
    }
}
