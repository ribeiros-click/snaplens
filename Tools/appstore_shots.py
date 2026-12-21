import sys, os
# Prints da Mac App Store (2880x1800). Uso: build com -DAPPSTORE, SnapLens --render-shots <pasta> pt-BR,
# depois: python3 Tools/appstore_shots.py <pasta> appstore/prints
from PIL import Image, ImageFilter, ImageEnhance
src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
W, H = 2880, 1800
bg = Image.open(f"{src}/desktop.png").convert("RGB").resize((W, H), Image.LANCZOS)
bg = bg.filter(ImageFilter.GaussianBlur(18))
bg = ImageEnhance.Brightness(bg).enhance(0.8)
def place(name, maxw=2300, maxh=1500):
    im = Image.open(f"{src}/{name}.png").convert("RGBA")
    s = min(maxw / im.width, maxh / im.height, 2.2)
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    # Janelas com vibrancy saem translúcidas no render: dá um fundo opaco de janela do macOS.
    solid = Image.new("RGBA", im.size, (238, 238, 238, 255))
    if name.startswith("menu-rapido"):
        solid.putalpha(im.split()[3].point(lambda a: 255 if a > 8 else 0))
    else:
        from PIL import ImageDraw
        m = Image.new("L", im.size, 0)
        ImageDraw.Draw(m).rounded_rectangle([0, 0, im.width - 1, im.height - 1], radius=28, fill=255)
        solid.putalpha(m)
        im.putalpha(Image.composite(im.split()[3], Image.new("L", im.size, 0), m))
    im = Image.alpha_composite(solid, im)
    canvas = bg.copy().convert("RGBA")
    x, y = (W - im.width) // 2, (H - im.height) // 2
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    mask = im.split()[3].point(lambda a: int(a * 0.45))
    sh.paste((0, 0, 0, 255), (x, y + 24), mask)
    sh = sh.filter(ImageFilter.GaussianBlur(40))
    canvas = Image.alpha_composite(canvas, sh)
    canvas.alpha_composite(im, (x, y))
    return canvas.convert("RGB")
order = ["overlay", "menu-rapido-grid", "biblioteca", "qrcode"]
for i, n in enumerate(order, 1):
    img = Image.open(f"{src}/overlay.png").convert("RGB") if n == "overlay" else place(n)
    assert img.size == (W, H)
    img.save(f"{out}/{i:02d}-{n}.png")
    print(f"{out}/{i:02d}-{n}.png")
