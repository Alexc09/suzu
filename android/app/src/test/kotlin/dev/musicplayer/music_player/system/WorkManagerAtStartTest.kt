package dev.musicplayer.music_player.system

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.database.sqlite.SQLiteFullException
import androidx.startup.InitializationProvider
import androidx.test.core.app.ApplicationProvider
import androidx.work.impl.StartStopToken
import androidx.work.impl.WorkLauncherImpl
import androidx.work.impl.WorkManagerImpl
import androidx.work.impl.model.WorkGenerationalId
import androidx.work.impl.utils.SerialExecutorImpl
import java.util.concurrent.CountDownLatch
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class WorkManagerAtStartTest {
    @get:Rule
    val broken = BrokenWorkManager()

    @Test
    fun `the app lives when the database can't be opened, at the start and when Android starts a job`() {
        broken.waitUntil("word of the failed start") { broken.hasLogged("WorkManager could not start: no background work") }

        val impl = broken.workManager as WorkManagerImpl
        // What WorkManager's job service does.
        WorkLauncherImpl(impl.processor, impl.workTaskExecutor).startWork(StartStopToken(WorkGenerationalId("a job", 0)))
        broken.waitUntil("word of the failed job") { broken.hasLogged("WorkManager could not use its database") }

        val next = CountDownLatch(1)
        impl.workTaskExecutor.executeOnTaskThread(next::countDown)
        broken.waitUntil("task after the failed one") { next.count == 0L }
    }

    @Test
    fun `tasks go on after a database error, and any other error is not hidden`() {
        val uncaught = LinkedBlockingQueue<Throwable>()
        Thread.setDefaultUncaughtExceptionHandler { _, error -> uncaught += error }
        val tasks = SerialExecutorImpl(WorkManagerAtStart.configuration().taskExecutor)
        val other = IllegalStateException("made up")
        val done = CountDownLatch(1)

        tasks.execute { throw SQLiteFullException("made up") }
        tasks.execute { throw other }
        tasks.execute(done::countDown)

        assertTrue(done.await(10, TimeUnit.SECONDS))
        assertSame(other, uncaught.poll(10, TimeUnit.SECONDS))
        assertEquals(emptyList<Throwable>(), uncaught.toList())
    }

    @Test
    fun `the app sets WorkManager up itself, once`() {
        val context: Context = ApplicationProvider.getApplicationContext()
        val atStart = context.packageManager
            .getProviderInfo(ComponentName(context, InitializationProvider::class.java), PackageManager.GET_META_DATA).metaData
        assertEquals("androidx.startup", atStart.getString(WorkManagerAtStart::class.java.name))
        assertFalse(atStart.containsKey("androidx.work.WorkManagerInitializer"))
    }
}
