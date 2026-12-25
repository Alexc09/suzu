package dev.musicplayer.music_player.sound

import android.content.ComponentName
import android.content.ContentUris
import android.content.ContentValues
import android.net.Uri
import android.os.SystemClock
import android.provider.MediaStore
import android.util.Log
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Player
import androidx.media3.session.MediaController
import androidx.media3.session.SessionToken
import androidx.test.platform.app.InstrumentationRegistry
import dev.musicplayer.music_player.bridge.ReverbRoom
import dev.musicplayer.music_player.bridge.SoundEffects
import dev.musicplayer.music_player.playback.KnownSongs
import dev.musicplayer.music_player.playback.PlaybackService
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.TimeUnit
import kotlin.math.PI
import kotlin.math.pow
import kotlin.math.sin

/**
 * The app's own playback service plays three generated songs with every effect on: changes during
 * playback, next song, seek, slower and lower, pause. The sound itself is checked elsewhere; here it
 * must play on, without gaps (AudioFlinger's underrun count, logged with the tag EffectsTest).
 */
class EffectsInPlaybackOnDeviceTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()
    private val context = instrumentation.targetContext
    private val engine = SoundEngine.inThisProcess(context)
    private val before = engine.soundEffects()
    private val songs = ArrayList<Uri>()
    private var controller: MediaController? = null

    @After
    fun cleanUp() {
        onMain { controller?.run { stop(); clearMediaItems(); release() } }
        engine.setSoundEffects(before)
        songs.forEach { context.contentResolver.delete(it, null, null) }
    }

    @Test
    fun everyEffectPlaysOnThroughChangesNextSongSeekAndSpeed() {
        val items = listOf(44_100 to 2, 44_100 to 2, 48_000 to 1).mapIndexed { index, (rate, channels) ->
            val uri = addSong("made-up effects song ${index + 1}", rate, channels)
            songs.add(uri)
            val songId = 900_000L + index
            KnownSongs.inThisProcess.remember(songId, ContentUris.parseId(uri))
            MediaItem.Builder().setMediaId(songId.toString()).build()
        }
        val all = SoundEffects(true, 60, ReverbRoom.HALL, 50, 50, 50, 50, 50, 50, 50, 50, 50, 50, emptyMap())
        val token = SessionToken(context, ComponentName(context, PlaybackService::class.java))
        val player = MediaController.Builder(context, token).setApplicationLooper(context.mainLooper).buildAsync().get(20, TimeUnit.SECONDS)
        controller = player
        onMain { player.setMediaItems(items); player.prepare(); player.play() }
        playsFor(player, 2_000)
        onMain { engine.setSoundEffects(all) }
        playsFor(player, 3_000)
        // A drag: 60 changes per second, with other rooms and the main switch in between.
        repeat(180) { step ->
            onMain { engine.setSoundEffects(all.copy(reverb = step % 100L, delay = (step * 7) % 100L, room = ReverbRoom.entries[step / 30 % 3], isOn = step % 60 < 50)) }
            Thread.sleep(16)
        }
        onMain { engine.setSoundEffects(all) }
        playsFor(player, 3_000)
        logUnderruns("after switching on and the drag")
        onMain { player.seekTo(SONG_SECONDS * 1_000L - 2_000) }
        val latest = SystemClock.elapsedRealtime() + NEXT_SONG_WITHIN_MS
        while (onMain { player.currentMediaItemIndex } == 0 && SystemClock.elapsedRealtime() < latest) Thread.sleep(LOOK_EVERY_MS)
        assertEquals("the next song by itself", 1, onMain { player.currentMediaItemIndex })
        playsFor(player, 2_000)
        onMain { player.playbackParameters = PlaybackParameters(0.85f, 2f.pow(-3 / 12f)) }
        playsFor(player, 5_000)
        logUnderruns("after next song, seek and speed")
        onMain { player.pause() }
        Thread.sleep(500)
        onMain { player.play() }
        playsFor(player, 2_000)
        onMain { player.seekToNextMediaItem() }
        playsFor(player, 4_000)
        assertTrue("the third song is mono", engine.isSongMono)
        logUnderruns("after pause and a mono song")
    }

    private fun playsFor(player: Player, milliseconds: Long) {
        Thread.sleep(START_MS)
        // The way of the position says, when this fails, whether the song stood still or only went slowly.
        val positions = ArrayList<Pair<Int, Long>>()
        val end = SystemClock.elapsedRealtime() + milliseconds
        do {
            positions += onMain { player.currentMediaItemIndex to player.currentPosition }
            Thread.sleep(LOOK_EVERY_MS)
        } while (SystemClock.elapsedRealtime() < end)
        onMain {
            val way = "$milliseconds ms: " + (positions + (player.currentMediaItemIndex to player.currentPosition)).joinToString { "${it.first}:${it.second}" }
            Log.i(TAG, way)
            assertNull(player.playerError)
            // Not isPlaying: the emulator takes the sound in more slowly than the clock runs, so the player's guess of
            // the position runs ahead. It then "buffers" for a moment, with the song loaded, also with every effect off.
            assertTrue("plays, $way", player.playWhenReady && player.playbackState in listOf(Player.STATE_READY, Player.STATE_BUFFERING))
            // From the lowest one: the position goes back by up to a second when the player hears of the real one.
            val lowest = positions.indices.minWith(compareBy({ positions[it].first }, { positions[it].second }))
            val (indexBefore, positionBefore) = positions[lowest]
            val moved = positions.drop(lowest).any { it.first != indexBefore || it.second > positionBefore + milliseconds / SLOWEST_PLAYING }
            assertTrue("moves on, $way", moved)
        }
    }

    private fun logUnderruns(moment: String) {
        val dump = instrumentation.uiAutomation.executeShellCommand("dumpsys media.audio_flinger")
        val text = android.os.ParcelFileDescriptor.AutoCloseInputStream(dump).bufferedReader().readText()
        val pid = android.os.Process.myPid().toString()
        text.lines().filter { it.contains("UndFrmCnt") || Regex("\\b$pid\\b").containsMatchIn(it) }.distinct().forEach { Log.i(TAG, "$moment: $it") }
    }

    private fun addSong(name: String, rate: Int, channels: Int): Uri {
        val values = ContentValues().apply {
            put(MediaStore.Audio.Media.DISPLAY_NAME, "$name.wav")
            put(MediaStore.Audio.Media.MIME_TYPE, "audio/x-wav")
            put(MediaStore.Audio.Media.RELATIVE_PATH, "Music/music-test/")
        }
        val resolver = context.contentResolver
        val uri = checkNotNull(resolver.insert(MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY), values))
        resolver.openOutputStream(uri)!!.use { it.write(wav(rate, channels)) }
        return uri
    }

    private fun wav(rate: Int, channels: Int): ByteArray {
        val dataBytes = SONG_SECONDS * rate * channels * 2
        val file = ByteBuffer.allocate(44 + dataBytes).order(ByteOrder.LITTLE_ENDIAN)
        file.put("RIFF".toByteArray()).putInt(36 + dataBytes).put("WAVEfmt ".toByteArray()).putInt(16)
        file.putShort(1).putShort(channels.toShort()).putInt(rate).putInt(rate * channels * 2).putShort((channels * 2).toShort()).putShort(16)
        file.put("data".toByteArray()).putInt(dataBytes)
        for (frame in 0 until SONG_SECONDS * rate) for (channel in 0 until channels) {
            file.putShort((9_000 * sin(2 * PI * (220 + 110 * channel) * frame / rate)).toInt().toShort())
        }
        return file.array()
    }

    private fun <T> onMain(action: () -> T): T {
        var result: Result<T>? = null
        instrumentation.runOnMainSync { result = runCatching(action) }
        return result!!.getOrThrow()
    }

    private companion object {
        const val TAG = "EffectsTest"
        const val SONG_SECONDS = 30
        const val START_MS = 700L
        const val LOOK_EVERY_MS = 250L

        /** For the last two seconds of a song, on a slow emulator. */
        const val NEXT_SONG_WITHIN_MS = 15_000L

        /** The emulator plays only about half as fast as the clock: this asks whether the song goes on, not how fast. */
        const val SLOWEST_PLAYING = 4
    }
}
