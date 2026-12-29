package dev.musicplayer.music_player.fullbackup

import android.app.Application
import android.net.Uri
import dev.musicplayer.music_player.songfile.SongFileRoom
import java.io.File
import java.io.IOException
import java.util.zip.ZipFile
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class FullBackupOpenerTest {
    private val app: Application get() = RuntimeEnvironment.getApplication()
    private val phone = "/storage/emulated/0"
    private val cacheFolder get() = File(app.cacheDir, "full-backup-restore")
    private val one = madeUpSong(1)

    private fun open(zip: ByteArray, present: List<PresentFile> = emptyList(), freeBytes: Long? = null): PickedBackup =
        FullBackupOpener(
            RESTORE_LIMITS,
            SongRestoreNotes(app, "run"),
            SongFileRoom(app.filesDir, freeBytesIn = { freeBytes }),
            openZip = { BytesChannel(zip) },
            filesOnPhone = { present },
            placementOf = { MusicPlacement(it, phone, MusicPlacement.soundFoldersOf(34), SongContent::nameOnPhone) },
        ).open(Uri.EMPTY)

    private fun smallZips() = cacheFolder.listFiles().orEmpty().toList()

    @Test
    fun `what a picked file is`() {
        val full = fullBackup(listOf("$phone/Music/one.mp3" to one))
        assertTrue(open(full) is PickedBackup.Full)
        smallZips().forEach { it.delete() }
        val others = mapOf(
            javaZip(SMALL_FILES) to PickedBackup.Small,
            javaZip(mapOf("photo.jpg" to one)) to PickedBackup.NoBackup,
            ByteArray(500) to PickedBackup.NoBackup,
            ByteArray(0) to PickedBackup.NoBackup,
            full.copyOf(full.size / 2) to PickedBackup.Damaged,
            fullBackup(listOf("$phone/Music/one.mp3" to one), smallFiles = emptyMap()) to PickedBackup.Damaged,
            fullBackup(listOf("$phone/Music/one.mp3" to one), damaged = setOf("backup.json")) to PickedBackup.Damaged,
            fullBackup(listOf("$phone/Music/one.mp3" to one), damaged = setOf(MusicList.FILE_NAME)) to PickedBackup.Damaged,
            javaZip(SMALL_FILES + (MusicList.FILE_NAME to """{"version": 2, "songs": []}""".toByteArray())) to PickedBackup.NewerVersion,
            javaZip(SMALL_FILES + (MusicList.FILE_NAME to ByteArray(200_000) { ' '.code.toByte() })) to PickedBackup.Damaged,
        )
        for ((zip, expected) in others) assertEquals(expected, open(zip))
        assertEquals("A small zip is left", emptyList<File>(), smallZips())
    }

    @Test
    fun `the small zip has the app's own files, without one that is damaged or too large`() {
        val small = SMALL_FILES + mapOf("chords.json" to madeUpBytes(3, 6_000), "embeddings.bin" to madeUpBytes(4, 4_000))
        val opened = open(fullBackup(listOf("$phone/Music/one.mp3" to one), small, damaged = setOf("embeddings.bin"))) as PickedBackup.Full
        assertEquals(setOf("chords.json", "embeddings.bin"), opened.damagedFiles)
        assertEquals(listOf(opened.smallZip), smallZips())
        ZipFile(opened.smallZip).use { zip ->
            assertEquals(SMALL_FILES.keys, zip.entries().asSequence().map { it.name }.toSet())
            for ((name, bytes) in SMALL_FILES) assertArrayEquals(bytes, zip.getInputStream(zip.getEntry(name)).readBytes())
        }
    }

    @Test
    fun `counts every song of the zip once`() {
        val songs = listOf(
            "$phone/Music/new.mp3" to one,
            "$phone/Songs/moved.mp3" to madeUpSong(2),
            "$phone/Music/here.mp3" to madeUpSong(3),
            "$phone/Music/blocked.mp3" to madeUpSong(4),
            "/storage/1A2B-3C4D/Music/new.mp3" to one,
            "$phone/Music/program.apk" to madeUpSong(5),
            "$phone/Music/program.mp3" to "PK\u0003\u0004".toByteArray() + madeUpBytes(6, 100_000),
            "$phone/Music/lost.mp3" to madeUpSong(7),
            "$phone/Music/other size.mp3" to madeUpSong(8),
            "$phone/Music/other checksum.mp3" to madeUpSong(9),
        )
        val zip = fullBackup(songs, changeList = { list ->
            list.copy(
                songs = list.songs.map {
                    when (it.fileName) {
                        "lost.mp3" -> it.copy(entry = "music/Music/nowhere.mp3", fileName = "nowhere.mp3")
                        "other size.mp3" -> it.copy(sizeBytes = 5)
                        "other checksum.mp3" -> it.copy(crc32 = 5)
                        else -> it
                    }
                } + list.songs[0].copy(entry = "music/../../data/x.mp3", relativePath = "../../data/", fileName = "x.mp3"),
            )
        })
        val present = listOf(PresentFile("$phone/Music/here.mp3", 300_000), PresentFile("$phone/Music/blocked.mp3", 7))
        val counts = (open(zip, present, freeBytes = 1_000) as PickedBackup.Full).counts
        val spare = SongFileRoom.SPARE_BYTES
        assertEquals(
            RestoreCounts(
                toAdd = 2, hereAlready = 1, inTheWay = 1, twins = 1, notRestorable = 6, toOtherFolder = 1,
                songBytes = 600_000, neededBytes = 600_000 + spare, freeBytes = 1_000,
            ),
            counts,
        )
        assertTrue(!counts.hasRoom)
        // On the phone already, whatever the zip has of it.
        val damagedButHere = open(zip, present + PresentFile("$phone/Music/other checksum.mp3", 300_000)) as PickedBackup.Full
        assertEquals(listOf(2, 5), damagedButHere.counts.run { listOf(hereAlready, notRestorable) })
        // Nothing to add needs no room.
        assertTrue((open(fullBackup(songs.subList(2, 3)), present, freeBytes = 0) as PickedBackup.Full).counts.hasRoom)
    }

    @Test
    fun `a file that is read from front to back is told apart from a damaged one`() {
        val pipe = object : java.nio.channels.SeekableByteChannel by BytesChannel(ByteArray(9)) {
            override fun position(newPosition: Long) = throw IOException("Illegal seek")
        }
        val opener = FullBackupOpener(RESTORE_LIMITS, SongRestoreNotes(app), SongFileRoom(app.filesDir), { pipe }, { emptyList() })
        assertEquals(PickedBackup.NotSeekable, opener.open(Uri.EMPTY))
    }

    @Test
    fun `room for lyrics counts, but never keeps the songs away`() {
        val paths = listOf("$phone/Music/new.mp3", "$phone/Music/here.mp3", "$phone/Music/blocked.mp3")
        val songs = paths.mapIndexed { index, path -> path to madeUpSong(index) }
        val zip = fullBackup(songs, lyrics = paths.associateWith { "[00:01.00]x".toByteArray() })
        val present = listOf(PresentFile(paths[1], 300_000), PresentFile(paths[2], 7))
        fun counts(freeBytes: Long?) = (open(zip, present, freeBytes) as PickedBackup.Full).counts
        val forSongs = 300_000 + SongFileRoom.SPARE_BYTES
        val lyricsBytes = 2 * "[00:01.00]x".length
        for (free in listOf(null, forSongs + lyricsBytes)) {
            assertEquals(300_000L to forSongs + lyricsBytes, counts(free).run { songBytes to neededBytes })
            assertTrue(counts(free).hasRoom)
        }
        assertEquals(forSongs to true, counts(forSongs).run { neededBytes to hasRoom })
        assertEquals(forSongs to false, counts(forSongs - 1).run { neededBytes to hasRoom })
    }
}
