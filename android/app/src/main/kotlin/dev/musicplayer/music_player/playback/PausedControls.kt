package dev.musicplayer.music_player.playback

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.IBinder
import android.os.SystemClock
import androidx.media3.common.Player
import androidx.media3.common.Timeline

/**
 * Keeps the notification and lock screen controls of paused music. Two things take them away:
 * - Android hides a media card 10 minutes after the pause, though its notification is still there.
 *   [showAgain] posts it anew before that, every [SHOW_AGAIN_EVERY_MS], by an alarm that does not
 *   wake the phone: one that is due while it sleeps runs when the user wakes it.
 * - Android stops a service that has left the foreground about a minute later, which happens
 *   10 minutes after a pause. [stay] keeps it as long as music is loaded.
 *
 * Both end when the user dismisses the card ([onStoppedByController]), closes the app, or the queue
 * is emptied. Android's own card, unlike Samsung's, tells nobody when it is swiped away (only when
 * it is held and then dismissed), so a swiped one comes back with the next [showAgain]. Runs on the
 * main thread.
 */
class PausedControls(
    private val player: Player,
    private val alarm: ShowAgainAlarm,
    private val stay: ServiceStay,
    private val nowMs: () -> Long,
    private val showAgain: () -> Unit,
) : Player.Listener {
    private var pausedAtMs: Long? = null

    override fun onIsPlayingChanged(isPlaying: Boolean) {
        if (isPlaying) {
            stay.begin()
            pausedAtMs = null
            alarm.cancel()
        } else if (pausedAtMs == null && player.playbackState != Player.STATE_IDLE) {
            pausedAtMs = nowMs()
            alarm.setIn(SHOW_AGAIN_EVERY_MS)
        }
    }

    override fun onTimelineChanged(timeline: Timeline, reason: Int) {
        if (timeline.isEmpty) end()
    }

    fun onStoppedByController() = end()

    /** The user closed the app from the list of recent apps: paused music ends with it, as Media3 does. */
    fun onAppClosed() {
        if (!player.isPlaying) end()
    }

    fun onAlarm() {
        val pausedAt = pausedAtMs ?: return
        if (player.isPlaying || player.playbackState == Player.STATE_IDLE) return
        showAgain()
        if (nowMs() - pausedAt < SHOW_FOR_AT_MOST_MS) alarm.setIn(SHOW_AGAIN_EVERY_MS)
    }

    fun end() {
        pausedAtMs = null
        alarm.cancel()
        stay.end()
    }

    companion object {
        /**
         * Android delivers such an alarm up to three quarters of its time late, so this one comes
         * after 5 to 9 minutes: always before the card is hidden.
         */
        const val SHOW_AGAIN_EVERY_MS = 5 * 60_000L

        /** Music paused yesterday is not pushed back onto the lock screen. */
        const val SHOW_FOR_AT_MOST_MS = 12 * 60 * 60_000L
    }
}

/** The alarm behind [PausedControls]. */
interface ShowAgainAlarm {
    fun setIn(delayMs: Long)

    fun cancel()
}

/** Keeps the playback service existing while nothing else does. */
interface ServiceStay {
    fun begin()

    fun end()
}

/** Not exact and not a wake-up: it costs nothing while the phone sleeps. */
class AndroidShowAgainAlarm(context: Context) : ShowAgainAlarm {
    private val alarms = context.getSystemService(AlarmManager::class.java)
    private val intent = PendingIntent.getBroadcast(
        context,
        0,
        Intent(context, PausedControlsReceiver::class.java),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    override fun setIn(delayMs: Long) =
        alarms.set(AlarmManager.ELAPSED_REALTIME, SystemClock.elapsedRealtime() + delayMs, intent)

    override fun cancel() = alarms.cancel(intent)
}

/** The service bound to itself: Android keeps a bound service, and the paused app may still sleep. */
class SelfBoundService(private val context: Context, private val service: ComponentName) : ServiceStay {
    private var isBound = false
    private val connection = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName, binder: IBinder) = Unit

        override fun onServiceDisconnected(name: ComponentName) = Unit
    }

    override fun begin() {
        if (isBound) return
        isBound = context.bindService(Intent().setComponent(service), connection, Context.BIND_AUTO_CREATE)
    }

    override fun end() {
        if (!isBound) return
        isBound = false
        context.unbindService(connection)
    }
}

/** Passes the alarm to the running service; with none running (Android ended the app) nothing is left to show. */
class PausedControlsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        running?.onAlarm()
    }

    companion object {
        /** The service's, on the main thread; null while it does not run. */
        var running: PausedControls? = null
    }
}
