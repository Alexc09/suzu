package dev.musicplayer.music_player.analysis.job

import android.content.Context
import android.content.pm.ServiceInfo
import android.os.Build
import androidx.test.core.app.ApplicationProvider
import androidx.work.ForegroundUpdater
import androidx.work.testing.TestListenableWorkerBuilder
import com.google.common.util.concurrent.Futures
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.util.ReflectionHelpers

/** The kind of work that Android is told, on the versions before and after mediaProcessing came. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class WorkNotificationTypeTest {
    private val app = ApplicationProvider.getApplicationContext<Context>()
    private val realVersion = Build.VERSION.SDK_INT

    @After
    fun tearDown() = setVersion(realVersion)

    private fun setVersion(version: Int) = ReflectionHelpers.setStaticField(Build.VERSION::class.java, "SDK_INT", version)

    private fun typeGivenOn(version: Int, make: () -> WorkNotification): Int {
        var given = 0
        val worker = TestListenableWorkerBuilder<WorkNotificationTest.IdleWorker>(app).setForegroundUpdater(
            ForegroundUpdater { _, _, info ->
                given = info.foregroundServiceType
                Futures.immediateFuture(null)
            },
        ).build()
        setVersion(version)
        runBlocking { make().tryPromote(worker, plain = {}) {} }
        setVersion(realVersion)
        return given
    }

    @Test
    fun `work on sound is mediaProcessing from Android 15 on`() {
        val usual = { WorkNotification(app, WorkNotification.LIBRARY_ID) }
        assertEquals(ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC, typeGivenOn(34, usual))
        assertEquals(ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROCESSING, typeGivenOn(35, usual))
    }

    @Test
    fun `a full backup is dataSync on every Android`() {
        for (version in listOf(29, 34, 35)) {
            val type = typeGivenOn(version) {
                WorkNotification(app, WorkNotification.FULL_BACKUP_ID, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
            }
            assertEquals("Android $version", ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC, type)
        }
    }
}
