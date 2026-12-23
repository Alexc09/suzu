package dev.musicplayer.music_player.analysis.chords

/** Growing numbers without a box around each. */
class DoubleList {
    private var values = DoubleArray(FIRST_CAPACITY)
    var size = 0
        private set

    operator fun get(index: Int): Double = values[index]

    fun add(value: Double) {
        if (size == values.size) values = values.copyOf(2 * size)
        values[size++] = value
    }

    /** Where [value] is in a list that only rises; negative when it is not there. */
    fun indexOf(value: Double): Int = values.binarySearch(value, 0, size)

    fun toArray(): DoubleArray = values.copyOf(size)

    private companion object {
        const val FIRST_CAPACITY = 256
    }
}
