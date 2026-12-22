package dev.musicplayer.music_player.trim

import dev.musicplayer.music_player.bridge.TrimProblem
import dev.musicplayer.music_player.songwrite.FakeRescuedSongs
import dev.musicplayer.music_player.songwrite.FakeSongFileStore
import dev.musicplayer.music_player.songwrite.SafeSongWrite
import dev.musicplayer.music_player.songwrite.SongFileUsers
import dev.musicplayer.music_player.songwrite.SongWriteNotes
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File

/**
 * The write-then-verify procedure with fake files (the song is a byte array) and a real MP3 cut:
 * every failure must leave the song's bytes as they were, and no copy may stay behind.
 */
class SafeTrimTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val original = TestMp3.file(TestMp3.id3v2("TIT2 test"), TestMp3.frames(400))
    private val store = FakeSongFileStore(original, ID)
    private var decodedMs: Long? = null
    private var decodeCalls = 0
    private var freeBytes = Long.MAX_VALUE
    private val workDir get() = File(temp.root, "work")
    private val notesDir get() = File(temp.root, "notes")
    private val rescued = FakeRescuedSongs()
    private val songWrite get() = SafeSongWrite(store, SongWriteNotes(notesDir), rescued)

    private fun trim(startMs: Long = 2000, endMs: Long? = 8000, shownMs: Long = SONG_MS): SafeTrim.Outcome {
        val procedure = SafeTrim(
            store,
            { extension -> if (extension == "mp3") Mp3Cutter() else null },
            { file ->
                decodeCalls++
                // Decodes like the real thing: the cut file's frames, unless a test sets a length.
                decodedMs ?: ((file.length() - TestMp3.id3v2("TIT2 test").size) / TestMp3.FRAME_BYTES * 1152 * 1000 / 44100)
            },
            songWrite,
            workDir,
        ) { freeBytes }
        return procedure.trim(ID, TrimRange(startMs, endMs), decodedMs ?: shownMs)
    }

    private fun assertUntouchedAndClean() {
        assertArrayEquals(original, store.bytes)
        assertTrue(workDir.listFiles().isNullOrEmpty())
        assertTrue(notesDir.listFiles().isNullOrEmpty())
    }

    @Test
    fun cutsAndWritesTheSongInPlace() {
        val outcome = trim()
        assertNull(outcome.problem)
        assertEquals(1, store.overwriteCount)
        assertTrue(store.bytes.size < original.size)
        assertTrue(outcome.durationMs in 5950..6050)
        assertTrue(workDir.listFiles().isNullOrEmpty())
        assertTrue(notesDir.listFiles().isNullOrEmpty())
    }

    @Test
    fun aCutCopyOfTheWrongLengthLeavesTheSong() {
        decodedMs = 9000
        assertEquals(TrimProblem.VERIFY_FAILED, trim().problem)
        assertEquals(0, store.overwriteCount)
        assertUntouchedAndClean()
    }

    /**
     * Trims a song that decodes to [songMs] with a cutter that says it wrote [cutMs], and a file
     * that decodes to just that.
     */
    private fun trimTo(
        cutMs: Long,
        songMs: Long?,
        range: TrimRange,
        precisionMs: Long = 0,
        shownMs: Long = songMs ?: 10_000,
        countedMs: Long? = null,
    ): TrimProblem? {
        val cutter = SongCutter { source, target, _ ->
            source.copyTo(target, overwrite = true)
            CutLength(cutMs, precisionMs, countedMs)
        }
        val decoder = DecodedLength { file -> if (file.parentFile == workDir) cutMs else songMs }
        return SafeTrim(store, { cutter }, decoder, songWrite, workDir) { freeBytes }.trim(ID, range, shownMs).problem
    }

    @Test
    fun aCutterThatLosesSoundIsCaughtThoughItsOwnLengthFits() {
        // 30 s at one sample rate joined to 30 s at another, which the cutter skipped.
        assertEquals(TrimProblem.VERIFY_FAILED, trimTo(25_000, 60_000, TrimRange(5000, 50_000)))
        assertEquals(TrimProblem.VERIFY_FAILED, trimTo(25_000, 60_000, TrimRange(5000, null)))
        assertEquals(TrimProblem.VERIFY_FAILED, trimTo(5800, 10_000, TrimRange(2000, 8000), precisionMs = 99))
        assertEquals(TrimProblem.VERIFY_FAILED, trimTo(6200, 10_000, TrimRange(2000, 8000), precisionMs = 99))
        assertEquals(TrimProblem.VERIFY_FAILED, trimTo(8000, null, TrimRange(2000, null)))
        assertUntouchedAndClean()
    }

    @Test
    fun aGoodCutIsNotTakenForLostSound() {
        // As exact as the format can be cut.
        assertNull(trimTo(5800, 10_000, TrimRange(2000, 8000), precisionMs = 100))
        assertNull(trimTo(1200, 10_000, TrimRange(2000, 3000), precisionMs = 100))
        // The phone took the song for longer than it is, so the end is past its real end.
        assertNull(trimTo(8000, 10_000, TrimRange(2000, 15_000)))
        assertNull(trimTo(8000, 10_000, TrimRange(2000, null)))
        // A header with too low a count stops the decoder early in the old song only.
        assertNull(trimTo(8000, 5000, TrimRange(2000, null)))
    }

    @Test
    fun aSongLongerThanTheUserWasShownKeepsItsEnd() {
        // An MP3 of changing bitrate without a header: Android takes 61.3 s for 33.3 s. The user
        // moved the end to 0:30; the page never showed them the other half.
        assertEquals(TrimProblem.VERIFY_FAILED, trimTo(30_000, 61_300, TrimRange(0, 30_000), shownMs = 33_300))
        // The decoder stops at 33.3 s because of a wrong header; the frames go on.
        assertEquals(
            TrimProblem.VERIFY_FAILED,
            trimTo(30_000, 33_300, TrimRange(0, 30_000), countedMs = 61_300),
        )
        assertEquals(0, store.overwriteCount)
        assertUntouchedAndClean()
        // The end stays, with all that was not shown.
        assertNull(trimTo(59_300, 33_300, TrimRange(2000, null), countedMs = 61_300))
    }

    @Test
    fun aSongShorterThanTheUserWasShownIsLeftAlone() {
        assertEquals(TrimProblem.VERIFY_FAILED, trimTo(8000, 10_000, TrimRange(2000, 15_000), shownMs = 20_000))
        assertUntouchedAndClean()
    }

    @Test
    fun aSmallDifferenceFromTheShownLengthIsFine() {
        store.bytes = original
        assertNull(trimTo(6000, 10_000, TrimRange(2000, 8000), shownMs = 9_750, countedMs = 10_070))
        store.bytes = original
        assertNull(trimTo(6000, 10_000, TrimRange(2000, 8000), shownMs = 10_250, countedMs = 10_070))
    }

    @Test
    fun aRealMp3ThatTheDecoderReadsOnlyInPartKeepsItsEnd() {
        val procedure = SafeTrim(store, { Mp3Cutter() }, { 5000L }, songWrite, workDir) { freeBytes }
        assertEquals(TrimProblem.VERIFY_FAILED, procedure.trim(ID, TrimRange(0, 4000), 5000).problem)
        assertUntouchedAndClean()
    }

    @Test
    fun othersAreOffTheFileOnlyWhileItIsWritten() {
        val seen = mutableListOf<String>()
        val users = object : SongFileUsers {
            override fun <T> whileOff(mediaStoreId: Long, write: () -> T): T {
                seen += "off $mediaStoreId ${store.overwriteCount}"
                return write().also { seen += "on ${store.overwriteCount}" }
            }
        }
        fun trimWith(decoder: DecodedLength) = SafeTrim(store, { extension ->
            SongCutter { source, target, _ ->
                source.copyTo(target, overwrite = true)
                CutLength(6000, 0)
            }.takeIf { extension == "mp3" }
        }, decoder, songWrite, workDir, users) { freeBytes }.trim(ID, TrimRange(2000, 8000), 10_000)

        assertEquals(TrimProblem.VERIFY_FAILED, trimWith { null }.problem)
        assertTrue(seen.isEmpty())
        assertNull(trimWith { if (it.parentFile == workDir) 6000 else 10_000 }.problem)
        assertEquals(listOf("off $ID 0", "on 1"), seen)
    }

    /** As [trimTo], with the song's decoded length known from its waveform: the song is not decoded. */
    private fun trimKnowing(cutMs: Long, songMs: Long, range: TrimRange): TrimProblem? {
        val cutter = SongCutter { source, target, _ ->
            source.copyTo(target, overwrite = true)
            CutLength(cutMs, 0)
        }
        val decoder = DecodedLength { file ->
            assertEquals(workDir, file.parentFile) // only the cut copy is decoded
            decodeCalls++
            cutMs
        }
        return SafeTrim(store, { cutter }, decoder, songWrite, workDir) { freeBytes }.trim(ID, range, songMs) { songMs }.problem
    }

    @Test
    fun aKnownSongLengthStandsInForDecodingTheSong() {
        assertNull(trimKnowing(8000, 10_000, TrimRange(2000, null)))
        assertNull(trimKnowing(8000, 10_000, TrimRange(2000, 15_000)))
        assertEquals(2, decodeCalls)
        // Still caught: lost sound at the end, a cut padded with silence, one cut short.
        assertEquals(TrimProblem.VERIFY_FAILED, trimKnowing(25_000, 60_000, TrimRange(5000, null)))
        assertEquals(TrimProblem.VERIFY_FAILED, trimKnowing(6500, 10_000, TrimRange(2000, 8000)))
        assertEquals(TrimProblem.VERIFY_FAILED, trimKnowing(5500, 10_000, TrimRange(2000, 8000)))
    }

    /** A cutter for files that don't say how long they are; [losesMs] of the sound it keeps are lost. */
    private class MeasuringCutter(private val losesMs: Long = 0) : SongCutter {
        var keptMs = 0L

        override fun cut(source: File, target: File, range: TrimRange): CutLength = error("not asked for the length")

        override fun cut(source: File, target: File, range: TrimRange, songMs: () -> Long?): CutLength {
            val length = songMs() ?: throw TrimCutException("made up: no length")
            source.copyTo(target, overwrite = true)
            keptMs = minOf(range.endMs ?: length, length) - range.startMs - losesMs
            return CutLength(keptMs, 0)
        }
    }

    @Test
    fun aCutterThatNeedsTheLengthGetsTheDecodedOneAndIsCheckedAsStrictly() {
        fun trimWith(cutter: MeasuringCutter, songMs: Long?, range: TrimRange): SafeTrim.Outcome {
            store.bytes = original
            val decoder = DecodedLength { file ->
                decodeCalls++
                if (file.parentFile == workDir) cutter.keptMs else songMs
            }
            return SafeTrim(store, { cutter }, decoder, songWrite, workDir) { freeBytes }.trim(ID, range, 10_000)
        }
        assertEquals(SafeTrim.Outcome(null, 8000), trimWith(MeasuringCutter(), 10_000, TrimRange(2000, null)))
        assertEquals("the song and the cut copy, once each", 2, decodeCalls)
        assertNull(trimWith(MeasuringCutter(), 10_000, TrimRange(2000, 8000)).problem)
        // Sound lost at either end, and a song that is longer than the user saw.
        assertEquals(TrimProblem.VERIFY_FAILED, trimWith(MeasuringCutter(losesMs = 200), 10_000, TrimRange(2000, null)).problem)
        assertEquals(TrimProblem.VERIFY_FAILED, trimWith(MeasuringCutter(losesMs = 200), 10_000, TrimRange(2000, 8000)).problem)
        assertEquals(TrimProblem.VERIFY_FAILED, trimWith(MeasuringCutter(), 20_000, TrimRange(2000, 8000)).problem)
        assertEquals(
            SafeTrim.Outcome(TrimProblem.CUT_FAILED, reason = "made up: no length"),
            trimWith(MeasuringCutter(), null, TrimRange(2000, null)),
        )
        assertUntouchedAndClean()
    }

    @Test
    fun aCutCopyThatDoesNotDecodeLeavesTheSong() {
        val procedure = SafeTrim(store, { Mp3Cutter() }, { null }, songWrite, workDir) { freeBytes }
        assertEquals(TrimProblem.VERIFY_FAILED, procedure.trim(ID, TrimRange(2000, 8000), 6000).problem)
        assertUntouchedAndClean()
    }

    @Test
    fun aWriteThatFailsHalfwayPutsTheOldBytesBack() {
        store.failNextOverwriteHalfway = true
        assertEquals(TrimProblem.WRITE_FAILED, trim().problem)
        assertEquals(2, store.overwriteCount)
        assertUntouchedAndClean()
        assertTrue(rescued.songs.isEmpty())
    }

    @Test
    fun whenPuttingBackFailsTooTheOldFileIsRescued() {
        store.failNextOverwriteHalfway = true
        store.failAllOverwritesAfterFirst = true
        val outcome = trim()
        assertEquals(TrimProblem.RESTORE_FAILED, outcome.problem)
        assertEquals("Music/Rescued songs/song.mp3", outcome.rescuedPath)
        assertArrayEquals(original, rescued.songs["song.mp3"])
        assertTrue(workDir.listFiles().isNullOrEmpty())
        assertTrue(notesDir.listFiles().isNullOrEmpty())
    }

    @Test
    fun refusalsBeforeAnyCopy() {
        // A WMA file (its first bytes are no type the app cuts); an MP3 named .wma would be cut.
        store.displayName = "song.wma"
        store.bytes = byteArrayOf(0x30, 0x26, 0xB2.toByte(), 0x75) + ByteArray(100)
        assertEquals(TrimProblem.UNSUPPORTED_FILE_TYPE, trim().problem)
        store.displayName = "song.mp3"
        store.bytes = original
        assertEquals(TrimProblem.BAD_RANGE, trim(2000, 2500).problem)
        store.isWritable = false
        assertEquals(TrimProblem.STORAGE_NOT_WRITABLE, trim().problem)
        store.isWritable = true
        freeBytes = original.size.toLong()
        assertEquals(TrimProblem.NOT_ENOUGH_SPACE, trim().problem)
        freeBytes = Long.MAX_VALUE
        store.denyWrite = true
        assertEquals(TrimProblem.ACCESS_DENIED, trim().problem)
        store.isPresent = false
        assertEquals(TrimProblem.FILE_NOT_FOUND, trim().problem)
        assertEquals(2, decodeCalls) // only the access-denied try got as far as the checks
        assertUntouchedAndClean()
    }

    @Test
    fun aFileTheCutterCanNotReadIsACutFailure() {
        store.bytes = ByteArray(10_000)
        assertEquals(TrimProblem.CUT_FAILED, trim().problem)
        assertEquals(0, store.overwriteCount)
    }

    @Test
    fun aFileThatNeedsTooMuchMemoryIsACutFailure() {
        val cutter = SongCutter { _, _, _ -> throw OutOfMemoryError("made up") }
        val procedure = SafeTrim(store, { cutter }, { null }, songWrite, workDir) { freeBytes }
        assertEquals(TrimProblem.CUT_FAILED, procedure.trim(ID, TrimRange(2000, 8000), 6000).problem)
        assertEquals(0, store.overwriteCount)
        assertUntouchedAndClean()
    }

    @Test
    fun aDamagedFlacOrOggIsLeftAsItWas() {
        val flac = TestFlac.file(TestFlac.Format(), List(200) { 400 })
        val opus = TestOgg.join(TestOgg.opusPages(500))
        for ((name, song) in mapOf("song.flac" to flac, "song.opus" to opus)) {
            val damaged = song.copyOf(song.size - 100)
            store.displayName = name
            store.bytes = damaged
            val procedure = SafeTrim(
                store, { TrimFileTypes.cutterFor(it, Mp3Cutter()) }, { error("nothing to decode") }, songWrite, workDir,
            ) { freeBytes }
            assertEquals(TrimProblem.CUT_FAILED, procedure.trim(ID, TrimRange(2000, 8000), 6000).problem)
            assertArrayEquals(damaged, store.bytes)
        }
        assertEquals(0, store.overwriteCount)
        assertTrue(workDir.listFiles().isNullOrEmpty())
    }

    @Test
    fun anM4aNamedMp3IsCutAsAnM4aAndKeepsItsName() {
        // As some download sites save songs: AAC in an MP4 file whose name ends in .mp3.
        val m4a = byteArrayOf(0, 0, 0, 0x18) + "ftypM4A ".toByteArray() + ByteArray(4000) { 1 }
        store.bytes = m4a
        val asked = mutableListOf<String>()
        val cutter = SongCutter { source, target, _ ->
            // The MP4 cutter reads tags with TagLib, which goes by the file name.
            assertTrue(source.name.endsWith(".m4a"))
            target.writeBytes(source.readBytes().copyOf(3000))
            CutLength(6000, 0)
        }
        val procedure = SafeTrim(
            store, { asked += it; cutter.takeIf { _ -> it == "m4a" } }, { 6000L }, songWrite, workDir,
        ) { freeBytes }
        assertNull(procedure.trim(ID, TrimRange(2000, 8000), 6000).problem)
        assertEquals(listOf("m4a"), asked)
        assertEquals("song.mp3", store.displayName)
        assertArrayEquals(m4a.copyOf(3000), store.bytes)
        assertTrue(workDir.listFiles().isNullOrEmpty())
        assertTrue(notesDir.listFiles().isNullOrEmpty())
    }

    @Test
    fun aFlacWithAnId3TagBeforeItIsCutAsAFlac() {
        // Some rippers put an ID3 tag before a FLAC file's `fLaC`; the FLAC cutter skips it.
        val flac = TestMp3.id3v2("TIT2 test") + TestFlac.file(TestFlac.Format(), List(200) { 400 })
        store.displayName = "song.flac"
        store.bytes = flac
        val asked = mutableListOf<String>()
        val cutter = SongCutter { source, target, _ ->
            target.writeBytes(source.readBytes().copyOf(3000))
            CutLength(6000, 0)
        }
        val procedure = SafeTrim(
            store, { asked += it; cutter.takeIf { _ -> it == "flac" } }, { 6000L }, songWrite, workDir,
        ) { freeBytes }
        assertNull(procedure.trim(ID, TrimRange(2000, 8000), 6000).problem)
        assertEquals(listOf("flac"), asked)
        assertArrayEquals(flac.copyOf(3000), store.bytes)
        assertTrue(workDir.listFiles().isNullOrEmpty())
    }

    @Test
    fun audiobooksAndPhoneRecordingsAreNotCut() {
        // The MP4 cutter would drop an audiobook's chapter list; only a wrong name (.mp3) is cut.
        val mp4 = byteArrayOf(0, 0, 0, 0x18) + "ftypM4B ".toByteArray() + ByteArray(4000) { 1 }
        store.bytes = mp4
        val procedure = SafeTrim(
            store, { TrimFileTypes.cutterFor(it, SongCutter { _, _, _ -> error("not to be cut") }) }, { null }, songWrite, workDir,
        ) { freeBytes }
        for (name in listOf("book.m4b", "call.3gp", "call.3g2")) {
            store.displayName = name
            assertEquals(TrimProblem.UNSUPPORTED_FILE_TYPE, procedure.trim(ID, TrimRange(2000, 8000), 6000).problem)
        }
        assertArrayEquals(mp4, store.bytes)
    }

    @Test
    fun anMp3NamedM4aIsCutAsAnMp3() {
        store.displayName = "song.m4a"
        assertNull(trim().problem)
        assertTrue(store.bytes.size < original.size)
    }

    private companion object {
        const val ID = 42L

        /** What the 400 frames of the test song play. */
        const val SONG_MS = 400L * 1152 * 1000 / 44100
    }
}
