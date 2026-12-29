package dev.musicplayer.music_player.fullbackup

/** Endings that only Android knows as sounds; Robolectric has the list of the real Android. */
internal val SOUND_ENDINGS = listOf("ac3", "xmf", "mxmf", "rtttl", "imy", "au")

/** The first bytes of sound files, usual and rare, and of one that nobody knows. */
internal val SOUND_STARTS = listOf(
    "ID3\u0003", "fLaC", "OggS", "\u0000\u0000\u0000\u0020ftypM4A ", "\u0000\u0000\u0000\u0008wide", "\u0000\u0000\u0000\u0008free",
    "RIFF....WAVEfmt ", "RF64....WAVE", "\u00FF\u00FB\u0090\u0064", "\u00FF\u00F1\u0050", "\u000B\u0077", "#!AMR", "MThd", "BMovie night", "?????",
)

/** The first bytes of programs, archives, documents, web pages and pictures. */
internal val OTHER_STARTS = listOf(
    "\u007FELF", "MZ", "dex\n035", "#!/bin/sh", "\u00CA\u00FE\u00BA\u00BE",
    "PK\u0003\u0004", "PK\u0005\u0006", "Rar!\u001A\u0007", "7z\u00BC\u00AF\u0027\u001C", "\u001F\u008B\u0008", "BZh9", "\u00FD7zXZ",
    "%PDF-1.7", "<html>", "\u00EF\u00BB\u00BF\n <!DOCTYPE HTML>", "<?xml version", "<svg ", "<script>",
    "\u00FF\u00D8\u00FF\u00E0", "\u0089PNG\r\n", "GIF89a", "RIFF....WEBP", "BM\u0010\u0020\u0000\u0000\u0000\u0000\u0000\u0000", "II*\u0000", "MM\u0000*",
    "\u0000\u0000\u0000\u0018ftypheic", "\u0000\u0000\u0000\u0018ftypavif",
)
