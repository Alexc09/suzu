#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;
#include "glass_edge.glsl"
// The clear drop of a switch or slider while it is in use: the line or track under it, bent.
// It reads no picture. What lies under these drops is one rounded bar of one or two colours on a plain
// card, so the shader works out the bent bar itself. Everywhere else it is see-through.
// The order of the uniforms is the order in lib/core/glass/glass_lens.dart. All lengths are dp.
uniform vec2 uSize;        // the drop
uniform float uPxPerDp;
uniform float uBezel;
uniform float uBend;
uniform float uRidge;      // 1 = the bend is strongest half-way into the bezel and 0 at both ends
uniform vec4 uBar;         // the bar in the drop's place: left, top, right, bottom
uniform vec2 uFill;        // from and to, along x
uniform vec4 uBarColor;    // premultiplied
uniform vec4 uFillColor;   // premultiplied
uniform float uBrightness;
out vec4 fragColor;

void main() {
  vec2 p = FlutterFragCoord().xy;
  float radius = min(uSize.x, uSize.y) * 0.5;
  vec3 e = edgeOf(uSize, radius, p);
  float shape = clamp(e.x * uPxPerDp + 0.5, 0.0, 1.0);
  if (shape <= 0.0) { fragColor = vec4(0.0); return; }
  float inside = clamp(e.x / uBezel, 0.0, 1.0);
  float ridge = sin(3.14159265 * inside);
  float k = uRidge > 0.5 ? ridge * ridge : (1.0 - inside) * (1.0 - inside);
  vec2 from = p - e.yz * k * uBend;
  vec2 barSize = uBar.zw - uBar.xy;
  float barEdge = edgeOf(barSize, min(barSize.x, barSize.y) * 0.5, from - uBar.xy).x;
  float bar = clamp(barEdge * uPxPerDp + 0.5, 0.0, 1.0);
  float fill = clamp((from.x - uFill.x) * uPxPerDp + 0.5, 0.0, 1.0)
             * clamp((uFill.y - from.x) * uPxPerDp + 0.5, 0.0, 1.0);
  vec4 c = mix(uBarColor, uFillColor + uBarColor * (1.0 - uFillColor.a), fill) * bar;
  c.rgb = min(c.rgb * uBrightness, vec3(c.a));
  fragColor = c * shape;
}
