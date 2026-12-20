#version 460 core

#include <flutter/runtime_effect.glsl>

// Set by the engine for ImageFilter.shader: texture size and filter input.
uniform vec2 uSize;
uniform float uTime;
uniform float uStrength;
uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  // Slice tear: 6 horizontal bands, each shifted sideways.
  float band = floor(uv.y * 6.0);
  float shift = sin(band * 12.9 + uTime * 40.0) * 0.03 * uStrength;
  vec2 p = vec2(uv.x + shift, uv.y);
  // RGB split.
  vec4 base = texture(uTexture, p);
  float r = texture(uTexture, p + vec2(0.006, 0.0)).r;
  float b = texture(uTexture, p - vec2(0.006, 0.0)).b;
  fragColor = vec4(r, base.g, b, base.a);
}
