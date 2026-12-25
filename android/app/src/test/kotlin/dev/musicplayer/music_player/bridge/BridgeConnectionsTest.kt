package dev.musicplayer.music_player.bridge

import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Assert.assertThrows
import org.junit.Test

class BridgeConnectionsTest {
    private val connections = BridgeConnections()
    private val closed = mutableListOf<String>()

    @Test
    fun eachBridgeClosesOnceInTheOrderGiven() {
        add("a")
        add("b")
        add("c")
        connections.closeAll()
        connections.closeAll()
        assertEquals(listOf("a off", "a released", "b off", "b released", "c off", "c released"), closed)
    }

    @Test
    fun turnsGoBeforeTheOrderGiven() {
        add("player", ClosingTurn.FIRST, ClosingTurn.PLAYER_RELEASE)
        add("usual")
        add("sound", ClosingTurn.FIRST, ClosingTurn.SOUND_RELEASE)
        connections.closeAll()
        assertEquals(
            listOf("player off", "sound off", "sound released", "usual off", "usual released", "player released"),
            closed,
        )
    }

    @Test
    fun oneThatFailsDoesNotKeepTheOthersOpen() {
        val firstFailure = IllegalStateException("off")
        val secondFailure = IllegalStateException("release")
        connections.add(release = { throw secondFailure }) { throw firstFailure }
        add("b")
        val thrown = assertThrows(IllegalStateException::class.java) { connections.closeAll() }
        assertSame(firstFailure, thrown)
        assertEquals(listOf<Throwable>(secondFailure), thrown.suppressed.toList())
        assertEquals(listOf("b off", "b released"), closed)
    }

    private fun add(name: String, turn: ClosingTurn = ClosingTurn.USUAL, releaseTurn: ClosingTurn = turn) =
        connections.add(turn, releaseTurn, release = { closed += "$name released" }) { closed += "$name off" }
}
