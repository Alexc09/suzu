package dev.musicplayer.music_player.playback

import android.media.AudioManager
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.annotation.OptIn
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.MediaSession
import androidx.media3.session.SessionCommand
import androidx.test.core.app.ApplicationProvider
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

    private fun newCallback(): PlaybackSessionCallback {
        val context = ApplicationProvider.getApplicationContext<android.content.Context>()
        val guard = BluetoothResumeGuard(
            context.getSystemService(AudioManager::class.java),
            { 0L },
            Handler(Looper.getMainLooper()),
        )
        return PlaybackSessionCallback(guard, knownSongs::mediaStoreIdOf)
    }

    private companion object {
        const val KNOWN_SONG_ID = 7L
        const val KNOWN_MEDIA_STORE_ID = 42L
        const val UNKNOWN_SONG_ID = 999L
        val CALLER_URIS = listOf(
            "file:///data/data/dev.musicplayer.music_player/shared_prefs/secrets.xml",
            "https://example.com/track.mp3",
            "content://com.other.app.provider/private/1",
            "content://media/external/audio/media/1",
        )
    }
}
