# Training Yard rendering spike — acceptance plan

This is the first vertical slice for BONK RUSH. It is not a menu mockup and not the finished game.

## Scene composition

- Portrait Android playfield with a compact, stylized industrial training arena.
- Bright electric-yellow accents, charcoal structural surfaces and controlled orange impact lighting.
- A readable ground plane, back wall, side structures and a simple perspective camera.
- One original target prop with a clear silhouette, depth, scale and a defined hit area.
- One target movement pattern with deterministic parameters.
- HUD reserved for Flutter overlay; no decorative app-style cards over the playfield.

## Interactions

1. Load the Training Yard scene.
2. Render a target at a known 3D position.
3. Project the target bounds into screen coordinates and accept a direct tap on the target.
4. Validate a timing window in game logic (initially deterministic/test-controlled; do not guess the cat video's impact timestamp).
5. On a valid hit, play a brief target hit/destruction effect and report the target's projected screen position to the video overlay.
6. Keep the supplied bonking clip's actual impact alignment as a separate calibration task based on frame-by-frame inspection of the original clip.
7. Play the supplied clapping clip only on full level victory.

## Original Training Yard asset set

The first pass should create and version the following original assets in this repository:

- Arena: modular floor, back wall and side barriers (GLB or procedural Filament geometry).
- Target: one normal target with emissive yellow hit marker and a readable hit volume.
- Materials: charcoal coated metal, yellow emissive accent, neutral target surface and orange impact material.
- Effects: impact flash, sparks and debris (procedural particles initially).
- Lighting: warm key light, cool/neutral fill and restrained emissive accents.

No downloaded third-party model is required for this spike. If external assets are later introduced, record their source, license and attribution alongside the asset.

## Performance and stability measurements

Record on physical hardware, not only emulator/CI:

- Device model, SoC/GPU, Android version, display refresh rate and Filament backend.
- Average and 1% low frame rate / frame-time distribution during idle, target movement and impact.
- Peak/steady memory, thermal throttling observations and battery behavior during a 10-minute run.
- Video decode smoothness and overlay composition while the scene animates.
- Pause/resume and 20 consecutive scene restart checks.

## Definition of done

- APK builds in GitHub Actions.
- A playable 3D scene is visible and touch interaction works.
- No critical crash, black frame, leaked native surface or stuck video after repeated restarts.
- Results and known limitations are recorded in this document or a linked test report.
- Physical-device performance remains explicitly **unverified** until a device run is recorded.