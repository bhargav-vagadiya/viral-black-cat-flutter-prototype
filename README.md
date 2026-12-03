# Viral Black Cat — Flutter Rendering Prototype

A separate technical spike for validating real-time green-screen removal on the original Viral Black Cat videos before deciding whether to migrate the game from Unity.

## Goal

- Play the original bonking and clapping clips on Android.
- Validate a real video-texture chroma-key path, not just a shader over a placeholder.
- Keep a raw-video baseline and compare image quality/performance.
- Run a tiny Flame gameplay layer alongside video playback.

> Flame handles gameplay. It does not provide chroma-keying. The shader/render bridge must process decoded video frames.

## Assets

Place the source videos at:
- `assets/videos/bonking_cat.mp4`
- `assets/videos/clapping_cat.mp4`

The source Unity repository contains these two original MP4 assets. The GitHub connector can inspect the source tree but cannot transfer binary MP4 blobs through its text-only file API. To copy them safely without uploading them in chat, open this repository in Codespaces, authenticate with `gh auth login` if needed, and run `bash tooling/copy_source_videos.sh`.

## Setup

Install Flutter stable and Android SDK, then run `flutter pub get` and `flutter run` after generating/adding the Android host platform directory.

## Technical decision gate

`video_player` exposes video as a platform texture; its normal widget is not automatically a sampler input to a custom `FragmentProgram`. A Flutter overlay shader cannot simply read pixels from the widget beneath it. The next real chroma-key experiment is a Kotlin/OpenGL ES renderer (MediaCodec -> SurfaceTexture external OES texture -> chroma-key fragment shader -> Flutter TextureRegistry output), or a short alpha-video preprocessing test. See `docs/RENDERING_SPIKE.md`.

Do not build the full game until actual keyed playback is demonstrated on a physical Android device.