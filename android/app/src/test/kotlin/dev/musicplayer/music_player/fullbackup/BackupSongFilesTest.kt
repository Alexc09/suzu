package dev.musicplayer.music_player.fullbackup

import android.app.Application
import android.os.storage.StorageManager
import android.provider.MediaStore
import dev.musicplayer.music_player.songfile.FakeMusicStore
import dev.musicplayer.music_player.songwrite.FileSum
import dev.musicplayer.music_player.songwrite.SongWriteNote
import dev.musicplayer.music_player.songwrite.SongWriteNotes
import dev.musicplayer.music_player.songwrite.SongsBeingWritten
import dev.musicplayer.music_player.tageditor.MediaStoreSongFileStore
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import java.util.concurrent.CancellationException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class BackupSongFilesTest {
    private val app: Application get() = RuntimeEnvironment.getApplication()
    private val content = madeUpBytes(4, 10_000)
    private val beingWritten = SongsBeingWritten()
    private val song = BackupSong(1, "/storage/emulated/0/Music/Suzu/a.mp3", "a")
    private lateinit var store: FakeMusicStore
    private var isCardIn = true
    private val notes = SongWriteNotes(File(app.noBackupFilesDir, "song-writes"))
    private val files by lazy { BackupSongFiles(app.contentResolver, MediaStoreSongFileStore(app.contentResolver, app.getSystemService(StorageManager::class.java)), { isCardIn }, notes, beingWritten) }

    @Before
    fun setUp() {
        store = Robolectric.setupContentProvider(FakeMusicStore::class.java, MediaStore.AUTHORITY)
        store.addFile("a.mp3", content)
    }

    @Test
    fun `reads the song's own file and leaves it as it is`() {
        files.open(song) { false }.use { assertArrayEquals(content, it.input.readBytes()) }
        assertArrayEquals(content, store.filesOnStorage()["a.mp3"])
        assertThrows(FileNotFoundException::class.java) { files.open(BackupSong(9, "/storage/emulated/0/Music/Suzu/none.mp3", "none")) { false } }
    }

    @Test
    fun `a song is deleted only when its storage is there without it`() {
        val gone = song.copy(path = "/storage/1234-ABCD/Music/gone.mp3")
        assertTrue(files.isDeleted(gone))
        isCardIn = false
        assertFalse(files.isDeleted(gone))
        isCardIn = true
        // Back in the phone, and Android has not listed it again yet.
        assertFalse(files.isDeleted(song.copy(path = File.createTempFile("back", ".mp3").apply { deleteOnExit() }.path)))
    }

    /** What an app that was closed while it wrote [song] leaves: the note, and [kept] as the copy of the old song. */
    private fun leaveUnfinishedWrite(kept: ByteArray) {
        val note = SongWriteNote(1, "a.mp3", song.path, FileSum.of(content.inputStream()), FileSum.of(madeUpBytes(6, 9_000).inputStream()))
        notes.originalOf(note).writeBytes(kept)
        notes.write(note)
    }

    private fun read(song: BackupSong) = files.open(song) { false }.use { it.input.readBytes() }

    @Test
    fun `of a song that the app left cut off the whole copy is read, never the cut file`() {
        leaveUnfinishedWrite(kept = content)
        assertArrayEquals("the song is whole", content, read(song))
        store.addFileWithoutRow("a.mp3", madeUpBytes(6, 9_000))
        assertArrayEquals("the new one is whole", madeUpBytes(6, 9_000), read(song))
        store.addFileWithoutRow("a.mp3", madeUpBytes(6, 4_000))
        assertArrayEquals(content, read(song))
        assertArrayEquals("under a new id", content, read(song.copy(mediaStoreId = 9)))
        leaveUnfinishedWrite(kept = content.copyOf(2_000))
        assertThrows(IOException::class.java) { read(song) }
    }

    @Test
    fun `a file that the user copied to the place of a cut off song is read itself`() {
        val ofTheUser = madeUpBytes(9, 5_000)
        leaveUnfinishedWrite(kept = content)
        store.addFileWithoutRow("a.mp3", ofTheUser)
        assertArrayEquals("not sure without the new file", content, read(song))

        notes.newFile(1, "mp3").writeBytes(madeUpBytes(6, 9_000))
        assertArrayEquals(ofTheUser, read(song))
        assertArrayEquals("under a new id", ofTheUser, read(song.copy(mediaStoreId = 9)))
        for (cutOff in listOf(madeUpBytes(6, 9_000).copyOf(4_000), ByteArray(0), madeUpBytes(6, 9_000).copyOf(4_000) + ByteArray(500), content.copyOf(3_000))) {
            store.addFileWithoutRow("a.mp3", cutOff)
            assertArrayEquals("cut off after ${cutOff.size}", content, read(song))
        }
    }

    @Test
    fun `a song whose id went to another file is found by its path, or not opened`() {
        val other = madeUpBytes(8, 3_000)
        store.giveNewId("a.mp3", 7)
        store.addFile("other.mp3", other)
        store.giveNewId("other.mp3", 1)
        assertArrayEquals(content, read(song))
        assertThrows(FileNotFoundException::class.java) { read(song.copy(path = "/storage/emulated/0/Music/Suzu/gone.mp3")) }
        // The same file in other letter cases, and with an accent in the other Unicode form.
        assertArrayEquals(content, read(song.copy(path = "/storage/emulated/0/music/suzu/A.MP3")))
        val composed = "caf\u00e9.mp3"
        val inParts = "cafe\u0301.mp3"
        store.addFile(inParts, other)
        assertArrayEquals(other, read(BackupSong(1, "/storage/emulated/0/Music/Suzu/$composed", "café")))
        store.giveNewId(inParts, 20)
        assertArrayEquals(other, read(BackupSong(20, "/storage/emulated/0/Music/Suzu/$composed", "café")))
    }

    @Test
    fun `waits while the app writes the song, and a stop ends the wait`() {
        val isWriting = CountDownLatch(1)
        val mayEnd = CountDownLatch(1)
        val writer = thread { beingWritten.during(1) { isWriting.countDown(); mayEnd.await() } }
        assertTrue(isWriting.await(5, TimeUnit.SECONDS))
        assertThrows(CancellationException::class.java) { files.open(song) { true } }
        val isOpen = CountDownLatch(1)
        val reader = thread { files.open(song) { false }.use { isOpen.countDown() } }
        assertFalse(isOpen.await(300, TimeUnit.MILLISECONDS))
        mayEnd.countDown()
        assertTrue(isOpen.await(5, TimeUnit.SECONDS))
        listOf(writer, reader).forEach { it.join(5_000) }
        assertEquals(1, store.filesOnStorage().size)
    }
}
