package dev.musicplayer.music_player.songwrite

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File

/** The app may end at any moment of a write: the song or a whole copy of it must always be there. */
class SafeSongWriteTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val original = ByteArray(5000) { it.toByte() }
    private val new = ByteArray(3000) { (it * 7).toByte() }
    private val store = FakeSongFileStore(original)
    private val rescued = FakeRescuedSongs()
    private var dir = File("")
    private var canSeeSongs = true

    private fun songWrite(): SafeSongWrite {
        if (dir.path.isEmpty()) dir = temp.newFolder("notes")
        return SafeSongWrite(store, SongWriteNotes(dir), rescued) { canSeeSongs }
    }

    private fun write(bytes: ByteArray = new) = songWrite().write(store.find(store.mediaStoreId)!!) {
        temp.newFile().apply { writeBytes(bytes) }
    }

    /** Ends the app half-way; the next start finds what was on the disk at that moment. */
    private fun killWhileWriting(bytes: ByteArray = new) {
        val disk = File(temp.newFolder(), "disk")
        store.onKilledHalfway = { dir.copyRecursively(disk) }
        try {
            write(bytes)
        } catch (e: AppKilled) {
            dir = disk
        }
    }

    private fun keptCopies() = dir.listFiles()!!.filter { "original" in it.name }.map { it.readBytes() }

    @Test
    fun aSavedSongLeavesNoCopy() {
        assertEquals(SongWriteResult.Saved, write())
        assertArrayEquals(new, store.bytes)
        assertEquals(emptyList<String>(), dir.list()!!.toList())
    }

    @Test
    fun theAppEndsWhileWriting_theNextStartOffersTheOldSongAndPutsItBack() {
        killWhileWriting()
        assertEquals(1500, store.bytes.size)
        val broken = songWrite().findBroken().single()
        assertEquals("song.mp3", broken.displayName)
        assertEquals(SongWriteResult.LeftAsItWas, songWrite().putBack(broken.mediaStoreId).result)
        assertArrayEquals(original, store.bytes)
        assertTrue(dir.list()!!.isEmpty())
    }

    @Test
    fun anotherSaveOfABrokenSongIsRefusedAndKeepsTheGoodCopy() {
        killWhileWriting()
        assertEquals(SongWriteResult.BrokenEarlier, write())
        assertArrayEquals(original, keptCopies().single())
        assertEquals(1, songWrite().findBroken().size)
    }

    @Test
    fun aSongThatIsWholeAfterAllIsTidiedUpWithoutAsking() {
        for (whole in listOf(original, new)) {
            store.bytes = original
            killWhileWriting()
            store.bytes = whole
            assertTrue(songWrite().findBroken().isEmpty())
            assertTrue(dir.list()!!.isEmpty())
            assertArrayEquals(whole, store.bytes)
        }
    }

    @Test
    fun theAppEndsWhilePuttingBack_theCopyStaysForTheNextTry() {
        killWhileWriting()
        val disk = File(temp.newFolder(), "disk")
        store.onKilledHalfway = { dir.copyRecursively(disk) }
        try {
            songWrite().putBack(store.mediaStoreId)
        } catch (e: AppKilled) {
            dir = disk
        }
        assertEquals(2500, store.bytes.size)
        assertEquals(SongWriteResult.LeftAsItWas, songWrite().putBack(store.mediaStoreId).result)
        assertArrayEquals(original, store.bytes)
    }

    @Test
    fun noAccessKeepsTheCopy() {
        killWhileWriting()
        store.denyWrite = true
        assertEquals(SongWriteResult.AccessDenied, songWrite().putBack(store.mediaStoreId).result)
        assertArrayEquals(original, keptCopies().single())
    }

    @Test
    fun aSongOnACardThatIsOutWaits() {
        killWhileWriting()
        store.isPresent = false
        store.isWritable = false
        assertTrue(songWrite().findBroken().isEmpty())
        store.isPresent = true
        store.isWritable = true
        assertEquals(1, songWrite().findBroken().size)
    }

    /** Android hides every song then, as if its file were gone. */
    @Test
    fun withoutTheMusicPermissionASongWaits() {
        killWhileWriting()
        canSeeSongs = false
        store.isPresent = false
        assertTrue(songWrite().findBroken().isEmpty())
        assertEquals(SongWriteResult.AccessDenied, songWrite().putBack(store.mediaStoreId).result)
        assertTrue(rescued.songs.isEmpty())
        canSeeSongs = true
        store.isPresent = true
        assertEquals(1, songWrite().findBroken().size)
        assertEquals(SongWriteResult.LeftAsItWas, songWrite().putBack(store.mediaStoreId).result)
        assertArrayEquals(original, store.bytes)
    }

    @Test
    fun anotherFileWithTheSongsIdIsNeverWrittenOver() {
        killWhileWriting()
        store.displayName = "other.mp3"
        val other = ByteArray(10)
        store.bytes = other
        assertEquals(SongWriteResult.Broken("Music/Rescued songs/song.mp3"), songWrite().putBack(store.mediaStoreId).result)
        assertArrayEquals(other, store.bytes)
        assertArrayEquals(original, rescued.songs["song.mp3"])
        assertTrue(dir.list()!!.isEmpty())
    }

    @Test
    fun aFileTheUserCopiedToTheSongsPlaceIsSavedBeforeTheOldSongGoesBack() {
        killWhileWriting()
        val users = ByteArray(1500) { 3 }
        store.bytes = users
        // The user is told where their file went.
        assertEquals(PutBack(SongWriteResult.LeftAsItWas, "Music/Rescued songs/song.mp3"), songWrite().putBack(store.mediaStoreId))
        assertArrayEquals(original, store.bytes)
        assertArrayEquals(users, rescued.songs["song.mp3"])
        assertTrue(dir.list()!!.isEmpty())
    }

    @Test
    fun aFileTheUserCopiedThatCanNotBeSavedStays() {
        killWhileWriting()
        val users = new + 9
        store.bytes = users
        rescued.isFull = true
        assertEquals(SongWriteResult.Broken(null), songWrite().putBack(store.mediaStoreId).result)
        assertArrayEquals(users, store.bytes)
        assertArrayEquals(original, keptCopies().single())
    }

    @Test
    fun whatACutOffWriteLeftIsNotSaved() {
        for (left in listOf(ByteArray(0), new.copyOf(1), new.copyOf(2999), original.copyOf(4000), new.copyOf(1000) + ByteArray(500))) {
            store.bytes = original
            killWhileWriting()
            store.bytes = left
            assertEquals(PutBack(SongWriteResult.LeftAsItWas), songWrite().putBack(store.mediaStoreId))
            assertArrayEquals(original, store.bytes)
        }
        assertTrue(rescued.songs.isEmpty())
    }

    @Test
    fun withoutTheNewFileAnUnknownRestIsSaved() {
        // As a write of an older version of the app left it.
        killWhileWriting()
        assertTrue(File(dir, "42.new.mp3").delete())
        val left = store.bytes
        assertEquals(SongWriteResult.LeftAsItWas, songWrite().putBack(store.mediaStoreId).result)
        assertArrayEquals(left, rescued.songs["song.mp3"])
    }

    /** As an older version of the app left it: no new file next to the note. */
    private fun killOldVersionWhileWriting(bytes: ByteArray) {
        killWhileWriting(bytes)
        assertTrue(File(dir, "42.new.mp3").delete())
    }

    /** New tags before the same sound, as in a FLAC, Ogg or Opus file. */
    private val newTags = ByteArray(700) { 77 } + original.copyOfRange(500, 5000)

    @Test
    fun aSongCutOffByAnOlderVersionGoesBackWithFullStorage() {
        rescued.isFull = true
        for (left in listOf(newTags.copyOf(2600), newTags.copyOf(700), newTags.copyOf(5199), newTags.copyOf(2600) + ByteArray(900))) {
            store.bytes = original
            killOldVersionWhileWriting(newTags)
            store.bytes = left
            assertEquals(PutBack(SongWriteResult.LeftAsItWas), songWrite().putBack(store.mediaStoreId))
            assertArrayEquals(original, store.bytes)
            assertTrue(dir.list()!!.isEmpty())
        }
    }

    @Test
    fun afterAnOlderVersionAFileThatMayBeTheUsersIsNeverWrittenOverWithoutACopy() {
        rescued.isFull = true
        val otherTags = newTags.copyOf(2600).also { it[10] = 78 }
        val anotherCut = newTags.copyOf(700) + original.copyOfRange(900, 2000)
        // Cut off inside the tags: the old file does not hold the rest, so nothing proves it.
        val insideTheTags = newTags.copyOf(300)
        for (users in listOf(otherTags, anotherCut, insideTheTags, newTags + 1, ByteArray(1500) { 3 })) {
            store.bytes = original
            killOldVersionWhileWriting(newTags)
            store.bytes = users
            assertEquals(PutBack(SongWriteResult.Broken(null)), songWrite().putBack(store.mediaStoreId))
            assertArrayEquals(users, store.bytes)
            assertArrayEquals(original, keptCopies().single())
        }
    }

    @Test
    fun refusedTriesMakeNoCopiesOfTheUsersFile() {
        killWhileWriting()
        val users = ByteArray(1500) { 3 }
        store.bytes = users
        store.denyWrite = true
        repeat(3) { assertEquals(PutBack(SongWriteResult.AccessDenied), songWrite().putBack(store.mediaStoreId)) }
        assertTrue(rescued.songs.isEmpty())
        assertArrayEquals(users, store.bytes)
        store.denyWrite = false
        songWrite().putBack(store.mediaStoreId)
        assertArrayEquals(users, rescued.songs.values.single())
        assertArrayEquals(original, store.bytes)
    }

    @Test
    fun theUsersFileIsSavedBeforeTheFirstByteIsWritten() {
        killWhileWriting()
        val users = ByteArray(1500) { 3 }
        store.bytes = users
        store.overwriteCount = 0
        store.failNextOverwriteHalfway = true
        assertEquals(
            PutBack(SongWriteResult.Broken("Music/Rescued songs/song (1).mp3"), "Music/Rescued songs/song.mp3"),
            songWrite().putBack(store.mediaStoreId),
        )
        assertArrayEquals(users, rescued.songs["song.mp3"])
        assertArrayEquals(original, rescued.songs["song (1).mp3"])
    }

    @Test
    fun othersAreOffTheFileWhileTheOldSongGoesBack() {
        killWhileWriting()
        val writesBefore = store.overwriteCount
        var seen = -1
        val users = object : SongFileUsers {
            override fun <T> whileOff(mediaStoreId: Long, write: () -> T): T {
                seen = store.overwriteCount
                return write()
            }
        }
        songWrite().putBack(store.mediaStoreId, users)
        assertEquals(writesBefore, seen)
        assertArrayEquals(original, store.bytes)
    }

    @Test
    fun theSongIsFoundUnderANewId() {
        killWhileWriting()
        val notedId = store.mediaStoreId
        store.mediaStoreId = 99
        assertEquals(99L, songWrite().songToPutBack(notedId)!!.mediaStoreId)
        assertEquals(SongWriteResult.LeftAsItWas, songWrite().putBack(notedId).result)
        assertArrayEquals(original, store.bytes)
    }

    @Test
    fun aCopyWithoutAWholeNoteIsALeftover() {
        songWrite()
        File(dir, "42.original.mp3").writeBytes(original)
        File(dir, "42.note").writeBytes(byteArrayOf(0, 0, 1))
        assertTrue(songWrite().findBroken().isEmpty())
        assertTrue(dir.list()!!.isEmpty())
        assertArrayEquals(original, store.bytes)
    }

    @Test
    fun twoRescuedSongsOfOneNameAreBothKept() {
        repeat(2) {
            store.bytes = original + it.toByte()
            store.overwriteCount = 0
            store.failNextOverwriteHalfway = true
            store.failAllOverwritesAfterFirst = true
            val name = if (it == 0) "song.mp3" else "song (1).mp3"
            assertEquals(SongWriteResult.Broken("Music/Rescued songs/$name"), write())
            assertArrayEquals(original + it.toByte(), rescued.songs[name])
        }
        assertTrue(dir.list()!!.isEmpty())
    }

    @Test
    fun aCopyThatCanNotBeRescuedIsOfferedAtTheNextStart() {
        rescued.isFull = true
        store.failNextOverwriteHalfway = true
        store.failAllOverwritesAfterFirst = true
        assertEquals(SongWriteResult.Broken(null), write())
        assertArrayEquals(original, keptCopies().single())
        assertEquals(1, songWrite().findBroken().size)
    }
}
