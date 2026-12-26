package dev.musicplayer.music_player.system

import android.content.Context
import android.os.Looper
import androidx.test.core.app.ApplicationProvider
import androidx.work.WorkManager
import androidx.work.impl.WorkManagerImpl
import java.io.File
import java.util.concurrent.CopyOnWriteArrayList
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.rules.ExternalResource
import org.robolectric.Shadows.shadowOf
import org.robolectric.shadows.ShadowLog

/**
 * The app's own WorkManager, set up as at the start of the app, with a database that can't be opened, as with a full
 * storage: a folder has its name. Notes every error that would have ended the app.
 */
class BrokenWorkManager : ExternalResource() {
    private val instances = listOf("sDelegatedInstance", "sDefaultInstance")
        .map { WorkManagerImpl::class.java.getDeclaredField(it).apply { isAccessible = true } }
    private lateinit var instancesBefore: List<Any?>
    private var handlerBefore: Thread.UncaughtExceptionHandler? = null
    private val crashes = CopyOnWriteArrayList<Throwable>()

    lateinit var workManager: WorkManager
        private set

    override fun before() {
        val context: Context = ApplicationProvider.getApplicationContext()
        handlerBefore = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { _, error -> crashes += error }
        instancesBefore = instances.map { it.get(null) }
        instances.forEach { it.set(null, null) }
        // Not empty, or Android deletes it and makes a new database.
        assertTrue(File(context.noBackupFilesDir, "androidx.work.workdb/something").mkdirs())
        workManager = WorkManagerAtStart().create(context)
    }

    override fun after() {
        instances.zip(instancesBefore).forEach { (field, before) -> field.set(null, before) }
        Thread.setDefaultUncaughtExceptionHandler(handlerBefore)
    }

    fun hasLogged(message: String) = ShadowLog.getLogsForTag("WorkManagerAtStart").any { it.msg == message }

    /** Waits until [condition] or the app would have ended. */
    fun waitUntil(what: String, condition: () -> Boolean) {
        val end = System.nanoTime() + 20_000_000_000
        while (!condition()) {
            assertNoCrash()
            assertTrue("No $what", System.nanoTime() < end)
            shadowOf(Looper.getMainLooper()).idle()
            Thread.sleep(10)
        }
        assertNoCrash()
    }

    fun assertNoCrash() = assertEquals("The app would have ended", emptyList<Throwable>(), crashes)
}
