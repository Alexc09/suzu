package dev.musicplayer.music_player.language

import android.content.ComponentCallbacks
import android.content.Context
import android.content.ContextWrapper
import android.content.SharedPreferences
import android.content.res.Configuration
import android.content.res.Resources
import androidx.annotation.VisibleForTesting
import dev.musicplayer.music_player.BuildConfig
import java.util.Locale
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.dropWhile
import kotlinx.coroutines.launch

/**
 * The language of every text Kotlin shows: the one picked in Settings › App language, else the first of the phone's
 * languages the app has, else English (the rule of `phoneAppLanguage` in lib/features/settings/app_languages.dart).
 * Flutter owns the choice and sends it; this copy is for the notifications, widgets and car, which also run without it.
 *
 * Android's own language per app (LocaleManager) is not used: it came with Android 13, and AppCompat's version for
 * older phones reaches only an AppCompatActivity, not a service, widget or worker.
 */
class AppLanguage(private val app: Context, private val preferences: SharedPreferences) : AppWords {
    private val shown = MutableStateFlow(languageNow())

    /** The texts of one language, kept until another is shown. */
    private class Texts(val language: String, val resources: Resources)

    @Volatile
    private var texts: Texts? = null

    /** "de", "zh", "id": as the ARB files are named. */
    val language: String get() = shown.value

    /** Each new language from this call on. */
    fun changes(): Flow<String> {
        val before = shown.value
        return shown.dropWhile { it == before }
    }

    /** [languageTag] null follows the phone. */
    fun pick(languageTag: String?) {
        if (languageTag != preferences.getString(KEY_PICKED, null)) {
            preferences.edit().putString(KEY_PICKED, languageTag).apply()
        }
        refresh()
    }

    /** The phone's languages may have changed. */
    fun refresh() {
        shown.value = languageNow()
    }

    override fun text(id: Int, vararg values: Any): String =
        if (values.isEmpty()) resources().getString(id) else resources().getString(id, *values)

    override fun plural(id: Int, count: Int, vararg values: Any): String =
        resources().getQuantityString(id, count, *values)

    /** For code that is not the app's own and reads its texts from a context. It follows each change. */
    fun contextFor(base: Context): Context = object : ContextWrapper(base) {
        override fun getResources(): Resources = this@AppLanguage.resources()
    }

    private fun resources(): Resources {
        val language = shown.value
        texts?.let { if (it.language == language) return it.resources }
        // The plain language: Android does not take values-zh for a phone in zh-TW.
        val configuration = Configuration().apply { setLocale(Locale.forLanguageTag(language)) }
        return app.createConfigurationContext(configuration).resources.also { texts = Texts(language, it) }
    }

    private fun languageNow(): String {
        val phone = app.resources.configuration.locales
        return languageOf(preferences.getString(KEY_PICKED, null), List(phone.size(), phone::get))
    }

    companion object {
        private const val PREFERENCES_NAME = "app_language"
        private const val KEY_PICKED = "picked"

        /** One for each values folder with texts (build.gradle.kts), English first. */
        val ALL: List<String> = BuildConfig.APP_LANGUAGES.split(',')

        fun languageOf(picked: String?, phone: List<Locale>): String =
            picked?.takeIf { it in ALL } ?: phone.map(::codeOf).firstOrNull { it in ALL } ?: ALL.first()

        /** Not Locale.getLanguage: for Indonesian that is "in" on many Android versions. */
        private fun codeOf(locale: Locale): String = locale.toLanguageTag().substringBefore('-')

        @Volatile
        private var shared: AppLanguage? = null

        fun inThisProcess(context: Context): AppLanguage = shared ?: synchronized(this) {
            shared ?: of(context.applicationContext).also { shared = it }
        }

        private fun of(app: Context): AppLanguage {
            val language = AppLanguage(app, app.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE))
            app.registerComponentCallbacks(PhoneLanguageListener(language::refresh))
            MainScope().launch {
                ChannelNames.show(app, language)
                language.changes().collect { ChannelNames.show(app, language) }
            }
            return language
        }

        /** The next [inThisProcess] starts as in a new process. */
        @VisibleForTesting
        fun forget() {
            shared = null
        }
    }
}

private class PhoneLanguageListener(private val onChange: () -> Unit) : ComponentCallbacks {
    override fun onConfigurationChanged(newConfig: Configuration) = onChange()

    @Deprecated("Android no longer calls it")
    override fun onLowMemory() = Unit
}
