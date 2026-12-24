package dev.musicplayer.music_player.car

import dev.musicplayer.music_player.playback.RecordedPlay
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/** One song as the car shows and plays it. */
data class CarSong(
    val id: Long,
    val mediaStoreId: Long,
    val title: String,
    /** Empty when unknown. */
    val artist: String,
    val album: String,
    val durationMs: Long,
    /** From the storage root, with the file's name; null in a snapshot saved before it was sent. */
    val path: String? = null,
    /** When the file last changed; null in a snapshot saved before it was sent. */
    val modifiedSec: Long? = null,
)

data class CarPlaylist(val id: Long, val name: String, val songIds: List<Long>)

/** [id] and [name] are the app's own for "Playing from"; null in a snapshot saved before they were sent. */
data class CarMix(val title: String, val songIds: List<Long>, val id: Long? = null, val name: String? = null)

/** A folder: [path] is below [topFolder] ("Anime/OST"), empty for songs right in it. */
data class CarFolder(val topFolder: String, val path: String, val songIds: List<Long>)

/** An artist; an empty [name] is "Unknown artist". */
data class CarArtist(val name: String, val songIds: List<Long>)

/** Dart's play rule (tuning.json `plays`), for plays the app has not saved yet. */
data class CarPlayRule(val countMinSeconds: Long, val countMinPercent: Long) {
    fun counts(playedMs: Long, durationMs: Long): Boolean =
        playedMs >= countMinSeconds * MS_PER_SECOND ||
            (durationMs > 0 && playedMs * PERCENT >= durationMs * countMinPercent)

    private companion object {
        const val MS_PER_SECOND = 1_000L
        const val PERCENT = 100L
    }
}

/**
 * Everything the car's browse tree shows, as the app last sent it (CarHostApi.setCarLibrary).
 * Flutter works out the lists (the user's folders, playlists, mixes and play history), so the
 * car shows the same as the app; Kotlin only reads them. Format: docs/architecture.md ›
 * Android Auto.
 */
class CarLibrary(
    val songs: List<CarSong>,
    val recentSongIds: List<Long>,
    val recentLimit: Int,
    val favouriteSongIds: List<Long>,
    val playlists: List<CarPlaylist>,
    /** Smart playlists with the songs their rules matched when the app sent this; empty while AI is off. */
    val smartPlaylists: List<CarPlaylist>,
    val mixes: List<CarMix>,
    val folders: List<CarFolder>,
    val artists: List<CarArtist>,
    val isAiOn: Boolean,
    val playRule: CarPlayRule,
    /** False before the app has sent a snapshot (it has never run, or never scanned). */
    val isFromApp: Boolean = true,
) {
    private val songById: Map<Long, CarSong> = songs.associateBy { it.id }

    /** The smart playlists the car shows and finds: only while the AI features are on. */
    val shownSmartPlaylists: List<CarPlaylist> get() = if (isAiOn) smartPlaylists else emptyList()

    fun song(songId: Long): CarSong? = songById[songId]

    /** [songIds] that are still songs, in order. */
    fun songsOf(songIds: List<Long>): List<CarSong> = songIds.mapNotNull(songById::get)

    /**
     * Recently played, newest first: plays the playback service recorded since the app last
     * saved them ([waitingPlays], counted by the app's play rule), then the app's list.
     */
    fun recentSongIdsWith(waitingPlays: List<RecordedPlay>): List<Long> {
        val newest = waitingPlays
            .filter { play -> song(play.songId)?.let { playRule.counts(play.playedMs, it.durationMs) } == true }
            .sortedByDescending { it.startedAtMs }
            .map { it.songId }
        return (newest + recentSongIds).distinct().take(recentLimit)
    }

    companion object {
        const val FORMAT_VERSION = 1

        val NOTHING_FROM_APP = CarLibrary(
            songs = emptyList(),
            recentSongIds = emptyList(),
            recentLimit = 0,
            favouriteSongIds = emptyList(),
            playlists = emptyList(),
            smartPlaylists = emptyList(),
            mixes = emptyList(),
            folders = emptyList(),
            artists = emptyList(),
            isAiOn = false,
            playRule = CarPlayRule(countMinSeconds = 30, countMinPercent = 50),
            isFromApp = false,
        )

        /**
         * [json] with the songs from [last] in each smart playlist the app sent without songs, because it does
         * not know them now, as text to save and as the library it holds: a large snapshot is read only once. One
         * that is not in [last] is left out. Throws [IllegalArgumentException] for a snapshot that is not valid.
         */
        fun withLastLists(json: String, last: List<CarPlaylist>): Pair<String, CarLibrary> = try {
            val root = JSONObject(json)
            val playlists = root.optJSONArray("smartPlaylists")?.objects().orEmpty()
            val completeJson = if (playlists.all { it.has("songIds") }) {
                json
            } else {
                val lastSongIds = last.associate { it.id to it.songIds }
                playlists.filterNot { it.has("songIds") }.forEach { playlist ->
                    lastSongIds[playlist.getLong("id")]?.let { playlist.put("songIds", JSONArray(it)) }
                }
                root.put("smartPlaylists", JSONArray(playlists.filter { it.has("songIds") })).toString()
            }
            completeJson to fromJson(root)
        } catch (e: JSONException) {
            throw IllegalArgumentException("Car library snapshot is not valid: ${e.message}", e)
        }

        /** Reads a snapshot; throws [IllegalArgumentException] for one that is not valid. */
        fun parse(json: String): CarLibrary = try {
            fromJson(JSONObject(json))
        } catch (e: JSONException) {
            throw IllegalArgumentException("Car library snapshot is not valid: ${e.message}", e)
        }

        private fun fromJson(root: JSONObject): CarLibrary {
            val version = root.getInt("version")
            require(version == FORMAT_VERSION) { "Car library snapshot version $version, expected $FORMAT_VERSION" }
            val rule = root.getJSONObject("playRule")
            val songs = root.getJSONArray("songs").objects().map { song ->
                CarSong(
                    id = song.getLong("id"),
                    mediaStoreId = song.getLong("mediaStoreId"),
                    title = song.getString("title"),
                    artist = song.getString("artist"),
                    album = song.getString("album"),
                    durationMs = song.getLong("durationMs"),
                    path = if (song.has("path")) song.getString("path") else null,
                    modifiedSec = if (song.has("modifiedSec")) song.getLong("modifiedSec") else null,
                )
            }
            songs.forEach { require(it.id > 0 && it.mediaStoreId > 0) { "Song ${it.id} has no MediaStore id" } }
            return CarLibrary(
                songs = songs,
                recentSongIds = root.getJSONArray("recentSongIds").longs(),
                recentLimit = root.getInt("recentLimit"),
                favouriteSongIds = root.getJSONArray("favouriteSongIds").longs(),
                playlists = root.getJSONArray("playlists").objects().map(::playlistOf),
                // Snapshots saved before smart playlists have none.
                smartPlaylists = root.optJSONArray("smartPlaylists")?.objects()?.map(::playlistOf).orEmpty(),
                mixes = root.getJSONArray("mixes").objects().map {
                    CarMix(
                        title = it.getString("title"),
                        songIds = it.getJSONArray("songIds").longs(),
                        id = if (it.has("id")) it.getLong("id") else null,
                        name = if (it.has("name")) it.getString("name") else null,
                    )
                },
                folders = root.getJSONArray("folders").objects().map {
                    CarFolder(it.getString("topFolder"), it.getString("path"), it.getJSONArray("songIds").longs())
                },
                artists = root.getJSONArray("artists").objects().map {
                    CarArtist(it.getString("name"), it.getJSONArray("songIds").longs())
                },
                isAiOn = root.getBoolean("isAiOn"),
                playRule = CarPlayRule(rule.getLong("countMinSeconds"), rule.getLong("countMinPercent")),
            )
        }

        private fun playlistOf(json: JSONObject) =
            CarPlaylist(json.getLong("id"), json.getString("name"), json.getJSONArray("songIds").longs())

        private fun JSONArray.objects(): List<JSONObject> = List(length(), ::getJSONObject)

        private fun JSONArray.longs(): List<Long> = List(length(), ::getLong)
    }
}
