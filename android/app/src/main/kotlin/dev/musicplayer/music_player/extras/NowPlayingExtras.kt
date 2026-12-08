package dev.musicplayer.music_player.extras

import java.util.concurrent.CopyOnWriteArraySet

/** The app's colours for Android's own surfaces (home-screen widgets), as ARGB ints. */
data class ExtrasColours(
    /** Widget background: the app's surfaceContainer (design `--sc`). */
    val surfaceContainer: Int,
    /** Titles and icon buttons: onSurface (`--on`). */
    val onSurface: Int,
    /** Artist line: onSurfaceVariant (`--muted`). */
    val onSurfaceVariant: Int,
    /** Play button and progress: primary (`--primary`). */
    val primary: Int,
    val onPrimary: Int,
    /** The "no cover" tile: secondaryContainer (`--sec`). */
    val secondaryContainer: Int,
    val onSecondaryContainer: Int,
    /** Progress track: surfaceContainerHigh (`--sch`). */
    val surfaceContainerHigh: Int,
)

/** Which colours Android's surfaces use: the app's Settings › Look › Theme. */
enum class ExtrasThemeMode { SYSTEM, LIGHT, DARK }

/** The shuffle that is on: none, plain, or each next song similar to the last (the app's ShuffleKind). */
enum class ShuffleState { OFF, RANDOM, SIMILARITY }

/** What only the app knows about the song playing now, sent by Flutter while it runs. */
data class ExtrasFromApp(
    /** The song these flags are for (our song id); null with nothing playing. */
    val songId: Long?,
    /** The song is in Favourites (the heart in Now playing). */
    val isFavourite: Boolean,
    val shuffle: ShuffleState,
    /** What a tap on Shuffle turns on; the app leaves out Shuffle by similarity when it can't run. */
    val shuffleAfterTap: ShuffleState,
)

/** A tap on a button that only the app can carry out (Like and Shuffle). */
sealed interface ExtrasTap {
    /** The heart: add [songId] to Favourites, or take it out. */
    data class Like(val songId: Long) : ExtrasTap

    /** On to [ExtrasFromApp.shuffleAfterTap] for the songs playing now, by the app's own shuffle rules. */
    data object Shuffle : ExtrasTap
}

/**
 * The meeting point between Flutter and the parts Android draws (the media notification, the
 * lock screen and the home-screen widgets). Like and Shuffle change the app's own data
 * (Favourites in its database; shuffle reorders the queue by USER_PREFERENCES.md › Shuffle), so
 * a tap is handed to Flutter, which carries it out by the app's rules and sends the new
 * [ExtrasFromApp] back. While Flutter is not running there is nobody to carry a tap out:
 * [isAppConnected] is false and the buttons are left out.
 *
 * Thread-safe; listeners are called on the thread that made the change.
 */
class NowPlayingExtras {
    private val listeners = CopyOnWriteArraySet<() -> Unit>()

    @Volatile
    private var tapHandler: ((ExtrasTap) -> Unit)? = null

    @Volatile
    var fromApp: ExtrasFromApp? = null
        private set

    @Volatile
    var colours: Pair<ExtrasColours, ExtrasColours>? = null
        private set

    @Volatile
    var themeMode: ExtrasThemeMode = ExtrasThemeMode.SYSTEM
        private set

    val isAppConnected: Boolean get() = tapHandler != null && fromApp != null

    fun addListener(listener: () -> Unit) {
        listeners.add(listener)
    }

    fun removeListener(listener: () -> Unit) {
        listeners.remove(listener)
    }

    /** Flutter started listening for taps. */
    fun connect(handler: (ExtrasTap) -> Unit) {
        tapHandler = handler
        changed()
    }

    /** Flutter stopped (the app's screen closed): Like and Shuffle can't be carried out now. */
    fun disconnect() {
        tapHandler = null
        fromApp = null
        changed()
    }

    fun update(state: ExtrasFromApp) {
        if (state == fromApp) return
        fromApp = state
        changed()
    }

    /** The app's light and dark colours and its theme setting. They stay after Flutter stops. */
    fun updateColours(light: ExtrasColours, dark: ExtrasColours, mode: ExtrasThemeMode) {
        if (colours == light to dark && themeMode == mode) return
        colours = light to dark
        themeMode = mode
        changed()
    }

    /** Hands [tap] to Flutter. False when Flutter is not running, so nothing happened. */
    fun tap(tap: ExtrasTap): Boolean {
        val handler = tapHandler ?: return false
        handler(tap)
        return true
    }

    private fun changed() = listeners.forEach { it() }

    companion object {
        /** One per process: the Flutter bridge writes it, the playback service and widgets read it. */
        val inThisProcess = NowPlayingExtras()
    }
}
