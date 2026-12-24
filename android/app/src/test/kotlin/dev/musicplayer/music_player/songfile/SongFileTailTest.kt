package dev.musicplayer.music_player.songfile

import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.bridge.ReverbRoom
import dev.musicplayer.music_player.sound.EffectTargets
import dev.musicplayer.music_player.sound.EngineSettings
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The rules of how long a saved song rings on: at 1000 frames a second, so a frame is a millisecond. */
class SongFileTailTest {
    private fun lengthOf(targets: EffectTargets, bpm: Double? = null, speed: Float = 1f) =
        SongFileTailLength.of(SongFileSound(targets, PlaybackParameters(speed), bpm))

    /** What is left of [sound] (one channel), given in pieces of 7 frames. */
    private fun ringOut(length: SongFileTailLength, sound: FloatArray, songFrames: Int = 0): FloatArray {
        val tail = SongFileTail(length, songFrames.toLong(), sampleRateHz = 1_000, channels = 1)
        val kept = ArrayList<Float>()
        for (start in sound.indices step 7) {
            val piece = sound.copyOfRange(start, minOf(sound.size, start + 7))
            val frames = tail.take(piece, piece.size)
            kept.addAll(piece.take(frames))
        }
        assertTrue("the end must be found", tail.isOver)
        return kept.toFloatArray()
    }

    @Test
    fun `only reverb and delay ring on`() {
        assertNull(lengthOf(EffectTargets.OFF))
        assertNull(lengthOf(EffectTargets(lofi = 1f, chorus = 1f, flanger = 1f, phaser = 1f, eightD = 1f)))
        assertEquals(SongFileTailLength(9.8, 0.5), lengthOf(EffectTargets(reverb = 0.01f)))
        assertEquals("echoes can be 1 s apart", SongFileTailLength(9.8, 1.1), lengthOf(EffectTargets(delay = 0.01f)))
        assertEquals(SongFileTailLength(9.8, 1.1), lengthOf(EffectTargets(delay = 0.5f, reverb = 0.5f)))
    }

    @Test
    fun `with lo-fi the reverb's length is the room's or the slider's`() {
        fun secondsIn(room: ReverbRoom, settings: Map<String, Double> = emptyMap()) =
            lengthOf(EffectTargets(lofi = 0.5f, reverb = 0.5f, room = room, settings = EngineSettings.of(settings)))
        assertEquals(SongFileTailLength(0.2, null), secondsIn(ReverbRoom.SMALL_ROOM))
        assertEquals(SongFileTailLength(1.2, null), secondsIn(ReverbRoom.STAGE))
        assertEquals(SongFileTailLength(3.1, null), secondsIn(ReverbRoom.HALL))
        assertEquals(SongFileTailLength(5.5, null), secondsIn(ReverbRoom.HALL, mapOf("reverbDecay" to 5.5)))
    }

    @Test
    fun `with lo-fi the echoes are counted down to -60 dB`() {
        fun ring(bpm: Double?, speed: Float = 1f, reverb: Float = 0f, vararg settings: Pair<String, Double>): Double {
            val targets = EffectTargets(lofi = 1f, delay = 1f, reverb = reverb, settings = EngineSettings.of(mapOf(*settings)))
            val length = lengthOf(targets, bpm, speed)!!
            assertNull(length.quietSeconds)
            return length.ringSeconds
        }
        // 35% each time: the 8th echo is the first under a thousandth. One every 0.75 beats.
        assertEquals(8 * 0.375, ring(bpm = 120.0), 1e-9)
        assertEquals("no tempo known: 0.5 s a beat", 8 * 0.375, ring(bpm = null), 1e-9)
        assertEquals("a tempo that can't be one", 8 * 0.375, ring(bpm = 5.0), 1e-9)
        assertEquals("faster", 8 * 0.25, ring(bpm = 120.0, speed = 1.5f), 1e-9)
        assertEquals("1.5 s is halved", 8 * 0.75, ring(bpm = 30.0), 1e-9)
        assertEquals("with the reverb after it", 8 * 0.375 + 1.2, ring(bpm = 120.0, reverb = 1f), 1e-9)
        assertEquals("10%", 4 * 0.5, ring(120.0, 1f, 0f, "delayFeedback" to 9.9, "delayTime" to 1.0), 1e-9)
        assertEquals("the engine's least is 4%", 4 * 0.375, ring(120.0, 1f, 0f, "delayFeedback" to 0.0), 1e-9)
        assertEquals("never over the limit", 9.8, ring(120.0, 1f, 0f, "delayFeedback" to 90.0), 1e-9)
    }

    @Test(timeout = 10_000)
    fun `numbers of a damaged backup stay within what the effects take`() {
        fun ring(setting: String, value: Double) = lengthOf(
            EffectTargets(
                lofi = 1f,
                delay = if (setting == "delayTime") 1f else 0f,
                reverb = if (setting == "reverbDecay") 1f else 0f,
                settings = EngineSettings.of(mapOf(setting to value)),
            ),
            bpm = 120.0,
        )!!.ringSeconds
        assertEquals(ring("delayTime", 2.0), ring("delayTime", 1e300), 0.0)
        assertEquals(ring("delayTime", 0.125), ring("delayTime", -1.0), 0.0)
        assertEquals(8.0, ring("reverbDecay", 1e300), 0.0)
        assertEquals(0.2, ring("reverbDecay", -5.0), 0.001)
    }

    @Test
    fun `it stops after the quiet, not in a shorter gap, and fades`() {
        // Sound at 0-99, 1050-1099 (after 950 of quiet) and then none.
        val sound = FloatArray(12_000) { if (it < 100 || it in 1_050..1_099) 0.5f else 0.0005f }
        val kept = ringOut(SongFileTailLength(9.8, 1.1), sound)
        assertEquals(1_100 + 1_100 + 200, kept.size)
        assertArrayEquals(sound.copyOf(2_200), kept.copyOf(2_200), 0f)
        assertEquals("a gap of 950 ms is over 500", 100 + 500 + 200, ringOut(SongFileTailLength(9.8, 0.5), sound).size)
    }

    @Test
    fun `the song's own silence does not count, and the song is not faded`() {
        val song = FloatArray(3_000)
        val kept = ringOut(SongFileTailLength(9.8, 0.5), song + FloatArray(12_000) { if (it < 300) 0.5f else 0f }, songFrames = 3_000)
        assertEquals(3_000 + 300 + 500 + 200, kept.size)
    }

    @Test
    fun `a sound that never gets quiet ends at 10 s, its last 200 ms falling to nothing`() {
        val kept = ringOut(SongFileTailLength(9.8, 1.1), FloatArray(12_000) { 0.5f })
        assertEquals(10_000, kept.size)
        assertEquals(0.5f, kept[9_799], 0f)
        assertEquals(0.25f, kept[9_899], 1e-6f)
        assertEquals(0f, kept.last(), 0f)
        for (i in 9_800 until 10_000) assertTrue("frame $i", kept[i] < kept[i - 1])
    }

    @Test
    fun `without measuring it rings exactly as long as told`() =
        assertEquals(1_200 + 200, ringOut(SongFileTailLength(1.2, null), FloatArray(3_000)).size)
}
