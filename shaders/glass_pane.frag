#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;
#include "glass_edge.glsl"
// A whole piece of glass in one draw: lens, body, rim and reflection, back to front.
// It reads one small picture of the page (lib/core/glass/glass_picture.dart). All lengths are dp.
// FlutterFragCoord() is the place in the piece, however the piece is moved or scaled on the screen.
// The order of the uniforms is the order in lib/core/glass/glass_pane_uniforms.dart.
uniform vec2 uSize;
uniform float uRadius;
uniform float uPxPerDp;
uniform vec2 uOrigin;      // the piece's top left corner in the picture
uniform vec2 uScale;       // picture dp per dp of the piece (a pressed or growing piece is scaled)
uniform vec2 uArea;        // size of the picture in dp
uniform vec2 uTexels;      // and in texels
uniform float uStyle;      // 0 = lens, body and rim; 1 = small piece, bent body; 2 = the fade behind the top bar
uniform float uTopOnly;    // 1 = an endless bar with only a top edge
uniform float uBezel;
uniform float uBend;
uniform float uClear;      // dp from the edge where the body is at full strength
uniform float uBlur;
uniform float uSharp;      // sigma of the lens, or of the almost sharp edge of a small piece
uniform float uRimBlur;
uniform float uRimReach;   // dp outwards
uniform vec4 uTint;        // surface colour, and how much of it
uniform vec3 uTone;        // levelling of what is behind: saturation, contrast, brightness
uniform vec3 uEdge;        // saturation of the lens, then saturation and brightness of the rim (0 = no rim)
uniform vec2 uLight;       // the reflection: at the top, and elsewhere
// The fade this piece lies on. Drawing it here saves a second picture.
uniform vec4 uVeil;        // opacity (0 = none), its lower edge in this piece's dp, blur, tint
uniform vec3 uVeilColor;
uniform sampler2D uBehind;
uniform sampler2D uLevels; // the picture at 1/2 to 1/32 of its size, side by side (glass_levels.frag)

out vec4 fragColor;

// Bilinear read of level n (0 = the picture itself) at a place in that level's texels, kept inside it.
vec3 texel(vec2 at, vec2 size, float n) {
  at = clamp(at, vec2(0.5), size - 0.5);
  if (n < 0.5) return texture(uBehind, at / size).rgb;
  vec2 origin = n < 1.5 ? vec2(0.0) : vec2(uTexels.x * 0.5, uTexels.y * (0.5 - exp2(1.0 - n)));
  return texture(uLevels, (origin + at) / (uTexels * vec2(0.75, 0.5))).rgb;
}
// One level through a cubic B-spline (4 bilinear reads): a smooth blur that hides the level's grid.
vec3 level(vec2 uv, float n) {
  vec2 size = uTexels / exp2(n);
  vec2 at = uv * size - 0.5;
  vec2 i = floor(at), f = at - i, f2 = f * f, f3 = f2 * f;
  vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0;
  vec2 w1 = (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0;
  vec2 w3 = f3 / 6.0;
  vec2 g0 = w0 + w1, g1 = 1.0 - g0;
  vec2 a = i - 0.5 + w1 / g0, b = i + 1.5 + w3 / g1;
  return g0.y * (g0.x * texel(a, size, n) + g1.x * texel(vec2(b.x, a.y), size, n))
       + g1.y * (g0.x * texel(vec2(a.x, b.y), size, n) + g1.x * texel(b, size, n));
}
// What is behind p, blurred like a Gaussian with this sigma. Level n read as above has the variance
// 4^n * 5/12 texels²; mixing two neighbouring levels gives every sigma in between.
vec3 behind(vec2 p, float sigma) {
  vec2 uv = (p * uScale + uOrigin) / uArea;
  float perDp = uTexels.x / uArea.x;
  float v = sigma * sigma * perDp * perDp * 12.0 / 5.0;
  float n = min(floor(0.5 * log2(max(v, 1.0))), 4.0);
  float lo = exp2(2.0 * n);
  float mixed = clamp((v - lo) / (3.0 * lo), 0.0, 1.0);
  vec3 c = level(uv, n);
  return mixed < 0.01 ? c : mix(c, level(uv, n + 1.0), mixed);
}

vec3 saturation(vec3 c, float s) { return clamp(mix(vec3(dot(c, vec3(0.213, 0.715, 0.072))), c, s), 0.0, 1.0); }
vec3 tone(vec3 c) { return clamp(((saturation(c, uTone.x) - 0.5) * uTone.y + 0.5) * uTone.z, 0.0, 1.0); }

// How strong the fade is `up` dp above its lower edge (lib/core/glass/glass_values.dart › GlassVeil).
float veilStrength(float up) {
  return up > 22.0 ? mix(0.55, 1.0, clamp((up - 22.0) / 22.0, 0.0, 1.0)) : 0.55 * clamp(up / 22.0, 0.0, 1.0);
}
vec3 under(vec2 p, float sigma) {
  vec3 c = behind(p, sigma);
  if (uVeil.x > 0.0) {
    c = mix(c, mix(tone(behind(p, uVeil.z)), uVeilColor, uVeil.w), uVeil.x * veilStrength(uVeil.y - p.y));
  }
  return c;
}
vec3 body(vec2 p, float sigma) { return mix(tone(under(p, sigma)), uTint.rgb, uTint.a); }
vec3 edgeAt(vec2 p) { return uTopOnly > 0.5 ? vec3(p.y, 0.0, -1.0) : edgeOf(uSize, uRadius, p); }

void main() {
  vec2 p = FlutterFragCoord().xy;
  if (uStyle > 1.5) {
    float strength = uVeil.x * veilStrength(uSize.y - p.y);
    fragColor = vec4(mix(tone(behind(p, uBlur)), uTint.rgb, uTint.a), 1.0) * strength;
    return;
  }
  vec3 e = edgeAt(p);
  float shape = clamp(e.x * uPxPerDp + 0.5, 0.0, 1.0);
  if (shape <= 0.0) { fragColor = vec4(0.0); return; }
  float t = 1.0 - clamp(e.x / uBezel, 0.0, 1.0);
  float k = t * t;
  vec3 c;
  if (uStyle > 0.5) {
    vec2 from = p - e.yz * k * uBend;
    float core = smoothstep(0.0, 1.0, edgeAt(from).x / uClear);
    c = body(from, uBlur);
    if (core < 1.0) c = mix(body(from, uSharp), c, core);
  } else {
    float core = smoothstep(0.0, 1.0, e.x / uClear);
    c = body(p, uBlur);
    if (core < 1.0) {
      vec3 lens = saturation(under(p - e.yz * k * uBend, uSharp), uEdge.x);
      c = mix(lens, c, mix(0.45, 1.0, core));
    }
    float fromTop = (1.0 - e.z) * 0.5;
    float line = max(0.0, 1.0 - max(0.0, e.x - 1.0) / 0.8);
    float rim = min(1.0, line * (0.45 + 0.55 * fromTop) + 0.5 * fromTop * exp(-e.x / 4.5));
    if (rim > 0.004 && uEdge.z > 0.0) {
      vec3 outside = saturation(under(p + e.yz * k * uRimReach, uRimBlur), uEdge.y);
      c = mix(c, clamp(outside * uEdge.z, 0.0, 1.0), rim);
    }
  }
  float light = uTopOnly > 0.5 ? (p.y < 1.0 ? uLight.x : 0.0)
              : edgeLight(p.y / uSize.y, e.x, uPxPerDp, uLight, uStyle > 0.5);
  fragColor = vec4(c * (1.0 - light) + light, 1.0) * shape;
}
