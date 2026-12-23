"""Referência em alta resolução e descrição de cada herói, para o ChatGPT não trocar a cara de ninguém.
Rodar este arquivo recorta refs_herois/<heroi>.png (parado e correndo) das folhas originais."""
import os
HERE = os.path.dirname(os.path.abspath(__file__))
SHEET = dict(curupira='brasil/curupira_platform_sheet', iara='brasil/iara_platform_sheet', jaci='brasil/jaci_platform_sheet', tupa='brasil/tupa_platform_sheet',
             xango='sprites/xango_moves_sheet', ogum='sprites/ogum_moves_sheet', iansa='sprites/iansa_platform_sheet', oxala='sprites/oxala_platform_sheet')
WHO = dict(
    zeus="an old muscular god, long white hair and beard, golden laurel wreath, white toga over one shoulder, brown belt with gold buckle, sandals",
    curupira="a short forest boy with spiky fiery red hair, pointed ears, tan skin, outfit of dark teal leaves on shoulders and waist, bare feet",
    iara="a WOMAN, brown skin, very long wavy dark navy-blue hair adorned with small seashells, gold earring, teal-green dress with scale patterns and gold belt, teal leg wraps",
    jaci="a WOMAN, brown skin, long black hair, headdress of white and lilac feathers with a small silver crescent, white bead top and short white skirt with red trim, white anklets",
    tupa="a strong man, brown skin with dark tribal body paint, long black hair, big headdress of blue, white and yellow feathers, straw skirt with a blue belt, white bead anklets",
    xango="a strong dark-skinned man with a short black beard, tall round RED AND WHITE beaded crown, long white bead necklaces, white and RED patterned robe over one shoulder, gold bracelets",
    ogum="a young dark-skinned warrior with short curly brown hair, grey iron shoulder armour, navy blue tunic with yellow-gold skirt trim, blue bead necklace, iron shin guards",
    iansa="a dark-skinned WOMAN with long dark brown dreadlocks tied with gold rings, golden crown with red gems, red top and long red skirt, orange cloth, gold bracelets",
    oxala="an OLD dark-skinned man with a white beard, tall white beaded crown, long flowing white robe, white bead necklaces")
REF = lambda h: '../zeus3d/vistas.png' if h == 'zeus' else f'../refs_herois/{h}.png'
if __name__ == '__main__':
    from PIL import Image
    os.makedirs(os.path.join(HERE, 'refs_herois'), exist_ok=True)
    for h, f in SHEET.items():
        im = Image.open(os.path.join(HERE, f + '.png')).convert('RGB'); c = im.width // 4
        o = Image.new('RGB', (c * 2, c)); o.paste(im.crop((0, 0, c, c)), (0, 0)); o.paste(im.crop((c * (3 if h == 'ogum' else 2), 0, c * (4 if h == 'ogum' else 3), c)), (c, 0)); o.resize((c * 4, c * 2), 0).save(os.path.join(HERE, 'refs_herois', h + '.png'))
