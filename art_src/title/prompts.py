"""Labyrinth of the Gods HD-2D: arte da tela inicial (key art), gerada com o ChatGPT (ferramenta de imagem do Codex CLI):
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>"
O jogo usa title_art.png (fundo) e title_logo.png (logo sem letras, o título é escrito pelo jogo)."""
STYLE = ("Original 2D pixel art for the game Labyrinth of the Gods, mythological fantasy, in a rich detailed HD-2D pixel-art style: "
         "crisp hard-edged square pixels, blocky shading, dramatic lighting, light bloom only around glowing magic. Palette: deep "
         "indigo #101633 and night blue #191F42, slate blue #485A87, ivory marble #E7D4AC, bronze #A46A36 and gold #F4B537, turquoise "
         "#44E6DE for Zeus's lightning and the portal, violet #7956C7 for the shadow. No text, no letters, no numbers, no logo, no "
         "interface, no elements from existing games. ")
GODS = ("The heroes, our own original designs matching the attached reference sprites in identity only: ZEUS (big white hair and "
        "beard, gold laurel crown, ivory tunic with gold Greek-key hem, bronze bracers, a turquoise lightning bolt in his raised hand); "
        "XANGO, Yoruba Orixa of thunder and justice (regal Black African king, beaded red and white crown, red and white clothes, "
        "double-headed copper axe); OGUM, Orixa of iron (athletic Black African warrior, dark iron armour over navy cloth, straw-gold "
        "palm-fibre fringe, broad iron sword); IANSA, Orixa of winds and storms (fierce Black African woman warrior, copper-red and "
        "burgundy clothes, a horsetail whisk and a short sword, wind swirling around her); OXALA, Orixa of creation and peace (wise "
        "elder Black African man in pure white robes, white beard, a tall silver staff topped with a small bird). Respectful, majestic, "
        "heroic depiction of the Orixas. ")
SHEETS = [
    dict(name="title_art", aspect="16:9", ref="ref_zeus_model.png",
         refs=["god_xango.png", "god_ogum.png", "god_iansa.png", "god_oxala.png"], prompt=STYLE +
         "Create the key art for the game's title screen, a single full-bleed landscape illustration seen from a low heroic angle at "
         "night. In the centre-right, a huge glowing turquoise portal arch of ancient ivory marble stands on a cliff above a vast stone "
         "labyrinth that stretches to the horizon; violet shadow cracks split the sky and spill from the portal. In front of the portal, "
         "the five heroes stand together on a broken marble terrace, lit by the portal and by torches: Zeus in the middle, slightly "
         "forward, lightning crackling in his raised hand; Xango and Ogum on his left; Iansa and Oxala on his right. " + GODS +
         "Composition: the whole LEFT THIRD of the image is calmer and darker (night sky, distant mountains, labyrinth walls fading into "
         "mist) with no characters, so a title can be written there. Embers and turquoise sparks float in the air. Epic, readable, "
         "clearly pixel art at about 480 by 270 pixels."),
]
