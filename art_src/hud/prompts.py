"""Labyrinth of the Gods HD-2D: molduras de barra de vida (HUD).
Gerado com a ferramenta de imagem do Codex CLI (ChatGPT):
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>" healthbar_sheet
Depois cut_healthbars.py recorta as peças para ../../assets/."""
STYLE = ("Original 2D pixel art UI for the game Labyrinth of the Gods, mythological fantasy: crisp hard-edged square pixels on a "
         "strict grid, blocky shading with 3 to 5 tones per material, light from the top-left. Palette: deep indigo #101633 and night "
         "blue #191F42, ivory marble #E7D4AC, aged bronze #A46A36 and gold #F4B537 for metal, turquoise #44E6DE only for Zeus's "
         "lightning, violet #7956C7 for the shadow. No blur, no smooth gradients, no 3D render, no text, no letters, no numbers, no "
         "elements from existing games. ")
KEY = "Pure flat chroma-green background (#00B140) around every piece, no shadows on the green, and no green inside the pieces."
SHEETS = [
    dict(name="healthbar_sheet", aspect="16:9", prompt=STYLE +
         "Create a UI kit of three EMPTY health-bar frames, stacked vertically with wide green gaps between them, each one "
         "centred horizontally. The inside of every bar is a flat, empty, very dark indigo (#0B0E22) slot with a clean rectangular "
         "inner edge, so the game can draw the filling on top; keep the slot fully empty, uniform and free of decoration. "
         "Row 1 (top, for Zeus): a long horizontal bar frame in aged bronze and gold with a Greek-key meander pattern along the top "
         "and bottom rims; on its LEFT end a round gold medallion engraved with a turquoise lightning bolt, overlapping the bar. "
         "Row 2 (middle, for small villains): a short, thin, simple bar frame in dark iron with small violet corner rivets, about a "
         "third of the width of row 1. "
         "Row 3 (bottom, for the boss, the Shadow Guardian): the widest bar frame, in black iron and violet, with jagged shadow "
         "thorns and a horned skull-like ornament at the centre of the top rim, and small violet flames at both ends. "
         + KEY),
]

# ---- Contador de pontos (canto superior direito). cut_score.py → score_frame.png, score_medal.png, combo_frame.png.
SHEETS.append(dict(name="score_sheet", aspect="16:9", ref="healthbar_sheet.png", prompt=STYLE +
    "A sprite sheet of 3 separate HUD pieces for the score counter, matching the attached health bar frames EXACTLY in style, "
    "materials, outline thickness and pixel scale, as if they came from the same UI kit. Pieces laid out with wide empty gaps: "
    "TOP (large, wide): a long horizontal score plaque, about 6 times wider than tall, made of aged bronze and gold with a Greek-key "
    "pattern along its top and bottom edges, small laurel leaves on the right end, and a large EMPTY flat dark indigo #101633 "
    "panel inside where numbers will be written later (keep the inside completely empty and flat). On its LEFT end the plaque "
    "connects to a round gold medallion slot (leave this round slot empty and dark too). "
    "BOTTOM LEFT: the round medallion alone, sized to fit that slot: a gold drachma coin with a turquoise lightning bolt engraved "
    "on it and a thin laurel wreath around the edge. "
    "BOTTOM RIGHT: a smaller, thinner horizontal plaque for the combo counter, bronze with a turquoise lightning trim and a small "
    "flame of violet magic on its left end, with an EMPTY flat dark indigo panel inside (no text). "
    "Pieces seen straight from the front, flat UI, no perspective. " + KEY))
