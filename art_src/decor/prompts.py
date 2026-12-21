"""Labyrinth of the Gods HD-2D: objetos DECORATIVOS do cenário (não interagem). Servem para encher as fases e
fazer com que vasos quebráveis e altares não chamem tanta atenção.
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>"
Depois cut_decor.py recorta a grade 4x3 para ../../assets/decor_*.png."""
SHEETS = [
    dict(name="decor_sheet", aspect="4:3", ref="ref_style.png", refs=["ref_props.png"], prompt=(
         "Original 2D pixel art for the game Labyrinth of the Gods, a side-scrolling action platformer set in an ancient stone "
         "labyrinth in the land of the Yoruba Orixas, with Greek touches. Match the attached sheets in pixel scale and style: crisp "
         "hard-edged square pixels, blocky shading with 3 to 5 tones, dark 1-pixel outline, light from the top-left, slightly muted "
         "colours so they sit in the background. No text, no letters, no blood, no elements from existing games. "
         "A sheet of 12 scenery props in a 4 by 3 grid, each centred in its own same-size cell with wide gaps, all standing on "
         "the same baseline, seen from the side. "
         "Row 1: 1) a group of two clay pots of different sizes with red and white bands (similar to the attached pot); "
         "2) a tall Greek amphora leaning on a small one; 3) a broken stone column stump with moss; 4) a pile of fallen stone "
         "blocks and rubble. "
         "Row 2: 5) a woven straw basket with yams and fruit (an offering); 6) a small wooden stool and a calabash bowl; "
         "7) a low bronze brazier with a tiny dim flame; 8) a carved stone head of an ancient idol, half buried. "
         "Row 3: 9) a clump of dark green tropical ferns and leaves; 10) twisted iroko tree roots coming out of the floor; "
         "11) a stack of two wooden crates with rope; 12) a stone pedestal with a small cracked bowl. "
         "Pure flat chroma-green background (#00B140) around every prop, no shadows on the green, no green on the props "
         "(the ferns must be dark teal-green clearly different from the background).")),
]
