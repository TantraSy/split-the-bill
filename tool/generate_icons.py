"""Membuat ikon aplikasi dan banner toko untuk Split the Bill.

Jalankan dari root proyek:
    python tool/generate_icons.py

Hasil:
    android/app/src/main/res/mipmap-*/ic_launcher.png   (ikon peluncur)
    store/icon_512.png                                  (ikon listing toko)
    store/banner_1024x500.png                           (feature graphic)
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android" / "app" / "src" / "main" / "res"
STORE = ROOT / "store"

TEAL = (15, 118, 110)
EMERALD = (16, 185, 129)
GOLD = (245, 158, 11)
GOLD_DARK = (180, 108, 6)


def gradient(size):
    """Gradien diagonal teal -> emerald."""
    w, h = size
    base = Image.new("RGB", (w, h), TEAL)
    top = Image.new("RGB", (w, h), EMERALD)
    mask = Image.new("L", (w, h))
    px = mask.load()
    for y in range(h):
        for x in range(w):
            px[x, y] = int(255 * ((x / w) * 0.55 + (y / h) * 0.45))
    base.paste(top, (0, 0), mask)
    return base


def receipt_mask(size):
    """Bentuk struk putih dengan tepi bawah bergerigi."""
    w, h = size
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)

    left, right = int(w * 0.30), int(w * 0.70)
    top, bottom = int(h * 0.20), int(h * 0.74)
    radius = int(w * 0.04)

    d.rounded_rectangle((left, top, right, bottom), radius=radius, fill=255)

    # Gerigi: potong segitiga dari tepi bawah agar terlihat seperti struk sobek.
    teeth = 5
    step = (right - left) / teeth
    tip = int(h * 0.045)
    for i in range(teeth):
        x0 = left + i * step
        d.polygon(
            [
                (x0, bottom + 2),
                (x0 + step / 2, bottom - tip),
                (x0 + step, bottom + 2),
            ],
            fill=0,
        )
    return mask


def draw_icon(canvas=1024):
    img = gradient((canvas, canvas)).convert("RGBA")

    white = Image.new("RGBA", (canvas, canvas), (255, 255, 255, 255))
    img.paste(white, (0, 0), receipt_mask((canvas, canvas)))

    d = ImageDraw.Draw(img)
    cx = canvas // 2

    # Baris teks samar pada struk, di kiri dan kanan garis bagi.
    line_h = max(3, int(canvas * 0.014))
    half = int(canvas * 0.165)
    inner = int(canvas * 0.045)
    for i in range(3):
        ly = int(canvas * (0.30 + i * 0.085))
        for x0, x1 in ((cx - half, cx - inner), (cx + inner, cx + half)):
            d.rounded_rectangle(
                (x0, ly, x1, ly + line_h),
                radius=line_h // 2,
                fill=(214, 232, 228, 255),
            )

    # Garis putus-putus sebagai penanda "dibagi".
    y = int(canvas * 0.27)
    end = int(canvas * 0.67)
    dash, gap, width = int(canvas * 0.050), int(canvas * 0.032), int(canvas * 0.014)
    while y < end:
        d.rounded_rectangle(
            (cx - width // 2, y, cx + width // 2, min(y + dash, end)),
            radius=width // 2,
            fill=TEAL + (255,),
        )
        y += dash + gap

    # Koin emas di tepi kanan struk.
    r = int(canvas * 0.105)
    coin = (int(canvas * 0.71), int(canvas * 0.60))
    d.ellipse(
        (coin[0] - r, coin[1] - r, coin[0] + r, coin[1] + r),
        fill=GOLD + (255,),
        outline=GOLD_DARK + (255,),
        width=max(2, int(canvas * 0.008)),
    )
    # Simbol rupiah sederhana pada koin.
    fs = int(r * 1.15)
    font = ImageFont.truetype(str(font_path("segoeuib.ttf")), fs)
    d.text((coin[0], coin[1]), "Rp", font=font, fill=(255, 255, 255, 255), anchor="mm")
    return img


def font_path(name):
    for base in (Path("C:/Windows/Fonts"), Path("/usr/share/fonts/truetype/dejavu")):
        p = base / name
        if p.exists():
            return p
    return Path(name)


def rounded(img, radius_ratio=0.22):
    """Sudut membulat ala ikon Android."""
    size = img.size
    mask = Image.new("L", size, 0)
    d = ImageDraw.Draw(mask)
    d.rounded_rectangle(
        (0, 0, size[0], size[1]), radius=int(size[0] * radius_ratio), fill=255
    )
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def draw_banner(icon):
    w, h = 1024, 500
    img = gradient((w, h)).convert("RGBA")
    d = ImageDraw.Draw(img)

    sz = 240
    small = rounded(icon.resize((sz, sz), Image.LANCZOS), 0.24)
    img.paste(small, (80, (h - sz) // 2), small)

    title_font = ImageFont.truetype(str(font_path("segoeuib.ttf")), 66)
    sub_font = ImageFont.truetype(str(font_path("segoeui.ttf")), 27)

    d.text((360, 168), "Split the Bill", font=title_font, fill=(255, 255, 255, 255))
    d.text(
        (363, 260),
        "Patungan adil, sampai rupiah terakhir.",
        font=sub_font,
        fill=(226, 255, 246, 255),
    )
    d.text(
        (363, 300),
        "Scan struk, bagi otomatis, tanpa selisih.",
        font=sub_font,
        fill=(198, 245, 232, 255),
    )
    return img


def main():
    icon = draw_icon()
    STORE.mkdir(parents=True, exist_ok=True)
    icon.save(STORE / "icon_1024.png")
    icon.resize((512, 512), Image.LANCZOS).save(STORE / "icon_512.png")

    sizes = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    for density, px in sizes.items():
        folder = RES / f"mipmap-{density}"
        folder.mkdir(parents=True, exist_ok=True)
        icon.resize((px, px), Image.LANCZOS).save(folder / "ic_launcher.png")

    draw_banner(icon).convert("RGB").save(STORE / "banner_1024x500.png", quality=95)
    print("Ikon dan banner dibuat:")
    print(" -", STORE / "icon_512.png")
    print(" -", STORE / "banner_1024x500.png")
    print(" - mipmap:", ", ".join(sizes))


if __name__ == "__main__":
    main()
