package dev.musicplayer.music_player.trim

import android.net.Uri
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import dev.musicplayer.music_player.analysis.AudioDecoder
import java.io.File
import kotlin.math.abs
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Cuts a made-up Opus song and decodes it with the phone's own media reader and decoder. */
@RunWith(AndroidJUnit4::class)
class OpusCutOnDeviceTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()

    private fun decode(song: File): FloatArray {
        val chunks = ArrayList<FloatArray>()
        AudioDecoder(instrumentation.targetContext).decode(
            Uri.fromFile(song),
            onFormat = {},
            onMono = { samples, count -> chunks += samples.copyOf(count) },
        )
        val all = FloatArray(chunks.sumOf { it.size })
        var at = 0
        for (chunk in chunks) {
            chunk.copyInto(all, at)
            at += chunk.size
        }
        return all
    }

    @Test
    fun theDecodedSoundStartsAtTheChosenTime() {
        val source = File(instrumentation.targetContext.cacheDir, "opus-cut-source.opus")
        val target = File(instrumentation.targetContext.cacheDir, "opus-cut-target.opus")
        try {
            instrumentation.context.assets.open(SONG).use { song ->
                source.outputStream().use { song.copyTo(it) }
            }
            OggCutter().cut(source, target, TrimRange(START_MS, null))
            val old = decode(source)
            val new = decode(target)
            val start = (START_MS * SAMPLES_PER_MS).toInt()
            assertEquals(old.size - start, new.size)
            val largestDifference = new.indices.maxOf { abs(new[it] - old[start + it]) }
            assertTrue("$largestDifference", largestDifference < HEARD_DIFFERENCE)
        } finally {
            source.delete()
            target.delete()
        }
    }

    private companion object {
        const val SONG = "made-up-tone.opus"
        const val START_MS = 700L
        const val SAMPLES_PER_MS = 48
        const val HEARD_DIFFERENCE = 0.01f
    }
}
