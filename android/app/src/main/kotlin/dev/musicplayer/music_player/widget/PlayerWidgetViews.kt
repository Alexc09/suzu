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
    fun songCount(count: Int): String
}

class ResourcePlayerWidgetWords(context: Context) : PlayerWidgetWords {
    private val resources = context.applicationContext.resources
    override val play: String get() = resources.getString(R.string.widget_play)
    override val pause: String get() = resources.getString(R.string.widget_pause)
    override val shuffleAll: String get() = resources.getString(R.string.widget_shuffle_all)
    override val addToFavourites: String get() = resources.getString(R.string.extras_add_to_favourites)
    override val removeFromFavourites: String get() = resources.getString(R.string.extras_remove_from_favourites)
    override fun songCount(count: Int): String = resources.getQuantityString(R.plurals.widget_song_count, count, count)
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

/** Builds a widget's RemoteViews from its [PlayerWidgetContent]. */
class PlayerWidgetViews(
    private val context: Context,
    private val taps: PlayerWidgetTaps,
    private val words: PlayerWidgetWords = ResourcePlayerWidgetWords(context),
) {
    fun build(
        size: PlayerWidgetSize,
        state: PlayerWidgetState,
        colours: ExtrasColours,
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
        if (content.showsNext) views.setOnClickPendingIntent(R.id.widget_next, intentOf(WidgetTap.Next))
        if (size == PlayerWidgetSize.LARGE) {
            views.setOnClickPendingIntent(R.id.widget_open_text, intentOf(content.openTap))
            val controls = visibleIf(content.showsSongControls)
            listOf(R.id.widget_progress, R.id.widget_like, R.id.widget_previous, R.id.widget_space_3)
                .forEach { views.setViewVisibility(it, controls) }
            views.setViewVisibility(R.id.widget_next, visibleIf(content.showsNext))
            if (content.showsSongControls) {
                views.setProgressBar(R.id.widget_progress, PlayerWidgetState.PROGRESS_MAX, content.progress, false)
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
    private fun paint(views: RemoteViews, size: PlayerWidgetSize, colours: ExtrasColours) {
        views.setInt(R.id.widget_background, "setColorFilter", colours.surfaceContainer)
        views.setTextColor(R.id.widget_title, colours.onSurface)
        views.setTextColor(R.id.widget_artist, colours.onSurfaceVariant)
        views.setInt(R.id.widget_cover_tile, "setColorFilter", colours.secondaryContainer)
        views.setInt(R.id.widget_cover_icon, "setColorFilter", colours.onSecondaryContainer)
        views.setInt(R.id.widget_play_background, "setColorFilter", colours.primary)
        views.setInt(R.id.widget_play_icon, "setColorFilter", colours.onPrimary)
        views.setInt(R.id.widget_next, "setColorFilter", colours.onSurface)
        if (size == PlayerWidgetSize.LARGE) {
            views.setInt(R.id.widget_previous, "setColorFilter", colours.onSurface)
            views.setInt(R.id.widget_like, "setColorFilter", colours.onSurface)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                views.setColorStateList(R.id.widget_progress, "setProgressTintList", ColorStateList.valueOf(colours.primary))
                views.setColorStateList(
                    R.id.widget_progress,
                    "setProgressBackgroundTintList",
                    ColorStateList.valueOf(colours.surfaceContainerHigh),
                )
            }
        }
    }

    private fun dpToPx(dp: Int): Int = (dp * context.resources.displayMetrics.density).toInt()

    companion object {
        /** The colours for the home screen now: the app's theme setting, else the phone's dark mode. */
        fun coloursFor(
            context: Context,
            colours: Pair<ExtrasColours, ExtrasColours>,
            mode: ExtrasThemeMode,
        ): ExtrasColours = if (isDark(context, mode)) colours.second else colours.first

        fun isDark(context: Context, mode: ExtrasThemeMode): Boolean = when (mode) {
            ExtrasThemeMode.LIGHT -> false
            ExtrasThemeMode.DARK -> true
            ExtrasThemeMode.SYSTEM ->
                context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        }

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
