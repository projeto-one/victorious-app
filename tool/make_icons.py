# Gera os ícones do app a partir de assets/images/logo_icon.png (o V do VICTORIOUS).
from PIL import Image
import os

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

# Versões da logo para o tema claro: o branco vira cinza-chumbo (#4A4E55),
# mantendo o azul, o degradê entre os dois e o contorno fino.
def darken_white(src, dst, chumbo=(0x4A, 0x4E, 0x55)):
    im = Image.open(src).convert("RGBA")
    px = im.load()
    W = (255, 255, 255)
    B = (87, 101, 254)  # azul da logo
    d = [B[i] - W[i] for i in range(3)]
    dd = sum(v * v for v in d)
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            p = (r, g, b)
            t = sum((p[i] - W[i]) * d[i] for i in range(3)) / dd
            t = min(1.0, max(0.0, t))
            out = []
            for i in range(3):
                resto = p[i] - (W[i] + t * d[i])
                v = chumbo[i] + t * (B[i] - chumbo[i]) + resto
                out.append(int(min(255, max(0, round(v)))))
            px[x, y] = (out[0], out[1], out[2], a)
    im.save(dst)

# Logos oficiais para fundo claro (enviadas pelo Igor): recortadas e reduzidas.
# Se não existirem, a versão clara é gerada a partir da logo do tema escuro.
for oficial, origem, destino in [
        ("assets/images/logo completa victorious ofc escuro.png", "assets/images/logo.png", "assets/images/logo_dark.png"),
        ("assets/images/logo simples victorious escuro.png", "assets/images/logo_icon.png", "assets/images/logo_icon_dark.png")]:
    if os.path.exists(oficial):
        im = Image.open(oficial).convert("RGBA")
        im = im.crop(im.getbbox())
        im.thumbnail((600, 600), Image.LANCZOS)
        im.save(destino)
    elif not os.path.exists(destino):
        darken_white(origem, destino)
print("Logos do tema claro geradas.")

# Ícone pequeno das notificações (Android): silhueta branca do V em fundo transparente.
# O Android não aceita o ícone colorido/adaptativo do app nesse lugar.
import os
res = "android/app/src/main/res"
if os.path.isdir(res):
    sil = mark.copy()
    alpha = sil.split()[3]
    white = Image.new("RGBA", sil.size, (255, 255, 255, 0))
    white.putalpha(alpha)
    for folder, size in [("mdpi", 24), ("hdpi", 36), ("xhdpi", 48), ("xxhdpi", 72), ("xxxhdpi", 96)]:
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        h = int(size * 0.84)
        w = max(1, int(white.width * h / white.height))
        m = white.resize((w, h), Image.LANCZOS)
        canvas.alpha_composite(m, ((size - w) // 2, (size - h) // 2))
        d = os.path.join(res, f"drawable-{folder}")
        os.makedirs(d, exist_ok=True)
        canvas.save(os.path.join(d, "ic_stat_victorious.png"))
    print("Ícone de notificação gerado.")
