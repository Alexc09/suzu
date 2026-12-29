package dev.musicplayer.music_player.fullbackup

import android.app.Application
import android.net.Uri
import android.system.ErrnoException
import android.system.OsConstants
import dev.musicplayer.music_player.songfile.SongFileRoom
import dev.musicplayer.music_player.songfile.Steps
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.channels.SeekableByteChannel
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

/** What must hold however a restore ends: only whole songs, and every file that was there is as it was. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongRestorerTest {
    private val app: Application get() = RuntimeEnvironment.getApplication()
    private lateinit var storage: FakePhoneStorage
    private val phone = FakePhoneStorage.ROOT
    private val card = "/storage/1A2B-3C4D"
    private val blocked = "$phone/Music/blocked.mp3"
    private val hidden = "$phone/Music/hidden.mp3"
    private val here = "$phone/Music/here.mp3"

    /** Pending and with a name like the app's own, but of another app; and one of this app without a note. */
    private val strangers = listOf("$phone/Music/suzu-1.mp3" to "other.app", "$phone/Music/export.mp3" to "dev.this")
    private val old = madeUpBytes(9, 500)
    private val songs = listOf(
        "$phone/Music/Pop/one.mp3" to madeUpSong(1),
        "$phone/Download/two.mp3" to madeUpSong(2),
        "$phone/Songs/three.mp3" to madeUpSong(3),
        here to madeUpSong(4),
        blocked to madeUpSong(5),
        hidden to madeUpSong(6),
        "$card/Music/Pop/one.mp3" to madeUpSong(7),
        "/storage/9999-0000/Music/Pop/one.mp3" to madeUpSong(1),
    )
    private val newPaths = mapOf(
        "$phone/Music/Pop/one.mp3" to 0,
        "$phone/Download/two.mp3" to 1,
        "$phone/Music/Songs/three.mp3" to 2,
        "$phone/Music/Pop/one (2).mp3" to 6,
    )
    private lateinit var before: Map<String, ByteArray>
    private var zip = ByteArray(0)
    private var freeBytes: Long? = null
    private var androidVersion = 36
    private var onSync: () -> Unit = {}
    private var wasReached = false

    /** The song that Android numbered, when the app is closed before it can delete it: a whole song, so it stays. */
    private val numbered = "$phone/Music/hidden (1).mp3"
    private var isClosing = false
    private var isZipGone = false

    @Before
    fun setUp() {
        app.getSharedPreferences("unfinished_restored_songs", 0).edit().clear().commit()
        WrittenSongsNote(app).forgetAll()
        storage = Robolectric.setupContentProvider(FakePhoneStorage::class.java, "media")
        storage.addFile(here, songs[3].second)
        storage.addFile(blocked, old)
        storage.addFile(hidden, old, isHidden = true)
        for ((path, owner) in strangers) {
            storage.addFile(path, old, isPending = true, owner = if (owner == "dev.this") app.packageName else owner)
        }
        before = storage.everything()
        if (zip.isEmpty()) zip = fullBackup(songs)
        onSync = {}
    }

    /** Reading the zip counts as a step too. */
    private inner class SteppedZip(private val bytes: BytesChannel) : SeekableByteChannel by bytes {
        override fun read(into: ByteBuffer): Int {
            try {
                storage.steps.step()
            } catch (e: IllegalStateException) {
                throw IOException(e)
            }
            if (isZipGone) throw IOException("The card is out")
            return bytes.read(into)
        }
    }

    private fun target() = RestoredSongTarget(app.contentResolver, app.packageName)

    private fun restore(
        run: String = "first",
        isStopped: () -> Boolean = { false },
        onProgress: (SongRestoreProgress) -> Unit = {},
    ) = SongRestorer(
        RESTORE_LIMITS,
        SongRestoreNotes(app, run),
        WrittenSongsNote(app) { storage.steps.step() },
        target(),
        SongFileRoom(app.filesDir, freeBytesIn = { freeBytes }),
        openZip = { SteppedZip(BytesChannel(zip)) },
        filesOnPhone = PhoneSongFiles(app.contentResolver)::read,
        placementOf = { MusicPlacement(it, phone, MusicPlacement.soundFoldersOf(34), SongContent::nameOnPhone) },
        syncToDisk = {
            storage.steps.step()
            onSync()
        },
        androidVersion = androidVersion,
        hasFile = storage::isShown,
    ).restore(Uri.EMPTY, isStopped, onProgress)

    private fun nextStart(run: String = "next") = SongRestoreCleanup(SongRestoreNotes(app, run), target()).cleanUp()

    private fun noteCount() = SongRestoreNotes(app, "a later run").ofEndedRestores().size

    /** Everything on the phone: the old files as they were, and new ones only if whole and in a place of [newPaths]. */
    private fun newSongsOn(files: Map<String, ByteArray>, where: String): Set<String> {
        for ((path, bytes) in before) assertArrayEquals("$where: $path", bytes, files[path])
        val new = files - before.keys - numbered
        files[numbered]?.let {
            assertTrue("$where: $numbered", isClosing)
            assertArrayEquals(where, songs[5].second, it)
        }
        for ((path, bytes) in new) {
            assertTrue("$where: $path should not be there", path in newPaths)
            assertArrayEquals("$where: $path", songs[newPaths.getValue(path)].second, bytes)
        }
        assertEquals(where, emptyList<String>(), storage.touchedOthers)
        return new.keys
    }

    /** What the end says must be what is on the phone. */
    private fun assertTrueEnd(end: SongRestoreEnd, where: String) {
        val files = storage.everything()
        for (song in end.songs) {
            val outcome = song.outcome as? SongOutcome.Here ?: continue
            val bytes = songs.first { it.first == song.song.path }.second
            assertArrayEquals("$where: ${song.song.path}", bytes, files[outcome.path])
        }
        if (end.songs.isNotEmpty()) assertEquals(where, songs.map { it.first }, end.songs.map { it.song.path })
    }

    private fun assertAllAreBack(where: String) {
        assertEquals(where, newPaths.keys, newSongsOn(storage.everything(), where))
        assertEquals(where, 0, noteCount())
    }

    /** Calls [atStep] with 1, 2, 3... each time with a fresh phone, until a restore has no such step. */
    private fun atEveryStep(atStep: (Int) -> Unit) {
        var step = 1
        while (true) {
            setUp()
            atStep(step)
            if (!wasReached) break
            step++
        }
        assertTrue("Only $step steps", step > MIN_STEPS)
    }

    @Test
    fun `every song has its path on this phone, or the reason why not`() {
        val seen = ArrayList<SongRestoreProgress>()
        val end = restore(onProgress = seen::add)
        val expected = listOf(
            SongOutcome.Here("$phone/Music/Pop/one.mp3", isNew = true),
            SongOutcome.Here("$phone/Download/two.mp3", isNew = true),
            SongOutcome.Here("$phone/Music/Songs/three.mp3", isNew = true),
            SongOutcome.Here(here, isNew = false),
            SongOutcome.Missing(SongProblem.IN_THE_WAY, blocked),
            SongOutcome.Missing(SongProblem.IN_THE_WAY, hidden),
            SongOutcome.Here("$phone/Music/Pop/one (2).mp3", isNew = true),
            SongOutcome.Here("$phone/Music/Pop/one.mp3", isNew = true),
        )
        assertEquals(expected, end.songs.map { it.outcome })
        assertNull(end.stop)
        assertTrueEnd(end, "")
        assertAllAreBack("")
        assertEquals(SongRestoreProgress(5, 5, 1_500_000, 1_500_000), seen.last())
        assertEquals(seen.sortedBy { it.copiedBytes }, seen)
    }

    @Test
    fun `starting again skips what is here, and still calls it new`() {
        restore()
        val files = storage.everything()
        val end = restore("second")
        assertEquals(files.keys, storage.everything().keys)
        assertEquals(5, end.songs.count { (it.outcome as? SongOutcome.Here)?.isNew == true })
        assertEquals(6, end.songs.count { it.outcome is SongOutcome.Here })
        assertTrueEnd(end, "")
    }

    @Test
    fun `a failure at any step leaves whole songs, and starting again brings the rest`() {
        atEveryStep { step ->
            storage.steps.stopAt(step) { throw IllegalStateException("Step $step fails") }
            val end = restore()
            wasReached = storage.steps.wasReached
            storage.steps = Steps()
            nextStart()
            newSongsOn(storage.everything(), "Step $step")
            assertTrueEnd(end, "Step $step")
            restore("second")
            assertAllAreBack("Step $step")
        }
    }

    @Test
    fun `an app closed at any step leaves whole songs after the next start, and starting again brings the rest`() {
        isClosing = true
        var numberedLeft = 0
        atEveryStep { step ->
            wasReached = false
            storage.steps.stopAt(step) {
                wasReached = true
                if (numbered in storage.everything()) numberedLeft++
                // Nothing of the closed app runs any more: this is what the next start finds.
                nextStart("after $step")
                newSongsOn(storage.everything(), "Step $step")
                assertEquals("Step $step", 0, noteCount())
                val end = restore("after $step")
                assertNull("Step $step", end.stop)
                assertTrueEnd(end, "Step $step")
                assertAllAreBack("Step $step")
                throw AppClosed()
            }
            try {
                restore()
            } catch (e: AppClosed) {
                // Its own clean-up ran after the end, which a closed app does not do.
            }
        }
        // After naming it, while asking for the name, and before deleting it.
        assertTrue("$numberedLeft", numberedLeft in 1..5)
    }

    @Test
    fun `a stop at any question keeps whole songs and leaves no half one`() {
        var question = 0
        while (true) {
            setUp()
            var asked = 0
            val end = restore(isStopped = { asked++ == question })
            val new = newSongsOn(storage.everything(), "Question $question")
            assertTrueEnd(end, "Question $question")
            assertEquals(0, noteCount())
            if (asked <= question) break
            assertEquals(RestoreStop.Asked, end.stop)
            assertEquals("Question $question", new, end.songs.mapNotNull { it.outcome as? SongOutcome.Here }.filter { it.isNew }.map { it.path }.toSet())
            assertTrue(end.songs.any { it.outcome == SongOutcome.Missing(SongProblem.NOT_REACHED) })
            restore("second")
            assertAllAreBack("Question $question")
            question++
        }
        assertTrue("$question", question > 10)
    }

    @Test
    fun `a damaged song is left out, and its twin comes in its stead`() {
        zip = fullBackup(songs, damaged = setOf("music/Music/Pop/one.mp3", "music/Download/two.mp3"))
        val end = restore()
        assertEquals(SongOutcome.Missing(SongProblem.DAMAGED), end.songs[1].outcome)
        assertEquals(setOf("$phone/Music/Pop/one.mp3", "$phone/Music/Songs/three.mp3", "$phone/Music/Pop/one (2).mp3"), newSongsOn(storage.everything(), ""))
        val path = SongOutcome.Here("$phone/Music/Pop/one.mp3", isNew = true)
        assertEquals(listOf(path, path), listOf(end.songs[0].outcome, end.songs[7].outcome))
        assertTrueEnd(end, "")
        assertEquals(0, noteCount())
    }

    @Test
    fun `a file that is no song is never written`() {
        zip = fullBackup(listOf("$phone/Music/a.mp3" to "PK\u0003\u0004".toByteArray() + old, "$phone/Music/b.apk" to madeUpSong(1)))
        assertEquals(List(2) { SongOutcome.Missing(SongProblem.NOT_A_SONG) }, restore().songs.map { it.outcome })
        assertEquals(before.keys, storage.everything().keys)
    }

    @Test
    fun `without room it ends, with the songs that are back`() {
        var syncs = 0
        onSync = { if (++syncs == 2) throw ErrnoException("fsync", OsConstants.ENOSPC) }
        assertTrue(restore().stop is RestoreStop.NoRoom)
        assertEquals(setOf("$phone/Music/Pop/one.mp3"), newSongsOn(storage.everything(), ""))
        freeBytes = SongFileRoom.SPARE_BYTES + 299_999
        val end = restore("second")
        assertEquals(RestoreStop.NoRoom(SongFileRoom.SPARE_BYTES + 300_000, freeBytes), end.stop)
        assertEquals(SongOutcome.Here("$phone/Music/Pop/one.mp3", isNew = true), end.songs[0].outcome)
        assertEquals(1, newSongsOn(storage.everything(), "").size)
        assertEquals(0, noteCount())
    }

    @Test
    fun `a zip that goes away ends the restore`() {
        val end = restore(onProgress = { progress ->
            if (progress.songsDone == 1 && progress.copiedBytes == 300_000L) storage.steps.stopAt(1) { throw IOException("The card is out") }
        })
        assertTrue("${end.stop}", end.stop is RestoreStop.ZipGone)
        assertEquals(SongOutcome.Missing(SongProblem.NOT_REACHED), end.songs[1].outcome)
        newSongsOn(storage.everything(), "")
        assertTrueEnd(end, "")
        zip = ByteArray(100)
        assertTrue(restore("second").stop is RestoreStop.ZipGone)
    }

    @Test
    fun `an ending that Android adds is told in the path`() {
        zip = fullBackup(listOf("$phone/Music/a.mp4" to madeUpSong(1)))
        storage.addsEndingFor = "mp4"
        val end = restore()
        assertEquals(SongOutcome.Here("$phone/Music/a.mp4.m4a", isNew = true), end.songs.single().outcome)
        // The playlists came too, and the user restores the same backup once more.
        WrittenSongsNote(app).forgetAll()
        assertEquals(SongOutcome.Here("$phone/Music/a.mp4.m4a", isNew = false), restore("second").songs.single().outcome)
        assertEquals(0, noteCount())
    }

    @Test
    fun `only a name with a new number means that the place was taken`() {
        assertTrue(RestoredSongTarget.isNumbered("a (1).mp3", "a.mp3"))
        assertTrue(RestoredSongTarget.isNumbered("a (2) (1).mp3", "a (2).mp3"))
        for (same in listOf("a (2).mp3", "A (2).MP3")) assertTrue(!RestoredSongTarget.isNumbered(same, "a (2).mp3"))
        assertTrue(!RestoredSongTarget.isNumbered("a_b.mp3", "a?b.mp3"))
    }

    @Test
    fun `the clean-up deletes only a pending file of this app with a noted name`() {
        val notes = SongRestoreNotes(app, "earlier")
        val names = List(5) { notes.begin("a.mp3") }
        fun path(name: String) = "$phone/Music/$name"
        storage.addFile(path(names[0]), old, isPending = true, owner = app.packageName)
        storage.addFile(path(names[1]), old, isPending = true, owner = "other.app")
        storage.addFile(path(names[2]), old, isPending = false, owner = app.packageName)
        storage.addFile("$phone/Download/${names[3]}.m4a", old, isPending = true, owner = app.packageName)
        val running = SongRestoreNotes(app, "next").begin("a.mp3")
        storage.addFile(path(running), old, isPending = true, owner = app.packageName)
        val all = storage.everything().keys
        nextStart("next")
        val deleted = all - storage.everything().keys
        assertEquals(setOf("$phone/Music/.pending-${names[0]}", "$phone/Download/.pending-${names[3]}.m4a"), deleted)
        assertEquals(1, noteCount())
        assertEquals(emptyList<String>(), storage.touchedOthers)
    }

    private class AppClosed : Error()

    private companion object {
        /** Eight or more for each of the five songs that are written. */
        const val MIN_STEPS = 40
    }

    /** As the backup made them: the second song's entry is broken, and the third has a place that isn't restored. */
    private fun withBadSongs(paths: List<Pair<String, ByteArray>>) = fullBackup(paths, changeList = { list ->
        val (first, second, third) = list.songs
        list.copy(songs = listOf(first, second.copy(crc32 = 5), third.copy(relativePath = "../")))
    })

    @Test
    fun `a song that is on the phone is here, also when the backup's copy of it is no good`() {
        val bad = listOf(songs[0], "$phone/Music/broken.mp3" to madeUpSong(11), "$phone/Music/refused.mp3" to madeUpSong(12))
        zip = withBadSongs(bad)
        assertEquals(
            listOf(SongProblem.DAMAGED, SongProblem.NOT_SUPPORTED).map { SongOutcome.Missing(it) },
            restore().songs.drop(1).map { it.outcome },
        )
        for ((path, bytes) in bad.drop(1)) storage.addFile(path, bytes)
        assertEquals(bad.drop(1).map { SongOutcome.Here(it.first, isNew = false) }, restore("second").songs.drop(1).map { it.outcome })
    }

    private fun lyricsOf(path: String) = "[00:01.00]$path".toByteArray()

    /** Restores [paths] with lyrics for each on an empty phone, and returns the lyrics files by their path. */
    private fun restoreLyrics(vararg paths: String, version: Int = 36, setUpPhone: () -> Unit = {}, damaged: Set<String> = emptySet()): Map<String, String> {
        storage = Robolectric.setupContentProvider(FakePhoneStorage::class.java, "media")
        WrittenSongsNote(app).forgetAll()
        androidVersion = version
        storage.androidVersion = version
        setUpPhone()
        val made = paths.mapIndexed { index, path -> path to madeUpSong(index) }
        zip = fullBackup(made)
        val phoneBefore = storage.everything()
        val plain = restore().copy(stop = null)
        storage = Robolectric.setupContentProvider(FakePhoneStorage::class.java, "media")
        WrittenSongsNote(app).forgetAll()
        storage.androidVersion = version
        setUpPhone()
        zip = fullBackup(made, lyrics = paths.associateWith(::lyricsOf), damaged = damaged)
        val end = restore()
        assertNull(end.stop)
        assertEquals("the songs are told as without lyrics", plain.songs.map { it.outcome }, end.songs.map { it.outcome })
        for ((path, bytes) in phoneBefore) assertArrayEquals(path, bytes, storage.everything()[path])
        assertEquals(emptyList<String>(), storage.touchedOthers)
        assertEquals(0, noteCount())
        return lyricsFiles()
    }

    /** Whatever holds ".lrc" in its name, also half files. */
    private fun lyricsFiles() = storage.everything().filterKeys { ".lrc" in it.substringAfterLast('/').lowercase() }.mapValues { String(it.value) }

    @Test
    fun `lyrics come back beside their song, wherever it is now`() {
        val places = mapOf(
            "$phone/Music/Pop/a.mp3" to "$phone/Music/Pop/a.lrc",
            "$phone/Music/Song (2).mp3" to "$phone/Music/Song (2).lrc",
            "$phone/Music/a.mp4.m4a" to "$phone/Music/a.mp4.lrc",
            "$phone/Download/two.mp3" to "$phone/Download/two.lrc",
            "$phone/Songs/three.mp3" to "$phone/Music/Songs/three.lrc",
            "$card/Music/Pop/a.mp3" to "$phone/Music/Pop/a (2).lrc",
        )
        val songsHere = places.keys + "$phone/Podcasts/talk.mp3"
        for (version in listOf(30, 36)) {
            assertEquals("$version", places.entries.associate { (song, lyrics) -> lyrics to String(lyricsOf(song)) }, restoreLyrics(*songsHere.toTypedArray(), version = version))
            assertTrue("$phone/Podcasts/talk.mp3" in storage.everything())
        }
        assertEquals("Android 10", emptyMap<String, String>(), restoreLyrics(*songsHere.toTypedArray(), version = 29))
    }

    @Test
    fun `a song that is here already gets its lyrics, and starting again brings only what is missing`() {
        val path = "$phone/Music/a.mp3"
        val expected = mapOf("$phone/Music/a.lrc" to String(lyricsOf(path)))
        assertEquals(expected, restoreLyrics(path, setUpPhone = { storage.addFile(path, madeUpSong(0)) }))
        restore("second")
        assertEquals(expected, lyricsFiles())
    }

    @Test
    fun `lyrics that are there stay byte for byte, and are not looked at`() {
        for (folder in listOf("Music", "Download")) {
            val made = ArrayList<String>()
            val there = "$phone/$folder/A.LRC"
            assertEquals(mapOf(there to "mine"), restoreLyrics("$phone/$folder/a.mp3", setUpPhone = {
                storage.addFile(there, "mine".toByteArray())
                storage.onInsert = made::add
            }))
            assertEquals("Only the song is made", setOf("mp3"), made.map { it.substringAfterLast('.') }.toSet())
        }
    }

    @Test
    fun `lyrics that Android hides stay, and no second file with a number is left`() {
        for (version in listOf(30, 36)) {
            for (folder in listOf("Music", "Download", "Documents")) {
                val there = "$phone/$folder/a.lrc"
                val song = "$phone/$folder/a.mp3"
                val files = restoreLyrics(song, version = version, setUpPhone = {
                    storage.addFile(song, madeUpSong(0))
                    storage.addFile(there, "mine".toByteArray(), isHidden = true)
                })
                assertEquals("$version $folder", mapOf(there to "mine"), files)
            }
        }
    }

    @Test
    fun `damaged lyrics or ones that are none are left out, and the others come`() {
        val good = "$phone/Music/b.mp3"
        val expected = mapOf("$phone/Music/b.lrc" to String(lyricsOf(good)))
        assertEquals(expected, restoreLyrics("$phone/Music/a.mp3", good, damaged = setOf("music/Music/a.lrc")))
        storage = Robolectric.setupContentProvider(FakePhoneStorage::class.java, "media")
        val songs = listOf("$phone/Music/a.mp3" to madeUpSong(0), good to madeUpSong(1))
        for (bad in listOf("PK\u0003\u0004abc", "a\u0000b", " ")) {
            zip = fullBackup(songs, lyrics = mapOf(songs[0].first to bad.toByteArray(), good to lyricsOf(good)))
            assertNull(restore().stop)
            assertEquals(expected, lyricsFiles())
        }
        // The list says something else than the zip.
        for (change in listOf<(ListedLyrics) -> ListedLyrics>({ it.copy(crc32 = 5) }, { it.copy(sizeBytes = 5) }, { it.copy(entry = "music/x.lrc") }, { it.copy(entry = "music/../a.lrc") })) {
            zip = fullBackup(songs, lyrics = songs.associate { it.first to lyricsOf(it.first) }, changeList = { list ->
                list.copy(songs = list.songs.map { if (it.path == good) it else it.copy(lyrics = change(it.lyrics!!)) })
            })
            assertNull(restore().stop)
            assertEquals(expected, lyricsFiles())
        }
    }

    @Test
    fun `the lyrics of a new song are there before it counts as done`() {
        val paths = listOf("$phone/Music/a.mp3", "$phone/Music/b.mp3", "$phone/Music/c.mp3")
        storage = Robolectric.setupContentProvider(FakePhoneStorage::class.java, "media")
        WrittenSongsNote(app).forgetAll()
        zip = fullBackup(paths.mapIndexed { index, path -> path to madeUpSong(index) }, lyrics = paths.associateWith(::lyricsOf))
        val lyricsByDone = HashMap<Int, Int>()
        assertNull(restore(onProgress = { lyricsByDone[it.songsDone] = lyricsFiles().size }).stop)
        assertEquals(mapOf(0 to 0, 1 to 1, 2 to 2, 3 to 3), lyricsByDone)
    }

    @Test
    fun `a stop, no room or a lost zip among the lyrics ends only them`() {
        val paths = listOf("$phone/Music/a.mp3", "$phone/Music/b.mp3")
        val here = { paths.forEachIndexed { index, path -> storage.addFile(path, madeUpSong(index)) } }
        restoreLyrics(*paths.toTypedArray(), setUpPhone = here)
        val all = lyricsFiles()
        fun again(expectedStop: RestoreStop?, count: Int, isStopped: () -> Boolean = { false }) {
            storage = Robolectric.setupContentProvider(FakePhoneStorage::class.java, "media")
            here()
            val end = restore(isStopped = isStopped)
            assertEquals(expectedStop, end.stop)
            assertEquals(paths.map { SongOutcome.Here(it, isNew = false) }, end.songs.map { it.outcome })
            assertEquals(count, lyricsFiles().size)
            assertEquals(0, noteCount())
            onSync = {}
            freeBytes = null
            isZipGone = false
            restore("second")
            assertEquals(all, lyricsFiles())
        }
        var asked = 0
        again(RestoreStop.Asked, count = 1) { ++asked == 2 }
        freeBytes = SongFileRoom.SPARE_BYTES + 5
        again(null, count = 0)
        onSync = { throw ErrnoException("fsync", OsConstants.ENOSPC) }
        again(null, count = 0)
        var isFirst = true
        onSync = {
            if (isFirst) storage.steps.stopAt(1) { throw IllegalStateException("The media store fails once") }
            isFirst = false
        }
        again(null, count = 1)
        // Every read of the second file fails.
        onSync = { isZipGone = true }
        again(null, count = 1)
    }

    @Test
    fun `a failure or a closed app at any step leaves no half lyrics, and starting again brings them`() {
        val path = "$phone/Music/a.mp3"
        val expected = restoreLyrics(path, setUpPhone = { storage.addFile(path, madeUpSong(0)) })
        for (isClosed in listOf(false, true)) {
            var step = 0
            var halfFiles = 0
            do {
                step++
                storage = Robolectric.setupContentProvider(FakePhoneStorage::class.java, "media")
                storage.addFile(path, madeUpSong(0))
                wasReached = false
                storage.steps.stopAt(step) {
                    wasReached = true
                    if (!isClosed) throw IllegalStateException("Step $step fails")
                    if (lyricsFiles().keys.any { "/.pending-" in it }) halfFiles++
                    nextStart("after $step")
                    assertTrue("Step $step", lyricsFiles().isEmpty() || lyricsFiles() == expected)
                    throw AppClosed()
                }
                try {
                    restore()
                } catch (e: AppClosed) {
                    // Its own clean-up ran after the end, which a closed app does not do.
                }
                storage.steps = Steps()
                nextStart()
                assertTrue("Step $step", lyricsFiles().isEmpty() || lyricsFiles() == expected)
                assertEquals("Step $step", 0, noteCount())
                assertEquals("Step $step", null, restore("second").stop)
                assertEquals("Step $step", expected, lyricsFiles())
            } while (wasReached)
            assertTrue("$step steps, $halfFiles half files", step > 10 && (halfFiles > 2 || !isClosed))
        }
    }
}
