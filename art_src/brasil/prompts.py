"""Capítulo 1 · Terra Brasilis: Tupã, Jaci, Iara e Curupira (arte gerada no ChatGPT pela ferramenta de imagem do Codex CLI).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>" [nome ...]
Onda 1: <deus>_platform_sheet (identidade + escala), world_map_brasil, scene_brasil.
Onda 2 (usa a folha de plataforma como referência): combat, attack, talk e portrait de cada deus.
Depois cut_brasil.py recorta tudo para ../../assets/."""
STYLE = ("Original 2D pixel art for the game Labyrinth of the Gods, a side-scrolling action platformer, mythological fantasy: crisp "
         "hard-edged square pixels on a strict grid, recognisable silhouettes, blocky shading with 3 to 5 tones per material, main light "
         "from the top-left. Palette: deep indigo #101633, slate blue #485A87, ivory #E7D4AC, bronze #A46A36 and gold #F4B537, "
         "forest greens, river teals and urucum red for this land, violet #7956C7 for magic shadows. No blur, no smooth gradients, no "
         "3D render, no text, no letters, no numbers, no interface, no characters or elements from existing games. ")
KEY = "Pure flat chroma-green background (#00B140), no shadows on the green, nothing else in the image, and no green on the subjects."
SMALL = "to be reduced to 48x48 pixels per frame, so use very bold simple shapes and few details. "
RESPECT = ("Respectful, heroic depiction inspired by Tupi-Guarani and Brazilian Indigenous traditions: dignified, powerful, no "
           "caricature, no stereotypes. ")
GRID = ("Layout: a strict grid of 4 rows and 4 columns with wide empty gaps, every cell the same size, each character the same size and "
        "centred in every cell, feet on the same baseline in every cell. ")

GODS = {
    "tupa": dict(
        desc="Tupa, the Tupi-Guarani spirit of thunder and creator of the sky: a tall strong Indigenous Brazilian man, long straight "
             "black hair, a tall cocar headdress of white and storm-blue feathers with a few yellow ones, black jenipapo geometric "
             "body paint on the arms and chest, a short loincloth of woven straw with a blue-and-white beaded belt, white bead "
             "bracelets on the arms and ankles, barefoot",
        weapon="a heavy carved wooden war club (borduna) with pale yellow lightning crackling along it",
        attack="frames 1-2 a heavy overhead strike with the club leaving a yellow lightning arc, frames 3-4 slamming the club into "
               "the ground as a crown of yellow lightning bursts upward around him (the special move)"),
    "jaci": dict(
        desc="Jaci, the Tupi-Guarani goddess of the moon: a graceful Indigenous Brazilian young woman, very long straight black hair "
             "with a silver crescent-moon ornament on the forehead, a headdress of white and pale lilac feathers, white tabatinga "
             "clay body paint in dots and lines, a short skirt of pale woven fibres, white shell necklaces and bracelets, barefoot",
        weapon="a long spear whose blade is a glowing silver crescent moon",
        attack="frames 1-2 a fast sweeping slash with the crescent spear leaving a pale silver crescent arc, frames 3-4 raising the "
               "spear to the sky as a full silver moon of soft light glows behind her (the special move)"),
    "iara": dict(
        desc="Iara, the Brazilian lady of the rivers and waters: a beautiful Indigenous Brazilian woman, very long flowing black hair "
             "with river pearls and small shells, teal and green fish scales on her shoulders, forearms and shins, a wrap of "
             "teal woven fibres, shell necklaces, barefoot with river water swirling at her feet",
        weapon="a tall staff of river reed topped with a big spiral shell that sprays blades of water",
        attack="frames 1-2 a fast swing of the shell staff releasing a curved blade of teal water, frames 3-4 lifting the staff as a "
               "wave of teal water rises and crashes in front of her (the special move)"),
    "curupira": dict(
        desc="Curupira, the guardian of the Brazilian forest: a short, agile, wild young being with bright flame-red spiky hair, "
             "light brown skin, big determined eyes, clothes of green leaves and vines, a vine belt, and his famous FEET TURNED "
             "BACKWARDS (heels pointing forward, toes pointing back), clearly visible in every frame",
        weapon="a gnarled wooden stick of the forest with small leaves growing on it",
        attack="frames 1-2 a quick spinning strike with the stick trailing green leaves, frames 3-4 slamming his backwards feet down "
               "as a ring of red fire and leaves bursts around him (the special move)"),
}

SHEETS = []
for gid, g in GODS.items():
    SHEETS.append(dict(name=f"{gid}_platform_sheet", aspect="1:1", ref="refs/zeus_platform_sheet.png", prompt=STYLE +
        f"Create a side-view action sprite sheet of {g['desc']}, holding {g['weapon']}, " + SMALL + RESPECT +
        "Match the attached Zeus sprite sheet EXACTLY in pixel scale, character size, proportions and drawing style (same height "
        "in the cell, same chunky pixel size), but this is a different, original character. " + GRID +
        "Every frame in side view FACING RIGHT. Row 1: idle, 4 frames of a subtle breathing loop. Row 2: running, 4 frames of a run "
        "cycle. Row 3: jumping, 4 frames: crouch take-off, rising with knees tucked, peak, falling with legs stretched down. "
        f"Row 4: attacks, 4 frames: {g['attack']}. Same costume, colours and proportions in all 16 frames. " + KEY))

SHEETS += [
    dict(name="world_map_brasil", aspect="16:9", ref="refs/world_map.png", prompt=STYLE.replace(" for this land", "") +
         "Create a landscape world map seen from a high three-quarter view, a single full-bleed illustration with no border and no "
         "interface, matching the attached map in style, pixel scale, camera angle and layout (same road shape and same positions "
         "of the landmarks), but showing a different land: Brazil of the ancient Tupi-Guarani myths, under a night sky cracked by "
         "violet light. A winding ivory dirt road runs from the bottom-left corner to the top-right corner and connects five "
         "clearly separated landmarks, each on a small flat clearing with empty space around it so a game marker can sit on top: "
         "1) bottom-left: a crossroads on red earth at the edge of the jungle under a giant samauma (kapok) tree, with a small "
         "scorched ring on the ground where a stranger has just arrived (the starting point); "
         "2) lower-middle: a dense dark-green Atlantic forest with huge roots and a ring of red fire (land of Curupira); "
         "3) centre: a wide river with a waterfall, giant water lilies and pink river dolphins (land of Iara); "
         "4) upper-middle: a misty clearing on a hill under a huge silver full moon, with white flowers (land of Jaci); "
         "5) top-right: a high rocky mountain with a huge round stone and a tall feathered totem, struck by yellow lightning "
         "from storm clouds (land of Tupa). "
         "No Greek temples, no marble columns, no Olympus, no modern buildings. Violet shadow cracks spread across the ground between "
         "the landmarks. Palm trees, rivers and hills fill the rest. Rich but readable, clearly pixel art at about 400 by 225 pixels."),
    dict(name="scene_brasil", aspect="16:9", ref="refs/scene_world.png", prompt=STYLE.replace(" for this land", "") +
         "Create a wide cinematic story illustration for a dialogue screen, matching the attached image in style, pixel scale and "
         "mood: Zeus (white hair and beard, gold laurel crown, ivory tunic, holding a turquoise lightning bolt) seen small from "
         "behind on a cliff edge, arriving through a glowing turquoise portal, looking over the ancient land of Brazil at night: "
         "an endless green jungle, a great river with a waterfall, a rocky mountain under storm clouds, a huge silver moon. The sky "
         "is cracked by violet light and dark shadow portals glow among the trees. Full-bleed, no border."),
]

# ---- Onda 2: tudo a partir da folha de plataforma do próprio deus
GRID_REF = GRID + ("Match the attached sprite sheet EXACTLY in character design, costume, colours, proportions, size and pixel "
                   "scale, as if these frames came from the same sheet. ")
TALK = ("Layout: a strict grid of 2 rows and 3 columns with wide empty gaps, every cell the same size, the same bust portrait "
        "(head, shoulders and upper chest, three-quarter view facing right) the same size and position in every cell, so the frames "
        "can be swapped without the head moving. Row 1: talking, 3 frames: mouth closed, mouth half open, mouth a little more open "
        "as if speaking a vowel. Row 2: frame 1 eyes closed (blink) with mouth closed, frame 2 a warm smile, frame 3 a determined "
        "shout with mouth open. Only the face and a small gesture change between frames, the head does not move. ")
ATTACKS = {
    "tupa": ["a horizontal swing of the club with a yellow lightning arc", "an upward swing of the club throwing sparks",
             "a jumping overhead smash of the club with a burst of yellow lightning on the ground"],
    "jaci": ["a quick forward thrust of the crescent spear", "a wide horizontal slash with a silver crescent arc",
             "a full spin of the spear drawing a complete silver moon circle around her"],
    "iara": ["a quick jab of the shell staff with a splash of water", "a swing of the staff throwing a curved blade of teal water",
             "spinning the staff as a whirlpool of teal water surrounds her"],
    "curupira": ["a quick forward poke with the stick", "a spinning backhand strike trailing green leaves",
                 "a flip kick with the backwards feet that leaves a ring of red fire"],
}
for gid, g in GODS.items():
    ref = f"{gid}_platform_sheet.png"
    who = g['desc'].split(':')[0]
    SHEETS.append(dict(name=f"{gid}_combat_sheet", aspect="1:1", ref=ref, prompt=STYLE +
        f"Create MORE animation frames for an existing side-view action sprite sheet of {g['desc']}, {SMALL}" + RESPECT + GRID_REF +
        f"Every frame in side view FACING RIGHT, holding {g['weapon']}. "
        "Row 1: crouching, 4 frames: bending the knees to go down, fully crouched low (head at about two thirds of the standing "
        "height, compact, weapon held close), the same crouch breathing slightly, rising back up. "
        "Row 2: a low sweeping attack while crouched, 4 frames: crouched wind-up, the weapon swept forward low along the ground "
        "with a bright arc near the feet, follow-through, back to the crouch. "
        "Row 3: parry (deflecting a hit), 4 frames: guard stance with the weapon raised diagonally in front of the body, a bright "
        "white-gold flash where the weapon deflects a blow, pushing the weapon forward, relaxing back to stance. "
        "Row 4: a diving ground slam from the air, 4 frames: in the air with the weapon raised high, plunging straight down with "
        "the weapon pointed at the ground, impact on one knee with a ring of dust, standing up. "
        "Same costume, colours and proportions in all 16 frames, the standing frames the same height as the attached sheet. " + KEY))
    hits = ATTACKS[gid]
    SHEETS.append(dict(name=f"{gid}_attack_sheet", aspect="1:1", ref=ref, prompt=STYLE +
        f"Create MORE animation frames for an existing side-view action sprite sheet of {g['desc']}, {SMALL}" + RESPECT +
        GRID_REF.replace("4 rows", "3 rows") +
        f"Every frame in side view FACING RIGHT, holding {g['weapon']}. A three-hit melee combo, each row one hit in 4 frames "
        "(wind-up, strike, follow-through, back to the fighting stance): "
        f"Row 1: {hits[0]}. Row 2: {hits[1]}. Row 3: {hits[2]}. "
        "Same costume, colours and proportions in all 12 frames, the last frame of every row the same height as the standing "
        "frames of the attached sheet. " + KEY))
    SHEETS.append(dict(name=f"{gid}_talk_sheet", aspect="3:2", ref=ref, prompt=STYLE +
        f"Create a dialogue portrait sheet for a visual-novel style conversation screen, about 128 pixels per frame, of "
        f"{g['desc']}. " + RESPECT + "Same character, costume and colours as the attached sprite sheet, but drawn much bigger "
        "and more detailed as a bust portrait. " + TALK + KEY))
    SHEETS.append(dict(name=f"{gid}_portrait_sheet", aspect="16:9", ref=ref, prompt=STYLE +
        f"Create a full-body standing character portrait of {g['desc']}, holding {g['weapon']}. " + RESPECT +
        "Same character, costume and colours as the attached sprite sheet, but drawn bigger (about 96 pixels tall) and more "
        "detailed, in a heroic idle pose facing the viewer at three-quarter view to the right. Layout: one row of 4 frames with "
        "wide empty gaps, every cell the same size, the character the same size and on the same baseline in each: a subtle "
        "breathing idle loop (shoulders and hair moving slightly, weapon glowing softly). " + KEY))

# ---- Onda 3: arte da tela inicial do capítulo 1 (mesma composição da antiga, com os deuses do Brasil)
SHEETS.append(dict(name="title_art_brasil", aspect="16:9", ref="refs/title_art.png",
    refs=["tupa_portrait_sheet.png", "jaci_portrait_sheet.png", "iara_portrait_sheet.png", "curupira_portrait_sheet.png"],
    prompt=STYLE.replace(" for this land", "") +
    "Create the key art for the game's title screen, a single full-bleed landscape illustration seen from a low heroic angle at "
    "night, matching the first attached image EXACTLY in composition, style, pixel scale, lighting and layout, but in the land of "
    "Brazil: in the centre-right, a huge glowing turquoise portal arch of ancient stone covered with roots and vines stands on a "
    "cliff above an endless dark-green jungle with a great river and a waterfall; a huge silver moon and storm clouds with "
    "yellow lightning; violet shadow cracks split the sky and spill from the portal. In front of the portal, the five heroes "
    "stand together on a rocky ledge, lit by the portal and by torches: ZEUS in the middle, slightly forward (big white hair and "
    "beard, gold laurel crown, ivory tunic with gold Greek-key hem, a turquoise lightning bolt in his raised hand); TUPA and "
    "CURUPIRA on his left; JACI and IARA on his right, matching the other attached images in identity: " +
    "; ".join(f"{g['desc'].split(':')[0].upper()}: {g['desc'].split(':', 1)[1].strip()}" for g in GODS.values()) + ". " + RESPECT +
    "Composition: the whole LEFT THIRD of the image is calmer and darker (night sky, distant hills, jungle fading into mist) "
    "with no characters, so a title can be written there. Fireflies and turquoise sparks float in the air. Epic and readable."))
