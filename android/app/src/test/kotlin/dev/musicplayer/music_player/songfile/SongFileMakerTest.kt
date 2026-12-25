package dev.musicplayer.music_player.songfile

import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.songfile.MakerKit.Companion.NAME
import dev.musicplayer.music_player.songfile.MakerKit.Companion.PLAIN
import dev.musicplayer.music_player.sound.EffectTargets
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/** One song from its decoder to the finished file. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongFileMakerTest {
    private fun saved(outcome: SongFileOutcome): SongFileOutcome.Saved {
        if (outcome is SongFileOutcome.Failed) throw AssertionError("Not saved: ${outcome.problem}", outcome.cause)
        return outcome as SongFileOutcome.Saved
    }

    @Test
    fun `a song goes the whole way in order`() {
        val kit = MakerKit()
        val steps = ArrayList<String>()
        fun step(name: String) {
            if (steps.lastOrNull() != name) steps += name
        }
        kit.song.onHeader = { step("header") }
        kit.song.onPieceRead = { step("decode") }
        kit.song.onTags = { step("tags") }
        kit.song.onStamp = { step("stamp") }
        kit.song.onClose = { step("close") }
        kit.onSync = { step("own copy on disk") }
        kit.onPublisherSync = { step("file on disk") }

        val outcome = saved(kit.save())

        assertEquals(listOf("stamp", "header", "decode", "own copy on disk", "tags", "stamp", "close", "file on disk"), steps)
        assertEquals(NAME, outcome.file.fileName)
        assertEquals(emptySet<SongFileTagPart>(), outcome.missingTags)
        assertEquals(setOf(NAME), kit.files().keys)
        val file = kit.files().getValue(NAME)
        assertEquals(outcome.file.bytes, file.size.toLong())
        assertEquals(mapOf("TITLE" to listOf("Song (Slowed)"), "ARTIST" to listOf("Ann")), TextsInFront.textsOf(file))
        // 16 bits with dither: at most two steps beside the song.
        assertArrayEquals(kit.song.samples, WavContent(file).samples, 2 / 32_768f)
        assertEquals(1 to 1, kit.song.opened to kit.song.closed)
        assertEquals(emptyList<String>(), kit.ownLeftovers())
    }

    /** Without the first and last 20 ms, where the resampler's filter meets the silence around the song. */
    private fun loudest(samples: FloatArray, rateHz: Int, channels: Int) =
        samples.drop(rateHz / 50 * channels).dropLast(rateHz / 50 * channels).max()

    @Test
    fun `an mp3 at 22_05 kHz goes out at 44_1 kHz with the same length and tones`() {
        for (channels in 1..2) {
            val stereo = SongFileSounds.stereoSong(1.0, rateHz = 22_050)
            val samples = if (channels == 2) stereo else FloatArray(stereo.size / 2) { stereo[2 * it] }
            val kit = MakerKit(MadeUpSong(samples, rateHz = 22_050, channels = channels))
            saved(kit.save())
            val file = WavContent(kit.files().getValue(NAME))
            assertEquals(44_100 to channels, file.rateHz to file.channels)
            assertEquals(44_100, file.frames)
            assertEquals(440.0, SongFileSounds.frequencyHz(file.samples, 0, 4_410, 39_690, channels), 2.0)
            if (channels == 2) assertEquals(610.0, SongFileSounds.frequencyHz(file.samples, 1, 4_410, 39_690), 2.0)
            assertEquals(0.4f, loudest(file.samples, 44_100, channels), 0.001f)
        }
    }

    @Test
    fun `an m4a comes down to 48 kHz, and one with alac becomes a flac at its own rate`() {
        for ((mimeType, name, rateHz) in listOf(Triple("audio/mp4a-latm", "Song.m4a", 48_000), Triple("audio/alac", "Song.flac", 96_000))) {
            val kit = MakerKit(MadeUpSong(SongFileSounds.stereoSong(0.5, rateHz = 96_000), "m4a", mimeType, rateHz = 96_000))
            saved(kit.save(name))
            assertEquals(rateHz to rateHz / 2, WavContent(kit.files().getValue(name)).let { it.rateHz to it.frames })
        }
    }

    @Test
    fun `an ogg song goes out as opus at 48 kHz with the same length and tones`() {
        for (rateHz in listOf(22_050, 44_100, 48_000, 96_000)) {
            val kit = MakerKit(MadeUpSong(SongFileSounds.stereoSong(1.0, rateHz = rateHz), "ogg", "audio/vorbis", rateHz = rateHz))
            saved(kit.save("Song.opus"))
            val file = WavContent(kit.files().getValue("Song.opus"))
            assertEquals("$rateHz", 48_000 to 48_000, file.rateHz to file.frames)
            assertEquals("$rateHz", 440.0, SongFileSounds.frequencyHz(file.samples, 0, 4_800, 43_200, rateHz = 48_000), 2.0)
        }
    }

    @Test
    fun `a flac and a wav keep a low rate`() {
        for (type in listOf("flac", "wav")) {
            val kit = MakerKit(MadeUpSong(SongFileSounds.stereoSong(0.5, rateHz = 22_050), type, rateHz = 22_050))
            val outcome = saved(kit.save("Song.$type"))
            assertEquals(22_050 to 11_025, WavContent(kit.files().getValue("Song.$type")).let { it.rateHz to it.frames })
            assertEquals(emptySet<SongFileTagPart>(), outcome.missingTags)
        }
    }

    @Test
    fun `a mono song stays mono, and 8D makes two channels of it`() {
        val mono = FloatArray(22_050) { if (it % 100 < 50) 0.3f else -0.3f }
        for ((sound, channels) in listOf(PLAIN to 1, PLAIN.copy(targets = EffectTargets(eightD = 1f)) to 2)) {
            val kit = MakerKit(MadeUpSong(mono, channels = 1))
            saved(kit.save(sound = sound))
            val file = WavContent(kit.files().getValue(NAME))
            assertEquals(channels, file.channels)
            assertEquals(mono.size, file.frames)
        }
    }

    @Test
    fun `the same song twice gives the same bytes`() {
        val sound = SongFileSound(EffectTargets(reverb = 0.5f, lofi = 0.5f), PlaybackParameters(0.8f, 0.9f), bpm = 120.0)
        val files = List(2) {
            val kit = MakerKit(MadeUpSong(SongFileSounds.stereoSong(1.0, rateHz = 22_050), rateHz = 22_050))
            saved(kit.save(sound = sound))
            kit.files().getValue(NAME)
        }
        assertTrue("an echo longer than the song", WavContent(files[0]).lengthMs > 1_250)
        assertArrayEquals(files[0], files[1])
    }

    @Test
    fun `progress goes from 0 to 100, each number once, also when the file declares a wrong length`() {
        val song = SongFileSounds.stereoSong(5.0)
        for (declaredFrames in listOf(5 * 44_100L, 44_100L, 500 * 44_100L)) {
            val kit = MakerKit(MadeUpSong(song).also { it.declaredFrames = declaredFrames; it.isLengthExact = false })
            saved(kit.save(sound = PLAIN.copy(targets = EffectTargets(reverb = 0.5f))))
            val percents = kit.progress.map { checkNotNull(it) }
            assertEquals("declared $declaredFrames", percents.sorted().distinct(), percents)
            assertEquals(0 to 100, percents.first() to percents.last())
            if (declaredFrames == 5 * 44_100L) assertTrue("Only $percents", percents.size > 40)
        }
    }

    @Test
    fun `a song that ends more than half a second before its declared length is not saved`() {
        val rateHz = SongFileSounds.RATE_HZ
        fun outcomeOf(type: String, missingFrames: Int, isExact: Boolean = true): Pair<MakerKit, SongFileOutcome> {
            val song = MadeUpSong(SongFileSounds.stereoSong(5.0), type)
            song.declaredFrames = 5L * rateHz + missingFrames
            song.isLengthExact = isExact
            val kit = MakerKit(song)
            return kit to kit.save("Song.$type")
        }
        for (type in listOf("flac", "wav")) for (missingFrames in listOf(rateHz / 2 + 100, 495 * rateHz)) {
            val (kit, outcome) = outcomeOf(type, missingFrames)
            val failed = outcome as? SongFileOutcome.Failed ?: throw AssertionError("$type without $missingFrames frames: $outcome")
            assertEquals(SongFileProblem.SONG_UNREADABLE to null, failed.problem to failed.made)
            assertEquals(emptySet<String>(), kit.files().keys)
            assertEquals(emptyList<String>(), kit.ownLeftovers())
        }
        saved(outcomeOf("flac", rateHz / 2 - 100).second)
        saved(outcomeOf("flac", -rateHz).second)
        saved(outcomeOf("mp3", 495 * rateHz, isExact = false).second)
    }

    @Test
    fun `a song without a length has no numbers until its sound is written`() {
        for (declaredFrames in listOf(null, 0L)) {
            val kit = MakerKit()
            kit.song.declaredFrames = declaredFrames
            saved(kit.save())
            assertNull(kit.progress.first())
            assertEquals(listOf(95, 97, 99, 100), kit.progress.drop(1))
        }
    }
}
