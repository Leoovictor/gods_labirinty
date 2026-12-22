"""Cenários de fundo das arenas dos chefes, gerados com o ChatGPT (ferramenta de imagem do Codex CLI).
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>"
Depois cut_arenas.py reduz para ../../assets/arena_<chefe>.png (usados por scripts/arena.gd)."""
STYLE = ("Original 2D pixel art BACKGROUND for a side-scrolling action platformer, mythological fantasy: crisp hard-edged square "
         "pixels on a strict grid, blocky shading with 3 to 5 tones, dark and moody, low contrast so that characters in front read "
         "well. Straight side view, wide panorama, no vanishing-point floor. Only scenery: no characters, no creatures, no people, "
         "no text, no letters, no interface, no platforms to stand on, nothing in the foreground, no elements from existing games. "
         "The attached image shows the game: match its pixel style and its deep indigo mood, but draw only the far background. "
         "The lowest fifth of the picture is plain dark stone wall. The picture fills the whole frame edge to edge. Scene: ")
SCENES = {
    "jarl": "the burial hall of a dead northern lord inside an overgrown forest temple: giant twisted roots breaking through dark "
            "stone arches, a row of tall carved burial stones with faint violet glowing marks, tattered banners, frost on the "
            "stones, violet ghostly mist between the arches",
    "volva": "a temple hall frozen by magic: a huge frozen waterfall in the centre between broken marble columns, long icicles, "
             "large pale-turquoise ice crystals growing from the walls, a soft turquoise and green aurora seen through the open roof",
    "hati": "a ruined hall open to the night sky: one enormous pale full moon in the centre behind broken marble columns, silver "
            "clouds, dark pine silhouettes and distant mountains, silver-blue moonlight",
    "thrym": "the storm hall of a frost giant on a mountain top: colossal dark pillars wrapped in iron chains, an open sky full of "
             "heavy storm clouds with golden lightning glowing inside them, cold blue stone with golden light on the edges",
}
SHEETS = [dict(name="arena_" + k, aspect="16:9", ref="ref_game.png", prompt=STYLE + v + ".") for k, v in SCENES.items()]
