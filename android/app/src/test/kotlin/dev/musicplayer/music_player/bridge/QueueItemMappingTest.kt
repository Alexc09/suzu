package dev.musicplayer.music_player.bridge

import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.test.core.app.ApplicationProvider
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** A queue item whose media id is not a song id (for example from another app) must not crash. */
@RunWith(RobolectricTestRunner::class)
class QueueItemMappingTest {
    private lateinit var player: ExoPlayer

    @Before
    fun setUp() {
        player = ExoPlayer.Builder(ApplicationProvider.getApplicationContext()).build()
    }

    @After
    fun tearDown() {
        player.release()
    }

    @Test
    fun songIdOfANonNumericMediaIdIsNull() {
        assertNull(QueueItemMapping.songIdOf(item("not-a-song")))
        assertNull(QueueItemMapping.songIdOf(item("")))
        assertEquals(12L, QueueItemMapping.songIdOf(item("12")))
    }

    @Test
    fun playerStateSkipsItemsThatAreNotSongs() {
        player.setMediaItems(listOf(item("12"), item("not-a-song"), item("34")), /* startIndex= */ 2, 0L)

        val state = QueueItemMapping.toPlayerState(player)

        assertEquals(listOf(12L, 34L), state.queueSongIds)
        assertEquals(34L, state.currentSongId)
        // The index points into queueSongIds, so it skips the dropped item too.
        assertEquals(1L, state.currentIndex)
    }

    @Test
    fun playerStateStaysPlayingWhileTheNextSongLoads() {
        player.setMediaItems(listOf(item("12"), item("34")))
        player.prepare()
        player.play()
        player.seekToNextMediaItem()

        assertEquals(Player.STATE_BUFFERING, player.playbackState)
        assertFalse("No sound yet", player.isPlaying)
        assertTrue(QueueItemMapping.toPlayerState(player).isPlaying)

        player.pause()
        assertFalse("A real pause shows at once", QueueItemMapping.toPlayerState(player).isPlaying)
    }

    @Test
    fun playerStateIsNotPlayingBeforeThePlayerIsReadied() {
        player.setMediaItems(listOf(item("12")))
        player.play()

        assertFalse(QueueItemMapping.toPlayerState(player).isPlaying)
    }

    @Test
    fun playerStateSaysWhenThePositionWasRead() {
        player.setMediaItems(listOf(item("12")), /* startIndex= */ 0, 0L)
        val beforeUs = System.nanoTime() / 1_000

        val state = QueueItemMapping.toPlayerState(player)

        val afterUs = System.nanoTime() / 1_000
        val readAtUs = state.positionAtUs!!
        assertTrue(readAtUs in beforeUs..afterUs)
    }

    @Test
    fun playerStateWhenTheCurrentItemIsNotASong() {
        player.setMediaItems(listOf(item("12"), item("not-a-song")), /* startIndex= */ 1, 0L)

        val state = QueueItemMapping.toPlayerState(player)

        assertEquals(listOf(12L), state.queueSongIds)
        assertNull(state.currentSongId)
        assertEquals(-1L, state.currentIndex)
    }

    @Test
    fun mediaItemCarriesTheCoverUriAndNoEmptyArtist() {
        val metadata = QueueItemMapping.toMediaItem(queueItem(artist = "", album = "")).mediaMetadata

        assertNull(metadata.artist)
        assertNull(metadata.albumTitle)
        assertEquals("Song", metadata.title)
        assertEquals("content://media/external/audio/media/42", metadata.artworkUri.toString())
    }

    @Test
    fun mediaItemShowsUnknownArtistLikeTheApp() {
        val metadata = QueueItemMapping.toMediaItem(queueItem(artist = " ", album = ""), "Unknown artist").mediaMetadata

        assertEquals("Unknown artist", metadata.artist)
    }

    @Test
    fun mediaItemKeepsARealArtist() {
        val metadata = QueueItemMapping.toMediaItem(queueItem(artist = "IU", album = "Palette")).mediaMetadata

        assertEquals("IU", metadata.artist)
        assertEquals("Palette", metadata.albumTitle)
    }

    private fun queueItem(artist: String, album: String) = QueueItem(
        songId = 7,
        mediaStoreId = 42,
        uri = "content://media/external/audio/media/42",
        title = "Song",
        artist = artist,
        album = album,
        durationMs = 1000,
    )

    private fun item(mediaId: String): MediaItem =
        MediaItem.Builder().setMediaId(mediaId).setUri("content://media/external/audio/media/1").build()
}
