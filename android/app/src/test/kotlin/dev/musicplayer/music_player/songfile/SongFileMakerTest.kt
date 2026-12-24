package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.songfile.MakerKit.Companion.NAME
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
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
}
