// Shape and fixed reflection of a rounded piece. Lengths are dp. No uniforms.

// Distance to the edge (positive inside) and the outward direction there.
vec3 edgeOf(vec2 size, float radius, vec2 p) {
  vec2 c = p - size * 0.5;
  vec2 q = abs(c) - (size * 0.5 - radius);
  vec2 s = vec2(c.x < 0.0 ? -1.0 : 1.0, c.y < 0.0 ? -1.0 : 1.0);
  if (q.x > 0.0 && q.y > 0.0) {
    float l = max(length(q), 0.0001);
    return vec3(radius - l, s * q / l);
  }
  return q.x > q.y ? vec3(radius - q.x, s.x, 0.0) : vec3(radius - q.y, 0.0, s.y);
}

// A line along the edge, `width` wide and centred on it, blurred with sigma: its strength d inwards.
float blurredLine(float d, float width, float sigma) {
  // 1 / (1 + e^-1.7x) is within 1% of the Gaussian's integral.
  return 1.0 / (1.0 + exp(-1.7 * (d + width * 0.5) / sigma)) - 1.0 / (1.0 + exp(-1.7 * (d - width * 0.5) / sigma));
}

// The reflection: a 1 dp line, bright at the top and faint elsewhere. light = strength at the top,
// and elsewhere. Small pieces also glow softly inside. y: 0 at the top of the piece, 1 at the bottom.
float edgeLight(float y, float d, float pxPerDp, vec2 light, bool glow) {
  float a = y < 0.26 ? mix(light.x, light.y, y / 0.26)
          : y < 0.5 ? mix(light.y, 0.0, (y - 0.26) / 0.24)
          : mix(0.0, light.y, clamp((y - 0.5) / 0.38, 0.0, 1.0));
  a *= clamp((1.0 - d) * pxPerDp + 0.5, 0.0, 1.0) * clamp(d * pxPerDp + 0.5, 0.0, 1.0);
  return glow ? 1.0 - (1.0 - a) * (1.0 - light.y * blurredLine(d - 0.5, 5.0, 4.0)) : a;
}
