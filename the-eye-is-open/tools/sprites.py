#!/usr/bin/env python3
"""Dibuja las hojas de fotogramas de las partículas, con el mismo trazo de tinta que el almanaque.

    python3 tools/sprites.py [carpeta_de_descargas] [Nombre…]    necesita lo mismo que texturas.py

Parte de recursos CC0: el Particle Pack de Kenney (humo, llama, destello) y las hojas escaneadas de ambientCG.
Lo demás (tinta, papel, plumas, onda, viento) se dibuja aquí. Salen en assets/textures/Fx_*.png, 1024×1024 con
transparencia. Relleno claro y contorno oscuro: el color lo pone la partícula en el juego.
"""
import io, os, sys, zipfile
from concurrent.futures import ProcessPoolExecutor
import cv2, numpy as np
from texturas import INK, OUT, ROOT, fetch, leaves

KENNEY = "https://opengameart.org/sites/default/files/kenney_particlePack.zip"
BIG = 512  # se dibuja a 512 por fotograma y se reduce


def kenney(cache, name):
    with zipfile.ZipFile(fetch(KENNEY, os.path.join(cache, "kenney_particlePack.zip"))) as z:
        path = next(n for n in z.namelist() if n.endswith("/" + name + ".png") and "Rotated" not in n)
        image = cv2.imdecode(np.frombuffer(z.read(path), np.uint8), cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    light = image[..., :3].mean(2) * (image[..., 3] if image.shape[2] == 4 else 1)
    return cv2.resize(light, (BIG, BIG), interpolation=cv2.INTER_AREA)


def noise(seed, *octaves):
    dice = np.random.default_rng(seed)
    total = np.zeros((BIG, BIG), np.float32)
    for cells, weight in octaves:
        grid = dice.random((cells + 3, cells + 3)).astype(np.float32)
        total += weight * cv2.resize(grid, (BIG, BIG), interpolation=cv2.INTER_CUBIC)
    return total / sum(w for _, w in octaves)


def rising(seed):
    """Ruido que encaja consigo mismo de arriba abajo, para que una llama suba sin saltos."""
    tile, pad = noise(seed, (6, 1), (12, 0.6)), 160
    tall = cv2.resize(tile, (BIG, BIG + pad), interpolation=cv2.INTER_CUBIC)
    fade = np.linspace(0, 1, pad, dtype=np.float32)[:, None]
    tall[:pad] = tall[:pad] * fade + tall[BIG:] * (1 - fade)
    return tall[:BIG]


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def inked(field, level, width=11, shade=0.0, tone=None):
    """De un campo suave a dibujo: silueta en `level`, contorno de grosor irregular y sombreado a rayas."""
    solid = (field > level).astype(np.uint8)
    inside = cv2.distanceTransform(cv2.copyMakeBorder(solid, 1, 1, 1, 1, cv2.BORDER_CONSTANT), cv2.DIST_L2, 5)[1:-1, 1:-1]
    wobble = width * (0.6 + 0.8 * noise(9, (14, 1)))
    alpha = np.clip(inside / 2.5, 0, 1)
    fill = smooth(inside, wobble - 1.5, wobble + 1.5)
    if shade > 0:
        # Rayado de grabador en el lado de la sombra
        y, x = np.mgrid[0:BIG, 0:BIG].astype(np.float32)
        moved = cv2.warpAffine(field, np.float32([[1, 0, -BIG * 0.09], [0, 1, -BIG * 0.1]]), (BIG, BIG))
        dark = smooth(level + 0.05 - moved, -0.04, 0.1)
        rays = 0.5 + 0.5 * np.sin((x + y) * 0.34 + noise(4, (6, 1)) * 6)
        fill *= 1 - shade * dark * (rays < 0.42 * dark + 0.1)
    if tone is not None:
        fill = fill * tone
    return fill, alpha


def sheet(name, frames, grid):
    side = 1024 // grid
    color, alpha = np.zeros((1024, 1024, 3), np.float32), np.zeros((1024, 1024), np.float32)
    for i, frame in enumerate(frames):
        rgb, a = frame if frame[0].ndim == 3 else (INK * (1 - frame[0][..., None]) + frame[0][..., None], frame[1])
        y, x = i // grid * side, i % grid * side
        # Un margen, para que un fotograma no asome en el de al lado
        inner = side - 6
        small = cv2.resize(rgb * a[..., None], (inner, inner), interpolation=cv2.INTER_AREA)
        cover = cv2.resize(a, (inner, inner), interpolation=cv2.INTER_AREA)
        color[y + 3:y + 3 + inner, x + 3:x + 3 + inner] = small / np.maximum(cover, 1e-3)[..., None]
        alpha[y + 3:y + 3 + inner, x + 3:x + 3 + inner] = cover
    out = np.dstack([color[..., ::-1], alpha])
    cv2.imwrite(os.path.join(OUT, "Fx_" + name + ".png"), (np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])


Y, X = np.mgrid[0:BIG, 0:BIG].astype(np.float32) / BIG - 0.5
R = np.hypot(X, Y)


def smoke(cache):
    """Una nube de lóbulos: cada uno crece, se separa y se vacía a su ritmo hasta quedar en volutas."""
    dice = np.random.default_rng(14)
    lobes = [(j / 9 * 6.283 + dice.uniform(-0.25, 0.25), dice.uniform(0.14, 0.2), dice.uniform(0.1, 0.15), dice.uniform(0, 0.3)) for j in range(9)]
    lobes += [(dice.uniform(0, 6.28), dice.uniform(0, 0.07), 0.15, 0.25) for _ in range(3)]
    grain = cv2.GaussianBlur(kenney(cache, "smoke_07"), (0, 0), 6)
    grain = grain / grain.max() * 0.2 + noise(12, (9, 1), (18, 0.4)) * 0.2 - 0.2
    for i in range(16):
        t = i / 15
        out = 0.55 + 0.45 * (1 - (1 - t) ** 2)
        color, alpha = np.ones((BIG, BIG), np.float32), np.zeros((BIG, BIG), np.float32)
        for a, reach, size, late in lobes:
            age = np.clip((t - 0.3 - late) / 0.55, 0, 1)
            x, y = np.cos(a) * reach * out * (1 + 0.4 * t), np.sin(a) * reach * out * (1 + 0.4 * t) - 0.05 * t
            r = size * out * (1 - 0.35 * age)
            d = np.hypot(X - x, Y - y) / r
            # Se vacía desde el lado de la sombra: queda una luna, luego nada
            hole = np.hypot(X - x - r * 0.5, Y - y - r * 0.45) / (r * 1.45 * max(age, 1e-3))
            field = np.minimum(1.4 - d, (hole - 1) * 0.8 + 0.4) + grain
            fill, cover = inked(field, 0.4, 7 - 3 * t, 0.65)
            color = color * (1 - cover) + fill * cover
            alpha = np.maximum(alpha, cover)
        yield color, alpha


def ink(cache):
    """Un borrón de tinta: cuerpo irregular, lenguas de distinto largo y gotas que siguen de largo y se escurren."""
    dice = np.random.default_rng(33)
    angle = np.arctan2(Y, X)
    # Contorno del cuerpo: unas pocas ondas de fase y peso al azar, nunca regulares como pétalos
    waves = [(k, dice.uniform(0, 6.28), dice.uniform(0.3, 1) / k ** 0.8) for k in (1, 2, 3, 5, 7)]
    rim = sum(w * np.sin(angle * k + turn) for k, turn, w in waves)
    tongues = [(dice.uniform(0, 6.28), dice.uniform(0.2, 1) ** 1.6, dice.uniform(0.02, 0.05)) for _ in range(11)]
    drops = [(a + dice.normal(0, 0.12), min(1.0, far + dice.uniform(0.12, 0.4)), dice.uniform(0.3, 1)) for a, far, _ in tongues for _ in range(2)]
    drops += [(dice.uniform(0, 6.28), dice.uniform(0.5, 1), dice.uniform(0.2, 0.6)) for _ in range(9)]
    for i in range(16):
        t = i / 15
        out, dry = 1 - (1 - t) ** 3, smooth(np.array(t), 0.45, 1.0)
        core = 0.15 * (0.6 + 0.6 * out) * (1 - 0.92 * dry)
        body = core * (1 + 0.24 * rim)
        field = np.clip(1.4 - R / np.maximum(body, 1e-3), -1, 1)
        for a, far, thick in tongues:
            reach, wide = 0.14 + 0.24 * far * out, thick * (1 - 0.9 * dry)
            u, v = X * np.cos(a) + Y * np.sin(a), -X * np.sin(a) + Y * np.cos(a)
            along = np.clip(u / reach, 0, 1)
            # Fina a medio camino y con una gota en la punta
            girth = wide * (1.25 - 1.1 * along + 0.75 * along ** 6)
            d = np.hypot(np.maximum(u - reach, 0) + np.maximum(-u, 0), v)
            field = np.maximum(field, 1.4 - d / np.maximum(girth, 1e-3))
        for a, far, size in drops:
            d = far * 0.43 * out
            px, py = np.cos(a) * d, np.sin(a) * d + 0.07 * t * t
            r = 0.026 * size * (1 - 0.8 * dry)
            u, v = (X - px) * np.cos(a) + (Y - py) * np.sin(a), -(X - px) * np.sin(a) + (Y - py) * np.cos(a)
            field = np.maximum(field, 1.4 - np.hypot(u / (1 + 1.8 * (1 - t)), v) / r)
        field = cv2.GaussianBlur(np.clip(field, -1, 1), (0, 0), 3)
        shine = np.exp(-(((X + core * 0.3) / 0.6) ** 2 + (Y + core * 0.45) ** 2) / (core * 0.16 + 1e-3) ** 2)
        fill, alpha = inked(field, 0.4, 5)
        # Tinta maciza: el dibujo es el cuerpo, con un solo brillo.
        yield np.clip(0.72 + 0.28 * fill + shine * 0.3, 0, 1) * np.where(fill > 0.5, 1, 0.8), alpha


def turning(tiles):
    """Ocho objetos planos dando media vuelta cada uno: al quedar de canto se cambia por el siguiente."""
    for k, (rgb, alpha) in enumerate(tiles):
        for f in range(8):
            wide = max(0.06, np.sin((f + 0.5) / 8 * np.pi))
            lean = (f - 3.5) * 3
            m = cv2.getRotationMatrix2D((BIG / 2, BIG / 2), lean, 1) @ np.float32([[wide, 0, BIG / 2 * (1 - wide)], [0, 1, 0], [0, 0, 1]])
            shade = 1 if f < 4 else 0.86
            yield cv2.warpAffine(rgb, m, (BIG, BIG), borderMode=cv2.BORDER_REPLICATE) * shade, cv2.warpAffine(alpha, m, (BIG, BIG))


def framed(line, shape):
    """Centra una silueta en el fotograma y le pone contorno."""
    m = np.zeros((BIG, BIG), np.float32)
    l = np.zeros((BIG, BIG), np.float32)
    k = BIG * 0.86 / max(shape.shape)
    a, b = (cv2.resize(v, None, fx=k, fy=k, interpolation=cv2.INTER_AREA) for v in (shape, line))
    y, x = (BIG - a.shape[0]) // 2, (BIG - a.shape[1]) // 2
    m[y:y + a.shape[0], x:x + a.shape[1]], l[y:y + a.shape[0], x:x + a.shape[1]] = a, b
    fill, alpha = inked(cv2.GaussianBlur(m, (0, 0), 2), 0.5, 15)
    return fill * (1 - np.clip(l * 1.3, 0, 0.75)), alpha


def rgb(fill, alpha):
    return INK * (1 - fill[..., None]) + fill[..., None], alpha


def leaf(cache):
    found = leaves(cache)
    picks = [found[i % len(found)] for i in (0, 4, 1, 6, 2, 8, 3, 9)]
    yield from turning([rgb(*framed(*p)) for p in picks])


def scrap(cache):
    dice = np.random.default_rng(8)
    tiles = []
    for k in range(8):
        corners = [(np.cos(a) * r, np.sin(a) * r) for a, r in
                   ((j / 7 * 6.283 + dice.uniform(-0.25, 0.25), dice.uniform(0.24, 0.45)) for j in range(7))]
        mask = np.zeros((BIG, BIG), np.uint8)
        cv2.fillPoly(mask, [np.int32([((x + 0.5) * BIG, (y + 0.5) * BIG) for x, y in corners])], 255)
        field = cv2.GaussianBlur(mask.astype(np.float32) / 255, (0, 0), 5) + (noise(30 + k, (40, 1), (80, 0.6)) - 0.5) * 0.5
        fill, alpha = inked(field, 0.5, 9)
        page, safe = rgb(fill, alpha), cv2.erode(alpha, np.ones((45, 45)))
        if k == 5:
            # Uno de cada ocho lleva el Ojo, a cera roja
            draw = np.zeros((BIG, BIG), np.uint8)
            for turn in range(3):
                cv2.ellipse(draw, (256 + turn * 3, 256), (112 - turn * 5, 56 + turn * 4), turn * 3, 0, 360, 255, 9, cv2.LINE_AA)
            cv2.circle(draw, (256, 256), 30, 255, -1, cv2.LINE_AA)
            wax = draw.astype(np.float32)[..., None] / 255 * (0.7 + 0.3 * noise(2, (90, 1)))[..., None]
            page = page[0] * (1 - wax) + np.array([0.9, 0.14, 0.12]) * wax, alpha
        else:
            tilt = dice.uniform(-0.3, 0.3)
            v = (Y + X * tilt) * BIG
            words = noise(50 + k, (26, 1))
            text = ((v % 34) < 12) & (cv2.resize(words[::34], (BIG, BIG), interpolation=cv2.INTER_NEAREST) > 0.42)
            page = page[0] * (1 - 0.62 * (text * safe)[..., None]), alpha
        tiles.append(page)
    yield from turning(tiles)


def feather(cache):
    tiles = []
    for k in range(8):
        dice = np.random.default_rng(60 + k)
        bend, wide = dice.uniform(-0.16, 0.16), dice.uniform(0.09, 0.14)
        s = (Y + 0.44) / 0.88
        spine = X - bend * np.sin(np.clip(s, 0, 1) * np.pi)
        half = wide * np.clip(np.sin(np.clip(s * 1.12, 0, 1) * np.pi), 0, 1) ** 0.6
        slant = Y * 26 - np.abs(spine) * 34
        nick = (np.sin(slant * 1.7 + k) > 0.93 - 0.12 * dice.random()) * 0.06
        body = ((np.abs(spine) < half - nick) & (s > 0) & (s < 0.9)).astype(np.float32)
        quill = ((np.abs(spine) < 0.009) & (s > 0) & (s < 1)).astype(np.float32)
        fill, alpha = inked(cv2.GaussianBlur(np.maximum(body, quill), (0, 0), 2), 0.5, 8)
        barbs = (np.sin(slant * 3.2) > 0.55) & (np.abs(spine) > 0.012)
        tiles.append(rgb(fill * (1 - 0.45 * barbs) * (1 - 0.7 * quill), alpha))
    yield from turning(tiles)


def spark(cache):
    star = kenney(cache, "star_08")
    for i in range(16):
        t = i / 15
        size = np.sin(np.pi * min(1, 0.12 + t * 0.88)) ** 0.7 * 0.98 + 0.04
        m = cv2.getRotationMatrix2D((BIG / 2, BIG / 2), t * 50, size)
        body = cv2.warpAffine(star, m, (BIG, BIG))
        a = np.arctan2(Y, X) + np.radians(t * 50)
        rays = 0.46 * size * (0.2 + 0.8 * np.abs(np.cos(a * 2)) ** 9 + 0.35 * np.abs(np.sin(a * 2)) ** 14)
        yield inked(np.clip(1 - R / np.maximum(rays, 1e-3), 0, 1) + body * 0.15, 0.08, 8)


def ring(cache):
    wave = noise(17, (9, 1), (22, 0.6))
    for i in range(16):
        t = i / 15
        out = 0.08 + 0.36 * (1 - (1 - t) ** 2.4)
        thick = 0.075 * (1 - t) ** 0.8 + 0.006
        field = np.exp(-((R - out - (wave - 0.5) * 0.07) / thick) ** 2) - smooth(np.array(t), 0.4, 1) * wave * 0.95
        yield inked(field, 0.4, 9 - 5 * t, 0.3)


def flame(cache):
    base = cv2.GaussianBlur(kenney(cache, "flame_03"), (0, 0), 6)
    base /= base.max()
    sway, tongues = rising(71), rising(77)
    for i in range(16):
        # El ruido sube y da la vuelta exacta: el bucle no se nota.
        lift = np.roll(sway, -i * BIG // 16, 0)
        edge = np.roll(tongues, -i * BIG // 16, 0)
        up = np.clip(0.46 - Y, 0, 1)
        shape = 1 - np.abs(X + (lift - 0.5) * 0.34 * up) / np.maximum(0.23 * np.clip(np.sin(np.clip(up / 0.9, 0, 1) ** 0.62 * np.pi), 0, 1) ** 0.8, 1e-3)
        field = np.clip(shape, 0, 1) + (edge - 0.55) * up * 0.9 + base * 0.08
        field *= smooth(0.47 - Y, 0, 0.05)
        fill, alpha = inked(field, 0.3, 10)
        core = smooth(field, 0.62, 0.68)
        yield np.clip(fill * (0.74 + 0.26 * core), 0, 1), alpha


def wind(cache):
    """Pinceladas: viento y lluvia. Se estiran en la dirección de vuelo (hacia arriba en la imagen)."""
    for k in range(4):
        body = np.zeros((BIG, BIG), np.float32)
        for j in range(3):
            dice = np.random.default_rng(90 + k * 5 + j)
            x0, w, a, b = dice.uniform(-0.12, 0.12), dice.uniform(0.012, 0.03), dice.uniform(-0.48, -0.25), dice.uniform(0.2, 0.48)
            s = (Y - a) / (b - a)
            curve = X - x0 - 0.05 * np.sin(s * 3 + k)
            body = np.maximum(body, np.clip(1 - np.abs(curve) / (w * np.clip(np.sin(np.clip(s, 0, 1) * np.pi), 1e-3, 1)), 0, 1))
        body *= 0.6 + 0.8 * cv2.resize(noise(k, (60, 1))[:, :24], (BIG, BIG))
        yield np.ones_like(body) * 0.95, np.clip(body * 2.2, 0, 1)


SHEETS = {"Smoke": (smoke, 4), "Ink": (ink, 4), "Leaf": (leaf, 8), "Scrap": (scrap, 8), "Feather": (feather, 8),
          "Spark": (spark, 4), "Ring": (ring, 4), "Flame": (flame, 4), "Wind": (wind, 2)}


def make(job):
    name, cache = job
    build, grid = SHEETS[name]
    sheet(name, build(cache), grid)
    return name


def main():
    cache = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, ".descargas")
    os.makedirs(cache, exist_ok=True)
    kenney(cache, "smoke_07")
    with ProcessPoolExecutor(4) as pool:
        for name in pool.map(make, [(n, cache) for n in sys.argv[2:] or SHEETS]):
            print("Fx_" + name)


if __name__ == "__main__":
    main()
