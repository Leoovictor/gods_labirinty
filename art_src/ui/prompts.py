"""Labyrinth of the Gods HD-2D: barra de especial, ícone de vida e mapa-múndi da terra dos Orixás.
Gerado com a ferramenta de imagem do Codex CLI (ChatGPT):
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>"
Depois cut_ui.py recorta as peças para ../../assets/."""
STYLE = ("Original 2D pixel art for the game Labyrinth of the Gods, mythological fantasy: crisp hard-edged square pixels on a "
         "strict grid, blocky shading with 3 to 5 tones per material, light from the top-left. Palette: deep indigo #101633 and night "
         "blue #191F42, slate blue #485A87, ivory marble #E7D4AC, aged bronze #A46A36 and gold #F4B537 for metal, turquoise #44E6DE "
         "for Zeus's lightning, violet #7956C7 for the shadow. No blur, no smooth gradients, no 3D render, no text, no letters, no "
         "numbers, no elements from existing games. ")
KEY = "Pure flat chroma-green background (#00B140) around every piece, no shadows on the green, and no green inside the pieces."
SHEETS = [
    dict(name="ui_sheet", aspect="16:9", prompt=STYLE +
         "Create a small UI kit, pieces separated by wide green gaps. "
         "Row 1 (top, centred): a long thin EMPTY 'special power' bar frame in gold and bronze with small turquoise lightning "
         "crystals at both ends and a thin turquoise inner rim; the inside is a flat, empty, very dark indigo (#0B0E22) slot with a "
         "clean rectangular inner edge, fully uniform, so the game can draw the filling on top. "
         "Row 2 (bottom, left half): two square life icons side by side, the same size: first a FULL life, a golden laurel wreath "
         "around a glowing turquoise lightning gem; second an EMPTY life, the same wreath in cracked grey stone with a dark empty "
         "socket. "
         "Row 2 (bottom, right half): a square round 'special ready' badge: a gold medallion with a bright turquoise lightning "
         "storm cloud. " + KEY),
    dict(name="world_map", aspect="16:9", prompt=STYLE +
         "Create a landscape world map seen from a high three-quarter view, a single full-bleed illustration with no border and no "
         "interface: the land of the Orixás under a cracked night sky. A winding ivory stone road runs from the bottom-left corner "
         "to the top-right corner and connects five clearly separated landmarks along it, each standing on a small flat clearing "
         "with empty space around it so a game marker can sit on top: "
         "1) bottom-left: a sacred crossroads (four dirt paths meeting) under a giant ancient iroko tree with offerings of "
         "fruit and red and white cloth tied to its roots, where a stranger has just arrived: a small scorched ring on the ground, "
         "the starting point. The whole map shows ONLY the land of the Orixas: no Greek temples, no marble columns, no Olympus; "
         "2) lower-middle: a grey stone labyrinth with red and white banners (land of Xangô); "
         "3) centre: an iron forge in a dark green forest with sparks (land of Ogum); "
         "4) upper-middle: windy plains under swirling storm clouds and lightning (land of Iansã); "
         "5) top-right: a white peaceful shrine of white clay and white cloth on a hill with soft light, African architecture, "
         "not Greek (land of Oxala). "
         "Violet shadow cracks spread across the ground between the landmarks. Rivers, hills and small trees fill the rest. "
         "Rich but readable, clearly pixel art at about 400 by 225 pixels."),
]
