package dev.musicplayer.music_player.car

import android.content.ContentUris
import android.content.Context
import android.os.Looper
import android.provider.MediaStore
import androidx.annotation.OptIn
import androidx.media3.common.ForwardingPlayer
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.playback.CoverVersions
import dev.musicplayer.music_player.playback.PlaybackService
import dev.musicplayer.music_player.playback.SavedQueueStore
import dev.musicplayer.music_player.playback.SongArtwork
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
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
        player.prepare()
        player.play()
        addresses.refresh()
        assertEquals("another address would start it again", 103L, fileIds(player)[2])

        player.seekToNextMediaItem()
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals(903L, fileIds(player)[2])
        assertEquals(3, player.currentMediaItemIndex)
    }

    @Test
    fun aPausedSongGetsItAtOnceAtTheSamePlace() {
        ids[3] = 903
        for (prepare in listOf(false, true)) {
            if (prepare) player.prepare()
            player.seekTo(2, 61_000)
            ids[3] = ids.getValue(3) + 1
            addresses.refresh()
            assertEquals(ids[3], fileIds(player)[2])
            assertEquals(2, player.currentMediaItemIndex)
            assertEquals(61_000, player.currentPosition)
            assertFalse("without any sound", player.playWhenReady)
            assertEquals("still to be loaded, or loading", prepare, player.playbackState != Player.STATE_IDLE)
        }
    }

    @Test
    fun theSongPlayingNowGetsItWhenItIsPaused() {
        ids[3] = 903
        player.seekTo(2, 61_000)
        player.prepare()
        player.play()
        addresses.refresh()
        assertEquals(103L, fileIds(player)[2])

        player.pause()
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals(903L, fileIds(player)[2])
        assertEquals(61_000, player.currentPosition)
        assertFalse(player.playWhenReady)
    }

    /** From its end, Play starts the song again by itself; a seek would start it now. */
    @Test
    fun aSongThatIsOverGetsItWithoutStarting() {
        val over = object : ForwardingPlayer(player) {
            var seeks = 0
            override fun getPlaybackState() = Player.STATE_ENDED
            override fun getPlayWhenReady() = true
            override fun seekTo(mediaItemIndex: Int, positionMs: Long) {
                seeks++
            }
        }
        ids[3] = 903
        QueueAddresses(over, ids::get).refresh()
        assertEquals(903L, fileIds(player)[2])
        assertEquals(0, over.seeks)
    }

    /** The play stats would count a new play of the same song. */
    @Test
    fun theNewAddressIsToldApartFromANewSong() {
        val renewals = mutableListOf<Boolean>()
        player.addListener(object : Player.Listener {
            override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                renewals += addresses.takeRenewal(mediaItem, reason)
            }
        })
        ids[3] = 903
        addresses.refresh()
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(listOf(true), renewals)
        player.setMediaItems(items(player), 2, 0)
        player.seekToNextMediaItem()
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(listOf(true, false, false), renewals)
    }

    @Test
    fun aChangedCoverGetsANewAddressAlsoWhileTheSongPlays() {
        val covers = CoverVersions.inThisProcess
        CarTestKit.songs.forEach { covers.remember(it.mediaStoreId, 1) }
        addresses.refresh()
        val hidden = items(player)[4].buildUpon().setMediaMetadata(MediaMetadata.Builder().setTitle("Hidden").build()).build()
        player.replaceMediaItem(4, hidden)
        player.prepare()
        player.play()
        player.seekTo(2, 61_000)
        shadowOf(Looper.getMainLooper()).idle()
        val before = items(player)
        val transitions = mutableListOf<MediaItem?>()
        player.addListener(object : Player.Listener {
            override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                transitions += mediaItem
            }
        })

        covers.remember(101, 2) // Found by a scan.
        covers.onTagsSaved(103)
        covers.onTagsSaved(105)
        addresses.refresh()
        shadowOf(Looper.getMainLooper()).idle()

        val after = items(player)
        assertEquals("only the changed songs, never the hidden one", listOf(0, 2), after.indices.filter { after[it] != before[it] })
        assertEquals(SongArtwork.uriOf(103), after[2].mediaMetadata.artworkUri)
        assertNull(after[4].mediaMetadata.artworkUri)
        assertEquals("the song plays on", emptyList<MediaItem>(), transitions)
        assertEquals(61_000, player.currentPosition)
        assertTrue(player.playWhenReady)
    }

    /** As a scan or Edit tags tells it: the picture came from another file of the album, or the date stayed. */
    @Test
    fun theServiceGivesOnlySongsWithAnotherCoverANewAddressAndPlaysOn() {
        ReflectionHelpers.setStaticField(SavedQueueStore::class.java, "shared", null)
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
        CarLibraryStore.inThisProcess(context).save(CarTestKit.snapshotJson)
        val service = Robolectric.buildService(PlaybackService::class.java).create()
        shadowOf(Looper.getMainLooper()).idle()
        val servicePlayer = ReflectionHelpers.getField<MediaSession>(service.get(), "session").player
        servicePlayer.setMediaItems(CarTestKit.songs.map { itemOf(it) }, 2, 61_000)
        shadowOf(Looper.getMainLooper()).idle()
        val before = items(servicePlayer)
        val transitions = mutableListOf<MediaItem?>()
        servicePlayer.addListener(object : Player.Listener {
            override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                transitions += mediaItem
            }
        })

        CoverVersions.inThisProcess.onCoversChanged(listOf(103, 104))
        shadowOf(Looper.getMainLooper()).idle()

        val after = items(servicePlayer)
        assertEquals(listOf(2, 3), after.indices.filter { after[it] != before[it] })
        assertEquals(SongArtwork.uriOf(103), after[2].mediaMetadata.artworkUri)
        assertEquals(fileIds(player), fileIds(servicePlayer))
        assertEquals("the song plays on", emptyList<MediaItem>(), transitions)
        assertEquals(61_000, servicePlayer.currentPosition)
        service.destroy()
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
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

        // The current song too: Play must not read the file that has its old address now.
        servicePlayer.seekTo(0, 61_000)
        store.save(CarTestKit.snapshotJson.replace("\"mediaStoreId\": 101", "\"mediaStoreId\": 901"))
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(901L, fileIds(servicePlayer)[0])
        assertEquals(61_000, servicePlayer.currentPosition)
        service.destroy()
        // KnownSongs lives as long as the process: other tests expect the usual ids.
        store.save(CarTestKit.snapshotJson)
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
    }
}
