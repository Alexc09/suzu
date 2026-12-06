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
 * The bulk "replace upcoming" command goes from a MediaController through the real session, as
 * the bridge sends it: one timeline change, the current song untouched, and only known songs
 * played from a MediaStore URI built by the session.
 */
@RunWith(RobolectricTestRunner::class)
class UpcomingQueueTest {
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
        for (songId in SONG_IDS + NEW_SONG_IDS) {
            KnownSongs.inThisProcess.remember(songId, mediaStoreIdOf(songId))
        }
    }

    @After
    fun tearDown() {
        controller.release()
        service.destroy()
    }

    @Test
    fun replacesTheUpcomingSongsInOneChangeAndKeepsTheCurrentSong() {
        controller.setMediaItems(SONG_IDS.map(::songItem), /* startIndex= */ 1, /* startPositionMs= */ 0L)
        idle()
        var timelineChanges = 0
        val transitions = mutableListOf<MediaItem?>()
        session.player.addListener(object : Player.Listener {
            // Not onEvents: it batches every change of one looper turn into a single call.
            override fun onTimelineChanged(timeline: Timeline, reason: Int) {
                timelineChanges++
            }

            override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                transitions.add(mediaItem)
            }
        })

        UpcomingQueue.replace(controller, fromIndex = 2, items = NEW_SONG_IDS.map(::songItem))
        idle()

        val player = session.player
        assertEquals(
            listOf(SONG_IDS[0], SONG_IDS[1]) + NEW_SONG_IDS,
            (0 until player.mediaItemCount).map { player.getMediaItemAt(it).mediaId.toLong() },
        )
        assertEquals(1, player.currentMediaItemIndex)
        assertEquals(SONG_IDS[1].toString(), player.currentMediaItem!!.mediaId)
        assertEquals("one timeline change for the whole replace", 1, timelineChanges)
        assertEquals("the current song must not restart or change", emptyList<MediaItem?>(), transitions)
    }

    /** Play next of several songs with nothing queued: they become the queue in the given order. */
    @Test
    fun anEmptyQueueTakesTheSongsInOrderWithTheFirstCurrent() {
        UpcomingQueue.replace(controller, fromIndex = 0, items = NEW_SONG_IDS.map(::songItem))
        idle()

        val player = session.player
        assertEquals(NEW_SONG_IDS, (0 until player.mediaItemCount).map { player.getMediaItemAt(it).mediaId.toLong() })
        assertEquals(0, player.currentMediaItemIndex)
    }

    @Test
    fun unknownSongsAreDroppedAndCallerUrisAreNeverPlayed() {
        controller.setMediaItems(SONG_IDS.map(::songItem), /* startIndex= */ 0, /* startPositionMs= */ 0L)
        idle()

        UpcomingQueue.replace(
            controller,
            fromIndex = 1,
            items = listOf(
                songItem(NEW_SONG_IDS[0], callerUri = "https://example.com/track.mp3"),
                songItem(UNKNOWN_SONG_ID),
                MediaItem.Builder().setMediaId("not-a-song").setUri("file:///sdcard/a.mp3").build(),
                songItem(NEW_SONG_IDS[1], callerUri = "file:///data/data/other/secret.xml"),
            ),
        )
        idle()

        val player = session.player
        val queue = (0 until player.mediaItemCount).map(player::getMediaItemAt)
        assertEquals(listOf(SONG_IDS[0], NEW_SONG_IDS[0], NEW_SONG_IDS[1]), queue.map { it.mediaId.toLong() })
        for (item in queue.drop(1)) {
            assertEquals(
                "content://media/external/audio/media/${mediaStoreIdOf(item.mediaId.toLong())}",
                item.localConfiguration!!.uri.toString(),
            )
        }
    }

    @Test
    fun refusesToReplaceTheCurrentSongOrEarlier() {
        controller.setMediaItems(SONG_IDS.map(::songItem), /* startIndex= */ 2, /* startPositionMs= */ 0L)
        idle()

        for (fromIndex in listOf(-1L, 0L, 2L, SONG_IDS.size + 1L)) {
            assertThrows(IllegalArgumentException::class.java) {
                UpcomingQueue.replace(controller, fromIndex, NEW_SONG_IDS.map(::songItem))
            }
        }
        idle()
        assertEquals(SONG_IDS.size, session.player.mediaItemCount)
    }

    private fun songItem(songId: Long, callerUri: String? = null): MediaItem {
        val item = QueueItemMapping.toMediaItem(
            QueueItem(
                songId = songId,
                mediaStoreId = mediaStoreIdOf(songId),
                uri = "content://media/external/audio/media/${mediaStoreIdOf(songId)}",
                title = "Made-up song $songId",
                artist = "Made-up Band",
                album = "Album",
                durationMs = 180_000L,
            ),
        )
        return if (callerUri == null) item else item.buildUpon().setUri(callerUri).build()
    }

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    private fun mediaStoreIdOf(songId: Long): Long = songId + MEDIA_STORE_OFFSET

    private companion object {
        val SONG_IDS = listOf(1L, 2L, 3L, 4L, 5L)
        val NEW_SONG_IDS = listOf(11L, 12L, 13L)

        /** Never remembered, so the session must drop it. */
        const val UNKNOWN_SONG_ID = 99_999L
        const val MEDIA_STORE_OFFSET = 1_000L
    }
}
