"""Labyrinth of the Gods HD-2D: o ORÁCULO (narrador encapuzado) e o templo onde ele vê o que acontece.
Gerado com a ferramenta de imagem do Codex CLI (ChatGPT):
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>" [nome ...]
Recorte: ../sprites/cut_sprites.py (oracle_talk_sheet) e cut_oracle.py (cenários)."""
STYLE = ("Original 2D pixel art for the game Labyrinth of the Gods, mythological fantasy: crisp hard-edged square pixels, blocky "
         "shading with 3 to 5 tones per material. Palette: deep indigo #101633 and night blue #191F42, slate blue #485A87, aged "
         "bronze #A46A36 and gold #F4B537, turquoise #44E6DE, violet #7956C7. No text, no letters, no numbers, no interface, no "
         "elements from existing games. ")
ORACLE = ("The Oracle, our own original mysterious character: a tall figure in a deep hooded cloak of very dark indigo cloth with "
          "worn gold embroidery of eyes, stars and labyrinth patterns along the edges, the hood so deep that the FACE IS COMPLETELY "
          "HIDDEN IN BLACK SHADOW (no face, no eyes, no mouth visible, only darkness inside the hood), long sleeves, old bronze rings "
          "on thin grey hands, a pendant shaped like a small labyrinth hanging on the chest. Belongs to no known religion. ")
KEY = "Pure flat chroma-green background (#00B140), no shadows on the green, nothing else in the image, and no green on the subject."
SHEETS = [
    dict(name="oracle_talk_sheet", aspect="3:2", ref="ref_talk_style.png", prompt=STYLE + ORACLE +
         "Create a dialogue portrait sheet for a visual-novel style conversation screen, about 128 pixels per frame, in exactly the "
         "same pixel scale, framing and style as the attached portrait sheet (but a completely different character). "
         "Layout: a strict grid of 2 rows and 3 columns with wide empty gaps, every cell the same size, the same bust portrait (head "
         "and hood, shoulders and upper chest, three-quarter view facing left) the same size and position in every cell, so the "
         "frames can be swapped without the head moving. Since the face is hidden, the frames show speaking through light and hands: "
         "Row 1: talking, 3 frames: a faint turquoise glow deep inside the hood growing from dim to brighter, one hand slowly rising "
         "into view. Row 2: frame 1 the hood fully dark (resting), frame 2 a vision: thin turquoise light leaking from the hood and "
         "small runes floating around the hand, frame 3 an ominous warning: violet light inside the hood and the hand raised with "
         "open palm. The inside of the hood must never show a face. " + KEY),
    dict(name="scene_oracle", aspect="16:9", prompt=STYLE +
         "Create a wide cinematic background: the Temple of the Oracle, a forgotten circular temple at the top of a mountain above "
         "the clouds, at night, belonging to no known culture: rough dark stone pillars covered in carved eyes and labyrinth "
         "spirals, a broken domed roof open to a cracked starry sky. In the centre, a round still pool of water inside a bronze rim "
         "glows turquoise; above it, faint floating images of distant worlds (a stone labyrinth, a forge, a stormy plain) shimmer "
         "like reflections. " + ORACLE + "The Oracle kneels beside the pool on the right, seen from the side, hood bowed toward the "
         "water. Candles and small braziers. The lower third is darker and calm so a dialogue box can sit there. Rich, "
         "atmospheric, clearly pixel art at about 480 by 270 pixels."),
    dict(name="scene_vision", aspect="16:9", prompt=STYLE +
         "Create a wide cinematic background: a close view from above of the Oracle's round scrying pool, a bronze rim around still "
         "dark water, and in the water a glowing turquoise vision: a crack of violet shadow tearing open between two worlds, on one "
         "side ivory marble temples on a mountain, on the other side green savanna, baobab and iroko trees and stone labyrinths, a "
         "tiny bearded figure with a lightning bolt stepping through the crack. Two thin grey hands with old bronze rings rest on the "
         "rim at the bottom edge. Ripples, floating motes of light. The lower third is darker so a dialogue box can sit there. "
         "Clearly pixel art at about 480 by 270 pixels."),
]
