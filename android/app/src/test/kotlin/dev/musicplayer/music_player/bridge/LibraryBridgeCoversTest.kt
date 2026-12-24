package dev.musicplayer.music_player.bridge

import android.Manifest
import android.app.Activity
import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.net.Uri
import dev.musicplayer.music_player.library.ArtworkLoader
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.library.MediaStoreScanner
import dev.musicplayer.music_player.system.ExportFolderPicker
import java.io.ByteArrayOutputStream
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements

/** Many covers asked for at once, as when the user scrolls fast. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], shadows = [CountedCoverFile::class])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class LibraryBridgeCoversTest {
    private val activity = Robolectric.buildActivity(Activity::class.java).get()
    private val bridge = LibraryBridge(
        AudioPermission(activity),
        MediaStoreScanner(activity.contentResolver),
        ArtworkLoader(activity),
        ExportFolderPicker(activity),
    )

    @Before
    fun setUp() {
        shadowOf(activity.application).grantPermissions(Manifest.permission.READ_MEDIA_AUDIO)
        CountedCoverFile.reset()
        CountedCoverFile.picture = ByteArrayOutputStream()
            .also { Bitmap.createBitmap(40, 40, Bitmap.Config.ARGB_8888).compress(Bitmap.CompressFormat.PNG, 100, it) }
            .toByteArray()
    }

    @Test
    fun fourCoversAreReadAtATimeAndOtherCallsDoNotWaitForThem() = runBlocking {
        val mayGoOn = CountDownLatch(1)
        val areFourReading = CountDownLatch(4)
        CountedCoverFile.whileReading = {
            areFourReading.countDown()
            check(mayGoOn.await(20, TimeUnit.SECONDS)) { "Never let go" }
        }
        val covers = (1L..40L).map { id -> async(Dispatchers.Default) { bridge.loadArtwork(id, 40) } }
        assertTrue(areFourReading.await(20, TimeUnit.SECONDS))
        repeat(20) { bridge.listMusicFolders() }
        assertEquals("other calls answer while the covers wait", 1L, mayGoOn.count)
        mayGoOn.countDown()
        covers.awaitAll().forEach { assertNotNull(it) }
        assertEquals(4, CountedCoverFile.mostReading.get())
    }

    @Test
    fun theSameCoverAskedForTwiceComesTwice() = runBlocking {
        val (first, second) = List(2) { async(Dispatchers.Default) { bridge.loadArtwork(1, 40) } }.awaitAll()
        assertArrayEquals(first!!, second!!)
    }

    @Test
    fun coversThatFailGiveTheirPlaceBack() = runBlocking {
        CountedCoverFile.whileReading = { throw OutOfMemoryError() }
        val failures = (1L..8L).map { id -> async(Dispatchers.Default) { runCatching { bridge.loadArtwork(id, 40) }.exceptionOrNull() } }.awaitAll()
        assertTrue("$failures", failures.all { it is OutOfMemoryError })
        CountedCoverFile.whileReading = {}
        assertNotNull(bridge.loadArtwork(9, 40))
    }
}

/** Every song holds [picture]; counts how many are read at the same time. */
@Implements(MediaMetadataRetriever::class)
class CountedCoverFile {
    @Suppress("UNUSED_PARAMETER")
    @Implementation
    fun setDataSource(context: Context, uri: Uri) {
        mostReading.accumulateAndGet(reading.incrementAndGet(), ::maxOf)
        whileReading()
    }

    @Implementation
    fun getEmbeddedPicture(): ByteArray? = picture

    @Implementation
    fun release() {
        reading.decrementAndGet()
    }

    companion object {
        private val reading = AtomicInteger()
        val mostReading = AtomicInteger()

        @Volatile var picture: ByteArray? = null
        @Volatile var whileReading: () -> Unit = {}

        fun reset() {
            reading.set(0)
            mostReading.set(0)
            whileReading = {}
        }
    }
}
