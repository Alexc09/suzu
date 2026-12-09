package dev.musicplayer.music_player.analysis.chords

/**
 * Tsumugi's chord classes (MIT, LICENCES.md). A "detail" class is 12 · quality + root, a "state" is 12 · family + root;
 * in both the last one means no chord.
 */
object TsumugiVocabulary {
    const val NOTES = 12

    /** The 62 qualities in the network's order. */
    val QUALITIES = listOf(
        "5", "", "-5", "m", "dim", "aug", "sus2", "sus4", "6", "7", "M7", "m6", "m7", "mM7", "7-5", "m7-5", "aug7", "augM7",
        "7sus4", "dim7", "add9", "madd9", "69", "7(9)", "7(13)", "7(b9)", "7(#9)", "7(#11)", "7(b13)", "7-5(b13)", "M7(9)",
        "M7(b9)", "M7(13)", "M7(#11)", "m69", "m7(9)", "m7(11)", "m7(13)", "m7(b9)", "mM7(9)", "mM7(13)", "aug7(9)",
        "augM7(#9)", "add9(#11)", "m7-5(b9)", "7(9,13)", "7(9,b13)", "7(9,#11)", "7(b9,#9)", "7(b9,13)", "7(b9,b13)",
        "7(b9,#11)", "7(#9,13)", "7(#9,b13)", "7(#11,13)", "m7(9,11)", "m7(9,13)", "M7(9,13)", "M7(9,#11)", "7(9,#11,13)",
        "7(9,#11,b13)", "M7(9,#11,13)",
    )

    /** Qualities without their tensions: m7(9) and m7(11) are in the family m7. */
    private val FAMILIES = QUALITIES.map(::familyName).distinct()

    /** The family of each quality. */
    val FAMILY_OF = IntArray(QUALITIES.size) { FAMILIES.indexOf(familyName(QUALITIES[it])) }

    /** The qualities of each family; the first one is the family itself. */
    val MEMBERS = Array(FAMILIES.size) { family -> QUALITIES.indices.filter { FAMILY_OF[it] == family }.toIntArray() }

    val NO_CHORD_DETAIL = NOTES * QUALITIES.size
    val DETAILS = NO_CHORD_DETAIL + 1
    val NO_CHORD_STATE = NOTES * FAMILIES.size
    val STATES = NO_CHORD_STATE + 1

    /** The twelve bass notes and "none". */
    const val BASSES = NOTES + 1
    const val NO_BASS = NOTES

    /** The state of each detail class. */
    val STATE_OF = IntArray(DETAILS) { if (it == NO_CHORD_DETAIL) NO_CHORD_STATE else NOTES * FAMILY_OF[it / NOTES] + it % NOTES }

    /**
     * The roots that give the same notes as [root] in [family], itself first: Caug = Eaug = G#aug, and
     * Cdim7 = D#dim7 = F#dim7 = Adim7. One root for every other family.
     */
    fun equalRoots(family: Int, root: Int): IntArray {
        val step = when (FAMILIES[family]) {
            "aug" -> 4
            "dim7" -> 3
            else -> NOTES
        }
        return IntArray(NOTES / step) { (root + it * step) % NOTES }
    }

    private fun familyName(quality: String): String = when (val base = quality.substringBefore('(')) {
        "add9" -> ""
        "madd9" -> "m"
        "69" -> "6"
        "m69" -> "m6"
        else -> base
    }
}
