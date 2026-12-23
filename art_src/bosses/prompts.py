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


# ------------------------------------------------------------ SEGUNDA FORMA: o chefe cai e a sombra o levanta de novo.
# boss_<id>2_sheet = as mesmas 16 poses; boss_<id>2_extra = levantar (4) + golpe novo (4), com a folha nova como referência.
def reborn(name, who, rows, rise, move):
    keep = ("The attached image is the sprite sheet of a boss of the game. Draw its SECOND FORM, reborn from the shadow after being defeated: clearly the "
            "same creature, same pixel style, same proportions and size, but transformed and more terrifying: ")
    same = ("The attached image is the sprite sheet of a boss of the game. Draw EXACTLY the same creature, same design, colours, size and pixel style, in new poses: ")
    grid2 = GRID.replace("4 rows and 4 columns", "2 rows and 4 columns")
    style = STYLE.replace("The attached image shows the small villains of the game: match their pixel style and palette, but this is a new, much bigger and more imposing BOSS. ", "")
    old = next(s for s in SHEETS if s["name"] == f"boss_{name}_sheet")
    return [dict(name=f"boss_{name}2_sheet", aspect="1:1", ref=f"boss_{name}_sheet.png", prompt=style + keep + who + " " + GRID + rows + " " + KEY),
            dict(name=f"boss_{name}2_extra", aspect="16:9", ref=f"boss_{name}2_sheet.png", prompt=style + same + grid2 + "Row 1, rising from defeat: " + rise + " Row 2: " + move + " " + KEY)]


ROWS = {s["name"].split("_")[1]: s["prompt"][s["prompt"].index("Row 1:"):].replace(KEY, "").strip() for s in SHEETS}
SHEETS += (
    reborn("jarl", "the helmet split open and replaced by a crown of black ice, the skull-like face burning with violet ghost flames, beard frozen into icicles, the cloak torn "
           "into living shadow, the shield broken away, both hands on a longer sword of dark ice with a violet burning edge.", ROWS["jarl"].replace("its shield", "it"),
           "1) lying face up on the ground, violet flames starting on the body; 2) on one knee, pushing up with the sword; 3) standing up, arms opening, flames bursting; 4) roaring at full power, sword raised.",
           "sinking into shadow and coming back: 1) lowering into a puddle of violet mist, legs gone; 2) only the crown, eyes and shoulders above the mist; 3) bursting up out of the mist with the sword raised; 4) wide downward slash to the left.")
    + reborn("volva", "the antler crown grown huge like bare winter branches, the eyes and mouth glowing white-cyan, one half of the face covered by a cracked ice mask, robes turned into black and deep blue "
           "shadow with frozen shards floating around, the staff now topped with three bright ice crystals.", ROWS["volva"],
           "1) lying on the ground, ice growing around; 2) lifted by the chest, arms hanging; 3) floating up, crystals lighting; 4) arms wide open at full power, head back.",
           "splitting into illusions: 1) arms crossed over the chest; 2) body blurring into three overlapping silhouettes drawn with hard pixels; 3) one arm sweeping forward to the left, crystals flashing; 4) floating still, staff vertical in front, eyes bright.")
    + reborn("hati", "it has swallowed the moon: a pale silver moonlight shines through cracks along the ribs and throat, mane of long ice spikes along the back, bigger fangs, both eyes blazing white-blue, "
           "the broken chain now frozen and floating, black fur with glowing silver veins.", ROWS["hati"],
           "1) lying on its side, silver light inside the ribs; 2) front legs pushing up, head low; 3) standing, spikes of ice growing from the back; 4) howling with the head up, chest blazing with moonlight.",
           "great leap: 1) crouched low, all muscles tense, looking up; 2) leaping upward and forward to the left, body stretched; 3) falling with the front paws first; 4) landing hard with the front paws, ice cracking under them.")
    + reborn("thrym", "the ice crown shattered and replaced by a crown of crackling yellow lightning, cracks full of yellow lightning all over the stone skin, eyes blazing yellow, the beard turned into "
           "storm cloud, one shoulder armoured with black ice, the stone hammer now split and held together by lightning.", ROWS["thrym"],
           "1) lying on the ground, lightning running in the cracks; 2) on one knee, leaning on the hammer; 3) standing up, lightning bursting from the shoulders; 4) roaring with arms wide, hammer in one hand.",
           "hammer throw: 1) spinning the hammer behind the body; 2) throwing it forward to the left, arm extended, hammer leaving the hand; 3) waiting with EMPTY hands, one open hand forward calling the hammer back; 4) catching the hammer, leaning back.")
    + [dict(name="martelo", aspect="1:1", ref="boss_thrym_sheet.png", prompt="Pixel art, same style as the attached sprite sheet. ONE single object, alone and centred: the giant two-handed stone war hammer of this giant, "
            "split by cracks full of yellow lightning, seen exactly from the side, handle vertical, head on top. No character, no hands. " + KEY)]
)
