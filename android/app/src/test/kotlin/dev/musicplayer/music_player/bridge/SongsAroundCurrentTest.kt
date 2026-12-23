package dev.musicplayer.music_player.bridge

import android.content.Context
import android.net.Uri
import android.os.Looper
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.Timeline
import androidx.media3.session.MediaController
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.playback.KnownSongs
import dev.musicplayer.music_player.playback.PlaybackService
import dev.musicplayer.music_player.playback.pacedPlayer
import dev.musicplayer.music_player.playback.step
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ServiceController
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.TimeUnit

/**
 * Shuffle on and off change the songs before and after the current one. The current song keeps
 * playing, and the app hears of one change, also through the real session.
 */
@RunWith(RobolectricTestRunner::class)
class SongsAroundCurrentTest {
    @get:Rule
    val temp = TemporaryFolder()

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
    fun setsTheSongsOnBothSidesAndTheAppHearsOfOneChange() {
        controller.setMediaItems(SONG_IDS.map { songItem(it) }, /* startIndex= */ 3, /* startPositionMs= */ 5_000L)
        idle()
        val transitions = mutableListOf<MediaItem?>()
        session.player.addListener(object : Player.Listener {
            override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                transitions.add(mediaItem)
            }
        })
        val seen = mutableListOf<Pair<List<Long>, Int>>()
        controller.addListener(object : Player.Listener {
            override fun onEvents(player: Player, events: Player.Events) {
                if (events.contains(Player.EVENT_TIMELINE_CHANGED)) seen.add(idsIn(player) to player.currentMediaItemIndex)
            }
        })

        // Shuffle on: song 4 plays, all others follow.
        replace(currentIndex = 3, before = emptyList(), fromIndex = 4, upcoming = listOf(2, 5, 1, 3))
        idle()
        assertEquals(listOf(4L, 2L, 5L, 1L, 3L), idsIn(session.player))
        assertEquals(0, session.player.currentMediaItemIndex)

        // Off again.
        replace(currentIndex = 0, before = listOf(1, 2, 3), fromIndex = 1, upcoming = listOf(5))
        idle()
        assertEquals(SONG_IDS, idsIn(session.player))
        assertEquals(3, session.player.currentMediaItemIndex)
        assertEquals(5_000L, session.player.currentPosition)

        assertEquals("the current song must not restart or change", emptyList<MediaItem?>(), transitions)
        assertEquals(
            "never a queue with only one side changed",
            setOf(listOf(4L, 2L, 5L, 1L, 3L) to 0, SONG_IDS to 3),
            seen.toSet(),
        )
    }

    @Test
    fun theSongsBetweenTheCurrentOneAndFromIndexStay() {
        controller.setMediaItems(SONG_IDS.map { songItem(it) }, /* startIndex= */ 1, /* startPositionMs= */ 0L)
        idle()
        replace(currentIndex = 1, before = emptyList(), fromIndex = 3, upcoming = listOf(5, 1, 4))
        idle()
        assertEquals(listOf(2L, 3L, 5L, 1L, 4L), idsIn(session.player))
        assertEquals(0, session.player.currentMediaItemIndex)
    }

    @Test
    fun refusesAQueueThatIsNotAsTheAppThinks() {
        assertThrows(IllegalArgumentException::class.java) {
            replace(currentIndex = 0, before = emptyList(), fromIndex = 0, upcoming = listOf(1))
        }
        controller.setMediaItems(SONG_IDS.map { songItem(it) }, /* startIndex= */ 2, /* startPositionMs= */ 0L)
        idle()
        for ((currentIndex, fromIndex) in listOf(1L to 3L, 3L to 4L, 2L to 2L, 2L to 6L)) {
            assertThrows(IllegalArgumentException::class.java) {
                replace(currentIndex, before = emptyList(), fromIndex, upcoming = emptyList())
            }
        }
        idle()
        assertEquals(SONG_IDS, idsIn(session.player))
    }

    /** A real player on made-up silent files, near the end, where it has already opened the next song. */
    @Test
    fun theSongPlaysOnWithoutAStopAndTheNewNextSongFollowsIt() {
        val player = pacedPlayer(ApplicationProvider.getApplicationContext())
        try {
            val files = SONG_IDS.associateWith { File(temp.root, "$it.wav").apply { writeBytes(silence(seconds = 20)) } }
            fun items(vararg songIds: Long) = songIds.map {
                MediaItem.Builder().setMediaId(it.toString()).setUri(Uri.fromFile(files.getValue(it))).build()
            }
            fun waitFor(condition: () -> Boolean) {
                val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
                while (!condition()) {
                    check(System.nanoTime() < endAt) { "Timed out: state ${player.playbackState}, ${player.playerError}" }
                    player.step(5)
                }
            }
            player.setMediaItems(items(1, 2, 3, 4, 5), 3, 17_000L)
            player.playWhenReady = true
            player.prepare()
            waitFor { player.isPlaying && !player.currentTimeline.getWindow(4, Timeline.Window()).isPlaceholder }
            val changes = mutableListOf<String>()
            player.addListener(object : Player.Listener {
                override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                    changes.add("song ${mediaItem?.mediaId}, reason $reason")
                }

                override fun onPlaybackStateChanged(playbackState: Int) {
                    changes.add("state $playbackState")
                }

                override fun onPositionDiscontinuity(old: Player.PositionInfo, new: Player.PositionInfo, reason: Int) {
                    changes.add("jump from ${old.mediaItem?.mediaId} to ${new.mediaItem?.mediaId}")
                }
            })
            val changedAt = player.currentPosition

            SongsAroundCurrent.replace(player, 3, items(), 4, items(2, 5, 1, 3))
            repeat(20) { player.step(5) }
            assertEquals(emptyList<String>(), changes)
            assertEquals(0, player.currentMediaItemIndex)
            assertTrue(player.currentPosition - changedAt in 1..1_000)

            waitFor { player.currentMediaItemIndex == 1 }
            assertEquals("2", player.currentMediaItem?.mediaId)
            repeat(20) { player.step(5) }
            assertEquals(
                "song 2 follows by itself, without a wait",
                listOf("jump from 4 to 2", "song 2, reason ${Player.MEDIA_ITEM_TRANSITION_REASON_AUTO}"),
                changes.sorted(),
            )
        } finally {
            player.release()
        }
    }

    private fun replace(currentIndex: Long, before: List<Long>, fromIndex: Long, upcoming: List<Long>) =
        SongsAroundCurrent.replace(controller, currentIndex, before.map { songItem(it) }, fromIndex, upcoming.map { songItem(it) })

    /** Mono, 16 bits. */
    private fun silence(seconds: Int, sampleRate: Int = 8_000): ByteArray {
        val bytesPerSecond = sampleRate * 2
        val dataSize = seconds * bytesPerSecond
        return ByteBuffer.allocate(44 + dataSize).order(ByteOrder.LITTLE_ENDIAN)
            .put("RIFF".toByteArray()).putInt(36 + dataSize).put("WAVEfmt ".toByteArray()).putInt(16)
            .putShort(1).putShort(1).putInt(sampleRate).putInt(bytesPerSecond).putShort(2).putShort(16)
            .put("data".toByteArray()).putInt(dataSize).array()
    }

    private fun idsIn(player: Player) = (0 until player.mediaItemCount).map { player.getMediaItemAt(it).mediaId.toLong() }

    private fun songItem(songId: Long): MediaItem =
        QueueItemMapping.toMediaItem(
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

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    private fun mediaStoreIdOf(songId: Long): Long = songId + MEDIA_STORE_OFFSET

    private companion object {
        val SONG_IDS = listOf(1L, 2L, 3L, 4L, 5L)
        const val MEDIA_STORE_OFFSET = 1_000L
    }
}
