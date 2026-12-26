package dev.musicplayer.music_player.songfile

import android.content.Context
import android.net.Uri
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MediaItem
import androidx.media3.common.Metadata
import androidx.media3.common.ParserException
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.extractor.DefaultExtractorsFactory
import androidx.media3.extractor.DiscardingTrackOutput
import androidx.media3.extractor.Extractor
import androidx.media3.extractor.ExtractorInput
import androidx.media3.extractor.ExtractorOutput
import androidx.media3.extractor.ExtractorsFactory
import androidx.media3.extractor.ForwardingExtractor
import androidx.media3.extractor.ForwardingExtractorOutput
import androidx.media3.extractor.ForwardingExtractorsFactory
import androidx.media3.extractor.ForwardingTrackOutput
import androidx.media3.extractor.PositionHolder
import androidx.media3.extractor.TrackOutput
import androidx.media3.extractor.metadata.id3.ChapterFrame
import androidx.media3.extractor.metadata.id3.ChapterTocFrame
import androidx.media3.extractor.mp4.Mp4Extractor
import androidx.media3.inspector.MetadataRetriever

/**
 * Media3's readers of song files, for the players and the readers of tags. A file can't end the app through them:
 * Media3 follows ID3 chapters inside chapters by calling itself with no limit, so a small made-up file fills the stack.
 * Such a file is a damaged one here, which the player skips. All other files are read as before.
 */
@OptIn(UnstableApi::class)
class SafeExtractors(factory: ExtractorsFactory = DefaultExtractorsFactory()) : ForwardingExtractorsFactory(factory) {
    override fun createExtractors(): Array<Extractor> = safe(super.createExtractors())

    override fun createExtractors(uri: Uri, responseHeaders: Map<String, List<String>>): Array<Extractor> =
        safe(super.createExtractors(uri, responseHeaders))

    private fun safe(extractors: Array<Extractor>) = Array<Extractor>(extractors.size) { SafeExtractor(extractors[it]) }

    companion object {
        /** Reads the tags of a song that need not be playing. */
        fun tagRetriever(context: Context, songUri: Uri): MetadataRetriever {
            // As MetadataRetriever does by itself: the list of an MP4's samples is not needed for its tags.
            val factory = DefaultExtractorsFactory().setMp4ExtractorFlags(Mp4Extractor.FLAG_OMIT_TRACK_SAMPLE_TABLE)
            return MetadataRetriever.Builder(context, MediaItem.fromUri(songUri))
                .setMediaSourceFactory(DefaultMediaSourceFactory(context, SafeExtractors(factory)))
                .build()
        }
    }
}

@OptIn(UnstableApi::class)
private class SafeExtractor(extractor: Extractor) : ForwardingExtractor(extractor) {
    override fun sniff(input: ExtractorInput): Boolean = orDamaged { super.sniff(input) }

    override fun init(output: ExtractorOutput) = super.init(SafeOutput(output))

    override fun read(input: ExtractorInput, seekPosition: PositionHolder): Int = orDamaged { super.read(input, seekPosition) }

    private inline fun <T> orDamaged(read: () -> T): T = try {
        read()
    } catch (_: StackOverflowError) {
        // Without the error itself as the cause: its stack is a thousand lines of the log.
        throw ParserException.createForMalformedContainer("Too many parts inside each other", null)
    }
}

@OptIn(UnstableApi::class)
private class SafeOutput(output: ExtractorOutput) : ForwardingExtractorOutput(output) {
    /**
     * Nothing in Suzu uses tags that come as a track of their own (an ID3 tag in an AAC or TS file), and the player
     * would decode them on its playback thread, outside of [SafeExtractor].
     */
    override fun track(id: Int, type: Int): TrackOutput =
        if (type == C.TRACK_TYPE_METADATA) DiscardingTrackOutput() else TrackWithoutChapters(super.track(id, type))
}

/** Nothing in Suzu uses chapters, and comparing two formats would go through those inside each other once more. */
@OptIn(UnstableApi::class)
private class TrackWithoutChapters(track: TrackOutput) : ForwardingTrackOutput(track) {
    override fun format(format: Format) = super.format(withoutChapters(format))

    private fun withoutChapters(format: Format): Format {
        val metadata = format.metadata ?: return format
        val entries = List<Metadata.Entry>(metadata.length(), metadata::get)
        val kept = entries.filterNot { it is ChapterFrame || it is ChapterTocFrame }
        return if (kept.size == entries.size) format else format.buildUpon().setMetadata(Metadata(kept)).build()
    }
}
