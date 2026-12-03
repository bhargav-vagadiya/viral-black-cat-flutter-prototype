# Android host setup and Filament Training Yard spike

## Android project ownership

The Android host project is committed under `android/`. CI must build these committed files directly; it must not run `flutter create` or patch Gradle files during a normal build.

- Kotlin Gradle DSL project and app module are committed.
- Filament 1.81.0 dependencies are declared in `android/app/build.gradle.kts`.
- `MainActivity.kt` registers both the chroma-video and Training Yard platform views and forwards Activity pause/resume events.
- The original MP4 files and the Training Yard GLB are packaged directly from the repository's `assets/videos/` and `assets/models/` directories through the Android app asset source sets.
- Gradle wrapper scripts and JAR must be committed; the one-time manual wrapper workflow generates and commits them.

## Filament Training Yard

- `FilamentTrainingYardPlatformView.kt` hosts Google's Filament `ModelViewer` on a native Android `SurfaceView` and drives rendering from Android Choreographer vsync callbacks.
- `assets/models/training_yard.glb` is an original procedural blockout containing a charcoal floor, electric-yellow barriers and an orange target.
- `TrainingYardScreen` hosts the native renderer using the registered `bonk_rush/training_yard` platform view.
- The existing green-screen cat video renderer remains registered as `viral_black_cat/chroma_video`.

## Current limitations

This remains a renderer integration spike and environment blockout, not finished BONK RUSH gameplay.

- The target is static. Movement, target hit-testing, timing validation, attack animation, destruction, particles, camera shake, audio and gameplay HUD are not implemented in this spike.
- The model is a deliberately simple blockout, not final world art.
- The cat video is not composited into the Filament scene. Android SurfaceView ordering and video overlay composition still require a dedicated test.
- No physical-device frame pacing, thermal, memory or sustained-session measurements have been recorded.
- A committed Gradle project is not the same as a successful build. Run the manual validation workflow and inspect its APK artifact before considering the Android host build-verified.

## Manual validation

1. Run **Complete Android Gradle Wrapper** once to commit the official wrapper scripts and JAR, then build/test.
2. Run **BONK RUSH Android CI** for subsequent builds. It consumes the committed Android project and does not regenerate it.
3. Install the APK on a physical Android device and verify the Training Yard and both existing cat-video surfaces.
4. Record GPU backend, frame-time distribution, memory, thermal behavior and lifecycle stability.
5. Add target projection and tap hit-testing, then a deterministic target motion loop.
6. Prototype video composition at the target's projected screen location; do not claim success until tested on hardware.

## References

- Filament Android setup and Maven artifacts: https://github.com/google/filament
- Filament ModelViewer API: https://github.com/google/filament/blob/main/android/filament-utils-android/src/main/java/com/google/android/filament/utils/ModelViewer.kt
