# Visual novel events

`visual_novel_event.tscn` is the shared non-pixel story presentation scene.
`EventManager` supplies heroine, dialogue, choices, conditions, background,
expression, audio, relationship rewards, completion flags and gallery unlocks
from `data/events/*.json`.

When finished event art or audio is absent, the scene uses the labelled art
placeholders and remains silent. Intimate adult story beats use `fade_to_black`
and non-graphic narrative text.
