// Frosted acrylic covered tiles. The mesh covers the whole board, with
// texture coordinates in tile units (u = column, v = row). So fract(uv) is the
// position inside a tile and the grid always matches the board, however the
// camera moves. lightPos is in board points (same space as uv * pitch).
uniform vec2 lightPos;
uniform float lightHeight;
uniform float pitch;
uniform vec4 baseColor;

float hash(vec2 p) {
  return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  float a = hash(i);
  float b = hash(i + vec2(1.0, 0.0));
  float c = hash(i + vec2(0.0, 1.0));
  float d = hash(i + vec2(1.0, 1.0));
  return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) {
  vec2 p = fract(uv);                 // position inside the tile, 0..1
  vec2 world = uv * pitch;            // board points

  // Soft, wide bevel. The normal tilts outward near each side.
  float w = 0.22;
  float aL = 1.0 - smoothstep(0.0, w, p.x);
  float aR = 1.0 - smoothstep(0.0, w, 1.0 - p.x);
  float aT = 1.0 - smoothstep(0.0, w, p.y);
  float aB = 1.0 - smoothstep(0.0, w, 1.0 - p.y);
  vec2 bevel = vec2(aR - aL, aB - aT);
  vec3 n = normalize(vec3(bevel * 0.9 + (p - 0.5) * 0.3, 1.0));

  vec3 toLight = vec3(lightPos - world, lightHeight);
  float dist = length(toLight);
  vec3 L = toLight / dist;
  float att = 1.0 / (1.0 + pow(dist / 900.0, 2.0));

  float diffuse = max(dot(n, L), 0.0);
  vec3 H = normalize(L + vec3(0.0, 0.0, 1.0));
  float sheen = pow(max(dot(n, H), 0.0), 8.0);   // broad and weak, not a hard glint

  // Fog and grain: low-frequency clouds plus fine speckle, fixed to the board.
  float cloud = vnoise(world / 14.0) * 0.6 + vnoise(world / 5.0) * 0.4;
  float grain = hash(floor(world * 1.5));
  float frost = (cloud - 0.5) * 0.10 + (grain - 0.5) * 0.07;

  vec3 milk = vec3(0.90, 0.87, 1.0);
  vec3 rgb = mix(baseColor.rgb, milk, 0.30);
  rgb *= 0.70 + 0.55 * diffuse * att * 1.6;
  rgb += frost;
  rgb += milk * sheen * att * 0.35;

  float a = baseColor.a + frost * 0.8 + sheen * att * 0.12 + diffuse * att * 0.06;

  // Faint seam between tiles: darker line with a slightly milky edge beside it.
  float e = min(min(p.x, 1.0 - p.x), min(p.y, 1.0 - p.y));
  float seam = 1.0 - smoothstep(0.0, 0.025, e);
  float edgeGlow = (1.0 - smoothstep(0.0, 0.12, e)) * 0.05;
  rgb *= 1.0 - 0.35 * seam;
  a += 0.10 * seam + edgeGlow;

  return vec4(rgb, clamp(a, 0.0, 1.0));
}
