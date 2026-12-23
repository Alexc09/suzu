package dev.musicplayer.music_player.sound

import android.content.Context
import android.net.Uri
import dev.musicplayer.music_player.analysis.SineDecoder
import dev.musicplayer.music_player.analysis.SongAnalyser
import dev.musicplayer.music_player.analysis.SongPart
import dev.musicplayer.music_player.analysis.job.AnalysisJobPlan
import dev.musicplayer.music_player.analysis.job.AnalysisJobState
import dev.musicplayer.music_player.bridge.LevelledSong
import dev.musicplayer.music_player.bridge.LoudnessOrigin
import dev.musicplayer.music_player.bridge.OutputSound
import dev.musicplayer.music_player.bridge.SoundOutput
import dev.musicplayer.music_player.bridge.SoundOutputKind
import java.io.IOException
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

@RunWith(RobolectricTestRunner::class)
class LevelledSongReaderTest {
    private val store = PrefsSongLoudnessStore(
        RuntimeEnvironment.getApplication().getSharedPreferences("levelled", Context.MODE_PRIVATE),
    )
    private var tagGainDb: Double? = null
    private var output: SoundOutput? = outputWith(isOn = true, targetLufs = -14.0)
    private var inPlayer: SongLoudness? = null
    private var jobState = AnalysisJobState()
    private val reader = LevelledSongReader(
        { tagGainDb },
        store,
        { output },
        { inPlayer },
        { AnalysisJobPlan.hasLoudnessFailed(jobState, it) },
    )

    @Test
    fun aMeasuredSongIsBroughtToTheTarget() {
        store.saveMeasured(MEDIA_ID, -22.5)
        val song = read()
        assertEquals(LoudnessOrigin.MEASURED, song.origin)
        assertEquals(-22.5, song.loudnessLufs, 1e-9)
        assertEquals(8.5, song.gainDb, 1e-9)
        assertEquals(0.0, song.missingDb, 1e-9)
        assertFalse(song.isFromNextStart)
    }

    @Test
    fun aVerySoftSongStopsAtTheLimit() {
        store.saveMeasured(MEDIA_ID, -27.25)
        assertEquals(10.0, read().gainDb, 0.0)
        assertEquals(3.25, read().missingDb, 1e-9)
    }

    @Test
    fun theTagWinsOverTheMeasurement() {
        store.saveMeasured(MEDIA_ID, -22.5)
        tagGainDb = -7.0
        assertEquals(LoudnessOrigin.TAG, read().origin)
        assertEquals(-11.0, read().loudnessLufs, 1e-9)
        assertEquals(-3.0, read().gainDb, 1e-9)
    }

    @Test
    fun anUnmeasuredSongPlaysAsATypicalOne() {
        output = outputWith(isOn = true, targetLufs = -11.0)
        assertEquals(LoudnessOrigin.NOT_MEASURED_YET, read().origin)
        assertEquals(3.0, read().gainDb, 1e-9)
    }

    @Test
    fun theOutputInUseDecides() {
        store.saveMeasured(MEDIA_ID, -22.5)
        output = outputWith(isOn = false, targetLufs = -14.0).copy(id = "bt:Buds", name = "Buds", kind = SoundOutputKind.BLUETOOTH)
        val song = read()
        assertFalse(song.isLevellingOn)
        assertEquals(0.0, song.gainDb, 0.0)
        assertEquals(0.0, song.missingDb, 0.0)
        assertEquals(SoundOutputKind.BLUETOOTH, song.outputKind)
        assertEquals("Buds", song.outputName)
    }

    @Test
    fun softeningCountsOnlyWithLevellingOn() {
        assertFalse(read().isSofteningOn)
        for (isOn in listOf(true, false)) {
            val sound = outputWith(isOn, targetLufs = -14.0)
            output = sound.copy(sound = sound.sound.copy(isSofteningOn = true))
            assertEquals(isOn, read().isSofteningOn)
        }
    }

    @Test
    fun aSongMeasuredWhileItPlaysGetsItsGainAtTheNextStart() {
        store.saveMeasured(MEDIA_ID, -22.5)
        inPlayer = SongLevelling.loudnessOf(null, null)
        assertTrue(read().isFromNextStart)

        inPlayer = SongLoudness(-22.5, LoudnessSource.MEASURED)
        assertFalse(read().isFromNextStart)

        // Too small a difference to show: −13.98 now, −14.02 measured.
        store.saveMeasured(MEDIA_ID, -14.02)
        inPlayer = SongLoudness(-13.98, LoudnessSource.TAG)
        assertFalse(read().isFromNextStart)

        // With levelling off nothing changes at the next start either.
        inPlayer = SongLevelling.loudnessOf(null, null)
        output = outputWith(isOn = false, targetLufs = -14.0)
        assertFalse(read().isFromNextStart)
    }

    @Test
    fun aSilentSongIsNotSaidToBeMeasuredLater() {
        val silence = SineDecoder(RuntimeEnvironment.getApplication(), seconds = 3, levelDb = null)
        jobState = AnalysisJobPlan.addFillIn(jobState, emptyList(), emptyList(), listOf(MEDIA_ID), emptySet(), true)
        assertEquals(LoudnessOrigin.NOT_MEASURED_YET, read().origin)

        // What AnalysisWorker does with the song.
        val song = SongAnalyser(silence, lazy { error("no models") }).analyse(Uri.EMPTY, setOf(SongPart.LOUDNESS))
        assertEquals(0, song.extras.loudnessVersion)
        jobState = AnalysisJobPlan.finished(jobState, MEDIA_ID, false, SongPart.toMask(song.failedParts.keys))
        assertEquals(LoudnessOrigin.CANT_BE_MEASURED, read().origin)

        // A tag still gives it a loudness.
        tagGainDb = 4.0
        assertEquals(LoudnessOrigin.TAG, read().origin)
    }

    @Test
    fun aSongWhoseAnalysisFailedIsNotSaidToBeMeasuredLater() {
        jobState = AnalysisJobPlan.add(jobState, listOf(MEDIA_ID), emptySet(), true)
        assertEquals(LoudnessOrigin.NOT_MEASURED_YET, read().origin)
        jobState = AnalysisJobPlan.finished(jobState, MEDIA_ID, hasFailed = true)
        assertEquals(LoudnessOrigin.CANT_BE_MEASURED, read().origin)
    }

    @Test
    fun aFailedLoudnessOnlyRunCantBeMeasuredUntilTheSongIsQueuedAgain() {
        jobState = AnalysisJobPlan.addFillIn(jobState, emptyList(), emptyList(), listOf(MEDIA_ID), emptySet(), true)
        jobState = AnalysisJobPlan.finished(jobState, MEDIA_ID, hasFailed = true)
        assertEquals(LoudnessOrigin.CANT_BE_MEASURED, read().origin)

        jobState = AnalysisJobPlan.add(jobState, listOf(MEDIA_ID), emptySet(), true)
        assertEquals(LoudnessOrigin.NOT_MEASURED_YET, read().origin)
    }

    @Test
    fun aSongThatMissesAnotherPartOnlyWaits() {
        // Its BPM/key failed. A trim made its loudness wait again: that is no failure either.
        jobState = AnalysisJobPlan.addFillIn(jobState, emptyList(), listOf(MEDIA_ID), emptyList(), emptySet(), true)
        jobState = AnalysisJobPlan.finished(jobState, MEDIA_ID, hasFailed = true)
        jobState = AnalysisJobPlan.addFillIn(jobState, emptyList(), emptyList(), listOf(MEDIA_ID), emptySet(), true)
        assertEquals(LoudnessOrigin.NOT_MEASURED_YET, read().origin)
    }

    @Test
    fun noAnswerForAnUnreadableFileOrAnOutputWithoutSettings() {
        val unreadable = LevelledSongReader({ throw IOException("gone") }, store, { output }, { null }, { false })
        assertNull(runBlocking { unreadable.read(SONG_ID, MEDIA_ID) })
        output = null
        assertNull(runBlocking { reader.read(SONG_ID, MEDIA_ID) })
    }

    /** Song info's number against what the player's audio step does with only levelling on. */
    @Test
    fun theGainShownIsWhatLevellingDoes() {
        for (isOn in listOf(true, false)) for (target in listOf(-18.0, -14.0, -11.0)) {
            for (measured in listOf(null, -60.0, -24.5, -22.5, -14.0, -6.25)) for (tag in listOf(null, -9.0, 4.0)) {
                store.saveMeasured(MEDIA_ID, measured)
                tagGainDb = tag
                output = outputWith(isOn, target)
                val loudness = SongLoudnessLookup({ MEDIA_ID }, store).loudnessOf(SONG_ID, tag)
                val processor = SoundAudioProcessor(
                    SoundChainSpec.of(output!!.sound),
                    streamSongOf = { StreamSong(SONG_ID, loudness) },
                )
                val sine = ProcessorHarness.sine(1000.0, amplitude = 0.05, seconds = 0.5)
                val heard = ProcessorHarness(processor).apply { feed(sine) }.finish()
                val heardDb = ProcessorHarness.rmsDb(heard, 5_000, 20_000) - ProcessorHarness.rmsDb(sine, 5_000, 20_000)
                assertEquals("on $isOn, target $target, measured $measured, tag $tag", heardDb, read().gainDb, 0.02)
            }
        }
    }

    private fun read(): LevelledSong = runBlocking { reader.read(SONG_ID, MEDIA_ID)!! }

    private fun outputWith(isOn: Boolean, targetLufs: Double) = SoundOutput(
        id = OutputRules.PHONE_ID,
        name = "",
        kind = SoundOutputKind.PHONE_SPEAKER,
        isNew = false,
        sound = flat().copy(isLevellingOn = isOn, targetLufs = targetLufs),
    )

    private fun flat(): OutputSound = DefaultOutputSounds.forOutput(OutputRules.WIRED_ID)

    private companion object {
        const val SONG_ID = 7L
        const val MEDIA_ID = 70L
    }
}
