# Android Test Plan

## Setup
- [ ] Generate the Flutter Android host project with the installed stable Flutter SDK.
- [ ] Add both MP4 files under `assets/videos/`.
- [ ] Run `flutter pub get`, `flutter analyze`, and `flutter test`.
- [ ] Test on a physical Android phone; emulator video performance is not sufficient.

## Raw playback
- [ ] Bonking clip loops continuously.
- [ ] Clapping clip plays through once.
- [ ] Pause, resume, and scrub work.
- [ ] Switching clips disposes the old player.
- [ ] Background/foreground lifecycle is stable.

## Chroma key
- [ ] Verify the renderer samples actual video frames (not a static sample or overlay).
- [ ] Green is transparent over contrasting backgrounds.
- [ ] Fine fur edges remain acceptable.
- [ ] Green spill is controlled.
- [ ] No flashing at loop boundaries.

## Combined performance
- [ ] Flame target animation remains responsive during video playback.
- [ ] Run five minutes per clip.
- [ ] Record phone model, Android version, observed jank/FPS, memory, temperature, and errors.

## Decision
- [ ] PASS: proceed with Flutter + Flame architecture.
- [ ] FAIL: test native rendering alternatives or retain Unity.
