package dev.musicplayer.music_player.extras

import android.content.Context
import android.util.Log
import dev.musicplayer.music_player.widget.ExtrasColourStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * TEMPORARY: Flutter's side of [NowPlayingExtras] over a MethodChannel, until the Pigeon bridge
 * (pigeons/bridge.dart, owned by the playback work) gets the same calls. Dart:
 * lib/platform/now_playing_extras_service.dart. Calls:
 *  - Dart → Kotlin `setState {songId?, isFavourite, isShuffleOn}`: the song playing now.
 *  - Dart → Kotlin `setColours {light: [8 ARGB], dark: [8 ARGB], themeMode}`: widget colours.
 *  - Kotlin → Dart `likeTapped {songId}` and `shuffleTapped`: a tap on Like or Shuffle.
 */
class NowPlayingExtrasChannel(
    messenger: BinaryMessenger,
    private val extras: NowPlayingExtras,
    private val colourStore: ExtrasColourStore,
) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, CHANNEL)

    init {
        channel.setMethodCallHandler(this)
        extras.connect(::send)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "setState" -> {
                    extras.update(
                        ExtrasFromApp(
                            songId = call.argument<Number>("songId")?.toLong(),
                            isFavourite = call.argument<Boolean>("isFavourite") == true,
                            isShuffleOn = call.argument<Boolean>("isShuffleOn") == true,
                        ),
                    )
                    result.success(null)
                }
                "setColours" -> {
                    val light = coloursOf(requireNotNull(call.argument<List<Number>>("light")))
                    val dark = coloursOf(requireNotNull(call.argument<List<Number>>("dark")))
                    val mode = ExtrasThemeMode.valueOf(requireNotNull(call.argument<String>("themeMode")))
                    colourStore.save(light, dark, mode)
                    extras.updateColours(light, dark, mode)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: IllegalArgumentException) {
            result.error("bad-argument", e.message, null)
        }
    }

    fun release() {
        channel.setMethodCallHandler(null)
        extras.disconnect()
    }

    private fun send(tap: ExtrasTap) {
        val (method, arguments) = when (tap) {
            is ExtrasTap.Like -> "likeTapped" to mapOf("songId" to tap.songId)
            ExtrasTap.Shuffle -> "shuffleTapped" to null
        }
        // Taps come from the session (main thread) or a widget broadcast (main thread).
        channel.invokeMethod(method, arguments, object : MethodChannel.Result {
            override fun success(result: Any?) = Unit
            override fun error(code: String, message: String?, details: Any?) {
                Log.w(TAG, "$method failed in Flutter: $code $message")
            }
            override fun notImplemented() {
                Log.w(TAG, "$method has no Dart handler yet")
            }
        })
    }

    companion object {
        const val CHANNEL = "dev.musicplayer.music_player/now_playing_extras"
        private const val TAG = "NowPlayingExtras"

        fun coloursOf(values: List<Number>): ExtrasColours {
            require(values.size == 8) { "Expected 8 colours, got ${values.size}" }
            val v = values.map { it.toLong().toInt() }
            return ExtrasColours(v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7])
        }

        fun create(context: Context, messenger: BinaryMessenger) = NowPlayingExtrasChannel(
            messenger,
            NowPlayingExtras.inThisProcess,
            ExtrasColourStore.inThisProcess(context),
        )
    }
}
