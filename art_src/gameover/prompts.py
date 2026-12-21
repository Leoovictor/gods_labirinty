"""Labyrinth of the Gods HD-2D: artes de FIM DE JOGO (o herói caiu).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>"
O jogo usa assets/gameover_zeus.png (Zeus) e assets/gameover_shadow.png (outros heróis), 480x270."""
STYLE = ("Original 2D pixel art illustration for the game Labyrinth of the Gods, mythological fantasy (Greek gods meet the Yoruba "
         "Orixas), HD-2D mood: crisp hard-edged square pixels on a strict grid, about 480 by 270 pixels of detail, blocky shading, "
         "dramatic lighting, deep indigo #101633, slate blue, ivory marble, bronze and gold, turquoise #44E6DE for Zeus's lightning, "
         "violet #7956C7 for the shadow. No text, no letters, no numbers, no interface, no blood or gore, no elements from existing "
         "games. A single full-bleed illustration with no border. ")
SHEETS = [
    dict(name="gameover_zeus", aspect="16:9", ref="ref_zeus.png", prompt=STYLE +
         "Defeat scene: Zeus (the attached character: white hair and beard, gold laurel crown, ivory tunic with gold hem, bronze "
         "bracers) has fallen in the dark stone labyrinth, down on one knee and slumped forward, one hand on the cracked floor, his "
         "turquoise lightning bolt lying broken and fading on the ground beside him. Violet shadow tendrils and dark smoke rise "
         "around him and close in from the edges; the torches on the walls are going out. A faint cold light from above falls on "
         "him like a last hope. Melancholic, epic, sad but not gory. Zeus in the lower centre, plenty of dark empty space in the "
         "upper third for a title."),
    dict(name="gameover_shadow", aspect="16:9", prompt=STYLE +
         "Defeat scene seen in a sacred scrying pool: the dark water of an oracle's stone well, in a dim temple, reflects a "
         "labyrinth swallowed by violet shadow; the reflection is cracking and darkening, a few drops falling into the water make "
         "rings, and the candles around the well are blowing out with thin smoke. A hooded figure's pale hand reaches toward the "
         "water at the edge. Melancholic and mysterious. The well in the lower half, dark empty space in the upper third."),
]
