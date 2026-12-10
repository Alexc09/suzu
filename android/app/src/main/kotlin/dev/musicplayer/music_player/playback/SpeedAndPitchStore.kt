package dev.musicplayer.music_player.playback

import android.content.Context
import android.content.SharedPreferences
import androidx.media3.common.PlaybackParameters

/**
 * Kotlin's copy of the last speed and pitch Flutter sent. Flutter owns the value (and backs it
 * up); this copy exists because the playback service can start without Flutter (the car, the
 * widgets' Shuffle all), and the sound effects it plays then are Kotlin's own: "Slowed + reverb"
 * must not come out as reverb at normal speed.
 */
class SpeedAndPitchStore(private val preferences: SharedPreferences) {
    fun save(speed: Double, pitchSemitones: Double) {
        preferences.edit()
            .putFloat(KEY_SPEED, speed.toFloat())
            .putFloat(KEY_PITCH, pitchSemitones.toFloat())
            .remove(KEY_WHOLE_PITCH)
            .apply()
    }

    /** Normal speed and pitch until Flutter first sends a value, or if the saved speed is unusable. */
    fun parameters(): PlaybackParameters {
        val speed = preferences.getFloat(KEY_SPEED, 1f).toDouble()
        // Before record pitches, whole semitones were kept under their own key.
        val pitch = if (preferences.contains(KEY_PITCH)) {
            preferences.getFloat(KEY_PITCH, 0f).toDouble()
        } else {
            preferences.getLong(KEY_WHOLE_PITCH, 0).toDouble()
        }
        if (!speed.isFinite() || speed <= 0.0) return PlaybackParameters.DEFAULT
        return SpeedAndPitch.toPlaybackParameters(speed, pitch)
    }

    companion object {
        private const val PREFERENCES_NAME = "speed_and_pitch"
        private const val KEY_SPEED = "speed"
        private const val KEY_PITCH = "pitch"
        private const val KEY_WHOLE_PITCH = "pitch_semitones"

        @Volatile
        private var instance: SpeedAndPitchStore? = null

        /** One store per process, shared by the Flutter bridge and the playback service. */
        fun inThisProcess(context: Context): SpeedAndPitchStore =
            instance ?: synchronized(this) {
                instance ?: SpeedAndPitchStore(
                    context.applicationContext.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE),
                ).also { instance = it }
            }
    }
}
