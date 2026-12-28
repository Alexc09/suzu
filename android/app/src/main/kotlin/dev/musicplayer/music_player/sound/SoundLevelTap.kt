package dev.musicplayer.music_player.sound

import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit

/**
 * The levels of the sound that is heard now, [SoundLevelsConfig.VALUES_PER_SECOND] times a second,
 * for one watcher. [LevelTappingOutput] hands it the sound that goes to the AudioTrack. The playback
 * thread only adds the samples up; the FFT runs on a thread that lives as long as somebody watches.
 */
class SoundLevelTap(private val nanoTime: () -> Long = System::nanoTime) {
    private val lock = Any()

    /** What plays now; null between two outputs. */
    @Volatile
    private var played: PlayedSound? = null
    private var watcher: ((DoubleArray) -> Unit)? = null // under lock
    private var worker: ScheduledExecutorService? = null // under lock

    // The worker's.
    private val window = DoubleArray(BandLevels.WINDOW_SIZE)
    private var bands: BandLevels? = null

    /** [onLevels] is called on another thread, and only while music is heard. It replaces the last watcher. */
    fun watch(onLevels: (DoubleArray) -> Unit) = synchronized(lock) {
        worker?.shutdownNow()
        watcher = onLevels
        played?.setWatched(true)
        val periodMs = MILLIS_PER_SECOND / SoundLevelsConfig.VALUES_PER_SECOND
        worker = Executors.newSingleThreadScheduledExecutor().also {
            it.scheduleAtFixedRate({ levelsNow()?.let(onLevels) }, periodMs, periodMs, TimeUnit.MILLISECONDS)
        }
    }

    /** Does nothing when somebody else watches by now. */
    fun unwatch(onLevels: (DoubleArray) -> Unit) = synchronized(lock) {
        if (watcher !== onLevels) return@synchronized
        watcher = null
        worker?.shutdownNow()
        worker = null
        played?.setWatched(false)
    }

    /** A new output begins. */
    fun open(sampleRateHz: Int, channelCount: Int): PlayedSound = synchronized(lock) {
        PlayedSound(sampleRateHz, channelCount, nanoTime).also {
            it.setWatched(watcher != null)
            played = it
        }
    }

    fun close(sound: PlayedSound) = synchronized(lock) {
        sound.setWatched(false)
        if (played === sound) played = null
    }

    /** Null while nothing is heard. The worker's, or a test's. */
    internal fun levelsNow(): DoubleArray? {
        val sound = played ?: return null
        synchronized(window) {
            if (!sound.readHeard(window, SoundLevelsConfig.DELIVERY_MS)) return null
            val bands = bands?.takeIf { it.sampleRateHz == sound.keptRateHz }
                ?: BandLevels(sound.keptRateHz).also { bands = it }
            return bands.of(window, sound.volume)
        }
    }

    private companion object {
        const val MILLIS_PER_SECOND = 1000L
    }
}
