package dev.musicplayer.music_player.playback

import android.graphics.Bitmap
import android.graphics.Color
import android.net.Uri
import androidx.annotation.OptIn
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.CacheBitmapLoader
import com.google.common.util.concurrent.MoreExecutors
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.util.concurrent.ExecutionException

/** The notification gets the song's cover, and the loader opens nothing but song artwork URIs. */
@OptIn(UnstableApi::class)
@RunWith(RobolectricTestRunner::class)
class SongArtworkTest {
    private val cover: Bitmap = Bitmap.createBitmap(2, 2, Bitmap.Config.ARGB_8888)
    private val requests = mutableListOf<Pair<Long, Int>>()
    private val loader = SongArtworkBitmapLoader(
        { mediaStoreId, sizePx ->
            requests += mediaStoreId to sizePx
            if (mediaStoreId == SONG_WITH_COVER) cover else null
        },
        MoreExecutors.newDirectExecutorService(),
    )

    @Test
    fun artworkUriIsTheSongsMediaStoreUri() {
        assertEquals("content://media/external/audio/media/42", SongArtwork.uriOf(42).toString())
        assertEquals(42L, SongArtwork.mediaStoreIdOf(SongArtwork.uriOf(42)))
    }

    @Test
    fun otherUrisAreNotSongArtwork() {
        for (uri in listOf(
            "content://com.other.app.provider/private/42",
            "file:///sdcard/42",
            "https://example.com/42",
            "content://media/external/audio/albumart/42",
            "content://media/external/audio/media/0",
            "content://media/external/audio/media/abc",
        )) {
            assertNull(uri, SongArtwork.mediaStoreIdOf(Uri.parse(uri)))
        }
    }

    @Test
    fun loadsTheCoverOfASong() {
        assertSame(cover, loader.loadBitmap(SongArtwork.uriOf(SONG_WITH_COVER)).get())
        assertEquals(listOf(SONG_WITH_COVER to SongArtworkBitmapLoader.NOTIFICATION_ARTWORK_PX), requests)
    }

    @Test
    fun songWithoutACoverFails() {
        assertThrows(ExecutionException::class.java) { loader.loadBitmap(SongArtwork.uriOf(7)).get() }
    }

    @Test
    fun otherUrisAreNeverOpened() {
        val future = loader.loadBitmap(Uri.parse("content://com.other.app.provider/private/$SONG_WITH_COVER"))

        assertThrows(ExecutionException::class.java) { future.get() }
        assertTrue(requests.isEmpty())
    }

    private companion object {
        const val SONG_WITH_COVER = 42L
    }

    /** As PlaybackService builds it: Media3 keeps the last picture for as long as its address is the same. */
    @Test
    fun aCoverChangedInEditTagsIsLoadedAgain() {
        fun picture(colour: Int) = Bitmap.createBitmap(4, 4, Bitmap.Config.ARGB_8888).apply { eraseColor(colour) }
        var cover = picture(Color.RED)
        var loads = 0
        val cached = CacheBitmapLoader(
            SongArtworkBitmapLoader({ _, _ -> cover.also { loads++ } }, MoreExecutors.newDirectExecutorService()),
        )
        fun shown() = cached.loadBitmap(SongArtwork.uriOf(8_103)).get().getPixel(0, 0)
        assertEquals(Color.RED, shown())
        shown()
        assertEquals("kept while nothing changed", 1, loads)

        cover = picture(Color.BLUE)
        CoverVersions.inThisProcess.onTagsSaved(8_103)
        assertEquals(Color.BLUE, shown())
        assertEquals(8_103L, SongArtwork.mediaStoreIdOf(SongArtwork.uriOf(8_103)))

        cover = picture(Color.GREEN)
        CoverVersions.inThisProcess.remember(8_103, modifiedSec = 1_700_000_009)
        assertEquals("changed by another app, found by a scan", Color.GREEN, shown())
    }
}
