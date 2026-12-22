"""Chefes de cada fase (mitologia nórdica), gerados com o ChatGPT (ferramenta de imagem do Codex CLI).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>" [nome ...]
Depois cut_bosses.py recorta para ../../assets/boss_<id>_<pose>_01..04.png."""
STYLE = ("Original 2D pixel art for a side-scrolling action platformer: crisp hard-edged square pixels on a strict grid, blocky "
         "shading with 3 to 5 tones per material, light from the top-left, dark 1-pixel outline, to be reduced to about 96x96 pixels "
         "per frame, so bold simple readable shapes. No blur, no smooth gradients, no 3D render, no text, no blood, no gore, no "
         "elements from existing games, films or comics. The attached image shows the small villains of the game: match their pixel "
         "style and palette, but this is a new, much bigger and more imposing BOSS. ")
GRID = ("Create a sprite sheet: a strict grid of 4 rows and 4 columns with wide empty gaps, every cell the same size, the boss the same "
        "size and the same design in every cell, always FACING LEFT, whole body and weapon fully inside its cell, feet on the same "
        "baseline at the bottom of each cell. ")
KEY = "Pure flat chroma-green background (#00B140), no shadows on the green, no green on the character, no grid lines."


def boss(name, who, rows):
    return dict(name=f"boss_{name}_sheet", aspect="1:1", ref="ref_enemies.png", prompt=STYLE + "The boss: " + who + " " + GRID + rows + " " + KEY)


SHEETS = [
    boss("jarl", "an undead Norse warlord (draugr jarl), broad and heavy, horned rusty iron helmet, glowing violet eyes, long braided grey "
         "beard, torn dark indigo cloak with fur collar, a big round wooden shield on one arm and a huge notched longsword.",
         "Row 1: heavy walk cycle, 4 frames. Row 2: sword attack: 1) sword raised back, 2) sword raised high, 3) wide forward slash to the "
         "left, 4) recovering, sword low. Row 3: leaping smash: 1) crouching, 2) in the air with sword above the head, 3) landing with the "
         "sword driven into the floor, 4) pulling at the stuck sword. Row 4: 1) dizzy, head down, 2) dizzy, leaning the other way, 3) falling "
         "on its back, 4) lying flat and defeated on the ground."),
    boss("volva", "an ice sorceress (a Norse volva seeress), tall and slender, floating just above the ground, pale blue skin, long white hair, "
         "antler crown of ice, layered dark blue and white fur robes with frozen edges, a tall staff with a glowing cyan ice crystal.",
         "Row 1: floating idle, robes and hair waving, 4 frames. Row 2: casting: 1) staff drawn back, 2) crystal glowing bright, 3) staff thrust "
         "forward to the left with a flash, 4) recovering. Row 3: summoning ice: 1) raising both arms, 2) staff held high with a ring of ice "
         "shards above, 3) arms sweeping down, 4) arms low. Row 4: 1) kneeling on the ground, stunned, crystal dark, 2) kneeling, head swaying, "
         "3) falling, 4) lying flat and defeated on the ground."),
    boss("hati", "a gigantic four-legged spectral wolf that chases the moon, black and deep indigo fur with silver tips, a pale glowing crescent "
         "mark on the forehead, silver eyes, icy mist around the paws, broken iron chain on its neck. The body is long and horizontal.",
         "Row 1: running cycle, 4 frames. Row 2: bite: 1) crouched back ready to pounce, 2) growling, jaws open, 3) lunging bite to the left, "
         "4) landing. Row 3: 1) scraping the ground with a paw before charging, 2) charging at full speed head down, 3) leaping in the air, "
         "4) howling with the head raised. Row 4: 1) sitting dizzy after crashing, 2) dizzy, head tilted, 3) falling on its side, 4) lying on its "
         "side, defeated."),
    boss("thrym", "a colossal frost giant king (jotunn), hunched and massive, blue-grey stone-like skin with ice plates on the shoulders, icicle "
         "beard, crown of jagged ice, dark leather and bronze belt, a gigantic two-handed stone war hammer with stolen yellow lightning "
         "crackling inside its cracks.",
         "Row 1: slow heavy walk, 4 frames. Row 2: hammer swing: 1) hammer pulled back, 2) hammer raised high and crackling, 3) wide forward "
         "swing to the left, 4) recovering. Row 3: ground smash: 1) hammer lifted overhead with both hands, 2) hammer smashing the ground in "
         "front with a yellow spark, 3) hammer stuck in the ground, 4) roaring with arms open. Row 4: 1) down on one knee, dizzy, 2) on one knee, "
         "leaning the other way, 3) falling, 4) lying flat and defeated on the ground."),
]
