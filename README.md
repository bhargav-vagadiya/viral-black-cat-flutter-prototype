# Viral Black Cat — Axe Attack

A clean rebuild of the game around the original viral black-cat footage.

## Gameplay
- Follow the moving target around the strike ring.
- Tap **BONK NOW** (or the arena) when the target reaches the gold strike window.
- A successful hit freezes the round and plays the original bonking-cat clip on the damaged target.
- The clip is not synchronized to the target animation; it is triggered only after the hit is confirmed.
- Misses consume one of three lives. Successful hits increase score and combo.

## Assets
The original `bonking_cat.mp4` and `clapping_cat.mp4` files are preserved unchanged under `assets/videos/`.

## Build
Run `flutter pub get`, `flutter analyze`, `flutter test`, then `flutter build apk --release`.

## Android delivery
The single GitHub Actions workflow is manually triggered only. It publishes the APK directly as a GitHub Release asset; it does not create a ZIP archive. No push, pull-request, schedule, or other automatic trigger is configured.
