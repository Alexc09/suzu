package dev.musicplayer.music_player.analysis

/** What [PatchTagger] needs from the models: [EssentiaModels] in the app, a fake in tests. */
interface PatchModels {
    /** Each head's class names, in output order. */
    val classes: Map<Head, List<String>>

    /** EffNet's embeddings of [count] patches ([count] × 128 × 96 values from the start of [patches]): [count] × 1280. */
    fun embed(patches: FloatArray, count: Int): FloatArray

    /** Every head's outputs for [count] embeddings: [count] × the head's classes, row-major. */
    fun runHeads(embeddings: FloatArray, count: Int): Map<Head, FloatArray>
}

/** A song's patch results: the mean EffNet embedding and each head's output averaged over the patches. */
class PatchTags(val embedding: FloatArray, val scores: Map<Head, DoubleArray>, val patchCount: Int)

/**
 * EffNet and its heads on the log-mel frames as they stream in, holding at most [maxHeldFrames]
 * frames, so memory does not grow with the song's length (a 103-minute song's whole log-mel was
 * 149 MB and ran out of the phone's 256 MB heap).
 *
 * It cuts the same patches as [MelPatches.starts] (128 frames every 62) and runs them in the same
 * batches (groups of [BATCH_SIZE] from the first patch; the last one may be smaller). Every head runs
 * on each batch's embeddings, and only running sums are kept, added in patch order: the result is
 * the same as running every head on all patches at once, because a head's output for one patch does
 * not depend on the other patches in the run (checked bit for bit on all 11 heads).
 *
 * EffNet waits while the frames fit in [maxHeldFrames]: a song up to that length runs it all in
 * [finish], after the decode, alongside BPM/key. A longer song runs full batches whenever the held
 * frames reach the limit, then drops the frames no later patch needs. [models] is read at the first
 * batch only, so a song shorter than one patch never loads them.
 */
class PatchTagger(
    expectedFrames: Long?,
    private val maxHeldFrames: Int = MAX_HELD_FRAMES,
    private val models: () -> PatchModels,
) : MelFrameSink {
    init {
        require(maxHeldFrames >= MIN_HELD_FRAMES) { "maxHeldFrames must be at least $MIN_HELD_FRAMES" }
    }

    private val patchValues = MelPatches.PATCH_FRAMES * MelSpectrogram.BANDS

    // The song's frames from [heldStart] on.
    private var held = FloatArray(
        (expectedFrames?.coerceIn(1L, maxHeldFrames.toLong())?.toInt() ?: minOf(INITIAL_FRAMES, maxHeldFrames)) *
            MelSpectrogram.BANDS,
    )
    private var heldCount = 0
    private var heldStart = 0L
    private var frames = 0L
    private var patchesDone = 0

    private val batch = FloatArray(BATCH_SIZE * patchValues)
    private val embeddingSum = DoubleArray(EssentiaModels.EMBEDDING_SIZE)
    private val headSums = LinkedHashMap<Head, DoubleArray>()

    /** Time spent in EffNet (with loading the models) and in the heads so far. */
    var effnetNs = 0L
        private set
    var headsNs = 0L
        private set

    override fun accept(row: FloatArray) {
        if ((heldCount + 1) * MelSpectrogram.BANDS > held.size) makeRoom()
        System.arraycopy(row, 0, held, heldCount * MelSpectrogram.BANDS, MelSpectrogram.BANDS)
        heldCount++
        frames++
    }

    /** Runs the patches still waiting and gives the song's results; null when it is shorter than one patch. Call once, after the last frame. */
    fun finish(): PatchTags? {
        runReadyBatches(onlyFull = false)
        if (patchesDone == 0) return null
        val embedding = FloatArray(embeddingSum.size) { (embeddingSum[it] / patchesDone).toFloat() }
        val scores = headSums.mapValues { (_, sums) -> DoubleArray(sums.size) { sums[it] / patchesDone } }
        return PatchTags(embedding, scores, patchesDone)
    }

    private fun makeRoom() {
        val capacity = held.size / MelSpectrogram.BANDS
        if (capacity < maxHeldFrames) {
            held = held.copyOf(minOf(capacity * 2L, maxHeldFrames.toLong()).toInt() * MelSpectrogram.BANDS)
            return
        }
        runReadyBatches(onlyFull = true)
        // At most [MIN_HELD_FRAMES] − 1 frames are left from the next patch on, so there is room now.
        val drop = (patchesDone.toLong() * MelPatches.PATCH_HOP - heldStart).toInt()
        System.arraycopy(held, drop * MelSpectrogram.BANDS, held, 0, (heldCount - drop) * MelSpectrogram.BANDS)
        heldCount -= drop
        heldStart += drop
    }

    /** Runs the complete patches not yet run, in batches of [BATCH_SIZE]; with [onlyFull], only full batches. */
    private fun runReadyBatches(onlyFull: Boolean) {
        val complete = if (frames < MelPatches.PATCH_FRAMES) 0 else ((frames - MelPatches.PATCH_FRAMES) / MelPatches.PATCH_HOP + 1).toInt()
        while (complete - patchesDone >= (if (onlyFull) BATCH_SIZE else 1)) {
            val count = minOf(BATCH_SIZE, complete - patchesDone)
            for (p in 0 until count) {
                val start = (patchesDone + p).toLong() * MelPatches.PATCH_HOP - heldStart
                System.arraycopy(held, start.toInt() * MelSpectrogram.BANDS, batch, p * patchValues, patchValues)
            }
            runBatch(count)
        }
    }

    private fun runBatch(count: Int) {
        val effnetStart = System.nanoTime()
        val essentia = models()
        val embeddings = essentia.embed(batch, count)
        val headsStart = System.nanoTime()
        val outputs = essentia.runHeads(embeddings, count)
        headsNs += System.nanoTime() - headsStart
        effnetNs += headsStart - effnetStart

        val size = EssentiaModels.EMBEDDING_SIZE
        for (i in 0 until count * size) embeddingSum[i % size] += embeddings[i].toDouble()
        for ((head, values) in outputs) {
            val classCount = values.size / count
            val sums = headSums.getOrPut(head) { DoubleArray(classCount) }
            check(values.size == count * sums.size) { "${head.modelName} gave ${values.size} values for $count patches" }
            for (i in values.indices) sums[i % classCount] += values[i].toDouble()
        }
        patchesDone += count
    }

    companion object {
        /** Patches per EffNet run; bounds the memory ONNX Runtime needs for one run. */
        const val BATCH_SIZE = 16

        /**
         * Log-mel frames held before EffNet must run: 10 minutes (37,500 frames, 14 MB). Songs up to
         * this long run EffNet after the decode, alongside BPM/key, so the two overlap.
         */
        const val MAX_HELD_FRAMES = 10 * 60 * MelSpectrogram.SAMPLE_RATE / MelSpectrogram.HOP_SIZE

        /** The frames one full batch spans: the least that lets a full batch run, leaving room for a new frame. */
        const val MIN_HELD_FRAMES = (BATCH_SIZE - 1) * MelPatches.PATCH_HOP + MelPatches.PATCH_FRAMES

        private const val INITIAL_FRAMES = 1 shl 12
    }
}
