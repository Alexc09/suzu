package dev.musicplayer.music_player.analysis.chords

/**
 * Rows of [width] numbers that grow in blocks, so a long song never needs a copy of the whole table. Rows that nobody
 * needs any more can go ([forgetBefore]), so it never needs the whole table either.
 */
class FrameTable(val width: Int) {
    private val blocks = ArrayDeque<FloatArray>()
    private var forgottenBlocks = 0

    /** The rows before this one are gone. */
    val firstRow: Int get() = forgottenBlocks * BLOCK_ROWS

    private fun block(row: Int): FloatArray {
        val index = row / BLOCK_ROWS - forgottenBlocks
        check(index >= 0) { "Row $row is forgotten; the first one is $firstRow" }
        while (blocks.size <= index) blocks.addLast(FloatArray(BLOCK_ROWS * width))
        return blocks[index]
    }

    fun set(row: Int, column: Int, value: Float) {
        block(row)[row % BLOCK_ROWS * width + column] = value
    }

    fun add(row: Int, column: Int, value: Float) {
        block(row)[row % BLOCK_ROWS * width + column] += value
    }

    fun get(row: Int, column: Int): Float = block(row)[row % BLOCK_ROWS * width + column]

    /** Frees the whole blocks before [row]. */
    fun forgetBefore(row: Int) {
        while (blocks.isNotEmpty() && firstRow + BLOCK_ROWS <= row) {
            blocks.removeFirst()
            forgottenBlocks++
        }
    }

    private companion object {
        const val BLOCK_ROWS = 1024
    }
}
