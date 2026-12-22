package dev.musicplayer.music_player.bridge

import android.content.Context
import android.os.Looper
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.Timeline
import androidx.media3.session.MediaController
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.playback.KnownSongs
import dev.musicplayer.music_player.playback.PlaybackService
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ServiceController

/**
 * Delete from phone drops deleted songs before the current one, and Undo puts them back, with one
 * range replace through the real session: one timeline change, the current song keeps playing.
 */
@RunWith(RobolectricTestRunner::class)
class QueueRangeTest {
    private lateinit var service: ServiceController<PlaybackService>
    private lateinit var session: MediaSession
    private lateinit var controller: MediaController

    @Before
    fun setUp() {
        service = Robolectric.buildService(PlaybackService::class.java).create()
        session = service.get().onGetSession(
            MediaSession.ControllerInfo.createTestOnlyControllerInfo(
                "dev.musicplayer.music_player", 1, 10_001, 0, 0, true, android.os.Bundle.EMPTY, true,
            ),
        )!!
        val context = ApplicationProvider.getApplicationContext<Context>()
        val future = MediaController.Builder(context, session.token).buildAsync()
        idle()
        controller = future.get()
        for (songId in SONG_IDS) {
            KnownSongs.inThisProcess.remember(songId, mediaStoreIdOf(songId))
        }
    }

    @After
    fun tearDown() {
        controller.release()
        service.destroy()
    }

    @Test
    fun dropsAndPutsBackSongsBeforeTheCurrentOneWithoutTouchingIt() {
        controller.setMediaItems(SONG_IDS.map { songItem(it) }, /* startIndex= */ 3, /* startPositionMs= */ 0L)
        idle()
        var timelineChanges = 0
        val transitions = mutableListOf<MediaItem?>()
        session.player.addListener(object : Player.Listener {
            override fun onTimelineChanged(timeline: Timeline, reason: Int) {
                timelineChanges++
            }

            override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                transitions.add(mediaItem)
            }
        })

        // Songs 2 and 3 are deleted: replace 0..3 with song 1 alone.
        QueueRange.replace(controller, fromIndex = 0, toIndex = 3, items = listOf(songItem(SONG_IDS[0])))
        idle()
        val player = session.player
        assertEquals(listOf(1L, 4L, 5L), queueIds())
        assertEquals(1, player.currentMediaItemIndex)
        assertEquals("one timeline change", 1, timelineChanges)

        // Undo: put them back before the current song.
        QueueRange.replace(controller, fromIndex = 0, toIndex = 1, items = SONG_IDS.take(3).map { songItem(it) })
        idle()
        assertEquals(SONG_IDS, queueIds())
        assertEquals(3, player.currentMediaItemIndex)
        assertEquals("4", player.currentMediaItem!!.mediaId)
        assertEquals("the current song must not restart or change", emptyList<MediaItem?>(), transitions)
    }

    /** Queue › Clear and its Undo. */
    @Test
    fun dropsSongsAfterTheCurrentOneAndPutsThemBackIntoAnEmptyRange() {
        controller.setMediaItems(SONG_IDS.map { songItem(it) }, /* startIndex= */ 0, /* startPositionMs= */ 0L)
        idle()
        QueueRange.replace(controller, fromIndex = 1, toIndex = 4, items = emptyList())
        idle()
        assertEquals(listOf(1L, 5L), queueIds())
        QueueRange.replace(controller, fromIndex = 1, toIndex = 1, items = listOf(2L, 3L, 4L).map { songItem(it) })
        idle()
        assertEquals(SONG_IDS, queueIds())
        assertEquals(0, session.player.currentMediaItemIndex)
    }

    @Test
    fun refusesARangeThatHoldsTheCurrentSongOrLeavesTheQueue() {
        controller.setMediaItems(SONG_IDS.map { songItem(it) }, /* startIndex= */ 2, /* startPositionMs= */ 0L)
        idle()

        val bad = listOf(0L to 3L, 2L to 3L, -1L to 1L, 1L to 0L, 3L to SONG_IDS.size + 1L)
        for ((from, to) in bad) {
            assertThrows(IllegalArgumentException::class.java) {
                QueueRange.replace(controller, from, to, emptyList())
            }
        }
        idle()
        assertEquals(SONG_IDS, queueIds())
    }

    @Test
    fun newTagsChangeTheSongsInPlaceWithOneChange() {
        controller.setMediaItems(SONG_IDS.map { songItem(it) }, /* startIndex= */ 2, /* startPositionMs= */ 5_000L)
        idle()
        var timelineChanges = 0
        val transitions = mutableListOf<MediaItem?>()
        session.player.addListener(object : Player.Listener {
            override fun onTimelineChanged(timeline: Timeline, reason: Int) {
                timelineChanges++
            }

            override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                transitions.add(mediaItem)
            }
        })

        QueueFacts.update(controller, listOf(songItem(2, title = "New 2"), songItem(3, title = "New 3"), songItem(9)))
        idle()

        val player = session.player
        assertEquals(SONG_IDS, queueIds())
        assertEquals(
            listOf("Made-up song 1", "New 2", "New 3", "Made-up song 4", "Made-up song 5"),
            SONG_IDS.indices.map { player.getMediaItemAt(it).mediaMetadata.title.toString() },
        )
        assertEquals("New 3", player.mediaMetadata.title.toString())
        assertEquals(2, player.currentMediaItemIndex)
        assertEquals(5_000L, player.currentPosition)
        assertEquals(1, timelineChanges)
        assertEquals(emptyList<MediaItem?>(), transitions)
    }

    /** Android gave the file a new id, and the bridge knows it before the service got the new library. */
    @Test
    fun newTagsWithANewAddressLeaveTheCurrentSongWhereItIs() {
        controller.setMediaItems(SONG_IDS.map { songItem(it) }, /* startIndex= */ 2, /* startPositionMs= */ 5_000L)
        idle()
        KnownSongs.inThisProcess.remember(3, 9_003)

        QueueFacts.update(controller, listOf(songItem(3, title = "New 3")))
        idle()

        val player = session.player
        assertEquals("New 3", player.mediaMetadata.title.toString())
        assertEquals("9003", player.currentMediaItem!!.localConfiguration!!.uri.lastPathSegment)
        assertEquals(2, player.currentMediaItemIndex)
        assertEquals(5_000L, player.currentPosition)
    }

    private fun queueIds(): List<Long> {
        val player = session.player
        return (0 until player.mediaItemCount).map { player.getMediaItemAt(it).mediaId.toLong() }
    }

    private fun songItem(songId: Long, title: String = "Made-up song $songId"): MediaItem =
        QueueItemMapping.toMediaItem(
            QueueItem(
                songId = songId,
                mediaStoreId = mediaStoreIdOf(songId),
                uri = "content://media/external/audio/media/${mediaStoreIdOf(songId)}",
                title = title,
                artist = "Made-up Band",
                album = "Album",
                durationMs = 180_000L,
            ),
        )

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    private fun mediaStoreIdOf(songId: Long): Long = songId + MEDIA_STORE_OFFSET

    private companion object {
        val SONG_IDS = listOf(1L, 2L, 3L, 4L, 5L)
        const val MEDIA_STORE_OFFSET = 1_000L
    }
}
