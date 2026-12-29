// A corner of a face, or of a filled area.
uniform Frame {
  // To pixels from the middle of the picture: X right, Y down, Z towards the
  // viewer.
  mat4 view;
  // Half the width and height, 1 / the distance of the eye (0 for a parallel
  // view), and how wide lines are.
  vec4 size;
  // Depth is x * Z + y. Then how far to lift what is drawn, and whether to
  // draw see-through faces (1) or the others (0).
  vec4 depth;
  // The colour of the background, and how to light faces.
  vec4 paper;
  // What each part of a direction adds to the light, and what there is anyway.
  vec4 light;
}
frame;

in vec3 position;
// Of the surface here, and of the triangle as it is.
in vec3 normal;
in vec3 flat_normal;
// How much further back than others it goes.
in float back;
// 0xRRGGBB as a number, then how solid; 0 to leave it out. To that is added
// twice the number of the CadFinish.
in vec2 paint;

out vec4 v_color;
out float v_light;
// How bright its shine is, where that starts, how much darker it gets away
// from the light, and how much of its own colour the shine has.
out vec4 v_finish;
// What the fragment shader needs of the frame comes from here, so that they
// don't share a uniform.
out vec4 v_paper;

void main() {
  v_paper = frame.paper;
  bool glass = frame.depth.w > 0.5;
  float finish = floor(paint.y / 2.0);
  float solid = paint.y - 2.0 * finish;
  // As CadFinish has them.
  v_finish = finish < 0.5   ? vec4(110.0 / 255.0, 0.72, 0.0, 0.0)
             : finish < 1.5 ? vec4(0.04, 0.6, 0.0, 0.0)
             : finish < 2.5 ? vec4(0.7, 0.88, 0.0, 0.0)
             : finish < 3.5 ? vec4(0.5, 0.5, 0.3, 0.4)
                            : vec4(1.0, 0.78, 0.7, 0.4);
  if (solid <= 0.0 || glass != (solid < 0.999)) {
    gl_Position = vec4(0.0, 0.0, 2.0, 1.0);
    v_color = vec4(0.0);
    v_light = 0.0;
    return;
  }
  vec4 p = frame.view * vec4(position, 1.0);
  float near = frame.size.z;
  float w = 1.0 - p.z * near;

  // How fast its depth on the picture changes: faces go that much further
  // back for the lines on them to show.
  vec3 n = mat3(frame.view) * flat_normal;
  float nz = n.z - dot(n, p.xyz) * near;
  float slope = max(abs(n.x), abs(n.y)) / max(abs(nz), 1e-20);
  float lift = frame.depth.z - (min(24.0, slope) * frame.size.w + 0.25) * back;
  gl_Position = vec4(p.x / frame.size.x, -p.y / frame.size.y,
                     p.z * frame.depth.x +
                         (frame.depth.y + lift * frame.depth.x) * w,
                     w);

  vec3 s = normalize(mat3(frame.view) * normal);
  s.y = -s.y;
  if (s.z < 0.0) s = -s;
  v_light = clamp(frame.light.w + dot(frame.light.xyz, s), 0.25, 1.0);
  v_color = vec4(floor(paint.x / 65536.0), floor(mod(paint.x / 256.0, 256.0)),
                 mod(paint.x, 256.0), 0.0) /
            255.0;
  v_color.a = solid;
}
