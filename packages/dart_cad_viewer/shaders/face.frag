in vec4 v_color;
in float v_light;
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
    float shine = max(0.0, (s - 0.72) / 0.28);
    c = c * s + 110.0 / 255.0 * shine * shine;
  } else if (how < 4.5) {
    float t = max(0.0, (s - 0.25) / 0.75);
    c = mix(vec3(10.0, 25.0, 110.0) / 255.0 + 0.35 * c,
            vec3(95.0, 85.0, 30.0) / 255.0 + 0.6 * c, t);
  } else {
    c = vec3(208.0 / 255.0 * s);
  }
  frag_color = vec4(min(c, 1.0) * v_color.a, v_color.a);
}
