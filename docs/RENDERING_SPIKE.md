# Rendering Spike: Video Texture → Chroma-Key Shader

## Verified design constraint

The standard `video_player` widget presents decoded video through a platform texture. The widget does not expose the decoded frame as a normal Flutter `ui.Image` sampler for a custom `FragmentProgram`. Placing a shader widget above or below the video does not key the video pixels. Flame does not change this limitation.

The current repository contains the initial shader source and raw-video comparison screen, but the shader is not connected to the video texture. This is intentional and is labelled in the UI.

## Recommended next experiment: Android OpenGL ES bridge

1. Decode with Android MediaCodec to a Surface backed by SurfaceTexture.
2. Update the external OES texture per frame.
3. Render a full-screen quad with an OpenGL ES chroma-key fragment shader.
4. Expose output through Flutter's TextureRegistry.
5. Control play/pause/seek/loop through a MethodChannel.
6. Dispose the codec, Surface, SurfaceTexture, EGL state, and Flutter texture on controller shutdown.

## Alternative: alpha-video test

Pre-process a 2–3 second sample into an alpha-capable format. Confirm Android decoding, alpha preservation, file size, and edge quality before converting either full source clip.

## Test protocol

- Establish raw playback baseline at original 720×1280 / 30 fps.
- Verify loop, pause/resume, clip switching, and app lifecycle.
- Confirm actual decoded video frames are sampled by the key shader and transparency appears over a checkerboard.
- Tune similarity, edge softness, and despill against both real clips.
- Run five minutes per clip on the target Android device.
- Record phone model, Android version, renderer, observed jank, memory, temperature, and errors.

## Exit gate

Do not migrate the full game until keyed playback works on the actual target phone, edges are acceptable, five-minute playback is stable, and the Flame overlay remains responsive.
