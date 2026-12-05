# JNI: native method of EssentiaTempoKeyDetector is looked up by name from libtempokey.so
-keepclasseswithmembernames class dev.musicplayer.music_player.analysis.EssentiaTempoKeyDetector {
    native <methods>;
}
-keep class dev.musicplayer.music_player.analysis.EssentiaTempoKeyDetector { *; }
