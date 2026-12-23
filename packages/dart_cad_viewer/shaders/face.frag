in vec4 v_color;
in float v_light;
in vec4 v_finish;
// The colour of the background, and how to light faces.
in vec4 v_paper;

out vec4 frag_color;

// As CadViewStyle.lit does it.
void main() {
  float how = v_paper.w;
  float s = v_light;
  vec3 c = v_color.rgb;
  if (how < 0.5) {
    // As it is.
  } else if (how < 1.5) {
    c = v_paper.rgb;
  } else if (how < 2.5) {
    c *= s;
  } else if (how < 3.5) {
    float near = max(0.0, (s - v_finish.y) / (1.0 - v_finish.y));
    c = c * max(0.0, s - v_finish.z * (1.0 - s)) +
        v_finish.x * near * near * mix(vec3(1.0), c, v_finish.w);
  } else if (how < 4.5) {
    float t = max(0.0, (s - 0.25) / 0.75);
    c = mix(vec3(10.0, 25.0, 110.0) / 255.0 + 0.35 * c,
            vec3(95.0, 85.0, 30.0) / 255.0 + 0.6 * c, t);
  } else {
    c = vec3(208.0 / 255.0 * s);
  }
  frag_color = vec4(min(c, 1.0) * v_color.a, v_color.a);
}
