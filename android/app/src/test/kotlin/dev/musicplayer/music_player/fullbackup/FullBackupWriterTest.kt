package dev.musicplayer.music_player.fullbackup

import dev.musicplayer.music_player.lyrics.LrcFileSource
import dev.musicplayer.music_player.songfile.SongStamp
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.nio.ByteBuffer
import java.nio.channels.SeekableByteChannel
import java.util.concurrent.CancellationException
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class FullBackupWriterTest {
    @get:Rule val folder = TemporaryFolder()

    private val smallFiles = linkedMapOf(
        "backup.json" to madeUpBytes(1, 70_000),
        "analysis.json" to madeUpBytes(2, 300_000),
        "embeddings.bin" to madeUpBytes(3, 10),
        "chords.json" to ByteArray(0),
    )
    private val content = madeUpBytes(9, 5_000)

    /** Closed songs, by title: every opened one must end up here. */
    private val closed = ArrayList<String>()

    private inner class MadeUpSong(
        private val title: String,
        override val input: InputStream,
        private val stamps: Iterator<SongStamp>,
    ) : OpenBackupSong {
        override fun stamp() = stamps.next()
        override fun close() {
            closed += title
        }
    }

    private fun opened(
        song: BackupSong,
        bytes: InputStream = ByteArrayInputStream(content),
        before: SongStamp = SongStamp(content.size.toLong(), 1),
        after: SongStamp = before,
    ): OpenBackupSong = MadeUpSong(song.title, bytes, listOf(before, after).iterator())

    private fun smallZip(files: Map<String, ByteArray> = smallFiles): File = folder.newFile().apply { writeBytes(javaZip(files)) }

    private fun songs(vararg titles: String) = titles.mapIndexed { index, title -> BackupSong(index.toLong(), "/storage/emulated/0/Music/$title.mp3", title) }

    private fun writer(open: (BackupSong) -> OpenBackupSong = { opened(it) }) = FullBackupWriter(NAME_RULES, open)

    private fun write(songs: List<BackupSong>, output: OutputStream = ByteArrayOutputStream(), open: (BackupSong) -> OpenBackupSong = { opened(it) }) =
        writer(open).write(output, smallZip(), songs) { _, _ -> }

    private fun check(zip: ByteArray, written: WrittenBackup) = FullBackupCheck(DIRECTORY_LIMITS, Long.MAX_VALUE).check(BytesChannel(zip), written)

    private fun assertOnlyAIsListed(open: (BackupSong) -> OpenBackupSong) {
        val output = ByteArrayOutputStream()
        closed.clear()
        val written = write(songs("a", "b", "c"), output) { if (it.title == "b") open(it) else opened(it) }
        assertEquals(listOf("music/Music/a.mp3", "music/Music/c.mp3"), written.list.songs.map { it.entry })
        assertEquals(listOf(LeftOutSong("/storage/emulated/0/Music/b.mp3", "b", MusicList.UNREADABLE)), written.list.leftOut)
        val zip = output.toByteArray()
        check(zip, written)
        val inZip = MusicList.read(ByteArrayInputStream(readEntry(zip, directoryOf(zip).find(MusicList.FILE_NAME)!!)), MusicListLimits(100_000, 10, NAME_RULES))
        assertEquals(written.list, inZip)
        for (song in inZip.songs) assertArrayEquals(content, readEntry(zip, directoryOf(zip).find(song.entry)!!))
    }

    @Test
    fun smallFilesComeFirstAndUnchanged() {
        val output = ByteArrayOutputStream()
        val written = write(songs("a", "b"), output)
        val zip = output.toByteArray()
        val entries = directoryOf(zip).entries
        assertEquals(smallFiles.keys.toList() + listOf("music/Music/a.mp3", "music/Music/b.mp3", MusicList.FILE_NAME), entries.map { it.name })
        for ((name, bytes) in smallFiles) assertArrayEquals(name, bytes, readEntry(zip, entries.first { it.name == name }))
        check(zip, written)
        assertEquals(listOf("a", "b"), closed)
    }

    @Test
    fun aSongThatCantBeOpenedIsNamed() {
        for (error in listOf(IOException("gone"), SecurityException("no access"), IllegalStateException("card out"))) {
            assertOnlyAIsListed { throw error }
        }
    }

    @Test
    fun aSongThatBreaksOffIsNotListed() {
        assertOnlyAIsListed { opened(it, BreakingStream(content.copyOf(3_000))) }
        assertTrue("b" in closed)
    }

    @Test
    fun aSongThatChangesWhileItIsCopiedIsNotListed() {
        val whole = SongStamp(content.size.toLong(), 1)
        assertOnlyAIsListed { opened(it, ByteArrayInputStream(content.copyOf(4_999))) }
        assertOnlyAIsListed { opened(it, ByteArrayInputStream(content + 1)) }
        assertOnlyAIsListed { opened(it, before = whole, after = whole.copy(modifiedNs = 2)) }
        assertOnlyAIsListed { opened(it, MadeUpStream(Long.MAX_VALUE)) }
    }

    @Test
    fun aBackupTakesExactlyWhatARestoreGivesBack() {
        val endings = SOUND_ENDINGS + listOf("mp3", "MP3", "flac", "m4a", "mp4", "opus", "dsf", "mid", "apk", "pdf", "m3u", "txt")
        val starts = SOUND_STARTS + OTHER_STARTS + ""
        val songs = endings.map { "a.$it" to SOUND_STARTS[0] } + starts.mapIndexed { index, start -> "$index.mp3" to start }
        val asked = songs.mapIndexed { index, (name, _) -> BackupSong(index.toLong(), "/storage/emulated/0/Music/$index/$name", name) }
        val output = ByteArrayOutputStream()
        val written = write(asked, output) { song ->
            val start = songs[song.mediaStoreId.toInt()].second
            val bytes = if (start.isEmpty()) ByteArray(0) else start.toByteArray(Charsets.ISO_8859_1) + ByteArray(600)
            opened(song, ByteArrayInputStream(bytes), SongStamp(bytes.size.toLong(), 1))
        }
        val zip = OpenBackupZip(BytesChannel(output.toByteArray()), RESTORE_LIMITS)
        for (song in zip.songsOf(written.list)) assertNull(song.song.path, song.problem ?: zip.problemOfContent(song.entry!!))
        val refused = songs.filter { (name, start) ->
            SongContent.mimeTypeOf(name) == null || !SongContent.startsLikeSong((start.toByteArray(Charsets.ISO_8859_1)).inputStream())
        }
        assertEquals(4 + OTHER_STARTS.size + 1, refused.size)
        assertEquals(refused.map { it.first }, written.list.leftOut.map { it.title })
        // Without the checks of the backup the restore refuses each of them.
        for ((name, start) in refused) {
            val made = fullBackup(listOf("/storage/emulated/0/Music/$name" to start.toByteArray(Charsets.ISO_8859_1)))
            val song = OpenBackupZip(BytesChannel(made), RESTORE_LIMITS).let { it.songsOf(it.readMusicList()!!).single().run { problem ?: it.problemOfContent(entry!!) } }
            assertEquals("$name $start", SongProblem.NOT_A_SONG, song)
        }
    }

    @Test
    fun noReadableSongFails() {
        val error = assertThrows(NoSongReadableException::class.java) { write(songs("a", "b")) { throw IOException("card out") } }
        assertEquals(listOf("a", "b"), error.leftOut.map { it.title })
    }

    @Test
    fun aFailureOfTheZipIsNotTakenForASong() {
        val full = object : OutputStream() {
            override fun write(b: Int) = throw IOException("full")
        }
        assertEquals("full", assertThrows(IOException::class.java) { write(songs("a"), full) }.message)
    }

    @Test
    fun aDamagedOrStrangeSmallBackupIsRefused() {
        val damaged = smallZip(mapOf("backup.json" to content))
        // The checksum in the list of files, 46 bytes long with the name behind it, before the end of 22 bytes.
        damaged.writeBytes(damaged.readBytes().also { it[it.size - 22 - 46 - "backup.json".length + 16]++ })
        assertThrows(IOException::class.java) { writer().write(ByteArrayOutputStream(), damaged, songs("a")) { _, _ -> } }
        assertThrows(IllegalStateException::class.java) {
            writer().write(ByteArrayOutputStream(), smallZip(mapOf("x.json" to content)), songs("a")) { _, _ -> }
        }
    }

    @Test
    fun aStopComesThroughAndClosesTheSong() {
        var steps = 0
        assertThrows(CancellationException::class.java) {
            writer().write(ByteArrayOutputStream(), smallZip(), songs("a", "b")) { _, copied ->
                steps++
                if (copied > 0) throw CancellationException()
            }
        }
        assertEquals(2, steps)
        assertEquals(listOf("a"), closed)
    }

    /** Lyrics by the song's path, as the files on the phone. */
    private fun writeWithLyrics(
        paths: List<String>,
        maxLyricsFiles: Int = 100,
        maxMusicListBytes: Long = Long.MAX_VALUE,
        open: (BackupSong) -> OpenBackupSong = { opened(it) },
        lyricsOf: (path: String) -> ByteArray?,
    ): Pair<ByteArray, WrittenBackup> {
        val output = ByteArrayOutputStream()
        val songs = paths.mapIndexed { index, path -> BackupSong(index.toLong(), path, path.substringAfterLast('/')) }
        val source = LrcFileSource { _, path -> lyricsOf(path) }
        val written = FullBackupWriter(NAME_RULES, open, lyricsOf = BackupLyrics(listOf(source))::read, maxLyricsFiles = maxLyricsFiles, maxMusicListBytes = maxMusicListBytes)
            .write(output, smallZip(), songs) { _, _ -> }
        val zip = output.toByteArray()
        check(zip, written)
        for (song in written.list.songs) {
            val lyrics = song.lyrics ?: continue
            val inZip = readEntry(zip, directoryOf(zip).find(lyrics.entry)!!)
            assertArrayEquals(lyricsOf(song.path), inZip)
            assertEquals(ListedLyrics(lyrics.entry, inZip.size.toLong(), crcOf(inZip)), lyrics)
        }
        return zip to written
    }

    private fun lyricsIn(zip: ByteArray) = directoryOf(zip).entries.map { it.name }.filter { it.endsWith(".lrc") }

    private val music = "/storage/emulated/0/Music"

    @Test
    fun lyricsGoBesideTheirSong() {
        val (zip, written) = writeWithLyrics(listOf("$music/a.mp3", "$music/b.mp3", "$music/c.mp4.m4a")) { if ("b.mp3" in it) null else "[00:01.00]$it".toByteArray() }
        assertEquals(listOf("music/Music/a.lrc", null, "music/Music/c.mp4.lrc"), written.list.songs.map { it.lyrics?.entry })
        assertEquals(
            listOf("music/Music/a.mp3", "music/Music/a.lrc", "music/Music/b.mp3", "music/Music/c.mp4.m4a", "music/Music/c.mp4.lrc", MusicList.FILE_NAME),
            directoryOf(zip).entries.map { it.name }.drop(smallFiles.size),
        )
    }

    @Test
    fun aSongThatIsLeftOutHasNoLyricsInTheZip() {
        val (zip, written) = writeWithLyrics(listOf("$music/a.mp3", "$music/b.mp3"), open = { if (it.title == "b.mp3") opened(it, BreakingStream(content.copyOf(3_000))) else opened(it) }) { "[00:01.00]x".toByteArray() }
        assertEquals(listOf("music/Music/a.lrc"), lyricsIn(zip))
        assertEquals(1 to 1, written.list.songs.size to written.list.leftOut.size)
    }

    @Test
    fun songsWithTheSameLyricsShareOneFile() {
        val (zip, written) = writeWithLyrics(listOf("$music/one.mp3", "$music/one.flac"), maxLyricsFiles = 1) { "[00:01.00]x".toByteArray() }
        assertEquals(listOf("music/Music/one.lrc"), lyricsIn(zip))
        assertEquals(List(2) { "music/Music/one.lrc" }, written.list.songs.map { it.lyrics?.entry })
    }

    @Test
    fun otherLyricsWithATakenNameGoToTheNextFolder() {
        val paths = listOf("$music/one.mp3", "/storage/1A2B-3C4D/Music/One.flac", "/storage/1A2B-3C4D/Music/one.mp3", "/storage/5E6F-7A8B/Music/one.ogg")
        val (zip, written) = writeWithLyrics(paths) { "[00:01.00]${it.substringBefore("/Music")}".toByteArray() }
        assertEquals(
            listOf("music/Music/one.lrc", "music (2)/Music/One.lrc", "music (2)/Music/One.lrc", "music (3)/Music/one.lrc"),
            written.list.songs.map { it.lyrics?.entry },
        )
        assertEquals(listOf("music/Music/one.lrc", "music (2)/Music/One.lrc", "music (3)/Music/one.lrc"), lyricsIn(zip))
    }

    @Test
    fun lyricsThatFailOrAreNoneNeverStopTheBackup() {
        val good = "[00:01.00]x".toByteArray()
        val bad: List<() -> ByteArray?> = listOf(
            { throw IOException("gone") }, { throw SecurityException("no access") }, { throw IllegalStateException("card out") },
            { good + 0 }, { "PK\u0003\u0004abc".toByteArray() }, { "PK\u0005\u0006".toByteArray() }, { "#!/bin/sh".toByteArray() }, { "<html>".toByteArray() },
            { ByteArray(0) }, { " ".toByteArray() }, { ByteArray(512 * 1024 + 1) { 'a'.code.toByte() } },
        )
        bad.forEachIndexed { index, lyrics ->
            val (zip, written) = writeWithLyrics(listOf("$music/a.mp3", "$music/b.mp3")) { if ("a.mp3" in it) lyrics() else good }
            assertEquals("$index", listOf("music/Music/b.lrc"), lyricsIn(zip))
            assertEquals("$index", listOf(null, "music/Music/b.lrc"), written.list.songs.map { it.lyrics?.entry })
            assertEquals("$index", emptyList<LeftOutSong>(), written.list.leftOut)
        }
        assertThrows(CancellationException::class.java) { writeWithLyrics(listOf("$music/a.mp3")) { throw CancellationException() } }
    }

    @Test
    fun noMoreLyricsThanTheZipCanHold() {
        val paths = listOf("$music/a.mp3", "$music/b.mp3")
        val (zip, written) = writeWithLyrics(paths, maxLyricsFiles = 1) { it.toByteArray() }
        assertEquals(listOf("music/Music/a.lrc"), lyricsIn(zip))
        assertEquals(listOf("music/Music/a.lrc", null), written.list.songs.map { it.lyrics?.entry })
        // A list of songs that only the lyrics make too long.
        val listBytes = writeWithLyrics(paths) { null }.second.files.last().sizeBytes
        val without = writeWithLyrics(paths, maxMusicListBytes = listBytes) { it.toByteArray() }.second
        assertEquals(listBytes, without.files.last().sizeBytes)
        assertEquals(listOf(null, null), without.list.songs.map { it.lyrics })
    }

    @Test
    fun memoryDoesNotGrowWithTheSong() {
        val asked = HashSet<Int>()
        val bytes = 300L * 1024 * 1024
        val runtime = Runtime.getRuntime()
        var most = 0L
        System.gc()
        val before = runtime.totalMemory() - runtime.freeMemory()
        writer { opened(it, MadeUpStream(bytes, asked::add), SongStamp(bytes, 1)) }.write(NothingKept(), smallZip(), songs("a")) { _, copied ->
            if (copied % (50L * 1024 * 1024) == 0L && copied > 0) {
                System.gc()
                most = maxOf(most, runtime.totalMemory() - runtime.freeMemory() - before)
            }
        }
        assertEquals(setOf(256 * 1024), asked)
        assertTrue("$most bytes", most < 20L * 1024 * 1024)
    }

    @Test
    fun moreThan65535Files() {
        val output = ByteArrayOutputStream()
        val songs = List(70_000) { BackupSong(it.toLong(), "/storage/emulated/0/Music/$it.mp3", "$it") }
        val written = write(songs, output) { opened(it, ByteArrayInputStream(ByteArray(1)), SongStamp(1, 1)) }
        val zip = output.toByteArray()
        check(zip, written)
        assertEquals(70_005, directoryOf(zip).entries.size)
    }

    @Test
    fun anEntryOver4GbReadsBack() {
        val bytes = 4L * 1024 * 1024 * 1024 + 12_345
        val zip = SparseFile()
        val written = write(songs("a", "b"), zip) { if (it.title == "a") opened(it, MadeUpStream(bytes), SongStamp(bytes, 1)) else opened(it) }
        FullBackupCheck(DIRECTORY_LIMITS, Long.MAX_VALUE).check(zip.channel(), written)
        assertEquals(listOf(bytes, content.size.toLong()), written.list.songs.map { it.sizeBytes })
        val directory = ZipDirectory.read(zip.channel(), DIRECTORY_LIMITS, FullBackupPlan.APP_FILES)
        // Size and checksum are compared while reading.
        val buffer = ByteArray(1024 * 1024)
        var read = 0L
        ZipEntryReader(zip.channel()).open(directory.find("music/Music/a.mp3")!!, Long.MAX_VALUE).use { input ->
            while (true) read += input.read(buffer).takeIf { it >= 0 } ?: break
        }
        assertEquals(bytes, read)
        // It starts behind 4 GB.
        val second = directory.find("music/Music/b.mp3")!!
        assertTrue(second.headerOffset > bytes)
        assertArrayEquals(content, ZipEntryReader(zip.channel()).open(second, Long.MAX_VALUE).use { it.readBytes() })
    }
}

/** Zeros, never more than [size]. [onAsked] gets the size of each buffer. */
private class MadeUpStream(private val size: Long, private val onAsked: (Int) -> Unit = {}) : InputStream() {
    private var given = 0L
    override fun read(): Int = throw UnsupportedOperationException("Read through a buffer")
    override fun read(into: ByteArray, at: Int, count: Int): Int {
        onAsked(count)
        if (given == size) return -1
        return minOf(count.toLong(), size - given).toInt().also { given += it }
    }
}

private class BreakingStream(bytes: ByteArray) : ByteArrayInputStream(bytes) {
    override fun read(into: ByteArray): Int = super.read(into).also { if (it < 0) throw IOException("The card is out") }
    override fun read(into: ByteArray, at: Int, count: Int): Int = super.read(into, at, count).also { if (it < 0) throw IOException("The card is out") }
}

private class NothingKept : OutputStream() {
    override fun write(b: Int) = Unit
    override fun write(from: ByteArray, at: Int, count: Int) = Unit
}

/** Keeps only the pieces that are not all zeros. */
private class SparseFile : OutputStream() {
    private val pieces = HashMap<Long, ByteArray>()
    private var size = 0L

    override fun write(b: Int) = write(byteArrayOf(b.toByte()), 0, 1)

    override fun write(from: ByteArray, at: Int, count: Int) {
        for (index in at until at + count) {
            val byte = from[index]
            if (byte != 0.toByte()) {
                val place = size + index - at
                pieces.getOrPut(place / PIECE) { ByteArray(PIECE) }[(place % PIECE).toInt()] = byte
            }
        }
        size += count
    }

    fun channel() = object : SeekableByteChannel {
        private var position = 0L
        override fun read(into: ByteBuffer): Int {
            if (position >= size) return -1
            val within = (position % PIECE).toInt()
            val count = minOf(into.remaining().toLong(), size - position, (PIECE - within).toLong()).toInt()
            into.put(pieces[position / PIECE] ?: EMPTY, within, count)
            position += count
            return count
        }
        override fun position() = position
        override fun position(newPosition: Long) = apply { position = newPosition }
        override fun size() = this@SparseFile.size
        override fun write(from: ByteBuffer) = throw UnsupportedOperationException()
        override fun truncate(size: Long) = throw UnsupportedOperationException()
        override fun isOpen() = true
        override fun close() = Unit
    }

    private companion object {
        const val PIECE = 4096
        val EMPTY = ByteArray(PIECE)
    }
}
