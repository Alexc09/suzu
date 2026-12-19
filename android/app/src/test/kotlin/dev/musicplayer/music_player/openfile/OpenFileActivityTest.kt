package dev.musicplayer.music_player.openfile

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.MainActivity
import dev.musicplayer.music_player.extras.OpenRequests
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
class OpenFileActivityTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()

    @Before
    fun noRequestWaits() {
        OpenRequests.inThisProcess.take()
    }

    private fun open(uri: String): OpenFileActivity {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(uri)).putExtra(OpenRequests.EXTRA_OPEN, "chords:1")
        return Robolectric.buildActivity(OpenFileActivity::class.java, intent).create().get()
    }

    @Test
    fun aFileGoesToTheOneMainActivityAndNothingElseOfTheIntentDoes() {
        val activity = open("content://com.example.files/song.mp3")

        val started = shadowOf(activity).nextStartedActivity
        assertEquals(ComponentName(context, MainActivity::class.java), started.component)
        assertTrue(started.flags and Intent.FLAG_ACTIVITY_NEW_TASK != 0)
        assertNull(started.extras)
        assertTrue(activity.isFinishing)

        val songId = OpenRequests.inThisProcess.take()!!.removePrefix("file:").toLong()
        assertEquals(Uri.parse("content://com.example.files/song.mp3"), OpenedFiles.inThisProcess(context).uriOf(songId))
    }

    @Test
    @Config(sdk = [34])
    fun beforeAndroid15ASongOfThePhonePlaysWithItsDetailsHidden() {
        val files = OpenedFiles.inThisProcess(context)
        fun openAndQueue(uri: String): Long {
            open(uri)
            val songId = OpenRequests.inThisProcess.take()!!.removePrefix("file:").toLong()
            files.onQueueStarts(listOf(songId), openedFileId = songId)
            return songId
        }
        assertTrue(files.hidesDetailsOf(openAndQueue("content://media/external/audio/media/42")))
        assertFalse(files.hidesDetailsOf(openAndQueue("content://com.example.files/song.mp3")))
    }

    @Test
    fun theAppsOwnFilesAndOtherAddressesAreRefused() {
        val own = context.packageName
        for (uri in listOf(
            "file:///data/data/$own/files/a.mp3",
            "file:///sdcard/Music/a.mp3",
            "https://example.com/a.mp3",
            "content://$own.sharedtextfiles/a.mp3",
            "content://0@$own.carartwork/song/1",
            "content:///a.mp3",
        )) {
            assertFalse(uri, OpenFileActivity.mayOpen(Uri.parse(uri), own))
        }
    }
}
