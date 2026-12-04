# BONK RUSH

BONK RUSH is an Android-first timing-action game built with Flutter and a native Google Filament arena renderer.

## Current game implementation

- Launches directly into the playable BONK RUSH arena; the old prototype home and video-lab flow is no longer the app entry point.
- Uses the native Filament Training Yard as the 3D scene.
- Places selectable targets, decoys and boss targets over the arena with animated movement.
- Includes a timing-window BONK action, score, combo, lives, countdown, pause, restart, level progression, and win/fail states.
- Plays the original clapping-cat clip on victory and bonking-cat clip on failure.
- Persists campaign progress and level selection on device.
- Keeps the original MP4 files unmodified.

## Rendering and platform architecture

- Flutter: HUD, touch interaction, game state, campaign progression and results.
- Android Filament platform view: 3D Training Yard scene.
- Android native OpenGL ES / MediaPlayer platform view: original cat video playback with chroma-key transparency.
- Android build is produced by GitHub Actions; no local Unity installation is required.

## Build

Run **Actions → BONK RUSH Android Build and APK Release** manually, then download the APK artifact/release from the successful workflow run.

The CI build verifies compilation and automated checks. It does not replace physical-device validation of frame pacing, thermal behavior, GPU compatibility or video composition.

## Remaining game-production work

The current implementation is the first playable game foundation, not the final content-complete release. The next implementation work is to move target meshes, target hit testing and impact effects into the Filament scene; align the bonking-cat overlay to the inspected impact frame; add the full campaign/Endless Rush progression and booster economy; and tune the arena art, animation, audio and device performance. Ads remain deferred until the core game is stable.

## Repository assets

- `assets/models/training_yard.glb` — current Training Yard environment.
- `assets/videos/bonking_cat.mp4` — original failure/bonk clip.
- `assets/videos/clapping_cat.mp4` — original victory clip.
- `assets/shaders/chroma_key.frag` — chroma-key shader.
