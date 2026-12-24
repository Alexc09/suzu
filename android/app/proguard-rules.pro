# ONNX Runtime's native code looks up its Java classes and methods by name over JNI, so R8 must
# not rename or remove them (a renamed OnnxTensor crashed the release build in OrtSession.run).
-keep class ai.onnxruntime.** { *; }

# whisper.cpp language detection (src/main/cpp): the JNI functions are looked up by class and
# method name (Java_dev_musicplayer_music_1player_analysis_WhisperNative_*), so keep both.
-keep class dev.musicplayer.music_player.analysis.WhisperNative { *; }

# Essentia BPM, key and beats (src/main/cpp/tempokey): libtempokey.so's JNI functions are looked up by class
# and method name (Java_dev_musicplayer_music_1player_analysis_TempoKeyNative_*), so keep both.
-keep class dev.musicplayer.music_player.analysis.TempoKeyNative { *; }

# In-app MP3 decoding (src/main/cpp/mp3decoder): libmp3decoder.so's JNI functions are looked up by
# class and method name (Java_dev_musicplayer_music_1player_analysis_NativeMp3_*), so keep both.
-keep class dev.musicplayer.music_player.analysis.NativeMp3 { *; }

# Beats for the chords: libtempokey.so looks up the listener's method by name.
-keep interface dev.musicplayer.music_player.analysis.chords.BeatProgress { *; }
-keepclassmembers class * implements dev.musicplayer.music_player.analysis.chords.BeatProgress {
    boolean onProgress(float);
}

# Sound effects (src/main/cpp/effects): libeffects.so's JNI functions are looked up by class and
# method name (Java_dev_musicplayer_music_1player_sound_NativeEffects_*), so keep both.
-keep class dev.musicplayer.music_player.sound.NativeEffects { *; }
