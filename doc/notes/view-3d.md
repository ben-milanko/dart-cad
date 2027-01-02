# 3D view notes

Read before work on rendering, picking or the turned view.

- Flow: `CadDisplayListBuilder(spatial: true)` keeps heights and faces,
  `CadScene` flattens them, then Flutter GPU (`dart_cad_viewer/lib/src/gpu/`)
  or `CadSceneRenderer` draws. A change of looks goes in both.
- Boxed MCP pictures use a separate parallel projection and software
  renderer. Keep the plane and depth tests for labels in `agent_picture.dart`
  in step with `CadSceneView`. Plain pictures capture the live view.
- The fallback is used on the web, without Impeller, and for drawings with
  scans. The developer tools (F12) say which one draws, and why.
- `CadView` lies on top, clear, and takes the pointer; `CadSceneView` paints
  beneath. `CadLens` maps screen and drawing, so 2D commands, snaps and grips
  work while turned. New objects are level.
- In `CadSceneController`, `scene` is the whole model and `shown` is what the
  cutting plane leaves of it. Anything that picks, highlights or draws uses
  `shown`; fitting uses `scene`.
- `scene.pick` answers from the last picture.
- Materials show only in the Realistic style. `CadFinish.lit` and
  `shaders/face.frag` do the same sums, and so do `CadSeenLight.on` and
  `face.vert`: change both, then run the graphics card tests.
- Shader traps: the same uniform block in both shaders crashes Vulkan.
  `HostBuffer` fails when something doesn't fit in the rest of its block, so
  only small pieces go there. Bindings stay for the next pipeline, so call
  `clearBindings` first. Ask for `r8g8b8a8UNormInt`: Macs with a wide colour
  display refuse the default format.
- dart2js has no 64-bit reads (`getUint64` throws): use `int64At` in `cad_dwg`.
- DWG visual style numbers 8, 9, 23, 24 and 25 are from general knowledge, with
  no sample to check against.
- Not there: shadows, textures, two cutting planes, scans on the card.
