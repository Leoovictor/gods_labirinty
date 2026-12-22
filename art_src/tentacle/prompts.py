"""Tentáculo do fosso (filhote de kraken), gerado com o ChatGPT (ferramenta de imagem do Codex CLI).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>"
Depois cut_tentacle.py recorta para ../../assets/tentacle_<pose>_01..04.png."""
SHEETS = [
    dict(name="tentacle_sheet", aspect="1:1", ref="ref_enemies.png", prompt=(
        "Original 2D pixel art for a side-scrolling action platformer: crisp hard-edged square pixels on a strict grid, blocky "
        "shading with 3 to 5 tones, light from the top-left, dark 1-pixel outline, to be reduced to about 90 pixels tall per frame, so "
        "bold simple shapes. No blur, no smooth gradients, no 3D render, no text, no blood, no gore, no elements from existing games. "
        "The attached image shows the small villains of the game: match their pixel style and palette. "
        "Create a new villain: ONE thick kraken tentacle rising straight up out of a dark pit, deep indigo and violet skin, pale "
        "turquoise glowing suckers on the inner side, small frost crystals along its back, tapering to a curled tip. Only the "
        "tentacle, no head, no water, no ground. "
        "Sprite sheet: a strict grid of 3 rows and 4 columns with wide empty gaps, every cell the same size. In every cell the thick "
        "base of the tentacle is cut flat and sits at the bottom centre of the cell, always the same width and position; the "
        "tentacle leans and strikes towards the LEFT, and stays fully inside its cell. "
        "Row 1: idle swaying, upright, 4 frames of a smooth loop. "
        "Row 2: attack: 1) bending back to the right, coiled, ready to strike, 2) bent back even more, suckers glowing bright, "
        "3) lashing out far to the left with the tip open, 4) upper part curled into a closed ring at the upper left, as if squeezing "
        "something, with an empty hole inside the ring. "
        "Row 3: 1) hit, recoiling and shaking, 2) limp, drooping to the left, 3) shrinking down, half height, 4) only the curled tip "
        "left, very low. "
        "Pure flat chroma-green background (#00B140), no shadows on the green, no green on the tentacle, no grid lines.")),
]
