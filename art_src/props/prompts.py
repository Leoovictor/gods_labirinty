"""Labyrinth of the Gods HD-2D: objetos quebráveis (vasos) e a gota de cura que eles soltam.
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>"
Depois cut_props.py recorta a grade 4x2 para ../../assets/."""
SHEETS = [
    dict(name="props_sheet", aspect="16:9", ref="ref_style.png", prompt=(
         "Original 2D pixel art for the game Labyrinth of the Gods, a side-scrolling action platformer, mythological fantasy, "
         "matching the attached sprite sheet in pixel scale and style: crisp hard-edged square pixels, blocky shading with 3 to 5 "
         "tones, dark 1-pixel outline, light from the top-left. No text, no letters, no elements from existing games. "
         "A sheet of 8 objects in a 4 by 2 grid, each centred in its own same-size cell with wide gaps, all standing on the same "
         "baseline, seen from the side. "
         "Row 1: 1) a round terracotta clay pot with a red and white painted band (African style); 2) a tall Greek amphora in "
         "black and orange with a meander band; 3) a dark wooden crate bound with bronze strips and a small turquoise rune; "
         "4) a cracked stone urn with violet shadow seeping out (cursed, holds treasure). "
         "Row 2: 5) a small glowing red healing orb shaped like a pomegranate seed with a soft pink halo, floating; 6) a bigger "
         "glowing healing orb, ruby red with a tiny white heart sparkle; 7) a small pile of gold drachma coins; 8) a heap of "
         "broken terracotta shards on the ground. "
         "Pure flat chroma-green background (#00B140) around every object, no shadows on the green, no green inside the objects.")),
]
