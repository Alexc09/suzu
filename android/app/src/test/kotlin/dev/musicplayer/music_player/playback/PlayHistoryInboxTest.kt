package dev.musicplayer.music_player.playback

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

// Robolectric only for android.util.Log, which the inbox uses for a bad file.
@RunWith(RobolectricTestRunner::class)
class PlayHistoryInboxTest {
    @get:Rule
    val temporaryFolder = TemporaryFolder()

    private var keyCount = 0
    private val folder by lazy { File(temporaryFolder.root, "play-inbox") }
    private val inbox by lazy { PlayHistoryInbox(folder, newKey = { "key-${++keyCount}" }) }

    private fun song(songId: Long, startedAtMs: Long) =
        FinishedSong(songId, startedAtMs, playedMs = 31_000, isCompleted = songId % 2 == 0L)

    @Test
    fun playsWaitOldestFirstUntilConfirmed() {
        inbox.add(song(2, startedAtMs = 2_000))
        inbox.add(song(1, startedAtMs = 1_000))
        inbox.add(song(3, startedAtMs = 3_000))

        assertEquals(listOf(1L, 2L), inbox.waiting(maxCount = 2).map { it.songId })
        inbox.confirm(listOf("key-2"))
        assertEquals(listOf(2L, 3L), inbox.waiting(maxCount = 10).map { it.songId })
    }

    @Test
    fun aPlaySurvivesANewInboxOnTheSameFolder() {
        inbox.add(song(4, startedAtMs = 5_000))
        val afterRestart = PlayHistoryInbox(folder)
        assertEquals(
            listOf(RecordedPlay("key-1", 4, 5_000, 31_000, isCompleted = true)),
            afterRestart.waiting(maxCount = 10),
        )
    }

    @Test
    fun listenersHearEachPlayAfterItIsSaved() {
        val heard = mutableListOf<Int>()
        inbox.addListener { heard += inbox.waiting(maxCount = 10).size }
        inbox.add(song(1, startedAtMs = 1))
        inbox.add(song(2, startedAtMs = 2))
        assertEquals(listOf(1, 2), heard)
    }

    @Test
    fun aBadFileIsSkippedAndTheOthersStillCome() {
        inbox.add(song(1, startedAtMs = 1))
        File(folder, "broken.play").writeText("not a play")
        assertEquals(listOf(1L), inbox.waiting(maxCount = 10).map { it.songId })
    }

    @Test
    fun confirmRefusesAKeyThatCouldLeaveTheFolder() {
        assertThrows(IllegalArgumentException::class.java) { inbox.confirm(listOf("../x")) }
    }

    @Test
    fun anEmptyFolderHasNothingWaiting() {
        assertEquals(emptyList<RecordedPlay>(), inbox.waiting(maxCount = 10))
    }

    @Test
    fun encodeAndDecodeRoundTrip() {
        val play = RecordedPlay("abc-1", 9, 1_765_000_000_000, 45_000, isCompleted = false)
        assertEquals(play, PlayHistoryInbox.decode("abc-1", PlayHistoryInbox.encode(play)))
    }
}
