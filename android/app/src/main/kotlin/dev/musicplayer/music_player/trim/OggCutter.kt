package dev.musicplayer.music_player.trim

import java.io.BufferedOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.OutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.FileChannel

/**
 * Cuts an Ogg file with one Vorbis or Opus stream by keeping whole packets, without encoding them
 * again. The header pages (with the tags and the cover) are copied as they are; the kept packets
 * go into new pages with times counted from the new start.
 * - Opus: exact at both ends. The file keeps at least 80 ms before the start for the decoder
 *   to settle, and the pre-skip in its first page tells players not to play them.
 * - Vorbis: exact at the end; the start lands on the packet edge at or before the chosen time
 *   (at most 1024 samples, 23 ms, in usual files). The first kept packet gives no sound itself:
 *   the next one needs it.
 * The written file is read again and compared before it is handed back.
 */
class OggCutter : CheckingSongCutter {

    /** The packets to write, and the times for them (see [OggLayout]). */
    private class Plan(
        val packets: IntRange,
        /** The decoded sample of the old file that is the first one of the new file. */
        val decodedStart: Long,
        val preSkip: Int,
        val firstGranule: Long,
        val soundEnd: Long,
    ) {
        val playedSamples: Long get() = soundEnd - decodedStart - preSkip
    }

    override fun canCut(channel: FileChannel): Boolean =
        isReadable { OggLayout.read(channel.mapWhole()) }

    override fun cut(source: File, target: File, range: TrimRange): CutLength {
        val bytes = source.mapWhole()
        val layout = OggLayout.read(bytes)
        val plan = plan(layout, range)
        FileOutputStream(target).use { file ->
            val out = BufferedOutputStream(file)
            writeHeaderPages(bytes, layout, plan, out)
            writeSound(layout, plan, out)
            out.flush()
            file.fd.sync()
        }
        check(layout, plan, OggLayout.read(target.mapWhole()))
        val sampleRate = layout.codec.sampleRate
        return CutLength(
            plan.playedSamples * MS_PER_SECOND / sampleRate,
            precisionMs = layout.codec.startPrecision * MS_PER_SECOND / sampleRate,
            songMs = layout.playedSamples * MS_PER_SECOND / sampleRate,
        )
    }

    private fun plan(layout: OggLayout, range: TrimRange): Plan {
        val codec = layout.codec
        fun sampleAt(ms: Long) = codec.preSkip + ms * codec.sampleRate / MS_PER_SECOND
        val start = sampleAt(range.startMs)
        val end = range.endMs?.let(::sampleAt)?.coerceAtMost(layout.soundEnd) ?: layout.soundEnd
        if ((end - start) * MS_PER_SECOND < TrimRange.MIN_KEPT_MS * codec.sampleRate) {
            throw TrimTooShortException()
        }
        val lastPacket = firstIndex(layout.packetCount) { layout.samplesAfter[it] >= end }
        return when (codec) {
            is OpusCodec -> {
                val decodeFrom = (start - OpusCodec.PRE_ROLL).coerceAtLeast(0)
                // The packet that holds the sample to decode from.
                val firstPacket =
                    firstIndex(layout.packetCount) { layout.samplesAfter[it] > decodeFrom }
                val decodedStart = if (firstPacket == 0) 0 else layout.samplesAfter[firstPacket - 1]
                Plan(
                    firstPacket..lastPacket,
                    decodedStart,
                    (start - decodedStart).toInt(),
                    firstGranule = 0,
                    end,
                )
            }
            is VorbisCodec -> {
                val firstPacket =
                    firstIndex(layout.packetCount) { layout.samplesAfter[it] > start } - 1
                // With the old start kept, what players skip there stays skipped.
                val firstGranule = if (firstPacket == 0) layout.firstGranule.coerceAtMost(0) else 0
                Plan(
                    firstPacket..lastPacket,
                    layout.samplesAfter[firstPacket],
                    preSkip = 0,
                    firstGranule,
                    end,
                )
            }
        }
    }

    /** The first index where [isReached] is true; it stays true from there on. */
    private fun firstIndex(count: Int, isReached: (Int) -> Boolean): Int {
        var low = 0
        var high = count
        while (low < high) {
            val middle = (low + high) / 2
            if (isReached(middle)) high = middle else low = middle + 1
        }
        return low
    }

    private fun writeHeaderPages(
        bytes: ByteBuffer,
        layout: OggLayout,
        plan: Plan,
        out: OutputStream,
    ) {
        val firstPage = OggPage.read(bytes, 0)
        val idPage = bytes.copyOf(0, firstPage.end)
        if (plan.preSkip != layout.codec.preSkip) {
            ByteBuffer.wrap(idPage).order(ByteOrder.LITTLE_ENDIAN)
                .putShort(firstPage.bodyStart + OpusCodec.PRE_SKIP_OFFSET, plan.preSkip.toShort())
            OggPage.writeCrc(idPage)
        }
        out.write(idPage)
        out.write(bytes.copyOf(firstPage.end, layout.headerPagesEnd))
    }

    private fun writeSound(layout: OggLayout, plan: Plan, out: OutputStream) {
        val pages = OggPageWriter(
            out, layout.serial, layout.headerPageCount, layout.codec.sampleRate / PAGES_PER_SECOND,
        )
        for (index in plan.packets) {
            val isLast = index == plan.packets.last
            val endSample = if (isLast) plan.soundEnd else layout.samplesAfter[index]
            pages.add(
                layout.packet(index), endSample - plan.decodedStart + plan.firstGranule, isLast,
            )
        }
    }

    /** The written file, read as a new one: the same tags and packets, and the right length. */
    private fun check(old: OggLayout, plan: Plan, new: OggLayout) {
        val hasSameTags = old.headerPackets.indices.drop(1)
            .all { old.headerPackets[it].contentEquals(new.headerPackets[it]) }
        val hasSamePackets = new.packetCount == plan.packets.count() &&
            plan.packets.all { old.packet(it).contentEquals(new.packet(it - plan.packets.first)) }
        val hasRightLength =
            new.playedSamples == plan.playedSamples && new.codec.preSkip == plan.preSkip
        if (!hasSameTags || !hasSamePackets || !hasRightLength) {
            throw TrimCutException("The new file is not as planned")
        }
    }

    private companion object {
        const val MS_PER_SECOND = 1000L
        const val PAGES_PER_SECOND = 2L
    }
}
