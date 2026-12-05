# ONNX Runtime's native code looks up its Java classes and methods by name over JNI, so R8 must
# not rename or remove them (a renamed OnnxTensor crashed the release build in OrtSession.run).
-keep class ai.onnxruntime.** { *; }
