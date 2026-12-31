// Frosted acrylic covered tiles. The mesh covers the whole board, with
// texture coordinates in tile units (u = column, v = row). So fract(uv) is the
// position inside a tile and the grid always matches the board, however the
// camera moves. lightPos is in board points (same space as uv * pitch).
uniform vec2 lightPos;
uniform float lightHeight;
uniform float pitch;
uniform vec4 baseColor;
uniform vec3 brokenColor;
uniform vec2 gridSize;
uniform Image stateTex; // one texel per tile: r = broken, g = exploded mine

// Baked light from flags, numbers and mines: rgb = light color * strength.
// It covers the whole board and is sampled with linear filtering.
uniform Image lightTex;
uniform vec2 boardSize;      // board size in points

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

  vec2 cell = min(floor(uv), gridSize - 1.0);
  vec4 st = Texel(stateTex, (cell + 0.5) / gridSize);
  float broken = st.r;
  float exploded = st.g;
  float refl = mix(1.0, 0.2, broken);  // broken tiles reflect much less light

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

  // Light from flags, numbers and mines. The field gives color and amount. Its
  // gradient points toward the nearest light, which gives a light direction for
  // the same bevel shading the orbiting light gets.
  vec2 fuv = world / boardSize;
  vec2 ox = vec2(0.3 * pitch / boardSize.x, 0.0);
  vec2 oy = vec2(0.0, 0.3 * pitch / boardSize.y);
  vec3 fc = Texel(lightTex, fuv).rgb;
  vec3 third = vec3(0.3333);
  vec2 g = vec2(dot(Texel(lightTex, fuv + ox).rgb - Texel(lightTex, fuv - ox).rgb, third),
                dot(Texel(lightTex, fuv + oy).rgb - Texel(lightTex, fuv - oy).rgb, third));
  float gl = length(g);
  vec2 dirXY = g / max(gl, 0.00001) * smoothstep(0.0, 0.03, gl) * 1.2;
  vec3 Lf = normalize(vec3(dirXY, 1.0));
  vec3 Hf = normalize(Lf + vec3(0.0, 0.0, 1.0));
  float df = max(dot(n, Lf), 0.0);
  float sf = pow(max(dot(n, Hf), 0.0), 8.0);
  vec3 warm = fc * (df * 0.8 + sf * 0.6);
  float warmLum = dot(warm, third);

  // Fog and grain: low-frequency clouds plus fine speckle, fixed to the board.
  float cloud = vnoise(world / 14.0) * 0.6 + vnoise(world / 5.0) * 0.4;
  float grain = hash(floor(world * 1.5));
  float frost = (cloud - 0.5) * 0.10 + (grain - 0.5) * 0.07;

  vec3 milk = vec3(0.90, 0.87, 1.0);
  vec3 rgb = mix(baseColor.rgb, milk, 0.18);
  rgb *= 0.70 + 0.55 * diffuse * att * 1.6;
  rgb += frost;
  rgb += milk * sheen * att * 0.35;
  rgb += warm;

  float a = baseColor.a + frost * 0.8 + sheen * att * 0.12 + diffuse * att * 0.06 + warmLum * 0.15;

  // Broken tiles are flat dark indigo, with a soft inner shadow on the top and left.
  vec3 rgbB = brokenColor * (0.75 + refl * 0.5 * diffuse * att * 1.6) + frost * 0.4;
  rgbB *= 1.0 - 0.45 * max(aT, aL);
  rgbB += milk * sheen * att * 0.35 * refl;
  rgbB += warm * refl;
  rgbB = mix(rgbB, rgbB * 0.3 + vec3(0.30, 0.04, 0.07), exploded);
  rgb = mix(rgb, rgbB, broken);
  a = mix(a, 0.96, broken);

  // Clear tile boundary, independent of the light: a dark groove with a
  // bright thin line just inside it. Widths are in tile units (1 = 48.75 pt).
  float e = min(min(p.x, 1.0 - p.x), min(p.y, 1.0 - p.y));
  float groove = 1.0 - smoothstep(0.018, 0.034, e);                // ~1.5 pt, dark
  float rim = smoothstep(0.034, 0.05, e) * (1.0 - smoothstep(0.05, 0.085, e)); // ~1.5 pt, bright
  rgb = mix(rgb, vec3(0.03, 0.01, 0.07), 0.85 * groove);
  a = mix(a, 0.85, groove);
  rgb += vec3(0.85, 0.80, 1.0) * rim * 0.30 * (1.0 - 0.6 * broken);
  a += rim * 0.22;

  return vec4(rgb, clamp(a, 0.0, 1.0));
}
