# Unity to Flutter Port — Status

## Destination and source of truth

- Flutter destination: `bhargav-vagadiya/viral-black-cat-flutter-prototype`, branch `main`.
- Unity reference: `bhargav-vagadiya/viral-black-cat`, branch `game`.
- The Unity repository is preserved unchanged by this port.
- The original MP4 files remain unchanged and are already included in the Flutter repository.

## Porting rules

1. Port implemented Unity behavior and values; do not invent missing behavior.
2. Keep the original cat video at normal speed and use its playback clock for hit timing.
3. Do not add guessed swing/impact timestamps. Unity's `Gameplay.unity` currently has an empty `impactWindows` array and deliberately blocks starting a round until calibration.
4. Do not implement ads as part of this port until the gameplay and video timing are validated.
5. CI success is not proof of Android device rendering, timing accuracy, or gameplay quality.

## Port milestones

### A — deterministic level-generation foundation (ported; CI pending)

Dart equivalents added:
- `lib/game/models/challenge_type.dart`
- `lib/game/models/level_config.dart`
- `lib/game/logic/difficulty_manager.dart`
- `lib/game/logic/challenge_library.dart`
- `lib/game/logic/level_seed_manager.dart`
- `lib/game/logic/level_generator.dart`
- `test/game/level_generation_test.dart`

The port carries over the Unity difficulty bands, objective/time/speed/reaction formulas, challenge unlock thresholds, per-campaign/per-level seed derivation, challenge selection, and bounded normalized spawn positions. The Dart seeded random generator is deterministic within the Flutter implementation; it is not intended to reproduce Unity's `System.Random` sequence byte-for-byte.

### B — video-clock and gameplay timing (not started)

Required before playable BONK input:
- Extend the native Android video renderer to expose prepared state, playback position, clip duration, pause, and resume through a Flutter platform channel.
- Add a Dart timing service that observes the native video clock and identifies configured swing windows.
- Port one-hit-per-swing, loop-cycle tracking, missed swings, score/combo, pause/resume, timeout, victory/failure, and results.
- Keep the start action disabled while calibrated impact windows are absent or invalid.

### C — targets and challenge behaviors (pending)

Unity has level-generation metadata and a TargetSpawner foundation, but its development notes say target prefabs and challenge-specific behaviors are not complete. Implement only after the gameplay timing foundation is integrated. Preserve safe normalized spawn bounds and seeded retries.

### D — boosters, inventory, shop, progression (pending)

Port the Unity rules:
- Slow Motion: targets move at 50% speed for 8 seconds; never slow the cat video.
- Mega Bonk: clear active normal targets only; do not clear decoys or bosses.
- Auto Aim: highlight a valid target and widen the timing window for 8 seconds; manual tap remains required.
- Extra Time: add 10 seconds.
- Each booster type can be used once per level; different types can be combined.
- Inventory is local. Do not grant booster rewards without a completed trusted reward flow.

### E — menus, polish, ads and release validation (pending)

Port level selection, shop, results and navigation; then apply the bright electric-yellow visual system. Ads remain out of scope until explicitly scheduled after gameplay validation. Test APK installation, video rendering, touch timing, pause/resume, memory, performance and safe areas on a physical Android device.

## Current limitation

The existing Flutter `GameScreen` is still a temporary demo with a sine-wave timing target and simplified win/loss rules. It is not a faithful port and must be replaced during milestone B. Do not present it as the completed game.


### B — native video clock bridge (source committed; CI/device validation pending)

Added:
- `ChromaVideoSurface.playbackSnapshot()` exposes prepared/playing state, current position and clip duration directly from the existing Android `MediaPlayer`.
- Per-platform-view Flutter `MethodChannel` supports `getPlaybackSnapshot`, `pause`, and `resume`; no second decoder/player is created.
- `ChromaCatVideoController` polls the native clock every 33 ms, publishes position/duration/readiness, and detects MediaPlayer loop resets with a cycle counter.
- Video Lab displays the live video position, duration, and detected loop number for visual verification.

Important:
- This is a source-level bridge. It is not yet device-verified for clock precision, loop-boundary detection, or lifecycle behavior.
- The 33 ms poll interval is an observation cadence, not a guarantee of 33 ms hit accuracy. MediaPlayer position reporting is millisecond-valued but may update at video-frame cadence.
- Gameplay has not yet been switched to this controller. Do not use the old sine-wave demo for timing.
- Next: wait for CI, install on Android, verify clock increments smoothly and loop count increments once per clip loop; then implement configured swing-window evaluation and one-hit-per-swing using (videoCycle, impactWindowIndex) as the unique swing key.
