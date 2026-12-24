package dev.musicplayer.music_player.analysis.chords

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.DecodedFormat
import dev.musicplayer.music_player.analysis.InterleavedChunk
import java.security.MessageDigest
import java.util.concurrent.CancellationException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Assert.assertThrows
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** Whole analyses of made-up songs, with stand-ins for the networks and the beat tracker. */
@RunWith(RobolectricTestRunner::class)
class ChordAnalyserTest {
    private val context: Context = ApplicationProvider.getApplicationContext()

    private val detailedModel = object : DetailedModel {
        override fun tables() = neutralTables()

        /** Hears a new root every 2 s, one that depends on the sound, the beats and the key it is given. */
        override fun openNetwork() = DetailedNetwork { sound, beats, keys, into ->
            for (f in 0 until DetailedChords.WINDOW_FRAMES) {
                var level = 0f
                for (i in 0 until DetailedChords.SAMPLES_PER_FRAME step 16) level += sound[f * DetailedChords.SAMPLES_PER_FRAME + i]
                for (i in 0 until SongRhythm.BEAT_FEATURES) level += beats[f * SongRhythm.BEAT_FEATURES + i]
                for (i in 0 until SongRhythm.KEY_FEATURES) level += keys[f * SongRhythm.KEY_FEATURES + i] * i
                val root = Math.floorMod((level * 10).toInt(), 12)
                into.hear(f, detailOf(root, ""), root, f % 50 == 0)
            }
        }
    }

    private fun analyse(song: MadeUpSong, model: ChordModel): SongChords =
        ChordAnalyser(song, MadeUpSong.clickFinder, detailedModel) { MadeUpSong.rootNetwork() }
            .analyse(Uri.EMPTY, model, onProgress = {}, isCancelled = { false })

    /** Every chord, beat and the key. */
    private fun fingerprint(song: SongChords): String =
        MessageDigest.getInstance("SHA-256").digest(song.toString().toByteArray()).joinToString("") { "%02x".format(it) }.take(16)

    /** The chords, beats and key that the analysis gave when it still kept a whole song's sound picture (version 1.4.0). */
    @Test
    fun songsUpToTenMinutesKeepTheirChords() {
        val expected = mapOf(
            ChordModel.FAST to mapOf(5 to "2f1cf3cbea7f4f39", 20 to "01e8b6c9cb845b07", 201 to "f8093fe993f443bd", 595 to "1e51adad1f6f6407"),
            ChordModel.DETAILED to mapOf(5 to "48ff5dc8a98ee703", 20 to "548999bd84a1dc71", 201 to "ed5f00d4d195a5f4", 595 to "1d3325db2021d6ef"),
        )
        for ((model, songs) in expected) for ((seconds, chords) in songs) {
            assertEquals("$model, $seconds s", chords, fingerprint(analyse(MadeUpSong(context, seconds), model)))
        }
    }

    /** The decoder wraps what its callbacks throw; the user must not read that the song is broken. */
    @Test
    fun aFailureOfTheFastNetworkIsNotTheSongs() {
        val failure = IllegalStateException("The network failed")
        val analyser = ChordAnalyser(wrapping(MadeUpSong(context, 60)), MadeUpSong.clickFinder, detailedModel) { ChordNetwork { throw failure } }
        val thrown = assertThrows(IllegalStateException::class.java) {
            analyser.analyse(Uri.EMPTY, ChordModel.FAST, onProgress = {}, isCancelled = { false })
        }
        assertSame(failure, thrown)
    }

    /** Counts the sounds that are open. */
    private class CountingFinder : BeatFinder {
        var opened = 0
        val open = HashSet<BeatSound>()

        override fun openSound(sampleRate: Int, expectedFrames: Long): BeatSound {
            val sound = object : BeatSound {
                override fun push(samples: FloatArray, from: Int, count: Int) {}
                override fun beats(progress: BeatProgress) = throw AssertionError("The song never got to its beats")
                override fun close() {
                    open.remove(this)
                }
            }
            opened++
            open.add(sound)
            return sound
        }
    }

    @Test
    fun aSongStoppedWhileItIsDecodedFreesItsSound() {
        for (model in ChordModel.entries) {
            val finder = CountingFinder()
            var openAtStop = 0
            val analyser = ChordAnalyser(wrapping(MadeUpSong(context, 60)), finder, detailedModel) { MadeUpSong.rootNetwork() }
            assertThrows(CancellationException::class.java) {
                var done = 0.0
                analyser.analyse(Uri.EMPTY, model, onProgress = { done = it }, isCancelled = {
                    (done > 0).also { if (it) openAtStop = maxOf(openAtStop, finder.open.size) }
                })
            }
            assertEquals("$model", 1, openAtStop)
            assertEquals("$model", 1, finder.opened)
            assertEquals("$model", emptySet<BeatSound>(), finder.open)
        }
    }

    @Test
    fun aSongThatFailsWhileItIsDecodedFreesItsSound() {
        for (model in ChordModel.entries) {
            val finder = CountingFinder()
            val song = MadeUpSong(context, 60)
            val broken = object : AudioDecoder(context, mp3 = null) {
                override fun decode(
                    uri: Uri,
                    onFormat: (DecodedFormat) -> Unit,
                    onMono: (FloatArray, Int) -> Unit,
                    onInterleaved: InterleavedChunk?,
                ): Int {
                    song.decode(uri, onFormat, onMono, onInterleaved)
                    throw AudioDecodeException("The file ends here")
                }
            }
            val analyser = ChordAnalyser(broken, finder, detailedModel) { MadeUpSong.rootNetwork() }
            assertThrows(AudioDecodeException::class.java) {
                analyser.analyse(Uri.EMPTY, model, onProgress = {}, isCancelled = { false })
            }
            assertEquals("$model", 1, finder.opened)
            assertEquals("$model", emptySet<BeatSound>(), finder.open)
        }
    }

    private fun wrapping(song: AudioDecoder) = object : AudioDecoder(context, mp3 = null) {
        override fun decode(uri: Uri, onFormat: (DecodedFormat) -> Unit, onMono: (FloatArray, Int) -> Unit, onInterleaved: InterleavedChunk?) =
            try {
                song.decode(uri, onFormat, onMono, onInterleaved)
            } catch (e: Exception) {
                throw AudioDecodeException("Could not decode the song", e)
            }
    }
}
