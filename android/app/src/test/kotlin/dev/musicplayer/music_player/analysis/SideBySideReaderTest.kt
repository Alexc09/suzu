package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import java.util.Random
import java.util.concurrent.atomic.AtomicInteger
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** Songs read side by side against the same songs read from start to end, sample by sample. */
@RunWith(RobolectricTestRunner::class)
class SideBySideReaderTest {
    private val problems = ArrayList<String>()

    /**
     * A made-up stereo song of [packets] packets, decoded as a platform decoder does it: a jump lands
     * on a packet's start (or [landsLateUs] after it), the first [delayFrames] frames after every
     * start are dropped, and the first [settlePackets] packets after a jump sound wrong. After a jump
     * every packet may give the sound of [lateByPackets] packets before it. [silenceUs] is silent.
     */
    private open class FakeSong(
        val packets: Int,
        val delayFrames: Int = 0,
        val settlePackets: Int = 0,
        val landsLateUs: Long = 0,
        val brokenPacket: Int? = null,
        val lateByPackets: Int = 0,
        val silenceUs: LongRange = LongRange.EMPTY,
        val canJump: Boolean = true,
    ) : SectionSource {
        val decodedPackets = AtomicInteger()
        val open = AtomicInteger()
        val mostOpen = AtomicInteger()

        fun timeOf(packet: Int) = packet * FRAMES * 1_000_000L / RATE

        /** The time and the sample rate that the file gives a packet; a broken file gives wrong ones. */
        open fun saidTimeOf(packet: Int) = timeOf(packet)
        open fun saidRateOf(packet: Int) = RATE

        override fun read(fromUs: Long, isStopped: () -> Boolean, onChunk: (DecodedChunk) -> Boolean) {
            mostOpen.accumulateAndGet(open.incrementAndGet(), ::maxOf)
            try {
                val target = if (fromUs > 0 && canJump) fromUs + landsLateUs else 0
                val first = (0 until packets).lastOrNull { timeOf(it) <= target } ?: 0
                var toDrop = delayFrames
                val reused = FloatArray(FRAMES * 2)
                for (packet in first until packets) {
                    if (isStopped()) throw AudioDecodeException("Stopped")
                    if (packet == brokenPacket && first > 0) throw AudioDecodeException("broken packet")
                    decodedPackets.incrementAndGet()
                    val heardPacket = if (first > 0) packet - lateByPackets else packet
                    val random = Random(heardPacket.toLong())
                    val isSilent = timeOf(heardPacket) in silenceUs
                    val all = FloatArray(FRAMES * 2) { if (isSilent) 0f else random.nextFloat() - 0.5f }
                    if (first > 0 && packet < first + settlePackets) all[7] += 0.001f
                    val dropped = minOf(toDrop, FRAMES)
                    toDrop -= dropped
                    if (dropped == FRAMES) continue
                    all.copyInto(reused, 0, dropped * 2)
                    if (!onChunk(DecodedChunk(saidTimeOf(packet), reused, FRAMES - dropped, 2, saidRateOf(packet)))) return
                }
            } finally {
                open.decrementAndGet()
            }
        }
    }

    /** What reaches the callbacks: chunk sizes and every sample. */
    private class Heard {
        val formats = ArrayList<DecodedFormat>()
        val sizes = ArrayList<Int>()
        val samples = ArrayList<Float>()
        val mono = ArrayList<Float>()
        val sender = ChunkSender(
            { formats += it },
            { chunk, count -> for (i in 0 until count) mono += chunk[i] },
            { chunk, frames, channels ->
                sizes += frames
                for (i in 0 until frames * channels) samples += chunk[i]
            },
        )
    }

    private fun readWhole(song: FakeSong, into: Heard = Heard()) = into.also { heard ->
        heard.sender.skipWhatWasSent()
        song.read(0, { false }) { chunk ->
            heard.sender.sendFormat(chunk.sampleRate, song.timeOf(song.packets))
            heard.sender.send(chunk)
            true
        }
    }

    /** As [AudioDecoder] reads it: side by side, then from start to end when that did not work out. */
    private fun readSideBySide(song: FakeSong, declaredUs: Long = song.timeOf(song.packets)): Pair<Heard, Boolean> {
        val heard = Heard()
        val isWhole = SideBySideReader(song, DECODERS, SECTION_US).read(declaredUs, { problems += it }) { chunk ->
            heard.sender.sendFormat(chunk.sampleRate, song.timeOf(song.packets))
            heard.sender.send(chunk)
        }
        assertEquals("No decoder is left open", 0, song.open.get())
        if (!isWhole) readWhole(song, heard)
        return heard to isWhole
    }

    private fun assertSame(song: FakeSong, heard: Heard) {
        val whole = readWhole(song)
        assertEquals(whole.formats, heard.formats)
        assertEquals(whole.samples.size, heard.samples.size)
        assertTrue(whole.samples == heard.samples)
        assertTrue(whole.mono == heard.mono)
    }

    @Test
    fun theChunksAreThoseOfOneRead() {
        val song = FakeSong(packets = 1700)
        val (heard, isWhole) = readSideBySide(song)

        assertTrue("$problems", isWhole)
        assertSame(song, heard)
        assertEquals(readWhole(song).sizes, heard.sizes)
        assertTrue("${song.mostOpen.get()} decoders", song.mostOpen.get() in 2..DECODERS)
    }

    @Test
    fun theEncodersDelayIsDroppedOnlyAtTheSongsStart() {
        val song = FakeSong(packets = 1700, delayFrames = 2112)
        val (heard, isWhole) = readSideBySide(song)

        assertTrue("$problems", isWhole)
        assertSame(song, heard)
    }

    @Test
    fun aDecoderThatSettlesBeforeItsSectionIsUsed() {
        val song = FakeSong(packets = 1000, settlePackets = 20)
        val (heard, isWhole) = readSideBySide(song)

        assertTrue("$problems", isWhole)
        assertSame(song, heard)
    }

    @Test
    fun aDecoderThatHasNotSettledIsNoticedAndTheSongReadFromStartToEnd() {
        val song = FakeSong(packets = 1000, settlePackets = 45)
        val (heard, isWhole) = readSideBySide(song)

        assertFalse(isWhole)
        assertEquals(listOf("Section 2 of 5 does not join the one before"), problems)
        assertSame(song, heard)
    }

    @Test
    fun aJumpThatLandsTooLateIsNoticed() {
        val song = FakeSong(packets = 1000, landsLateUs = SideBySideReader.SETTLE_US + 100_000)
        val (heard, isWhole) = readSideBySide(song)

        assertFalse(isWhole)
        assertSame(song, heard)
    }

    @Test
    fun aFileThatCanOnlyJumpToItsStartIsNotDecodedAgainForEverySection() {
        val song = FakeSong(packets = 1700, canJump = false)
        val (heard, isWhole) = readSideBySide(song)
        val decoded = song.decodedPackets.get()

        assertFalse(isWhole)
        assertTrue("$problems", problems.single().contains("jump landed"))
        assertTrue("$decoded packets decoded", decoded < 1.5 * song.packets)
        assertSame(song, heard)
    }

    @Test
    fun aLateDecoderIsNoticedAlsoWhenTheJoinIsSilent() {
        val song = FakeSong(packets = 1000, lateByPackets = 1, silenceUs = SECTION_US - 500_000..SECTION_US + 500_000)
        val (heard, isWhole) = readSideBySide(song)

        assertFalse(isWhole)
        assertEquals(listOf("Section 2 of 5 does not join the one before"), problems)
        assertSame(song, heard)
    }

    @Test
    fun aShortSilenceAtAJoinKeepsTheSongSideBySide() {
        val song = FakeSong(packets = 1000, silenceUs = SECTION_US - 500_000..SECTION_US + 1_500_000)
        val (heard, isWhole) = readSideBySide(song)

        assertTrue("$problems", isWhole)
        assertSame(song, heard)
    }

    @Test
    fun aLongSilenceAtAJoinIsNoProofAndTheRestComesFromOneRead() {
        for (lateByPackets in 0..1) {
            problems.clear()
            val silenceUs = SECTION_US - 500_000..SECTION_US + SideBySideReader.LONGEST_JOIN_US + 500_000
            val song = FakeSong(packets = 1000, lateByPackets = lateByPackets, silenceUs = silenceUs)
            val (heard, isWhole) = readSideBySide(song)

            assertFalse(isWhole)
            assertTrue("$problems", problems.single().contains("silent"))
            assertSame(song, heard)
        }
    }

    @Test
    fun aSongThatEndsInSilenceIsReadWhole() {
        val song = FakeSong(packets = 1000, silenceUs = 18_000_000L..Long.MAX_VALUE)
        val (heard, isWhole) = readSideBySide(song)

        assertTrue("$problems", isWhole)
        assertSame(song, heard)
    }

    @Test
    fun aSectionThatFailsGivesTheRestFromOneRead() {
        val song = FakeSong(packets = 1700, brokenPacket = 900)
        val (heard, isWhole) = readSideBySide(song)

        assertFalse(isWhole)
        assertTrue("$problems", problems.single().contains("broken packet"))
        assertSame(song, heard)
    }

    @Test
    fun aSongShorterOrLongerThanItSaysIsReadWhole() {
        val song = FakeSong(packets = 1000)
        val end = song.timeOf(song.packets)
        for (declaredUs in listOf(end / 3, end * 3 / 4, end - 1, end + 1, end * 5 / 4, end * 3)) {
            assertSame(song, readSideBySide(song, declaredUs).first)
        }
    }

    /** [song] is refused side by side with [problem], still read whole, and the next song is read as ever. */
    private fun assertReadFromStartToEnd(song: FakeSong, problem: String) {
        val (heard, isWhole) = readSideBySide(song)
        assertFalse(isWhole)
        assertTrue("$problems", problems.single().contains(problem))
        assertSame(song, heard)

        val next = FakeSong(packets = 1700)
        val (nextHeard, isNextWhole) = readSideBySide(next)
        assertTrue(isNextWhole)
        assertSame(next, nextHeard)
    }

    @Test
    fun timesThatStandStillAreRefused() = assertReadFromStartToEnd(
        object : FakeSong(packets = 1700) {
            override fun saidTimeOf(packet: Int) = timeOf(minOf(packet, 100))
        },
        "do not go forward",
    )

    @Test
    fun timesThatGoBackAreRefused() = assertReadFromStartToEnd(
        object : FakeSong(packets = 1700) {
            override fun saidTimeOf(packet: Int) = timeOf(if (packet < 700) packet else packet - 600)
        },
        "do not go forward",
    )

    @Test
    fun aSongWhereEveryPacketHasTheStartsTimeDoesNotFillTheMemory() = assertReadFromStartToEnd(
        object : FakeSong(packets = 1700) {
            override fun saidTimeOf(packet: Int) = 0L
        },
        "longer than the song says",
    )

    @Test
    fun aChangeOfTheSampleRateMidSongIsRefused() = assertReadFromStartToEnd(
        object : FakeSong(packets = 1700) {
            override fun saidRateOf(packet: Int) = if (packet < 700) RATE else 48_000
        },
        "sample rate or channels change",
    )

    @Test
    fun severalPacketsInThePreSkipAreFine() {
        val song = object : FakeSong(packets = 1700) {
            override fun saidTimeOf(packet: Int) = if (packet == 0) 0L else maxOf(1L, timeOf(packet - 5))
        }
        val (heard, isWhole) = readSideBySide(song, declaredUs = song.timeOf(1695))
        assertTrue("$problems", isWhole)
        assertSame(song, heard)
    }

    @Test
    fun anErrorOfTheListenerComesThroughAndClosesTheDecoders() {
        val song = FakeSong(packets = 1700)
        var chunks = 0
        assertThrows(SongTooShortException::class.java) {
            SideBySideReader(song, DECODERS, SECTION_US).read(song.timeOf(song.packets), { problems += it }) {
                if (++chunks == 300) throw SongTooShortException("stop")
            }
        }
        assertEquals(0, song.open.get())
        assertEquals(emptyList<String>(), problems)
    }

    @Test
    fun decodersWaitForASlowListener() {
        val latest = AtomicInteger()
        val song = object : FakeSong(packets = 4000) {
            override fun read(fromUs: Long, isStopped: () -> Boolean, onChunk: (DecodedChunk) -> Boolean) =
                super.read(fromUs, isStopped) { chunk ->
                    latest.accumulateAndGet((chunk.timeUs / SECTION_US).toInt(), ::maxOf)
                    onChunk(chunk)
                }
        }
        SideBySideReader(song, DECODERS, SECTION_US).read(song.timeOf(song.packets), { problems += it }) { chunk ->
            val section = (chunk.timeUs / SECTION_US).toInt()
            if (chunk.timeUs % SECTION_US < 30_000) Thread.sleep(20)
            // At most the sections after this one that may wait, plus the next one's join.
            assertTrue("${latest.get()} while hearing $section", latest.get() <= section + DECODERS + 2)
        }
        assertEquals(emptyList<String>(), problems)
    }

    @Test
    fun theAnalysisOfASongReadSideBySideIsTheSame() {
        val song = FakeSong(packets = 1700, delayFrames = 1024, settlePackets = 10)
        val context: Context = ApplicationProvider.getApplicationContext()
        fun analyse(isSideBySide: Boolean): AnalysedSong {
            val decoder = object : AudioDecoder(context, mp3 = null) {
                override fun decodeWithMediaCodec(
                    uri: Uri,
                    onFormat: (DecodedFormat) -> Unit,
                    onMono: (FloatArray, Int) -> Unit,
                    onInterleaved: InterleavedChunk?,
                ): Int {
                    val sender = ChunkSender(onFormat, onMono, onInterleaved)
                    val durationUs = song.timeOf(song.packets)
                    val send = { chunk: DecodedChunk ->
                        sender.sendFormat(chunk.sampleRate, durationUs)
                        sender.send(chunk)
                    }
                    if (isSideBySide) {
                        assertTrue(SideBySideReader(song, DECODERS, SECTION_US).read(durationUs, { problems += it }, send))
                    } else {
                        song.read(0, { false }) { send(it).let { true } }
                    }
                    return sender.sampleRate
                }
            }
            return SongAnalyser(decoder, lazyOf(FakePatchModels()), tempoKeyDetector = SumOfSamples)
                .analyse(Uri.parse("content://song/1"), setOf(SongPart.TAGS, SongPart.TEMPO_KEY, SongPart.LOUDNESS))
        }
        val one = analyse(isSideBySide = false)
        val several = analyse(isSideBySide = true)

        assertTrue(one.tags!!.embedding.contentEquals(several.tags!!.embedding))
        assertEquals(one.tags.styles, several.tags.styles)
        assertEquals(one.tags.instrumentScores, several.tags.instrumentScores)
        assertEquals(one.extras, several.extras)
        assertEquals(emptyMap<SongPart, String>(), several.failedParts)
    }

    /** Gives a "BPM" that changes with any sample. */
    private object SumOfSamples : TempoKeyDetector {
        override val version = 1
        override fun detect(monoSamples: FloatArray, count: Int, sampleRate: Int): TempoKey {
            var sum = 0.0
            for (i in 0 until count) sum = sum * 0.999 + monoSamples[i]
            return TempoKey(sum, 3.0, "C major", 0.8)
        }
    }

    private companion object {
        const val FRAMES = 1024
        const val RATE = 44_100
        const val DECODERS = 3
        const val SECTION_US = 4_000_000L
    }
}
