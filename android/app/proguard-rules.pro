# ONNX Runtime's native code looks up its Java classes and methods by name over JNI, so R8 must
# not rename or remove them (a renamed OnnxTensor crashed the release build in OrtSession.run).
-keep class ai.onnxruntime.** { *; }

# whisper.cpp language detection (src/main/cpp): the JNI functions are looked up by class and
# method name (Java_dev_musicplayer_music_1player_analysis_WhisperNative_*), so keep both.
-keep class dev.musicplayer.music_player.analysis.WhisperNative { *; }
