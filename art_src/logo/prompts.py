"""Logo do jogo Labyrinth of the Gods gerado com o ChatGPT (ferramenta de imagem do Codex CLI).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>" [nome ...]
Depois cut_logo.py recorta o fundo verde para ../../assets/logo.png."""
BASE = ("Design an original game title LOGO for 'Labyrinth of the Gods', a 2D pixel-art action platformer where Zeus, the Greek "
        "god of thunder, crosses a portal into the land of the Yoruba Orixas (Xango, Ogum, Iansa, Oxala) to free them from a shadow. "
        "The logo must read EXACTLY, spelled correctly, in two lines: 'LABYRINTH' (big) and below it 'OF THE GODS' (smaller). "
        "Only those words, no other text, no subtitle, no tagline, no trademark symbols. "
        "Style: premium pixel-art game logo, like a high-end retro console title screen, crisp hard-edged square pixels, bold chiselled "
        "letters with a thick dark outline so it reads well over a busy background. Palette: gold #F4B537 and bronze #A46A36 letters "
        "with ivory #E7D4AC highlights, deep indigo #101633 outline, turquoise #44E6DE lightning, violet #7956C7 magic glow. "
        "Use the attached title art only as the colour and mood reference. Do not copy any existing game's logo. "
        "Wide horizontal composition, the logo centred with generous empty margin around it. "
        "Pure flat chroma-green background (#00B140) around the logo, no shadows on the green, no green inside the logo. ")

SHEETS = [
    dict(name="logo_a", aspect="16:9", ref="ref_title.png", prompt=BASE +
         "Concept: carved golden Greek-temple stone letters. A turquoise lightning bolt strikes through the 'Y' of LABYRINTH, "
         "and a small circular maze (labyrinth) medallion in bronze sits behind the words, with a faint violet portal glow. "
         "Tiny Greek-key border bar between the two lines."),
    dict(name="logo_b", aspect="16:9", ref="ref_title.png", prompt=BASE +
         "Concept: meeting of two pantheons. The letters are gold with Greek-key details on the left side and Yoruba-inspired red and "
         "white bead and cowrie-shell ornaments on the right side. A double-headed thunder axe (oxe) and a turquoise lightning bolt "
         "cross behind the word LABYRINTH, and a violet swirling portal ring frames the words."),
]

# ---- Placas de capítulo (texto escrito pelo Godot por cima, para os acentos saírem certos). cut_chapters.py → chapter_1..3.png
SHEETS.append(dict(name="chapter_sheet", aspect="16:9", ref="ref_score.png", refs=["logo_a.png"], prompt=(
    "Original 2D pixel art UI for the game 'Labyrinth of the Gods': crisp hard-edged square pixels, blocky shading with 3 to 5 tones, "
    "light from the top-left, thick dark indigo #101633 outline. Match the attached UI pieces and logo EXACTLY in style, metal "
    "colours and pixel scale. No blur, no smooth gradients, no 3D render, no elements from existing games. "
    "A sprite sheet of 3 chapter title plaques, stacked in 3 rows with wide empty gaps, all the same size and shape: each is a long "
    "horizontal banner plaque about 7 times wider than tall, with a round medallion on its LEFT end, and a large EMPTY flat dark "
    "indigo #101633 panel in the middle where text will be written later (absolutely no letters or words anywhere). "
    "Row 1 (Chapter I, the land of the Yoruba Orixas): gold and bronze frame decorated with red and white beads and cowrie shells, "
    "a small double-headed thunder axe on the right end; the left medallion shows the Roman numeral I in gold on dark red. "
    "Row 2 (Chapter II, Brazil): gold frame wrapped in green tropical leaves and vines with small yellow flowers, accents of green "
    "#2f9e44 and yellow #f2c230; the left medallion shows the Roman numeral II in gold on dark green. "
    "Row 3 (Chapter III, the road to Olympus): white marble and gold frame with a Greek-key pattern, small fluffy clouds and gold "
    "laurel leaves on the right end, thin turquoise #44E6DE lightning accent; the left medallion shows the Roman numeral III in gold "
    "on deep blue. "
    "Plaques seen straight from the front, flat UI. "
    "Pure flat chroma-green background (#00B140) around every piece, no shadows on the green, and no green on the pieces except the "
    "leaves of row 2, which must be a darker forest green clearly different from the background.")))
