package dev.musicplayer.music_player.analysis.chords.library

import android.Manifest
import android.app.ActivityManager
import android.app.Application
import android.app.ApplicationExitInfo
import android.content.ComponentCallbacks2
import android.content.Context
import android.os.Looper
import androidx.test.core.app.ApplicationProvider
import androidx.work.Configuration
import androidx.work.CoroutineWorker
import androidx.work.ListenableWorker
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.WorkerFactory
import androidx.work.WorkerParameters
import androidx.work.testing.WorkManagerTestInitHelper
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.chords.ChordEvent
import dev.musicplayer.music_player.analysis.chords.ChordJobs
import dev.musicplayer.music_player.analysis.chords.ChordModel
import dev.musicplayer.music_player.analysis.chords.ChordRequest
import dev.musicplayer.music_player.analysis.chords.ChordTurn
import dev.musicplayer.music_player.analysis.chords.SongChord
import dev.musicplayer.music_player.analysis.chords.SongChords
import dev.musicplayer.music_player.analysis.chords.SongRhythm
import dev.musicplayer.music_player.analysis.chords.UnfinishedSong
import dev.musicplayer.music_player.analysis.chords.UserSongAnalysis
import dev.musicplayer.music_player.analysis.job.AnalysisInbox
import dev.musicplayer.music_player.analysis.job.AnalysisJobPlan
import dev.musicplayer.music_player.analysis.job.AnalysisJobRepository
import dev.musicplayer.music_player.analysis.job.AnalysisJobScheduler
import dev.musicplayer.music_player.analysis.job.AnalysisWorker
import dev.musicplayer.music_player.analysis.job.PrefsAnalysisJobStorage
import dev.musicplayer.music_player.system.LowMemory
import java.io.File
import java.util.concurrent.CancellationException
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import kotlinx.coroutines.delay
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowActivityManager
import org.robolectric.util.ReflectionHelpers

/** The real worker, scheduler, store and files on WorkManager's own threads; only the chord maths is made up. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class LibraryChordsWorkerTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val context: Context = ApplicationProvider.getApplicationContext()
    private val threads = Executors.newFixedThreadPool(6)
    private lateinit var repository: LibraryChordsRepository
    private lateinit var scheduler: LibraryChordsScheduler
    private lateinit var songAnalysis: AnalysisJobRepository
    private val turn = ChordTurn()

    /** "7" for a song of the run, "user 7" for one the user opened, in the order they began. */
    private val begun = CopyOnWriteArrayList<String>()
    private val atWork = AtomicInteger()
    private val mostAtWork = AtomicInteger()

    /** What a test does while a song is worked on, on the worker's thread. */
    @Volatile private var whileWorking: (Long, UnfinishedSong, () -> Boolean) -> Unit = { _, _, _ -> }
    @Volatile private var whileUserSong: (UnfinishedSong) -> Unit = {}
    @Volatile private var isSongAnalysisDone = false

    private val userJobs: ChordJobs = ChordJobs(
        schedule = { threads.execute { runUserSongs() } },
        analyse = { request, unfinished, onProgress, isCancelled -> userAnalysis.analyse(request, unfinished, onProgress, isCancelled) },
    )
    private val userAnalysis: UserSongAnalysis = UserSongAnalysis(turn, { repository }) { uri, _, unfinished, _, _ ->
        working("user ${uri.substringAfterLast('/')}") { whileUserSong(unfinished) }
    }

    private fun runUserSongs() = userJobs.runAll { false }

    private fun working(name: String, work: () -> Unit): SongChords {
        begun += name
        mostAtWork.accumulateAndGet(atWork.incrementAndGet(), ::maxOf)
        try {
            work()
        } finally {
            atWork.decrementAndGet()
        }
        return chords
    }

    private val chords = SongChords(listOf(SongChord(0, 1_000, 0, "m7")), listOf(0L, 500L), 3, true)

    /** Stands in for the song analysis' worker. */
    private inner class SongAnalysis(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
        override suspend fun doWork(): Result {
            while (!isSongAnalysisDone) delay(5)
            songAnalysis.update(AnalysisJobPlan::cancel)
            return Result.success()
        }
    }

    @Before
    fun setUp() {
        shadowOf(context as Application).grantPermissions(Manifest.permission.READ_MEDIA_AUDIO, Manifest.permission.READ_EXTERNAL_STORAGE)
        songAnalysis = AnalysisJobRepository(
            PrefsAnalysisJobStorage(context), AnalysisInbox(folder.newFolder("full")), AnalysisInbox(folder.newFolder("fill-ins")), appBuild = 1L,
        )
        val factory = object : WorkerFactory() {
            override fun createWorker(appContext: Context, workerClassName: String, workerParameters: WorkerParameters): ListenableWorker =
                if (workerClassName == AnalysisWorker::class.java.name) SongAnalysis(appContext, workerParameters)
                else LibraryChordsWorker(
                    appContext,
                    workerParameters,
                    repository,
                    LibraryChordsOthers(userJobs.isBusy, LibraryChordsOthers.isSongAnalysisAtWork(appContext, songAnalysis)),
                    turn,
                ) { uri, _, unfinished, _, isCancelled ->
                    val id = uri.substringAfterLast('/').toLong()
                    working("$id") {
                        whileWorking(id, unfinished, isCancelled)
                        if (isCancelled()) throw CancellationException()
                    }
                }
        }
        WorkManagerTestInitHelper.initializeTestWorkManager(
            context,
            Configuration.Builder().setWorkerFactory(factory).setExecutor(threads).build(),
            WorkManagerTestInitHelper.ExecutorsMode.PRESERVE_EXECUTORS,
        )
        startOfTheProcess()
    }

    @After
    fun tearDown() {
        threads.shutdownNow()
        WorkManagerTestInitHelper.closeWorkDatabase()
    }

    /** A new process knows only what is on disk. */
    private fun startOfTheProcess(build: Long = 1L) {
        repository = LibraryChordsRepository(PrefsLibraryChordsStorage(context), AnalysisInbox(File(folder.root, "chords")), build)
        scheduler = LibraryChordsScheduler(context, repository)
    }

    private fun songs(vararg ids: Long) = ids.map { LibraryChordsSong(it, 180_000) }

    private fun start(vararg ids: Long, model: ChordModel = ChordModel.FAST, onlyWhileCharging: Boolean = false) {
        repository.start(songs(*ids), model, onlyWhileCharging)
        scheduler.apply()
    }

    private fun work(): List<WorkInfo> =
        WorkManager.getInstance(context).getWorkInfosForUniqueWork(LibraryChordsScheduler.WORK_NAME).get()

    private fun waitUntil(what: String, isTrue: () -> Boolean) {
        val end = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
        while (!isTrue()) {
            assertTrue("Not in time: $what. Begun $begun, state ${repository.state.value}, work ${work().map { it.state }}", System.nanoTime() < end)
            shadowOf(Looper.getMainLooper()).idle()
            Thread.sleep(5)
        }
    }

    private fun waitForTheEnd() = waitUntil("the run is over") {
        repository.state.value.pending.isEmpty() && work().all { it.state.isFinished } && !userJobs.isBusy.value
    }

    /** Works on, asking as the real maths does, until it is told to stop. */
    private fun untilCancelled(isCancelled: () -> Boolean) {
        val end = System.nanoTime() + TimeUnit.SECONDS.toNanos(10)
        while (!isCancelled()) {
            check(System.nanoTime() < end) { "Never told to stop" }
            Thread.sleep(2)
        }
    }

    private fun savedIds() = repository.results(100).map { it.first }.toSet()

    /** The disk as it was during [songId], in a new process: what a killed one leaves. */
    private fun killedDuring(songId: Long, reason: Int?, thenStart: () -> Unit = {}) {
        val prefs = context.getSharedPreferences("library_chords", Context.MODE_PRIVATE)
        var onDisk: Map<String, *>? = null
        val before = whileWorking
        whileWorking = { id, _, _ -> if (id == songId) onDisk = HashMap(prefs.all) }
        thenStart()
        waitForTheEnd()
        whileWorking = before
        val pid = onDisk!!["atWorkPid"] as Int
        if (reason != null) {
            shadowOf(context.getSystemService(ActivityManager::class.java)).addApplicationExitInfo(
                ShadowActivityManager.ApplicationExitInfoBuilder.newBuilder()
                    .setProcessName(context.packageName).setPid(pid).setReason(reason).setTimestamp(System.currentTimeMillis()).build(),
            )
        }
        val edit = prefs.edit().clear()
        onDisk!!.forEach { (key, value) ->
            when (value) {
                is Int -> edit.putInt(key, value)
                is Long -> edit.putLong(key, value)
                is Boolean -> edit.putBoolean(key, value)
                is String -> edit.putString(key, value)
            }
        }
        edit.commit()
        repository.confirmResults(repository.results(100).map { it.first }.filter { it >= songId })
        begun.clear()
        startOfTheProcess()
    }

    @Test
    fun everySongIsSavedOnDiskWithoutTheAppAndHandedOverByTheNextProcess() {
        start(1, 2, 3, model = ChordModel.DETAILED)
        waitForTheEnd()
        startOfTheProcess()
        assertEquals(3, repository.waitingCount.value)
        assertEquals(LibraryChordsResult(ChordModel.DETAILED, 180_000, chords), repository.results(1).single().second)
        repository.confirmResults(listOf(1L, 2L, 3L))
        assertEquals(0, repository.waitingCount.value)
        assertEquals(3 to 3, repository.state.value.run { doneCount to totalCount })
    }

    @Test
    fun aKilledProcessGoesOnWithTheSongItWasAt() {
        killedDuring(2, ApplicationExitInfo.REASON_USER_REQUESTED) { start(1, 2, 3) }
        assertEquals(1 to 3, repository.state.value.run { doneCount to totalCount })
        scheduler.apply()
        waitForTheEnd()
        assertEquals(listOf("2", "3"), begun)
        assertEquals(setOf(1L, 2L, 3L), savedIds())
    }

    @Test
    fun aSongThatCrashesTheAppIsTriedTwiceThenNeverAgain() {
        killedDuring(1, ApplicationExitInfo.REASON_CRASH_NATIVE) { start(1, 2) }
        killedDuring(1, ApplicationExitInfo.REASON_CRASH_NATIVE) { scheduler.apply() }
        scheduler.apply()
        waitForTheEnd()
        assertEquals(listOf("2"), begun)
        assertEquals(setOf(1L), repository.state.value.givenUp)
        assertEquals(setOf(1L), repository.state.value.failed)
        start(1)
        waitForTheEnd()
        assertEquals(listOf("2"), begun)
    }

    @Test
    fun aBrokenSongCountsAsFailedOnceAndTheRunGoesOn() {
        whileWorking = { id, _, _ ->
            if (id == 1L) throw AudioDecodeException("broken")
            if (id == 2L) throw OutOfMemoryError()
        }
        start(1, 2, 3)
        waitForTheEnd()
        assertEquals(listOf("1", "2", "3"), begun)
        assertEquals(setOf(1L, 2L), repository.state.value.failed)
        assertEquals(3, repository.state.value.doneCount)
        assertEquals(setOf(3L), savedIds())
    }

    @Test
    fun stopEndsTheSongAtWorkAndKeepsWhatIsDone() {
        val isAtTwo = CountDownLatch(1)
        whileWorking = { id, _, isCancelled ->
            if (id == 2L) {
                isAtTwo.countDown()
                untilCancelled(isCancelled)
            }
        }
        start(1, 2, 3)
        waitUntil("the song is worked on") { isAtTwo.count == 0L }
        repository.update(LibraryChordsPlan::stop)
        scheduler.apply()
        waitForTheEnd()
        waitUntil("the song is left") { atWork.get() == 0 }
        assertEquals(listOf("1", "2"), begun)
        assertEquals(setOf(1L), savedIds())
        assertEquals(0, repository.state.value.totalCount)
        assertNull(PrefsLibraryChordsStorage(context).songAtWork)

        whileWorking = { _, _, _ -> }
        start(2, 3)
        waitForTheEnd()
        assertEquals(setOf(1L, 2L, 3L), savedIds())
    }

    @Test
    fun aSongTheUserOpensGoesFirstAndTheRunGoesOnWhereItWas() {
        val isAtOne = CountDownLatch(1)
        val rhythm = SongRhythm(doubleArrayOf(0.5), doubleArrayOf(0.5), null, false)
        val seen = CopyOnWriteArrayList<SongRhythm?>()
        whileWorking = { id, unfinished, isCancelled ->
            if (id == 1L) seen += unfinished.rhythm
            if (id == 1L && unfinished.rhythm == null) {
                unfinished.rhythm = rhythm
                isAtOne.countDown()
                untilCancelled(isCancelled)
            }
        }
        start(1, 2, model = ChordModel.DETAILED)
        waitUntil("the song is worked on") { isAtOne.count == 0L }
        userJobs.add(ChordRequest(70, "content://media/external/audio/media/9", ChordModel.FAST))
        waitForTheEnd()
        assertEquals(listOf("1", "user 9", "1", "2"), begun)
        assertEquals(1, mostAtWork.get())
        assertEquals(2, seen.size)
        assertSame(rhythm, seen[1])
    }

    @Test
    fun theUserOpensTheVerySongAtWorkItGoesOnThereAndIsNotDoneTwice() {
        val isAtOne = CountDownLatch(1)
        val rhythm = SongRhythm(doubleArrayOf(0.5), doubleArrayOf(0.5), null, false)
        var known: SongRhythm? = null
        whileUserSong = { known = it.rhythm }
        whileWorking = { id, unfinished, isCancelled ->
            if (id == 1L) {
                unfinished.rhythm = rhythm
                isAtOne.countDown()
                untilCancelled(isCancelled)
            }
        }
        val events = CopyOnWriteArrayList<ChordEvent>()
        userJobs.listener = { events += it }
        start(1, 2, model = ChordModel.DETAILED)
        waitUntil("the song is worked on") { isAtOne.count == 0L }
        userJobs.add(ChordRequest(70, "content://media/external/audio/media/1", ChordModel.DETAILED))
        waitForTheEnd()
        assertEquals(listOf("1", "user 1", "2"), begun)
        assertSame(rhythm, known)
        assertEquals(1, events.filterIsInstance<ChordEvent.Finished>().size)
        assertEquals(setOf(1L, 2L), savedIds())
        assertEquals(2, repository.state.value.doneCount)
    }

    @Test
    fun theSongAnalysisGoesFirstAlsoInTheMiddleOfASong() {
        val isAtOne = CountDownLatch(1)
        var isFirst = true
        whileWorking = { id, _, isCancelled ->
            if (id == 1L && isFirst) {
                isFirst = false
                isAtOne.countDown()
                untilCancelled(isCancelled)
            }
        }
        start(1, 2)
        waitUntil("the song is worked on") { isAtOne.count == 0L }
        songAnalysis.update { AnalysisJobPlan.add(it, listOf(50L), emptySet(), onlyWhileCharging = false) }
        AnalysisJobScheduler(context, songAnalysis).apply()
        waitUntil("the run gives way") { atWork.get() == 0 }
        repeat(40) {
            shadowOf(Looper.getMainLooper()).idle()
            Thread.sleep(5)
        }
        assertEquals(listOf("1"), begun)
        isSongAnalysisDone = true
        waitForTheEnd()
        assertEquals(listOf("1", "1", "2"), begun)
    }

    @Test
    fun onlyWhileChargingWaitsForTheCharger() {
        start(1, onlyWhileCharging = true)
        repeat(20) {
            shadowOf(Looper.getMainLooper()).idle()
            Thread.sleep(5)
        }
        assertEquals(emptyList<String>(), begun)
        WorkManagerTestInitHelper.getTestDriver(context)!!.setAllConstraintsMet(work().single().id)
        waitForTheEnd()
        assertEquals(listOf("1"), begun)
    }

    @Test
    fun aSongTrimmedWhileItIsWorkedOnIsDoneAgainWithItsNewLength() {
        val isAtOne = CountDownLatch(1)
        var isFirst = true
        whileWorking = { id, _, isCancelled ->
            if (id == 1L && isFirst) {
                isFirst = false
                isAtOne.countDown()
                untilCancelled(isCancelled)
            }
        }
        start(1, 2)
        waitUntil("the song is worked on") { isAtOne.count == 0L }
        repository.songFilesChanged(listOf(1L), isSoundSame = false)
        repository.follow(listOf(LibraryChordsSong(1, 90_000), LibraryChordsSong(2, 180_000)))
        waitForTheEnd()
        assertEquals(90_000L, repository.results(10).single { it.first == 1L }.second.durationMs)
        assertEquals(2, repository.state.value.doneCount)
    }

    @Test
    fun aSongWhoseTagsAreEditedWhileItIsWorkedOnIsDoneAgainFromItsStart() {
        val unfinishedSongs = CopyOnWriteArrayList<UnfinishedSong>()
        whileWorking = { id, unfinished, isCancelled ->
            if (id == 2L) {
                unfinishedSongs += unfinished
                if (unfinishedSongs.size < 3) {
                    // Song 1 is done and song 3 waits: only the one at work begins again.
                    repository.songFilesChanged(listOf(1L, 2L, 3L), isSoundSame = true)
                    untilCancelled(isCancelled)
                }
            }
        }
        start(1, 2, 3, model = ChordModel.DETAILED)
        waitForTheEnd()
        assertEquals(listOf("1", "2", "2", "2", "3"), begun)
        assertEquals(3, unfinishedSongs.toSet().size)
        assertEquals(setOf(1L, 2L, 3L), savedIds())
        assertEquals(3, repository.state.value.doneCount)
        repository.songFilesChanged(listOf(1L, 2L, 3L), isSoundSame = true)
        assertEquals(setOf(1L, 2L, 3L), savedIds())
        assertEquals(emptyList<LibraryChordsSong>(), repository.state.value.pending)
    }

    @Test
    fun chordsThatEndJustAfterATagEditAreNotSaved() {
        repository.start(songs(7), ChordModel.DETAILED, onlyWhileCharging = false)
        repository.takeNextOrEnd(pid = 1, nowMs = 1)
        repository.songFilesChanged(listOf(8L), isSoundSame = true)
        assertEquals(false, repository.isTakenSongUnwanted)
        repository.songFilesChanged(listOf(7L), isSoundSame = true)
        assertEquals(false, repository.saveTaken(chords, null))
        assertEquals(emptySet<Long>(), savedIds())
        assertEquals(songs(7), repository.state.value.pending)
    }

    @Test
    fun aSongTheUserOpenedAndEditedMeanwhileCountsForTheRunOnlyWithItsNewFile() {
        repository.start(songs(1), ChordModel.DETAILED, onlyWhileCharging = false)
        val savedBefore = CopyOnWriteArrayList<Set<Long>>()
        whileUserSong = {
            savedBefore += savedIds()
            if (savedBefore.size == 1) userJobs.songFilesChanged(listOf(1L))
        }
        userJobs.add(ChordRequest(70, "content://media/external/audio/media/1", ChordModel.DETAILED))
        waitForTheEnd()
        assertEquals(listOf(emptySet<Long>(), emptySet()), savedBefore)
        assertEquals(setOf(1L), savedIds())
    }

    @Test
    fun aDeletedSongLeavesTheRunAlsoWhileItIsWorkedOn() {
        val isAtOne = CountDownLatch(1)
        whileWorking = { id, _, isCancelled ->
            if (id == 1L) {
                isAtOne.countDown()
                untilCancelled(isCancelled)
            }
        }
        start(1, 2)
        waitUntil("the song is worked on") { isAtOne.count == 0L }
        repository.follow(songs(2))
        waitForTheEnd()
        assertEquals(setOf(2L), savedIds())
        assertEquals(1, repository.state.value.totalCount)
    }

    @Test
    fun aResultOfATrimmedSongIsDroppedAndDoneAgainButNotAfterStop() {
        start(1, 2)
        waitForTheEnd()
        repository.songFilesChanged(listOf(1L), isSoundSame = false)
        assertEquals(setOf(2L), savedIds())
        assertEquals(songs(1), repository.state.value.pending)
        repository.update(LibraryChordsPlan::stop)
        repository.songFilesChanged(listOf(2L), isSoundSame = false)
        assertEquals(emptyList<LibraryChordsSong>(), repository.state.value.pending)
    }

    @Test
    fun aiOffHoldsTheRunAndAiOnGoesOn() {
        start(1, onlyWhileCharging = true)
        repository.update { it.copy(isAllowed = false, onlyWhileCharging = false) }
        scheduler.apply()
        assertTrue(work().all { it.state.isFinished })
        startOfTheProcess()
        repository.update { it.copy(isAllowed = true) }
        scheduler.apply()
        waitForTheEnd()
        assertEquals(listOf("1"), begun)
    }

    /** Song 1 of a Detailed run, begun and then set aside with its [setAsideRhythm]. */
    private fun setSongOneAside(repository: LibraryChordsRepository = this.repository) {
        repository.start(songs(1, 2), ChordModel.DETAILED, onlyWhileCharging = false)
        repository.takeNextOrEnd(pid = 1, nowMs = 1)!!.unfinished.rhythm = setAsideRhythm
        repository.putBack(isStoppedByAndroid = false)
    }

    private val setAsideRhythm = SongRhythm(doubleArrayOf(0.5), doubleArrayOf(0.5), null, false)

    @Test
    fun aSongSetAsideKeepsItsWorkWhileTheRunStillWantsIt() {
        setSongOneAside()
        repository.follow(songs(1, 2, 3))
        repository.update { it.copy(onlyWhileCharging = true) }
        assertSame(setAsideRhythm, repository.giveUnfinished(1, ChordModel.DETAILED)?.rhythm)
    }

    @Test
    fun aSongSetAsideIsDroppedWhenTheRunNoLongerWantsIt() {
        val changes = mapOf<String, () -> Unit>(
            "stop" to { repository.update(LibraryChordsPlan::stop) },
            "Fast chords" to { repository.start(songs(1, 2), ChordModel.FAST, onlyWhileCharging = false) },
            "song deleted" to { repository.follow(songs(2)) },
            "another length" to { repository.follow(listOf(LibraryChordsSong(1, 90_000))) },
            "tags edited" to { repository.songFilesChanged(listOf(1L), isSoundSame = true) },
            "AI off" to { repository.update { it.copy(isAllowed = false) } },
        )
        for ((name, change) in changes) {
            repository.update { it.copy(isAllowed = true) }
            setSongOneAside()
            change()
            assertNull(name, repository.giveUnfinished(1, ChordModel.DETAILED))
        }
    }

    @Test
    fun aSongSetAsideIsDroppedInTheBackgroundAndThenDoneFromItsStart() {
        fun forgetShared() {
            ReflectionHelpers.setStaticField(LibraryChordsRepository::class.java, "shared", null)
            ReflectionHelpers.setStaticField(LowMemory::class.java, "shared", null)
        }
        forgetShared()
        try {
            val shared = LibraryChordsRepository.get(context)
            val app = context as Application
            setSongOneAside(shared)
            app.onTrimMemory(ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN)
            assertSame(setAsideRhythm, shared.takeNextOrEnd(pid = 1, nowMs = 2)!!.unfinished.rhythm)
            shared.putBack(isStoppedByAndroid = false)
            app.onTrimMemory(ComponentCallbacks2.TRIM_MEMORY_BACKGROUND)
            val again = shared.takeNextOrEnd(pid = 1, nowMs = 3)!!
            assertEquals(1L, again.song.mediaStoreId)
            assertNull(again.unfinished.rhythm)
        } finally {
            forgetShared()
        }
    }
}
