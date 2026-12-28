package dev.musicplayer.music_player.bridge

import android.os.Looper
import dev.musicplayer.music_player.sound.SoundLevelTap
import io.flutter.plugin.common.BinaryMessenger
import java.nio.ByteBuffer
import java.nio.ByteOrder
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf

/** A Flutter side that is gone must not leave the tap on. */
@RunWith(RobolectricTestRunner::class)
class SoundLevelsBridgeTest {
    /** Counts the messages; answers with [answer] only when [isAnswering]. */
    private class MadeUpFlutter : BinaryMessenger {
        var isAnswering = true
        var answer: ByteBuffer? = null
        var messages = 0

        override fun send(channel: String, message: ByteBuffer?) = send(channel, message, null)

        override fun send(channel: String, message: ByteBuffer?, callback: BinaryMessenger.BinaryReply?) {
            messages++
            if (isAnswering) callback?.reply(answer)
        }

        override fun setMessageHandler(channel: String, handler: BinaryMessenger.BinaryMessageHandler?) = Unit
    }

    private var nowMs = 0L
    private val flutter = MadeUpFlutter()
    private val tap = SoundLevelTap { 0 }
    private val bridge = SoundLevelsBridge(tap, SoundLevelsEvents(flutter)) { nowMs }

    @After
    fun release() = bridge.release()

    /** An output that always has sound, so the tap has levels as long as it is on. */
    private fun playSomething() {
        val sound = tap.open(48_000, 1)
        sound.setWatched(true)
        sound.onPlay()
        val bytes = ByteBuffer.allocateDirect(48_000 * 4).order(ByteOrder.nativeOrder())
        sound.onWrite(bytes, 0, bytes.capacity())
        sound.onPosition(500_000)
    }

    /** The tap sends 20 times a second, by its own clock. */
    private fun waitForTicks() = repeat(4) {
        Thread.sleep(75)
        shadowOf(Looper.getMainLooper()).idle()
    }

    @Test
    fun `nobody listens, so it stops`() {
        bridge.startSoundLevels()
        playSomething()
        waitForTicks()
        assertEquals(1, flutter.messages)
        assertNull(tap.levelsNow())
    }

    @Test
    fun `without an answer nothing more is sent, and after a while it stops`() {
        flutter.isAnswering = false
        bridge.startSoundLevels()
        playSomething()
        waitForTicks()
        assertEquals(1, flutter.messages)
        assertNotNull("a slow answer is no reason to stop", tap.levelsNow())
        nowMs = 11_000
        waitForTicks()
        assertNull(tap.levelsNow())
        assertEquals(1, flutter.messages)
    }

    @Test
    fun `released with the screen, it stops`() {
        bridge.startSoundLevels()
        playSomething()
        bridge.release()
        assertNull(tap.levelsNow())
    }
}
