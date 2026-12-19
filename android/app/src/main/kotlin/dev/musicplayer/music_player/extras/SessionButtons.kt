package dev.musicplayer.music_player.extras

import android.content.Context
import android.os.Bundle
import androidx.annotation.OptIn
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.CommandButton
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSession.ConnectionResult
import androidx.media3.session.SessionCommand
import androidx.media3.session.SessionCommands
import androidx.media3.session.SessionResult
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.openfile.OpenedFiles

/** The words TalkBack reads for the two buttons (res/values/strings.xml). */
interface SessionButtonWords {
    val addToFavourites: String
    val removeFromFavourites: String
    val turnShuffleOn: String
    val shuffleBySimilarity: String
    val turnShuffleOff: String
}

class ResourceSessionButtonWords(context: Context) : SessionButtonWords {
    private val resources = context.applicationContext.resources
    override val addToFavourites: String get() = resources.getString(R.string.extras_add_to_favourites)
    override val removeFromFavourites: String get() = resources.getString(R.string.extras_remove_from_favourites)
    override val turnShuffleOn: String get() = resources.getString(R.string.extras_turn_shuffle_on)
    override val shuffleBySimilarity: String get() = resources.getString(R.string.extras_shuffle_by_similarity)
    override val turnShuffleOff: String get() = resources.getString(R.string.extras_turn_shuffle_off)
}

/**
 * Like and Shuffle on the media notification and the lock screen (design
 * tonal-android-extras.html › "Notification and lock-screen player"). Android draws Play,
 * Previous and Next in places 1–3; these two fill places 4 and 5, in that order, in the
 * overflow slot. Repeat stays in the app only.
 */
object SessionButtons {
    const val ACTION_LIKE = "dev.musicplayer.music_player.LIKE"
    const val ACTION_SHUFFLE = "dev.musicplayer.music_player.SHUFFLE"

    val LIKE_COMMAND = SessionCommand(ACTION_LIKE, Bundle.EMPTY)
    val SHUFFLE_COMMAND = SessionCommand(ACTION_SHUFFLE, Bundle.EMPTY)

    /**
     * The buttons for the song playing now ([currentSongId]). None while the app is not running
     * ([NowPlayingExtras.isAppConnected] false): a tap would have nobody to carry it out.
     */
    fun preferences(extras: NowPlayingExtras, currentSongId: Long?, words: SessionButtonWords): List<CommandButton> {
        val fromApp = extras.fromApp
        if (!extras.isAppConnected || fromApp == null || currentSongId == null) return emptyList()
        // Until Flutter has sent the new song's flags, the heart shows the last known song's.
        val isFavourite = fromApp.isFavourite
        val like = CommandButton.Builder(if (isFavourite) CommandButton.ICON_HEART_FILLED else CommandButton.ICON_HEART_UNFILLED)
            .setSessionCommand(LIKE_COMMAND)
            .setDisplayName(if (isFavourite) words.removeFromFavourites else words.addToFavourites)
            .setSlots(CommandButton.SLOT_OVERFLOW)
            .build()
        val shuffle = shuffleButton(fromApp.shuffle)
            .setSessionCommand(SHUFFLE_COMMAND)
            // Like the heart, the words say what a tap does.
            .setDisplayName(
                when (fromApp.shuffleAfterTap) {
                    ShuffleState.OFF -> words.turnShuffleOff
                    ShuffleState.RANDOM -> words.turnShuffleOn
                    ShuffleState.SIMILARITY -> words.shuffleBySimilarity
                },
            )
            .setSlots(CommandButton.SLOT_OVERFLOW)
            .build()
        // A file opened from another app can't be a Favourite.
        return if (OpenedFiles.isOpenedFile(currentSongId)) listOf(shuffle) else listOf(like, shuffle)
    }

    /** The icon says which shuffle is on. Similarity has the app's own (lib/core/shuffle/shuffle_kind_icon.dart). */
    private fun shuffleButton(shuffle: ShuffleState) = when (shuffle) {
        ShuffleState.OFF -> CommandButton.Builder(CommandButton.ICON_SHUFFLE_OFF)
        ShuffleState.RANDOM -> CommandButton.Builder(CommandButton.ICON_SHUFFLE_ON)
        ShuffleState.SIMILARITY ->
            CommandButton.Builder(CommandButton.ICON_SHUFFLE_STAR).setCustomIconResId(R.drawable.extras_ic_shuffle_similarity)
    }

    /** Lets a trusted controller (the notification, the lock screen, System UI) use the buttons. */
    fun offerTo(result: ConnectionResult.AcceptedResultBuilder) {
        result.setAvailableSessionCommands(withButtons(ConnectionResult.DEFAULT_SESSION_AND_LIBRARY_COMMANDS))
    }

    /** The car keeps its own menu: no Like or Shuffle buttons there (design: car section). */
    fun hideFrom(result: ConnectionResult.AcceptedResultBuilder) {
        result.setMediaButtonPreferences(emptyList())
    }

    /** Controllers that get no Like or Shuffle buttons: the car and untrusted apps. */
    @OptIn(UnstableApi::class) // ControllerInfo.isTrusted, isAutoCompanionController, isAutomotiveController
    fun isHiddenFrom(session: MediaSession, controller: MediaSession.ControllerInfo): Boolean =
        !controller.isTrusted || session.isAutoCompanionController(controller) || session.isAutomotiveController(controller)

    fun withButtons(commands: SessionCommands): SessionCommands =
        commands.buildUpon().add(LIKE_COMMAND).add(SHUFFLE_COMMAND).build()

    /**
     * Carries out a tap on one of the buttons; null when [command] is not one of them.
     * [currentSongId] is the song the heart belongs to.
     */
    fun onCustomCommand(extras: NowPlayingExtras, command: SessionCommand, currentSongId: Long?): SessionResult? {
        val tap = when (command.customAction) {
            ACTION_LIKE -> ExtrasTap.Like(
                currentSongId?.takeUnless(OpenedFiles::isOpenedFile)
                    ?: return SessionResult(SessionResult.RESULT_ERROR_INVALID_STATE),
            )
            ACTION_SHUFFLE -> ExtrasTap.Shuffle
            else -> return null
        }
        return if (extras.tap(tap)) {
            SessionResult(SessionResult.RESULT_SUCCESS)
        } else {
            SessionResult(SessionResult.RESULT_ERROR_INVALID_STATE)
        }
    }
}
