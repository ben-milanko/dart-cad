# DartCAD launch films

The app and SDK cuts each run for 21 seconds at 1920 × 1080 and 30 frames per second. Open `film.html` or `film.html?sdk` to preview the canvas timing. The drawings, folded part and dimensions are generated in code. The renderer adds the project logo. `score.cjs` synthesises the original stereo track.

Run from this folder with Node.js, Playwright, Chrome, ImageMagick and FFmpeg with x264, SVT-AV1 and Opus. For a global Playwright installation on macOS use

```sh
NODE_PATH="$(npm root -g)" CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" bash build.sh
```

The deliverables live in `site/assets/promo-{app,sdk}*`. The MP4 and WebM versions share the same edit. Keep the WebVTT text in sync with edits and verify the muted inline player, audio controls and reduced-motion poster on both pages.
