package dev.musicplayer.music_player.analysis.chords

/** Rows of [width] numbers that grow in blocks, so a long song never needs a copy of the whole table. */
class FrameTable(val width: Int) {
    private val blocks = ArrayList<FloatArray>()

    private fun block(row: Int): FloatArray {
        while (blocks.size <= row / BLOCK_ROWS) blocks.add(FloatArray(BLOCK_ROWS * width))
        return blocks[row / BLOCK_ROWS]
    }

    fun set(row: Int, column: Int, value: Float) {
        block(row)[row % BLOCK_ROWS * width + column] = value
    }

    fun add(row: Int, column: Int, value: Float) {
        block(row)[row % BLOCK_ROWS * width + column] += value
    }

    fun get(row: Int, column: Int): Float = block(row)[row % BLOCK_ROWS * width + column]

    private companion object {
        const val BLOCK_ROWS = 1024
    }
}
