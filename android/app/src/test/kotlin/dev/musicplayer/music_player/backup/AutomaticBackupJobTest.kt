package dev.musicplayer.music_player.backup

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import androidx.work.ListenableWorker
import androidx.work.NetworkType
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.testing.TestListenableWorkerBuilder
import androidx.work.testing.WorkManagerTestInitHelper
import dev.musicplayer.music_player.bridge.BackgroundBackupOutcome
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.async
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.yield
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** The background backup: WorkManager scheduling, the worker and the gate between it and the screen. */
@RunWith(RobolectricTestRunner::class)
class AutomaticBackupJobTest {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private lateinit var workManager: WorkManager
    private val gate = BackgroundBackupGate.inThisProcess
    private var runs = 0

    @Before
    fun setUp() {
        WorkManagerTestInitHelper.initializeTestWorkManager(context)
        workManager = WorkManager.getInstance(context)
        AutomaticBackupWorker.runnerFactory = { BackgroundBackupRunner { runs++; BackgroundBackupOutcome.SAVED } }
    }

    @After
    fun tearDown() {
        AutomaticBackupWorker.runnerFactory = ::HeadlessBackupEngine
    }

    private fun scheduled(): List<WorkInfo> =
        workManager.getWorkInfosForUniqueWork(AutomaticBackupScheduler.WORK_NAME).get()

    @Test
    fun turningOnSchedulesOneDailyCheckOnlyWhenTheBatteryIsNotLow() {
        AutomaticBackupScheduler(workManager).apply(isOn = true)

        val work = scheduled().single()
        assertEquals(WorkInfo.State.ENQUEUED, work.state)
        assertTrue(work.constraints.requiresBatteryNotLow())
        assertFalse(work.constraints.requiresCharging())
        assertEquals(NetworkType.NOT_REQUIRED, work.constraints.requiredNetworkType)
        assertEquals(TimeUnit.HOURS.toMillis(24), work.periodicityInfo!!.repeatIntervalMillis)
    }

    @Test
    fun sendingTheSettingAgainKeepsOneWorkAndTurningOffCancelsIt() {
        val scheduler = AutomaticBackupScheduler(workManager)
        scheduler.apply(isOn = true)
        val first = scheduled().single().id
        scheduler.apply(isOn = true)
        assertEquals(first, scheduled().single { !it.state.isFinished }.id)

        scheduler.apply(isOn = false)
        assertTrue(scheduled().all { it.state == WorkInfo.State.CANCELLED })

        scheduler.apply(isOn = true)
        assertEquals(1, scheduled().count { it.state == WorkInfo.State.ENQUEUED })
    }

    @Test
    fun theWorkerRunsTheBackupWhenTheAppIsClosed() = runBlocking {
        val result = TestListenableWorkerBuilder<AutomaticBackupWorker>(context).build().doWork()
        assertEquals(ListenableWorker.Result.success(), result)
        assertEquals(1, runs)
        // The gate is free again for the next run.
        assertTrue(gate.tryStartBackup())
        gate.finishBackup()
    }

    @Test
    fun theWorkerSkipsWhileTheAppsScreenIsOpen() = runBlocking {
        gate.onScreenEngineStarted()
        try {
            val result = TestListenableWorkerBuilder<AutomaticBackupWorker>(context).build().doWork()
            assertEquals(ListenableWorker.Result.success(), result)
            assertEquals(0, runs)
        } finally {
            gate.onScreenEngineStopped()
        }
    }

    @Test
    fun aScreenThatStartsDuringABackupWaitsForIt() = runBlocking {
        val gate = BackgroundBackupGate()
        assertTrue(gate.tryStartBackup())
        gate.onScreenEngineStarted()
        val waiting = async { gate.awaitNoBackup() }
        yield()
        assertFalse(waiting.isCompleted)
        assertFalse("a second run must not start", gate.tryStartBackup())

        gate.finishBackup()
        waiting.await()
        // While the screen lives, no new run starts.
        assertFalse(gate.tryStartBackup())
        gate.onScreenEngineStopped()
        assertTrue(gate.tryStartBackup())
    }
}
