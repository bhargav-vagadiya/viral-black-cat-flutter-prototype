#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uSimilarity;
uniform float uSmoothness;
uniform float uSpill;
uniform sampler2D uVideo;

out vec4 fragColor;

// First-pass green-screen key. This shader is not connected to video_player's
// platform texture yet; see docs/RENDERING_SPIKE.md before treating this as active.
void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec4 source = texture(uVideo, uv);
  vec3 rgb = source.rgb;
  float greenDominance = max(rgb.g - max(rgb.r, rgb.b), 0.0);
  float chromaDistance = distance(rgb, vec3(0.0, 1.0, 0.0));
  float key = max(
    smoothstep(uSimilarity, uSimilarity + max(uSmoothness, 0.001), greenDominance),
    1.0 - smoothstep(0.55, 0.85, chromaDistance)
  );
  float alpha = 1.0 - key;
  float excessGreen = max(rgb.g - max(rgb.r, rgb.b), 0.0);
  rgb.g = max(rgb.g - excessGreen * uSpill * key, 0.0);
  fragColor = vec4(rgb * alpha, alpha);
}
