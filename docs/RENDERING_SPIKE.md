# Rendering Spike: Native Android Chroma-Key Playback

## Current implementation

The Android Video Lab uses a native `MediaPlayer` that decodes each bundled MP4 into a `SurfaceTexture`. An OpenGL ES 2.0 renderer samples the external OES texture, calculates green dominance, suppresses green spill, and outputs premultiplied alpha to a translucent `GLSurfaceView` hosted as a Flutter Android platform view.

The Flutter fragment shader in `assets/shaders` was removed from the active path because `video_player` does not expose its decoded platform texture as a regular Flutter shader sampler.

## Constraints

- Native rendering currently targets Android only.
- The original MP4 files are decoded directly and are not re-encoded.
- The current green key thresholds are initial tuning values, not a claim of final edge quality.
- Platform-view transparency and SurfaceView composition vary across Android devices and must be checked on the actual target hardware.

## Validation protocol

1. Confirm both original clips decode and display at their intended portrait aspect ratio.
2. Confirm the bonking clip loops and the clapping clip plays once.
3. Inspect checkerboard, dark, and yellow backgrounds for transparent green pixels.
4. Inspect fur edges and black-cat details for green spill or accidental transparency.
5. Switch clips repeatedly and background/foreground the app.
6. Run each clip for five minutes and record jank, memory, temperature, and device details.

## Exit gate

Do not proceed with full game integration until the APK builds, both videos behave correctly, keyed transparency is visually acceptable, and playback remains stable on a physical Android device.
