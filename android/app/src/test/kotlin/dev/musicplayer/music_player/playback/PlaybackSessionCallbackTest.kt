package dev.musicplayer.music_player.playback

import android.media.AudioManager
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Metadata
import androidx.media3.common.MimeTypes
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.extractor.metadata.id3.ApicFrame
import androidx.media3.extractor.metadata.id3.TextInformationFrame
import androidx.media3.session.MediaLibraryService.MediaLibrarySession
import androidx.media3.session.MediaSession
import androidx.media3.session.SessionCommand
import androidx.test.core.app.ApplicationProvider
import com.google.common.collect.ImmutableList
import dev.musicplayer.music_player.car.CarMediaId
import dev.musicplayer.music_player.car.CarTestKit
import dev.musicplayer.music_player.car.mediaId
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.android.controller.ServiceController

/**
 * Another app must not make the player open a URI of its choosing (file://, https://, another
 * app's content provider), and an untrusted app gets playback buttons only.
 */
@OptIn(UnstableApi::class) // createTestOnlyControllerInfo
@RunWith(RobolectricTestRunner::class)
class PlaybackSessionCallbackTest {
    private lateinit var service: ServiceController<PlaybackService>
    private lateinit var session: MediaSession
    private lateinit var callback: PlaybackSessionCallback

    @Before
    fun setUp() {
        service = Robolectric.buildService(PlaybackService::class.java).create()
        session = service.get().onGetSession(controller(isTrusted = true))!!
        callback = newCallback()
    }

    @After
    fun tearDown() {
        service.destroy()
    }

    @Test
    fun untrustedControllerGetsPlaybackButtonsButCannotChangeTheQueue() {
        val result = callback.onConnectAsync(session, controller(isTrusted = false)).get()

        assertTrue(result.isAccepted)
        val commands = result.availablePlayerCommands
        for (allowed in listOf(
            Player.COMMAND_PLAY_PAUSE,
            Player.COMMAND_STOP,
            Player.COMMAND_SEEK_TO_NEXT,
            Player.COMMAND_SEEK_TO_PREVIOUS,
            Player.COMMAND_SEEK_IN_CURRENT_MEDIA_ITEM,
            Player.COMMAND_GET_METADATA,
        )) {
            assertTrue("command $allowed should be allowed", commands.contains(allowed))
        }
        for (blocked in listOf(Player.COMMAND_SET_MEDIA_ITEM, Player.COMMAND_CHANGE_MEDIA_ITEMS)) {
            assertFalse("command $blocked should be blocked", commands.contains(blocked))
        }
        assertFalse(
            result.availableSessionCommands.contains(SessionCommand.COMMAND_CODE_LIBRARY_GET_ITEM),
        )
    }

    @Test
    fun trustedControllerKeepsTheFullCommandSet() {
        val result = callback.onConnectAsync(session, controller(isTrusted = true)).get()

        assertTrue(result.availablePlayerCommands.contains(Player.COMMAND_SET_MEDIA_ITEM))
        assertTrue(result.availablePlayerCommands.contains(Player.COMMAND_CHANGE_MEDIA_ITEMS))
        assertTrue(
            result.availableSessionCommands.contains(SessionCommand.COMMAND_CODE_LIBRARY_GET_ITEM),
        )
    }

    @Test
    fun untrustedControllerCannotAddItems() {
        rememberSong(songId = KNOWN_SONG_ID, mediaStoreId = KNOWN_MEDIA_STORE_ID)

        val added = callback.onAddMediaItems(
            session,
            controller(isTrusted = false),
            mutableListOf(item(KNOWN_SONG_ID.toString(), "https://example.com/track.mp3")),
        ).get()

        assertEquals(emptyList<MediaItem>(), added)
    }

    @Test
    fun callerUriIsNeverPlayedForAKnownSong() {
        rememberSong(songId = KNOWN_SONG_ID, mediaStoreId = KNOWN_MEDIA_STORE_ID)
        for (callerUri in CALLER_URIS) {
            val added = callback.onAddMediaItems(
                session,
                controller(isTrusted = true),
                mutableListOf(item(KNOWN_SONG_ID.toString(), callerUri)),
            ).get()

            assertEquals(1, added.size)
            assertEquals(
                "content://media/external/audio/media/$KNOWN_MEDIA_STORE_ID",
                added.single().localConfiguration!!.uri.toString(),
            )
            assertNull(added.single().requestMetadata.mediaUri)
        }
    }

    @Test
    fun aFileOpenedFromAnotherAppPlaysFromItsOwnAddressNeverAsAStream() {
        openedFiles[-1L] = Uri.parse("content://com.example.files/list.m3u8")
        val added = callback.onAddMediaItems(
            session,
            controller(isTrusted = true),
            mutableListOf(item("-1", "https://example.com/track.mp3")),
        ).get().single()

        assertEquals("content://com.example.files/list.m3u8", added.localConfiguration!!.uri.toString())
        // Without a type, Media3 looks for its HLS module, which the app does not have, and crashes.
        assertEquals(MimeTypes.AUDIO_UNKNOWN, added.localConfiguration!!.mimeType)
    }

    /** Any app can read the session's details with the token Media3 gives to every controller. */
    @Test
    fun aHiddenSongNamesNothingAlsoNotFromTheTagsInItsFile() {
        rememberSong(songId = KNOWN_SONG_ID, mediaStoreId = KNOWN_MEDIA_STORE_ID)
        val details = MediaMetadata.Builder().setTitle("Paper Lanterns").setArtist("Made-Up Band").setAlbumTitle("Dusk")
            .setExtras(Bundle().apply { putLong("mediaStoreId", KNOWN_MEDIA_STORE_ID) }).build()
        fun queued() = callback.onAddMediaItems(
            session,
            controller(isTrusted = true),
            mutableListOf(MediaItem.Builder().setMediaId("$KNOWN_SONG_ID").setMediaMetadata(details).build()),
        ).get().single()

        assertEquals("before", "Paper Lanterns", queued().mediaMetadata.title)
        hiddenSongIds += KNOWN_SONG_ID
        val hidden = queued()
        hiddenSongIds.clear()
        assertEquals("after", "Paper Lanterns", queued().mediaMetadata.title)

        assertEquals("the app's widgets", OwnSongDetails("Paper Lanterns", "Made-Up Band"), hidden.localConfiguration!!.tag)
        // As ExoPlayer does: the file's tags first, then what the item says.
        val tags = Metadata(
            listOf("TIT2", "TPE1", "TPE2", "TALB", "TCOM", "TEXT", "TPE3", "TCON").map {
                TextInformationFrame(it, null, ImmutableList.of("from the tags"))
            } + listOf("TRCK" to "3/12", "TDRC" to "2001-02-03", "TDRL" to "2001-02-03").map { (id, value) ->
                TextInformationFrame(id, null, ImmutableList.of(value))
            } + ApicFrame("image/png", null, 3, byteArrayOf(1, 2, 3)),
        )
        val shown = MediaMetadata.Builder().populateFromMetadata(tags).populate(hidden.mediaMetadata).build()
        assertEquals(hidden.mediaMetadata, shown)
        assertEquals(HIDDEN_TITLE, shown.title)
        assertEquals(listOf("", "", "", ""), listOf(shown.artist, shown.albumTitle, shown.albumArtist, shown.genre))
        assertNull(shown.artworkData)
        assertEquals(Uri.EMPTY, shown.artworkUri)
        assertNull(shown.extras)
    }

    @Test
    fun itemsThatAreNotKnownSongsAreDropped() {
        rememberSong(songId = KNOWN_SONG_ID, mediaStoreId = KNOWN_MEDIA_STORE_ID)
        val requested = CALLER_URIS.flatMap { callerUri ->
            listOf(item(UNKNOWN_SONG_ID.toString(), callerUri), item("not-a-song", callerUri), item("-3", callerUri))
        } + item(KNOWN_SONG_ID.toString(), "https://example.com/other.mp3")

        val added = callback.onAddMediaItems(session, controller(isTrusted = true), requested.toMutableList()).get()

        assertEquals(listOf(KNOWN_SONG_ID.toString()), added.map { it.mediaId })
    }

    @Test
    fun setMediaItemsStartsAtTheSameSongAfterDroppingUnknownItems() {
        rememberSong(songId = KNOWN_SONG_ID, mediaStoreId = KNOWN_MEDIA_STORE_ID)
        val requested = mutableListOf(
            item("not-a-song", "file:///sdcard/Download/a.mp3"),
            item(KNOWN_SONG_ID.toString(), "https://example.com/track.mp3"),
        )

        val result = callback.onSetMediaItems(
            session, controller(isTrusted = true), requested, /* startIndex= */ 1, /* startPositionMs= */ 5_000L,
        ).get()

        assertEquals(listOf(KNOWN_SONG_ID.toString()), result.mediaItems.map { it.mediaId })
        assertEquals(0, result.startIndex)
        assertEquals(5_000L, result.startPositionMs)
    }

    @Test
    fun artworkIsRebuiltFromTheSongNotTakenFromTheCaller() {
        rememberSong(songId = KNOWN_SONG_ID, mediaStoreId = KNOWN_MEDIA_STORE_ID)
        val requested = item(KNOWN_SONG_ID.toString(), "https://example.com/track.mp3").buildUpon()
            .setMediaMetadata(
                androidx.media3.common.MediaMetadata.Builder()
                    .setArtworkUri(Uri.parse("content://com.other.app.provider/private/cover.jpg"))
                    .setArtworkData(byteArrayOf(1, 2, 3), androidx.media3.common.MediaMetadata.PICTURE_TYPE_FRONT_COVER)
                    .build(),
            )
            .build()

        val added = callback.onAddMediaItems(session, controller(isTrusted = true), mutableListOf(requested)).get()

        val metadata = added.single().mediaMetadata
        assertEquals("content://media/external/audio/media/$KNOWN_MEDIA_STORE_ID", metadata.artworkUri.toString())
        assertNull(metadata.artworkData)
    }

    /** An item as another app would send it: the URI in both places the old code read. */
    private fun item(mediaId: String, callerUri: String): MediaItem =
        MediaItem.Builder()
            .setMediaId(mediaId)
            .setUri(callerUri)
            .setRequestMetadata(MediaItem.RequestMetadata.Builder().setMediaUri(Uri.parse(callerUri)).build())
            .build()

    private fun controller(isTrusted: Boolean): MediaSession.ControllerInfo =
        MediaSession.ControllerInfo.createTestOnlyControllerInfo(
            if (isTrusted) "dev.musicplayer.music_player" else "com.example.other",
            /* pid= */ 1,
            /* uid= */ if (isTrusted) 10_001 else 10_002,
            /* libraryVersion= */ 0,
            /* interfaceVersion= */ 0,
            isTrusted,
            Bundle.EMPTY,
            /* isPackageNameVerified= */ true,
        )

    private val knownSongs = KnownSongs()

    private fun rememberSong(songId: Long, mediaStoreId: Long) = knownSongs.remember(songId, mediaStoreId)

    private fun newCallback(isCarDevice: Boolean = false): PlaybackSessionCallback {
        val context = ApplicationProvider.getApplicationContext<android.content.Context>()
        val guard = BluetoothResumeGuard(
            context.getSystemService(AudioManager::class.java),
            { 0L },
            Handler(Looper.getMainLooper()),
            isAutoPlayOn = { false },
            onAutoPlay = {},
        )
        val store = CarTestKit.store(knownSongs).also { it.save(CarTestKit.snapshotJson) }
        return PlaybackSessionCallback(guard, knownSongs::mediaStoreIdOf, CarTestKit.session(store), openedFileUriOf = openedFiles::get, hiddenTitleOf = { songId -> HIDDEN_TITLE.takeIf { songId in hiddenSongIds } }, isCarDevice = isCarDevice) {
            carGrants += it
        }
    }

    private val openedFiles = mutableMapOf<Long, Uri>()

    private val hiddenSongIds = mutableSetOf<Long>()

    private val carGrants = mutableListOf<String>()

    private fun carController(packageName: String = "com.google.android.projection.gearhead"): MediaSession.ControllerInfo =
        MediaSession.ControllerInfo.createTestOnlyControllerInfo(
            packageName,
            /* pid= */ 2,
            /* uid= */ 10_003,
            /* libraryVersion= */ 0,
            /* interfaceVersion= */ 0,
            /* trusted= */ false,
            Bundle.EMPTY,
            /* isPackageNameVerified= */ true,
        )

    @Test
    fun androidAutoMayBrowseAndQueueButGetsNoShuffleSwitch() {
        val result = callback.onConnectAsync(session, carController()).get()

        assertTrue(result.availableSessionCommands.contains(SessionCommand.COMMAND_CODE_LIBRARY_GET_CHILDREN))
        assertTrue(result.availableSessionCommands.contains(SessionCommand.COMMAND_CODE_LIBRARY_SEARCH))
        assertTrue(result.availablePlayerCommands.contains(Player.COMMAND_SET_MEDIA_ITEM))
        assertFalse(result.availablePlayerCommands.contains(Player.COMMAND_SET_SHUFFLE_MODE))
        assertEquals(listOf("com.google.android.projection.gearhead"), carGrants)
    }

    @Test
    fun onAPhoneAnAppNamedLikeACarsMediaCentreGetsPlaybackButtonsOnly() {
        for (name in listOf("com.android.car.media", "com.android.car.carlauncher")) {
            val onPhone = callback.onConnectAsync(session, carController(name)).get()
            assertFalse(name, onPhone.availableSessionCommands.contains(SessionCommand.COMMAND_CODE_LIBRARY_GET_CHILDREN))
            assertFalse(name, onPhone.availablePlayerCommands.contains(Player.COMMAND_SET_MEDIA_ITEM))
            assertEquals(name, emptyList<String>(), carGrants)
        }
        val inCar = newCallback(isCarDevice = true).onConnectAsync(session, carController("com.android.car.media")).get()
        assertTrue(inCar.availableSessionCommands.contains(SessionCommand.COMMAND_CODE_LIBRARY_GET_CHILDREN))
    }

    @Test
    fun aTappedCarRowBecomesItsWholeQueueInOneChange() {
        val row = CarMediaId.Song(CarMediaId.Playlist(9), position = 1, songId = 3)

        val queue = callback.onSetMediaItems(
            session, carController(), mutableListOf(MediaItem.Builder().setMediaId(row.text).build()), C.INDEX_UNSET, C.TIME_UNSET,
        ).get()

        assertEquals(listOf("2", "3", "2", "1"), queue.mediaItems.map { it.mediaId })
        assertEquals(1, queue.startIndex)
        assertEquals("content://media/external/audio/media/103", queue.mediaItems[1].localConfiguration?.uri.toString())
        assertEquals("Glass Harbour", queue.mediaItems[1].mediaMetadata.title)
    }

    @Test
    fun aVoiceRequestPlaysWhatItNames() {
        val request = MediaItem.Builder()
            .setRequestMetadata(MediaItem.RequestMetadata.Builder().setSearchQuery("road trip").build())
            .build()

        val queue = callback.onSetMediaItems(session, carController(), mutableListOf(request), C.INDEX_UNSET, C.TIME_UNSET).get()

        assertEquals(listOf("2", "3", "2", "1"), queue.mediaItems.map { it.mediaId })
        assertEquals(0, queue.startIndex)
    }

    @Test
    fun aVoiceRequestThatMatchesNothingKeepsTheQueue() {
        val request = MediaItem.Builder()
            .setRequestMetadata(MediaItem.RequestMetadata.Builder().setSearchQuery("no such song").build())
            .build()

        val result = runCatching {
            callback.onSetMediaItems(session, carController(), mutableListOf(request), C.INDEX_UNSET, C.TIME_UNSET).get()
        }

        assertTrue(result.isFailure)
    }

    @Test
    fun anUntrustedAppCannotPlayACarRow() {
        val result = runCatching {
            callback.onSetMediaItems(
                session, controller(isTrusted = false),
                mutableListOf(MediaItem.Builder().setMediaId(CarMediaId.ShuffleAll.text).build()), C.INDEX_UNSET, C.TIME_UNSET,
            ).get()
        }

        assertTrue(result.isFailure)
    }

    @Test
    fun theCarPagesThroughLongLists() {
        val firstPage = callback.onGetChildren(session as MediaLibrarySession, carController(), CarTestKit.library().folders[0].mediaId.text, 0, 2, null).get()
        val secondPage = callback.onGetChildren(session as MediaLibrarySession, carController(), CarTestKit.library().folders[0].mediaId.text, 1, 2, null).get()

        assertEquals(listOf("Ember Road", "Paper Lanterns"), firstPage.value!!.map { it.mediaMetadata.title.toString() })
        assertEquals(listOf("ほたる"), secondPage.value!!.map { it.mediaMetadata.title.toString() })
    }

    private companion object {
        const val KNOWN_SONG_ID = 7L
        const val KNOWN_MEDIA_STORE_ID = 42L
        const val UNKNOWN_SONG_ID = 999L
        const val HIDDEN_TITLE = "Opened file"
        val CALLER_URIS = listOf(
            "file:///data/data/dev.musicplayer.music_player/shared_prefs/secrets.xml",
            "https://example.com/track.mp3",
            "content://com.other.app.provider/private/1",
            "content://media/external/audio/media/1",
        )
    }
}
