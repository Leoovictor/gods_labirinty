"""Morte de cada herói: 8 quadros completos gerados com o ChatGPT (ferramenta de imagem do Codex CLI). Depois: cut_morte.py."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from herois_ref import WHO, REF
STYLE = ("Original 2D pixel art for a mythological fantasy action platform game: crisp hard-edged square pixels on a strict grid, "
         "blocky shading with 3 to 5 tones, dark 1-pixel outline, no blur, no smooth gradients, no text, no letters, no numbers, "
         "no elements or characters from existing games, no blood, no wounds. ")
BG = ("Pure flat magenta background (#FF00FF), no shadows on the magenta, no magenta or pink fringe, no ground, no grid lines.")
FX = dict(zeus="turquoise lightning", curupira="orange embers and green leaves", iara="turquoise water drops", jaci="silver moonlight stars",
          tupa="white-blue thunder sparks", xango="red and orange fire sparks", ogum="glowing orange forge sparks", iansa="yellow wind swirls and small lightning",
          oxala="soft white light and small white feathers")
SHEETS = [dict(name=h, aspect="16:9", ref=REF(h), prompt=STYLE + (
    f"CHARACTER, identical in all cells: {WHO[h]}. Do NOT draw any staff, club, sword, axe or fan. "
    "The attached image shows this character; draw it from the side, facing RIGHT: keep exactly the same clothes, colours, hair, face, "
    "body proportions and pixel style. DEFEAT animation, sprite sheet, strict grid of 2 rows and 4 columns with wide empty gaps, 8 frames, "
    "every cell the same size, same scale and same foot line, whole body inside its cell, empty hands. "
    "Row 1: 1) hit: chest arched, head thrown back, arms open; 2) staggering backwards on one foot, hand on the chest; 3) knees bending, "
    "arms hanging, eyes closing; 4) on both knees, back curved, head down. "
    "Row 2: 1) tipping forward from the knees, one hand reaching for the ground; 2) lying on the ground on the side, eyes closed, peaceful; 3) "
    f"same lying pose, body fully OPAQUE in its normal colours, crossed by bright solid cracks of {fx} light over it and a few pieces lifting off; "
    f"4) same lying pose, half of the body already gone, turned into {fx} pieces rising upward. ") + BG) for h, fx in FX.items()]

