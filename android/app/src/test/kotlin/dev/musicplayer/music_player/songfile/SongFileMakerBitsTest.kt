package dev.musicplayer.music_player.songfile

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/** A song of 24 bits stays one, and a phone that can't do that still saves it, with 16. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongFileMakerBitsTest {
    private fun kitOf(realBits: Int = 24) = MakerKit(MadeUpSong(type = "flac", realBits = realBits))

    private fun savedBy(kit: MakerKit): WavContent {
        val outcome = kit.save(fileName = "Song.flac")
        assertTrue("$outcome", outcome is SongFileOutcome.Saved)
        return WavContent(kit.files().values.single())
    }

    private fun assertSaved(kit: MakerKit, bits: SampleBits, vararg asked: SampleBits) {
        val saved = savedBy(kit)
        assertEquals(bits.count, saved.bits)
        assertEquals(asked.toList(), kit.song.askedBits)
        // The whole song from its start, and nothing of an earlier try behind it.
        assertEquals(44 + kit.song.samples.size * bits.bytes, TextsInFront.soundOf(kit.files().values.single()).size)
        assertArrayEquals(kit.song.samples, saved.samples, 2.1f / bits.fullScale)
    }

    @Test
    fun `a song of 24 bits is decoded and written with 24`() =
        assertSaved(kitOf(), SampleBits.TWENTY_FOUR, SampleBits.TWENTY_FOUR)

    @Test
    fun `a song of 16 bits is decoded and written with 16`() =
        assertSaved(kitOf(realBits = 16), SampleBits.SIXTEEN, SampleBits.SIXTEEN)

    private fun assertFallsBackAt(piece: Int) {
        val kit = kitOf().apply { song.onlySixteenBitsAt = piece }
        assertSaved(kit, SampleBits.SIXTEEN, SampleBits.TWENTY_FOUR, SampleBits.SIXTEEN)
        val percents = kit.progress.map { checkNotNull(it) }
        assertEquals("each number once and never a smaller one", percents.distinct().sorted(), percents)
    }

    @Test
    fun `a decoder that has only 16 bits gives a whole song of 16`() = assertFallsBackAt(piece = 0)

    @Test
    fun `also when that comes out after some pieces`() = assertFallsBackAt(piece = 4)

    @Test
    fun `a song without a length says that only once, also when it is read twice`() {
        val kit = kitOf().apply {
            song.onlySixteenBitsAt = 1
            song.declaredFrames = null
        }
        savedBy(kit)
        assertEquals(1, kit.progress.count { it == null })
    }

    @Test
    fun `the progress of the second try does not count the first one`() {
        val percents = ArrayList<Int?>()
        val progress = SongFileProgress { percents += it }
        progress.startSong(100)
        progress.addSongFrames(50)
        progress.startSong(100)
        progress.addSongFrames(60)
        assertEquals(listOf<Int?>(0, 47, 57), percents)
    }

    @Test
    fun `an encoder that takes no float gets 16 bits`() {
        val kit = kitOf()
        val working = kit.openEncoder
        kit.openEncoder = { kind, file, rateHz, channels, bits ->
            if (bits != SampleBits.SIXTEEN) throw SongEncodeException(SongEncodeException.Reason.FORMAT_NOT_TAKEN, "made up")
            working(kind, file, rateHz, channels, bits)
        }
        assertSaved(kit, SampleBits.SIXTEEN, SampleBits.TWENTY_FOUR, SampleBits.SIXTEEN)
    }

    @Test
    fun `another failure is not tried again`() {
        val kit = kitOf()
        kit.openEncoder = { _, _, _, _, _ -> throw SongEncodeException(SongEncodeException.Reason.NO_ENCODER, "made up") }
        assertEquals(SongFileProblem.NOT_SUPPORTED, (kit.save(fileName = "Song.flac") as SongFileOutcome.Failed).problem)
        assertEquals(listOf(SampleBits.TWENTY_FOUR), kit.song.askedBits)
    }
}
