package dev.musicplayer.music_player.playback

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.content.Context
import com.google.common.util.concurrent.MoreExecutors
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowActivityManager.ApplicationExitInfoBuilder

/** A swipe out of the recent apps that ended the process before any of the app's code ran. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SwipedAwayTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val context: Context = RuntimeEnvironment.getApplication()
    private val queue = SavedQueue(listOf(1, 2), currentIndex = 1, positionMs = 5_000, repeatMode = 0)
    private val file by lazy { File(folder.root, "queue.json") }

    private fun ended(reason: Int, description: String?, atMs: Long) =
        shadowOf(context.getSystemService(ActivityManager::class.java)).addApplicationExitInfo(
            ApplicationExitInfoBuilder.newBuilder()
                .setProcessName(context.packageName)
                .setReason(reason)
                .setDescription(description)
                .setTimestamp(atMs)
                .build(),
        )

    /** A new process, as after the end of the one that saved. */
    private fun savedQueue(): SavedQueue? = SavedQueueStore(file, MoreExecutors.newDirectExecutorService()) {
        wasSwipedAwaySince(context, it)
    }.read { it }.get()

    private fun save(atMs: Long) {
        SavedQueueStore(file, MoreExecutors.newDirectExecutorService()).save(queue)
        file.setLastModified(atMs)
    }

    @Test
    fun `a swipe after the save forgets the queue for good, also when Android ended a later process`() {
        save(atMs = 1_000_000)
        ended(ApplicationExitInfo.REASON_USER_REQUESTED, "[REMOVE TASK] remove task", atMs = 2_000_000)
        ended(ApplicationExitInfo.REASON_LOW_MEMORY, null, atMs = 3_000_000)
        assertNull(savedQueue())
        assertFalse(file.exists())
    }

    @Test
    fun `the queue stays after every other end, and after a swipe before it was saved`() {
        ended(ApplicationExitInfo.REASON_USER_REQUESTED, "remove task", atMs = 500_000)
        save(atMs = 1_000_000)
        ended(ApplicationExitInfo.REASON_LOW_MEMORY, null, atMs = 2_000_000)
        ended(ApplicationExitInfo.REASON_CRASH, "crash", atMs = 2_100_000)
        ended(ApplicationExitInfo.REASON_USER_REQUESTED, "installPackageLI", atMs = 2_200_000)
        assertEquals(queue, savedQueue())
        assertTrue(file.exists())
    }

    @Test
    fun `a swipe is known by the words of Android 11 too`() {
        ended(ApplicationExitInfo.REASON_USER_REQUESTED, "remove task", atMs = 2_000_000)
        assertTrue(wasSwipedAwaySince(context, 1_000_000))
    }

    @Test
    @Config(sdk = [29])
    fun `before Android 11 nothing is known`() {
        assertFalse(wasSwipedAwaySince(context, 0))
    }
}
