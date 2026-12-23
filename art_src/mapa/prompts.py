"""Mapa de andar livre do capítulo Brasil: artes geradas com o ChatGPT (ferramenta de imagem do Codex CLI).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>" [nome]
Depois cut_mapa.py recorta para ../../assets e monta a máscara de onde dá para andar."""
STYLE = ("Original 2D pixel art for a mythological fantasy game: crisp hard-edged square pixels on a strict grid, blocky shading with "
         "3 to 5 tones, no blur, no smooth gradients, no text, no letters, no numbers, no interface, no characters, no elements from "
         "existing games. ")
BG = ("Pure flat magenta background (#FF00FF), no shadows on the magenta, no magenta or pink fringe on the objects, no ground, no grid lines.")
SHEETS = [
    dict(name="terreno", aspect="16:9", prompt=STYLE + (
        "TERRAIN ONLY of a walkable overworld island map seen from a high three-quarter top-down view, moonlit Brazilian rainforest. "
        "Wide OPEN areas of short blue-green grass where a character can walk freely, joined by broad light sandy dirt paths. No tall "
        "trees, no buildings and no big objects on the walkable grass, because they will be added later; only tiny flowers and pebbles. "
        "Layout: bottom left, a large round grass clearing with a crossroads of red-earth paths. From there a broad path goes right to "
        "a second large round clearing at the bottom centre-right. From the bottom centre the path goes up, crosses a WOODEN BRIDGE "
        "over a wide turquoise river that flows from the left edge to the right edge across the middle of the image, and arrives at a "
        "third large clearing in the centre beside a waterfall and a lagoon. Then stone stairs climb a rocky cliff to a fourth "
        "clearing of pale silver grass at the upper left-centre on a plateau. From there a broad path on the plateau goes right to a "
        "fifth clearing of dark rock at the upper right, a mountain top with purple lightning cracks in the ground. The outer borders "
        "of the image are dense dark jungle canopy, cliffs and sea. Cool night palette of teal, indigo, moss green and sandy paths. "
        "Fills the whole frame.")),
    dict(name="objetos", aspect="4:3", prompt=STYLE + (
        "Sprite sheet of overworld map objects in high three-quarter top-down view, moonlit night colours, dark 1-pixel outline. Strict "
        "grid of 3 rows and 4 columns with wide empty gaps, one object per cell, fully inside its cell, standing on the bottom centre. "
        "Row 1: 1) giant kapok tree with huge buttress roots and hanging white ribbons, 2) round lush rainforest tree, 3) tall palm "
        "tree, 4) group of two dark jungle trees with vines. "
        "Row 2: 1) forest den of twisted roots forming an arched doorway with a campfire glow inside, 2) small water temple with shell "
        "arch doorway, lilies and a waterfall, 3) white stone moon shrine with a crescent on top and arched doorway, 4) dark rock "
        "temple with a golden lightning emblem above its doorway. "
        "Row 3: 1) wall of thorny black and violet shadow brambles, wide and low, 2) small merchant tent of indigo cloth with lanterns "
        "and amphoras, 3) wooden pole with a small turquoise flag, 4) wooden pole with a small golden victory flag. ") + BG),
    dict(name="zeus_mapa", aspect="4:3", ref="../../assets/zeus_map_idle_01.png", prompt=STYLE + (
        "The attached small image is the hero, an old bearded god: keep the same clothes, colours, white hair, proportions and pixel "
        "style, dark 1-pixel outline. Overworld walking sprite sheet: strict grid of 3 rows and 4 columns with wide empty gaps, every "
        "cell the same size, whole body inside the cell, same scale and same foot line in every cell. Row 1: walking toward the viewer "
        "(front view), 4 frames of a smooth loop. Row 2: walking away from the viewer (seen from behind), 4 frames. Row 3: walking to "
        "the RIGHT (side view), 4 frames. ") + BG),
    dict(name="pontos", aspect="4:3", ref="objetos.png", prompt=STYLE + (
        "The attached image is the object sheet of the same game: match its pixel size, outline and night palette. New sprite sheet of "
        "LEVEL POINTS that lie flat on the ground of an overworld map, seen in the same high three-quarter top-down view, so every "
        "round one is a wide ellipse about 1.7 times wider than tall with a short visible stone edge below. Strict grid of 2 rows and 3 "
        "columns with wide empty gaps, one object per cell, centred. All discs have exactly the same size and shape and a large "
        "smooth EMPTY round centre where a number will be written later. "
        "Row 1: 1) LOCKED level: dull grey-violet cracked stone disc, dark empty centre, small thorns on the rim. 2) OPEN level: "
        "bright polished gold greek-key rim, luminous turquoise glowing centre. 3) COMPLETED level: gold rim with a "
        "laurel wreath around it, deep indigo centre. "
        "Row 2: 1) small round stepping stone of pale GOLD, tiny flat ellipse, glowing. 2) small round stepping stone of dull "
        "grey-violet stone, tiny flat ellipse. 3) big bold golden map arrow pointing straight DOWN with a turquoise gem, upright, "
        "facing the viewer. ") + BG),
]
