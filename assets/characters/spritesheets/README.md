# Exploration character sprite atlases

- `*_atlas.png` are generated source sheets retained for future art revisions.
- `processed/*.png` are the runtime sheets. Every frame is normalized to a
  transparent 32 x 32 cell with a fixed bottom/foot baseline.
- Columns are down, up, left, right. Heroine/resident rows are idle, walk A,
  walk B. The protagonist adds run A and run B after the walk rows.
- `tools/process_sprite_atlases.gd` recreates the runtime sheets using nearest
  neighbor scaling and the same logical cell layout.
- Original portrait art remains in `assets/heroines/` and is not modified or
  used as a pixel sprite.

Generated sprite art is pixel-style artwork normalized for the project's
16 px-world tile scale. Review the runtime sheets at 100% before replacing
them with hand-authored art or updating palettes.
