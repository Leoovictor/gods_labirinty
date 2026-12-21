"""Labyrinth of the Gods HD-2D: ícones das relíquias (builds).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>"
Depois cut_relics.py recorta a grade 4x2 para ../../assets/relic_<id>.png."""
STYLE = ("Original 2D pixel art for the game Labyrinth of the Gods, mythological fantasy (Greek gods meet the Yoruba Orixas): "
         "crisp hard-edged square pixels on a strict grid, blocky shading with 3 to 5 tones per material, light from the top-left, "
         "dark 1-pixel outline. Palette: deep indigo, ivory, aged bronze #A46A36, gold #F4B537, turquoise #44E6DE, violet #7956C7, "
         "ember red. No blur, no gradients, no 3D render, no text, no letters, no numbers, no elements from existing games. ")
KEY = "Pure flat chroma-green background (#00B140) around every icon, no shadows on the green, no green inside the icons."
SHEETS = [
    dict(name="relic_sheet", aspect="16:9", prompt=STYLE +
         "A sheet of 8 magical relic item icons in a 4 by 2 grid, all the same size, each a single object centred in its own cell, "
         "with wide green gaps, each object glowing softly with its own colour. "
         "Row 1, left to right: "
         "1) a double-headed axe of thunder (oxe) in red and white with tiny lightning sparks; "
         "2) an iron spear tip with a forged green-black blade and red cloth tied below it; "
         "3) a fan of curved copper feathers wrapped in a small swirl of wind; "
         "4) a round bronze shield with a turquoise eye in the centre (an aegis), glowing rim. "
         "Row 2, left to right: "
         "5) three linked turquoise lightning bolts forming a chain; "
         "6) a heavy stone hammer head cracking the ground with a dust ring (a falling strike); "
         "7) a glowing red-orange ember coal inside a small iron brazier with flames; "
         "8) a small green iroko tree seed with a red pulsing heart shape on it, life energy. " + KEY),
]
