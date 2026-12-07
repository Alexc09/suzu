#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;
// Tells Dart which graphics API draws: white = Vulkan (or Metal in tests), black = OpenGL ES.
// Flutter has no Dart call for this.
out vec4 fragColor;
void main() {
#ifdef IMPELLER_TARGET_OPENGLES
  fragColor = vec4(0.0, 0.0, 0.0, 1.0);
#else
  fragColor = vec4(1.0);
#endif
}
