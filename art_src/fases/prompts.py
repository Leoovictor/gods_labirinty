"""Texturas das portas/escadas e a paisagem das esquinas: artes geradas com o ChatGPT (ferramenta de imagem do Codex CLI).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>" [nome]
Depois cut_fases.py recorta para ../../assets."""
STYLE = ("Original 2D pixel art for a mythological fantasy action platform game: crisp hard-edged square pixels on a strict grid, "
         "blocky shading with 3 to 5 tones, no blur, no smooth gradients, no text, no letters, no elements from existing games. ")
SHEETS = [
    dict(name="texturas", aspect="1:1", prompt=STYLE + (
        "Texture sheet divided exactly into 4 equal squares, 2 by 2, touching each other with no gaps, borders or lines between them. "
        "Every square is flat, seen straight on, evenly lit, filled edge to edge, no perspective, no vignette. "
        "Top left: old dark-brown wooden planks, vertical boards with nails and grain, seamless. Top right: front of a heavy wooden "
        "temple door filling the whole square, vertical planks with three bronze bands and a round bronze jaguar-sun emblem in the "
        "centre. Bottom left: THE SAME door badly damaged, big cracks, splintered holes, broken band. Bottom right: circular paving of "
        "pale sandstone slabs seen from directly above, rings of carved stones with moss in the joints, the circle centred and touching "
        "the four edges of the square, corners filled with the same moss and stone.")),
    dict(name="vista_brasil", aspect="16:9", prompt=STYLE + (
        "BACKGROUND panorama only: view from a high ruined stone temple over an endless Brazilian rainforest at night, big moon, "
        "sea of dark tree crowns, winding river shining, distant waterfalls, table mountains, low mist, purple lightning far away. "
        "Deep indigo, violet and teal palette, low contrast. Horizon at the middle of the image. No buildings in the foreground, no "
        "characters, no frame. Fills the whole frame.")),
    dict(name="vista_savana", aspect="16:9", prompt=STYLE + (
        "BACKGROUND panorama only: view from a high ruined stone temple over a wide African savanna at night, big moon, scattered "
        "baobabs and acacias, winding river shining, distant volcano with a faint red glow, low mist. Deep indigo, violet and warm "
        "ember palette, low contrast. Horizon at the middle of the image. No buildings in the foreground, no characters, no frame. "
        "Fills the whole frame.")),
]
