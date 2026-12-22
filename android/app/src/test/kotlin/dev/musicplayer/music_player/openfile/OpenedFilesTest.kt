package dev.musicplayer.music_player.openfile

import android.content.pm.PackageManager
import android.net.Uri
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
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
        val ids = listOf(files.add(first, hidesDetails = false), files.add(second, hidesDetails = false))
        assertTrue(ids.all(OpenedFiles::isOpenedFile))
        assertEquals(2, ids.toSet().size)
    }

    @Test
    fun theFilePlayingStaysReadableUntilAnotherQueueReplacesIt() {
        val playing = files.add(first, hidesDetails = false)
        files.onQueueSet(listOf(playing))
        val next = files.add(second, hidesDetails = false)
        assertEquals("the first still plays until the queue changes", setOf(first, second), readable)

        files.onQueueSet(listOf(next))
        assertEquals(setOf(second), readable)
        assertNull(files.uriOf(playing))

        files.onQueueSet(listOf(7L))
        assertTrue(readable.isEmpty())
    }

    @Test
    fun theSameFileOpenedAgainStaysReadable() {
        files.onQueueSet(listOf(files.add(first, hidesDetails = false)))
        val again = files.add(first, hidesDetails = false)
        files.onQueueSet(listOf(again))
        assertEquals(setOf(first), readable)
        assertEquals(first, files.uriOf(again))
    }

    @Test
    fun aFileThatTurnedOutToBeALibrarySongIsForgottenWithTheNextOne() {
        files.add(first, hidesDetails = false)
        files.onQueueSet(listOf(7L))
        files.add(second, hidesDetails = false)
        assertEquals(setOf(second), readable)
    }

    @Test
    fun detailsAreHiddenOnlyForTheQueueOfAnUncheckedFile() {
        val librarySong = 7L
        val unchecked = files.add(first, hidesDetails = true)
        files.onQueueStarts(listOf(librarySong), openedFileId = null)
        assertFalse("before: a queue of the app's own", files.hidesDetailsOf(librarySong))

        files.onQueueStarts(listOf(librarySong), openedFileId = unchecked)
        files.onQueueSet(listOf(librarySong))
        assertTrue("during: it was matched to a library song", files.hidesDetailsOf(librarySong))
        assertFalse("a song added to that queue", files.hidesDetailsOf(8L))

        val queue = listOf(librarySong)
        files.onQueueReplaced(queue, queue, openedFileId = null, isPlayed = false)
        assertTrue("the song was trimmed: the same queue, set again", files.hidesDetailsOf(librarySong))
        files.onQueueReplaced(queue, queue, openedFileId = null, isPlayed = true)
        assertFalse("the user plays that song from the library", files.hidesDetailsOf(librarySong))

        files.onQueueStarts(listOf(librarySong), openedFileId = unchecked)
        files.onQueueStarts(listOf(librarySong, 8L), openedFileId = null)
        assertFalse("after: the user plays it from the library", files.hidesDetailsOf(librarySong))

        val checked = files.add(second, hidesDetails = false)
        files.onQueueStarts(listOf(checked), openedFileId = checked)
        assertFalse(files.hidesDetailsOf(checked))
        files.onQueueStarts(listOf(librarySong), openedFileId = unchecked)
        assertTrue("a file already forgotten is not known to be checked", files.hidesDetailsOf(librarySong))
    }

    @Test
    fun anUncheckedFileStaysHiddenWhenTheSongPlayingBeforeItIsDeleted() {
        val unchecked = files.add(first, hidesDetails = true)
        files.onQueueReplaced(emptyList(), listOf(unchecked), openedFileId = unchecked, isPlayed = true)
        files.onQueueSet(listOf(unchecked))

        // The user queued songs 7 and 8 around it; song 7 played and was deleted.
        files.onQueueReplaced(listOf(7L, unchecked, 8L), listOf(unchecked, 8L), openedFileId = null, isPlayed = true)
        files.onQueueSet(listOf(unchecked, 8L))

        assertTrue(files.hidesDetailsOf(unchecked))
        assertFalse(files.hidesDetailsOf(8L))
        assertEquals("it can still be played", first, files.uriOf(unchecked))
    }

    @Test
    fun onlyAddressesThisAppReadsByItselfNeedTheSenderChecked() {
        val picked = listOf(Uri.parse("content://com.example.docs/tree/primary%3AMusic"))
        fun needsCheck(uri: String) = OpenedFileSender.canReadWithoutSender(Uri.parse(uri), picked)
        assertTrue(needsCheck("content://media/external/audio/media/42"))
        assertTrue(needsCheck("content://10@media/external/audio/media/42"))
        assertTrue(needsCheck("content://com.example.docs/tree/primary%3AMusic/document/primary%3AMusic%2Fa.mp3"))
        assertFalse(needsCheck("content://com.example.docs/document/primary%3AMusic%2Fa.mp3"))
        assertFalse(needsCheck("content://com.example.docs/tree/primary%3AMusic2/document/primary%3AMusic2%2Fa.mp3"))
        assertFalse(needsCheck("content://com.example.chat/voice/1"))
    }

    @Test
    fun androidsAnswerAboutTheSender() {
        assertEquals(SenderAccess.ALLOWED, OpenedFileSender.answerOf { PackageManager.PERMISSION_GRANTED })
        assertEquals(SenderAccess.REFUSED, OpenedFileSender.answerOf { PackageManager.PERMISSION_DENIED })
        assertEquals(SenderAccess.UNKNOWN, OpenedFileSender.answerOf { throw IllegalArgumentException() })
        assertEquals(SenderAccess.UNKNOWN, OpenedFileSender.answerOf { throw SecurityException() })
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
