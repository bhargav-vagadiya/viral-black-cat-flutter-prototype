# Rendering Spike: Filament Training Yard blockout

## Implemented in the repository

- Filament 1.81.0 Android artifacts are pinned by `tooling/patch_filament_gradle.py` and injected into the generated Android app module by the manual GitHub Actions workflow.
- `FilamentTrainingYardPlatformView.kt` hosts Google's Filament `ModelViewer` on a native Android `SurfaceView`, drives rendering from Android Choreographer vsync callbacks, and pauses/resumes with the Activity lifecycle.
- `assets/models/training_yard.glb` is an original, procedurally generated glTF binary blockout. It contains a charcoal floor, electric-yellow barriers and an orange target.
- `TrainingYardScreen` hosts the native renderer and is reachable from the home screen using the 3D Training Yard rendering-spike entry.
- The original green-screen cat videos and existing chroma-key renderer are retained unchanged.

## Current limitations

This is a renderer integration spike and environment blockout, not the finished BONK RUSH gameplay scene.

- The target is static. Movement, target hit-testing, timing validation, attack animation, target destruction, particles, camera shake, audio and gameplay HUD are not implemented in this spike.
- The model is a deliberately simple original blockout, not final world art.
- The cat video is not yet composited into the Filament scene. Android SurfaceView ordering and video overlay composition must be validated separately before selecting the final surface strategy.
- No physical-device frame pacing, thermal, memory or sustained-session measurements have been recorded.
- CI has not yet been run after adding Filament. The workflow is intentionally manual-only; trigger it from GitHub Actions to compile and test this spike.

## Next validation steps

1. Run the manual Android CI workflow and resolve any Kotlin/Gradle/API integration issues.
2. Install the APK on a physical Android device and verify the Training Yard blockout renders correctly.
3. Record GPU backend, frame-time distribution, memory, thermal behavior and lifecycle stability.
4. Add target projection and tap hit-testing, then a deterministic target motion loop.
5. Prototype video composition at the target's projected screen location; do not claim success until tested on hardware.

## References

- Filament Android setup and artifacts: https://github.com/google/filament
- Filament ModelViewer API: https://github.com/google/filament/blob/main/android/filament-utils-android/src/main/java/com/google/android/filament/utils/ModelViewer.kt
