package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessingPipeline
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import androidx.media3.common.audio.BaseAudioProcessor
import androidx.media3.common.util.UnstableApi
import com.google.common.collect.ImmutableList
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The playback watchdog's way out of a frozen playback thread: [SoundAudioProcessor.requestUnfreeze]
 * makes the thread's next call into the sound step throw, which ends the loop it spins in.
 */
@OptIn(UnstableApi::class)
class UnfreezeTest {
    private val format = AudioFormat(44_100, 2, C.ENCODING_PCM_16BIT)

    /** A step that has taken the end of the stream but never ends and never sends anything. */
    private class NeverEndingStep : BaseAudioProcessor() {
        override fun onConfigure(inputAudioFormat: AudioFormat) = inputAudioFormat
        override fun queueInput(inputBuffer: ByteBuffer) = Unit
        override fun isEnded() = false
    }

    private fun spinOnThread(name: String, loop: () -> Unit): Pair<Thread, AtomicReference<Throwable?>> {
        val thrown = AtomicReference<Throwable?>(null)
        val started = CountDownLatch(1)
        val thread = Thread({
            started.countDown()
            try {
                loop()
            } catch (e: Throwable) {
                thrown.set(e)
            }
        }, name)
        thread.isDaemon = true
        thread.start()
        started.await()
        return thread to thrown
    }

    @Test
    fun `an unfreeze request breaks DefaultAudioSink's drain loop spinning on a stuck step`() {
        val sound = SoundAudioProcessor(SoundChainSpec.UNCHANGED)
        val pipeline = AudioProcessingPipeline(ImmutableList.of(NeverEndingStep(), sound))
        pipeline.configure(format)
        pipeline.flush()
        // A decoded buffer the drain will never take, as in DefaultAudioSink.processBuffers.
        val inputBuffer = ByteBuffer.allocateDirect(4096).order(ByteOrder.nativeOrder())
        pipeline.queueEndOfStream()
        val (thread, thrown) = spinOnThread("FakePlayback") {
            while (!pipeline.isEnded) {
                var bufferToWrite = pipeline.output
                while (bufferToWrite.hasRemaining()) {
                    bufferToWrite.position(bufferToWrite.limit())
                    bufferToWrite = pipeline.output
                }
                if (!inputBuffer.hasRemaining()) return@spinOnThread
                pipeline.queueInput(inputBuffer)
            }
        }
        thread.join(SPIN_PROOF_MS)
        assertTrue("The loop must really spin before the unfreeze", thread.isAlive)

        sound.requestUnfreeze()

        thread.join(UNFREEZE_LIMIT_MS)
        assertFalse("The unfreeze must end the loop", thread.isAlive)
        assertTrue(thrown.get() is PlaybackUnfrozenException)
    }

    @Test
    fun `the freeze test switch spins until the unfreeze, and the step works again after it`() {
        val sound = SoundAudioProcessor(SoundChainSpec.UNCHANGED)
        val harness = ProcessorHarness(sound, encoding = C.ENCODING_PCM_16BIT)
        sound.freezeForTest()
        val (thread, thrown) = spinOnThread("FakePlayback") {
            harness.feed(FloatArray(2048))
        }
        thread.join(SPIN_PROOF_MS)
        assertTrue(thread.isAlive)

        sound.requestUnfreeze()

        thread.join(UNFREEZE_LIMIT_MS)
        assertFalse(thread.isAlive)
        assertTrue(thrown.get() is PlaybackUnfrozenException)
        // Prepared again (Media3 flushes the steps): sound passes as before.
        sound.flush()
        harness.feed(FloatArray(2048))
    }

    @Test
    fun `a cancelled unfreeze leaves a thread that ran again alone`() {
        val sound = SoundAudioProcessor(SoundChainSpec.UNCHANGED)
        val harness = ProcessorHarness(sound, encoding = C.ENCODING_PCM_16BIT)
        sound.requestUnfreeze()
        sound.cancelUnfreeze()
        harness.feed(FloatArray(2048))
        harness.finish()
    }

    private companion object {
        const val SPIN_PROOF_MS = 300L
        val UNFREEZE_LIMIT_MS = TimeUnit.SECONDS.toMillis(2)
    }
}
