package dev.musicplayer.music_player.car

import android.net.Uri
import com.google.common.util.concurrent.MoreExecutors
import dev.musicplayer.music_player.extras.QueueReplacements
import dev.musicplayer.music_player.playback.KnownSongs
import dev.musicplayer.music_player.playback.RecordedPlay
import dev.musicplayer.music_player.playback.SongsOnPhone
import java.io.File
import java.nio.file.Files
import kotlin.random.Random

/** Made-up songs and lists for the car tests (never the owner's library). */
object CarTestKit {
    val songs = listOf(
        CarSong(1, 101, "Paper Lanterns", "Mira Vale", "Night Market", 200_000, "Music/Anime/OST/lanterns.mp3", 1_700_000_001),
        CarSong(2, 102, "Ember Road", "Mira Vale", "Night Market", 180_000, "Music/Anime/OST/ember.mp3", 1_700_000_002),
        CarSong(3, 103, "Glass Harbour", "The Quiet Hours", "Hymns", 240_000, "Music/harbour.flac", 1_700_000_003),
        CarSong(4, 104, "Café Noir", "", "", 150_000, "Music/cafe.mp3", 1_700_000_004),
        CarSong(5, 105, "ほたる", "Aoi", "Natsu", 210_000, "Music/Anime/OST/hotaru.mp3", 1_700_000_005),
    )

    fun library(
        recentSongIds: List<Long> = listOf(3, 1),
        isAiOn: Boolean = true,
        mixes: List<CarMix> = listOf(CarMix("Calm · Glass Harbour, Ember Road & more", listOf(3, 2), id = 6, name = "Calm")),
        smartPlaylists: List<CarPlaylist> = listOf(CarPlaylist(4, "Calm evenings", listOf(5, 3))),
    ) = CarLibrary(
        // In the app's order: by album, each in track order; the song without an album last.
        songs = listOf<Long>(3, 5, 1, 2, 4).map { id -> songs.first { it.id == id } },
        recentSongIds = recentSongIds,
        recentLimit = 50,
        favouriteSongIds = listOf(2),
        playlists = listOf(CarPlaylist(9, "Road trip", listOf(2, 3, 2, 1))),
        smartPlaylists = smartPlaylists,
        mixes = mixes,
        // In the app's order: folders by song count, artists by song count then name, songs by title.
        folders = listOf(CarFolder("Music", "Anime/OST", listOf(2, 1, 5)), CarFolder("Music", "", listOf(4, 3))),
        artists = listOf(CarArtist("Mira Vale", listOf(2, 1)), CarArtist("Aoi", listOf(5)), CarArtist("The Quiet Hours", listOf(3)), CarArtist("", listOf(4))),
        isAiOn = isAiOn,
        playRule = CarPlayRule(countMinSeconds = 30, countMinPercent = 50),
    )

    /**
     * The same library as the app sends it (CarHostApi.setCarLibrary). The Dart test
     * test/app/car_library_snapshot_test.dart builds this same file, so both sides agree.
     */
    val snapshotJson: String
        get() = requireNotNull(CarTestKit::class.java.getResource("/car/snapshot_v1.json")).readText()

    /** The phone's MediaStore: these songs, each with its file. */
    fun songsOnPhone(songs: List<CarSong> = this.songs) =
        SongsOnPhone(songs.associate { it.mediaStoreId to requireNotNull(it.path) })

    fun artworkUri(mediaStoreId: Long): Uri = Uri.parse("content://test.carartwork/song/$mediaStoreId")

    fun tree(library: CarLibrary = library(), waitingPlays: List<RecordedPlay> = emptyList()) =
        CarBrowseTree(library, FakeCarWords, ::artworkUri, waitingPlays)

    fun store(knownSongs: KnownSongs = KnownSongs()): CarLibraryStore {
        val folder: File = Files.createTempDirectory("car").toFile()
        return CarLibraryStore(File(folder, "car_library.json"), knownSongs)
    }

    fun session(
        store: CarLibraryStore,
        waitingPlays: List<RecordedPlay> = emptyList(),
        replacements: QueueReplacements = QueueReplacements(),
        onPhone: SongsOnPhone = songsOnPhone(),
    ) = CarLibrarySession(
        store = store,
        words = FakeCarWords,
        waitingPlays = { waitingPlays },
        artworkUriOf = ::artworkUri,
        songsOnPhone = { onPhone },
        background = MoreExecutors.newDirectExecutorService(),
        mainThread = MoreExecutors.directExecutor(),
        random = Random(1),
        replacements = replacements,
    )
}

/** English words as in res/values/strings.xml, without Android resources. */
object FakeCarWords : CarWords {
    override val recentlyPlayed = "Recently played"
    override val playlists = "Playlists"
    override val soundMixes = "Sound mixes"
    override val library = "Library"
    override val shuffleAll = "Shuffle all"
    override val folders = "Folders"
    override val artists = "Artists"
    override val favourites = "Favourites"
    override val favouritesSubtitle = "Songs with a heart"
    override val smartPlaylistSubtitle = "Built from rules you set"
    override val unknownArtist = "Unknown artist"
    override val noHistory = "Songs you play show here"
    override val openAppFirst = "Open the app on your phone to pick your music"
    override val searchSongs = "Songs"
    override val searchArtists = "Artists"
    override val searchPlaylists = "Playlists"
    override fun songCount(count: Int) = if (count == 1) "1 song" else "$count songs"
    override fun folderCount(count: Int) = if (count == 1) "1 folder" else "$count folders"
    override fun artistCount(count: Int) = if (count == 1) "1 artist" else "$count artists"
    override fun folderRoot(topFolder: String) = "Songs directly in $topFolder"
    override fun folderPath(path: String) = path.split('/').filter { it.isNotEmpty() }.joinToString(" › ")
}
