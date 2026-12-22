"""Labyrinth of the Gods HD-2D: folhas de sprites novas geradas com o ChatGPT (ferramenta de imagem do Codex CLI).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>" [nome ...]
Depois cut_sprites.py recorta os quadros para ../../assets/.
- <heroi>_moves_sheet: andar, dash, dano, golpe final e especial (4x4), mesmo personagem das folhas antigas.
- iansa/oxala_platform_sheet: as duas Orixás que não tinham animação de plataforma.
- <personagem>_talk_sheet: retrato de diálogo falando (boca fechada/aberta, piscando, expressões)."""
STYLE = ("Original 2D pixel art for the game Labyrinth of the Gods, a side-scrolling action platformer, mythological fantasy: crisp "
         "hard-edged square pixels on a strict grid, recognisable silhouettes, blocky shading with 3 to 5 tones per material, main light "
         "from the top-left. Palette: deep indigo #101633, slate blue #485A87, ivory #E7D4AC, bronze #A46A36 and gold #F4B537, "
         "turquoise #44E6DE only for Zeus's lightning, violet #7956C7 for magic shadows. No blur, no smooth gradients, no 3D render, no "
         "text, no letters, no numbers, no interface, no characters or elements from existing games. ")
KEY = "Pure flat chroma-green background (#00B140), no shadows on the green, nothing else in the image, and no green on the subjects."
GRID = ("Layout: a strict grid of 4 rows and 4 columns with wide empty gaps, every cell the same size, each character the same size and "
        "centred in every cell, feet on the same baseline in every cell. Match the attached sprite sheet EXACTLY in character design, "
        "costume, colours, proportions, size and pixel scale, as if these frames came from the same sheet. ")
SMALL = "to be reduced to 48x48 pixels per frame, so use very bold simple shapes and few details. "

HEROES = {
    "zeus": dict(desc="Zeus (white hair and beard, gold laurel crown, ivory tunic with gold Greek-key hem, bronze bracers, sandals)",
                 weapon="a long turquoise lightning bolt used as a blade",
                 finisher="a big overhead smash: the lightning blade raised high above his head, then brought down in front with a "
                          "burst of turquoise sparks on the ground",
                 special="calling a storm: 1) both arms raised to the sky, 2) turquoise clouds gathering above his head, 3) a huge "
                         "turquoise lightning bolt striking down beside him, 4) landing pose with lightning crackling around his body"),
    "xango": dict(desc="Xango, Yoruba Orixa of thunder and justice (regal Black African king, beaded red and white crown, red and white "
                       "clothes with a white waist wrap, red and white bead necklaces, copper bracelets)",
                  weapon="his double-headed copper axe (oxe)",
                  finisher="a heavy downward axe chop with both hands, the copper axe hitting the ground with orange sparks",
                  special="the axe of justice: 1) leaping up holding the axe high with both hands, 2) axe glowing orange at the top "
                          "of the leap, 3) smashing the axe into the ground, 4) a ring of orange fire and thunder spreading on both sides"),
    "ogum": dict(desc="Ogum, Yoruba Orixa of iron (athletic Black African warrior, dark iron armour pieces over navy blue cloth, "
                      "straw-gold palm-fibre fringe at the waist, dark-blue bead necklaces, iron bracelets)",
                 weapon="his broad straight iron sword (agada)",
                 finisher="a spinning horizontal sword sweep, the iron blade leaving a full white arc around him",
                 special="opening the path: 1) crouched low with the sword held back, 2) launching forward horizontally, sword "
                         "pointed ahead, 3) flying forward as a spear with a long trail of white and blue sparks, 4) braking to a stop "
                         "with the sword swept out to the side"),
}
SHEETS = []
for hero, h in HEROES.items():
    SHEETS.append(dict(name=f"{hero}_moves_sheet", aspect="1:1", ref=f"refs/{hero}_platform_sheet.png", prompt=STYLE +
        f"Create MORE animation frames for an existing side-view action sprite sheet of {h['desc']}, {SMALL}" + GRID +
        f"Every frame in side view FACING RIGHT, holding {h['weapon']}. "
        "Row 1: walking, 4 frames of a calm walk cycle (slower and more upright than running, weapon held low). "
        "Row 2: frames 1-2 a fast ground dash (leaning far forward, body stretched, motion lines behind), frames 3-4 getting hurt "
        "(recoiling backwards with eyes shut and arms thrown out, then stumbling with one hand raised). "
        f"Row 3: the third hit of the combo, 4 frames: {h['finisher']}. "
        f"Row 4: the special move, 4 frames: {h['special']}. "
        "Same costume, colours and proportions in all 16 frames. " + KEY))

ORIXA_GRID = GRID.replace("Match the attached sprite sheet", "Match the attached portrait") + (
    "Every frame in side view FACING RIGHT. Row 1: idle, 4 frames of a subtle breathing loop. Row 2: running, 4 frames of a run "
    "cycle. Row 3: jumping, 4 frames: crouch take-off, rising with knees tucked, peak, falling with legs stretched down. ")
SHEETS += [
    dict(name="iansa_platform_sheet", aspect="1:1", ref="refs/god_iansa.png", refs=["refs/zeus_platform_sheet.png"], prompt=STYLE +
         "Create a side-view action sprite sheet of Iansa, the Yoruba Orixa of winds and storms, " + SMALL +
         "Our own original design matching the first attached image in identity only, and the second attached sheet in pixel scale, "
         "size and style: a fierce athletic Black African woman warrior, copper-red and burgundy clothes, a copper crown with beads, "
         "copper bracelets, holding a short copper sword in the right hand and a horsetail whisk (eruexim) in the left. Respectful, "
         "heroic depiction. " + ORIXA_GRID +
         "Row 4: attacks, 4 frames: frames 1-2 a fast forward sword slash with a pale wind arc, frames 3-4 spinning into a small "
         "tornado of pale wind (the special move). Same costume, colours and proportions in all 16 frames. " + KEY),
    dict(name="oxala_platform_sheet", aspect="1:1", ref="refs/god_oxala.png", refs=["refs/zeus_platform_sheet.png"], prompt=STYLE +
         "Create a side-view action sprite sheet of Oxala, the Yoruba Orixa of creation and peace, " + SMALL +
         "Our own original design matching the first attached image in identity only, and the second attached sheet in pixel scale, "
         "size and style: a wise elder Black African man, white beard, pure white robes and a white cloth crown, silver bracelets, "
         "holding a tall silver staff (opaxoro) topped with a small silver bird. Calm, dignified, respectful depiction. " + ORIXA_GRID +
         "Row 4: attacks, 4 frames: frames 1-2 a sweeping strike with the staff and a soft white arc, frames 3-4 raising the staff "
         "high as a dome of soft white light spreads around him (the special move). Same costume, colours and proportions in all 16 "
         "frames. " + KEY),
]

TALK = ("Layout: a strict grid of 2 rows and 3 columns with wide empty gaps, every cell the same size, the same bust portrait "
        "(head, shoulders and upper chest, three-quarter view facing right) the same size and position in every cell, so the frames "
        "can be swapped without the head moving. Match the attached portrait EXACTLY in design, colours, pixel scale and framing. "
        "Row 1: talking, 3 frames: mouth closed, mouth half open, mouth wide open as if speaking a vowel. Row 2: frame 1 eyes closed "
        "(blink) with mouth closed, frame 2 a happy smile, frame 3 an angry or determined shout with mouth open. Only the face and a "
        "small gesture change between frames. ")
for who, ref in [("xango", "xango_home_idle_01"), ("ogum", "ogum_home_idle_01"),
                 ("iansa", "god_iansa_idle_01"), ("oxala", "god_oxala_idle_01")]:
    SHEETS.append(dict(name=f"{who}_talk_sheet", aspect="3:2", ref=f"refs/{ref}.png", prompt=STYLE +
        "Create a dialogue portrait sheet for a visual-novel style conversation screen, about 128 pixels per frame. " + TALK + KEY))


# Zeus falando, versão 2: a v1 mexia demais o rosto entre os quadros (ficava estranho). Agora só a boca muda, pouco.
ZEUS_TALK2 = ("Layout: a strict grid of 2 rows and 3 columns with wide empty gaps, every cell the same size. ALL SIX FRAMES ARE THE "
              "SAME IMAGE, pixel for pixel identical (same head position, same tilt, same eyes, same eyebrows, same beard, same "
              "shoulders), copied from the attached portrait, EXCEPT for tiny changes in the mouth area and eyelids: "
              "Row 1: frame 1 mouth closed and relaxed, frame 2 mouth very slightly open (a thin dark line between the lips, "
              "about 2 pixels), frame 3 mouth a little more open showing a small dark gap (about 4 pixels), calm speaking face, "
              "no shouting. Row 2: frame 1 identical to row 1 frame 1 but with the eyes closed (a blink), frame 2 a soft warm "
              "smile with the mouth closed, eyes unchanged, frame 3 a stern determined look: eyebrows slightly lowered, mouth a "
              "little open. The head must not move, rotate or change size between frames. Natural, subtle lip movement like a "
              "classic RPG dialogue portrait. ")
SHEETS.append(dict(name="zeus_talk_sheet", aspect="3:2", ref="refs/zeus_home_idle_01.png", refs=["zeus_talk_sheet_v1.png"], prompt=STYLE +
    "Create a dialogue portrait sheet of Zeus for a visual-novel style conversation screen, about 128 pixels per frame, bust "
    "portrait (head, shoulders and upper chest, three-quarter view facing right), matching the attached images in design. " +
    ZEUS_TALK2 + KEY))

# ---- Abaixar, golpe baixo, parry e mergulho (combate novo). Cortado por cut_sprites.py (<heroi>_pf_crouch/low/parry/slam).
COMBAT_DESC = dict(HEROES)
COMBAT_DESC["iansa"] = dict(desc="Iansa, Yoruba Orixa of winds (athletic Black African woman warrior, copper-red and burgundy clothes, copper crown with beads)",
                            weapon="a short copper sword")
COMBAT_DESC["oxala"] = dict(desc="Oxala, Yoruba Orixa of creation (wise elder Black African man, white beard, pure white robes, white cloth crown)",
                            weapon="a tall silver staff topped with a small silver bird")
for hero in ("zeus", "xango", "ogum", "iansa", "oxala"):
    h = COMBAT_DESC[hero]
    ref = f"refs/{hero}_platform_sheet.png" if hero in ("zeus", "xango", "ogum") else f"{hero}_platform_sheet.png"
    SHEETS.append(dict(name=f"{hero}_combat_sheet", aspect="1:1", ref=ref, prompt=STYLE +
        f"Create MORE animation frames for an existing side-view action sprite sheet of {h['desc']}, {SMALL}" + GRID +
        f"Every frame in side view FACING RIGHT, holding {h['weapon']}. "
        "Row 1: crouching, 4 frames: bending the knees to go down, fully crouched low (head at about two thirds of the standing "
        "height, compact, weapon held close), the same crouch breathing slightly, rising back up. "
        "Row 2: a low sweeping attack while crouched, 4 frames: crouched wind-up, the weapon swept forward low along the ground "
        "with a bright arc near the feet, follow-through, back to the crouch. "
        "Row 3: parry (deflecting a hit), 4 frames: guard stance with the weapon raised diagonally in front of the body, a bright "
        "white-gold flash where the weapon deflects a blow, pushing the weapon forward, relaxing back to stance. "
        "Row 4: a diving ground slam from the air, 4 frames: in the air with the weapon raised high, plunging straight down with "
        "the weapon pointed at the ground, impact on one knee with a ring of dust and stone chips, standing up. "
        "Same costume, colours and proportions in all 16 frames, the standing frames the same height as the attached sheet. " + KEY))

# ---- Dash do Zeus montado num raio (linha 1) ou numa nuvem de tempestade (linha 2). cut_sprites.py → zeus_pf_ride_*.
SHEETS.append(dict(name="zeus_dash_sheet", aspect="16:9", ref="refs/zeus_platform_sheet.png", prompt=STYLE +
    "Create NEW animation frames for an existing side-view action sprite sheet of Zeus (white hair and beard, gold laurel "
    "crown, ivory tunic with gold Greek-key hem, bronze bracers, sandals), " + SMALL +
    "Match the attached sprite sheet EXACTLY in character design, costume, colours, proportions, size and pixel scale. "
    "Layout: a strict grid of 2 rows and 4 columns with wide empty gaps, every cell the same size, Zeus the same size in every "
    "cell. Every frame in side view, FACING RIGHT, flying fast to the right (a quick dash). "
    "Row 1: Zeus surfing standing on a long horizontal turquoise lightning bolt like a board, crouched and leaning forward, "
    "beard and hair blown back, crackling turquoise sparks and short speed lines behind; 4 frames of a looping animation where "
    "the bolt flickers and changes shape slightly. "
    "Row 2: Zeus riding on top of a small dark-grey storm cloud with turquoise lightning flickering inside it, crouched and "
    "leaning forward, hair blown back, wisps of cloud trailing behind; 4 frames of a looping animation. "
    "Same costume, colours and proportions in all 8 frames. " + KEY))

# ---- Combo de 3 golpes próprio de cada herói (um pedido por herói). cut_sprites.py → <heroi>_pf_hit1/hit2/hit3_01..04.
ATTACKS = {
    "zeus": ("a quick diagonal downward slash from the shoulder with the lightning blade, a thin turquoise arc",
             "a backhand rising slash upward, the lightning blade leaving a turquoise crescent",
             "a big overhead smash: the lightning blade raised high, brought down in front, a burst of turquoise lightning on the ground"),
    "xango": ("a heavy horizontal chop with the double-headed copper axe, an orange arc",
              "an upward uppercut swing of the axe, sparks flying",
              "a two-handed spinning overhead chop, the copper axe hitting the ground with a ring of orange fire and thunder"),
    "ogum": ("a fast straight forward thrust of the iron sword, a white streak",
             "a wide horizontal cut of the iron sword at chest height",
             "a full spinning sweep of the iron sword, the blade leaving a complete white and blue circle around him"),
    "iansa": ("a quick slash of the copper sword followed by a ribbon of wind",
              "a spinning kick with a swirl of wind around the leg, the sword held back",
              "a whirlwind spin slash: she spins in place, a small tornado of wind and copper sparks around her"),
    "oxala": ("a forward jab of the silver staff, a small white light at its tip",
              "an overhead arc swing of the silver staff, a white crescent of light",
              "the silver staff slammed down into the ground, releasing a wave of pure white light on both sides"),
}
for hero, (h1, h2, h3) in ATTACKS.items():
    h = COMBAT_DESC[hero]
    ref = f"refs/{hero}_platform_sheet.png" if hero in ("zeus", "xango", "ogum") else f"{hero}_platform_sheet.png"
    SHEETS.append(dict(name=f"{hero}_attack_sheet", aspect="1:1", ref=ref, prompt=STYLE +
        f"Create MORE animation frames for an existing side-view action sprite sheet of {h['desc']}, {SMALL}" +
        GRID.replace("4 rows", "3 rows") +
        f"Every frame in side view FACING RIGHT, holding {h['weapon']}. This is his/her own unique 3-hit melee combo, "
        "4 frames per hit: 1) wind-up, 2) the strike at full extension with the effect, 3) follow-through, 4) recovering to stance. "
        f"Row 1, first hit: {h1}. Row 2, second hit: {h2}. Row 3, third and strongest hit: {h3}. "
        "Feet on the same baseline in every frame, the standing frames the same height as the attached sheet. "
        "Same costume, colours and proportions in all 12 frames. " + KEY))

# ---- Zeus pendurado em um raio (ganchos do parkour). cut_sprites.py -> zeus_pf_swing_01..08 e zeus_hookbolt_01..04.
SHEETS.append(dict(name="zeus_swing_sheet", aspect="1:1", ref="refs/zeus_platform_sheet.png", prompt=STYLE +
    "Create NEW animation frames for an existing side-view action sprite sheet of Zeus (white hair and beard, gold laurel "
    "crown, ivory tunic with gold Greek-key hem, bronze bracers, sandals), " + SMALL +
    "Match the attached sprite sheet EXACTLY in character design, costume, colours, proportions, size and pixel scale. "
    "Layout: a strict grid of 3 rows and 4 columns with wide empty gaps, every cell the same size. "
    "Rows 1 and 2: Zeus in side view FACING RIGHT, hanging in the air by both hands from the lower end of a turquoise lightning "
    "bolt that he grips like a rope: both arms stretched straight up above his head, both fists closed together around the bolt, "
    "exactly above his body, only a very short piece of glowing bolt visible above and below the fists. Feet off the ground, no "
    "ground. Zeus the same size in all 8 cells, body fully inside the cell. "
    "Row 1, swinging forward: chest open, both legs kicked forward to the right with knees bent, hair, beard and tunic blown back "
    "to the left; 4 frames of a smooth loop. "
    "Row 2, swinging back: body stretched, legs trailing behind to the left, tunic blown forward to the right; 4 frames of a "
    "smooth loop. "
    "Row 3: no character, only one straight vertical turquoise lightning bolt per cell, thin and jagged with a white core, tall and "
    "narrow, the same height in all 4 cells, its shape flickering from cell to cell. " + KEY))
