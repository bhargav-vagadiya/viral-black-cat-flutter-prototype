# Viral Black Cat — Flutter Android Prototype

A Flutter/Android implementation of the Viral Black Cat timing game.

## Current implementation

- Bright electric-yellow game UI with a timing target, score, combo, countdown, and retry flow.
- Five-hit objective, three-miss failure condition, and increasing level objective.
- Four local gameplay boosters: Slow Motion, Mega Bonk, Auto Aim, and Extra Time. Each can be used once per level.
- Native Android video playback using MediaPlayer + SurfaceTexture + OpenGL ES.
- The OpenGL fragment shader keys green pixels and composites the original cat clip with transparency.
- Bonking clip loops during play and on failure; clapping clip plays once on victory.
- Video audio is muted.
- No advertising SDK or ad behavior is included.

## Original video assets

The manually triggered GitHub Actions workflow retrieves the two original MP4 files from the Unity source repository and stages them in both Flutter assets and Android app assets. You do not need Codespaces or manual file transfer.

## Build

Open **Actions → Flutter APK Build → Run workflow** only when you want to build. The workflow is intentionally manual-only; normal commits do not start GitHub Actions.

The workflow:
1. Checks out the original Unity video files.
2. Generates the Android host project.
3. Copies the MP4s into Android assets for native MediaPlayer.
4. Runs Flutter dependency resolution, static analysis, widget tests, and a debug APK build.
5. Uploads the APK as a workflow artifact.

## Important validation notes

The source code now contains a real Android OpenGL chroma-key renderer, not a Flutter overlay shader pretending to key video. However, final image quality, device GPU compatibility, transparency composition, memory use, and timing must still be validated on a physical Android device. The impact frame of the cat clip has not yet been calibrated, so the current gameplay timing target is a standalone prototype mechanic rather than a frame-synchronized bonk.

The game is an early playable prototype, not a store-ready release. The procedural challenge set, persistent progression, audio design, accessibility, device testing, and ad integration remain future work. Ads are deliberately excluded until requested.
