package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.analysis.AnalysedSong
import dev.musicplayer.music_player.analysis.AnalysisTimings
import dev.musicplayer.music_player.analysis.LanguageGuess
import dev.musicplayer.music_player.analysis.SongAnalysis
import dev.musicplayer.music_player.analysis.SongExtras
import dev.musicplayer.music_player.analysis.SongPart
import dev.musicplayer.music_player.analysis.TempoKey
import java.io.ByteArrayOutputStream
import java.io.DataOutputStream
import org.junit.Assert.assertNull
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class AnalysisJobRepositoryTest {
    @get:Rule
    val folder = TemporaryFolder()

    private class MemoryStorage : AnalysisJobStorage {
        var saved = AnalysisJobState()
        override fun load() = saved
        override fun save(state: AnalysisJobState) {
            saved = state
        }
        override var scheduledWithCharging: Boolean? = null
        override var songAtWork: SongAtWork? = null
    }

    private fun analysis() = SongAnalysis(
        embedding = FloatArray(1280) { it / 1280f },
        styles = listOf("Pop---K-pop" to 0.61, "Electronic---House" to 0.2),
        hasVocals = true,
        voiceProbability = 0.9,
        danceability = 0.5,
        moodHappy = 0.1,
        moodSad = 0.2,
        moodRelaxed = 0.3,
        moodAggressive = 0.4,
        party = 0.7,
        acoustic = 0.05,
        electronic = 0.8,
        instrumentScores = mapOf("piano" to 0.97, "synthesizer" to 0.3),
        sampleRate = 44100,
        audioDurationMs = 240_000,
        patchCount = 120,
        timings = AnalysisTimings(6200, 300, 1200, 40),
    )

    @Test
    fun aSavedResultWaitsInTheInboxUntilConfirmedAndSurvivesARestart() {
        val storage = MemoryStorage()
        val inbox = AnalysisInbox(folder.newFolder("inbox"))
        val fillIns = AnalysisInbox(folder.newFolder("fill-ins"))
        val repository = AnalysisJobRepository(storage, inbox, fillIns, appBuild = 1L)
        repository.update { AnalysisJobPlan.add(it, listOf(11L, 12L), emptySet(), true) }

        repository.saveResult(11L, SongAnalysisCodec.encode(full()), isFillIn = false)

        assertEquals(listOf(12L), storage.saved.pending)
        assertEquals(WaitingResults(1, 0), repository.waiting.value)
        val restarted = AnalysisJobRepository(storage, inbox, fillIns, appBuild = 1L)
        assertEquals(WaitingResults(1, 0), restarted.waiting.value)
        assertEquals(listOf(12L), restarted.state.value.pending)
        val (id, _) = restarted.inbox.read(10).single()
        assertEquals(11L, id)
        restarted.confirmResults(listOf(11L))
        assertEquals(WaitingResults(0, 0), restarted.waiting.value)
    }

    @Test
    fun aMeasuredSongIsLearnedWithItsResultAndAFailedOneIsNot() {
        val storage = MemoryStorage()
        val repository = AnalysisJobRepository(storage, AnalysisInbox(folder.newFolder("c")), AnalysisInbox(folder.newFolder("d")), appBuild = 1L)
        repository.update { AnalysisJobPlan.add(it, listOf(11L, 12L), emptySet(), true) }

        repository.saveResult(11L, SongAnalysisCodec.encode(full()), isFillIn = false, measured = MeasuredSong(8_000, 240_000, isAppOpen = true))
        repository.update { AnalysisJobPlan.finished(it, 12L, hasFailed = true) }

        assertEquals(AnalysisSpeeds(appOpen = AnalysisSpeed(8_000, 240_000, 1)), storage.saved.speeds)
    }

    @Test
    fun aFillInWaitsInItsOwnInboxAndDoesNotCountAsAFullAnalysis() {
        val storage = MemoryStorage()
        val repository = AnalysisJobRepository(storage, AnalysisInbox(folder.newFolder("a")), AnalysisInbox(folder.newFolder("b")), appBuild = 1L)
        repository.update { AnalysisJobPlan.addFillIn(it, listOf(21L), emptyList(), emptyList(), emptySet(), true) }

        repository.saveResult(21L, SongAnalysisCodec.encode(AnalysedSong(null, extras(), 0)), isFillIn = true)

        assertEquals(WaitingResults(0, 1), repository.waiting.value)
        assertEquals(setOf(21L), repository.waitingIds())
        assertEquals(0, storage.saved.doneCount)
        assertEquals(emptyMap<Long, Int>(), storage.saved.fillIn)
    }

    @Test
    fun failuresAreKeptAcrossRestartsButForgottenAfterAnAppUpdate() {
        val storage = MemoryStorage()
        val inbox = AnalysisInbox(folder.newFolder("a"))
        val fillIns = AnalysisInbox(folder.newFolder("b"))
        val repository = AnalysisJobRepository(storage, inbox, fillIns, appBuild = 1L)
        repository.update { AnalysisJobPlan.addFillIn(it, listOf(21L), emptyList(), emptyList(), emptySet(), true) }
        repository.update { AnalysisJobPlan.finished(it, 21L, hasFailed = true) }

        val restarted = AnalysisJobRepository(storage, inbox, fillIns, appBuild = 1L)
        assertEquals(mapOf(21L to SongPart.LANGUAGE.mask), restarted.state.value.failedParts)

        val updated = AnalysisJobRepository(storage, inbox, fillIns, appBuild = 2L)
        assertEquals(emptyMap<Long, Int>(), updated.state.value.failedParts)
        assertEquals(2L, storage.saved.failuresBuild)
    }

    @Test
    fun aResultWithAFailedPartRecordsIt() {
        val storage = MemoryStorage()
        val repository = AnalysisJobRepository(storage, AnalysisInbox(folder.newFolder("a")), AnalysisInbox(folder.newFolder("b")), appBuild = 1L)
        repository.update { AnalysisJobPlan.addFillIn(it, listOf(21L), listOf(21L), emptyList(), emptySet(), true) }

        repository.saveResult(21L, SongAnalysisCodec.encode(AnalysedSong(null, SongExtras(languageVersion = 1), 0)), true, SongPart.TEMPO_KEY.mask)

        assertEquals(mapOf(21L to SongPart.TEMPO_KEY.mask), storage.saved.failedParts)
        assertEquals(setOf(21L), repository.waitingIds())
    }

    private fun extras() = SongExtras(1, LanguageGuess("ja", 0.93), 2, TempoKey(128.0, 3.1, "Eb major", 0.71), 1, -9.25)

    private fun full() = AnalysedSong(analysis(), extras(), extrasMs = 0)

    @Test
    fun theCodecKeepsLanguageTempoAndKey() {
        val copy = SongAnalysisCodec.decode(SongAnalysisCodec.encode(full()))
        assertEquals(extras(), copy.extras)
        val fillIn = SongAnalysisCodec.decode(SongAnalysisCodec.encode(AnalysedSong(null, SongExtras(languageVersion = 1), 0)))
        assertNull(fillIn.tags)
        assertEquals(SongExtras(languageVersion = 1), fillIn.extras)
    }

    @Test
    fun theCodecStillReadsTagsOnlyFilesFromBeforeLanguages() {
        val bytes = ByteArrayOutputStream()
        DataOutputStream(bytes).use { out ->
            out.writeInt(1)
            out.write(SongAnalysisCodec.encode(full()).let { it.copyOfRange(tagsStart(), it.size) })
        }
        val copy = SongAnalysisCodec.decode(bytes.toByteArray())
        assertEquals(analysis().styles, copy.tags!!.styles)
        assertEquals(SongExtras(), copy.extras)
    }

    @Test
    fun theCodecKeepsASilentLoudnessAsMeasuredButEmpty() {
        val silent = SongExtras(loudnessVersion = 1)
        val copy = SongAnalysisCodec.decode(SongAnalysisCodec.encode(AnalysedSong(null, silent, 0)))
        assertEquals(silent, copy.extras)
    }

    @Test
    fun theCodecStillReadsFilesFromBeforeLoudness() {
        // A version 2 file: extras without loudness, then the has-tags flag and the tags.
        val tags = SongAnalysisCodec.encode(full()).let { it.copyOfRange(tagsStart(), it.size) }
        val bytes = ByteArrayOutputStream()
        DataOutputStream(bytes).use { out ->
            out.writeInt(2)
            out.writeInt(1)
            out.writeBoolean(true)
            out.writeUTF("ja")
            out.writeDouble(0.93)
            out.writeInt(2)
            out.writeBoolean(true)
            out.writeDouble(128.0)
            out.writeDouble(3.1)
            out.writeUTF("Eb major")
            out.writeDouble(0.71)
            out.writeBoolean(true)
            out.write(tags)
        }
        val copy = SongAnalysisCodec.decode(bytes.toByteArray())
        assertEquals(SongExtras(1, LanguageGuess("ja", 0.93), 2, TempoKey(128.0, 3.1, "Eb major", 0.71)), copy.extras)
        assertEquals(0, copy.extras.loudnessVersion)
        assertEquals(analysis().styles, copy.tags!!.styles)
    }

    /** Where the tags start in a version 3 file: after the version, the extras and the has-tags flag. */
    private fun tagsStart(): Int = SongAnalysisCodec.encode(AnalysedSong(null, extras(), 0)).size

    @Test
    fun theCodecKeepsEveryValue() {
        val original = analysis()
        val copy = SongAnalysisCodec.decode(SongAnalysisCodec.encode(full())).tags!!
        assertArrayEquals(original.embedding, copy.embedding, 0f)
        assertEquals(original.styles, copy.styles)
        assertEquals(original.instrumentScores, copy.instrumentScores)
        assertEquals(original.party, copy.party, 0.0)
        assertEquals(original.moodAggressive, copy.moodAggressive, 0.0)
        assertEquals(original.hasVocals, copy.hasVocals)
        assertEquals(original.timings, copy.timings)
        assertEquals(original.patchCount, copy.patchCount)
    }

    @Test(expected = IllegalArgumentException::class)
    fun theCodecRefusesAnotherFormatVersion() {
        val bytes = SongAnalysisCodec.encode(full())
        bytes[3] = 99
        SongAnalysisCodec.decode(bytes)
    }

    @Test
    fun aChangedSoundDropsTheWaitingResultAndTheNoteOfTheProcessThatDiedOnIt() {
        val storage = MemoryStorage()
        val repository = AnalysisJobRepository(storage, AnalysisInbox(folder.newFolder("a")), AnalysisInbox(folder.newFolder("b")), appBuild = 1L)
        repository.saveResult(11L, SongAnalysisCodec.encode(full()), isFillIn = false)
        repository.saveResult(12L, SongAnalysisCodec.encode(AnalysedSong(null, extras(), 0)), isFillIn = true)
        storage.songAtWork = SongAtWork(12L, 99, 5L)

        repository.songFilesChanged(listOf(11L, 12L), isSoundSame = true)
        assertEquals(WaitingResults(1, 1), repository.waiting.value)
        assertNull(storage.songAtWork)

        repository.songFilesChanged(listOf(11L, 12L), isSoundSame = false)
        assertEquals(WaitingResults(0, 0), repository.waiting.value)
    }

    @Test
    fun aFillInAtWorkIsDroppedWhenTheWholeSongIsWantedAgain() = fillInThenWholeSong(isCancelledBetween = false)

    @Test
    fun alsoWhenTheQueueWasCancelledBetween() = fillInThenWholeSong(isCancelledBetween = true)

    private fun fillInThenWholeSong(isCancelledBetween: Boolean) {
        val repository =
            AnalysisJobRepository(MemoryStorage(), AnalysisInbox(folder.newFolder("a")), AnalysisInbox(folder.newFolder("b")), appBuild = 1L)
        repository.update { AnalysisJobPlan.addFillIn(it, emptyList(), emptyList(), listOf(11L), emptySet(), false) }
        repository.stateWithNextOrEnd()
        if (isCancelledBetween) repository.update(AnalysisJobPlan::cancel)

        repository.startAgain(listOf(11L), onlyWhileCharging = false)

        assertEquals(false, repository.saveResult(11L, SongAnalysisCodec.encode(AnalysedSong(null, extras(), 0)), isFillIn = true))
        assertEquals(listOf(11L), repository.state.value.pending)
        repository.stateWithNextOrEnd()
        assertEquals(true, repository.saveResult(11L, SongAnalysisCodec.encode(full()), isFillIn = false))
        assertEquals(emptyList<Long>(), repository.state.value.pending)
    }
}
