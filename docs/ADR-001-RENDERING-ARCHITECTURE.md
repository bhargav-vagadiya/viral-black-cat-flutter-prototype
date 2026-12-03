# ADR-001: BONK RUSH rendering architecture

- Status: **Proposed for validation** (not yet device-approved)
- Date: 2026-12-03
- Scope: Android-first Training Yard rendering spike

## Decision

Keep Flutter for the application shell (boot flow, campaign/world navigation, settings, progression and non-real-time overlays), but do not use Flutter widgets as the primary game renderer.

Prototype **Google Filament on Android** as the dedicated real-time 3D renderer, hosted in a native Android platform view. Keep gameplay simulation/render updates on the native rendering side and exchange compact input/state messages with Flutter. Retain the existing native MediaPlayer + OpenGL ES chroma-key path for the supplied cat clips during the first spike; validate composition and layering before committing to that integration.

This is a technology decision to test, not a claim that the game is already 3D or performance-qualified.

## Why Filament is the leading candidate

- BONK RUSH's approved art direction calls for a stylized 3D arena with depth, lighting, shadows, moving targets and impact effects.
- Filament is a real-time physically based renderer with Android Java/JNI APIs, OpenGL ES 3.0+ and Vulkan backends, and can render to SurfaceView or TextureView.
- Its Android libraries are published through Maven Central. The spike can therefore be built in GitHub Actions without requiring the developer to install Unity locally.
- The current Android video path already uses a native OpenGL ES platform view. Keeping video decoding native avoids routing decoded video frames through Dart.

## Alternatives considered

### Flame as the main renderer

Flame provides a useful game loop, component system, sprites, particles, effects, input and collision support. Its core rendering model is 2D. The Flame ecosystem lists a 3D bridge (flame_3d_component for flutter_scene), but this project should not assume that a 2D-first engine meets the desired 3D presentation without a separate visual and performance proof. Flame remains suitable for a 2D/2.5D alternative if the Filament spike fails.

### Flutter CustomPainter / ordinary widgets

Not selected for the arena. They are appropriate for menus and HUD overlays, but would make the requested 3D scene, lighting, depth and effects a custom rendering-engine project.

### Unity

Unity remains the untouched reference repository, but the current delivery workflow is Android/Flutter CI and the user does not have a suitable local Unity workstation. Reopening a Unity-based build pipeline would add editor/licensing/build-agent constraints rather than validate the current Flutter destination.

## Proposed runtime split

- **Flutter:** home, campaign map, level selection, pause/results/settings, progression and accessibility UI.
- **Filament Android view:** arena, camera, 3D targets, target movement, hit feedback, particles, lighting and destruction.
- **Native video view:** supplied bonking/clapping MP4 decoding and green-screen removal; overlay placement is driven by the 3D target's projected screen position.
- **Game rules:** deterministic, testable logic separated from rendering; no game-critical timing based on widget rebuild cadence.
- **Assets:** versioned glTF/GLB models, textures and material definitions in the repository. Original procedural geometry may be used for the first spike.

## Mandatory spike exit gates

Do not call this architecture production-ready until all are demonstrated:

1. Android CI can resolve Filament dependencies and build a debug APK.
2. A real 3D Training Yard scene renders with perspective camera, depth-tested geometry, lighting, at least one animated target, touch hit-testing and a destruction/impact effect.
3. The cat video can be composited at the target's projected position without opaque black/green rectangles, incorrect z-order or major frame pacing regressions.
4. A physical Android device test records device model, Android version, renderer/backend, sustained frame pacing, memory, thermal behavior and video playback behavior.
5. The scene remains stable through pause/resume, rotation/configuration changes (or enforced portrait), and repeated level restarts.

The 60 FPS target is an acceptance goal on supported devices, not a guaranteed result until measured. Higher refresh rates are opportunistic and must not compromise stability or battery/thermal behavior.

## Risks and mitigations

- **Two native surfaces may compose poorly:** test Filament SurfaceView/TextureView and the video overlay immediately; if needed, move video composition into a shared rendering surface or use a SurfaceTexture-backed path.
- **Android GPU variation:** provide a documented minimum device profile and fallback quality tiers after profiling.
- **Asset pipeline mismatch:** pin Filament runtime and asset tools to the same release; do not mix matc/runtime versions.
- **Rendering thread and gameplay state drift:** use explicit thread-safe commands/events and fixed-step or delta-clamped simulation; keep scoring deterministic.
- **Current chroma key is preliminary:** inspect fur edges, green spill and transparency against the actual Training Yard materials.

## References

- Filament project and Android setup: https://github.com/google/filament
- Filament rendering to SurfaceView/TextureView: https://google.github.io/filament/dup/intro.html
- Flame engine capabilities: https://docs.flame-engine.org/latest/index.html
- Flame 3D bridge listing: https://github.com/flame-engine/flame