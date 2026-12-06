package dev.musicplayer.music_player.extras

import dev.musicplayer.music_player.car.CarTestKit
import dev.musicplayer.music_player.widget.WidgetShuffleAll
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class QueueReplacementsTest {
    private val replacements = QueueReplacements()

    @Test
    fun aChangeWithNobodyListeningWaitsForTheAppsStartUpAndIsTakenOnce() {
        replacements.report(listOf(3, 1, 2), QueueReplacements.WIDGET_SHUFFLE_ALL)

        assertEquals(QueueReplacement(listOf(3, 1, 2), "widgetShuffleAll"), replacements.take())
        assertNull(replacements.take())
    }

    @Test
    fun aRunningAppIsToldAtOnceAndKeepsTheChangeUntilItClearsIt() {
        val told = mutableListOf<QueueReplacement>()
        replacements.onChanged = { told += it }

        replacements.report(listOf(1, 2), QueueReplacements.CAR_SHUFFLE_ALL)

        assertEquals(listOf(QueueReplacement(listOf(1, 2), "carShuffleAll")), told)
        // Delivered: nothing is left for the next start.
        replacements.clear(told.single())
        assertNull(replacements.take())
    }

    @Test
    fun clearingAnOlderChangeKeepsANewerOne() {
        replacements.report(listOf(1), QueueReplacements.CAR_SHUFFLE_ALL)
        val older = requireNotNull(replacements.take())
        replacements.report(listOf(2), QueueReplacements.WIDGET_SHUFFLE_ALL)

        replacements.clear(older)

        assertEquals(listOf(2L), replacements.take()?.songIds)
    }

    @Test
    fun theWidgetsShuffleAllPutsEverySongInTheQueueAndTellsTheApp() {
        var queue: List<Long> = emptyList()

        val started = WidgetShuffleAll.start(
            songs = CarTestKit.songs,
            replaceQueue = { queue = it.map { song -> song.id } },
            replacements = replacements,
        )

        assertTrue(started)
        assertEquals(CarTestKit.songs.map { it.id }.toSet(), queue.toSet())
        val change = requireNotNull(replacements.take())
        assertEquals(QueueReplacements.WIDGET_SHUFFLE_ALL, change.source)
        assertEquals("the app hears the order the player has", queue, change.songIds)
    }

    @Test
    fun withNoSongsNothingChangesAndTheAppIsNotTold() {
        val started = WidgetShuffleAll.start(emptyList(), replaceQueue = { throw AssertionError("no queue") }, replacements = replacements)

        assertFalse(started)
        assertNull(replacements.take())
    }
}
