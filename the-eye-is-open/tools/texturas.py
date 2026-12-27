#!/usr/bin/env python3
"""Descarga texturas CC0 (Poly Haven y ambientCG) y las convierte en grabados a tinta para el almanaque.

    python3 tools/texturas.py [carpeta_de_descargas] [Nombre…]    necesita: pip install numpy scipy pillow opencv-python-headless

De cada foto se queda con lo bueno (veta, grietas, relieve) y se quita la luz y el color: el color lo pone la pieza
en el juego, y por eso la noche puede seguir entintándolo. Salen dos imágenes por material, que encajan consigo mismas:
assets/textures/Nombre.jpg (tinta) y Nombre_n.jpg (relieve, formato OpenGL, el de Roblox).
"""
import json, os, sys, urllib.request, zipfile
from concurrent.futures import ThreadPoolExecutor
import cv2, numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "textures")
SIZE = 512
INK, PAPER = np.array([0x2A, 0x20, 0x1B]) / 255, np.array([0xFF, 0xFC, 0xF4]) / 255

# nombre: (web, archivo, líneas, manchas, relieve, color que conserva)
#   líneas: cuánta tinta en grietas y vetas. manchas: cuánto se notan los tonos grandes.
SOURCES = {
    "Planks":   ("ph", "weathered_planks", 1.0, 0.9, 1.0, 0),
    "Wood":     ("ph", "rough_wood", 1.0, 0.8, 0.9, 0),
    "Bark":     ("ph", "tree_bark_03", 1.0, 0.9, 1.0, 0),
    "Earth":    ("ph", "mud_cracked_dry_03", 1.0, 0.7, 1.0, 0),
    "Gravel":   ("ph", "dry_ground_01", 0.9, 0.7, 0.9, 0),
    "Stone":    ("ph", "rock_wall_08", 1.0, 0.9, 1.1, 0),
    "Rock":     ("ph", "rock_face", 1.0, 0.9, 1.1, 0),
    "Brick":    ("ph", "brick_wall_10", 1.0, 0.9, 1.0, 0),
    "Shingles": ("ph", "roof_slates_02", 1.0, 0.9, 1.1, 0),
    "Iron":     ("acg", "Metal046B", 0.6, 1.0, 0.7, 0),
    "Tin":      ("ph", "corrugated_iron", 0.8, 0.8, 1.0, 0),
    "Rust":     ("ph", "rusty_metal_02", 0.8, 0.9, 0.8, 0.75),
    "Burlap":   ("ph", "hessian_230", 1.0, 0.7, 1.0, 0),
    "Straw":    ("acg", "ThatchedRoof002A", 1.0, 0.9, 1.0, 0),
    "Plaster":  ("ph", "peeling_painted_wall", 1.0, 0.9, 1.0, 0),
    "Paint":    ("acg", "PaintedMetal004", 0.7, 0.9, 0.7, 0),
    "Paper":    ("acg", "Paper005", 0.6, 0.6, 0.8, 0),
    "Rope":     ("acg", "Rope001", 1.0, 0.9, 1.0, 0),
}


STAMPED = ["Leaves", "Grass", "Fur"]


def fetch(url, path):
    if not os.path.exists(path):
        request = urllib.request.Request(url, headers={"User-Agent": "texture-tools/1.0"})
        with urllib.request.urlopen(request, timeout=120) as r:
            data = r.read()
        with open(path, "wb") as f:
            f.write(data)
    return path


def maps(site, asset, cache):
    """Devuelve (color, relieve) como imágenes RGB de 0 a 1."""
    if site == "ph":
        with open(fetch("https://api.polyhaven.com/files/" + asset, os.path.join(cache, asset + ".json"))) as f:
            files = json.load(f)
        pick = lambda *names: next(files[n]["1k"]["jpg"]["url"] for n in names if n in files)
        raw = [open(fetch(url, os.path.join(cache, os.path.basename(url))), "rb").read()
               for url in (pick("Diffuse", "diffuse"), pick("nor_gl"))]
    else:
        name = asset + "_1K-JPG"
        with zipfile.ZipFile(fetch("https://ambientcg.com/get?file=%s.zip" % name, os.path.join(cache, name + ".zip"))) as z:
            raw = [z.read(name + "_" + kind + ".jpg") for kind in ("Color", "NormalGL")]
    return [cv2.cvtColor(cv2.imdecode(np.frombuffer(b, np.uint8), cv2.IMREAD_COLOR), cv2.COLOR_BGR2RGB).astype(np.float32) / 255
            for b in raw]


def blur(image, sigma):
    return cv2.GaussianBlur(cv2.copyMakeBorder(image, *[int(sigma * 3) + 1] * 4, cv2.BORDER_WRAP), (0, 0), sigma)[
        int(sigma * 3) + 1:-int(sigma * 3) - 1, int(sigma * 3) + 1:-int(sigma * 3) - 1]


def wrapped(function, image, pad=24):
    done = function(cv2.copyMakeBorder(image, pad, pad, pad, pad, cv2.BORDER_WRAP))
    return done[pad:-pad, pad:-pad]


def spread(x, low, high):
    a, b = np.percentile(x, [low, high])
    return np.clip((x - a) / max(b - a, 1e-4), 0, 1)


def engrave(color, normal, lines, stains, keep):
    color = cv2.resize(color, (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    light = color @ np.array([0.3, 0.59, 0.11], np.float32)
    # Fuera la luz de la foto y las manchas gigantes, que delatarían la repetición.
    flat = light / np.maximum(blur(light, 90), 0.02)
    # Pincel: borra el grano fino y deja formas con borde limpio.
    byte = (spread(flat, 1, 99) * 255).astype(np.uint8)
    brush = wrapped(lambda i: cv2.bilateralFilter(cv2.medianBlur(i, 5), 9, 42, 6), byte).astype(np.float32) / 255
    # Cuatro tintas, con el escalón un poco ablandado para que no parpadee de lejos.
    steps = brush * 4
    tone = (np.floor(steps) + np.clip((steps - np.floor(steps) - 0.5) * 4 + 0.5, 0, 1)) / 4
    # Línea de grabado: donde la foto se hunde (grietas) y donde el relieve cambia de golpe.
    crack = np.clip(blur(flat, 5) - blur(flat, 1.0), 0, None)
    n = cv2.resize(normal, (SIZE, SIZE), interpolation=cv2.INTER_AREA) * 2 - 1
    dx, dy = np.roll(n[..., 0], -1, 1) - np.roll(n[..., 0], 1, 1), np.roll(n[..., 1], -1, 0) - np.roll(n[..., 1], 1, 0)
    valley = np.clip(-(blur(dx - dy, 1.0)), 0, None)
    line = np.clip(spread(crack, 72, 98.5) + spread(valley, 82, 99) * 0.7, 0, 1)
    line = np.clip((line - 0.25) * 1.9, 0, 1)
    ink = 1 - (1 - (1 - tone) * 0.34 * stains) * (1 - line * 0.78 * lines)
    # Claro de media: así la pieza conserva su color y la noche su dibujo.
    ink *= min(1.0, 0.2 / max(ink.mean(), 1e-3))
    out = PAPER * (1 - ink[..., None]) + INK * ink[..., None]
    if keep:
        hue = color / np.maximum(color.max(2, keepdims=True), 0.05)
        amount = np.clip((color[..., :1] - color[..., 2:]) * 2.2, 0, 1) * keep
        out = out * (1 - amount) + out * hue * amount
    return out


def relief(normal, strength):
    n = cv2.resize(normal, (SIZE, SIZE), interpolation=cv2.INTER_AREA) * 2 - 1
    n[..., 0:2] = blur(n[..., 0:2], 1.1) * strength
    n[..., 0:2] -= n[..., 0:2].mean((0, 1))
    n[..., 2] = np.sqrt(np.clip(1 - (n[..., :2] ** 2).sum(2), 0.04, 1))
    return n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5


# ---------------------------------------------------------------- Estampadas: hojas, hierba y pelo
# Una foto de césped, entintada, es ruido. Estas se componen sellando muchas formas, como haría un grabador.
def leaves(cache):
    """Hojas de arce y de haya escaneadas (LeafSet010 y LeafSet009), recortadas una a una: (tinta, silueta)."""
    found = []
    for asset in ("LeafSet010", "LeafSet009"):
        name = asset + "_1K-JPG"
        with zipfile.ZipFile(fetch("https://ambientcg.com/get?file=%s.zip" % name, os.path.join(cache, name + ".zip"))) as z:
            color = cv2.imdecode(np.frombuffer(z.read(name + "_Color.jpg"), np.uint8), cv2.IMREAD_GRAYSCALE)
            mask = cv2.imdecode(np.frombuffer(z.read(name + "_Opacity.jpg"), np.uint8), cv2.IMREAD_GRAYSCALE)
        count, _, box, _ = cv2.connectedComponentsWithStats((mask > 127).astype(np.uint8))
        for i in range(1, count):
            x, y, w, h, area = box[i]
            if area < 4000:
                continue
            side = max(w, h) + 12
            tile, shape = np.zeros((side, side), np.float32), np.zeros((side, side), np.float32)
            oy, ox = (side - h) // 2, (side - w) // 2
            shape[oy:oy + h, ox:ox + w] = mask[y:y + h, x:x + w] / 255
            tile[oy:oy + h, ox:ox + w] = color[y:y + h, x:x + w] / 255
            inside = shape > 0.5
            tile[~inside] = tile[inside].mean()
            detail = cv2.GaussianBlur(tile, (0, 0), 5) - cv2.GaussianBlur(tile, (0, 0), 1.2)
            vein = np.clip((np.abs(detail) - 0.012) * 26, 0, 1) * (cv2.erode(shape, np.ones((9, 9))) > 0.5)
            found.append((vein, shape))
    return found


def stamped(name, cache):
    dice = np.random.default_rng(5)
    big = SIZE * 2
    ink, height = np.full((big, big), 0.45 if name == "Leaves" else 0.12, np.float32), np.zeros((big, big), np.float32)

    def stamp(line, shape, cx, cy, tone, level):
        h, w = shape.shape
        ys, xs = (np.arange(h) + int(cy)) % big, (np.arange(w) + int(cx)) % big
        at = np.ix_(ys, xs)
        body = np.maximum(tone, line)
        ink[at] = ink[at] * (1 - shape) + body * shape
        height[at] = height[at] * (1 - shape) + level * shape

    if name == "Leaves":
        shapes = leaves(cache)
        for i in range(190):
            vein, shape = shapes[dice.integers(len(shapes))]
            side = int(dice.uniform(200, 310))
            turn = cv2.getRotationMatrix2D((side / 2, side / 2), dice.uniform(0, 360), 1)
            v, m = (cv2.warpAffine(cv2.resize(a, (side, side), interpolation=cv2.INTER_AREA), turn, (side, side)) for a in (vein, shape))
            m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((11, 11)))  # sin los agujeritos del escaneo
            edge = np.clip(m - cv2.erode(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9))), 0, 1)
            level = 0.3 + 0.7 * i / 190
            stamp(np.maximum(edge * 0.95, v * 0.55), m, dice.uniform(0, big), dice.uniform(0, big), 0.3 * (1 - level), level)
    else:
        # Hierba: matas en abanico. Pelo: mechones cortos, casi todos hacia abajo.
        grass = name == "Grass"
        for i in range(520 if grass else 2600):
            side = 110 if grass else 76
            canvas = np.zeros((side, side), np.uint8)
            blades = dice.integers(3, 6) if grass else 1
            lean = dice.uniform(-10, 10)
            for b in range(blades):
                length = dice.uniform(34, 74) if grass else dice.uniform(30, 58)
                angle = np.radians((lean + (b - (blades - 1) / 2) * 24 if grass else dice.normal(180, 24)))
                bend = np.radians(dice.uniform(-26, 26))
                base = np.array([side / 2, side - 14 if grass else 14], np.float32)
                points = [base + np.array([np.sin(angle + bend * t), -np.cos(angle + bend * t)]) * length * t for t in np.linspace(0, 1, 9)]
                for k in range(8):
                    cv2.line(canvas, *[tuple(int(v * 16) for v in q) for q in points[k:k + 2]], 255,
                             max(1, int((5 if grass else 4) * (1 - k / 9))), cv2.LINE_AA, 4)
            m = canvas.astype(np.float32) / 255
            stamp(m * dice.uniform(0.45, 0.95), m, dice.uniform(0, big), dice.uniform(0, big), 0, 0.6)
    ink = cv2.resize(ink, (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    ink *= 0.24 / ink.mean() if name == "Leaves" else 0.16 / ink.mean()
    height = blur(cv2.resize(height, (SIZE, SIZE), interpolation=cv2.INTER_AREA), 1.2)
    dx, dy = np.roll(height, 1, 1) - np.roll(height, -1, 1), np.roll(height, -1, 0) - np.roll(height, 1, 0)
    normal = np.dstack([dx * 1.6, dy * 1.6, np.ones_like(dx)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    ink = np.clip(ink, 0, 0.85)[..., None]
    return PAPER * (1 - ink) + INK * ink, normal * 0.5 + 0.5


def save(name, image, quality):
    rgb = (np.clip(image, 0, 1) * 255 + 0.5).astype(np.uint8)
    cv2.imwrite(os.path.join(OUT, name + ".jpg"), cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR),
                [cv2.IMWRITE_JPEG_QUALITY, quality, cv2.IMWRITE_JPEG_SAMPLING_FACTOR, cv2.IMWRITE_JPEG_SAMPLING_FACTOR_444])


def make(name, cache):
    if name in STAMPED:
        color, normal = stamped(name, cache)
        save(name, color, 90)
        save(name + "_n", normal, 93)
        return "%-9s estampada" % name
    site, asset, lines, stains, strength, keep = SOURCES[name]
    color, normal = maps(site, asset, cache)
    ink = engrave(color, normal, lines, stains, keep)
    save(name, ink, 90)
    save(name + "_n", relief(normal, strength), 93)
    return "%-9s %-3s %-24s tono medio %.2f" % (name, site, asset, ink.mean())


def main():
    cache = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, ".descargas")
    os.makedirs(cache, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    with ThreadPoolExecutor(6) as pool:
        for text in pool.map(lambda n: make(n, cache), sys.argv[2:] or [*SOURCES, *STAMPED]):
            print(text)


if __name__ == "__main__":
    main()
