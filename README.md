# Viral Black Cat — Flutter Video Prototype

This milestone deliberately focuses on validating the two original cat videos in Flutter before implementing the game.

## What the prototype does

- Opens directly into the Video Lab.
- Plays the original bonking MP4 continuously.
- Plays the original clapping MP4 once.
- Uses an Android OpenGL ES external-texture shader to remove the green screen in real time.
- Provides checkerboard, dark, and electric-yellow preview backgrounds to make transparency and edge quality easier to inspect.
- Mutes the source clips and preserves their original playback speed and aspect ratio.
- Pauses playback when the Android activity is backgrounded and resumes when it returns.
- Releases the native player and rendering resources when the platform view is disposed.

## Original video assets

Both original MP4 files are committed in `assets/videos/`:

- `bonking_cat.mp4`
- `clapping_cat.mp4`

They are copied into Android app assets during the CI build so Android's `MediaPlayer` can decode them directly. No video re-encoding is performed.

## Build and test

A push to `main` or a manual run of **Actions → Flutter Video Prototype APK** performs:

1. Flutter dependency resolution.
2. Android host project generation.
3. Packaging of the two original videos for native playback.
4. Flutter static analysis and widget tests.
5. Debug APK build and artifact upload.

Download the APK from the successful workflow run's **Artifacts** section.

## Important platform and validation notes

- The native chroma-key renderer is Android-only. Other platforms display an explanatory placeholder.
- A successful CI build verifies compilation and widget tests, not the final GPU composition or visual quality.
- The transparent platform-view composition, green spill, fur edges, sustained playback, and lifecycle behavior still require testing on a physical Android device.
- Do not begin full game implementation until those visual and performance checks pass.
- No ads or game mechanics are included in this video-validation milestone.
