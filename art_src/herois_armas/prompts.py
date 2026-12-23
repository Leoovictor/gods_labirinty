"""Heróis COM a arma na mão: sprites completas geradas com o ChatGPT (ferramenta de imagem do Codex CLI). Nada é encaixado por cima.
  ~/lemo-opuscar/.venv/bin/python ~/animations/tools/gen_sheets.py "<esta pasta>" [nome]
Depois cut_herois_armas.py recorta para ../../assets."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from herois_ref import WHO as LOOK, REF
STYLE = ("Original 2D pixel art for a mythological fantasy action platform game: crisp hard-edged square pixels on a strict grid, "
         "blocky shading with 3 to 5 tones, dark 1-pixel outline, no blur, no smooth gradients, no text, no letters, no numbers, "
         "no elements or characters from existing games. ")
BG = ("Pure flat magenta background (#FF00FF), no shadows on the magenta, no magenta or pink fringe, no ground, no grid lines, no "
      "motion trails, no slash effects.")
WHO = ("The FIRST attached image is a character of the game seen from the side, facing RIGHT: keep exactly the same clothes, colours, "
       "hair, face, body proportions and pixel style. The SECOND attached image shows the objects this character uses: keep their design "
       "and colours. Draw the character REALLY HOLDING the object, fingers wrapped around it, arms and body posed naturally for "
       "its weight. The object is always held IN FRONT of the body or partly hidden by the hand, drawn together with the character. "
       "Every cell has the same size, the character has the same scale and the same foot line in every cell, always facing right, "
       "nothing touches or crosses into the neighbouring cell, wide empty gaps. ")
CORTE = ("Sprite sheet, strict grid of 3 rows and 4 columns, 12 poses. "
         "Row 1, long HUNTING SPEAR with jade tip and red feathers, held with BOTH hands: 1) guard stance, spear held diagonally across the body, "
         "tip up right; 2) pulling back, spear horizontal at the waist, body coiled, tip pointing right; 3) thrust, both arms pushing "
         "the horizontal spear forward to the right; 4) deep lunge, low body, spear fully extended to the right. "
         "Row 2, heavy dark red WAR CLUB held with BOTH hands: 1) guard stance, club resting on the shoulder; 2) wind-up, club raised high "
         "behind the head; 3) swing, club coming down in front at chest height; 4) impact, body bent, club head on the ground in front. "
         "Row 3, TWO short OBSIDIAN DAGGERS, one in each hand: 1) guard stance, both daggers ready in front; 2) front hand slashing "
         "forward to the right; 3) other hand slashing forward, first one pulled back; 4) both daggers stabbing forward in a lunge. ")
TIRO = ("Sprite sheet, strict grid of 3 rows and 4 columns, 12 poses. "
        "Row 1, silver LONGBOW: 1) guard stance, bow held vertically in the front hand; 2) nocking a silver arrow; 3) bow fully drawn, front arm "
        "stretched to the right, string pulled to the cheek, arrow pointing right; 4) just released, bow in front, string straight, no arrow, "
        "back hand open behind. "
        "Row 2, bronze THROWING AXE: 1) guard stance, axe in the front hand; 2) wind-up, axe raised behind the head; 3) just thrown, "
        "arm stretched forward to the right, hand open and EMPTY, no axe; 4) waiting, open empty hand raised in front to catch it. "
        "Row 3, small round glass FLASK of golden nectar with little golden wings: 1) taking the flask in the hand at the "
        "chest; 2) raising the flask to the lips; 3) drinking, head tilted back, flask upside down at the mouth, half empty; 4) lowering the "
        "EMPTY flask, satisfied, wiping the mouth with the other arm. ")
CHICOTE = ("Animation sprite sheet, strict grid of 2 rows and 2 columns, 4 poses. The character stands at the LEFT part of every cell and "
           "takes only about 45 percent of the cell height, because the WHIP of braided green jungle vine with thorns needs a lot of room to the right. "
           "1) guard stance, coiled whip hanging from the hand; 2) wind-up, arm raised behind the head, whip curling in a big "
           "loop above and behind; 3) strike, arm stretched to the right, whip fully extended in a straight horizontal line to the right, "
           "about two and a half times the character's height long, small white-yellow crack star at the tip; 4) recovery, arm lowered, "
           "whip drooping in a soft curve in front. ")
ID = ("CHARACTER, identical in all cells: %s. Do NOT draw the staff, club, sword, axe or fan the character carries in the reference. ")
SHEETS = []
for h in ("zeus", "curupira", "iara", "jaci", "tupa", "xango", "ogum", "iansa", "oxala"):
    for n, a, p in (("corte", "4:3", CORTE), ("tiro", "4:3", TIRO), ("chicote", "16:9", CHICOTE)):
        SHEETS.append(dict(name=f"{h}_{n}", aspect=a, ref=REF(h), refs=[f"refs/{n}.png"], prompt=STYLE + ID % LOOK[h] + WHO + p + BG))
    SHEETS.append(dict(name=f"{h}_escada", aspect="16:9", ref=REF(h), prompt=STYLE + ID % LOOK[h] + (
        "The attached image shows this character from the side (or in three views): keep exactly the same clothes, colours, hair, headdress, skin, proportions and "
        "pixel style. Climbing a ladder, seen exactly FROM BEHIND (we see the back of the head, the back and the soles), sprite sheet, 1 row and 4 "
        "columns with wide empty gaps, same scale in every cell, whole body inside the cell. Do NOT draw the ladder. Hands closed as if "
        "gripping rungs. Smooth climbing loop: 1) left hand high, right knee raised; 2) hands passing each other at head height, legs almost together; "
        "3) right hand high, left knee raised; 4) passing again, legs almost together. ") + BG))
