"""Moldura do quadro de pausa: arte gerada com o ChatGPT (ferramenta de imagem do Codex CLI).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>" [nome]
Depois cut_pausa.py recorta para ../../assets/pause_frame.png."""
SHEETS = [
    dict(name="moldura", aspect="16:9", ref="../../assets/healthbar_boss.png", prompt=(
        "Original 2D pixel art for a mythological fantasy game: crisp hard-edged square pixels on a strict grid, blocky shading with "
        "3 to 5 tones, no blur, no smooth gradients, no text, no letters, no numbers, no characters, no elements from existing games. "
        "The attached small image is a bar from the same game: match its gold metal and pixel style. "
        "ONE single ornate rectangular FRAME for a pause menu, seen perfectly flat from the front, centred, about 1.75 times wider "
        "than tall, filling most of the image, perfectly left-right symmetrical. Slim polished gold border with a dark bronze outline "
        "and a small Greek key (meander) pattern; the four corners have square gold greek-key corner pieces with a turquoise "
        "cut gem; the middle of the top edge has a small golden medallion with a turquoise lightning bolt between two laurel branches; the "
        "middle of the bottom edge has a small turquoise diamond gem. The border is thin, so the empty inside takes at least 80 "
        "percent of the width and 72 percent of the height. The INSIDE of the frame is completely empty, and both the inside and the "
        "outside are pure flat magenta (#FF00FF), with no shadows and no pink fringe on the frame.")),
]
