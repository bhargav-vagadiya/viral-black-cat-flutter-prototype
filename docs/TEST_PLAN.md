# Android Video Prototype Test Plan

## Build gate

- [ ] Flutter analysis passes.
- [ ] Widget tests pass.
- [ ] Debug APK builds and is downloadable from GitHub Actions.
- [ ] APK installs and launches on an Android device.

## Raw video behavior

- [ ] Bonking clip starts automatically and loops continuously.
- [ ] Clapping clip starts automatically and plays once.
- [ ] Switching between clips disposes the previous native view/player.
- [ ] Playback stays at the original speed.
- [ ] Video audio is muted.
- [ ] The video remains portrait and does not stretch.

## Chroma key and transparency

- [ ] Green is transparent over checkerboard, dark, and yellow backgrounds.
- [ ] Black cat details remain opaque.
- [ ] Fine fur edges are acceptable.
- [ ] Green spill is sufficiently reduced.
- [ ] No black/green flash appears at loop boundaries.
- [ ] Transparent Android platform-view composition works on the target device.

## Lifecycle and performance

- [ ] Backgrounding the app pauses playback.
- [ ] Returning to the app resumes playback.
- [ ] Switching clips repeatedly does not leak player/GL resources.
- [ ] Run each clip continuously for at least five minutes.
- [ ] Record device model, Android version, visual artifacts, jank, memory, and temperature.

## Exit decision

Proceed to game integration only after the physical-device playback, chroma-key quality, lifecycle, and sustained-performance checks pass.
