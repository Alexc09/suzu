package dev.musicplayer.music_player.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentCallbacks
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.Bitmap
import android.net.Uri
import android.view.KeyEvent
import androidx.annotation.VisibleForTesting
import androidx.core.content.ContextCompat
import dev.musicplayer.music_player.MainActivity
import dev.musicplayer.music_player.car.CarLibrary
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.extras.ColoursFromApp
import dev.musicplayer.music_player.extras.ExtrasColours
import dev.musicplayer.music_player.extras.ExtrasTap
import dev.musicplayer.music_player.extras.ExtrasThemeMode
import dev.musicplayer.music_player.extras.NowPlayingExtras
import dev.musicplayer.music_player.extras.OpenRequests
import dev.musicplayer.music_player.extras.SongColourStyle
import dev.musicplayer.music_player.language.AppLanguage
import dev.musicplayer.music_player.library.ArtworkLoader
import dev.musicplayer.music_player.playback.CoverVersions
import dev.musicplayer.music_player.playback.PlaybackService
import dev.musicplayer.music_player.playback.SongArtwork
import java.util.EnumMap
import java.util.concurrent.Executors
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.launch

/**
 * The 4×1 widget. Android creates it from the manifest; it draws the last state the playback
 * service pushed ([PlayerWidgetUpdater]). When the service has no song: the one of the saved queue,
 * or "Shuffle all" when there is none.
 */
class SmallPlayerWidget : PlayerWidgetProvider(PlayerWidgetSize.SMALL)

/** The 4×2 widget: also the heart (Like) and the progress bar. */
class LargePlayerWidget : PlayerWidgetProvider(PlayerWidgetSize.LARGE)

abstract class PlayerWidgetProvider(private val size: PlayerWidgetSize) : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, appWidgetIds: IntArray) {
        val pending = goAsync()
        PlayerWidgetUpdater.inThisProcess(context).redraw { pending.finish() }
    }

    // No onReceive override on purpose: the buttons go to [WidgetActionReceiver] (not exported).
}

/**
 * The widgets' Like, Play, Next, Previous and Shuffle all buttons. Declared `android:exported="false"` in the manifest,
 * so only the widget's own PendingIntents reach it; the exported provider handles none of them, and
 * the playback service only with a [WidgetStartToken].
 */
class WidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_LIKE -> onLike(intent.getLongExtra(EXTRA_SONG_ID, 0L))
            ACTION_SHUFFLE_ALL -> startService(context, ACTION_SHUFFLE_ALL)
            ACTION_PLAY -> onPlayerButton(context, ACTION_PLAY, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)
            ACTION_NEXT -> onPlayerButton(context, ACTION_NEXT, KeyEvent.KEYCODE_MEDIA_NEXT)
            ACTION_PREVIOUS -> onPlayerButton(context, ACTION_PREVIOUS, KeyEvent.KEYCODE_MEDIA_PREVIOUS)
        }
    }

    /** [action]: any but [ACTION_LIKE]. */
    private fun startService(context: Context, action: String) {
        val start = Intent(context, PlaybackService::class.java)
            .setAction(action)
            .putExtra(EXTRA_TOKEN, WidgetStartToken.issue())
        ContextCompat.startForegroundService(context, start)
    }

    /**
     * With a queue the service gets [keyCode], like a headset key. When Android ended the app, the
     * widget still shows the last song, but the player is gone. The service then goes on with the
     * saved queue ([action] says from which song), or starts Shuffle all when there is none. With no
     * songs at all, the widget is drawn again, and the next tap opens the app.
     */
    private fun onPlayerButton(context: Context, action: String, keyCode: Int) {
        val widgets = PlayerWidgetUpdater.inThisProcess(context)
        if (widgets.hasSong) {
            ContextCompat.startForegroundService(context, PlayerWidgetIntents.mediaButton(context, keyCode))
            return
        }
        val pending = goAsync()
        widgets.startOrRedraw({ startService(context, action) }, onDone = pending::finish)
    }

    /** The heart: Flutter adds or removes the song, as the heart in Now playing does. */
    private fun onLike(songId: Long) {
        if (songId <= 0) return
        // The app stopped since the widget was drawn: the redraw that follows offers "open the app".
        NowPlayingExtras.inThisProcess.tap(ExtrasTap.Like(songId))
    }

    companion object {
        const val ACTION_LIKE = "dev.musicplayer.music_player.widget.LIKE"
        const val ACTION_SHUFFLE_ALL = "dev.musicplayer.music_player.widget.SHUFFLE_ALL"
        const val ACTION_PLAY = "dev.musicplayer.music_player.widget.PLAY"
        const val ACTION_NEXT = "dev.musicplayer.music_player.widget.NEXT"
        const val ACTION_PREVIOUS = "dev.musicplayer.music_player.widget.PREVIOUS"
        const val EXTRA_SONG_ID = "songId"
        const val EXTRA_TOKEN = "widgetStartToken"
    }
}

/**
 * One-time token the receiver puts on the service intent. [PlaybackService] is exported (the car
 * and media buttons bind to it), so an outside app could send the same action; only an intent
 * with a token this process issued and has not used yet starts music.
 */
object WidgetStartToken {
    private val issued = java.util.concurrent.ConcurrentHashMap.newKeySet<String>()

    fun issue(): String = java.util.UUID.randomUUID().toString().also { issued.add(it) }

    /** True once for each issued token. */
    fun consume(token: String?): Boolean = token != null && issued.remove(token)
}

/** The PendingIntents behind a widget's buttons. */
class PlayerWidgetIntents(private val context: Context) : PlayerWidgetTaps {
    override fun openApp(): PendingIntent =
        PendingIntent.getActivity(context, REQUEST_OPEN, openAppIntent(context), FLAGS)

    /**
     * Pause is Media3's own media-button intent to [PlaybackService] (the same the notification's
     * button sends), so the service handles it like a headset key. Play, next and previous go to
     * [WidgetActionReceiver], which knows whether there is still a queue to play.
     */
    override fun playPause(isPlaying: Boolean): PendingIntent = if (isPlaying) {
        val pauseKey = mediaButton(context, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)
        PendingIntent.getService(context, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, pauseKey, FLAGS)
    } else {
        toReceiver(REQUEST_PLAY, WidgetActionReceiver.ACTION_PLAY)
    }

    override fun previous(): PendingIntent = toReceiver(REQUEST_PREVIOUS, WidgetActionReceiver.ACTION_PREVIOUS)

    override fun next(): PendingIntent = toReceiver(REQUEST_NEXT, WidgetActionReceiver.ACTION_NEXT)

    override fun like(songId: Long): PendingIntent = PendingIntent.getBroadcast(
        context,
        REQUEST_LIKE,
        Intent(context, WidgetActionReceiver::class.java)
            .setAction(WidgetActionReceiver.ACTION_LIKE)
            .putExtra(WidgetActionReceiver.EXTRA_SONG_ID, songId),
        FLAGS or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    /** Shuffle all, as in the car's Library tab: [WidgetActionReceiver] starts the service. */
    override fun shuffleAll(): PendingIntent =
        toReceiver(REQUEST_SHUFFLE_ALL, WidgetActionReceiver.ACTION_SHUFFLE_ALL)

    private fun toReceiver(request: Int, action: String): PendingIntent = PendingIntent.getBroadcast(
        context,
        request,
        Intent(context, WidgetActionReceiver::class.java).setAction(action),
        FLAGS,
    )

    companion object {
        /** Asks the app to open Now playing (the cover or title was tapped). */
        const val EXTRA_OPEN = OpenRequests.EXTRA_OPEN
        const val OPEN_NOW_PLAYING = OpenRequests.NOW_PLAYING

        private const val REQUEST_OPEN = 1
        private const val REQUEST_LIKE = 2
        private const val REQUEST_SHUFFLE_ALL = 3
        private const val REQUEST_PLAY = 4
        private const val REQUEST_NEXT = 5
        private const val REQUEST_PREVIOUS = 6
        private const val FLAGS = PendingIntent.FLAG_IMMUTABLE

        fun openAppIntent(context: Context): Intent = Intent(context, MainActivity::class.java)
            .putExtra(EXTRA_OPEN, OPEN_NOW_PLAYING)

        fun mediaButton(context: Context, keyCode: Int): Intent = Intent(Intent.ACTION_MEDIA_BUTTON)
            .setComponent(ComponentName(context, PlaybackService::class.java))
            .putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
    }
}

/**
 * Redraws every placed widget. The playback service pushes the player's state; Flutter's
 * colours and heart arrive through [NowPlayingExtras]. Covers are loaded off the main thread.
 */
class PlayerWidgetUpdater(
    private val context: Context,
    private val extras: NowPlayingExtras,
    private val colourStore: ExtrasColourStore,
    private val library: () -> CarLibrary,
    /** See [WidgetSavedSong]. */
    private val savedSong: (CarLibrary) -> PlayerSnapshot? = { null },
) {
    private val worker = Executors.newSingleThreadExecutor()
    private val artwork = ArtworkLoader(context)

    @Volatile
    private var player: PlayerSnapshot? = null

    /** The playback service runs and has a song in its queue. */
    val hasSong: Boolean get() = player != null

    /** A service of this process has said what it plays. On the main thread. */
    private var hasPushed = false

    /**
     * The service's player now; null when it has no song. The first word of a process always draws:
     * Android starts the service again by itself after ending the app, and the widgets may still show
     * the Pause button of the process that ended.
     */
    fun push(snapshot: PlayerSnapshot?) {
        if (snapshot == null && player == null && hasPushed) return
        hasPushed = true
        player = snapshot
        redraw()
    }

    fun redraw(onDone: () -> Unit = {}) = onWorker(onDone, ::draw)

    /** [start]s the music if the library has songs; else the widgets are drawn without a song. */
    fun startOrRedraw(start: () -> Unit, onDone: () -> Unit) =
        onWorker(onDone) { if (library().songs.isNotEmpty()) start() else draw() }

    private fun onWorker(onDone: () -> Unit, work: () -> Unit) = worker.execute {
        try {
            work()
        } finally {
            onDone()
        }
    }

    /** What the widgets show now. Blocking. */
    @VisibleForTesting
    fun stateFor(songs: CarLibrary): PlayerWidgetState = PlayerWidgetState.of(
        player ?: savedSong(songs), extras.fromApp, extras.isAppConnected, songs.songs.size, songs.favouriteSongIds,
    )

    private fun draw() {
        val manager = AppWidgetManager.getInstance(context)
        val sizes = PlayerWidgetSize.entries.associateWith { size ->
            manager.getAppWidgetIds(ComponentName(context, providerOf(size)))
        }.filterValues { it.isNotEmpty() }
        if (sizes.isEmpty()) return
        val songs = library()
        val state = stateFor(songs)
        val colours = coloursFor(state)
        val views = PlayerWidgetViews(context, PlayerWidgetIntents(context))
        for ((size, ids) in sizes) {
            val cover = (state as? PlayerWidgetState.Song)?.mediaStoreId?.let { coverOf(it, size) }
            manager.updateAppWidget(ids, views.build(size, state, colours, cover))
        }
    }

    /**
     * The app's colours while they are this song's. For another song, which comes while the app is
     * closed or a moment before the app knows it, the same colours are made here from its cover.
     * Never the ones of the song before. Blocking.
     */
    @VisibleForTesting
    fun coloursFor(state: PlayerWidgetState): WidgetColours {
        val sent = extras.colours ?: colourStore.load()
        val song = state as? PlayerWidgetState.Song
        val (light, dark) = when {
            sent.songId == song?.songId -> sent.light to sent.dark
            song == null || sent.songStyle == SongColourStyle.NONE -> sent.ownLight to sent.ownDark
            else -> SongColours.at(hueOf(song), sent)
        }
        return WidgetColours.of(light, dark, sent.themeMode)
    }

    /** The hue of the last cover asked for, under its song and address. */
    private var lastHue: Pair<Pair<Long, Uri?>, Double?>? = null

    private fun hueOf(song: PlayerWidgetState.Song): Double? {
        val key = song.songId to song.mediaStoreId?.let(SongArtwork::uriOf)
        lastHue?.let { (lastKey, hue) -> if (lastKey == key) return hue }
        val cover = song.mediaStoreId?.let { id -> ArtworkLoader.orNoneIfTooBig { artwork.load(id, SongColours.COVER_PX) } }
        return SongColours.hueOf(song.songId, cover).also { lastHue = key to it }
    }

    /** The last cover drawn in each size, under its address, which changes with the cover. */
    private val lastCovers = EnumMap<PlayerWidgetSize, Pair<Uri, Bitmap?>>(PlayerWidgetSize::class.java)

    private fun coverOf(mediaStoreId: Long, size: PlayerWidgetSize): Bitmap? {
        val address = SongArtwork.uriOf(mediaStoreId)
        lastCovers[size]?.let { (lastAddress, bitmap) -> if (lastAddress == address) return bitmap }
        val px = (size.coverDp * context.resources.displayMetrics.density).toInt()
        return ArtworkLoader.orNoneIfTooBig { artwork.loadBitmap(mediaStoreId, px) }.also { lastCovers[size] = address to it }
    }

    private fun providerOf(size: PlayerWidgetSize): Class<out PlayerWidgetProvider> = when (size) {
        PlayerWidgetSize.SMALL -> SmallPlayerWidget::class.java
        PlayerWidgetSize.LARGE -> LargePlayerWidget::class.java
    }

    companion object {
        @Volatile
        private var shared: PlayerWidgetUpdater? = null

        fun inThisProcess(context: Context): PlayerWidgetUpdater = shared ?: synchronized(this) {
            shared ?: run {
                val app = context.applicationContext
                val extras = NowPlayingExtras.inThisProcess
                val updater = PlayerWidgetUpdater(
                    app,
                    extras,
                    ExtrasColourStore.inThisProcess(app),
                    library = { CarLibraryStore.inThisProcess(app).current() },
                    savedSong = { library -> WidgetSavedSong.read(app, library) },
                )
                // A new heart or new colours from the app: draw again.
                extras.addListener { updater.redraw() }
                // Also while no song plays: they show the last one.
                CoverVersions.inThisProcess.addListener { updater.redraw() }
                // Its title comes from the app's songs then; with a song playing, the service pushes it.
                CarLibraryStore.inThisProcess(app).addListener { if (!updater.hasSong) updater.redraw() }
                app.registerComponentCallbacks(NightListener(app) { updater.redraw() })
                val languages = AppLanguage.inThisProcess(app).changes()
                MainScope().launch { languages.collect { updater.redraw() } }
                shared = updater
                updater
            }
        }
    }
}

/** Calls [onChange] when the phone turns dark or light. */
private class NightListener(context: Context, private val onChange: () -> Unit) : ComponentCallbacks {
    private var isNight = PlayerWidgetViews.isNight(context.resources.configuration)

    override fun onConfigurationChanged(newConfig: Configuration) {
        val isNightNow = PlayerWidgetViews.isNight(newConfig)
        if (isNightNow == isNight) return
        isNight = isNightNow
        onChange()
    }

    @Deprecated("Android no longer calls it")
    override fun onLowMemory() = Unit
}

/**
 * The app's widget colours, kept so the widgets keep them after Flutter stops and after the
 * phone restarts. Before the app has sent any, a neutral fallback.
 */
class ExtrasColourStore(private val prefs: SharedPreferences) {
    fun save(sent: ColoursFromApp) {
        prefs.edit()
            .putString(KEY_LIGHT, encode(sent.light))
            .putString(KEY_DARK, encode(sent.dark))
            .putString(KEY_MODE, sent.themeMode.name)
            .putString(KEY_SONG, sent.songId?.toString())
            .putString(KEY_STYLE, sent.songStyle.name)
            .putString(KEY_OWN_LIGHT, encode(sent.ownLight))
            .putString(KEY_OWN_DARK, encode(sent.ownDark))
            .apply()
    }

    /**
     * An app version before 1.4.0 saved only the first three: its colours then stay for every song,
     * until the app runs once.
     */
    fun load(): ColoursFromApp {
        val light = colours(KEY_LIGHT) ?: FALLBACK_LIGHT
        val dark = colours(KEY_DARK) ?: FALLBACK_DARK
        return ColoursFromApp(
            light = light,
            dark = dark,
            themeMode = ExtrasThemeMode.entries.firstOrNull { it.name == prefs.getString(KEY_MODE, null) }
                ?: ExtrasThemeMode.SYSTEM,
            songId = prefs.getString(KEY_SONG, null)?.toLongOrNull(),
            songStyle = SongColourStyle.entries.firstOrNull { it.name == prefs.getString(KEY_STYLE, null) }
                ?: SongColourStyle.NONE,
            ownLight = colours(KEY_OWN_LIGHT) ?: light,
            ownDark = colours(KEY_OWN_DARK) ?: dark,
        )
    }

    private fun colours(key: String): ExtrasColours? = prefs.getString(key, null)?.let(::decode)

    companion object {
        private const val PREFS = "now_playing_extras"
        private const val KEY_LIGHT = "colours_light"
        private const val KEY_DARK = "colours_dark"
        private const val KEY_MODE = "theme_mode"
        private const val KEY_SONG = "colours_song"
        private const val KEY_STYLE = "song_style"
        private const val KEY_OWN_LIGHT = "own_colours_light"
        private const val KEY_OWN_DARK = "own_colours_dark"

        /** Plain greys with a violet accent, shown only before the app first runs. */
        val FALLBACK_LIGHT = ExtrasColours(
            surfaceContainer = 0xFFF3EDF7.toInt(), onSurface = 0xFF1D1B20.toInt(), onSurfaceVariant = 0xFF49454F.toInt(),
            primary = 0xFF6750A4.toInt(), onPrimary = 0xFFFFFFFF.toInt(), secondaryContainer = 0xFFE8DEF8.toInt(),
            onSecondaryContainer = 0xFF1D192B.toInt(), surfaceContainerHigh = 0xFFECE6F0.toInt(),
        )
        val FALLBACK_DARK = ExtrasColours(
            surfaceContainer = 0xFF211F26.toInt(), onSurface = 0xFFE6E0E9.toInt(), onSurfaceVariant = 0xFFCAC4D0.toInt(),
            primary = 0xFFD0BCFF.toInt(), onPrimary = 0xFF381E72.toInt(), secondaryContainer = 0xFF4A4458.toInt(),
            onSecondaryContainer = 0xFFE8DEF8.toInt(), surfaceContainerHigh = 0xFF2B2930.toInt(),
        )

        fun encode(c: ExtrasColours): String = listOf(
            c.surfaceContainer, c.onSurface, c.onSurfaceVariant, c.primary, c.onPrimary,
            c.secondaryContainer, c.onSecondaryContainer, c.surfaceContainerHigh,
        ).joinToString(",")

        fun decode(text: String): ExtrasColours? {
            val v = text.split(",").mapNotNull { it.toIntOrNull() }
            if (v.size != 8) return null
            return ExtrasColours(v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7])
        }

        @Volatile
        private var shared: ExtrasColourStore? = null

        fun inThisProcess(context: Context): ExtrasColourStore = shared ?: synchronized(this) {
            shared ?: ExtrasColourStore(
                context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE),
            ).also { shared = it }
        }
    }
}
