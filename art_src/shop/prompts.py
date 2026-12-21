"""Labyrinth of the Gods HD-2D: loja do Oráculo e energia.
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>"
Depois cut_shop.py recorta para ../../assets/."""
STYLE = ("Original 2D pixel art for the game Labyrinth of the Gods, mythological fantasy (Greek gods meet Brazilian and Yoruba gods): "
         "crisp hard-edged square pixels on a strict grid, blocky shading with 3 to 5 tones per material, light from the top-left, "
         "dark 1-pixel outline. Palette: deep indigo, ivory, aged bronze #A46A36, gold #F4B537, turquoise #44E6DE, violet #7956C7, "
         "ember red. No blur, no gradients, no 3D render, no text, no letters, no numbers, no elements from existing games. ")
KEY = "Pure flat chroma-green background (#00B140) around every icon, no shadows on the green, no green inside the icons."
SHEETS = [
    dict(name="shop_sheet", aspect="16:9", prompt=STYLE +
         "A sheet of 8 magical shop item icons in a 4 by 2 grid, all the same size, each a single object centred in its own cell, "
         "with wide green gaps, each object glowing softly with its own colour. "
         "Row 1, left to right: "
         "1) a small Greek clay amphora full of glowing golden nectar, a healing potion; "
         "2) a big ruby-red crystal heart wrapped in a golden laurel band; "
         "3) a sword blade being sharpened, bright orange sparks flying from the edge, with a small bronze anvil; "
         "4) a golden spindle with a glowing turquoise thread of life (the thread of fate). "
         "Row 2, left to right: "
         "5) a round silver-blue shield bubble with an owl emblem, a protective blessing; "
         "6) a crackling turquoise lightning spark trapped inside a small glass orb; "
         "7) a wooden chest half open with a mysterious violet glow and a question-mark shaped swirl of light coming out (no text); "
         "8) a pair of winged golden sandals with tiny feathers. " + KEY),
    dict(name="energy_sheet", aspect="16:9", prompt=STYLE +
         "A sheet of 3 icons in one row, all the same size, each centred in its own cell with wide green gaps: "
         "1) a divine energy emblem: a turquoise and gold glowing star-shaped crystal shard with a tiny lightning bolt inside, used as a currency icon; "
         "2) a cluster of three turquoise energy crystals growing from a small rock, dropped as a pickup; "
         "3) a small round glowing turquoise energy orb with a white hot core and a short light tail. " + KEY),
    dict(name="shop_bg", aspect="16:9", prompt=STYLE +
         "A wide scene: the Oracle's hidden shop inside an ancient temple between worlds. "
         "Behind a long carved stone counter stands the Oracle, a tall mysterious figure in a deep indigo hooded robe, the face hidden in shadow "
         "with only two soft glowing turquoise eyes, hands holding a small glowing orb. "
         "Shelves of amphoras, scrolls, crystals and relics, hanging bronze lamps, violet portal light in the background arch, "
         "warm candle light on the counter. The centre and lower half of the image are calm and dark enough to place UI cards over it. No text."),
]
