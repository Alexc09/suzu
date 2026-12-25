package dev.musicplayer.music_player.widget

import android.app.PendingIntent
import android.content.Context
import android.content.res.ColorStateList
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import androidx.annotation.DrawableRes
import androidx.annotation.LayoutRes
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.extras.ExtrasColours
import dev.musicplayer.music_player.extras.ExtrasThemeMode
import dev.musicplayer.music_player.language.AppLanguage
import dev.musicplayer.music_player.language.AppWords

/** The two widget sizes (design tonal-android-extras.html › ax-widgets). */
enum class PlayerWidgetSize(@param:LayoutRes val layout: Int, val coverDp: Int, val coverRadiusDp: Int) {
    /** 4×1: cover 56, radius 14; Play or Pause and Next. */
    SMALL(R.layout.widget_player_small, coverDp = 56, coverRadiusDp = 14),

    /** 4×2: cover 104, radius 18; progress, Like, Previous, Play or Pause, Next. */
    LARGE(R.layout.widget_player_large, coverDp = 104, coverRadiusDp = 18),
}

/** What a tap on each part of a widget does, as PendingIntents ([PlayerWidgetIntents]). */
interface PlayerWidgetTaps {
    fun openApp(): PendingIntent
    fun playPause(isPlaying: Boolean): PendingIntent
    fun previous(): PendingIntent
    fun next(): PendingIntent
    fun like(songId: Long): PendingIntent
    fun shuffleAll(): PendingIntent
}

/** The words a widget shows (res/values/strings.xml). */
interface PlayerWidgetWords {
    val play: String
    val pause: String
    val shuffleAll: String
    val addToFavourites: String
    val removeFromFavourites: String
    val previous: String
    val next: String
    fun songCount(count: Int): String
}

class ResourcePlayerWidgetWords(private val words: AppWords) : PlayerWidgetWords {
    override val play: String get() = words.text(R.string.widget_play)
    override val pause: String get() = words.text(R.string.widget_pause)
    override val shuffleAll: String get() = words.text(R.string.widget_shuffle_all)
    override val addToFavourites: String get() = words.text(R.string.extras_add_to_favourites)
    override val removeFromFavourites: String get() = words.text(R.string.extras_remove_from_favourites)
    override val previous: String get() = words.text(R.string.widget_previous)
    override val next: String get() = words.text(R.string.widget_next)
    override fun songCount(count: Int): String = words.plural(R.plurals.widget_song_count, count, count)
}

/** Where a tap on part of a widget goes. */
sealed interface WidgetTap {
    data object OpenApp : WidgetTap
    data class PlayPause(val isPlaying: Boolean) : WidgetTap
    data object Previous : WidgetTap
    data object Next : WidgetTap
    data class Like(val songId: Long) : WidgetTap
    data object ShuffleAll : WidgetTap
}

/** Everything one widget shows and does, worked out without Android views (testable). */
data class PlayerWidgetContent(
    val title: String,
    val subtitle: String,
    /** The song's cover; false shows the tile with [tileIcon] (no cover, or Shuffle all). */
    val showsCover: Boolean,
    @param:DrawableRes val tileIcon: Int,
    @param:DrawableRes val playIcon: Int,
    val playLabel: String,
    val playTap: WidgetTap,
    /** The cover and the title. */
    val openTap: WidgetTap,
    val showsNext: Boolean,
    /** 4×2 only: the progress bar, Like and Previous. */
    val showsSongControls: Boolean,
    val progress: Int,
    @param:DrawableRes val likeIcon: Int,
    val likeLabel: String,
    val likeTap: WidgetTap,
) {
    companion object {
        fun of(size: PlayerWidgetSize, state: PlayerWidgetState, hasCover: Boolean, words: PlayerWidgetWords): PlayerWidgetContent =
            when (state) {
                is PlayerWidgetState.Song -> PlayerWidgetContent(
                    title = state.title,
                    subtitle = state.artist,
                    // A song with no cover shows the app's default cover (design › Look).
                    showsCover = hasCover,
                    tileIcon = R.drawable.widget_ic_music_note,
                    playIcon = if (state.isPlaying) R.drawable.widget_ic_pause else R.drawable.widget_ic_play,
                    playLabel = if (state.isPlaying) words.pause else words.play,
                    playTap = WidgetTap.PlayPause(state.isPlaying),
                    openTap = WidgetTap.OpenApp,
                    showsNext = true,
                    showsSongControls = size == PlayerWidgetSize.LARGE,
                    progress = state.progress,
                    likeIcon = if (state.isFavourite) R.drawable.widget_ic_favourite_filled else R.drawable.widget_ic_favourite,
                    likeLabel = if (state.isFavourite) words.removeFromFavourites else words.addToFavourites,
                    // While the app is not running nobody can change Favourites: the heart opens the app.
                    likeTap = if (state.canLike) WidgetTap.Like(state.songId) else WidgetTap.OpenApp,
                )
                // Before the first song: "Shuffle all · N songs"; the play button starts it. With
                // no songs yet (the app has not scanned), a tap opens the app instead.
                is PlayerWidgetState.NothingPlayed -> {
                    val start = if (state.songCount > 0) WidgetTap.ShuffleAll else WidgetTap.OpenApp
                    PlayerWidgetContent(
                        title = words.shuffleAll,
                        subtitle = words.songCount(state.songCount),
                        showsCover = false,
                        tileIcon = R.drawable.widget_ic_shuffle,
                        playIcon = R.drawable.widget_ic_play,
                        playLabel = words.shuffleAll,
                        playTap = start,
                        openTap = start,
                        showsNext = false,
                        showsSongControls = false,
                        progress = 0,
                        likeIcon = R.drawable.widget_ic_favourite,
                        likeLabel = words.addToFavourites,
                        likeTap = WidgetTap.OpenApp,
                    )
                }
            }
    }
}

/** What a widget is painted with while the phone is light ([day]) and dark ([night]). */
data class WidgetColours(val day: ExtrasColours, val night: ExtrasColours) {
    companion object {
        /** The app's [light] and [dark] colours under its theme setting: only one follows the phone. */
        fun of(light: ExtrasColours, dark: ExtrasColours, mode: ExtrasThemeMode): WidgetColours = when (mode) {
            ExtrasThemeMode.LIGHT -> WidgetColours(light, light)
            ExtrasThemeMode.DARK -> WidgetColours(dark, dark)
            ExtrasThemeMode.SYSTEM -> WidgetColours(light, dark)
        }
    }
}

/** Builds a widget's RemoteViews from its [PlayerWidgetContent]. */
class PlayerWidgetViews(
    private val context: Context,
    private val taps: PlayerWidgetTaps,
    private val words: PlayerWidgetWords = ResourcePlayerWidgetWords(AppLanguage.inThisProcess(context)),
) {
    fun build(
        size: PlayerWidgetSize,
        state: PlayerWidgetState,
        colours: WidgetColours,
        cover: Bitmap?,
    ): RemoteViews {
        val content = PlayerWidgetContent.of(size, state, hasCover = cover != null, words)
        val views = RemoteViews(context.packageName, size.layout)
        paint(views, size, colours)
        views.setTextViewText(R.id.widget_title, content.title)
        views.setTextViewText(R.id.widget_artist, content.subtitle)
        if (cover != null && content.showsCover) {
            views.setImageViewBitmap(R.id.widget_cover, roundedCorners(cover, dpToPx(size.coverDp), dpToPx(size.coverRadiusDp)))
        }
        views.setViewVisibility(R.id.widget_cover, visibleIf(content.showsCover))
        views.setImageViewResource(R.id.widget_cover_icon, content.tileIcon)
        views.setImageViewResource(R.id.widget_play_icon, content.playIcon)
        views.setContentDescription(R.id.widget_play, content.playLabel)
        views.setOnClickPendingIntent(R.id.widget_play, intentOf(content.playTap))
        views.setOnClickPendingIntent(R.id.widget_open, intentOf(content.openTap))
        views.setViewVisibility(R.id.widget_next, visibleIf(content.showsNext))
        // The home screen reads the layout's own words in the phone's language.
        views.setContentDescription(R.id.widget_next, words.next)
        if (content.showsNext) views.setOnClickPendingIntent(R.id.widget_next, intentOf(WidgetTap.Next))
        if (size == PlayerWidgetSize.LARGE) {
            views.setOnClickPendingIntent(R.id.widget_open_text, intentOf(content.openTap))
            val controls = visibleIf(content.showsSongControls)
            listOf(R.id.widget_progress, R.id.widget_like, R.id.widget_previous, R.id.widget_space_3)
                .forEach { views.setViewVisibility(it, controls) }
            views.setViewVisibility(R.id.widget_next, visibleIf(content.showsNext))
            if (content.showsSongControls) {
                views.setProgressBar(R.id.widget_progress, PlayerWidgetState.PROGRESS_MAX, content.progress, false)
                views.setContentDescription(R.id.widget_previous, words.previous)
                views.setImageViewResource(R.id.widget_like, content.likeIcon)
                views.setContentDescription(R.id.widget_like, content.likeLabel)
                views.setOnClickPendingIntent(R.id.widget_like, intentOf(content.likeTap))
                views.setOnClickPendingIntent(R.id.widget_previous, intentOf(WidgetTap.Previous))
            }
            // Before the first song only the play button shows, at the end of the row.
        }
        return views
    }

    private fun intentOf(tap: WidgetTap): PendingIntent = when (tap) {
        WidgetTap.OpenApp -> taps.openApp()
        is WidgetTap.PlayPause -> taps.playPause(tap.isPlaying)
        WidgetTap.Previous -> taps.previous()
        WidgetTap.Next -> taps.next()
        is WidgetTap.Like -> taps.like(tap.songId)
        WidgetTap.ShuffleAll -> taps.shuffleAll()
    }

    private fun visibleIf(isShown: Boolean) = if (isShown) View.VISIBLE else View.GONE

    /** The app's colours: card `--sc`, text `--on` / `--muted`, play `--primary`, tile `--sec`. */
    private fun paint(views: RemoteViews, size: PlayerWidgetSize, colours: WidgetColours) {
        tint(views, R.id.widget_background, colours) { it.surfaceContainer }
        colour(views, R.id.widget_title, "setTextColor", colours) { it.onSurface }
        colour(views, R.id.widget_artist, "setTextColor", colours) { it.onSurfaceVariant }
        tint(views, R.id.widget_cover_tile, colours) { it.secondaryContainer }
        tint(views, R.id.widget_cover_icon, colours) { it.onSecondaryContainer }
        tint(views, R.id.widget_play_background, colours) { it.primary }
        tint(views, R.id.widget_play_icon, colours) { it.onPrimary }
        tint(views, R.id.widget_next, colours) { it.onSurface }
        if (size == PlayerWidgetSize.LARGE) {
            tint(views, R.id.widget_previous, colours) { it.onSurface }
            tint(views, R.id.widget_like, colours) { it.onSurface }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                fun bar(method: String, of: (ExtrasColours) -> Int) = views.setColorStateList(
                    R.id.widget_progress,
                    method,
                    ColorStateList.valueOf(of(colours.day)),
                    ColorStateList.valueOf(of(colours.night)),
                )
                bar("setProgressTintList") { it.primary }
                bar("setProgressBackgroundTintList") { it.surfaceContainerHigh }
            }
        }
    }

    private fun tint(views: RemoteViews, id: Int, colours: WidgetColours, of: (ExtrasColours) -> Int) =
        colour(views, id, "setColorFilter", colours, of)

    /**
     * From Android 12 the widget holds both colours, and the home screen takes the one that fits, also
     * while the app is closed. Before, it holds the one for now ([PlayerWidgetUpdater] draws again).
     */
    private fun colour(views: RemoteViews, id: Int, method: String, colours: WidgetColours, of: (ExtrasColours) -> Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            views.setColorInt(id, method, of(colours.day), of(colours.night))
        } else {
            views.setInt(id, method, of(if (isNight(context.resources.configuration)) colours.night else colours.day))
        }
    }

    private fun dpToPx(dp: Int): Int = (dp * context.resources.displayMetrics.density).toInt()

    companion object {
        fun isNight(configuration: Configuration): Boolean =
            configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES

        /** [source] cropped to a [sizePx] square with [radiusPx] corners (RemoteViews can't clip). */
        fun roundedCorners(source: Bitmap, sizePx: Int, radiusPx: Int): Bitmap {
            val output = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
            val shader = BitmapShader(source, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP)
            val scale = maxOf(sizePx.toFloat() / source.width, sizePx.toFloat() / source.height)
            val matrix = android.graphics.Matrix().apply {
                setScale(scale, scale)
                postTranslate((sizePx - source.width * scale) / 2f, (sizePx - source.height * scale) / 2f)
            }
            shader.setLocalMatrix(matrix)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.shader = shader }
            Canvas(output).drawRoundRect(RectF(0f, 0f, sizePx.toFloat(), sizePx.toFloat()), radiusPx.toFloat(), radiusPx.toFloat(), paint)
            return output
        }
    }
}
