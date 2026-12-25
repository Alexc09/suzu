package dev.musicplayer.music_player

import android.content.Context
import android.content.Intent
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner

/** The start page is open to every app; Flutter's own start values must not come from another app. */
@RunWith(RobolectricTestRunner::class)
class MainActivityStartTest {
    @Test
    fun `another app can't name a Flutter engine that isn't there`() {
        val intent = Intent(ApplicationProvider.getApplicationContext<Context>(), MainActivity::class.java)
            .putExtra("cached_engine_id", "none")
            .putExtra("cached_engine_group_id", "none")
        val activity = Robolectric.buildActivity(MainActivity::class.java, intent).get()
        assertNull(activity.cachedEngineId)
        assertNull(activity.cachedEngineGroupId)
    }
}
