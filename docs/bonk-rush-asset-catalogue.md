# BONK RUSH Original Asset Catalogue

All assets in this catalogue are original project-created assets. The two supplied cat videos are preserved unchanged; no paid asset packs or unapproved stock assets are used.

## 3D environment and gameplay props

### `assets/models/bonk_rush_arena.gltf`

- Format: glTF 2.0 JSON with embedded base64 geometry buffers
- Runtime: Android Filament 1.81.0 through `ModelViewer.loadModelGltf`
- External files/network dependencies: none
- Materials: 14 PBR materials across the arena and gameplay props
- Scene roots: 7 independently named nodes

Arena composition:
- Raised square charcoal concrete deck with gunmetal trim
- Electric-yellow perimeter rails, floor inlays and safety markings
- Central arena emblem and industrial rear pylons
- Orange training-target pylons and a violet boss target
- Red warning/decoy markers and warm-white highlights

Gameplay nodes now included in the same scene:
| Node | Intended gameplay role |
|---|---|
| `Target_Normal` | Standard target; default timing-window challenge |
| `Target_Moving` | Moving target; position animation is driven by gameplay |
| `Target_Decoy` | Red penalty target; must not be bonked |
| `Target_Boss` | Larger boss target for multi-hit encounters |
| `Arena_Crate` | Destructible/obstacle prop for later level layouts |
| `Arena_Barrel` | Industrial obstacle and environment prop |

The target and prop meshes are separate glTF meshes and nodes, not baked into the arena floor. The arena now includes named instances for six normal targets, three moving targets, four decoys and one boss. Flutter sends live target positions and types through a per-platform-view MethodChannel; the Android Filament view applies local transforms to the matching named entities and hides unused instances. Flutter remains responsible for touch selection and game rules, while Filament renders the 3D target meshes. Successful hits freeze the selected target at its current position, apply a short scale-pop reaction in the native scene, then remove and replace the target after the impact beat. Boss targets recover after the reaction when they still have hit points.

## Preserved source assets

- `assets/videos/bonking_cat.mp4` — supplied original axe/bonk cat video; do not trim, recolor, re-encode or replace.
- `assets/videos/clapping_cat.mp4` — supplied original celebration video; do not trim, recolor, re-encode or replace.
- `assets/shaders/chroma_key.frag` — chroma-key shader used to composite the supplied footage.

## Runtime integration

The Android Filament platform view loads `bonk_rush_arena.gltf` from APK assets. The arena and gameplay-prop geometry are embedded in two local data-URI buffers; the Android resource callback decodes those buffers locally, without network access.

## Asset production rules

1. Create original assets and commit their source/artifact to this repository.
2. Preserve both user-provided cat videos byte-for-byte.
3. Prefer low-poly geometry, material batching, small embedded buffers and no runtime network dependencies.
4. Keep the portrait Android layout and electric-yellow / charcoal / orange visual identity.
5. Record each asset's format, dimensions/geometry scale, dependencies and integration status here.
6. Keep gameplay targets as independent named nodes so runtime code can animate and hide them separately.

## Remaining production work

- Native Filament entity lookup, target transforms and hit-state animation wired to Flutter gameplay.
- Full axe-footage impact-frame synchronization, sparks, flame burst, debris and shockwave effects.
- Original HUD and booster icons, campaign level art and result-screen treatments.
- Arena variants for later campaign worlds.
- Device profiling for sustained frame rate, memory and video/render synchronization.

These are remaining tasks, not claims that the current game already contains those systems.


## Hit feedback effects

Successful hits now trigger a short procedural impact burst in Flutter: an expanding electric-yellow shock ring, an inner orange ring, radial sparks and a brief white flash. The arena background receives a short decaying camera shake, and the player receives Android haptic feedback. These effects use runtime drawing and do not add external image/audio assets. The original bonking-cat MP4 remains unchanged and is still reserved for the failure result screen until its exact impact frame and playback timing are measured.

## Phase 1 combat implementation

- Generated level spawn positions now drive the live combat layout instead of a generic circular formation.
- Difficulty configuration drives target movement speed, reaction-window width and the required bonk quota.
- Successful hits trigger the supplied original `bonking_cat.mp4` as a short chroma-key overlay at the struck target, without modifying the source video.
- Successful hits also request a short native Android impact tone through the arena MethodChannel. The ToneGenerator is released with the platform view; audio failure is non-fatal.
- Bosses retain their multi-hit behaviour, and the campaign win condition uses the generated level's required bonk quota.
- The impact overlay currently starts at hit time; exact synchronization to the axe contact frame remains subject to measuring the source clip's frame timing and is not claimed as frame-accurate.

## Combat feedback additions

- Successful hit bursts now include radial sparks, small flying fragment shards, short flame tongues, a fading smoke halo and a white impact flash. These are procedural Flutter canvas effects; they are not yet physical 3D rigid-body debris.
- Successful, mistimed and decoy hits use separate native Android tone patterns. The tone generator is released with the platform view and failures are non-fatal.
- Penalty inputs are briefly debounced so a held/repeated tap cannot consume all lives in a single frame.
- Round duration now follows the generated level duration (bounded to 30–90 seconds) rather than forcing every round to at least 35 seconds.
- Widget smoke coverage now targets the BONK RUSH HUD, and deterministic campaign/difficulty tests cover level generation, arena bounds, timing-window bounds and invalid levels.
- A GitHub Actions validation workflow now runs Flutter analysis, tests and an Android debug APK build on development-branch pushes and pull requests.
