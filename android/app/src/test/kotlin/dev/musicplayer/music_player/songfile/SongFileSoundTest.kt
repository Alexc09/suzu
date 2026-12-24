package dev.musicplayer.music_player.songfile

import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.bridge.OutputSound
import dev.musicplayer.music_player.bridge.ReverbRoom
import dev.musicplayer.music_player.bridge.SoundEffects
import dev.musicplayer.music_player.playback.SpeedAndPitchStore
import dev.musicplayer.music_player.songfile.SongFileSounds.songOf
import dev.musicplayer.music_player.songfile.SongFileSounds.stereoSong
import dev.musicplayer.music_player.sound.DefaultOutputSounds
import dev.musicplayer.music_player.sound.SongTempoStore
import dev.musicplayer.music_player.sound.SoundChainSpec
import dev.musicplayer.music_player.sound.SoundEngine
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/** The sound of a saved song is what the sliders and the equalizer say when it is asked for. */
@RunWith(RobolectricTestRunner::class)
class SongFileSoundTest {
    private val song = stereoSong(2.0)
    private val normal = PlaybackParameters.DEFAULT

    private fun effectsAt(percent: Long, isOn: Boolean = true) = SoundEffects(
        isOn = isOn, reverb = percent, room = ReverbRoom.HALL, delay = percent, chorus = percent, flanger = percent,
        lowerVocals = percent, stereoWidth = percent, lofi = percent, compressor = percent, eightD = percent,
        filter = percent, phaser = percent, settings = mapOf("delayFeedback" to 20.0),
    )

    private val equalizer = DefaultOutputSounds.forOutput("made-up").copy(
        isEqOn = true, bassDb = 5.0, trebleDb = -4.0, isPreampAuto = false, preampDb = -6.0, isLevellingOn = false,
    )

    private fun save(sound: SongFileSound, engine: EchoEngine = EchoEngine()): FloatArray {
        val sink = CollectingSink()
        SongFilePipeline(sound) { engine }.run(songOf(song), sink)
        return sink.samples
    }

    @Test
    fun `every slider reaches the effects as in the player`() {
        for ((percent, share) in listOf(0L to 0f, 37L to 0.37f, 100L to 1f, 250L to 1f, -5L to 0f)) {
            val sound = SongFileSound.of(effectsAt(percent), normal, bpm = 90.0, equalizer = null)
            val inFile = EchoEngine()
            val inPlayer = EchoEngine()
            save(sound, inFile)
            playerSound(song, sound, inPlayer)
            assertEquals("at $percent", inPlayer.targets, inFile.targets)
            with(sound.targets) {
                val shares = listOf(reverb, delay, chorus, flanger, vocals, lofi, compressor, eightD, phaser)
                assertEquals("at $percent", List(shares.size) { share }, shares)
                assertEquals("at $percent", if (percent > 0) 1f else 0f, filter)
                assertEquals(ReverbRoom.HALL, room)
            }
        }
    }

    @Test
    fun `effects switched off leave the song as it is`() =
        assertArrayEquals(song, save(SongFileSound.of(effectsAt(60, isOn = false), normal, bpm = null, equalizer = null)), 0f)

    @Test
    fun `the equalizer with its preamp is as in the player, together with the effects`() {
        val effects = effectsAt(0).copy(lowerVocals = 50, stereoWidth = 40)
        val sound = SongFileSound.of(effects, normal, bpm = null, equalizer = equalizer)
        val heard = playerSound(song, sound, EchoEngine(), SoundChainSpec.of(equalizer))
        val saved = save(sound)
        assertArrayEquals(heard, saved, 0f)
        assertFalse("the equalizer must be heard", saved.contentEquals(save(sound.copy(spec = SoundChainSpec.UNCHANGED))))
    }

    @Test
    fun `levelling and softening stay out of the file`() {
        fun soundWith(output: OutputSound) = SongFileSound.of(effectsAt(0), normal, bpm = null, equalizer = output)
        val without = soundWith(equalizer)
        val with = soundWith(equalizer.copy(isLevellingOn = true, isSofteningOn = true))
        assertEquals(false to false, with.spec.isLevellingOn to with.spec.isSofteningOn)
        assertArrayEquals(save(without), save(with), 0f)
    }

    @Test
    fun `what plays now is taken once, and the equalizer only when asked for`() {
        val context = RuntimeEnvironment.getApplication()
        val engine = SoundEngine.inThisProcess(context)
        val speedAndPitch = SpeedAndPitchStore.inThisProcess(context)
        val tempos = SongTempoStore.of(context)
        val outputBefore = engine.activeOutput()!!
        val effectsBefore = engine.soundEffects()
        try {
            engine.setOutputSound(outputBefore.copy(sound = equalizer))
            engine.setSoundEffects(effectsAt(37))
            speedAndPitch.save(0.8, -3.0)
            tempos.replaceAll(mapOf(5L to 100.0))

            val taken = SongFileSound.playingNow(context, 5, withEqualizer = true)
            val expected = SongFileSound.of(effectsAt(37), speedAndPitch.parameters(), 100.0, equalizer)
            assertEquals(expected, taken)
            assertEquals(0.8f, taken.playback.speed, 0f)
            assertEquals(-6.0, taken.spec.preampDb, 0.0)
            assertEquals(expected.copy(spec = SoundChainSpec.UNCHANGED), SongFileSound.playingNow(context, 5, withEqualizer = false))

            engine.setSoundEffects(effectsAt(90))
            engine.setOutputSound(outputBefore.copy(sound = equalizer.copy(bassDb = -5.0)))
            speedAndPitch.save(1.5, 0.0)
            assertEquals("a slider moved later", expected, taken)
            assertNotEquals(expected, SongFileSound.playingNow(context, 5, withEqualizer = true))
        } finally {
            engine.setOutputSound(outputBefore)
            engine.setSoundEffects(effectsBefore)
            speedAndPitch.save(1.0, 0.0)
            tempos.replaceAll(emptyMap())
        }
    }
}
