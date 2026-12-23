"""Raízes do Mundo (fase secreta em 3D): artes geradas com o ChatGPT (ferramenta de imagem do Codex CLI).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>"
Depois cut_deep.py recorta para ../../assets/deep_*.png (usados por scripts/deep.gd)."""
STYLE = ("Original 2D pixel art for a mythological fantasy platform game: crisp hard-edged square pixels on a strict grid, blocky "
         "shading with 3 to 5 tones, no blur, no smooth gradients, no text, no letters, no interface, no elements or characters "
         "from existing games. ")
SHEETS = [
    dict(name="backdrop", aspect="16:9", prompt=STYLE + (
        "BACKGROUND panorama only: a colossal underground cavern where a Brazilian rainforest grew beneath the earth. Giant "
        "twisted tree roots as thick as towers come down from the ceiling, hanging vines and long stalactites at the top, layers "
        "of distant rock pillars, far away the silhouettes of a lost overgrown stone temple with stairs and arches, tiny glowing "
        "turquoise crystals and faint blue mushrooms lights, floating spores. Deep teal, blue-green and dark indigo palette, "
        "misty, low contrast, the bottom third fades into dark teal fog. Straight view, no floor, no characters, no creatures, "
        "nothing in the foreground. Fills the whole frame.")),
    dict(name="tiles", aspect="1:1", prompt=STYLE + (
        "Texture sheet divided exactly into 4 equal squares, 2 by 2, touching each other with no gaps, borders or lines between "
        "them. Every square is a flat seamless texture seen straight on, evenly lit, filled edge to edge, no perspective, no "
        "vignette. Top left: ground seen from directly above, thick dark-green and teal moss with small leaves, tiny turquoise "
        "sprouts and a few flat stones. Top right: dark blue-grey cavern rock wall with cracks and thin roots. Bottom left: "
        "ancient carved stone floor slabs seen from directly above, blue-grey, with subtle Marajoara-style geometric spiral "
        "carvings and moss in the joints. Bottom right: rough brown-violet bark of a giant root, vertical grooves, with specks "
        "of teal lichen.")),
    dict(name="flora", aspect="4:3", prompt=STYLE + (
        "Sprite sheet of underground forest scenery, light from inside the plants, dark 1-pixel outline, bold simple shapes. "
        "Strict grid of 3 rows and 4 columns with wide empty gaps, one object per cell, fully inside its cell, standing on the "
        "bottom centre of the cell. "
        "Row 1: 1) cluster of three tall glowing blue mushrooms, 2) one big wide turquoise glowing mushroom, 3) cluster of small "
        "green glowing mushrooms, 4) big tropical fern in teal greens. "
        "Row 2: 1) curling luminous vine sprouts with round glowing tips, 2) monstera-like broad leaves in dark teal, 3) cluster "
        "of turquoise crystals, 4) broken mossy stone column. "
        "Row 3: 1) hanging stalactites, attached at the top of the cell and pointing down, 2) hanging vines with small glowing "
        "flowers, coming down from the top of the cell, 3) old stone totem with a jaguar face, mossy, eyes glowing turquoise, "
        "4) glowing orange-pink bromeliad flower. "
        "Pure flat magenta background (#FF00FF), no shadows on the magenta, no magenta or pink-purple fringe on the objects, no "
        "ground, no grid lines.")),
    dict(name="zeus_back", aspect="4:3", ref="../../assets/zeus_pf_idle_01.png", prompt=STYLE + (
        "The attached small image is the hero of the game, an old bearded god seen from the side: keep exactly the same clothes, "
        "colours, proportions, white hair and pixel style. Draw the SAME character seen FROM BEHIND, straight back view: the back "
        "of the white hair, the golden laurel, his back and robe; the face is not visible. "
        "Sprite sheet: strict grid of 3 rows and 4 columns with wide empty gaps, every cell the same size, the whole body inside "
        "the cell, same scale and same foot line in every cell, dark 1-pixel outline. "
        "Row 1: idle breathing, 4 frames. Row 2: running away from the viewer, 4 frames of a smooth loop: left leg forward, "
        "passing, right leg forward, passing, robe swinging. Row 3: 1) crouching to jump, 2) rising with arms up, 3) top of the "
        "jump with knees bent, 4) falling with arms open and robe flying up. "
        "Pure flat magenta background (#FF00FF), no shadows, no magenta on the character, no grid lines.")),
]
