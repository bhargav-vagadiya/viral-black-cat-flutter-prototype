# BONK RUSH Original Asset Catalogue

All assets in this catalogue are original project-created assets. The two supplied cat videos are preserved unchanged; no paid asset packs or unapproved stock assets are used.

## 3D environment

### `assets/models/bonk_rush_arena.gltf`

- Format: glTF 2.0 JSON with an embedded base64 binary geometry buffer
- Geometry buffer: 341,640 bytes
- Materials: 7 PBR materials
- Primitives: 7 material batches
- Runtime: Android Filament 1.81.0 through `ModelViewer.loadModelGltf`
- External files/network dependencies: none

Original art direction:
- Obsidian charcoal concrete floor and gunmetal trim
- Electric-yellow perimeter rails, inlays and safety markings
- Orange training targets with yellow bullseye plates
- Violet boss target
- Red warning/decoy markers
- Warm-white target highlights

Environment composition:
- Raised square training deck with a high-contrast perimeter
- Inlaid floor lanes and a central arena emblem
- Three prominent target pylons, including a larger boss target
- Red warning posts on the side lanes
- Rear industrial pylons and a suspended arena sign frame

The model is authored in metres, centred around the origin, and uses a single self-contained glTF scene. It is intentionally lightweight and uses primitive geometry rather than high-resolution texture maps.

## Preserved source assets

- `assets/videos/bonking_cat.mp4` — supplied original axe/bonk cat video; do not trim, recolor, re-encode or replace.
- `assets/videos/clapping_cat.mp4` — supplied original celebration video; do not trim, recolor, re-encode or replace.
- `assets/shaders/chroma_key.frag` — chroma-key shader used to composite the supplied footage.

## Runtime integration

The Android Filament platform view loads `bonk_rush_arena.gltf` directly from the APK assets. The embedded glTF buffer is decoded locally; it does not require a network fetch.

## Asset production rules

1. Create original assets and commit their source/artifact to this repository.
2. Preserve both user-provided cat videos byte-for-byte.
3. Prefer low-poly geometry, material batching, small embedded buffers and no runtime network dependencies.
4. Keep the portrait Android layout and the electric-yellow / charcoal / orange visual identity.
5. Record each asset's format, dimensions/geometry scale, dependencies and integration status here.

## Next asset batches

- Independently addressable target meshes (normal, moving, decoy and boss) for runtime animation and destruction.
- Axe impact / hit flash, sparks, flame burst, debris and shockwave effects.
- Original HUD icons, booster icons, campaign level art and result-screen treatments.
- Arena variants for later campaign worlds.

These are production tasks, not claims that the current arena file already contains those systems.
