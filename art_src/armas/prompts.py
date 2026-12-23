"""Armas, frasco de néctar e poses de uso de cada herói: artes geradas com o ChatGPT (ferramenta de imagem do Codex CLI).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>" [nome]
Depois cut_armas.py recorta para ../../assets."""
STYLE = ("Original 2D pixel art for a mythological fantasy action platform game: crisp hard-edged square pixels on a strict grid, "
         "blocky shading with 3 to 5 tones, dark 1-pixel outline, no blur, no smooth gradients, no text, no letters, no numbers, "
         "no elements or characters from existing games. ")
BG = ("Pure flat magenta background (#FF00FF), no shadows on the magenta, no magenta or pink fringe on the objects, no ground, no grid lines.")
SHEETS = [
    dict(name="armas", aspect="4:3", prompt=STYLE + (
        "Sprite sheet of ancient weapons from a Brazilian rainforest myth. Strict grid of 3 rows and 3 columns with wide empty gaps, "
        "one weapon per cell, centred, fully inside its cell. EVERY weapon lies perfectly HORIZONTAL, handle on the LEFT, "
        "striking end pointing RIGHT. "
        "Row 1: 1) coiled whip made of braided green jungle vine with small thorns and a carved wooden grip on the left, 2) heavy "
        "indigenous war club of dark red wood, wide flat head with woven straw and feathers, 3) pair of short curved obsidian daggers, "
        "one above the other, bone grips. "
        "Row 2: 1) long hunting spear with a jade leaf-shaped tip and red feathers below the tip, 2) elegant longbow of pale silver "
        "wood seen upright (vertical, string on the left, curve on the right), 3) bronze throwing axe with a single wide blade and "
        "turquoise runes. "
        "Row 3: 1) single silver arrow with a glowing pale violet tip, pointing right, 2) turquoise lightning bolt, horizontal, "
        "3) golden laurel wreath around a clenched fist, frontal emblem. ") + BG),
    dict(name="chicote", aspect="16:9", prompt=STYLE + (
        "Animation sprite sheet of ONLY a whip, without any hand or person: whip made of braided green jungle vine with small thorns "
        "and a carved wooden grip. Strict grid of 2 rows and 2 columns with wide empty gaps. In every cell the wooden grip is at the "
        "far LEFT, vertically centred, same place in all cells, and the whip goes to the RIGHT. "
        "Frame 1 (top left): whip curling up and backward in a big loop above the grip. Frame 2 (top right): wave travelling forward, "
        "S shape, half extended. Frame 3 (bottom left): fully extended straight horizontal line to the right edge of the cell with a "
        "small bright white-yellow crack star at the tip. Frame 4 (bottom right): falling limp, drooping in a soft curve. ") + BG),
    dict(name="itens", aspect="4:3", prompt=STYLE + (
        "Sprite sheet of game items. Strict grid of 2 rows and 4 columns with wide empty gaps, one object per cell, centred, fully "
        "inside its cell. "
        "Row 1: the SAME round glass flask with bronze neck, cork and small golden wings, same size and position in the four cells, "
        "filled with glowing golden nectar: 1) completely full, 2) two thirds full, 3) one third full, 4) empty clear glass. "
        "Row 2: 1) tall glass bell jar standing on a carved bronze and stone pedestal, the jar empty and transparent grey-blue, "
        "2) square ornate bronze slot frame with a plain dark indigo centre, 3) the same square frame in bright gold with turquoise "
        "corner gems and plain dark indigo centre, 4) small stone fountain basin with glowing golden nectar and vines. ") + BG),
]
