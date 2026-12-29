package dev.musicplayer.music_player.fullbackup

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class MusicListTest {
    private val limits = MusicListLimits(maxBytes = 100_000, maxSongs = 100, names = NAME_RULES)

    private fun read(json: String, limits: MusicListLimits = this.limits) = MusicList.read(ByteArrayInputStream(json.toByteArray()), limits)

    private fun problemOf(json: String, limits: MusicListLimits = this.limits) =
        assertThrows(json.take(200), UnreadableMusicListException::class.java) { read(json, limits) }.problem

    private fun song(entry: String, relativePath: String, fileName: String, extra: String = "", size: String = "5", crc: String = "7") =
        """{"entry": ${JSONObject.quote(entry)}, "path": "/storage/emulated/0/x.mp3", "relativePath": ${JSONObject.quote(relativePath)},
            "fileName": ${JSONObject.quote(fileName)}, "sizeBytes": $size, "crc32": $crc$extra}"""

    private fun list(vararg songs: String) = """{"version": 1, "songs": [${songs.joinToString()}], "leftOut": []}"""

    private fun isRefused(entry: String, relativePath: String, fileName: String): Boolean =
        read(list(song(entry, relativePath, fileName))).let { it.songs.isEmpty() && it.refused.size == 1 }

    @Test
    fun readsWhatItWrote() {
        val paths = listOf("/storage/emulated/0/Music/Pop/\"曲\"\u2028.mp3", "/storage/1A2B-3C4D/one.mp3", "/storage/emulated/0/one.mp3")
        val songs = FullBackupPlan(NAME_RULES).plan(paths).mapIndexed { index, it ->
            ListedSong(it.entry, it.path, it.relativePath, it.fileName, sizeBytes = index * 5_000_000_000, crc32 = 0xFFFFFFFFL - index)
        }
        val list = MusicList(songs, listOf(LeftOutSong("/storage/emulated/0/two.mp3", "Two", MusicList.UNREADABLE)))
        val output = ByteArrayOutputStream()
        list.write(output)
        assertEquals(list, read(output.toString("UTF-8")))
    }

    @Test
    fun writesTheDocumentedFormat() {
        val output = ByteArrayOutputStream()
        MusicList(
            listOf(ListedSong("music/Music/Pop/one.mp3", "/storage/emulated/0/Music/Pop/one.mp3", "Music/Pop/", "one.mp3", 5_242_880, 305_419_896)),
            listOf(LeftOutSong("/storage/emulated/0/Music/Pop/two.mp3", "Two", "unreadable")),
        ).write(output)
        assertEquals(
            """{"version":1,"songs":[{"entry":"music/Music/Pop/one.mp3","path":"/storage/emulated/0/Music/Pop/one.mp3",""" +
                """"relativePath":"Music/Pop/","fileName":"one.mp3","sizeBytes":5242880,"crc32":305419896}],""" +
                """"leftOut":[{"path":"/storage/emulated/0/Music/Pop/two.mp3","title":"Two","reason":"unreadable"}]}""",
            output.toString("UTF-8"),
        )
    }

    @Test
    fun noSongInside() {
        assertEquals(MusicList(emptyList(), emptyList()), read(list()))
        assertEquals(MusicList(emptyList(), emptyList()), read("""{"version": 1, "songs": []}"""))
    }

    @Test
    fun parentFolderNames() {
        assertEquals(true, isRefused("music/../a.mp3", "../", "a.mp3"))
        assertEquals(true, isRefused("music/Music/../../a.mp3", "Music/../../", "a.mp3"))
        assertEquals(true, isRefused("music/..", "", ".."))
        assertEquals(true, isRefused("music/./a.mp3", "./", "a.mp3"))
        assertEquals(false, isRefused("music/Music/a.mp3", "Music/", "a.mp3"))
    }

    @Test
    fun absoluteNames() {
        assertEquals(true, isRefused("/music/a.mp3", "music/", "a.mp3"))
        assertEquals(true, isRefused("music//data/a.mp3", "/data/", "a.mp3"))
    }

    @Test
    fun backslashNames() {
        assertEquals(true, isRefused("music/..\\a.mp3", "", "..\\a.mp3"))
        assertEquals(true, isRefused("music/a\u0000.mp3", "", "a\u0000.mp3"))
        // Half a character, which JSON can hold.
        val half = list(song("music/aHALF.mp3", "", "aHALF.mp3")).replace("HALF", "\\uD800")
        assertEquals(1, read(half).refused.size)
    }

    @Test
    fun thePlaceMustFitTheEntry() {
        assertEquals(true, isRefused("music/Music/a.mp3", "../../", "a.mp3"))
        assertEquals(true, isRefused("music/Music/a.mp3", "Music/", "b.mp3"))
        assertEquals(true, isRefused("music/Music/a.mp3", "", "Music/a.mp3"))
        assertEquals(true, isRefused("music/Music/ab.mp3", "Music/a", "b.mp3"))
        assertEquals(true, isRefused("music", "", ""))
    }

    @Test
    fun onlyTheMusicFolders() {
        assertEquals(true, isRefused("backup.json", "", "backup.json"))
        assertEquals(true, isRefused("other/a.mp3", "", "a.mp3"))
        for (root in listOf("Music", "music (0)", "music (02)", "music (x)", "music(2)", "music (2) ")) {
            assertEquals(root, true, isRefused("$root/a.mp3", "", "a.mp3"))
        }
        assertEquals(false, isRefused("music (2)/a.mp3", "", "a.mp3"))
        assertEquals(false, isRefused("music (13)/a.mp3", "", "a.mp3"))
    }

    @Test
    fun twoEntriesOneName() {
        val list = read(list(song("music/A.mp3", "", "A.mp3"), song("music/a.mp3", "", "a.mp3"), song("music/b.mp3", "", "b.mp3")))
        assertEquals(listOf("music/A.mp3", "music/b.mp3"), list.songs.map { it.entry })
        assertEquals(listOf("music/a.mp3"), list.refused.map { it.entry })
    }

    @Test
    fun aLaterKindOfFileIsNoSong() {
        val list = read(list(song("music/a.lrc", "", "a.lrc", """, "kind": "lyrics", "new": [{"x": 1}]"""), song("music/a.mp3", "", "a.mp3")))
        assertEquals(listOf("music/a.mp3"), list.songs.map { it.entry })
        assertEquals(listOf("music/a.lrc"), list.refused.map { it.entry })
    }

    @Test
    fun aNewerVersionIsNotDamaged() {
        assertEquals(MusicListProblem.NEWER_VERSION, problemOf("""{"version": 2, "songs": {"new": 1}}"""))
        assertEquals(MusicListProblem.DAMAGED, problemOf("""{"version": 0, "songs": []}"""))
    }

    @Test
    fun brokenLists() {
        val good = list(song("music/a.mp3", "Music/", "a.mp3"))
        val broken = listOf(
            "", "[]", "null", "{}", "\u0000", """{"version": 1}""", """{"songs": []}""", "$good{}", good.dropLast(1),
            """{"version": "1", "songs": []}""", """{"version": 1, "songs": {}}""", """{"version": 1, "songs": [1]}""",
            """{"version": 1, "songs": [], "songs": []}""", """{"version": 1, "songs": [{}]}""", """{"version": 1, "songs": [], "leftOut": [{}]}""",
            list(song("music/a", "", "a", size = "-1")), list(song("music/a", "", "a", size = "1.5")), list(song("music/a", "", "a", size = "1e999")),
            list(song("music/a", "", "a", size = "99999999999999999999")), list(song("music/a", "", "a", size = "null")),
            list(song("music/a", "", "a", crc = "4294967296")), list(song("music/a", "", "a", crc = "-1")), list(song("music/a", "", "a", crc = "\"7\"")),
        )
        for (json in broken) assertEquals(json, MusicListProblem.DAMAGED, problemOf(json))
        for (size in 0 until good.length) assertEquals(MusicListProblem.DAMAGED, problemOf(good.take(size)))
    }

    @Test
    fun deepNestingIsSkipped() {
        val deep = "[".repeat(40_000) + "]".repeat(40_000)
        assertEquals(0, read("""{"version": 1, "new": $deep, "songs": []}""").songs.size)
    }

    @Test
    fun tooLongLists() {
        val good = list(*Array(4) { song("music/$it.mp3", "", "$it.mp3") })
        assertEquals(4, read(good, limits.copy(maxSongs = 4)).songs.size)
        assertEquals(MusicListProblem.TOO_LARGE, problemOf(good, limits.copy(maxSongs = 3)))
        assertEquals(4, read(good, limits.copy(maxBytes = good.length.toLong())).songs.size)
        assertEquals(MusicListProblem.TOO_LARGE, problemOf(good, limits.copy(maxBytes = good.length - 1L)))
    }

    @Test
    fun anErrorOfTheStorageIsNotDamage() {
        val failure = IOException("The card is gone")
        val input = object : InputStream() {
            override fun read(): Int = throw failure
        }
        assertSame(failure, assertThrows(IOException::class.java) { MusicList.read(input, limits) })
    }

    @Test
    fun readsTheLyricsItWrote() {
        val plain = ListedSong("music/Music/one.mp3", "/storage/emulated/0/Music/one.mp3", "Music/", "one.mp3", 5, 7)
        val list = MusicList(listOf(plain.copy(lyrics = ListedLyrics("music (2)/Music/one.lrc", 2_048, 12_345)), plain.copy("music/Music/two.mp3", fileName = "two.mp3")), emptyList())
        val output = ByteArrayOutputStream()
        list.write(output)
        val json = output.toString("UTF-8")
        assertTrue(json, """"crc32":7,"lyrics":{"entry":"music (2)/Music/one.lrc","sizeBytes":2048,"crc32":12345}},{"entry":"music/Music/two.mp3"""" in json)
        assertTrue(json, json.endsWith(""""crc32":7}],"leftOut":[]}"""))
        assertEquals(list, read(json))
        assertEquals(list, list.withLyricsUpTo(output.size().toLong()))
        assertEquals(list.copy(songs = list.songs.map { it.copy(lyrics = null) }), list.withLyricsUpTo(output.size() - 1L))
    }

    @Test
    fun lyricsThatCantBeRightLeaveTheSongGood() {
        fun lyricsOf(lyrics: String): ListedLyrics? {
            val list = read(list(song("music/a.mp3", "", "a.mp3", """, "lyrics": $lyrics""")))
            assertEquals(lyrics, listOf("music/a.mp3") to 0, list.songs.map { it.entry } to list.refused.size)
            return list.songs.single().lyrics
        }
        fun lyrics(entry: String, size: Long = 5, crc: Long = 7) = """{"entry": ${JSONObject.quote(entry)}, "sizeBytes": $size, "crc32": $crc, "new": [1]}"""
        val largest = 512L * 1024
        assertEquals(ListedLyrics("music (2)/B.LRC", largest, 0xFFFFFFFFL), lyricsOf(lyrics("music (2)/B.LRC", largest, 0xFFFFFFFFL)))
        val bad = listOf("music/../a.lrc", "/music/a.lrc", "music/a\\b.lrc", "other/a.lrc", "a.lrc", "music/a.txt", "music/a.lrc.apk", "music").map { lyrics(it) } +
            listOf(lyrics("music/a.lrc", 0), lyrics("music/a.lrc", -1), lyrics("music/a.lrc", largest + 1)) +
            listOf(lyrics("music/a.lrc", crc = -1), lyrics("music/a.lrc", crc = 0x100000000L), "{}", """{"entry": "music/a.lrc", "sizeBytes": 5}""")
        for (json in bad) assertNull(json, lyricsOf(json))
        for (json in listOf("[]", "\"a\"", """{"entry": "music/a.lrc", "sizeBytes": "5", "crc32": 7}""")) {
            assertEquals(json, MusicListProblem.DAMAGED, problemOf(list(song("music/a.mp3", "", "a.mp3", """, "lyrics": $json"""))))
        }
    }
}
