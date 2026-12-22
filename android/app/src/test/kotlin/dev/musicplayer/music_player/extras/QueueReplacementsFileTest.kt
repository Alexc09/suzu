package dev.musicplayer.music_player.extras

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** Android can end the app's process between a queue the car started and the app's next start. */
@RunWith(RobolectricTestRunner::class)
class QueueReplacementsFileTest {
    @get:Rule
    val folder = TemporaryFolder()

    /** The object a new process has. */
    private fun process() = QueueReplacements().apply { keepIn(folder.root) }

    @Test
    fun theLastChangeIsThereAfterTheProcessEndedAndIsTakenOnce() {
        val playlist = QueueReplacement(listOf(3, 1), QueueReplacements.CAR_LIST, QueueList("playlist", "Road trip", 9))
        val first = process()
        first.report(listOf(5), QueueReplacements.CAR_SHUFFLE_ALL)
        first.report(playlist.songIds, playlist.source, playlist.list)
        waitForFile { it.contains("Road trip") }

        val second = process()
        assertEquals(playlist, second.take())
        assertNull(second.take())
        waitForNoFile()
        assertNull(process().take())
    }

    @Test
    fun aListWithNoNameOrIdKeepsNone() {
        process().report(listOf(3), QueueReplacements.CAR_LIST, QueueList("favourites"))
        waitForFile { it.contains("favourites") }
        assertEquals(QueueList("favourites"), process().take()?.list)
    }

    @Test
    fun aChangeTheAppHasIsNotHandedOverAgain() {
        val process = process()
        process.onChanged = { process.clear(it) }
        process.report(listOf(3), QueueReplacements.CAR_SHUFFLE_ALL)
        waitForNoFile()
        assertNull(process().take())
    }

    @Test
    fun aDamagedFileIsNoChange() {
        folder.newFile("queue_replacement.json").writeText("{\"songIds\":")
        assertNull(process().take())
    }

    private fun texts() = folder.root.listFiles().orEmpty().filter { it.extension == "json" }.map { it.readText() }

    private fun waitForFile(isWritten: (String) -> Boolean) = waitUntil { texts().any(isWritten) }

    private fun waitForNoFile() = waitUntil { folder.root.listFiles().orEmpty().isEmpty() }

    private fun waitUntil(condition: () -> Boolean) {
        val endAt = System.nanoTime() + 5_000_000_000
        while (!condition()) {
            check(System.nanoTime() < endAt) { "The file did not change in time" }
            Thread.sleep(5)
        }
    }
}
