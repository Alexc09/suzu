package dev.musicplayer.music_player.songfile

import android.net.Uri
import android.provider.DocumentsContract
import dev.musicplayer.music_player.system.ExportFolderPaths
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.io.File
import java.io.IOException

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongFileRoomTest {
    private val privateFolder = File("/data/app/no_backup/song-file")
    private var phoneFree: Long? = 1000 * MB
    private var cardFree: Long? = 1000 * MB
    private var mounts = "/dev/fuse /storage/1234-ABCD fuse rw 0 0\n/dev/block/vold /mnt/media_rw/1234-ABCD vfat rw 0 0"

    private fun check(bytes: Long, treeUri: Uri?) = SongFileRoom(
        privateFolder,
        freeBytesIn = { if (it.path == "/storage/1234-ABCD") cardFree else phoneFree },
        mounts = { mounts },
    ).check(bytes, treeUri)

    private fun tree(id: String, authority: String = ExportFolderPaths.EXTERNAL_STORAGE_AUTHORITY): Uri =
        DocumentsContract.buildTreeDocumentUri(authority, id)

    private val card = tree("1234-ABCD:Songs")

    @Test
    fun onThePhoneTheFileNeedsItsSizeTwice() {
        val needed = 2 * 14 * MB + SongFileRoom.SPARE_BYTES
        val phoneFolders = listOf(null, tree("primary:Songs"), tree("home:"), tree("raw:1", DOWNLOADS))
        for (folder in phoneFolders) {
            phoneFree = needed
            assertEquals(SongFileRoomCheck(needed, needed, null), check(14 * MB, folder))
            phoneFree = needed - 1
            assertEquals(SongFileProblem.NO_SPACE, check(14 * MB, folder).problem)
        }
    }

    @Test
    fun aCardNeedsItOnceAndThePhoneStillTwice() {
        val onCard = 14 * MB + SongFileRoom.SPARE_BYTES
        val onPhone = 2 * 14 * MB + SongFileRoom.SPARE_BYTES
        cardFree = onCard
        assertEquals(SongFileRoomCheck(onCard, onCard, null), check(14 * MB, card))
        cardFree = onCard - 1
        assertEquals(SongFileRoomCheck(onCard, onCard - 1, SongFileProblem.NO_SPACE), check(14 * MB, card))
        cardFree = 1000 * MB
        phoneFree = onPhone - 1
        assertEquals(SongFileRoomCheck(onPhone, onPhone - 1, SongFileProblem.NO_SPACE), check(14 * MB, card))
    }

    @Test
    fun aFileWrittenOnceNeedsOnlyItsOwnStorage() {
        fun once(bytes: Long, treeUri: Uri) = SongFileRoom(
            privateFolder,
            freeBytesIn = { if (it.path == "/storage/1234-ABCD") cardFree else phoneFree },
            mounts = { mounts },
        ).checkWrittenOnce(bytes, treeUri)
        val needed = 14 * MB + SongFileRoom.SPARE_BYTES
        cardFree = needed
        phoneFree = 0
        assertEquals(SongFileRoomCheck(needed, needed, null), once(14 * MB, card))
        val onPhone = 14 * MB + 500 * MB
        for (folder in listOf(tree("primary:Songs"), tree("home:"), tree("raw:1", DOWNLOADS))) {
            phoneFree = onPhone - 1
            assertEquals(SongFileRoomCheck(onPhone, onPhone - 1, SongFileProblem.NO_SPACE), once(14 * MB, folder))
            phoneFree = onPhone
            assertEquals(SongFileRoomCheck(onPhone, onPhone, null), once(14 * MB, folder))
        }
        assertEquals("a cloud folder", SongFileRoomCheck(needed, null, null), once(14 * MB, tree("x", "com.cloud")))
        cardFree = Long.MAX_VALUE
        assertNull(once(SongFileRoom.MAX_FAT_FILE_BYTES, card).problem)
        assertEquals(SongFileProblem.TOO_LARGE, once(SongFileRoom.MAX_FAT_FILE_BYTES + 1, card).problem)
        mounts = mounts.replace("vfat", "exfat")
        assertNull(once(SongFileRoom.MAX_FAT_FILE_BYTES + 1, card).problem)
    }

    @Test
    fun aCloudFolderNeedsTheRoomOnThePhone() {
        phoneFree = 2 * 14 * MB + SongFileRoom.SPARE_BYTES - 1
        assertEquals(SongFileProblem.NO_SPACE, check(14 * MB, tree("cloud", "some.cloud")).problem)
    }

    @Test
    fun aStorageThatDoesNotSayIsNotInTheWay() {
        phoneFree = null
        assertNull(check(14 * MB, null).freeBytes)
        assertNull(check(14 * MB, null).problem)
        assertNull(check(14 * MB, tree("cloud", "some.cloud")).problem)
    }

    @Test
    fun aFatCardHoldsNoFileOf4Gb() {
        phoneFree = 100_000 * MB
        cardFree = 100_000 * MB
        assertNull(check(SongFileRoom.MAX_FAT_FILE_BYTES, card).problem)
        assertEquals(SongFileProblem.TOO_LARGE, check(4096 * MB, card).problem)
        assertNull("The phone's own storage", check(4096 * MB, null).problem)
        mounts = mounts.replace("vfat", "exfat")
        assertNull("Another format", check(4096 * MB, card).problem)
    }

    @Test
    fun anUnreadableMountListIsNotInTheWay() {
        val room = SongFileRoom(privateFolder, { null }, { throw IOException("Not allowed") })
        assertNull(room.check(4096 * MB, card).problem)
    }

    private companion object {
        const val MB = 1024L * 1024
        const val DOWNLOADS = "com.android.providers.downloads.documents"
    }
}
