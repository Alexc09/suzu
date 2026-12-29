package dev.musicplayer.music_player.fullbackup

import android.util.JsonReader
import android.util.JsonToken
import android.util.JsonWriter
import dev.musicplayer.music_player.lyrics.LyricsText
import dev.musicplayer.music_player.lyrics.SongFileLocation
import dev.musicplayer.music_player.songfile.comparableFileName
import java.io.FilterInputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream

/** The lyrics file beside a song. Songs that differ only in their ending can have the same one. */
data class ListedLyrics(val entry: String, val sizeBytes: Long, val crc32: Long)

/** A song in a full backup: its file in the zip, and where it was on the phone. */
data class ListedSong(
    val entry: String,
    /** The full path on the phone that made the backup. Only for finding the song in playlists. */
    val path: String,
    /** `Music/Pop/`; empty for a song that was in no folder. */
    val relativePath: String,
    val fileName: String,
    val sizeBytes: Long,
    val crc32: Long,
    /** Null too when the list names lyrics that can't be right. */
    val lyrics: ListedLyrics? = null,
)

/** A song that the backup does not hold, and why ([MusicList.UNREADABLE]). */
data class LeftOutSong(val path: String, val title: String, val reason: String)

/** Wanted: [maxBytes] 64 MB and [maxSongs] 200,000, as many as files in the zip. */
data class MusicListLimits(val maxBytes: Long, val maxSongs: Int, val names: ZipNameRules)

enum class MusicListProblem { DAMAGED, TOO_LARGE, NEWER_VERSION }

class UnreadableMusicListException(val problem: MusicListProblem, message: String, cause: Throwable? = null) :
    IOException(message, cause)

/**
 * `music.json`, the list of songs in a full backup (docs/backup-format.md). It is written last, so it
 * names only songs that are whole in the zip.
 */
data class MusicList(
    val songs: List<ListedSong>,
    val leftOut: List<LeftOutSong>,
    /** Only after reading: files that this version doesn't restore, by their place or kind. */
    val refused: List<ListedSong> = emptyList(),
) {
    /** This list, or the same one without lyrics when they make it larger than [maxBytes], which no restore reads. */
    fun withLyricsUpTo(maxBytes: Long): MusicList {
        if (songs.all { it.lyrics == null }) return this
        var bytes = 0L
        write(object : OutputStream() {
            override fun write(byte: Int) { bytes++ }
            override fun write(from: ByteArray, at: Int, count: Int) { bytes += count }
        })
        return if (bytes <= maxBytes) this else copy(songs = songs.map { it.copy(lyrics = null) })
    }

    /** Does not close [output]. */
    fun write(output: OutputStream) {
        val json = JsonWriter(output.writer(Charsets.UTF_8).buffered())
        json.beginObject().name(VERSION).value(CURRENT_VERSION)
        json.name(SONGS).beginArray()
        for (song in songs) {
            json.beginObject()
                .name(ENTRY).value(song.entry)
                .name(PATH).value(song.path)
                .name(RELATIVE_PATH).value(song.relativePath)
                .name(FILE_NAME_KEY).value(song.fileName)
                .name(SIZE_BYTES).value(song.sizeBytes)
                .name(CRC32).value(song.crc32)
            song.lyrics?.let {
                json.name(LYRICS).beginObject()
                    .name(ENTRY).value(it.entry)
                    .name(SIZE_BYTES).value(it.sizeBytes)
                    .name(CRC32).value(it.crc32)
                    .endObject()
            }
            json.endObject()
        }
        json.endArray().name(LEFT_OUT).beginArray()
        for (song in leftOut) {
            json.beginObject()
                .name(PATH).value(song.path)
                .name(TITLE).value(song.title)
                .name(REASON).value(song.reason)
                .endObject()
        }
        json.endArray().endObject()
        json.flush()
    }

    companion object {
        const val FILE_NAME = "music.json"

        /** The reason of a song whose file could not be read, or is none that a restore takes. */
        const val UNREADABLE = "unreadable"

        private const val CURRENT_VERSION = 1L
        private const val MAX_CRC32 = 0xFFFFFFFFL

        private const val VERSION = "version"
        private const val SONGS = "songs"
        private const val LEFT_OUT = "leftOut"
        private const val ENTRY = "entry"
        private const val PATH = "path"
        private const val RELATIVE_PATH = "relativePath"
        private const val FILE_NAME_KEY = "fileName"
        private const val SIZE_BYTES = "sizeBytes"
        private const val CRC32 = "crc32"
        private const val LYRICS = "lyrics"
        private const val KIND = "kind"
        private const val TITLE = "title"
        private const val REASON = "reason"

        /**
         * Reads a list that a stranger may have written. A song with an unsafe place, or with a file or
         * name in the zip that an earlier song has, goes to [refused]. An error of [input] itself passes
         * through. Does not close [input].
         */
        fun read(input: InputStream, limits: MusicListLimits): MusicList {
            val limited = LimitedStream(input, limits.maxBytes)
            val json = JsonReader(limited.reader(Charsets.UTF_8).buffered())
            return try {
                Parser(json, limits).parse()
            } catch (e: UnreadableMusicListException) {
                throw e
            } catch (e: IOException) {
                // The JSON reader's own errors are of this type too.
                throw if (e === limited.failure) e else damaged(e)
            } catch (e: IllegalStateException) {
                // The reader's answer to another type than the one asked for.
                throw damaged(e)
            } catch (e: NumberFormatException) {
                throw damaged(e)
            }
        }

        private fun damaged(cause: Exception) =
            UnreadableMusicListException(MusicListProblem.DAMAGED, "The list of songs is broken: ${cause.message}", cause)

        private fun tooLarge() =
            UnreadableMusicListException(MusicListProblem.TOO_LARGE, "The list of songs is too long")
    }

    private class Parser(private val json: JsonReader, private val limits: MusicListLimits) {
        private val songs = ArrayList<ListedSong>()
        private val leftOut = ArrayList<LeftOutSong>()
        private val refused = ArrayList<ListedSong>()
        private val entries = HashSet<String>()

        fun parse(): MusicList {
            val seen = HashSet<String>()
            json.beginObject()
            while (json.hasNext()) {
                val name = json.nextName()
                check(seen.add(name)) { "$name is there twice" }
                when (name) {
                    VERSION -> readVersion()
                    SONGS -> readEach(::readSong)
                    LEFT_OUT -> readEach(::readLeftOut)
                    else -> json.skipValue()
                }
            }
            json.endObject()
            check(json.peek() == JsonToken.END_DOCUMENT) { "More after the end" }
            check(VERSION in seen && SONGS in seen) { "No version or no songs" }
            return MusicList(songs, leftOut, refused)
        }

        private fun readVersion() {
            val version = number()
            check(version >= 1) { "Version $version" }
            if (version > CURRENT_VERSION) {
                throw UnreadableMusicListException(MusicListProblem.NEWER_VERSION, "Made by a newer version of the app")
            }
        }

        private fun readEach(readOne: () -> Unit) {
            json.beginArray()
            while (json.hasNext()) {
                if (songs.size + refused.size + leftOut.size >= limits.maxSongs) throw tooLarge()
                readOne()
            }
            json.endArray()
        }

        private fun readSong() {
            val texts = HashMap<String, String>()
            var sizeBytes: Long? = null
            var crc32: Long? = null
            var lyrics: ListedLyrics? = null
            var isOtherKind = false
            json.beginObject()
            while (json.hasNext()) {
                when (val name = json.nextName()) {
                    ENTRY, PATH, RELATIVE_PATH, FILE_NAME_KEY -> texts[name] = text()
                    SIZE_BYTES -> sizeBytes = number()
                    CRC32 -> crc32 = number()
                    LYRICS -> lyrics = readLyrics()
                    // Version 1 has only songs. A file of a later kind must not be taken for one.
                    KIND -> { isOtherKind = true; json.skipValue() }
                    else -> json.skipValue()
                }
            }
            json.endObject()
            val song = ListedSong(
                entry = texts.need(ENTRY),
                path = texts.need(PATH),
                relativePath = texts.need(RELATIVE_PATH),
                fileName = texts.need(FILE_NAME_KEY),
                sizeBytes = checkNotNull(sizeBytes) { "No size" },
                crc32 = checkNotNull(crc32) { "No checksum" },
                lyrics = lyrics,
            )
            check(song.sizeBytes >= 0 && song.crc32 in 0..MAX_CRC32) { "A size or checksum that can't be" }
            val isGood = !isOtherKind && isSafe(song) && entries.add(comparableFileName(song.entry))
            (if (isGood) songs else refused) += song
        }

        /** Null for lyrics that can't be right: the song is good without them. */
        private fun readLyrics(): ListedLyrics? {
            var entry: String? = null
            var sizeBytes: Long? = null
            var crc32: Long? = null
            json.beginObject()
            while (json.hasNext()) {
                when (json.nextName()) {
                    ENTRY -> entry = text()
                    SIZE_BYTES -> sizeBytes = number()
                    CRC32 -> crc32 = number()
                    else -> json.skipValue()
                }
            }
            json.endObject()
            return ListedLyrics(entry ?: return null, sizeBytes ?: return null, crc32 ?: return null).takeIf(::isGood)
        }

        private fun isGood(lyrics: ListedLyrics): Boolean =
            isBelowMusicRoot(lyrics.entry) &&
                lyrics.entry.endsWith(SongFileLocation.LRC_ENDING, ignoreCase = true) &&
                lyrics.sizeBytes in 1..LyricsText.MAX_LYRICS_BYTES &&
                lyrics.crc32 in 0..MAX_CRC32

        private fun isBelowMusicRoot(entry: String): Boolean =
            limits.names.isSafePath(entry) && FullBackupPlan.isMusicRoot(entry.substringBefore(ZipNameRules.SEPARATOR))

        /** The place on the phone is checked with the entry, as it is the same text. */
        private fun isSafe(song: ListedSong): Boolean =
            isBelowMusicRoot(song.entry) &&
                song.entry.substringAfter(ZipNameRules.SEPARATOR, "") == song.relativePath + song.fileName &&
                limits.names.isSafePart(song.fileName) &&
                (song.relativePath.isEmpty() || song.relativePath.endsWith(ZipNameRules.SEPARATOR))

        private fun readLeftOut() {
            val texts = HashMap<String, String>()
            json.beginObject()
            while (json.hasNext()) {
                when (val name = json.nextName()) {
                    PATH, TITLE, REASON -> texts[name] = text()
                    else -> json.skipValue()
                }
            }
            json.endObject()
            leftOut += LeftOutSong(texts.need(PATH), texts.need(TITLE), texts.need(REASON))
        }

        private fun Map<String, String>.need(name: String): String = checkNotNull(this[name]) { "No $name" }

        // The reader would also take a text for a number, and the other way round.
        private fun text(): String {
            check(json.peek() == JsonToken.STRING) { "Not a text" }
            return json.nextString()
        }

        private fun number(): Long {
            check(json.peek() == JsonToken.NUMBER) { "Not a number" }
            return json.nextLong()
        }
    }

    /** Throws as soon as more than [maxBytes] were read. */
    private class LimitedStream(input: InputStream, private val maxBytes: Long) : FilterInputStream(input) {
        private var readBytes = 0L

        /** What the stream itself threw. */
        var failure: IOException? = null
            private set

        override fun read(): Int = noting { super.read() }.also { if (it >= 0) count(1) }

        override fun read(into: ByteArray, at: Int, count: Int): Int =
            noting { super.read(into, at, count) }.also { if (it > 0) count(it) }

        private inline fun noting(read: () -> Int): Int =
            try {
                read()
            } catch (e: IOException) {
                failure = e
                throw e
            }

        private fun count(bytes: Int) {
            readBytes += bytes
            if (readBytes > maxBytes) throw tooLarge()
        }
    }
}
