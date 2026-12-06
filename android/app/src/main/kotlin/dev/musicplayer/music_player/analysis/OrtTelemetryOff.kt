package dev.musicplayer.music_player.analysis

import ai.onnxruntime.OrtEnvironment
import android.system.Os

/**
 * The ONNX Runtime environment with its 1DS telemetry turned off. The official ONNX Runtime
 * builds have telemetry on by default (its docs/Privacy.md). Its start-up provider is removed in
 * AndroidManifest.xml; this sets ORT_DISABLE_TELEMETRY=1 ("prevents the uploader, events, and
 * persistent device identifier from being created for the process lifetime") before the native
 * library loads, then also turns off its events through the API. See docs/architecture.md › Privacy.
 */
internal object OrtTelemetryOff {
    const val ENV_VAR = "ORT_DISABLE_TELEMETRY"

    fun environment(): OrtEnvironment {
        // Must run before OrtEnvironment's class is first used: that loads libonnxruntime.
        Os.setenv(ENV_VAR, "1", true)
        return OrtEnvironment.getEnvironment().also { it.setTelemetry(false) }
    }
}
