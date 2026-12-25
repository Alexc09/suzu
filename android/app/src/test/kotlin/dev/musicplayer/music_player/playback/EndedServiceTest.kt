package dev.musicplayer.music_player.playback

import android.app.AlarmManager
import android.app.Application
import android.content.ComponentName
import android.content.Context
import android.content.pm.ProviderInfo
import android.media.AudioManager
import android.os.Binder
import android.os.Looper
import android.provider.MediaStore
import androidx.media3.common.Player
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.car.CarTestKit
import dev.musicplayer.music_player.extras.NowPlayingExtras
import dev.musicplayer.music_player.language.AppLanguage
import dev.musicplayer.music_player.sound.SoundEngine
import java.io.File
import java.time.Duration
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.flow.MutableStateFlow
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ServiceController
import org.robolectric.annotation.Config
import org.robolectric.util.ReflectionHelpers

/**
 * A playback service that Android ends leaves nothing behind: whatever outlives it in the process holds
 * no listener of it, and none of its timers, alarms and threads goes on.
 */
@RunWith(RobolectricTestRunner::class)
@Config(shadows = [OpenFileSizes::class, ClockedAudioTrack::class])
class EndedServiceTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val context = ApplicationProvider.getApplicationContext<Application>()
    private val mainLooper = shadowOf(Looper.getMainLooper())
    private var service: ServiceController<PlaybackService>? = null
    private lateinit var player: Player

    @Before
    fun setUp() {
        forgetStores()
        PlainSongFiles.files.clear()
        for (id in 101L..103L) PlainSongFiles.files[id] = File(temp.root, "$id.m4a").also { it.writeBytes(PlainMp4.silence(300, 8_000)) }
        Robolectric.buildContentProvider(PlainSongFiles::class.java)
            .create(ProviderInfo().apply { authority = MediaStore.AUTHORITY })
        // The service binds to itself while music is loaded.
        shadowOf(context).setComponentNameAndServiceForBindService(ComponentName(context, PlaybackService::class.java), Binder())
    }

    @After
    fun tearDown() {
        endService()
        forgetStores()
    }

    private fun endService() {
        service?.destroy()
        service = null
    }

    private fun forgetStores() {
        ReflectionHelpers.setStaticField(SavedQueueStore::class.java, "shared", null)
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
    }

    private fun waitFor(what: String, condition: () -> Boolean) {
        val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(15)
        while (!condition()) {
            check(System.nanoTime() < endAt) { "Timed out: $what" }
            mainLooper.idleFor(5, TimeUnit.MILLISECONDS)
            Thread.sleep(2)
        }
    }

    private fun startMusic() {
        val started = Robolectric.buildService(PlaybackService::class.java).also { service = it }.create()
        mainLooper.idle()
        player = ReflectionHelpers.getField<MediaSession>(started.get(), "session").player
        player.setMediaItems(CarTestKit.songs.take(3).map { LibrarySongItem.of(AppLanguage.inThisProcess(context), it) })
        player.prepare()
        player.play()
        waitFor("the music") { player.isPlaying }
    }

    /** How many listeners each object that outlives the service holds, and what is linked to it. */
    private fun listeners(): Map<String, Int> = mapOf(
        "widgets and session buttons" to count(NowPlayingExtras.inThisProcess, "listeners"),
        "covers" to count(CoverVersions.inThisProcess, "listeners"),
        "car library" to count(CarLibraryStore.inThisProcess(context), "listeners"),
        "playback settings" to count(PlaybackChoicesStore.inThisProcess(context), "listeners"),
        "sound engine" to count(SoundEngine.inThisProcess(context), "processors"),
        "Bluetooth and headphones" to count(shadowOf(context.getSystemService(AudioManager::class.java)), "audioDeviceCallbacks"),
        "language" to ReflectionHelpers.getField<MutableStateFlow<String>>(AppLanguage.inThisProcess(context), "shown").subscriptionCount.value,
        "saved queue" to linked(SavedQueueRestoreLink.inThisProcess),
        "tag editor" to linked(PlayingFileHoldLink.inThisProcess),
        "sleep timer" to linked(SleepControlsLink.inThisProcess),
        "alarm of paused music" to if (PausedControlsReceiver.running == null) 0 else 1,
    )

    private fun count(holder: Any, field: String): Int = ReflectionHelpers.getField<Collection<*>>(holder, field).size

    private fun linked(link: Any): Int = if (ReflectionHelpers.getField<Any?>(link, "target") == null) 0 else 1

    private fun threads(): Set<Thread> = Thread.getAllStackTraces().keys
        .filter { it.isAlive && (it.name == "PlaybackWatchdog" || it.name.startsWith("ExoPlayer:Playback")) }.toSet()

    /** What the playback code still has waiting on the main thread. */
    private fun ownTimers(): List<String> = buildList {
        Looper.getMainLooper().dump({ line -> if ("callback=${PlaybackService::class.java.packageName}." in line) add(line) }, "")
    }

    private fun alarm() = shadowOf(context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).peekNextScheduledAlarm()

    private fun boundConnections() = shadowOf(context).run { boundServiceConnections - unboundServiceConnections.toSet() }

    @Test
    fun nothingListensToWhatOutlivesTheService() {
        SoundEngine.inThisProcess(context)
        mainLooper.idle()
        val before = listeners()
        startMusic()
        val during = listeners()
        for ((what, number) in before) assertTrue("$what: $number before, ${during[what]} with the service", during.getValue(what) > number)

        endService()
        assertEquals(before, listeners())
    }

    @Test
    fun noTimerOrThreadGoesOnAfterMusicThatPlayed() {
        val threadsBefore = threads()
        startMusic()
        assertTrue("the widgets' progress and others", ownTimers().isNotEmpty())
        assertEquals("the player's and the watchdog's", 2, (threads() - threadsBefore).size)

        assertEnded(threadsBefore)
    }

    @Test
    fun noTimerAlarmOrThreadGoesOnAfterPausedMusic() {
        val threadsBefore = threads()
        startMusic()
        player.pause()
        waitFor("the pause") { !player.isPlaying }
        assertTrue("shows the controls again later", alarm() != null)

        assertEnded(threadsBefore)
    }

    private fun assertEnded(threadsBefore: Set<Thread>) {
        endService()
        waitFor("the end of the threads") { (threads() - threadsBefore).isEmpty() }
        assertEquals(emptyList<String>(), ownTimers())
        // Media3 lets go of its wake locks a second later.
        mainLooper.idleFor(2, TimeUnit.SECONDS)
        assertEquals("nothing waits on the main thread", Duration.ZERO, mainLooper.nextScheduledTaskTime)
        assertNull(alarm())
        assertEquals(emptyList<Any>(), boundConnections())
    }
}
