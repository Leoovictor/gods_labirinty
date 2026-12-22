"""Segunda versão da arte da tela inicial, gerada com o ChatGPT (ferramenta de imagem do Codex CLI):
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>"
Duas propostas; a escolhida vira assets/title_art_brasil.png (ver cut_title.py)."""
STYLE = ("Original 2D pixel art key art for the title screen of the game Labyrinth of the Gods, mythological fantasy, rich detailed "
         "HD-2D pixel-art style: crisp hard-edged square pixels, blocky shading, strong cinematic lighting with one clear light "
         "source, deep atmospheric perspective, light bloom only around glowing magic. Palette: deep indigo #101633 and night blue "
         "#191F42, slate blue #485A87, ivory marble #E7D4AC, bronze #A46A36 and gold #F4B537, turquoise #44E6DE for Zeus's lightning, "
         "violet #7956C7 for the shadow. No text, no letters, no numbers, no logo, no interface, no elements from existing games. ")
ZEUS = ("ZEUS, our own design, exactly as in the attached model: big white hair and beard, gold laurel crown, ivory tunic with gold "
        "Greek-key hem, bronze bracers, sandals, a turquoise lightning bolt in his hand. ")
SPACE = ("The whole LEFT 45 percent of the picture stays calm and dark, only night sky and mist fading to deep indigo, with no "
         "characters and no bright shapes, because the logo and the menu go there. Everything important sits in the right half, "
         "fully inside the frame with a margin, nobody cropped. Clearly pixel art at about 640 by 360 pixels.")
SHEETS = [
    dict(name="title_a", aspect="16:9", ref="ref_zeus_model.png", prompt=STYLE +
         "Scene: a wide epic shot at night. Zeus stands small but heroic, seen from behind in three-quarter view, on the edge of a "
         "high broken marble cliff on the right, cloak and hair blown by the wind, his turquoise bolt lighting the stone around him. "
         "Below and beyond him a colossal stone labyrinth, half swallowed by the Brazilian rainforest, stretches to the horizon with "
         "tiny torch lights, waterfalls and giant roots. Far away in the upper right a huge violet rift tears the sky open, and "
         "inside the storm clouds around it four giant ghostly figures of captive gods made of faint starlight look down: a boy with "
         "hair of flames, a long-haired river woman, a woman with a crescent moon, a man with thunder in his fists; respectful and "
         "majestic, only softly visible. " + ZEUS + SPACE),
    dict(name="title_b", aspect="16:9", ref="ref_zeus_model.png", prompt=STYLE +
         "Scene: a dynamic action shot from a low angle at night. In the right half Zeus leaps forward towards the viewer's left, "
         "mid-air, arm pulled back about to hurl a huge turquoise lightning bolt that lights his face and the whole scene; hair, "
         "beard and tunic streaming behind him. Behind him rises a gigantic shadow giant of frost with glowing violet eyes, only its "
         "head, shoulders and one enormous hand emerging from dark mist above the walls of a ruined marble labyrinth overgrown with "
         "rainforest roots. Broken marble blocks, embers and sparks fly around. Strong rim light, clear silhouettes, great depth. " +
         ZEUS + SPACE),
]
# Correção da proposta A: Tupã com o desenho do jogo (tinha saído parecido com Zeus).
SHEETS.append(dict(name="title_a2", aspect="16:9", ref="title_a.png", refs=["ref_atual.png"], prompt=STYLE +
    "Redraw the FIRST attached image exactly as it is: same composition, same Zeus, cliff, labyrinth, rainforest, waterfalls, sky, "
    "colours and pixel style, same calm dark left side. Change ONLY the fourth ghostly figure in the clouds, the one on the far "
    "right with thunder in the fists: he must not look like Zeus. Replace him with TUPA, the young Indigenous Brazilian thunder "
    "god as drawn in the SECOND attached image (the man standing just left of Zeus there): long straight black hair, no beard, "
    "feather headdress, painted geometric marks on strong arms, lightning between his fists; same faint violet starlight look, "
    "size and pose as the other three figures, respectful and majestic. Nothing else changes."))
