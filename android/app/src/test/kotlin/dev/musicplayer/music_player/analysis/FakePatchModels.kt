package dev.musicplayer.music_player.analysis

/**
 * A quick stand-in for EffNet and its heads. As with the real models, each patch's embedding
 * depends only on that patch and each head output only on that patch's embedding. Records the
 * size of every EffNet batch.
 */
class FakePatchModels : PatchModels {
    val batchSizes = mutableListOf<Int>()

    override val classes: Map<Head, List<String>> = Head.entries.associateWith { head ->
        when (head) {
            Head.VOICE -> listOf("instrumental", "voice")
            Head.STYLES -> List(5) { "Group---Style $it" }
            Head.INSTRUMENTS -> List(4) { "instrument $it" }
            else -> listOf(head.modelName, "non_${head.modelName}")
        }
    }

    override fun embed(patches: FloatArray, count: Int): FloatArray {
        batchSizes += count
        val patchValues = MelPatches.PATCH_FRAMES * MelSpectrogram.BANDS
        val size = EssentiaModels.EMBEDDING_SIZE
        return FloatArray(count * size) { i ->
            val base = (i / size) * patchValues
            val j = i % size
            patches[base + (j * 7919) % patchValues] * 0.5f + patches[base + (j * 104_729 + 13) % patchValues] / (1f + j)
        }
    }

    override fun runHeads(embeddings: FloatArray, count: Int): Map<Head, FloatArray> =
        classes.mapValues { (head, names) ->
            FloatArray(count * names.size) { i ->
                val patch = i / names.size
                val c = i % names.size
                embeddings[patch * EssentiaModels.EMBEDDING_SIZE + (c * 31 + head.ordinal * 97) % EssentiaModels.EMBEDDING_SIZE] / (1f + c)
            }
        }

    /**
     * The whole-song path as it was before streaming (b0c7cca): every patch's embedding from the
     * whole log-mel in batches of 16, then every head on all embeddings at once, averaged.
     */
    fun wholeSong(mel: FloatArray): PatchTags? {
        val starts = MelPatches.starts(mel.size / MelSpectrogram.BANDS)
        if (starts.isEmpty()) return null
        val size = EssentiaModels.EMBEDDING_SIZE
        val patchValues = MelPatches.PATCH_FRAMES * MelSpectrogram.BANDS
        val embeddings = FloatArray(starts.size * size)
        var done = 0
        while (done < starts.size) {
            val batch = minOf(PatchTagger.BATCH_SIZE, starts.size - done)
            val input = FloatArray(batch * patchValues)
            for (p in 0 until batch) System.arraycopy(mel, starts[done + p] * MelSpectrogram.BANDS, input, p * patchValues, patchValues)
            System.arraycopy(embed(input, batch), 0, embeddings, done * size, batch * size)
            done += batch
        }
        val n = starts.size
        val scores = runHeads(embeddings, n).mapValues { (_, values) ->
            val classCount = values.size / n
            val mean = DoubleArray(classCount)
            for (i in 0 until n * classCount) mean[i % classCount] += values[i].toDouble()
            for (c in mean.indices) mean[c] /= n
            mean
        }
        val sum = DoubleArray(size)
        for (i in 0 until n * size) sum[i % size] += embeddings[i].toDouble()
        return PatchTags(FloatArray(size) { (sum[it] / n).toFloat() }, scores, n)
    }
}

/** Answers at once with zeros, so a memory test counts only the app's own buffers. */
object ZeroPatchModels : PatchModels {
    override val classes = FakePatchModels().classes
    override fun embed(patches: FloatArray, count: Int) = FloatArray(count * EssentiaModels.EMBEDDING_SIZE)
    override fun runHeads(embeddings: FloatArray, count: Int) =
        classes.mapValues { (_, names) -> FloatArray(count * names.size) }
}
