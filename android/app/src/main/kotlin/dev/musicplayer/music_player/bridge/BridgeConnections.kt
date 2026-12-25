package dev.musicplayer.music_player.bridge

/**
 * The bridges of one Flutter engine. Whoever sets a bridge up says here at once how it is taken down, so neither half
 * can be forgotten. Used on the main thread only.
 */
class BridgeConnections {
    private class Step(val turn: ClosingTurn, val run: () -> Unit)

    private val steps = mutableListOf<Step>()

    /**
     * [disconnect] takes the bridge off the messenger, [release] ends what it still runs or listens to. [closeAll] does
     * both in [turn]; a [release] that must wait for other bridges has its own [releaseTurn].
     */
    fun add(
        turn: ClosingTurn = ClosingTurn.USUAL,
        releaseTurn: ClosingTurn = turn,
        release: () -> Unit = {},
        disconnect: () -> Unit,
    ) {
        steps += Step(turn, disconnect)
        steps += Step(releaseTurn, release)
    }

    /**
     * Closes every bridge once: by turn, and within a turn in the order they were added. One that fails does not keep
     * the others open; the first failure is thrown at the end.
     */
    fun closeAll() {
        // sortedBy keeps the order of equal turns.
        val inOrder = steps.sortedBy { it.turn }
        steps.clear()
        val failures = inOrder.mapNotNull { step -> runCatching(step.run).exceptionOrNull() }
        val first = failures.firstOrNull() ?: return
        failures.drop(1).filter { it !== first }.forEach(first::addSuppressed)
        throw first
    }
}

/** When a bridge closes. The bridges are not closed in the order they start; a new one is fine with [USUAL]. */
enum class ClosingTurn {
    FIRST,
    SOUND_RELEASE,
    TAG_EDITOR,
    SONG_TRASH,
    SONG_RESCUE,
    CHORDS,
    TRIM,
    USUAL,
    QUEUE_EDIT,
    ANALYSIS_RELEASE,

    /** Last. Releasing the controller does not stop playback: the service keeps the player. */
    PLAYER_RELEASE,
}
