package dev.musicplayer.music_player.trim

import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * Made-up Ogg Opus files (the sound packets hold their own number, no real sound), and a reader
 * for any Ogg file that does not use the app's own code.
 */
object TestOgg {
    const val RATE = 48_000
    const val PRE_SKIP = 312
    const val PACKET_SAMPLES = 960
    private const val SERIAL = 77
    private const val PACKETS_PER_PAGE = 50

    class Page(
        val flags: Int,
        val granule: Long,
        val serial: Int,
        val sequence: Int,
        val segments: List<Int>,
        val body: ByteArray,
    )

    fun page(
        flags: Int,
        granule: Long,
        sequence: Int,
        segments: List<Int>,
        body: ByteArray,
        serial: Int = SERIAL,
    ): ByteArray {
        val page = ByteBuffer.allocate(27 + segments.size + body.size)
            .order(ByteOrder.LITTLE_ENDIAN)
            .put("OggS".toByteArray()).put(0).put(flags.toByte())
            .putLong(granule).putInt(serial).putInt(sequence).putInt(0)
            .put(segments.size.toByte()).put(ByteArray(segments.size) { segments[it].toByte() })
            .put(body)
        page.putInt(22, crc(page.array()))
        return page.array()
    }

    fun opusHead(): ByteArray = ByteBuffer.allocate(19).order(ByteOrder.LITTLE_ENDIAN)
        .put("OpusHead".toByteArray()).put(1).put(2)
        .putShort(PRE_SKIP.toShort()).putInt(44_100).putShort(0).put(0).array()

    /** Tags with a cover big enough for two pages. */
    val opusTags: ByteArray = "OpusTags".toByteArray() + ByteArray(70_000) { (it * 7).toByte() }

    /** Packet [number]: one 20 ms frame. Every 100th is too long for one segment. */
    fun opusPacket(number: Int): ByteArray {
        val content = ByteBuffer.allocate(if (number % 100 == 0) 600 else 40).putInt(number)
        return byteArrayOf(0xFC.toByte()) + content.array()
    }

    fun headerPages(): List<ByteArray> = listOf(
        page(2, 0, 0, listOf(19), opusHead()),
        page(0, -1, 1, List(255) { 255 }, opusTags.copyOf(255 * 255)),
        opusTags.drop(255 * 255).toByteArray().let { page(1, 0, 2, segmentsOf(it.size), it) },
    )

    /** The pages of a song with [packets] sound packets; [granuleOf] changes the page times. */
    fun opusPages(packets: Int, granuleOf: (Long) -> Long = { it }): List<ByteArray> {
        val sound = (0 until packets).chunked(PACKETS_PER_PAGE).mapIndexed { i, numbers ->
            val body = numbers.map(::opusPacket)
            val isLast = numbers.last() == packets - 1
            // The last packet is half used.
            val granule =
                (numbers.last() + 1L) * PACKET_SAMPLES - if (isLast) PACKET_SAMPLES / 2 else 0
            val flags = if (isLast) 4 else 0
            page(
                flags,
                granuleOf(granule),
                3 + i,
                body.flatMap { segmentsOf(it.size) },
                body.reduce(ByteArray::plus),
            )
        }
        return headerPages() + sound
    }

    fun join(pages: List<ByteArray>): ByteArray =
        ByteArrayOutputStream().apply { pages.forEach(::write) }.toByteArray()

    private fun segmentsOf(size: Int) = List(size / 255) { 255 } + size % 255

    /** All pages of [file]; fails on a wrong checksum or anything between pages. */
    fun pagesOf(file: ByteArray): List<Page> {
        val pages = ArrayList<Page>()
        var at = 0
        while (at < file.size) {
            val bytes =
                ByteBuffer.wrap(file, at, file.size - at).slice().order(ByteOrder.LITTLE_ENDIAN)
            check(String(file, at, 4) == "OggS")
            val segments =
                List(bytes.get(26).toInt() and 0xFF) { bytes.get(27 + it).toInt() and 0xFF }
            val bodyStart = at + 27 + segments.size
            val end = bodyStart + segments.sum()
            val page = file.copyOfRange(at, end)
            val crc = bytes.getInt(22)
            page.fill(0, 22, 26)
            check(crc(page) == crc)
            pages += Page(
                bytes.get(5).toInt(),
                bytes.getLong(6),
                bytes.getInt(14),
                bytes.getInt(18),
                segments,
                file.copyOfRange(bodyStart, end),
            )
            at = end
        }
        return pages
    }

    fun packetsOf(pages: List<Page>): List<ByteArray> {
        val packets = ArrayList<ByteArray>()
        val open = ByteArrayOutputStream()
        for (page in pages) {
            var at = 0
            for (segment in page.segments) {
                open.write(page.body, at, segment)
                at += segment
                if (segment < 255) {
                    packets += open.toByteArray()
                    open.reset()
                }
            }
        }
        return packets
    }

    /** One bit at a time, unlike the app's table. */
    private fun crc(page: ByteArray): Int {
        var crc = 0
        for (byte in page) {
            crc = crc xor (byte.toInt() shl 24)
            repeat(8) { crc = if (crc < 0) (crc shl 1) xor 0x04C11DB7 else crc shl 1 }
        }
        return crc
    }
}
