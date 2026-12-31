// Glossy covered tile. One rectangle covers the visible grid; the shader finds
// each tile from the world position. Light position is in world coordinates.
uniform vec2 lightPos;
uniform float lightHeight;
uniform float pitch;
uniform vec4 baseColor;

varying vec2 vWorld;

#ifdef VERTEX
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vWorld = vertex_position.xy;
  return transform_projection * vertex_position;
}
#endif

#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) {
  vec2 p = fract(vWorld / pitch);          // position inside the tile, 0..1

  // Beveled edge: the normal tilts outward near each side.
  float w = 0.14;
  float aL = 1.0 - smoothstep(0.0, w, p.x);
  float aR = 1.0 - smoothstep(0.0, w, 1.0 - p.x);
  float aT = 1.0 - smoothstep(0.0, w, p.y);
  float aB = 1.0 - smoothstep(0.0, w, 1.0 - p.y);
  vec2 bevel = vec2(aR - aL, aB - aT);
  vec2 dome = (p - 0.5) * 0.8;             // slight curve so the glint moves across the face
  vec3 n = normalize(vec3(bevel * 1.5 + dome, 1.0));

  vec3 toLight = vec3(lightPos - vWorld, lightHeight);
  float dist = length(toLight);
  vec3 L = toLight / dist;
  float att = 1.0 / (1.0 + pow(dist / 450.0, 2.0));

  float diffuse = max(dot(n, L), 0.0);
  vec3 H = normalize(L + vec3(0.0, 0.0, 1.0));
  float spec = pow(max(dot(n, H), 0.0), 60.0);

  // Soft glass band on the upper half of each tile.
  float band = smoothstep(0.55, 0.0, p.y) * 0.10;

  vec3 rgb = baseColor.rgb * (0.55 + 0.75 * diffuse * att * 2.0);
  rgb += vec3(1.0, 0.97, 1.0) * (spec * att * 2.5 + band);
  float a = baseColor.a + spec * att * 1.5 + band * 0.6 + diffuse * att * 0.15;

  // Thin dark seam between tiles.
  float e = min(min(p.x, 1.0 - p.x), min(p.y, 1.0 - p.y));
  float seam = 1.0 - smoothstep(0.0, 0.03, e);
  rgb *= 1.0 - 0.45 * seam;
  a += 0.12 * seam;

  return vec4(rgb, clamp(a, 0.0, 1.0));
}
#endif
