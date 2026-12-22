package dev.musicplayer.music_player.car

import android.content.ContentUris
import android.content.Context
import android.os.Looper
import android.provider.MediaStore
import androidx.annotation.OptIn
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.playback.PlaybackService
import dev.musicplayer.music_player.playback.SavedQueueStore
import dev.musicplayer.music_player.playback.SongArtwork
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.util.ReflectionHelpers

/** A rescan can give a song's file a new MediaStore id while the song is in the queue. */
@OptIn(UnstableApi::class)
@RunWith(RobolectricTestRunner::class)
class QueueAddressesTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val ids = CarTestKit.songs.associate { it.id to it.mediaStoreId }.toMutableMap()
    private val player = ExoPlayer.Builder(context).build().apply {
        setMediaItems(CarTestKit.songs.map { itemOf(it) }, 2, 0)
    }
    private val addresses = QueueAddresses(player, ids::get).also(player::addListener)

    /** As PlaybackSessionCallback puts a song in the queue. */
    private fun itemOf(song: CarSong) = MediaItem.Builder()
        .setMediaId(song.id.toString())
        .setUri(ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, song.mediaStoreId))
        .setMediaMetadata(
            MediaMetadata.Builder().setTitle(song.title).setArtworkUri(SongArtwork.uriOf(song.mediaStoreId)).build(),
        )
        .build()

    @After
    fun release() = player.release()

    private fun items(player: Player) = (0 until player.mediaItemCount).map(player::getMediaItemAt)

    private fun fileIds(player: Player) = items(player).map { it.localConfiguration!!.uri.lastPathSegment!!.toLong() }

    @Test
    fun songsBeforeAndAfterTheCurrentOneGetTheirNewAddress() {
        ids[1] = 901
        ids[5] = 905
        val before = items(player)

        addresses.refresh()

        assertEquals(listOf(901L, 102L, 103L, 104L, 905L), fileIds(player))
        assertEquals(2, player.currentMediaItemIndex)
        assertEquals(SongArtwork.uriOf(905), player.getMediaItemAt(4).mediaMetadata.artworkUri)
        assertEquals(before.map { it.mediaId to it.mediaMetadata.title }, items(player).map { it.mediaId to it.mediaMetadata.title })
    }

    @Test
    fun theSongPlayingNowGetsItWhenTheNextOneStarts() {
        ids[3] = 903
        addresses.refresh()
        assertEquals("another address would start it again", 103L, fileIds(player)[2])

        player.seekToNextMediaItem()
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals(903L, fileIds(player)[2])
        assertEquals(3, player.currentMediaItemIndex)
    }

    @Test
    fun aFileOpenedFromAnotherAppAndSongsThatDidNotChangeStayAsTheyAre() {
        player.addMediaItem(MediaItem.Builder().setMediaId("-1").setUri("content://com.example.files/1").build())
        val before = items(player)
        addresses.refresh()
        assertEquals(before, items(player))
    }

    @Test
    fun theServiceDoesItWhenTheAppSendsItsSongs() {
        ReflectionHelpers.setStaticField(SavedQueueStore::class.java, "shared", null)
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
        val store = CarLibraryStore.inThisProcess(context)
        store.save(CarTestKit.snapshotJson)
        val service = Robolectric.buildService(PlaybackService::class.java).create()
        shadowOf(Looper.getMainLooper()).idle()
        val servicePlayer = ReflectionHelpers.getField<MediaSession>(service.get(), "session").player
        servicePlayer.setMediaItems(CarTestKit.songs.map { itemOf(it) })

        store.save(CarTestKit.snapshotJson.replace("\"mediaStoreId\": 104", "\"mediaStoreId\": 904"))
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals(listOf(101L, 102L, 103L, 904L, 105L), fileIds(servicePlayer))
        service.destroy()
        // KnownSongs lives as long as the process: other tests expect the usual ids.
        store.save(CarTestKit.snapshotJson)
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
    }
}
