package dev.musicplayer.music_player.car

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.playback.SongArtwork
import dev.musicplayer.music_player.playback.pacedPlayer
import dev.musicplayer.music_player.playback.step
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import java.io.File
import java.io.FileNotFoundException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.TimeUnit

/**
 * A real player reads made-up silent files from a pretend MediaStore, which gives the playing song's
 * file a new id: from then on its old address leads nowhere.
 */
@RunWith(RobolectricTestRunner::class)
class SoundingSongAddressTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val ids = mutableMapOf(1L to 101L, 2L to 102L)
    private val player = pacedPlayer(ApplicationProvider.getApplicationContext<Context>())
    private val addresses = QueueAddresses(player, ids::get).also(player::addListener)
    private val transitions = mutableListOf<Int>()
    private var error: PlaybackException? = null

    @Before
    fun setUp() {
        FakeMediaStore.files.clear()
        FakeMediaStore.opened.clear()
        Robolectric.setupContentProvider(FakeMediaStore::class.java, MediaStore.AUTHORITY)
        ids.values.forEach { FakeMediaStore.files[it] = File(temp.root, "$it.wav").apply { writeBytes(wav()) } }
        player.addListener(object : Player.Listener {
            override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                if (!addresses.takeRenewal(mediaItem, reason)) transitions += reason
            }

            override fun onPlayerError(playbackError: PlaybackException) {
                error = playbackError
            }
        })
    }

    @After
    fun tearDown() = player.release()

    private fun play(repeatMode: Int, songIds: List<Long> = listOf(1, 2), positionMs: Long = 0) {
        player.repeatMode = repeatMode
        player.setMediaItems(songIds.map(::itemOf), 0, positionMs)
        player.prepare()
        player.play()
        waitFor { player.isPlaying && player.currentPosition > positionMs }
        transitions.clear()
    }

    private fun theFileGetsANewId() {
        FakeMediaStore.files[901] = FakeMediaStore.files.remove(101)!!
        ids[1] = 901
        addresses.refresh()
    }

    @Test
    fun onRepeatOneTheNextRoundPlays() {
        play(Player.REPEAT_MODE_ONE)
        theFileGetsANewId()

        waitFor { error != null || transitions.isNotEmpty() }
        idle(2_000)

        assertNull(error)
        assertEquals(listOf(Player.MEDIA_ITEM_TRANSITION_REASON_REPEAT), transitions)
        assertEquals("1", player.currentMediaItem?.mediaId)
    }

    @Test
    fun aQueueOfOneSongPlaysAgainOnRepeatAll() {
        play(Player.REPEAT_MODE_ALL, songIds = listOf(1))
        theFileGetsANewId()

        waitFor { error != null || transitions.isNotEmpty() }
        idle(500)

        assertNull(error)
        assertEquals(listOf(Player.MEDIA_ITEM_TRANSITION_REASON_REPEAT), transitions)
    }

    @Test
    fun repeatOneTurnedOnLaterPlaysTheNextRoundToo() {
        play(Player.REPEAT_MODE_OFF)
        theFileGetsANewId()
        assertEquals("sounds from its old address", 101L, addressId())

        player.repeatMode = Player.REPEAT_MODE_ONE
        waitFor { error != null || transitions.isNotEmpty() }
        idle(500)

        assertNull(error)
        assertEquals(listOf(Player.MEDIA_ITEM_TRANSITION_REASON_REPEAT), transitions)
    }

    @Test
    fun aSeekGoesOnFromThere() {
        play(Player.REPEAT_MODE_OFF)
        theFileGetsANewId()

        val seekMs = LENGTH_MS / 2
        player.seekTo(seekMs)
        waitFor { error != null || (player.isPlaying && player.currentPosition != seekMs) }

        assertNull(error)
        assertTrue("${player.currentPosition}", player.currentPosition > seekMs)
        assertEquals(901L, addressId())
        assertEquals(emptyList<Int>(), transitions)
    }

    /** Edit tags through the bridge, which knows the new id: its items have the new address. */
    @Test
    fun newTagsLeaveTheSongPlayingFromItsOldAddress() {
        play(Player.REPEAT_MODE_OFF)
        theFileGetsANewId()
        val positionMs = player.currentPosition
        val changed = itemOf(1).buildUpon().setMediaMetadata(MediaMetadata.Builder().setTitle("New").build()).build()

        addresses.replaceSongs(0, 2, listOf(changed, itemOf(2)))
        idle(100)

        assertEquals("New", player.currentMediaItem?.mediaMetadata?.title)
        assertEquals(101L, addressId())
        assertEquals(emptyList<Int>(), transitions)
        assertTrue(player.currentPosition >= positionMs)
        assertEquals("opened once", listOf(101L), FakeMediaStore.opened.filter { it != 102L })

        player.pause()
        idle(100)
        assertEquals(901L, addressId())
        assertNull(error)
    }

    /** A scan found new titles, and the file of another queued song under a new id. */
    @Test
    fun newFactsLeaveTheSongPlayingWhenAnotherFileMoved() {
        play(Player.REPEAT_MODE_OFF)
        val positionMs = player.currentPosition
        FakeMediaStore.files[902] = FakeMediaStore.files.remove(102)!!
        ids[2] = 902
        val changed = listOf(1L, 2L).map { id ->
            val item = itemOf(id)
            item.buildUpon().setMediaMetadata(item.mediaMetadata.buildUpon().setTitle("New $id").build()).build()
        }

        addresses.replaceSongs(0, 2, changed)
        idle(100)

        assertEquals(listOf("New 1", "New 2"), (0..1).map { player.getMediaItemAt(it).mediaMetadata.title })
        assertEquals("902", player.getMediaItemAt(1).localConfiguration!!.uri.lastPathSegment)
        assertEquals("1", player.currentMediaItem?.mediaId)
        assertEquals(emptyList<Int>(), transitions)
        assertTrue(player.currentPosition >= positionMs)
        assertEquals("opened once", 1, FakeMediaStore.opened.count { it == 101L })
        assertNull(error)
    }

    private fun addressId() = player.currentMediaItem!!.localConfiguration!!.uri.lastPathSegment!!.toLong()

    private fun itemOf(songId: Long): MediaItem {
        val mediaStoreId = ids.getValue(songId)
        return MediaItem.Builder().setMediaId("$songId")
            .setUri(Uri.withAppendedPath(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, "$mediaStoreId"))
            .setMediaMetadata(MediaMetadata.Builder().setArtworkUri(SongArtwork.uriOf(mediaStoreId)).build())
            .build()
    }

    private fun waitFor(condition: () -> Boolean) {
        val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(30)
        while (!condition()) {
            check(System.nanoTime() < endAt) {
                "Timed out: state ${player.playbackState} at ${player.currentPosition} of ${player.duration}, ${player.playerError}, opened ${FakeMediaStore.opened}"
            }
            player.step(STEP_MS)
        }
    }

    private fun idle(ms: Long) = repeat((ms / STEP_MS).toInt()) { player.step(STEP_MS) }

    /** Silence: 8 kHz, mono, 16 bits. */
    private fun wav(): ByteArray {
        val dataSize = (LENGTH_MS / 1000 * 16_000).toInt()
        return ByteBuffer.allocate(44 + dataSize).order(ByteOrder.LITTLE_ENDIAN)
            .put("RIFF".toByteArray()).putInt(36 + dataSize).put("WAVEfmt ".toByteArray()).putInt(16)
            .putShort(1).putShort(1).putInt(8_000).putInt(16_000).putShort(2).putShort(16)
            .put("data".toByteArray()).putInt(dataSize).array()
    }

    class FakeMediaStore : ContentProvider() {
        override fun onCreate() = true

        override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
            val id = uri.lastPathSegment!!.toLong()
            opened += id
            val file = files[id] ?: throw FileNotFoundException("No file with id $id")
            return ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
        }

        override fun getType(uri: Uri) = "audio/x-wav"
        override fun query(uri: Uri, projection: Array<String>?, selection: String?, args: Array<String>?, order: String?) = null
        override fun insert(uri: Uri, values: ContentValues?) = null
        override fun delete(uri: Uri, selection: String?, args: Array<String>?) = 0
        override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<String>?) = 0

        companion object {
            val files = ConcurrentHashMap<Long, File>()
            val opened = CopyOnWriteArrayList<Long>()
        }
    }

    private companion object {
        /** Longer than the 50 s the player loads ahead, so the next round is not opened before the test's change. */
        const val LENGTH_MS = 70_000L
        const val STEP_MS = 20L
    }
}
