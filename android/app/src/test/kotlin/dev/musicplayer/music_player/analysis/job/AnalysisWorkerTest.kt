package dev.musicplayer.music_player.analysis.job

import android.Manifest
import android.app.Application
import android.content.Context
import android.content.ContextWrapper
import android.content.res.Resources
import android.net.Uri
import android.os.Looper
import androidx.test.core.app.ApplicationProvider
import androidx.work.Configuration
import androidx.work.ListenableWorker
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.WorkerFactory
import androidx.work.WorkerParameters
import androidx.work.testing.WorkManagerTestInitHelper
import dev.musicplayer.music_player.analysis.AnalysedSong
import dev.musicplayer.music_player.analysis.SongExtras
import dev.musicplayer.music_player.analysis.SongPart
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** Unit tests have none of the app's own resources: every word of the notification is empty here. */
private class WordlessContext(base: Context) : ContextWrapper(base) {
    @Suppress("DEPRECATION")
    private val wordless = object : Resources(base.assets, base.resources.displayMetrics, base.resources.configuration) {
        override fun getText(id: Int): CharSequence = ""
        override fun getString(id: Int): String = ""
        override fun getString(id: Int, vararg formatArgs: Any?): String = ""
        override fun getQuantityString(id: Int, quantity: Int, vararg formatArgs: Any?): String = ""
    }

    override fun getApplicationContext(): Context = this
    override fun getResources(): Resources = wordless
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
    }
    private lateinit var repository: AnalysisJobRepository
    private lateinit var scheduler: AnalysisJobScheduler
    private val threads = Executors.newFixedThreadPool(4)

    private val analysed = CopyOnWriteArrayList<Long>()
    private val openEngines = AtomicInteger()
    private val mostOpenEngines = AtomicInteger()
    private val analysing = AtomicInteger()
    private val mostAnalysing = AtomicInteger()

    /** What a test does while a song is analysed or the models are freed, on the worker's thread. */
    @Volatile private var whileAnalysing: (Long) -> Unit = {}
    @Volatile private var whileClosing: () -> Unit = {}

    private inner class FakeEngine : SongEngine {
        init {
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
        shadowOf(context as Application).grantPermissions(Manifest.permission.READ_MEDIA_AUDIO)
        repository = AnalysisJobRepository(storage, AnalysisInbox(folder.newFolder("full")), AnalysisInbox(folder.newFolder("fill-ins")), appBuild = 1L)
        val factory = object : WorkerFactory() {
            override fun createWorker(appContext: Context, workerClassName: String, workerParameters: WorkerParameters): ListenableWorker =
                AnalysisWorker(WordlessContext(appContext), workerParameters, repository) { _, _ -> FakeEngine() }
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
}
