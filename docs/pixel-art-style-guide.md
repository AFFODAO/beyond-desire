# Pixel Art Style Guide

This guide records the scale rules used by the current Godot scenes. Keep the
existing project coordinates and art; use these measurements when adding
props, actors, and facades in later phases.

## World and pixel density

- The base world tile is **16 x 16 world pixels** (`TileSet.tile_size` in
  `resources/world/town_terrain.tres`). Terrain atlas cells and transitions
  use this size.
- Draw pixel-art primitives at 1 world unit per source pixel. Avoid scaling an
  individual world sprite to fractional values.
- The project renders a **640 x 360** viewport into a **1280 x 720** window
  using integer viewport stretch (2x). The Compatibility renderer and nearest
  canvas texture filtering remain enabled.
- Keep the high-resolution heroine portraits in `assets/heroines/` at their
  supplied resolution. These are presentation art, not world sprites.

## Actors and alignment

- Runtime sprite frames are **32 x 32 px** atlas cells; visible silhouettes
  occupy about 12-20 px wide and 26-30 px high. Heroine/resident widths sit
  mostly in the Phase 1 14-16 px target; running poses may extend wider.
- The player and NPC collision capsule remains **10 x 18** and is centered one
  pixel above the actor origin. It represents the lower-body footprint, not
  the full visible sprite.
- Keep the existing actor origin and Y-sort/collision placement. The sprite
  child is offset by -6 px so its fixed atlas baseline lands near y=+9; do not
  recenter the actor root on the head or torso.
- Y-sort all actors and building fronts by the existing actor root. Use 1-pixel
  movement details and animation offsets so they remain crisp at integer
  output scale.
- Heroine world figures may have up to 2 pixels of extra silhouette height for
  hair. Their original portrait images must not be pixel-scaled.

## Architecture and doors

- Storefronts and houses range from **72-228 px wide** (4.5-14.25 tiles) and
  **142-150 px high** (about 9 tiles). Their authored facade scenes live in
  `scenes/world/buildings/`; `building_root.tscn` supplies the y-sort pivot,
  nearest-filtered facade, doorway marker, and three-piece collision perimeter.
- Distinct facade source art is stored under
  `assets/world/buildings/source/`; footprint-sized, nearest-neighbor versions
  used by scenes live under `assets/world/buildings/processed/`. Re-run
  `tools/process_building_art.gd` after replacing a source to regenerate the
  pixel-sized versions. Source and processed art are both game assets.
- The standard doorway has a **32 px clear collision width** and **58 px clear
  height**. The `Doorway` marker aligns with the depicted entrance and drives
  its interaction prompt. Preserve the current outward return-spawn offset.
- Character occlusion uses each facade root's foot position in the y-sorted
  actor layer. Keep overhanging roofs inside the facade image; do not draw a
  second facade copy in the world background.

## Props and interiors

- A standard table is about **44 x 23 px**; a bench is about **35 x 18 px**.
  These sizes are approximately 2-3 tiles wide and remain shorter than an
  actor. Keep seats and interaction points clear of the door route.
- Keep furniture, lamps and small planters on the 16-pixel grid where practical;
  8-pixel half-tile placement is suitable for tighter interiors.
- Tree foliage can extend outside a tile; place its trunk/ground shadow at the
  y-sort origin so actors can pass behind its canopy.

## Town terrain and environment

- `scenes/world/layers/town_terrain.tscn` uses separate ground, footpath, road
  marking, and water `TileMapLayer` nodes. Keep new outdoor ground in that
  reusable scene instead of drawing it from `world_scene.gd`.
- Keep the main avenue aligned to the town's 16 px grid. Leave its crosswalks,
  park paths, plaza connectors, beach approach, and building thresholds open.
- Small environmental objects are reusable scenes in `scenes/world/props/`;
  their pixel atlas is `assets/world/props/environment_props.png`. Place tree
  and facade roots at the ground contact point for consistent Y sorting.
- The beach scene has its own sand, shore, and ocean layers. Water advances in
  timed tile steps, so stationary ground layers do not redraw each frame.

## Camera and perspective

- Keep the world camera at **1.0 zoom** with the existing 640 x 360 viewport.
  The integer 2x window scale supplies the presentation enlargement.
- Maintain the current top-down three-quarter view: roofs/facades rise upward
  from a foot-level baseline, ground props use a compact vertical footprint,
  and collision follows walkable ground rather than decorative overhangs.
- Do not mix enlarged pixel sprites with the supplied high-resolution heroine
  portraits in the exploration layer. Portraits belong in dialogue/event UI.

## Audit notes

- The 16 px terrain basis, 640 x 360 viewport, integer 2x output, and GL
  Compatibility renderer were already configured correctly.
- Runtime character art uses generated transparent sprite atlases sliced into
  consistent 32 x 32 frame cells with nearest-neighbor scaling. Animation rows
  are idle, two walking frames, and (for the player) two running frames.
- The town now uses a reusable tile atlas and four independent tile layers;
  animated water updates only at its timed frame interval.
- 72 px heroine-house facades previously placed both windows at the same
  coordinate and used a nearly full-width sign. Facade details now adapt to
  narrow widths.
- Character frames varied from roughly 24 px (player) to 32 px (heroine with
  hair). Player/NPC silhouettes were adjusted toward a shared 28-30 px body
  height. Collision capsules and door clearances remain compatible.
- Interior furnishing is hand-drawn at varied room coordinates rather than
  using a strict grid; preserve existing layouts and align new additions to
  16 px or 8 px increments.
