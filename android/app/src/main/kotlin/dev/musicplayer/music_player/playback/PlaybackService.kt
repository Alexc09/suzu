package dev.musicplayer.music_player.playback

import android.app.PendingIntent
import android.content.Intent
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaLibraryService
import androidx.media3.session.MediaSession
import dev.musicplayer.music_player.MainActivity

/**
 * Owns the queue and the player. Media3 runs it as a foreground service of type mediaPlayback
 * while playing, and shows the media notification, lock-screen and headset controls.
 * Playback keeps going when the Flutter screen is closed.
 */
class PlaybackService : MediaLibraryService() {
    private var session: MediaLibrarySession? = null
    private var bluetoothGuard: BluetoothResumeGuard? = null

    override fun onCreate() {
        super.onCreate()
        val player = ExoPlayer.Builder(this)
            .setAudioAttributes(musicAttributes(), /* handleAudioFocus= */ true)
            .setHandleAudioBecomingNoisy(true)
            .setWakeMode(C.WAKE_MODE_LOCAL)
            .build()
        val guard = BluetoothResumeGuard(
            getSystemService(AudioManager::class.java),
            SystemClock::elapsedRealtime,
            Handler(Looper.getMainLooper()),
        )
        guard.start()
        bluetoothGuard = guard
        val callback = PlaybackSessionCallback(guard, KnownSongs.inThisProcess::mediaStoreIdOf)
        session = MediaLibrarySession.Builder(this, player, callback)
            .setSessionActivity(openAppIntent())
            .build()
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaLibrarySession? =
        session

    override fun onDestroy() {
        bluetoothGuard?.stop()
        bluetoothGuard = null
        session?.run {
            player.release()
            release()
        }
        session = null
        super.onDestroy()
    }

    private fun musicAttributes(): AudioAttributes =
        AudioAttributes.Builder()
            .setUsage(C.USAGE_MEDIA)
            .setContentType(C.AUDIO_CONTENT_TYPE_MUSIC)
            .build()

    private fun openAppIntent(): PendingIntent =
        PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
}
