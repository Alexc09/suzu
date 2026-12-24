package dev.musicplayer.music_player.system

import android.content.ComponentCallbacks2
import android.content.Context
import android.content.res.Configuration
import java.util.concurrent.CopyOnWriteArrayList

/**
 * Tells its listeners to give back memory they can do without: the phone is short of it, or the app has gone to the
 * background, where Android ends the largest processes first. Listeners run on the main thread and must not block.
 */
class LowMemory private constructor() : ComponentCallbacks2 {
    private val listeners = CopyOnWriteArrayList<() -> Unit>()

    fun addListener(listener: () -> Unit) {
        listeners.add(listener)
    }

    // Newer Android versions send only UI_HIDDEN and BACKGROUND. UI_HIDDEN comes each time the screen goes away and
    // says nothing about memory.
    @Suppress("DEPRECATION")
    override fun onTrimMemory(level: Int) {
        val isShort = level == ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW ||
            level == ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL ||
            level >= ComponentCallbacks2.TRIM_MEMORY_BACKGROUND
        if (isShort) tellAll()
    }

    @Deprecated("Android calls onTrimMemory instead")
    override fun onLowMemory() = tellAll()

    override fun onConfigurationChanged(newConfig: Configuration) = Unit

    private fun tellAll() = listeners.forEach { it() }

    companion object {
        @Volatile
        private var shared: LowMemory? = null

        fun inThisProcess(context: Context): LowMemory = shared ?: synchronized(this) {
            shared ?: LowMemory().also {
                context.applicationContext.registerComponentCallbacks(it)
                shared = it
            }
        }
    }
}
