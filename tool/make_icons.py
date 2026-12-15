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
