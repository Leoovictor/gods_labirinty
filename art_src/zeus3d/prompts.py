"""Vistas do Zeus para o modelo 3D da fase das raízes (ChatGPT pelo Codex CLI). Depois: make_voxel.py monta o modelo em cubinhos."""
SHEETS = [dict(name="vistas", aspect="16:9", ref="../../assets/zeus_pf_idle_01.png", refs=["../../assets/zeus_pf_backidle_01.png"], prompt=(
    "Original pixel art character TURNAROUND MODEL SHEET used to build a 3D voxel model. Crisp hard-edged square pixels on a strict grid, "
    "flat blocky colours with 3 to 4 tones, soft even lighting, no outline glow, no blur, no gradients, no text, no letters, no guide lines. "
    "The attached images are the hero, an old bearded god, seen from the side and from behind: keep the same clothes, colours, white hair and "
    "beard, golden laurel wreath, belt, bracelets, sandals and the same short stocky heroic proportions. "
    "THREE orthographic views of the same character, side by side in one row, with wide empty gaps, exactly the same height, same scale "
    "and same foot line, standing straight in a perfect T-POSE: arms stretched straight out HORIZONTALLY at shoulder height, closed empty fists, legs straight "
    "and slightly apart with a clear gap between them, looking straight ahead. "
    "View 1 (left): exact FRONT view, symmetrical. View 2 (middle): exact RIGHT SIDE profile, the character faces RIGHT, the arm points at the viewer "
    "so only the round fist and shoulder are seen over the chest, legs exactly overlapping. View 3 (right): exact BACK view, symmetrical, long "
    "white hair falling on the back. "
    "Pure flat magenta background (#FF00FF), no shadows, no ground, no magenta or pink fringe."))]
