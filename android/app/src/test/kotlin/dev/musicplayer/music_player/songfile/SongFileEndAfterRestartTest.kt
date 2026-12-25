package dev.musicplayer.music_player.songfile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import java.io.IOException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread

/** What the next start tells of a save that failed while nobody looked, and two saves asked for at one moment. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongFileEndAfterRestartTest {
    private val context = RuntimeEnvironment.getApplication()

    private fun jobsOf(kit: MakerKit, onSave: () -> Unit = {}) = SongFileJobs(
        schedule = {},
        save = { order, isCancelled, onProgress -> onSave(); kit.maker.save(order, isCancelled, onProgress) },
        saveAgain = { made, order, isCancelled, onProgress -> kit.maker.saveAgain(made, order.fileName, order.treeUri, isCancelled, onProgress) },
        forget = kit.maker::forget,
        cleanUp = {},
        notedEnd = SongFileEndNote(context).read(),
        noteEnd = SongFileEndNote(context)::write,
    )

    /** What the next process has to tell: the noted end, or the name of a save that was cut off. */
    private fun toldAtNextStart(): String {
        val end = SongFileEndNote(context).read()
        val cutOff = SongFileCleanup(
            UnfinishedSongFiles(context, appRun = "next run"),
            SongFileTargets(context.contentResolver, context.packageName)::of,
        ).takeInterrupted()
        return listOfNotNull(end?.let { "${it::class.simpleName} ${it.fileName}" }, cutOff?.let { "cut off $it" }).joinToString()
    }

    private fun failThenAppEnds(prepare: (MakerKit) -> Unit): Pair<SongFileState?, String> {
        val kit = MakerKit()
        prepare(kit)
        val jobs = jobsOf(kit)
        jobs.start(SongFileOrder(MakerKit.SONG, MakerKit.NAME, null, MakerKit.PLAIN, false), 7, "Song")
        jobs.runWaiting { false }
        // Nobody saw it; nothing calls closed(). The process ends here.
        return jobs.state.value to toldAtNextStart()
    }

    @Test
    fun `the song can't be read - told once`() {
        val (state, told) = failThenAppEnds { it.open = { throw IOException("made up") } }
        assertTrue("$state", state is SongFileState.Failed)
        assertEquals("Failed ${MakerKit.NAME}", told)
    }

    @Test
    fun `the last copy fails - told once, too`() {
        val (state, told) = failThenAppEnds { it.onPublisherSync = { throw IOException("made up") } }
        assertTrue("$state", (state as SongFileState.Failed).onlyCopies)
        assertEquals("Failed ${MakerKit.NAME}", told)
    }

    @Test
    fun `two saves at one moment - one starts, one is refused, and the next one works`() {
        repeat(200) {
            val kit = MakerKit()
            val jobs = jobsOf(kit)
            val go = CountDownLatch(1)
            val answers = java.util.Collections.synchronizedList(ArrayList<SongFileStart>())
            val threads = listOf("A.mp3", "B.mp3").map { name ->
                thread { go.await(); answers += jobs.start(SongFileOrder(MakerKit.SONG, name, null, MakerKit.PLAIN, false), 7, name) }
            }
            val workers = List(2) { thread { go.await(); Thread.sleep(1); jobs.runWaiting { false } } }
            go.countDown()
            (threads + workers).forEach { it.join(TimeUnit.SECONDS.toMillis(10)) }
            jobs.runWaiting { false }
            assertEquals(1, answers.count { it is SongFileStart.Started })
            assertTrue("${jobs.state.value}", jobs.state.value is SongFileState.Saved)
            assertEquals(1, kit.files().size)
        }
    }
}
