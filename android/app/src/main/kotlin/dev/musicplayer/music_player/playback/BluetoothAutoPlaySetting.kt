package dev.musicplayer.music_player.playback

import android.content.Context
import android.content.SharedPreferences

/**
 * Settings › Car and Bluetooth › "Start playing when Bluetooth connects". Kotlin keeps it,
 * because the playback service needs it when Flutter is not running. Off by default
 * (plans/app-features.md). Per phone: Bluetooth devices belong to this phone.
 */
class BluetoothAutoPlaySetting(private val preferences: SharedPreferences) {
    constructor(context: Context) :
        this(context.applicationContext.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE))

    fun isOn(): Boolean = preferences.getBoolean(KEY, false)

    fun set(isOn: Boolean) {
        preferences.edit().putBoolean(KEY, isOn).apply()
    }

    private companion object {
        const val PREFERENCES_NAME = "car_and_bluetooth"
        const val KEY = "bluetooth_auto_play"
    }
}
