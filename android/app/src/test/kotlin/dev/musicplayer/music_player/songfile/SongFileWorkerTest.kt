package dev.musicplayer.music_player.songfile

import android.app.Application
import android.content.Context
import android.os.Process
import androidx.work.ForegroundInfo
import androidx.work.ForegroundUpdater
import androidx.work.ListenableWorker
import androidx.work.WorkerFactory
import androidx.work.WorkerParameters
import androidx.work.testing.TestListenableWorkerBuilder
import com.google.common.util.concurrent.Futures
import dev.musicplayer.music_player.analysis.job.WordlessContext
import dev.musicplayer.music_player.analysis.job.WorkNotification
import dev.musicplayer.music_player.songfile.SongFileJobsKit.Companion.saved
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongFileWorkerTest {
    private val app: Application = RuntimeEnvironment.getApplication()
    private val kit = SongFileJobsKit()
    private val isShown = CountDownLatch(1)
    @Volatile private var shownId = 0

    private val worker = TestListenableWorkerBuilder<SongFileWorker>(app)
        .setForegroundUpdater(
            ForegroundUpdater { _, _, info: ForegroundInfo ->
                shownId = info.notificationId
                isShown.countDown()
                Futures.immediateFuture(null)
            },
        )
        .setWorkerFactory(object : WorkerFactory() {
            override fun createWorker(appContext: Context, workerClassName: String, workerParameters: WorkerParameters): ListenableWorker =
                SongFileWorker(WordlessContext(appContext), workerParameters, kit.jobs)
        })
        .build()

    private fun result(): ListenableWorker.Result = worker.startWork().get(10, TimeUnit.SECONDS)

    @Test
    fun `it is a foreground service while it saves, below the player's priority`() {
        var priority = 0
        kit.work = { _, _ ->
            assertTrue("The notification did not come", isShown.await(5, TimeUnit.SECONDS))
            priority = Process.getThreadPriority(Process.myTid())
            saved()
        }
        kit.start()
        assertEquals(ListenableWorker.Result.success(), result())
        assertTrue(kit.jobs.state.value is SongFileState.Saved)
        assertEquals(WorkNotification.SONG_FILE_ID, shownId)
        assertEquals(4, priority)
    }

    @Test
    fun `started again in a new process it clears up and ends well, without a notification`() {
        assertEquals(ListenableWorker.Result.success(), result())
        assertEquals(listOf("clean up"), kit.calls)
        assertNull(kit.jobs.state.value)
        assertEquals(0, shownId)
    }
}
