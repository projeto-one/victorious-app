# Gera os ícones do app a partir de assets/images/logo_icon.png (o V do VICTORIOUS).
from PIL import Image

src = Image.open("assets/images/logo_icon.png").convert("RGBA")
bbox = src.split()[3].point(lambda v: 255 if v > 20 else 0).getbbox()
mark = src.crop(bbox)

def place(size, frac, bg):
    canvas = Image.new("RGBA", (size, size), bg)
    h = int(size * frac)
    w = int(mark.width * h / mark.height)
    m = mark.resize((w, h), Image.LANCZOS)
    canvas.alpha_composite(m, ((size - w) // 2, (size - h) // 2))
    return canvas

place(1024, 0.66, (10, 10, 26, 255)).convert("RGB").save("assets/icon/icon.png")
place(1024, 0.50, (0, 0, 0, 0)).save("assets/icon/icon_foreground.png")
print("Ícones gerados.")

# Versões da logo para o tema claro: as partes brancas viram azul-marinho escuro.
import colorsys
def darken_white(src, dst):
    im = Image.open(src).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            if s < 0.25 and l > 0.45:  # branco/cinza claro
                k = (l - 0.45) / 0.55
                px[x, y] = (int(20 + (1 - k) * 60), int(20 + (1 - k) * 60), int(43 + (1 - k) * 60), a)
    im.save(dst)

darken_white("assets/images/logo.png", "assets/images/logo_dark.png")
darken_white("assets/images/logo_icon.png", "assets/images/logo_icon_dark.png")
print("Logos do tema claro geradas.")
