package dev.musicplayer.music_player.openfile

import android.net.Uri
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** The right to read an opened file must last as long as it may play, and no longer. */
@RunWith(RobolectricTestRunner::class)
class OpenedFilesTest {
    private val readable = mutableSetOf<Uri>()
    private val files = OpenedFiles(
        object : FileAccess {
            override fun keep(uri: Uri) {
                readable += uri
            }

            override fun giveBack(uri: Uri) {
                readable -= uri
            }
        },
    )
    private val first = Uri.parse("content://com.example.files/1")
    private val second = Uri.parse("content://com.example.files/2")

    @Test
    fun aFileNeverHasTheIdOfALibrarySong() {
        val ids = listOf(files.add(first), files.add(second))
        assertTrue(ids.all(OpenedFiles::isOpenedFile))
        assertEquals(2, ids.toSet().size)
    }

    @Test
    fun theFilePlayingStaysReadableUntilAnotherQueueReplacesIt() {
        val playing = files.add(first)
        files.onQueueSet(listOf(playing))
        val next = files.add(second)
        assertEquals("the first still plays until the queue changes", setOf(first, second), readable)

        files.onQueueSet(listOf(next))
        assertEquals(setOf(second), readable)
        assertNull(files.uriOf(playing))

        files.onQueueSet(listOf(7L))
        assertTrue(readable.isEmpty())
    }

    @Test
    fun theSameFileOpenedAgainStaysReadable() {
        files.onQueueSet(listOf(files.add(first)))
        val again = files.add(first)
        files.onQueueSet(listOf(again))
        assertEquals(setOf(first), readable)
        assertEquals(first, files.uriOf(again))
    }

    @Test
    fun aFileThatTurnedOutToBeALibrarySongIsForgottenWithTheNextOne() {
        files.add(first)
        files.onQueueSet(listOf(7L))
        files.add(second)
        assertEquals(setOf(second), readable)
    }

    @Test
    fun theMediaStoreIdIsReadOnlyFromMediaStoreAddresses() {
        fun id(uri: String) = OpenedFileReader.mediaStoreIdOf(Uri.parse(uri))
        assertEquals(42L, id("content://media/external/audio/media/42"))
        assertEquals(42L, id("content://media/external_primary/file/42"))
        assertNull("another set of ids", id("content://media/internal/audio/media/42"))
        assertNull("another Android user's", id("content://10@media/external/audio/media/42"))
        assertNull(id("content://media/external/audio/albums/42"))
        assertNull(id("content://com.example.files/external/audio/media/42"))
    }
}
