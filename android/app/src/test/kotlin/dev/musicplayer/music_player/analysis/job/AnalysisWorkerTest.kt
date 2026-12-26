package dev.musicplayer.music_player.analysis.job

import android.Manifest
import android.app.ActivityManager
import android.app.Application
import android.app.ApplicationExitInfo
import android.app.Notification
import android.app.NotificationManager
import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import androidx.test.core.app.ApplicationProvider
import androidx.work.Configuration
import androidx.work.ListenableWorker
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.WorkerFactory
import androidx.work.WorkerParameters
import androidx.work.testing.WorkManagerTestInitHelper
import dev.musicplayer.music_player.analysis.AnalysedSong
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.SongExtras
import dev.musicplayer.music_player.analysis.SongPart
import dev.musicplayer.music_player.songwrite.SongsBeingWritten
import java.io.File
import java.io.FileNotFoundException
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeoutOrNull
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowActivityManager

/** The files of all songs but song 1. Android finds no length in songs from [FIRST_WITHOUT_LENGTH] on. */
class OneSongMissing : ContentProvider() {
    override fun onCreate() = true
    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        if (uri.lastPathSegment == "1") throw FileNotFoundException("No such file")
        return ParcelFileDescriptor.open(File.createTempFile("song", null, context!!.cacheDir), ParcelFileDescriptor.MODE_READ_ONLY)
    }
    override fun getType(uri: Uri): String? = null
    override fun query(uri: Uri, columns: Array<String>?, where: String?, args: Array<String>?, order: String?): Cursor? {
        val id = uri.lastPathSegment?.toLongOrNull() ?: return null
        if (columns?.toList() != listOf(MediaStore.Audio.Media.DURATION)) return null
        return MatrixCursor(columns).apply { addRow(arrayOf(if (id >= FIRST_WITHOUT_LENGTH) 0L else 180_000L)) }
    }
    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, where: String?, args: Array<String>?) = 0
    override fun update(uri: Uri, values: ContentValues?, where: String?, args: Array<String>?) = 0

    companion object {
        const val FIRST_WITHOUT_LENGTH = 100L
    }
}

/** The real worker and scheduler on WorkManager's own threads; only the models are made up. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class AnalysisWorkerTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val context: Context = ApplicationProvider.getApplicationContext()
    private val storage = object : AnalysisJobStorage {
        @Volatile var saved = AnalysisJobState()
        override fun load() = saved
        override fun save(state: AnalysisJobState) {
            saved = state
        }
        @Volatile override var scheduledWithCharging: Boolean? = null
        @Volatile override var songAtWork: SongAtWork? = null
    }
    private lateinit var repository: AnalysisJobRepository
    private lateinit var scheduler: AnalysisJobScheduler
    private val threads = Executors.newFixedThreadPool(4)

    private val analysed = CopyOnWriteArrayList<Long>()
    private val openEngines = AtomicInteger()
    private val madeEngines = AtomicInteger()
    private val isChordsWanted = MutableStateFlow(false)
    private val beingWritten = SongsBeingWritten()
    private val mostOpenEngines = AtomicInteger()
    private val analysing = AtomicInteger()
    private val mostAnalysing = AtomicInteger()

    /** What a test does while a song is analysed or the models are freed, on the worker's thread. */
    @Volatile private var whileAnalysing: (Long) -> Unit = {}
    @Volatile private var whileClosing: () -> Unit = {}

    private inner class FakeEngine : SongEngine {
        init {
            madeEngines.incrementAndGet()
            mostOpenEngines.accumulateAndGet(openEngines.incrementAndGet(), ::maxOf)
        }

        override val loadNs = 0L

        override fun analyse(uri: Uri, parts: Set<SongPart>): AnalysedSong {
            val id = uri.lastPathSegment!!.toLong()
            mostAnalysing.accumulateAndGet(analysing.incrementAndGet(), ::maxOf)
            try {
                analysed += id
                whileAnalysing(id)
                return AnalysedSong(null, SongExtras(), extrasMs = 0)
            } finally {
                analysing.decrementAndGet()
            }
        }

        override fun close() {
            whileClosing()
            openEngines.decrementAndGet()
        }
    }

    @Before
    fun setUp() {
        shadowOf(context as Application).grantPermissions(Manifest.permission.READ_MEDIA_AUDIO, Manifest.permission.READ_EXTERNAL_STORAGE)
        folder.newFolder("full")
        folder.newFolder("fill-ins")
        repository = startOfTheApp()
        val factory = object : WorkerFactory() {
            override fun createWorker(appContext: Context, workerClassName: String, workerParameters: WorkerParameters): ListenableWorker =
                AnalysisWorker(appContext, workerParameters, repository, engines = { _, _ -> FakeEngine() }, isChordsWanted = isChordsWanted, beingWritten = beingWritten)
        }
        WorkManagerTestInitHelper.initializeTestWorkManager(
            context,
            Configuration.Builder().setWorkerFactory(factory).setExecutor(threads).build(),
            WorkManagerTestInitHelper.ExecutorsMode.PRESERVE_EXECUTORS,
        )
        scheduler = AnalysisJobScheduler(context, repository)
    }

    @After
    fun tearDown() {
        threads.shutdownNow()
        WorkManagerTestInitHelper.closeWorkDatabase()
    }

    /** What a new process reads from disk. */
    private fun startOfTheApp() =
        AnalysisJobRepository(storage, AnalysisInbox(File(folder.root, "full")), AnalysisInbox(File(folder.root, "fill-ins")), appBuild = 1L)

    /**
     * Runs the job until it analyses song 1, then lets the process die there [times] times: each time the next
     * process finds what was on disk during song 1, and Android's record of the end ([reason]).
     */
    private fun dieOnSong1(times: Int, reason: Int?, recordAgeMs: Long = 0) {
        repository.confirmResults(listOf(1L, 2L))
        change { it.copy(onlyWhileCharging = false) }
        addSongs(1L, 2L)
        repeat(times) {
            var onDisk: Pair<AnalysisJobState, SongAtWork?>? = null
            whileAnalysing = { id -> if (id == 1L) onDisk = storage.saved to storage.songAtWork }
            waitForTheEnd()
            val (state, songAtWork) = checkNotNull(onDisk) { "Song 1 was not analysed at start $it" }
            assertEquals(1L, songAtWork!!.songId)
            if (reason != null) {
                shadowOf(context.getSystemService(ActivityManager::class.java)).addApplicationExitInfo(
                    ShadowActivityManager.ApplicationExitInfoBuilder.newBuilder()
                        .setProcessName(context.packageName).setPid(songAtWork.pid).setReason(reason)
                        .setTimestamp(System.currentTimeMillis() - recordAgeMs).build(),
                )
            }
            storage.saved = state
            storage.songAtWork = songAtWork
            analysed.clear()
            repository = startOfTheApp()
            scheduler = AnalysisJobScheduler(context, repository)
            scheduler.apply()
        }
        waitForTheEnd()
    }

    private fun work(): List<WorkInfo> =
        WorkManager.getInstance(context).getWorkInfosForUniqueWork(AnalysisJobScheduler.WORK_NAME).get()

    private fun change(transform: (AnalysisJobState) -> AnalysisJobState) {
        repository.update(transform)
        scheduler.apply()
    }

    private fun addSongs(vararg ids: Long) = change { AnalysisJobPlan.add(it, ids.toList(), repository.waitingIds(), it.onlyWhileCharging) }

    private fun waitUntil(what: String, timeoutMs: Long = 10_000, isTrue: () -> Boolean) {
        val end = System.nanoTime() + TimeUnit.MILLISECONDS.toNanos(timeoutMs)
        while (!isTrue()) {
            assertTrue("Not in time: $what. Analysed $analysed, work ${work().map { it.state }}", System.nanoTime() < end)
            shadowOf(Looper.getMainLooper()).idle()
            Thread.sleep(5)
        }
    }

    /** Gives other workers time to do what they must not do. */
    private fun waitAWhile() = repeat(60) {
        shadowOf(Looper.getMainLooper()).idle()
        Thread.sleep(5)
    }

    private fun waitForTheEnd() = waitUntil("all work done and all models freed") {
        repository.state.value.pending.isEmpty() && openEngines.get() == 0 && work().all { it.state.isFinished }
    }

    /** Android keeps each start of WorkManager's service and gives them all to the next process if it ends this one. */
    @Test
    fun theServiceStartsOnceAndTheNotificationGoesOn() {
        change { it.copy(onlyWhileCharging = false) }
        val notifications = shadowOf(context.getSystemService(NotificationManager::class.java))
        fun shown(): Notification? = notifications.getNotification(WorkNotification.LIBRARY_ID)
        val firstBar = AtomicInteger(-1)
        val laterBar = AtomicInteger(-1)
        whileAnalysing = { id ->
            // Robolectric's service is not started, so the first notification is the one after the start.
            if (id == 1L) Thread.sleep(300)
            if (id == 3L) Thread.sleep(1_500).also { firstBar.set(shown()?.extras?.getInt(Notification.EXTRA_PROGRESS) ?: -1) }
            if (id == 6L) Thread.sleep(1_500).also { laterBar.set(shown()?.extras?.getInt(Notification.EXTRA_PROGRESS) ?: -1) }
        }
        addSongs(1L, 2L, 3L, 4L, 5L, 6L)
        waitForTheEnd()

        val starts = generateSequence { shadowOf(context as Application).nextStartedService }.count { it.action == "ACTION_START_FOREGROUND" }
        assertEquals(1, starts)
        assertTrue("${firstBar.get()}, then ${laterBar.get()}", firstBar.get() in 0 until laterBar.get())
    }

    @Test
    fun quickChangesAreShownAtMostOnceASecond() {
        val updates = AtomicInteger()
        val started = System.nanoTime()
        val values = MutableStateFlow<Int?>(null)
        val showing = threads.submit { runBlocking { withTimeoutOrNull(2_500) { WorkNotification.showEach(values) { updates.incrementAndGet() } } } }
        while (System.nanoTime() - started < 2_000_000_000) values.value = (values.value ?: 0) + 1
        showing.get()
        assertTrue("${updates.get()} updates", updates.get() in 2..4)
    }

    @Test
    fun songsThatArriveWhileTheWorkerEndsAreAnalysed() {
        change { it.copy(onlyWhileCharging = false) }
        val isClosing = CountDownLatch(1)
        val mayClose = CountDownLatch(1)
        whileClosing = {
            isClosing.countDown()
            mayClose.await()
        }
        addSongs(1L)
        waitUntil("the first worker ends") { isClosing.count == 0L }

        addSongs(2L)
        mayClose.countDown()

        waitForTheEnd()
        assertEquals(listOf(1L, 2L), analysed)
        assertEquals(1, mostOpenEngines.get())
    }

    @Test
    fun aSongIsNotOpenedWhileItsFileIsWritten() {
        change { it.copy(onlyWhileCharging = false) }
        beingWritten.during(1L) {
            addSongs(1L)
            waitUntil("the worker has the song") { storage.songAtWork?.songId == 1L }
            waitAWhile()
            assertEquals(emptyList<Long>(), analysed)
        }
        waitForTheEnd()
        assertEquals(listOf(1L), analysed)
    }

    /** WorkManager then runs the worker again later. */
    @Test
    fun aStopWhileTheFileIsWrittenLeavesTheSongInTheQueue() {
        change { it.copy(onlyWhileCharging = false) }
        beingWritten.during(1L) {
            addSongs(1L)
            waitUntil("the worker has the song") { storage.songAtWork?.songId == 1L }
            WorkManager.getInstance(context).cancelUniqueWork(AnalysisJobScheduler.WORK_NAME)
            waitUntil("the worker lets go") { storage.songAtWork == null }
        }
        assertEquals(emptyList<Long>(), analysed)
        assertEquals(listOf(1L), repository.state.value.pending)
        assertTrue(repository.state.value.failed.isEmpty())
    }

    @Test
    fun aSongAnalysedForItsLengthWaitsAsAFillInForFlutter() {
        change { it.copy(onlyWhileCharging = false) }
        addSongs(1L)
        change { AnalysisJobPlan.addFillIn(it, emptyList(), emptyList(), emptyList(), repository.waitingIds(), false, lengthIds = listOf(2L)) }
        waitForTheEnd()
        assertEquals(listOf(1L, 2L), analysed)
        assertEquals(WaitingResults(fullCount = 1, fillInCount = 1), repository.waiting.value)
    }

    @Test
    fun pauseThenResumeDuringASongAnalysesItOnceWithOneSetOfModels() {
        change { it.copy(onlyWhileCharging = false) }
        val mayFinish = CountDownLatch(1)
        whileAnalysing = { mayFinish.await() }
        addSongs(1L, 2L)
        waitUntil("the first song starts") { analysing.get() == 1 }

        repeat(2) {
            change { it.copy(isPaused = true) }
            change { it.copy(isPaused = false) }
            waitAWhile()
        }
        mayFinish.countDown()

        waitForTheEnd()
        assertEquals(listOf(1L, 2L), analysed)
        assertEquals(1, mostAnalysing.get())
        assertEquals(1, mostOpenEngines.get())
    }

    @Test
    fun switchingOnlyWhileChargingDuringASongAnalysesItOnceWithOneSetOfModels() {
        change { it.copy(onlyWhileCharging = false) }
        val mayFinish = CountDownLatch(1)
        whileAnalysing = { mayFinish.await() }
        addSongs(1L, 2L)
        waitUntil("the first song starts") { analysing.get() == 1 }

        change { it.copy(onlyWhileCharging = true) }
        val waiting = work().single { !it.state.isFinished }
        WorkManagerTestInitHelper.getTestDriver(context)!!.setAllConstraintsMet(waiting.id)
        waitAWhile()
        mayFinish.countDown()

        waitForTheEnd()
        assertEquals(listOf(1L, 2L), analysed)
        assertEquals(1, mostOpenEngines.get())
    }

    @Test
    fun aStoppedWorkerFreesItsModels() {
        change { it.copy(onlyWhileCharging = false) }
        val mayFinish = CountDownLatch(1)
        whileAnalysing = { mayFinish.await() }
        addSongs(1L, 2L)
        waitUntil("the first song starts") { analysing.get() == 1 }

        change { it.copy(isPaused = true) }
        waitAWhile() // WorkManager's stop reaches the worker during the song.
        mayFinish.countDown()

        waitUntil("the models are freed") { openEngines.get() == 0 }
        assertEquals(listOf(2L), repository.state.value.pending)
    }

    @Test
    fun theModelsAreFreedWhileTheUserWaitsForChords() {
        change { it.copy(onlyWhileCharging = false) }
        whileAnalysing = { id -> if (id == 2L) isChordsWanted.value = true }
        addSongs(1L, 2L, 3L)
        waitUntil("the models are freed") { analysed.size == 2 && openEngines.get() == 0 }
        waitAWhile()
        assertEquals(listOf(1L, 2L), analysed)
        assertTrue("The job waits", work().any { it.state == WorkInfo.State.RUNNING })

        isChordsWanted.value = false
        waitForTheEnd()
        assertEquals(listOf(1L, 2L, 3L), analysed)
        assertEquals(1, mostOpenEngines.get())
        assertEquals(2, madeEngines.get())
    }

    @Test
    fun withoutChordsAllSongsUseTheSameModels() {
        change { it.copy(onlyWhileCharging = false) }
        addSongs(1L, 2L, 3L)
        waitForTheEnd()
        assertEquals(listOf(1L, 2L, 3L), analysed)
        assertEquals(1, madeEngines.get())
    }

    @Test
    fun aSongThatCrashedTheAppOnceIsTriedAgain() {
        dieOnSong1(times = 1, ApplicationExitInfo.REASON_CRASH_NATIVE)
        assertEquals(listOf(1L, 2L), analysed)
    }

    @Test
    fun afterTwoCrashesOnASongTheJobGoesOnWithTheNext() {
        dieOnSong1(times = 2, ApplicationExitInfo.REASON_CRASH_NATIVE)
        assertEquals(listOf(2L), analysed)
        assertEquals(setOf(1L), storage.saved.failed)
        assertEquals(null, storage.songAtWork)
    }

    @Test
    fun endsByAndroidOrTheUserNeverCountAgainstTheSong() {
        dieOnSong1(times = 3, ApplicationExitInfo.REASON_LOW_MEMORY)
        dieOnSong1(times = 3, ApplicationExitInfo.REASON_USER_REQUESTED)
        dieOnSong1(times = 3, ApplicationExitInfo.REASON_SIGNALED)
        assertEquals(1L, analysed.first())
        assertEquals(emptySet<Long>(), storage.saved.failed)
    }

    @Test
    fun aSongThatCrashesAndroidsMediaServiceFiveTimesIsLeftOut() {
        dieOnSong1(times = 5, ApplicationExitInfo.REASON_DEPENDENCY_DIED)
        assertEquals(listOf(2L), analysed)
        assertEquals(setOf(1L), storage.saved.failed)
    }

    @Test
    fun aRebootLeavesNoRecordAndAnOldRecordOfTheSamePidIsNotTaken() {
        dieOnSong1(times = 3, reason = null)
        dieOnSong1(times = 3, ApplicationExitInfo.REASON_CRASH_NATIVE, recordAgeMs = 3_600_000)
        assertEquals(1L, analysed.first())
        assertEquals(emptySet<Long>(), storage.saved.failed)
    }

    @Test
    @Config(sdk = [29])
    fun beforeAndroid11OnlyManyEndsOnTheSameSongCount() {
        dieOnSong1(times = 4, reason = null)
        assertEquals(listOf(1L, 2L), analysed)
    }

    @Test
    @Config(sdk = [29])
    fun beforeAndroid11TheFifthEndOnTheSameSongIsAFailure() {
        dieOnSong1(times = 5, reason = null)
        assertEquals(listOf(2L), analysed)
        assertEquals(setOf(1L), storage.saved.failed)
    }

    @Test
    fun aSongWhoseFileCouldNotBeOpenedIsTriedOnceMoreAtTheNextStart() {
        // Song 1 is on an SD card that is out; song 2 is there but damaged.
        Robolectric.buildContentProvider(OneSongMissing::class.java).create(MediaStore.AUTHORITY)
        whileAnalysing = { throw AudioDecodeException("No audio") }
        change { it.copy(onlyWhileCharging = false) }
        addSongs(1L, 2L)
        waitForTheEnd()
        assertEquals(setOf(1L, 2L), storage.saved.failed)

        // The library asks again at every change: nothing happens in the same run of the app.
        addSongs(1L, 2L)
        waitForTheEnd()
        assertEquals(listOf(1L, 2L), analysed)

        repeat(2) {
            analysed.clear()
            repository = startOfTheApp()
            scheduler = AnalysisJobScheduler(context, repository)
            addSongs(1L, 2L)
            waitForTheEnd()
            assertEquals(listOf(1L), analysed)
        }

        // The card is back.
        analysed.clear()
        whileAnalysing = {}
        repository = startOfTheApp()
        scheduler = AnalysisJobScheduler(context, repository)
        addSongs(1L, 2L)
        waitForTheEnd()
        assertEquals(listOf(1L), analysed)
        assertEquals(setOf(2L), storage.saved.failed)
        assertEquals(setOf(1L), repository.waitingIds())
    }

    /** Asks for the tags of songs 5 and 100, the length of 101 and the tempo of 6 and 102, as Flutter does at every change. */
    private fun askForEverything() {
        addSongs(5L, 100L)
        repository.update {
            AnalysisJobPlan.addFillIn(it, emptyList(), listOf(6L, 102L), emptyList(), repository.waitingIds(), false, lengthIds = listOf(101L))
        }
        scheduler.apply()
        waitForTheEnd()
    }

    @Test
    fun aFailedSongWithoutALengthIsTriedOnceMoreAfterEachStart() {
        Robolectric.setupContentProvider(OneSongMissing::class.java, MediaStore.AUTHORITY)
        change { it.copy(onlyWhileCharging = false) }
        whileAnalysing = { throw AudioDecodeException("the decoder failed") }
        askForEverything()
        assertEquals(setOf(5L, 6L, 100L, 101L, 102L), analysed.toSet())

        repeat(2) {
            analysed.clear()
            repository = startOfTheApp()
            scheduler = AnalysisJobScheduler(context, repository)
            repeat(3) { askForEverything() }
            assertEquals("once each; 102 only misses its tempo", listOf(100L, 101L), analysed.sorted())
        }

        // The decoder works again.
        analysed.clear()
        whileAnalysing = {}
        repository = startOfTheApp()
        scheduler = AnalysisJobScheduler(context, repository)
        askForEverything()
        assertEquals(setOf(100L, 101L), repository.waitingIds())
        assertEquals(setOf(5L), storage.saved.failed)
        assertEquals(setOf(6L, 102L), storage.saved.failedParts.keys)
    }

    @Test
    fun aSongWhoseFileChangedIsAnalysedAgainAndFailsOnlyOnceMore() {
        Robolectric.setupContentProvider(OneSongMissing::class.java, MediaStore.AUTHORITY)
        change { it.copy(onlyWhileCharging = false) }
        whileAnalysing = { throw AudioDecodeException("broken file") }
        addSongs(5L)
        waitForTheEnd()
        assertEquals(setOf(5L), repository.state.value.failed)

        repository.songFilesChanged(listOf(5L), isSoundSame = true)
        addSongs(5L)
        waitForTheEnd()
        addSongs(5L)
        waitForTheEnd()
        assertEquals(listOf(5L, 5L), analysed)
        assertEquals(setOf(5L), repository.state.value.failed)

        whileAnalysing = {}
        repository.songFilesChanged(listOf(5L), isSoundSame = false)
        addSongs(5L)
        waitForTheEnd()
        assertEquals(listOf(5L, 5L, 5L), analysed)
        assertEquals(emptySet<Long>(), repository.state.value.failed)
    }

    @Test
    fun whatIsFoundInAFileThatChangesMeanwhileIsDropped() {
        for (isBroken in listOf(false, true)) {
            change { it.copy(onlyWhileCharging = false) }
            analysed.clear()
            val waitingWhenAnalysedAgain = CopyOnWriteArrayList<Set<Long>>()
            whileAnalysing = {
                if (analysed.size == 1) {
                    repository.songFilesChanged(listOf(3L), isSoundSame = false)
                    addSongs(3L)
                    if (isBroken) throw AudioDecodeException("half a file")
                } else {
                    waitingWhenAnalysedAgain += repository.waitingIds()
                }
            }
            addSongs(3L)
            waitForTheEnd()
            assertEquals(listOf(3L, 3L), analysed)
            assertEquals(listOf(emptySet<Long>()), waitingWhenAnalysedAgain)
            assertEquals(setOf(3L), repository.waitingIds())
            assertEquals(emptySet<Long>(), repository.state.value.failed)
            repository.confirmResults(listOf(3L))
        }
    }

    @Test
    fun aResultThatCannotBeWrittenIsTriedAgainLaterAndDoesNotFailTheSong() {
        change { it.copy(onlyWhileCharging = false) }
        // Files where the folders should be: nothing can be written, as on a full storage.
        val folders = listOf(File(folder.root, "fill-ins"), File(folder.root, "full"))
        folders.forEach {
            it.deleteRecursively()
            it.writeText("")
        }
        addSongs(1L, 2L)
        waitUntil("the worker waits for its next try") {
            analysed.isNotEmpty() && openEngines.get() == 0 && work().any { it.state == WorkInfo.State.ENQUEUED && it.runAttemptCount > 0 }
        }
        waitAWhile()
        assertEquals("no fast loop", listOf(1L), analysed)
        assertEquals(listOf(1L, 2L), repository.state.value.pending)
        assertEquals(emptySet<Long>(), repository.state.value.failed)

        folders.forEach { it.delete() }
        scheduler.apply()
        waitForTheEnd()
        assertEquals(setOf(1L, 2L), repository.waitingIds())
    }
}
