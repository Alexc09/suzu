package dev.musicplayer.music_player.car

import android.os.Bundle
import androidx.media3.common.MediaItem
import dev.musicplayer.music_player.extras.QueueReplacements
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** The car's Shuffle all replaces the queue inside the service, so the app must be told (extras/QueueReplacements). */
@RunWith(RobolectricTestRunner::class)
class CarShuffleAllReportTest {
    private val replacements = QueueReplacements()
    private val session = CarTestKit.store().also { it.save(CarTestKit.snapshotJson) }
        .let { CarTestKit.session(it, replacements = replacements) }

    private fun row(mediaId: String) = MediaItem.Builder().setMediaId(mediaId).build()

    @Test
    fun theLibraryTabsShuffleAllRowTellsTheAppTheWholeShuffledLibrary() {
        val queue = session.queueFor(listOf(row("shuffle-all")))!!.get()

        val change = requireNotNull(replacements.take())
        assertEquals(QueueReplacements.CAR_SHUFFLE_ALL, change.source)
        assertEquals(queue.mediaItems.map { it.mediaId.toLong() }, change.songIds)
        assertEquals(CarTestKit.songs.map { it.id }.toSet(), change.songIds.toSet())
    }

    @Test
    fun aVoiceRequestToShuffleEverythingTellsTheAppToo() {
        val voice = MediaItem.Builder()
            .setMediaId("")
            .setRequestMetadata(
                MediaItem.RequestMetadata.Builder().setSearchQuery("").setExtras(Bundle()).build(),
            )
            .build()

        session.queueFor(listOf(voice))!!.get()

        assertEquals(QueueReplacements.CAR_SHUFFLE_ALL, replacements.take()?.source)
    }

    @Test
    fun playingOneSongOrAPlaylistTellsTheAppNothing() {
        session.queueFor(listOf(row("playlist:9")))?.get()
        assertNull(replacements.take())
    }
}
