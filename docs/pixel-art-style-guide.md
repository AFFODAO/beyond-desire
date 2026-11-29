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

- Facade images span **108–218 px in width** and **92–159 px in height**.
  The three southern homes use atlas regions 108–116 px wide. Their scenes live in
  `scenes/world/buildings/`; `building_root.tscn` supplies the y-sort pivot,
  nearest-filtered facade, solid foundation polygon and player approach area.
- Original facade art is stored under `assets/world/buildings/source/`.
  The street scenes use proportionally reduced PNGs and the cottage atlas in
  `assets/world/district/`. Align the door after choosing its atlas region.
- Place the facade root at the closed sill. Trace the walls and the closed
  threshold in the same `CollisionBody/Footprint` polygon. Align the
  `EntranceTrigger` with the depicted door. Its 26 × 21 px area faces the
  sidewalk. Set the route and interior spawn on the trigger, and place its
  `ExteriorReturnPosition` marker on clear ground outside the area.
- Place instances under `YSortedActors` in the street scene. The room exit
  shares the trigger scene, faces the interior, and has a solid door leaf.
  F3 shows solids in cyan, approaches in amber and return markers in green.
- Character occlusion uses each facade root's foot position in the y-sorted
  actor layer. Keep overhanging roofs inside the facade image; do not draw a
  second facade copy in the world background.

## Props and interiors

- The café table occupies a **32 × 37 px** region including the place setting.
  A dining table uses **46 × 42 px**, and a garden bench uses **42 × 30 px**.
  Fit the solid footprint to the base. Keep seats clear of the door route.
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
- Street furniture, trees and interior furnishings live in `scenes/world/furnishings/`.
  Signs and the mailbox use existing scenes in `scenes/world/props/`. Place
  the root at the ground contact point for consistent Y sorting.
- The beach path and sand are painted tiles. The foam and depth bands advance
  every 0.42 seconds. Water collision uses the same editable shoreline.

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
- Each heroine's house has its own facade, foundation polygon and apron.
- Character frames varied from roughly 24 px (player) to 32 px (heroine with
  hair). Player/NPC silhouettes were adjusted toward a shared 28-30 px body
  height. Collision capsules and door clearances remain compatible.
- Room scenes contain their furniture, interaction markers and scheduled
  visitor positions. Edit the room floor polygon to change its solid perimeter.
