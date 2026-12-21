"""Vilões caindo e ficando no chão (morte), gerado com o ChatGPT (ferramenta de imagem do Codex CLI).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>" [nome ...]
Depois cut_death.py recorta para ../../assets/<vilão>_death_01..04.png."""
SHEETS = [
    dict(name="enemy_death_sheet", aspect="1:1", ref="ref_enemies.png", prompt=(
        "Original 2D pixel art for a side-scrolling action platformer: crisp hard-edged square pixels on a strict grid, blocky "
        "shading with 3 to 5 tones, light from the top-left, to be reduced to 48x48 pixels per frame, so very bold simple shapes. "
        "No blur, no smooth gradients, no 3D render, no text, no blood, no gore, no elements from existing games. "
        "The attached image shows the 4 villains of the game, left to right: 1) an undead Norse draugr warrior with a round wooden "
        "shield, 2) a sorceress in a dark red and purple tattered robe holding a golden flame, 3) a white frost wolf with ice "
        "crystals on its back, 4) a hooded violet shadow ghost (obsessor) with bony grey claws. "
        "Create their DEATH animation: a strict grid of 4 rows and 4 columns with wide empty gaps, every cell the same size, each "
        "villain the same size as in the reference and FACING LEFT exactly like the reference. One row per villain, in the same "
        "order (row 1 draugr, row 2 sorceress, row 3 frost wolf, row 4 obsessor). The 4 frames of each row: "
        "1) hit hard, recoiling backwards (to the right), head thrown back; "
        "2) falling backwards, body tilted about 45 degrees, feet leaving the ground; "
        "3) hitting the ground on its back, a small puff of dust; "
        "4) lying still flat on the ground, defeated, body horizontal along the bottom of the cell (it stays like this). "
        "For the obsessor ghost the last frame is its empty hood and robe collapsed in a heap on the ground with a faint violet "
        "wisp. For the frost wolf it lies on its side. Keep everything sitting on the same baseline at the bottom of each cell. "
        "Match the reference EXACTLY in design, colours, proportions and pixel scale. "
        "Pure flat chroma-green background (#00B140), no shadows on the green, and no green on the characters.")),
]
