package dev.musicplayer.music_player.songwrite

import dev.musicplayer.music_player.bridge.BridgeError
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.awaitCancellation
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class TellAppFirstTest {
    private val seen = mutableListOf<String>()
    private val player = object : SongFileUsers {
        override fun <T> whileOff(mediaStoreId: Long, write: () -> T): T {
            seen += "hold $mediaStoreId"
            return write()
        }
    }

    private fun write(tell: suspend () -> Unit) =
        TellAppFirst(player, Dispatchers.Unconfined, longestWaitMs = 20, tell = tell).whileOff(42) { seen += "write" }

    @Test
    fun theAppHearsOfItBeforeThePlayerIsHeld() {
        write { seen += "tell" }
        assertEquals(listOf("tell", "hold 42", "write"), seen)
    }

    @Test
    fun theWriteGoesOnWithoutAnAnswer() {
        write { awaitCancellation() }
        write { throw BridgeError("channel-error", "no screen", null) }
        assertEquals(listOf("hold 42", "write", "hold 42", "write"), seen)
    }
}
