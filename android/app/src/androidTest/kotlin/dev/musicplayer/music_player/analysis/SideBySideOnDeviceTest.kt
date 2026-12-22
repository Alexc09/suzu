package dev.musicplayer.music_player.analysis

import android.content.ContentUris
import android.net.Uri
import android.os.Process
import android.provider.MediaStore
import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.util.concurrent.Executors
import org.junit.Assert.assertEquals
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Reads the songs in `Music/music-test/fast-analysis/` (put there by hand; skipped without them)
 * with one decoder and with several, with the phone's own decoders. The log (tag SideBySide) has the
 * times; the tag AudioDecoder says when a song was read from start to end after all.
 * `-e decoders 4 -e sectionSeconds 20` tries other numbers than the app's, `-e priority 0` another thread priority.
 */
@RunWith(AndroidJUnit4::class)
class SideBySideOnDeviceTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext
    private val one = AudioDecoder(context)
    private val settings = SideBySideSettings.fromAssets(context.assets).let {
        SideBySideSettings(numberGiven("decoders") ?: it.decoders, numberGiven("sectionSeconds") ?: it.sectionSeconds)
    }
    private val several = AudioDecoder(context, sideBySide = settings)

    private fun numberGiven(name: String): Int? = InstrumentationRegistry.getArguments().getString(name)?.toInt()

    private fun songs(): List<Pair<String, Uri>> {
        val songs = ArrayList<Pair<String, Uri>>()
        val table = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val columns = arrayOf(MediaStore.Audio.Media._ID, MediaStore.Audio.Media.DISPLAY_NAME)
        val inFolder = "${MediaStore.Audio.Media.RELATIVE_PATH} LIKE ?"
        context.contentResolver.query(table, columns, inFolder, arrayOf("Music/music-test/fast-analysis/%"), MediaStore.Audio.Media.DISPLAY_NAME)?.use {
            while (it.moveToNext()) songs += it.getString(1) to ContentUris.withAppendedId(table, it.getLong(0))
        }
        assumeTrue(songs.isNotEmpty())
        return songs
    }

    /** What a read gave: the declared format, the frames, the rate and a hash of all samples after each second or so. */
    private data class Heard(val format: DecodedFormat?, val frames: Long, val sampleRate: Int, val hashes: List<Long>)

    private fun hear(decoder: AudioDecoder, uri: Uri): Heard {
        var format: DecodedFormat? = null
        var frames = 0L
        var hash = 1L
        val hashes = ArrayList<Long>()
        val rate = decoder.decode(
            uri,
            onFormat = { format = it },
            onMono = { _, _ -> },
            onInterleaved = { samples, count, channels ->
                for (frame in 0 until count) {
                    for (c in 0 until channels) hash = hash * 31 + samples[frame * channels + c].toRawBits()
                    if (++frames % HASH_EVERY_FRAMES == 0L) hashes += hash
                }
            },
        )
        return Heard(format, frames, rate, hashes + hash)
    }

    @Test
    fun everySampleIsTheSame() {
        val different = ArrayList<String>()
        Process.setThreadPriority(numberGiven("priority") ?: JOB_PRIORITY)
        for ((name, uri) in songs()) {
            var started = System.nanoTime()
            val expected = hear(one, uri)
            val oneMs = (System.nanoTime() - started) / NANOS_PER_MS
            started = System.nanoTime()
            val heard = hear(several, uri)
            val severalMs = (System.nanoTime() - started) / NANOS_PER_MS
            val firstDifference = expected.hashes.indices.firstOrNull { expected.hashes[it] != heard.hashes.getOrNull(it) }
            Log.i(TAG, "$name read: one $oneMs ms, several $severalMs ms, ${expected.frames} and ${heard.frames} frames, first difference in block $firstDifference")
            if (expected != heard) different += "$name from block $firstDifference"
        }
        assertEquals(emptyList<String>(), different)
    }

    @Test
    fun theTagsAndNumbersAreTheSame() {
        val tempoKeyThread = Executors.newSingleThreadExecutor()
        val models = lazy { EssentiaModels(context.assets, THREADS) }
        val language = WhisperLanguageDetector.createIfBundled(context.assets, THREADS)
        fun analyserOf(decoder: AudioDecoder) = SongAnalyser(decoder, models, language, TempoKeyDetectors.create(), tempoKeyThread)
        Process.setThreadPriority(JOB_PRIORITY)
        try {
            val songs = songs()
            analyserOf(one).analyse(songs.first().second, SongPart.ALL) // loads the models
            for ((name, uri) in songs) {
                val expected = analyse(analyserOf(one), "$name one", uri)
                assertEquals(name, expected, analyse(analyserOf(several), "$name several", uri))
            }
        } finally {
            tempoKeyThread.shutdown()
            language.close()
            if (models.isInitialized()) models.value.close()
        }
    }

    /** Every result of the song but the times. */
    private fun analyse(analyser: SongAnalyser, label: String, uri: Uri): List<Any?> {
        val started = System.nanoTime()
        val song = analyser.analyse(uri, SongPart.ALL)
        val wallMs = (System.nanoTime() - started) / NANOS_PER_MS
        val tags = song.tags!!
        with(tags.timings) {
            Log.i(
                TAG,
                "$label: $wallMs ms; read $decodeMs (${decodeMs * 100 / wallMs}%), mel $resampleMelMs, effnet $effnetMs, heads $headsMs, " +
                    "loudness ${song.loudnessMs}, language ${song.extrasMs - song.tempoKeyMs}, tempo/key beside them ${song.tempoKeyMs}; " +
                    "${tags.styles.first()}, ${song.extras}",
            )
        }
        return listOf(
            tags.embedding.toList(), tags.styles, tags.voiceProbability, tags.danceability, tags.moodHappy, tags.moodSad, tags.moodRelaxed,
            tags.moodAggressive, tags.party, tags.acoustic, tags.electronic, tags.instrumentScores, tags.audioDurationMs, song.extras, song.failedParts,
        )
    }

    private companion object {
        const val TAG = "SideBySide"
        const val HASH_EVERY_FRAMES = 44_100L
        const val NANOS_PER_MS = 1_000_000L

        /** The background job's while the phone charges. */
        const val JOB_PRIORITY = Process.THREAD_PRIORITY_BACKGROUND + Process.THREAD_PRIORITY_MORE_FAVORABLE

        /** As the background job. */
        const val THREADS = 2
    }
}
