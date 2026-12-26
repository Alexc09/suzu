package dev.musicplayer.music_player.language

import android.app.Application
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Looper
import androidx.media3.session.DefaultMediaNotificationProvider
import androidx.work.CoroutineWorker
import androidx.work.ForegroundUpdater
import androidx.work.WorkerParameters
import androidx.work.testing.TestListenableWorkerBuilder
import com.google.common.util.concurrent.Futures
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.analysis.job.NotificationWords
import dev.musicplayer.music_player.analysis.job.WorkNotification
import java.io.File
import java.util.Collections
import java.util.Locale
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import kotlinx.coroutines.yield
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** With the real strings.xml files. The channel's name is "Song analysis", "Songanalyse", "Analisis lagu". */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [24, 34], application = Application::class)
class AppLanguageTest {
    private val app: Application = RuntimeEnvironment.getApplication()
    private val language get() = AppLanguage.inThisProcess(app)
    private val name get() = language.text(R.string.analysis_notification_channel)

    @Before
    @After
    fun startAsNewProcess() = AppLanguage.forget()

    private fun xml(folder: String): String = Regex("""analysis_notification_channel">([^<]*)<""")
        .find(File("src/main/res/$folder/strings.xml").readText())!!.groupValues[1]

    @Test
    fun `the languages are the app's own`() {
        val arbFiles = File("../../lib/core/l10n").list()!!.filter { it.endsWith(".arb") }
        assertEquals(arbFiles.map { it.removePrefix("app_").removeSuffix(".arb") }.toSet(), AppLanguage.ALL.toSet())
        assertEquals("en", AppLanguage.ALL.first())
    }

    @Test
    fun `follows the phone's languages in their order, by language code`() {
        fun of(vararg tags: String) = AppLanguage.languageOf(null, tags.map(Locale::forLanguageTag))
        assertEquals("zh", of("zh-TW", "de-DE"))
        assertEquals("zh", of("zh-Hant-TW", "en-US"))
        assertEquals("pt", of("pt-PT"))
        assertEquals("de", of("sv-SE", "de-AT", "fr-FR"))
        assertEquals("en", of("sv-SE"))
        assertEquals("id", of("id-ID"))
        @Suppress("DEPRECATION")
        assertEquals("id", AppLanguage.languageOf(null, listOf(Locale("in", "ID"))))
        assertEquals("ja", AppLanguage.languageOf("ja", listOf(Locale.GERMANY)))
        assertEquals("de", AppLanguage.languageOf("sv", listOf(Locale.GERMANY)))
    }

    @Test
    fun `every language has its own words`() {
        for (tag in AppLanguage.ALL) {
            language.pick(tag)
            assertEquals(tag, xml(if (tag == "en") "values" else if (tag == "id") "values-in" else "values-$tag"), name)
        }
    }

    @Test
    @Config(qualifiers = "zh-rTW")
    fun `a phone in Taiwan's Chinese gets the app's Chinese`() = assertEquals(xml("values-zh"), name)

    @Test
    @Config(qualifiers = "in-rID")
    fun `a phone in Indonesian gets it`() = assertEquals(xml("values-in"), name)

    @Test
    @Config(qualifiers = "de-rDE")
    fun `the picked language stays in a new process that Flutter does not start`() {
        language.pick("fr")
        AppLanguage.forget()
        assertEquals(xml("values-fr"), name)
        language.pick(null)
        assertEquals(xml("values-de"), name)
    }

    @Test
    fun `a context for Media3 follows each change`() {
        val context = language.contextFor(app)
        language.pick("de")
        assertEquals(xml("values-de"), context.getString(R.string.analysis_notification_channel))
        language.pick("ja")
        assertEquals(xml("values-ja"), context.getString(R.string.analysis_notification_channel))
    }

    @Test
    @Config(sdk = [34])
    fun `the channels take the new names`() {
        val manager = app.getSystemService(NotificationManager::class.java)
        val media = DefaultMediaNotificationProvider.DEFAULT_CHANNEL_ID
        for (id in listOf(WorkNotification.CHANNEL_ID, media)) {
            manager.createNotificationChannel(NotificationChannel(id, "old", NotificationManager.IMPORTANCE_LOW))
        }
        language.pick("de")
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(xml("values-de"), manager.getNotificationChannel(WorkNotification.CHANNEL_ID).name)
        val inGerman = manager.getNotificationChannel(media).name
        language.pick("ja")
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(xml("values-ja"), manager.getNotificationChannel(WorkNotification.CHANNEL_ID).name)
        assert(inGerman != manager.getNotificationChannel(media).name) { "Still $inGerman" }
    }

    @Test
    @Config(sdk = [34])
    fun `a notification that shows changes its words at once`() = runBlocking {
        val titles = Collections.synchronizedList(mutableListOf<String>())
        val worker = TestListenableWorkerBuilder<IdleWorker>(app).setForegroundUpdater(
            ForegroundUpdater { _, _, info ->
                titles += info.notification.extras.getCharSequence("android.title").toString()
                Futures.immediateFuture(null)
            },
        ).build()
        language.pick("en")
        val notification = WorkNotification(app, WorkNotification.LIBRARY_ID)
        val title = NotificationWords.text(R.string.analysis_notification_channel)
        val following = launch(Dispatchers.Unconfined, CoroutineStart.UNDISPATCHED) { notification.keepRight(worker) }
        notification.tryPromote(worker, plain = { it.setContentTitle(title.resolve(language)) }) { it.setContentTitle(title.resolve(language)) }
        language.pick("de")
        val shown = shadowOf(app.getSystemService(NotificationManager::class.java))
        fun words() = shown.getNotification(WorkNotification.LIBRARY_ID).extras.getCharSequence("android.title").toString()
        withTimeout(5_000) { while (words() != xml("values-de")) yield() }
        following.cancel()
        // WorkManager gets only the first one.
        assertEquals(listOf(xml("values")), titles.toList())
        assertEquals(xml("values-de"), words())
    }

    class IdleWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
        override suspend fun doWork() = Result.success()
    }
}
