package dev.musicplayer.music_player.widget

import android.content.Context
import android.content.Intent
import android.view.KeyEvent
import android.widget.RemoteViews
import androidx.media3.common.Player
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.car.CarLibrary
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.car.CarTestKit
import dev.musicplayer.music_player.extras.ColoursFromApp
import dev.musicplayer.music_player.extras.ExtrasFromApp
import dev.musicplayer.music_player.extras.ExtrasTap
import dev.musicplayer.music_player.extras.ExtrasThemeMode
import dev.musicplayer.music_player.extras.NowPlayingExtras
import dev.musicplayer.music_player.extras.ShuffleState
import dev.musicplayer.music_player.extras.SongColourStyle
import dev.musicplayer.music_player.playback.PlaybackService
import dev.musicplayer.music_player.playback.CoverVersions
import dev.musicplayer.music_player.playback.PhoneSongs
import dev.musicplayer.music_player.playback.SavedQueue
import dev.musicplayer.music_player.playback.SavedQueueStore
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.util.ReflectionHelpers
import org.robolectric.util.ReflectionHelpers.ClassParameter
import org.robolectric.Shadows.shadowOf

/** The home-screen widgets: their state, what each size shows, and the heart. */
@RunWith(RobolectricTestRunner::class)
class PlayerWidgetTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()

    @Test
    fun nothingPlayingOffersShuffleAllWithTheSongCount() {
        assertEquals(PlayerWidgetState.NothingPlayed(312), PlayerWidgetState.of(null, null, isAppConnected = false, songCount = 312))
        val emptyQueue = playing.copy(songId = null)
        assertEquals(PlayerWidgetState.NothingPlayed(312), PlayerWidgetState.of(emptyQueue, null, isAppConnected = true, songCount = 312))
    }

    @Test
    fun aSongShowsItsProgressAndTheHeartTheAppSentForIt() {
        val state = PlayerWidgetState.of(playing, ExtrasFromApp(7, isFavourite = true, shuffle = ShuffleState.OFF, shuffleAfterTap = ShuffleState.RANDOM), isAppConnected = true, songCount = 3)

        assertEquals(
            PlayerWidgetState.Song(7, 70, "Paper Lanterns", "Made-up Band", isPlaying = true, progress = 380, isFavourite = true, canLike = true),
            state,
        )
    }

    @Test
    fun theHeartOfAnotherSongIsNotShown() {
        val state = PlayerWidgetState.of(playing, ExtrasFromApp(8, isFavourite = true, shuffle = ShuffleState.OFF, shuffleAfterTap = ShuffleState.RANDOM), isAppConnected = true, songCount = 3)

        assertFalse((state as PlayerWidgetState.Song).isFavourite)
    }

    @Test
    fun withoutTheAppTheHeartComesFromTheSavedFavourites() {
        fun heart(favourites: List<Long>, fromApp: ExtrasFromApp? = null) =
            (PlayerWidgetState.of(playing, fromApp, isAppConnected = false, songCount = 3, favourites) as PlayerWidgetState.Song).isFavourite

        assertTrue(heart(listOf(3, 7)))
        assertFalse(heart(listOf(3)))
        val justRemoved = ExtrasFromApp(7, isFavourite = false, shuffle = ShuffleState.OFF, shuffleAfterTap = ShuffleState.RANDOM)
        assertFalse("the app knows better", heart(listOf(7), justRemoved))
    }

    @Test
    fun unknownLengthGivesAnEmptyBar() {
        val state = PlayerWidgetState.of(playing.copy(durationMs = 0), null, isAppConnected = false, songCount = 3)

        assertEquals(0, (state as PlayerWidgetState.Song).progress)
    }

    @Test
    fun smallWidgetPlayingShowsTitleArtistPauseAndNext() {
        val content = content(PlayerWidgetSize.SMALL, song(isPlaying = true))

        assertEquals("Paper Lanterns", content.title)
        assertEquals("Made-up Band", content.subtitle)
        assertEquals(R.drawable.widget_ic_pause, content.playIcon)
        assertEquals("Pause", content.playLabel)
        assertEquals(WidgetTap.PlayPause(isPlaying = true), content.playTap)
        assertEquals(WidgetTap.OpenApp, content.openTap)
        assertTrue(content.showsNext)
        assertFalse(content.showsSongControls)
    }

    @Test
    fun aSongWithNoCoverShowsTheDefaultCover() {
        val content = content(PlayerWidgetSize.SMALL, song(), hasCover = false)

        assertFalse(content.showsCover)
        assertEquals(R.drawable.widget_ic_music_note, content.tileIcon)
    }

    @Test
    fun smallWidgetBeforeTheFirstSongSaysShuffleAll() {
        val content = content(PlayerWidgetSize.SMALL, PlayerWidgetState.NothingPlayed(312))

        assertEquals("Shuffle all", content.title)
        assertEquals("312 songs", content.subtitle)
        assertEquals("Shuffle all", content.playLabel)
        assertEquals(R.drawable.widget_ic_play, content.playIcon)
        assertEquals(R.drawable.widget_ic_shuffle, content.tileIcon)
        assertEquals(WidgetTap.ShuffleAll, content.playTap)
        assertFalse(content.showsCover)
        assertFalse(content.showsNext)
    }

    @Test
    fun largeWidgetHasLikePreviousPlayNextAndTheHeartsWords() {
        val notLiked = content(PlayerWidgetSize.LARGE, song(isPlaying = false))
        val liked = content(PlayerWidgetSize.LARGE, song(isPlaying = false, isFavourite = true))

        assertTrue(notLiked.showsSongControls)
        assertTrue(notLiked.showsNext)
        assertEquals(380, notLiked.progress)
        assertEquals("Play", notLiked.playLabel)
        assertEquals(R.drawable.widget_ic_favourite, notLiked.likeIcon)
        assertEquals("Add to Favourites", notLiked.likeLabel)
        assertEquals(WidgetTap.Like(7), notLiked.likeTap)
        assertEquals(R.drawable.widget_ic_favourite_filled, liked.likeIcon)
        assertEquals("Remove from Favourites", liked.likeLabel)
    }

    @Test
    fun largeWidgetBeforeTheFirstSongShowsOnlyThePlayButton() {
        val content = content(PlayerWidgetSize.LARGE, PlayerWidgetState.NothingPlayed(1))

        assertEquals("1 song", content.subtitle)
        assertFalse(content.showsSongControls)
        assertFalse(content.showsNext)
        assertEquals(WidgetTap.ShuffleAll, content.playTap)
    }

    /** In a column as high as the cover, two title lines were cut off and the progress bar was gone. */
    @Test
    fun largeWidgetGrowsWithATitleOfTwoLines() {
        val words = viewsOf("widget_player_large").single { attributesOf(it)["android:id"] == "@+id/widget_open_text" }
        val around = generateSequence(words.parentNode) { it.parentNode }.filter { it.attributes != null }.toList()
        assertEquals(3, around.size)
        for (view in around) assertEquals("wrap_content", attributesOf(view)["android:layout_height"])
        assertEquals("1", attributesOf(words)["android:layout_weight"])
    }

    /** Android draws a widget only from classes marked [RemoteViews.RemoteView]; a plain View is not. */
    @Test
    fun theWidgetLayoutsHoldOnlyViewsAWidgetMayHold() {
        for (layout in listOf("widget_player_small", "widget_player_large")) {
            val notAllowed = viewsOf(layout).map { it.nodeName }.distinct().filterNot(::isWidgetView)
            assertEquals("$layout.xml", emptyList<String>(), notAllowed)
        }
        assertFalse(isWidgetView("View"))
    }

    /** Without words and colours of its own the picture in the widget picker was nearly blank. */
    @Test
    fun theWidgetPickerShowsTheWidgetsWithWordsAndColours() {
        val added = setOf(
            "android:text", "android:textColor", "android:tint",
            "android:progress", "android:progressTint", "android:progressBackgroundTint",
        )
        for (size in listOf("small", "large")) {
            val info = java.io.File("src/main/res/xml/widget_player_${size}_info.xml").readText()
            assertTrue(info.contains("previewLayout=\"@layout/widget_player_${size}_preview\""))

            val preview = viewsOf("widget_player_${size}_preview")
            assertEquals(
                "the $size widget's own layout",
                viewsOf("widget_player_$size").map { it.nodeName to attributesOf(it) },
                preview.map { it.nodeName to attributesOf(it) - added },
            )
            for (view in preview) {
                val attributes = attributesOf(view).keys
                val needed = when (view.nodeName) {
                    "TextView" -> setOf("android:text", "android:textColor")
                    "ImageView" ->
                        setOf("android:tint").takeIf { "android:src" in attributes }.orEmpty()
                    else -> emptySet()
                }
                val name = attributesOf(view)["android:id"]
                assertTrue("$name $needed", attributes.containsAll(needed))
            }
        }
    }

    /** The Gradle test's working folder is the app module. */
    private fun viewsOf(layout: String): List<org.w3c.dom.Node> {
        val tags = javax.xml.parsers.DocumentBuilderFactory.newInstance().newDocumentBuilder()
            .parse(java.io.File("src/main/res/layout/$layout.xml"))
            .getElementsByTagName("*")
        return List(tags.length, tags::item)
    }

    private fun attributesOf(view: org.w3c.dom.Node): Map<String, String> =
        List(view.attributes.length, view.attributes::item)
            .associate { it.nodeName to it.nodeValue }

    /** A widget of n cells may ask for at most 70 × n − 30 dp, or launchers give it another size. */
    @Test
    fun theMinimumSizesFitTheCellsTheWidgetsAreMadeFor() {
        for (info in listOf("widget_player_small_info", "widget_player_large_info")) {
            val widget = javax.xml.parsers.DocumentBuilderFactory.newInstance().newDocumentBuilder()
                .parse(java.io.File("src/main/res/xml/$info.xml")).documentElement
            for ((minimum, cells) in listOf("minWidth" to "targetCellWidth", "minHeight" to "targetCellHeight")) {
                val minimumDp = widget.getAttribute("android:$minimum").removeSuffix("dp").toInt()
                assertEquals("$info $minimum", 70 * widget.getAttribute("android:$cells").toInt() - 30, minimumDp)
            }
        }
    }

    /** Finds the class of a layout tag as Android's LayoutInflater does. */
    private fun isWidgetView(tag: String): Boolean = listOf("android.widget.", "android.webkit.", "android.app.", "android.view.")
        .firstNotNullOfOrNull { runCatching { Class.forName(it + tag) }.getOrNull() }
        ?.isAnnotationPresent(RemoteViews.RemoteView::class.java) == true

    @Test
    fun theHeartOpensTheAppWhileTheAppIsNotRunning() {
        assertEquals(WidgetTap.OpenApp, content(PlayerWidgetSize.LARGE, song(canLike = false)).likeTap)
    }

    @Test
    fun withNoSongsShuffleAllOpensTheApp() {
        val content = content(PlayerWidgetSize.SMALL, PlayerWidgetState.NothingPlayed(0))

        assertEquals(WidgetTap.OpenApp, content.playTap)
        assertEquals(WidgetTap.OpenApp, content.openTap)
    }

    @Test
    fun aHeartTapOnTheWidgetGoesToTheApp() {
        val taps = mutableListOf<ExtrasTap>()
        NowPlayingExtras.inThisProcess.connect(taps::add)
        try {
            WidgetActionReceiver().onReceive(
                context,
                Intent(WidgetActionReceiver.ACTION_LIKE).putExtra(WidgetActionReceiver.EXTRA_SONG_ID, 7L),
            )
        } finally {
            NowPlayingExtras.inThisProcess.disconnect()
        }

        assertEquals(listOf(ExtrasTap.Like(7)), taps)
    }

    @Test
    fun theExportedWidgetProviderIgnoresTheLikeAction() {
        val taps = mutableListOf<ExtrasTap>()
        NowPlayingExtras.inThisProcess.connect(taps::add)
        try {
            LargePlayerWidget().onReceive(
                context,
                Intent(WidgetActionReceiver.ACTION_LIKE).putExtra(WidgetActionReceiver.EXTRA_SONG_ID, 7L),
            )
        } finally {
            NowPlayingExtras.inThisProcess.disconnect()
        }

        assertTrue(taps.isEmpty())
    }

    @Test
    fun theWidgetButtonsGoToTheReceiverThatIsNotExported() {
        val like = shadowOf(PlayerWidgetIntents(context).like(7)).savedIntent
        val shuffle = shadowOf(PlayerWidgetIntents(context).shuffleAll()).savedIntent
        assertEquals(WidgetActionReceiver::class.java.name, like.component?.className)
        assertEquals(WidgetActionReceiver::class.java.name, shuffle.component?.className)

        // The Gradle test's working folder is the app module.
        val manifest = javax.xml.parsers.DocumentBuilderFactory.newInstance().newDocumentBuilder()
            .parse(java.io.File("src/main/AndroidManifest.xml"))
        val receivers = manifest.getElementsByTagName("receiver")
        val named = (0 until receivers.length).map { receivers.item(it) as org.w3c.dom.Element }
            .first { it.getAttribute("android:name") == ".widget.WidgetActionReceiver" }
        assertEquals("false", named.getAttribute("android:exported"))
    }

    @Test
    fun shuffleAllStartsTheServiceWithAOneTimeTokenOnlyTheReceiverIssues() {
        WidgetActionReceiver().onReceive(context, Intent(WidgetActionReceiver.ACTION_SHUFFLE_ALL))

        val started = shadowOf(context as android.app.Application).nextStartedService
        assertEquals(PlaybackService::class.java.name, started.component?.className)
        val token = started.getStringExtra(WidgetActionReceiver.EXTRA_TOKEN)
        assertTrue(WidgetStartToken.consume(token))
        assertFalse("a token works once", WidgetStartToken.consume(token))
        assertFalse("another app has no token", WidgetStartToken.consume(null))
        assertFalse(WidgetStartToken.consume("guess"))
    }

    @Test
    fun playNextAndPreviousWithTheAppGoneAskTheServiceToGoOnAndWithAQueueSendTheKey() {
        val app = context as android.app.Application
        val intents = PlayerWidgetIntents(context)
        val buttons = mapOf(
            intents.playPause(isPlaying = false) to KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE,
            intents.next() to KeyEvent.KEYCODE_MEDIA_NEXT,
            intents.previous() to KeyEvent.KEYCODE_MEDIA_PREVIOUS,
        ).mapKeys { shadowOf(it.key).savedIntent }
        // One of each per process: they may still have the songs, or the files, of an earlier test.
        for (perProcess in listOf(CarLibraryStore::class.java, PlayerWidgetUpdater::class.java)) {
            org.robolectric.util.ReflectionHelpers.setStaticField(perProcess, "shared", null)
        }
        val widgets = PlayerWidgetUpdater.inThisProcess(context)
        // These tests run without the app's manifest.
        val actions = android.content.IntentFilter().apply { buttons.keys.forEach { addAction(it.action) } }
        androidx.core.content.ContextCompat.registerReceiver(
            app, WidgetActionReceiver(), actions, androidx.core.content.ContextCompat.RECEIVER_EXPORTED,
        )

        fun tap(button: Intent): Intent? {
            context.sendBroadcast(Intent(button.action))
            shadowOf(android.os.Looper.getMainLooper()).idle()
            // The widgets are drawn one after another on their own thread.
            java.util.concurrent.CountDownLatch(1).also { drawn -> widgets.redraw { drawn.countDown() } }
                .await(5, java.util.concurrent.TimeUnit.SECONDS)
            return shadowOf(app).nextStartedService
        }

        for (button in buttons.keys) {
            assertEquals(WidgetActionReceiver::class.java.name, button.component?.className)
            assertEquals("no songs to play", null, tap(button))
        }

        CarLibraryStore.inThisProcess(context).save(CarTestKit.snapshotJson)
        for (button in buttons.keys) {
            val goOn = tap(button)
            assertEquals(button.action, goOn?.action)
            assertTrue(WidgetStartToken.consume(goOn?.getStringExtra(WidgetActionReceiver.EXTRA_TOKEN)))
        }

        widgets.push(PlayerSnapshot(7, 42, "Paper Lanterns", "Made-Up Band", isPlaying = false, positionMs = 0, durationMs = 1))
        try {
            for ((button, keyCode) in buttons) {
                val started = tap(button)
                assertEquals(Intent.ACTION_MEDIA_BUTTON, started?.action)
                @Suppress("DEPRECATION") // The typed overload exists only from Android 13.
                val key = started?.getParcelableExtra<KeyEvent>(Intent.EXTRA_KEY_EVENT)
                assertEquals(keyCode, key?.keyCode)
            }
        } finally {
            widgets.push(null)
        }
    }

    @Test
    fun aServiceWithNoSongDrawsTheWidgetsOnceInAProcess() {
        shadowOf(android.appwidget.AppWidgetManager.getInstance(context))
            .createWidget(SmallPlayerWidget::class.java, android.R.layout.simple_list_item_1)
        val draws = java.util.concurrent.atomic.AtomicInteger()
        val widgets = PlayerWidgetUpdater(
            context,
            NowPlayingExtras(),
            ExtrasColourStore(context.getSharedPreferences("test_colours", Context.MODE_PRIVATE)),
            library = { CarLibrary.NOTHING_FROM_APP.also { draws.incrementAndGet() } },
        )

        fun drawsAfter(snapshot: PlayerSnapshot?): Int {
            widgets.push(snapshot)
            // The widgets are drawn one after another on their own thread; this counts as one too.
            java.util.concurrent.CountDownLatch(1).also { drawn -> widgets.redraw { drawn.countDown() } }
                .await(5, java.util.concurrent.TimeUnit.SECONDS)
            return draws.getAndSet(0) - 1
        }

        assertEquals("over the Pause of the process that ended", 1, drawsAfter(null))
        assertEquals("nothing new", 0, drawsAfter(null))
        assertEquals(1, drawsAfter(playing.copy(mediaStoreId = null)))
        assertEquals("the queue was emptied", 1, drawsAfter(null))
    }

    @Test
    @org.robolectric.annotation.Config(sdk = [30])
    fun theWidgetsAreDrawnAgainWhenThePhoneTurnsDark() {
        ReflectionHelpers.setStaticField(PlayerWidgetUpdater::class.java, "shared", null)
        val app = context as android.app.Application
        shadowOf(android.appwidget.AppWidgetManager.getInstance(app))
            .createWidget(SmallPlayerWidget::class.java, android.R.layout.simple_list_item_1)
        val updater = PlayerWidgetUpdater.inThisProcess(app)
        // Counted here: the worker's own taskCount misses a task that is just being taken up.
        val drawn = java.util.concurrent.atomic.AtomicInteger()
        val worker = object : java.util.concurrent.ThreadPoolExecutor(
            1, 1, 0, java.util.concurrent.TimeUnit.SECONDS, java.util.concurrent.LinkedBlockingQueue(),
        ) {
            override fun execute(command: Runnable) {
                drawn.incrementAndGet()
                super.execute(command)
            }
        }
        ReflectionHelpers.setField(updater, "worker", worker)

        /** Whether changing the phone's settings to [qualifiers] draws the widgets. */
        fun draws(qualifiers: String): Boolean {
            val before = drawn.get()
            org.robolectric.RuntimeEnvironment.setQualifiers(qualifiers)
            app.onConfigurationChanged(app.resources.configuration)
            return drawn.get() > before
        }
        try {
            assertTrue(draws("+night"))
            assertFalse("only turned on its side", draws("+land"))
            assertTrue(draws("+notnight"))
        } finally {
            worker.shutdown()
            ReflectionHelpers.setStaticField(PlayerWidgetUpdater::class.java, "shared", null)
        }
    }

    /** With the app closed nothing can draw the widget again: it must hold the colours for both. */
    @Test
    @org.robolectric.annotation.Config(sdk = [34])
    fun everyColourOfAWidgetFollowsThePhoneOnlyUnderFollowSystem() {
        val light = ExtrasColourStore.FALLBACK_LIGHT
        val dark = ExtrasColourStore.FALLBACK_DARK
        for (size in PlayerWidgetSize.entries) {
            for ((mode, isSame) in mapOf(ExtrasThemeMode.LIGHT to true, ExtrasThemeMode.DARK to true, ExtrasThemeMode.SYSTEM to false)) {
                val views = PlayerWidgetViews(context, PlayerWidgetIntents(context), FakeWords)
                    .build(size, song(), WidgetColours.of(light, dark, mode), cover = null)
                val actions = ReflectionHelpers.getField<List<Any>>(views, "mActions")
                val colours = actions.filter { it.javaClass.simpleName == "NightModeReflectionAction" }
                assertEquals("$size $mode", if (size == PlayerWidgetSize.LARGE) 12 else 8, colours.size)
                for (colour in colours) {
                    val day = ReflectionHelpers.getField<Any>(colour, "mLightValue").toString()
                    val night = ReflectionHelpers.getField<Any>(colour, "mDarkValue").toString()
                    assertEquals("$size $mode", isSame, day == night)
                }
            }
        }
        assertEquals(WidgetColours(dark, dark), WidgetColours.of(light, dark, ExtrasThemeMode.DARK))
        assertEquals(WidgetColours(light, light), WidgetColours.of(light, dark, ExtrasThemeMode.LIGHT))
    }

    @Test
    fun coloursSurviveSavingAndLoading() {
        val store = ExtrasColourStore(context.getSharedPreferences("test_colours", Context.MODE_PRIVATE))
        val light = ExtrasColourStore.FALLBACK_LIGHT.copy(primary = 0xFF123456.toInt())
        val dark = ExtrasColourStore.FALLBACK_DARK
        val sent = ColoursFromApp(light, dark, ExtrasThemeMode.DARK, songId = 7, SongColourStyle.TONAL, ownLight = dark, ownDark = light)
        store.save(sent)

        assertEquals(sent, store.load())
        assertNull(ExtrasColourStore.decode("1,2,3"))
    }

    private val playing = PlayerSnapshot(
        songId = 7, mediaStoreId = 70, title = "Paper Lanterns", artist = "Made-up Band",
        isPlaying = true, positionMs = 76_000, durationMs = 200_000,
    )

    private fun song(isPlaying: Boolean = true, isFavourite: Boolean = false, canLike: Boolean = true) =
        PlayerWidgetState.Song(7, 70, "Paper Lanterns", "Made-up Band", isPlaying, progress = 380, isFavourite = isFavourite, canLike = canLike)

    private fun content(size: PlayerWidgetSize, state: PlayerWidgetState, hasCover: Boolean = true) =
        PlayerWidgetContent.of(size, state, hasCover, FakeWords)

    private object FakeWords : PlayerWidgetWords {
        override val previous = "Previous"
        override val next = "Next"
        override val play = "Play"
        override val pause = "Pause"
        override val shuffleAll = "Shuffle all"
        override val addToFavourites = "Add to Favourites"
        override val removeFromFavourites = "Remove from Favourites"
        override fun songCount(count: Int) = if (count == 1) "1 song" else "$count songs"
    }

    /** Android ended the app; it is open again with nothing in the player, and sends its songs after a scan. */
    @Test
    fun newSongsFromTheAppDrawTheWidgetsAgainWhileNoSongIsInThePlayer() {
        fun forgetStores() {
            for (store in listOf(CarLibraryStore::class.java, SavedQueueStore::class.java, PlayerWidgetUpdater::class.java)) {
                ReflectionHelpers.setStaticField(store, "shared", null)
            }
        }
        forgetStores()
        try {
            val app = ApplicationProvider.getApplicationContext<Context>()
            org.robolectric.Robolectric.buildContentProvider(PhoneSongs::class.java)
                .create(android.content.pm.ProviderInfo().apply { authority = android.provider.MediaStore.AUTHORITY })
            shadowOf(android.appwidget.AppWidgetManager.getInstance(app))
                .createWidget(SmallPlayerWidget::class.java, android.R.layout.simple_list_item_1)
            SavedQueueStore.inThisProcess(app).save(SavedQueue(listOf(1), 0, 0, Player.REPEAT_MODE_OFF))
            val updater = PlayerWidgetUpdater.inThisProcess(app)

            /** Each drawing of the saved song looks once which songs are on the phone. */
            fun drawingsAfter(change: () -> Unit): Int {
                val before = PhoneSongs.songQueryCount.get()
                change()
                val drawn = java.util.concurrent.CountDownLatch(1)
                ReflectionHelpers.getField<java.util.concurrent.Executor>(updater, "worker").execute(drawn::countDown)
                assertTrue(drawn.await(5, java.util.concurrent.TimeUnit.SECONDS))
                return PhoneSongs.songQueryCount.get() - before
            }
            drawingsAfter {} // The new widget's own.
            assertEquals(1, drawingsAfter { CarLibraryStore.inThisProcess(app).save(CarTestKit.snapshotJson) })
        } finally {
            forgetStores()
        }
    }

    @Test
    @org.robolectric.annotation.Config(sdk = [34])
    fun bothWidgetsReadACoverOnceAndAgainWhenItChanged() {
        val app = ApplicationProvider.getApplicationContext<Context>()
        org.robolectric.Robolectric.buildContentProvider(PhoneSongs::class.java)
            .create(android.content.pm.ProviderInfo().apply { authority = android.provider.MediaStore.AUTHORITY })
        val widgets = PlayerWidgetUpdater(
            app,
            NowPlayingExtras(),
            ExtrasColourStore(app.getSharedPreferences("test_colours", Context.MODE_PRIVATE)),
            library = { CarLibrary.NOTHING_FROM_APP },
        )

        /** How often drawing both sizes asks MediaStore for the song's album picture. */
        fun coversRead(): Int {
            val before = PhoneSongs.coverQueryCount.get()
            for (size in PlayerWidgetSize.entries) {
                ReflectionHelpers.callInstanceMethod<Any?>(
                    widgets, "coverOf",
                    ClassParameter.from(Long::class.javaPrimitiveType, 103L),
                    ClassParameter.from(PlayerWidgetSize::class.java, size),
                )
            }
            return PhoneSongs.coverQueryCount.get() - before
        }
        assertEquals("one for each size", 2, coversRead())
        assertEquals("kept", 0, coversRead())
        CoverVersions.inThisProcess.onTagsSaved(103)
        assertEquals("both sizes again", 2, coversRead())
        assertEquals(0, coversRead())
        CoverVersions.inThisProcess.onCoversChanged(listOf(104))
        assertEquals("another song's cover", 0, coversRead())
        CoverVersions.inThisProcess.onCoversChanged(listOf(103, 104))
        assertEquals("the picture of its album changed", 2, coversRead())
        assertEquals(0, coversRead())
    }
}
