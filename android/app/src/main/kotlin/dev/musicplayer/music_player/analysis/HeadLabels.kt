package dev.musicplayer.music_player.analysis

/** Reads the averaged head outputs by class name, with the computer tagger's rules (tagger/tag.py). */
class HeadLabels(
    private val classes: Map<Head, List<String>>,
    private val scores: Map<Head, DoubleArray>,
) {
    fun probability(head: Head, label: String): Double {
        val index = classes.getValue(head).indexOf(label)
        require(index >= 0) { "${head.modelName} has no class \"$label\"" }
        return scores.getValue(head)[index]
    }

    /** A two-class head's "yes" probability: the class whose name does not start with "non"/"not". */
    fun positive(head: Head): Double {
        val label = classes.getValue(head).first { !it.startsWith(NON) && !it.startsWith(NOT) }
        return probability(head, label)
    }

    /** The [count] best classes, best first. */
    fun top(head: Head, count: Int): List<Pair<String, Double>> {
        val names = classes.getValue(head)
        val values = scores.getValue(head)
        return values.indices.sortedByDescending { values[it] }.take(count).map { names[it] to values[it] }
    }

    /** Every class with its score, in the model's order. */
    fun all(head: Head): Map<String, Double> {
        val values = scores.getValue(head)
        return classes.getValue(head).withIndex().associate { (i, name) -> name to values[i] }
    }

    private companion object {
        const val NON = "non"
        const val NOT = "not"
    }
}
