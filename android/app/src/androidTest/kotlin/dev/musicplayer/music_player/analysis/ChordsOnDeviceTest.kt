package dev.musicplayer.music_player.analysis

import android.net.Uri
import android.os.Debug
import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import dev.musicplayer.music_player.analysis.chords.ChordAnalyser
import dev.musicplayer.music_player.analysis.chords.ChordEvent
import dev.musicplayer.music_player.analysis.chords.ChordMiniNetwork
import dev.musicplayer.music_player.analysis.chords.ChordModel
import dev.musicplayer.music_player.analysis.chords.ChordRequest
import dev.musicplayer.music_player.analysis.chords.ChordWork
import dev.musicplayer.music_player.analysis.chords.EssentiaBeatFinder
import java.io.File
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Finds the chords of every song in the app's `files/chord-check/` folder (put there by hand; skipped without it) and writes
 * `<song>.json` beside each, to compare with the computer's result. The log has the times and the memory.
 */
@RunWith(AndroidJUnit4::class)
class ChordsOnDeviceTest {
    @Test
    fun findsTheChordsOfTheSongsInTheFolder() {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val songs = File(context.filesDir, "chord-check").listFiles { file -> file.extension != "json" }.orEmpty().sorted()
        assumeTrue(songs.isNotEmpty())
        val analyser = ChordAnalyser(AudioDecoder(context), EssentiaBeatFinder()) { ChordMiniNetwork(context.assets) }
        for (song in songs) {
            val started = System.nanoTime()
            val steps = ArrayList<String>()
            var most = 0L
            var last = -1
            val found = analyser.analyse(Uri.fromFile(song), ChordModel.FAST, { done ->
                if ((done * 10).toInt() > last) {
                    last = (done * 10).toInt()
                    steps.add("$last:${(System.nanoTime() - started) / 1_000_000}")
                    most = maxOf(most, Debug.getPss())
                }
            }, { false })
            assertTrue(found.chords.isNotEmpty())
            Log.i("ChordCheck", "${song.name}: ${(System.nanoTime() - started) / 1_000_000} ms, most memory $most kB, tenths at ms $steps")
            val chords = JSONArray(found.chords.map { JSONArray(listOf(it.startMs, it.endMs, it.root ?: -1, it.quality)) })
            val result = JSONObject().put("chords", chords).put("beats", JSONArray(found.beatsMs)).put("key", found.keyPitchClass).put("minor", found.isMinorKey)
            File(song.path + ".json").writeText(result.toString())
        }
    }

    /** The way the app does it: the job runs in WorkManager. A second song is cancelled while it is at its longest step. */
    @Test
    fun theJobRunsInTheBackgroundAndCanBeCancelled() {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val song = File(context.filesDir, "chord-check").listFiles { file -> file.extension != "json" }.orEmpty().minOrNull()
        assumeTrue(song != null)
        val jobs = ChordWork.jobs(context)
        val events = LinkedBlockingQueue<ChordEvent>()
        jobs.listener = { events.add(it) }
        jobs.add(ChordRequest(1, Uri.fromFile(song).toString(), ChordModel.FAST))
        var percents = 0
        while (true) {
            val event = events.poll(5, TimeUnit.MINUTES) ?: error("No event")
            if (event is ChordEvent.Progress) percents++ else {
                assertTrue("$event", event is ChordEvent.Finished)
                break
            }
        }
        jobs.add(ChordRequest(2, Uri.fromFile(song).toString(), ChordModel.FAST))
        while ((events.poll(1, TimeUnit.MINUTES) as ChordEvent.Progress).done < 0.35) Unit
        val cancelled = System.nanoTime()
        jobs.cancel(2)
        val worker = { Thread.getAllStackTraces().keys.any { it.name == "song-chords" } }
        while (worker()) Thread.sleep(20)
        Log.i("ChordCheck", "job: $percents progress events; the thread ended ${(System.nanoTime() - cancelled) / 1_000_000} ms after cancel")
        assertTrue(events.none { it !is ChordEvent.Progress })
    }
}
