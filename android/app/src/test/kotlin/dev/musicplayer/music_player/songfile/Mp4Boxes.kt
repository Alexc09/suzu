package dev.musicplayer.music_player.songfile

import java.nio.ByteBuffer

/** Reads an M4A with one track as the MP4 standard says, without the code that wrote it. Fails when a box is missing. */
class Mp4Boxes(private val bytes: ByteArray) {
    /** From its [start], after the size and the name. */
    private class Box(val name: String, val start: Int, val end: Int)

    private val moov = childrenOf(0, bytes.size).single { it.name == "moov" }

    val sampleRateHz = box("trak", "mdia", "mdhd").getInt(4 + 8).also { check(box("trak", "mdia", "mdhd").get(0).toInt() == 0) }
    val mediaLength = box("trak", "mdia", "mdhd").getInt(4 + 12).toLong()
    val movieTimescale = box("mvhd").also { check(it.get(0).toInt() == 0) }.getInt(4 + 8)
    val movieLength = box("mvhd").getInt(4 + 12).toLong()
    val trackLength = box("trak", "tkhd").also { check(it.get(0).toInt() == 0) }.getInt(4 + 16).toLong()

    /** Length in the movie's timescale and start in the track's one, of each edit. Empty without an edit list. */
    val edits: List<Pair<Long, Long>> = if ("edts" !in childNames("trak")) emptyList() else box("trak", "edts", "elst").let { elst ->
        val isLong = elst.get(0).toInt() == 1
        elst.position(4)
        List(elst.getInt()) {
            val edit = if (isLong) elst.getLong() to elst.getLong() else elst.getInt().toLong() to elst.getInt().toLong()
            assertRate(elst.getInt())
            edit
        }
    }

    /** Of each packet, in frames. */
    val lengths: List<Int> = sampleTable("stts").let { stts ->
        List(stts.getInt()) { List(stts.getInt()) { 0 } to stts.getInt() }.flatMap { (packets, frames) -> packets.map { frames } }
    }

    val packets: List<ByteArray> by lazy {
        val stsz = sampleTable("stsz")
        val sameSize = stsz.getInt()
        val sizes = List(stsz.getInt()) { if (sameSize != 0) sameSize else stsz.getInt() }
        val isLong = childNames("trak", "mdia", "minf", "stbl").contains("co64")
        val offsets = sampleTable(if (isLong) "co64" else "stco").let { table -> List(table.getInt()) { if (isLong) table.getLong() else table.getInt().toLong() } }
        val stsc = sampleTable("stsc")
        val runs = List(stsc.getInt()) { Triple(stsc.getInt(), stsc.getInt(), stsc.getInt()) }
        var next = 0
        offsets.flatMapIndexed { chunk, offset ->
            var at = offset.toInt()
            List(runs.last { it.first <= chunk + 1 }.second) { bytes.copyOfRange(at, at + sizes[next]).also { at += sizes[next++] } }
        }.also { check(next == sizes.size) { "$next of ${sizes.size} packets are in chunks" } }
    }

    /** How many packets are in the group that says which packets a player has to decode before. Null without one. */
    val packetsThatNeedOneBefore: Int? = if ("sgpd" !in childNames("trak", "mdia", "minf", "stbl")) null else {
        val roll = "roll".toByteArray().let { ByteBuffer.wrap(it).getInt() }
        val description = sampleTable("sgpd")
        check(description.get(0).toInt() == 1 && description.getInt() == roll && description.getInt() == 2 && description.getInt() == 1)
        check(description.getShort().toInt() == -1 && !description.hasRemaining())
        val group = sampleTable("sbgp")
        check(group.getInt() == roll && group.getInt() == 1)
        group.getInt().also { check(group.getInt() == 1 && !group.hasRemaining()) }
    }

    private fun assertRate(rate: Int) = check(rate == 0x10000) { "The edit does not play at the usual speed" }

    private fun sampleTable(name: String) = box("trak", "mdia", "minf", "stbl", name).apply { position(4) }

    private fun childNames(vararg path: String) = find(path).let { childrenOf(it.start, it.end) }.map { it.name }

    private fun box(vararg path: String): ByteBuffer = find(path).let { ByteBuffer.wrap(bytes, it.start, it.end - it.start).slice() }

    private fun find(path: Array<out String>) =
        path.fold(moov) { box, name -> childrenOf(box.start, box.end).singleOrNull { it.name == name } ?: error("No $name") }

    private fun childrenOf(start: Int, end: Int): List<Box> = buildList {
        var at = start
        while (at < end) {
            val buffer = ByteBuffer.wrap(bytes, at, end - at)
            val shortSize = buffer.getInt().toLong() and 0xFFFFFFFFL
            val name = String(ByteArray(4).also { buffer.get(it) }, Charsets.ISO_8859_1)
            val size = if (shortSize == 1L) buffer.getLong() else shortSize
            check(size >= 8 && at + size <= end) { "The $name box is $size bytes long" }
            add(Box(name, buffer.position(), at + size.toInt()))
            at += size.toInt()
        }
    }
}
