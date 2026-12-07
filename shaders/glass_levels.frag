#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;
// One smaller copy of a picture: each texel is the plain average of the uStep x uStep texels under it.
// The engine's own mipmaps can't be used: on Adreno GPUs it only lets shaders read the full-size level.
uniform vec2 uOrigin;      // where this copy starts in the target
uniform float uStep;       // 2, 4, 8, 16 or 32
uniform vec2 uTexels;      // size of the picture
uniform sampler2D uPicture;
out vec4 fragColor;
void main() {
  vec2 corner = floor(FlutterFragCoord().xy - uOrigin) * uStep;
  // A bilinear read between four texels averages them, so every second texel is enough.
  vec3 sum = vec3(0.0);
  for (float y = 1.0; y < 32.0; y += 2.0) {
    if (y > uStep) break;
    for (float x = 1.0; x < 32.0; x += 2.0) {
      if (x > uStep) break;
      sum += texture(uPicture, (corner + vec2(x, y)) / uTexels).rgb;
    }
  }
  fragColor = vec4(sum * 4.0 / (uStep * uStep), 1.0);
}
