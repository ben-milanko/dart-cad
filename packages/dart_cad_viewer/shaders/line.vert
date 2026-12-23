// A corner of the strip that a line is drawn as.
uniform Frame {
  mat4 view;
  vec4 size;
  vec4 depth;
  // Which stroke of a hand this is, 1 or 2; 0 for a straight line.
  vec4 stroke;
}
frame;

// Along the line (0 or 1) and across it (-1 or 1).
in vec2 corner;
in vec3 from;
in vec3 to;
// Of the line, for a hand to miss by as much every time.
in float seed;
// 0xRRGGBB as a number, and 0 to leave it out, 1 for a line and 2 for the
// edge of a part, which is what a hand draws.
in vec2 paint;

out vec4 v_color;

float slip(float n) {
  return fract(sin(mod(seed, 4096.0) * 12.9898 +
                   (frame.stroke.x * 4.0 + n) * 78.233) *
               43758.5453) *
             2.0 -
         1.0;
}

void main() {
  gl_Position = vec4(0.0, 0.0, 2.0, 1.0);
  v_color = vec4(0.0);
  bool hand = frame.stroke.x > 0.5;
  // With strokes, straight lines are drawn before them.
  bool sketch = frame.stroke.y > 0.5;
  if (paint.y < 0.5 || sketch && hand != (paint.y > 1.5)) return;

  vec3 a = (frame.view * vec4(from, 1.0)).xyz;
  vec3 b = (frame.view * vec4(to, 1.0)).xyz;
  float near = frame.size.z;
  if (near > 0.0) {
    // Only what is before the eye.
    float most = 0.98 / near;
    if (a.z > most && b.z > most) return;
    vec3 d = b - a;
    if (a.z > most) a += d * ((most - a.z) / d.z);
    if (b.z > most) b -= d * ((b.z - most) / d.z);
    a /= 1.0 - a.z * near;
    b /= 1.0 - b.z * near;
  }
  float wide = frame.size.w;
  vec3 d = b - a;
  float length_ = length(d.xy);
  if (hand) {
    // The pieces of a curve are too short to go astray one by one.
    float off = length_ < 12.0 * wide ? 0.0 : 1.3 * wide;
    float over =
        length_ < 12.0 * wide ? 0.0 : min(0.05, 9.0 * wide / length_);
    a.xy += vec2(slip(0.0), slip(1.0)) * off;
    b.xy += vec2(slip(2.0), slip(3.0)) * off;
    a -= d * over;
    b += d * over;
    d = b - a;
    length_ = length(d.xy);
  }
  vec2 way = length_ > 1e-4 ? d.xy / length_ : vec2(1.0, 0.0);
  vec2 at = mix(a.xy, b.xy, corner.x);
  at += way * (corner.x * 2.0 - 1.0) * wide * 0.5;
  at += vec2(-way.y, way.x) * corner.y * wide * 0.5;
  float z = mix(a.z, b.z, corner.x) + frame.depth.z;
  gl_Position = vec4(at.x / frame.size.x, -at.y / frame.size.y,
                     clamp(z * frame.depth.x + frame.depth.y, 0.0, 1.0), 1.0);
  v_color = vec4(floor(paint.x / 65536.0), floor(mod(paint.x / 256.0, 256.0)),
                 mod(paint.x, 256.0), 255.0) /
            255.0;
}
