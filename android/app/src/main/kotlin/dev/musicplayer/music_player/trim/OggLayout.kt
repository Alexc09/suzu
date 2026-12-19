package dev.musicplayer.music_player.trim

import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import kotlin.math.abs

/**
 * An Ogg file with one Vorbis or Opus stream: its header packets and every sound packet. Times
 * are in decoded samples, counted from the first sample a decoder gives.
 */
internal class OggLayout private constructor(
    private val bytes: ByteBuffer,
    val codec: OggCodec,
    val serial: Int,
    val headerPackets: List<ByteArray>,
    /** The header packets fill the pages before this offset; the sound starts on a new page. */
    val headerPagesEnd: Int,
    val headerPageCount: Int,
    private val packets: Packets,
    /** Decoded samples up to and with each sound packet. */
    val samplesAfter: LongArray,
    /** The time on the first page minus the samples before it: 0 in most files. */
    val firstGranule: Long,
    /** Where the sound ends: the last packet may hold more samples than are played. */
    val soundEnd: Long,
) {
    val packetCount: Int get() = samplesAfter.size
    val playedSamples: Long get() = soundEnd - codec.preSkip

    fun packet(index: Int): ByteArray = packets.bytesOf(index + headerPackets.size, bytes)

    /** Where each packet of the file is. A packet can be in pieces, on pages that follow. */
    private class Packets {
        private val pieceStarts = IntList()
        private val pieceEnds = IntList()
        private val firstPieces = IntList()
        private var isOpen = false
        var count = 0
            private set
        val hasOpenPacket: Boolean get() = isOpen

        fun addPiece(from: Int, to: Int, isPacketEnd: Boolean) {
            if (!isOpen) firstPieces.add(pieceStarts.size)
            pieceStarts.add(from)
            pieceEnds.add(to)
            isOpen = !isPacketEnd
            if (isPacketEnd) count++
        }

        fun bytesOf(index: Int, bytes: ByteBuffer): ByteArray {
            val out = ByteArrayOutputStream()
            val piecesEnd =
                if (index + 1 < firstPieces.size) firstPieces[index + 1] else pieceStarts.size
            for (piece in firstPieces[index] until piecesEnd) {
                out.write(bytes.copyOf(pieceStarts[piece], pieceEnds[piece]))
            }
            return out.toByteArray()
        }

        fun startOf(index: Int, bytes: ByteBuffer): OggCodec.PacketStart {
            val piece = firstPieces[index]
            val at = pieceStarts[piece]
            val size = pieceEnds[piece] - at
            // Two bytes are always in the first piece: only a piece of 255 or more goes on.
            if (size == 0) throw TrimCutException("An empty packet")
            fun byteAt(offset: Int) =
                if (offset < size) bytes.get(at + offset).toInt() and 0xFF else 0
            return OggCodec.PacketStart(byteAt(0), byteAt(1))
        }
    }

    /** Where a page ends, the packets that end up to there, and the page's time. */
    private class PageEnd(
        val offset: Int,
        val packetCount: Int,
        val granule: Long,
        val isPacketOpen: Boolean,
    )

    companion object {
        /** How far a page's time may be off: files made from WebM have times rounded to 1 ms. */
        private const val GRANULE_TOLERANCE_MS = 1

        /** The latest time (in ms) a stream may start at, as left by a cut in another program. */
        private const val LATEST_START_MS = 100

        /**
         * Reads all of [bytes]. Throws [TrimCutException] for a damaged or cut-off file, for more
         * than one stream (a chain or a mix) and for times that don't match the sound.
         */
        fun read(bytes: ByteBuffer): OggLayout {
            val packets = Packets()
            val pages = ArrayList<PageEnd>()
            val serial = readPages(bytes, packets, pages)
            val headerCount = OggCodec.headerPacketCount(packets.bytesOf(0, bytes))
            val headerPages = pages.indexOfFirst { it.packetCount >= headerCount } + 1
            val headerEnd =
                pages.getOrNull(headerPages - 1) ?: throw TrimCutException("Headers are missing")
            if (pages[0].packetCount != 1 || headerEnd.packetCount != headerCount ||
                headerEnd.isPacketOpen
            ) {
                throw TrimCutException("The sound does not start on its own page")
            }
            val headerPackets = List(headerCount) { packets.bytesOf(it, bytes) }
            val codec = OggCodec.from(headerPackets)
            val samplesAfter = LongArray(packets.count - headerCount)
            if (samplesAfter.isEmpty()) throw TrimCutException("No sound")
            var before: OggCodec.PacketStart? = null
            var samples = 0L
            for (i in samplesAfter.indices) {
                val start = packets.startOf(headerCount + i, bytes)
                samples += codec.samplesOf(start, before)
                samplesAfter[i] = samples
                before = start
            }
            val soundPages = pages.drop(headerPages)
            val firstGranule = firstGranule(codec, soundPages, headerCount, samplesAfter)
            val soundEnd = soundEnd(codec, soundPages, headerCount, samplesAfter, firstGranule)
            return OggLayout(
                bytes,
                codec,
                serial,
                headerPackets,
                headerPagesEnd = headerEnd.offset,
                headerPageCount = headerPages,
                packets,
                samplesAfter,
                firstGranule,
                soundEnd,
            )
        }

        private fun readPages(
            bytes: ByteBuffer,
            packets: Packets,
            pages: MutableList<PageEnd>,
        ): Int {
            var serial = 0
            var position = 0
            var isLast = false
            while (position < bytes.limit()) {
                if (isLast) throw TrimCutException("More after the last page")
                val page = OggPage.read(bytes, position)
                val isFirst = pages.isEmpty()
                if (isFirst) serial = page.serial
                val isStart = page.flags and OggPageFields.FLAG_FIRST != 0
                if (page.serial != serial || isStart != isFirst) {
                    throw TrimCutException("More than one stream")
                }
                val isContinued = page.flags and OggPageFields.FLAG_CONTINUED != 0
                if (page.sequence != pages.size || isContinued != packets.hasOpenPacket) {
                    throw TrimCutException("A page is missing before page ${page.sequence}")
                }
                addPackets(page, packets)
                isLast = page.flags and OggPageFields.FLAG_LAST != 0
                position = page.end
                pages += PageEnd(position, packets.count, page.granule, packets.hasOpenPacket)
            }
            if (!isLast || packets.hasOpenPacket) {
                throw TrimCutException("The end of the file is missing")
            }
            return serial
        }

        private fun addPackets(page: OggPage, packets: Packets) {
            var from = page.bodyStart
            var to = from
            for (segment in page.segments) {
                to += segment
                if (segment < OggPageFields.FULL_SEGMENT) {
                    packets.addPiece(from, to, isPacketEnd = true)
                    from = to
                }
            }
            if (page.segments.lastOrNull() == OggPageFields.FULL_SEGMENT) {
                packets.addPiece(from, to, isPacketEnd = false)
            }
        }

        private fun firstGranule(
            codec: OggCodec,
            pages: List<PageEnd>,
            headerCount: Int,
            samplesAfter: LongArray,
        ): Long {
            val first = pages.first { it.packetCount > headerCount }
            // On a page that is also the last, an early time means a shorter end.
            if (first === pages.last()) return 0
            val offset = first.granule - samplesAfter[first.packetCount - headerCount - 1]
            val earliest =
                -codec.longestNegativeStart - codec.sampleRate * GRANULE_TOLERANCE_MS / 1000
            val latest = codec.sampleRate * LATEST_START_MS / 1000
            if (offset !in earliest..latest) {
                throw TrimCutException("The stream does not start at 0")
            }
            return offset
        }

        private fun soundEnd(
            codec: OggCodec,
            pages: List<PageEnd>,
            headerCount: Int,
            samplesAfter: LongArray,
            firstGranule: Long,
        ): Long {
            val tolerance = codec.sampleRate * GRANULE_TOLERANCE_MS / 1000
            fun samplesAt(page: PageEnd) =
                samplesAfter.getOrElse(page.packetCount - headerCount - 1) { 0L }
            var endBefore = 0L
            var packetsBefore = headerCount
            for (page in pages.dropLast(1)) {
                if (page.packetCount == packetsBefore) continue
                if (abs(page.granule - firstGranule - samplesAt(page)) > tolerance) {
                    throw TrimCutException("Page times don't match the sound")
                }
                endBefore = samplesAt(page)
                packetsBefore = page.packetCount
            }
            val last = pages.last()
            val end = last.granule - firstGranule
            if (end < endBefore - tolerance || end > samplesAt(last) + tolerance) {
                throw TrimCutException("The last page's time doesn't match the sound")
            }
            return end.coerceAtMost(samplesAt(last))
        }
    }
}

/** A growing list of plain ints: a song of hours has hundreds of thousands of packets. */
private class IntList {
    private var values = IntArray(1024)
    var size = 0
        private set

    fun add(value: Int) {
        if (size == values.size) values = values.copyOf(size * 2)
        values[size++] = value
    }

    operator fun get(index: Int): Int = values[index]
}
