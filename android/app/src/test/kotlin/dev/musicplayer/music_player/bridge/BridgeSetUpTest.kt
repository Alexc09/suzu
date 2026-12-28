package dev.musicplayer.music_player.bridge

import androidx.test.core.app.ApplicationProvider
import androidx.work.testing.WorkManagerTestInitHelper
import dev.musicplayer.music_player.MainActivity
import dev.musicplayer.music_player.analysis.chords.ChordWork
import dev.musicplayer.music_player.backup.BackgroundBackupGate
import dev.musicplayer.music_player.extras.OpenRequests
import io.flutter.plugin.common.BinaryMessenger
import java.nio.ByteBuffer
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner

/** The bridges between the app's screen and Flutter: all that start are taken down again, in a fixed order. */
@RunWith(RobolectricTestRunner::class)
class BridgeSetUpTest {
    /** Notes which bridge comes and goes, and what was running at that moment. */
    private class Flutter(private val whatRuns: () -> Set<String>) : BinaryMessenger {
        val started = mutableListOf<String>()
        val stopped = mutableListOf<String>()
        val runningAtStart = mutableMapOf<String, Set<String>>()
        val runningAtStop = mutableMapOf<String, Set<String>>()
        private val handlers = mutableMapOf<String, BinaryMessenger.BinaryMessageHandler?>()

        /** Calls a function without arguments, as the Dart side does. */
        fun call(function: String) =
            checkNotNull(handlers["dev.flutter.pigeon.music_player.$function"]).onMessage(null) {}

        override fun send(channel: String, message: ByteBuffer?) = Unit

        override fun send(channel: String, message: ByteBuffer?, callback: BinaryMessenger.BinaryReply?) = Unit

        override fun setMessageHandler(channel: String, handler: BinaryMessenger.BinaryMessageHandler?) {
            handlers[channel] = handler
            // "dev.flutter.pigeon.music_player.LibraryHostApi.scan" has one channel per call.
            val api = channel.split(".").single { it.endsWith("HostApi") }
            val (order, running) = if (handler != null) started to runningAtStart else stopped to runningAtStop
            if (api !in order) {
                order += api
                running[api] = whatRuns()
            }
        }
    }

    // Attached but not created: creating it would start the Flutter engine.
    private val activity = Robolectric.buildActivity(MainActivity::class.java).get()
    private val flutter = Flutter(::whatRuns)

    @Before
    fun startWorkManager() =
        WorkManagerTestInitHelper.initializeTestWorkManager(ApplicationProvider.getApplicationContext())

    @After
    fun closeWorkManager() = WorkManagerTestInitHelper.closeWorkDatabase()

    @Test
    fun everyBridgeThatStartsIsTakenDown() {
        activity.connectBridges(flutter)
        activity.disconnectBridges()
        assertEquals(flutter.started.toSet(), flutter.stopped.toSet())
    }

    @Test
    fun bridgesStartInAFixedOrder() {
        activity.connectBridges(flutter)
        activity.disconnectBridges()
        assertEquals(START_ORDER, flutter.started)
        assertEquals(setOf(PLAYER), flutter.runningAtStart["PickedFileHostApi"])
        assertEquals(setOf(PLAYER, GATE), flutter.runningAtStart["AutomaticBackupHostApi"])
    }

    @Test
    fun bridgesStopInAFixedOrderWithThePlayerLast() {
        activity.connectBridges(flutter)
        // Chords are listened to only once Flutter asks for it.
        flutter.call("ChordHostApi.startEvents")
        activity.disconnectBridges()
        assertEquals(STOP_ORDER, flutter.stopped)
        assertEquals(setOf(PLAYER, GATE, CHORDS), flutter.runningAtStop["AutomaticBackupHostApi"])
        assertEquals(setOf(PLAYER, CHORDS), flutter.runningAtStop["AnalysisHostApi"])
        assertEquals(setOf(PLAYER, CHORDS), flutter.runningAtStop["ChordHostApi"])
        assertEquals(setOf(PLAYER), flutter.runningAtStop["LibraryChordsHostApi"])
        assertEquals(setOf(PLAYER), flutter.runningAtStop["QueueEditHostApi"])
        assertEquals(emptySet<String>(), whatRuns())
    }

    private fun whatRuns(): Set<String> = buildSet {
        if (OpenRequests.inThisProcess.onChanged != null) add(PLAYER)
        if (ChordWork.jobs(activity).listener != null) add(CHORDS)
        val gate = BackgroundBackupGate.inThisProcess
        if (gate.tryStartBackup()) gate.finishBackup() else add(GATE)
    }

    private companion object {
        const val PLAYER = "player"
        const val CHORDS = "chords"
        const val GATE = "no background backup"

        val START_ORDER = listOf(
            "LibraryHostApi",
            "PlayerHostApi",
            "QueueEditHostApi",
            "SleepTimerHostApi",
            "SystemHostApi",
            "BackupFolderHostApi",
            "PickedFileHostApi",
            "AutomaticBackupHostApi",
            "FullBackupHostApi",
            "SongRestoreHostApi",
            "AnalysisHostApi",
            "BatteryHostApi",
            "LyricsHostApi",
            "SoundHostApi",
            "EffectsHostApi",
            "SoundLevelsHostApi",
            "CarHostApi",
            "PlaybackSettingsHostApi",
            "TagEditorHostApi",
            "TrimHostApi",
            "ChordHostApi",
            "LibraryChordsHostApi",
            "SongRescueHostApi",
            "SongZipHostApi",
            "SongFileHostApi",
            "ContrastHostApi",
            "TimeToActHostApi",
            "AppLanguageHostApi",
            "SongTrashHostApi",
        )

        val STOP_ORDER = listOf(
            "LibraryHostApi",
            "PlayerHostApi",
            "SleepTimerHostApi",
            "SystemHostApi",
            "BackupFolderHostApi",
            "PickedFileHostApi",
            "AutomaticBackupHostApi",
            "FullBackupHostApi",
            "SongRestoreHostApi",
            "AnalysisHostApi",
            "BatteryHostApi",
            "LyricsHostApi",
            "SoundHostApi",
            "EffectsHostApi",
            "SoundLevelsHostApi",
            "CarHostApi",
            "PlaybackSettingsHostApi",
            "TagEditorHostApi",
            "SongTrashHostApi",
            "SongRescueHostApi",
            "ChordHostApi",
            "LibraryChordsHostApi",
            "TrimHostApi",
            "SongZipHostApi",
            "SongFileHostApi",
            "ContrastHostApi",
            "TimeToActHostApi",
            "AppLanguageHostApi",
            "QueueEditHostApi",
        )
    }
}
