package dev.musicplayer.music_player.bridge

import android.os.Looper
import dev.musicplayer.music_player.analysis.chords.ChordJobs
import dev.musicplayer.music_player.analysis.chords.SongChords
import io.flutter.plugin.common.BinaryMessenger
import java.nio.ByteBuffer
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf

/** Chords finished while the app was closed, on their way to Flutter. */
@RunWith(RobolectricTestRunner::class)
class ChordBridgeTest {
    private val jobs = ChordJobs({}, { _, _, _, _ -> SongChords(emptyList(), emptyList(), null, false) })

    /** Flutter: takes the songs whose chords are sent to it, and answers when [answers]. */
    private class Flutter(private val answers: Boolean) : BinaryMessenger {
        val songIds = ArrayList<Long>()

        override fun send(channel: String, message: ByteBuffer?) = Unit

        override fun send(channel: String, message: ByteBuffer?, callback: BinaryMessenger.BinaryReply?) {
            message!!.flip()
            songIds.add((ChordEvents.codec.decodeMessage(message) as List<*>)[0] as Long)
            // Turned round for reading, as a real answer is.
            if (answers) callback?.reply(ChordEvents.codec.encodeMessage(listOf(null))!!.also { it.flip() })
        }

        override fun setMessageHandler(channel: String, handler: BinaryMessenger.BinaryMessageHandler?) = Unit
    }

    private fun open(flutter: Flutter) = ChordBridge(jobs, ChordEvents(flutter))

    private fun workOut(vararg songIds: Long) {
        songIds.forEach { ChordBridge(jobs, ChordEvents(Flutter(true))).analyse(it, "content://song/$it", "Song $it", ChordModelChoice.DETAILED) }
        jobs.runAll { false }
    }

    private fun idle() = shadowOf(Looper.getMainLooper()).idle()

    @Test
    fun nothingIsSentBeforeFlutterListensAndThenEverySongOnce() {
        workOut(1, 2)
        val flutter = Flutter(answers = true)
        val bridge = open(flutter)
        idle()
        assertEquals(emptyList<Long>(), flutter.songIds)
        bridge.startEvents()
        idle()
        assertEquals(listOf(1L, 2L), flutter.songIds)

        bridge.close()
        val next = Flutter(answers = true)
        open(next).startEvents()
        idle()
        assertEquals(emptyList<Long>(), next.songIds)
    }

    @Test
    fun whatFlutterDidNotTakeBeforeItClosedGoesToTheNextOne() {
        workOut(1, 2)
        val closing = Flutter(answers = false)
        val bridge = open(closing)
        bridge.startEvents()
        idle()
        assertEquals(listOf(1L, 2L), closing.songIds)
        bridge.close()
        idle()
        val next = Flutter(answers = true)
        open(next).startEvents()
        idle()
        assertEquals(listOf(1L, 2L), next.songIds)
    }

    @Test
    fun aNewScreenThatListensAlreadyGetsWhatTheOldOneDidNotTake() {
        workOut(1)
        val old = open(Flutter(answers = false)).also { it.startEvents() }
        idle()
        val next = Flutter(answers = true)
        open(next).startEvents()
        idle()
        old.close()
        idle()
        assertEquals(listOf(1L), next.songIds)
    }
}
