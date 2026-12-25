package dev.musicplayer.music_player.playback

import android.content.Context
import android.os.Bundle
import android.os.Looper
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import androidx.media3.common.Timeline
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaController
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.language.AppLanguage
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ServiceController

/** The app's language changes while a queue plays: its songs with no artist take the new words, in place. */
@RunWith(RobolectricTestRunner::class)
class QueueWordsTest {
    private val app = ApplicationProvider.getApplicationContext<Context>()
    private lateinit var language: AppLanguage
    private lateinit var service: ServiceController<PlaybackService>
    private lateinit var session: MediaSession
    private lateinit var controller: MediaController

    @Before
    fun setUp() {
        AppLanguage.forget()
        language = AppLanguage.inThisProcess(app)
        language.pick("en")
        service = Robolectric.buildService(PlaybackService::class.java).create()
        session = service.get().onGetSession(
            MediaSession.ControllerInfo.createTestOnlyControllerInfo(
                "dev.musicplayer.music_player", 1, 10_001, 0, 0, true, Bundle.EMPTY, true,
            ),
        )!!
        val future = MediaController.Builder(app, session.token).buildAsync()
        idle()
        controller = future.get()
        for (songId in 1L..4L) KnownSongs.inThisProcess.remember(songId, songId + 100)
    }

    @After
    fun tearDown() {
        controller.release()
        service.destroy()
        language.pick(null)
        AppLanguage.forget()
    }

    @Test
    fun `songs with no artist take the new language, and the current one plays on`() {
        val unknown = language.text(R.string.unknown_artist)
        controller.setMediaItems(
            listOf(song(1, "Made-up Band"), song(2, unknown), song(3, "Made-up Band"), song(4, unknown)),
            /* startIndex= */ 1,
            /* startPositionMs= */ 5_000L,
        )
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

        for ((picked, word) in listOf("de" to "Unbekannter Künstler", "fr" to "Artiste inconnu")) {
            language.pick(picked)
            idle()
            assertEquals(listOf("Made-up Band", word, "Made-up Band", word), artists())
            assertEquals(word, session.player.mediaMetadata.artist.toString())
        }
        assertEquals("one change for each language", 2, timelineChanges)
        assertEquals(1, session.player.currentMediaItemIndex)
        assertEquals(5_000L, session.player.currentPosition)
        assertEquals(emptyList<MediaItem?>(), transitions)
    }

    @Test
    fun `a hidden title takes the new language, also of a library song`() {
        val hidden = language.text(R.string.opened_file_hidden_title)
        val player = ExoPlayer.Builder(app).build()
        fun hiddenSong(id: String) = MediaItem.Builder().setMediaId(id).setUri("file:///made-up").setTag(OwnSongDetails("Made-up", "Made-up Band"))
            .setMediaMetadata(HiddenSongDetails.metadata(hidden)).build()
        val words = QueueWords(language)
        // Its own title, by chance the same words.
        player.setMediaItems(listOf(hiddenSong("-5"), hiddenSong("7"), song(8, "Made-up Band").buildUpon().setUri("file:///made-up").setMediaMetadata(MediaMetadata.Builder().setTitle(hidden).build()).build()))
        language.pick("de")
        words.refresh(player)
        val german = language.text(R.string.opened_file_hidden_title)
        val facts = (0..2).map { player.getMediaItemAt(it).mediaMetadata }
        assertEquals(listOf(german, german, hidden), facts.map { it.title.toString() })
        assertEquals(listOf(german, german), facts.take(2).map { it.displayTitle.toString() })
        player.release()
    }

    @Test
    fun `a queue without such songs is left alone`() {
        controller.setMediaItems(listOf(song(1, "Made-up Band"), song(2, "Unknown artist choir")))
        idle()
        var timelineChanges = 0
        session.player.addListener(object : Player.Listener {
            override fun onTimelineChanged(timeline: Timeline, reason: Int) {
                timelineChanges++
            }
        })
        language.pick("de")
        idle()
        assertEquals(listOf("Made-up Band", "Unknown artist choir"), artists())
        assertEquals(0, timelineChanges)
    }

    private fun artists(): List<String> {
        val player = session.player
        return (0 until player.mediaItemCount).map { player.getMediaItemAt(it).mediaMetadata.artist.toString() }
    }

    private fun song(id: Long, artist: String): MediaItem = MediaItem.Builder()
        .setMediaId(id.toString())
        .setMediaMetadata(MediaMetadata.Builder().setTitle("Made-up song $id").setArtist(artist).setIsPlayable(true).build())
        .build()

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()
}
