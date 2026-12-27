"""Sintetiza todos los sonidos del juego (originales, sin derechos de nadie).
Partes: effects, wind, music, horror, night, almanac.
Uso: python3 tools/audio.py   ->  audio/*.ogg   (necesita numpy y ffmpeg)"""
import os, subprocess, sys
import numpy as np

SR = 44100
rng = np.random.default_rng(7)
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio")


def t(sec):
    return np.arange(int(sec * SR)) / SR


def env(x, attack=0.004, decay=0.2):
    return np.minimum(1, x / attack) * np.exp(-x / decay)


def sweep(f0, f1, sec, curve=1.0):
    """Tono que resbala de f0 a f1."""
    x = np.linspace(0, 1, int(sec * SR)) ** curve
    f = f0 * (f1 / f0) ** x
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def band(x, lo, hi):
    """Filtro por espectro, con bordes suaves."""
    s = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (f / hi) ** 6) * (1 - 1 / (1 + (np.maximum(f, 1e-6) / lo) ** 6))
    return np.fft.irfft(s * g, len(x))


def noise(sec):
    return rng.standard_normal(int(sec * SR))


def place(buf, x, at, gain=1.0):
    """Suma x en el segundo `at`; lo que sobra vuelve al principio (para los bucles)."""
    idx = (int(at * SR) + np.arange(len(x))) % len(buf)
    np.add.at(buf, idx, x * gain)


def pluck(freq, sec=0.5, bright=0.5):
    """Marimba de juguete."""
    x = t(sec)
    y = np.sin(2 * np.pi * freq * x) * np.exp(-x / (sec * 0.3))
    y += bright * np.sin(2 * np.pi * freq * 3.98 * x) * np.exp(-x / (sec * 0.07))
    y += 0.2 * np.sin(2 * np.pi * freq * 2 * x) * np.exp(-x / (sec * 0.2))
    return y * np.minimum(1, x / 0.003)


def note(n):
    return 440 * 2 ** ((n - 69) / 12)


def fade(x, a=0.003, b=0.02):
    x = x.copy()
    na, nb = int(a * SR), int(b * SR)
    x[:na] *= np.linspace(0, 1, na)
    x[-nb:] *= np.linspace(1, 0, nb)
    return x


def save(name, x, peak=0.8, loop=False):
    x = x if loop else fade(x)
    x = x / np.max(np.abs(x)) * peak
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    path = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", path], input=pcm, check=True)
    rms = 20 * np.log10(np.sqrt(np.mean(x ** 2)))
    seam = abs(x[0] - x[-1]) if loop else 0
    print(f"{name:10s} {len(x) / SR:6.2f} s  rms {rms:6.1f} dB  costura {seam:.3f}  {os.path.getsize(path) // 1024} KB")


# ------------------------------------------------------------------ Efectos
def effects():
    save("Click", pluck(880, 0.09, 0.3) * 0.7, 0.5)

    x = t(0.32)  # Lanzar el gancho: "fiuu" con un golpecito metálico
    y = sweep(420, 1500, 0.32, 0.6) * env(x, 0.01, 0.12) * 0.6 + band(noise(0.32), 900, 5000) * env(x, 0.01, 0.09) * 0.7
    save("Hook", y, 0.7)

    x = t(0.06)  # Carrete: un solo "tic"; el juego lo repite más agudo cuanto más cerca estás
    save("Reel", band(noise(0.06), 1500, 6000) * env(x, 0.001, 0.006) + pluck(620, 0.06, 0.2) * 0.6, 0.5)

    y = np.zeros(int(0.7 * SR))  # Perfecto: dos campanitas hacia arriba
    for i, n in enumerate((84, 88, 91)):
        place(y, pluck(note(n), 0.5, 0.6)[: int((0.7 - i * 0.07) * SR)], i * 0.07)
    save("Perfect", y, 0.7)

    x = t(0.45)  # Cuerda rota: latigazo y muelle
    y = band(noise(0.45), 1200, 9000) * env(x, 0.001, 0.03) * 1.2
    y += np.sin(2 * np.pi * (180 * x + 14 * np.sin(2 * np.pi * 17 * x) * np.exp(-x / 0.15))) * env(x, 0.004, 0.14) * 0.8
    save("Snap", y, 0.75)

    y = np.zeros(int(0.45 * SR))  # Dinero: monedas
    for i, f in enumerate((1568, 2093, 2637)):
        place(y, pluck(f, 0.28, 0.4), i * 0.045, 0.8)
    save("Cash", y, 0.6)

    y = np.zeros(int(0.9 * SR))  # Captura: pop y tres notas alegres
    place(y, sweep(260, 900, 0.1) * env(t(0.1), 0.002, 0.05), 0, 1.1)
    for i, n in enumerate((72, 76, 79)):
        place(y, pluck(note(n), 0.5, 0.5), 0.08 + i * 0.08)
    save("Catch", y, 0.75)

    y = np.zeros(int(2.4 * SR))  # Captura rara: fanfarria con brillo
    for i, n in enumerate((67, 72, 76, 79, 84)):
        place(y, pluck(note(n), 0.8, 0.6), i * 0.09)
    for n in (72, 76, 79, 84):
        x = t(1.6)
        chord = sum(np.sin(2 * np.pi * note(n) * k * x) / k ** 1.6 for k in range(1, 7))
        place(y, chord * np.minimum(1, x / 0.03) * np.exp(-x / 0.55), 0.5, 0.35)
    for i in range(16):
        place(y, pluck(note(96 + int(rng.choice([0, 4, 7, 12]))), 0.25, 0.2), 0.6 + i * 0.075, 0.25)
    save("RareCatch", y, 0.8)

    y = np.zeros(int(0.8 * SR))  # Mejora
    for i, n in enumerate((67, 71, 74, 79)):
        place(y, pluck(note(n), 0.45, 0.7), i * 0.065)
    place(y, sweep(300, 1400, 0.3) * env(t(0.3), 0.02, 0.12), 0, 0.35)
    save("Upgrade", y, 0.7)

    x = t(3.0)  # Trueno: chasquido y rodar grave
    y = band(noise(3), 400, 4000) * env(x, 0.002, 0.08) * 1.1
    roll = 1 + 0.6 * np.sin(2 * np.pi * 3.1 * x + 1) * np.sin(2 * np.pi * 1.3 * x)
    y += band(noise(3), 30, 170) * env(x, 0.03, 0.8) * roll * 5
    save("Thunder", y, 0.85)

    x = t(0.9)  # ¡El tornado te arranca!: silbato de dibujos animados
    y = sweep(240, 1900, 0.9, 0.7) * np.minimum(1, x / 0.03) * np.exp(-np.maximum(0, x - 0.6) / 0.1) * 0.8
    y += band(noise(0.9), 500, 3500) * np.sin(np.pi * x / 0.9) * 0.4
    save("Yank", y, 0.75)

    x = t(6.0)  # Sirena de pueblo, amable, no de emergencia real
    f = 330 + 190 * (0.5 - 0.5 * np.cos(2 * np.pi * x / 3))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = (np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph)) * np.minimum(1, x / 0.4) * np.minimum(1, (6 - x) / 0.8)
    save("Siren", y, 0.55)


# ------------------------------------------------------------------ Viento en bucle
def wind():
    sec = 12.0  # el filtro por espectro ya da una señal periódica: la costura no se oye
    x = t(sec)
    lfo = lambda c, p: 0.5 + 0.5 * np.sin(2 * np.pi * c * x / sec + p)
    y = band(noise(sec), 60, 260) * (1.6 + lfo(2, 0)) * 1.2
    y += band(noise(sec), 300, 700) * (0.4 + lfo(3, 1))
    y += band(noise(sec), 800, 1300) * lfo(5, 2) ** 2 * 0.7
    save("Wind", y, 0.6, loop=True)


# ------------------------------------------------------------------ Música en bucle
def music():
    bpm, bars = 116, 32
    beat = 60 / bpm
    y = np.zeros(int(round(bars * 4 * beat * SR)))
    # Do mayor de feria: I - vi - IV - V, con parte B más aventurera
    a = [(48, (60, 64, 67)), (45, (60, 64, 69)), (41, (60, 65, 69)), (43, (59, 62, 67))]
    b = [(41, (60, 65, 69)), (43, (59, 62, 67)), (40, (59, 64, 67)), (45, (60, 64, 69))]
    motif_a = [(0, 76), (0.5, 79), (1.5, 76), (2, 74), (3, 72), (3.5, 74)]
    motif_a2 = [(0, 76), (0.5, 79), (1.5, 81), (2, 79), (3, 76)]
    motif_b = [(0, 81), (1, 79), (1.5, 81), (2.5, 84), (3.5, 83)]
    fit = {72: 72, 74: 74, 76: 76, 79: 79, 81: 81, 83: 83, 84: 84}
    kick = sweep(150, 45, 0.16, 0.5) * env(t(0.16), 0.002, 0.07)
    snare = band(noise(0.14), 700, 6000) * env(t(0.14), 0.001, 0.05)
    hat = band(noise(0.05), 6000, 14000) * env(t(0.05), 0.001, 0.014)
    for bar in range(bars):
        section = (bar // 8) % 4  # A A' B A''
        prog = b if section == 2 else a
        root, chord = prog[bar % 4]
        at = bar * 4 * beat
        for step, n in ((0, root), (1.5, root), (2, root + 7), (3, root + 12)):  # bajo saltarín
            x = t(0.42)
            bass = (np.sin(2 * np.pi * note(n) * x) + 0.4 * np.sin(4 * np.pi * note(n) * x) + 0.15 * np.sin(6 * np.pi * note(n) * x))
            place(y, bass * env(x, 0.006, 0.2), at + step * beat, 0.75)
        for off in (0.5, 1.5, 2.5, 3.5):  # ukelele a contratiempo
            for i, n in enumerate(chord):
                place(y, pluck(note(n), 0.3, 0.35), at + off * beat + i * 0.008, 0.2)
        if section != 1 or bar % 2 == 0:
            motif = motif_b if section == 2 else (motif_a if bar % 2 == 0 else motif_a2)
            for step, n in motif:
                n = fit[n]
                if (n % 12) not in {c % 12 for c in chord} and step in (0, 2):  # notas fuertes, siempre del acorde
                    n = min((c + 12 * k for c in chord for k in (1, 2)), key=lambda c: abs(c - n))
                place(y, pluck(note(n), 0.55, 0.45), at + step * beat, 0.42)
                if section == 3:
                    place(y, pluck(note(n + 12), 0.35, 0.2), at + step * beat, 0.14)
        for s in range(4):
            if s % 2 == 0 or (bar % 4 == 3 and s == 3):
                place(y, kick, at + s * beat, 0.8)
            else:
                place(y, snare, at + s * beat, 0.32)
            if section:
                place(y, hat, at + (s + 0.5) * beat, 0.22)
                place(y, hat, at + s * beat, 0.1)
        if bar % 8 == 7:  # redoble para pasar de parte
            for i in range(6):
                place(y, snare, at + (2.5 + i * 0.25) * beat, 0.12 + i * 0.04)
    y = np.tanh(y * 0.9)
    save("Music", y, 0.7, loop=True)


# ------------------------------------------------------------------ Terror
def horror():
    x = t(2.6)  # Se despierta: un gruñido que sube desde muy abajo
    f = 38 + 34 * (x / 2.6) ** 2 + 2.5 * np.sin(2 * np.pi * 6.5 * x)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(k * ph + k) / k ** 0.9 for k in range(1, 12)) * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * x) ** 2)
    y = band(y, 40, 900) + band(noise(2.6), 90, 420) * 0.6 * (x / 2.6)
    save("Stir", y * np.minimum(1, x / 0.5) * np.minimum(1, (2.6 - x) / 0.12), 0.8)

    x = t(3.4)  # Se abre: golpe grave y un coro que no afina
    y = sweep(120, 28, 3.4, 0.35) * np.exp(-x / 0.9) * 2.2 + band(noise(3.4), 40, 300) * np.exp(-x / 0.25) * 3
    for n, d in ((50, 0.0), (51, 0.4), (56, -0.3), (57, 0.7), (63, 0.2)):
        w = 2 * np.pi * note(n + d * 0.3) * x + 0.6 * np.sin(2 * np.pi * (4.1 + d) * x)
        y += (np.sin(w) + 0.5 * np.sin(2 * w) + 0.3 * np.sin(3 * w)) * np.minimum(1, x / 0.02) * np.exp(-x / 1.5) * 0.32
    save("Open", y, 0.85)

    x = t(1.1)  # Susto: racimo de violines que chirría hacia arriba
    y = np.zeros(len(x))
    for i, n in enumerate((74, 75, 77, 80, 81, 86, 87)):
        fr = note(n) * (1 + 0.05 * np.minimum(1, x / 0.25)) * (1 + 0.012 * np.sin(2 * np.pi * (13 + i) * x))
        p = 2 * np.pi * np.cumsum(fr) / SR
        y += sum(np.sin(k * p) / k for k in range(1, 6)) * 0.3
    y = y * env(x, 0.004, 0.45) + band(noise(1.1), 700, 7000) * env(x, 0.002, 0.12) * 1.5 + sweep(160, 40, 1.1, 0.4) * env(x, 0.002, 0.3) * 2
    save("Scare", np.tanh(y), 0.82)

    x = t(1.6)  # Se va la luz: chasquido y motor que se muere
    y = band(noise(1.6), 800, 5000) * env(x, 0.001, 0.02) * 1.6
    y += np.sign(sweep(118, 22, 1.6, 0.7)) * env(x, 0.01, 0.5) * 0.35 + sweep(236, 44, 1.6, 0.7) * env(x, 0.01, 0.45) * 0.5
    save("LightsOut", band(y, 30, 6000), 0.75)

    y = np.zeros(int(3.2 * SR))  # Amanece: caja de música, por fin en su sitio
    for i, n in enumerate((67, 72, 76, 79, 84, 83, 84)):
        place(y, pluck(note(n), 1.0, 0.5), 0.05 + i * 0.17, 0.8)
    for n in (60, 64, 67, 72):
        z = t(2.0)
        place(y, np.sin(2 * np.pi * note(n) * z) * np.minimum(1, z / 0.3) * np.exp(-z / 0.8), 0.5, 0.25)
    save("Dawn", y, 0.7)

    y = np.zeros(int(1.0 * SR))  # Latido en bucle (el juego lo acelera)
    for at, g in ((0.05, 1.0), (0.32, 0.7)):
        z = t(0.3)
        place(y, (sweep(78, 38, 0.3, 0.5) + 0.3 * sweep(150, 60, 0.3, 0.5)) * env(z, 0.006, 0.075), at, g)
    save("Heartbeat", y, 0.85, loop=True)

    sec = 9.0  # Susurros: ruido con forma de boca, sin decir nunca nada
    y = np.zeros(int(sec * SR))
    at = 0.2
    while at < sec - 0.6:
        d = float(rng.uniform(0.09, 0.28))
        z = t(d)
        a, b = rng.choice([500, 700, 900]), rng.choice([1400, 1900, 2500])
        s = band(noise(d), a * 0.8, a * 1.25) + band(noise(d), b * 0.85, b * 1.15) * 0.8
        if rng.random() < 0.3:
            s = s * 0.3 + band(noise(d), 4500, 8000) * 0.9
        place(y, s * np.sin(np.pi * z / d) ** 1.5, at, float(rng.uniform(0.5, 1)))
        at += d * float(rng.uniform(0.7, 1.1)) + (float(rng.uniform(0.4, 0.9)) if rng.random() < 0.18 else 0)
    echo = np.roll(y, int(0.19 * SR)) * 0.4 + np.roll(y, int(0.37 * SR)) * 0.22
    save("Whisper", y + echo, 0.6, loop=True)


def night():
    sec = 28.0  # Ambiente de noche en bucle: zumbido, metal lejano y grillos que callan
    x = t(sec)
    lfo = lambda c, p: 0.5 + 0.5 * np.sin(2 * np.pi * c * x / sec + p)
    whole = lambda f: round(f * sec) / sec  # frecuencias que cierran justo en la costura
    y = np.zeros(len(x))
    for f, c, p in ((36.7, 1, 0), (38.9, 2, 1), (55, 1, 2), (73.4, 3, 0.5), (77.8, 2, 4)):
        w = 2 * np.pi * whole(f) * x
        y += (np.sin(w) + 0.35 * np.sin(2 * w)) * (0.25 + 0.75 * lfo(c, p)) * 0.5
    y += band(noise(sec), 120, 380) * lfo(2, 1) ** 2 * 0.6
    for at, n in ((3.5, 87), (9.2, 86), (15.8, 80), (21.4, 81)):  # notas sueltas de la caja de música, lentas y torcidas
        z = t(3.5)
        w = 2 * np.pi * note(n - 12) * 0.985 * z + 0.25 * np.sin(2 * np.pi * 4.3 * z)
        place(y, (np.sin(w) + 0.4 * np.sin(3.98 * w)) * env(z, 0.004, 0.9), at, 0.22)
    z = t(0.05)
    chirp = np.sin(2 * np.pi * 4300 * z) * np.sin(np.pi * z / 0.05) ** 2
    for start, count in ((0.5, 9), (6.5, 7), (12.5, 10), (24, 8)):
        for i in range(count):
            for k in range(3):
                place(y, chirp, start + i * 0.42 + k * 0.065, 0.05)
    save("Night", y, 0.6, loop=True)


# ------------------------------------------------------------------ Almanaque
def almanac():
    x = t(2.2)  # Radio: sintonía, voces que no se entienden y un pitido
    y = band(noise(2.2), 900, 3800) * (0.25 + 0.75 * np.abs(np.sin(2 * np.pi * 1.3 * x)) ** 3) * np.exp(-x / 1.1)
    y += np.sin(2 * np.pi * np.cumsum(1400 + 900 * np.sin(2 * np.pi * 0.9 * x)) / SR) * 0.18 * np.exp(-x / 0.5)
    for at in (0.9, 1.05, 1.2):
        z = t(0.09)
        place(y, np.sin(2 * np.pi * 1000 * z) * np.sin(np.pi * z / 0.09), at, 0.35)
    save("Radio", band(y, 350, 3400), 0.5)

    y = np.zeros(int(0.9 * SR))  # Página: papel que se despliega y dos notas de caja de música
    for at, d, g in ((0.0, 0.16, 1), (0.13, 0.1, 0.6), (0.24, 0.2, 0.8)):
        z = t(d)
        place(y, band(noise(d), 1800, 9000) * np.sin(np.pi * z / d) ** 2, at, g * 0.5)
    place(y, pluck(note(84), 0.5, 0.5), 0.2, 0.6)
    place(y, pluck(note(83), 0.45, 0.5), 0.38, 0.5)
    save("Page", y, 0.6)

    y = np.zeros(int(3.4 * SR))  # La cabra: tres campanadas de cencerro y un balido que casi dice algo
    for at in (0.0, 0.34, 0.68):
        z = t(0.9)
        bell = sum(np.sin(2 * np.pi * f * z) * np.exp(-z / d) for f, d in ((587, 0.35), (845, 0.22), (1310, 0.12), (1996, 0.07)))
        place(y, bell, at, 0.5)
    z = t(1.7)
    f = 310 * (1 - 0.16 * z / 1.7) * (1 + 0.05 * np.sign(np.sin(2 * np.pi * 9.5 * z)))
    ph = 2 * np.pi * np.cumsum(f) / SR
    v = sum(np.sin(k * ph) / k for k in range(1, 14))
    v = band(v, 600, 1100) * 1.4 + band(v, 1900, 2700) * 0.9 + v * 0.12
    v *= (0.55 + 0.45 * np.sin(2 * np.pi * 9.5 * z)) * np.minimum(1, z / 0.08) * np.minimum(1, (1.7 - z) / 0.5)
    place(y, v, 1.45, 1.2)
    save("Goat", y, 0.75)

    x = t(2.0)  # El perro: gruñido con la garganta mojada
    f = 52 + 6 * np.sin(2 * np.pi * 1.1 * x)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(np.sin(k * ph + 0.3 * k * k) / k ** 0.7 for k in range(1, 18))
    y = band(y, 60, 1100) * (0.45 + 0.55 * np.abs(np.sin(2 * np.pi * 13 * x + 2 * np.sin(2 * np.pi * 2 * x)))) + band(noise(2.0), 200, 900) * 0.5
    save("Growl", y * np.minimum(1, x / 0.25) * np.minimum(1, (2.0 - x) / 0.4), 0.8)

    y = np.zeros(int(1.5 * SR))  # La muñeca: una risita de cinco sílabas
    for i, (n, d) in enumerate(((79, 0.13), (81, 0.12), (79, 0.12), (76, 0.13), (72, 0.3))):
        z = t(d)
        f = note(n) * (1 + 0.09 * np.sin(np.pi * z / d))
        ph = 2 * np.pi * np.cumsum(f) / SR
        v = np.sin(ph) + 0.45 * np.sin(2 * ph) + 0.25 * np.sin(3 * ph) + band(noise(d), 2500, 6000) * 0.12
        place(y, v * np.sin(np.pi * z / d) ** 0.8, 0.02 + i * 0.19, 0.8)
    echo = np.roll(y, int(0.13 * SR)) * 0.3
    echo[: int(0.13 * SR)] = 0
    save("Giggle", y + echo, 0.6)

    y = np.zeros(SR)  # Miss Noon: un reloj de aula, en bucle
    for at, f in ((0.0, 2300), (0.5, 1750)):
        z = t(0.07)
        place(y, np.sin(2 * np.pi * f * z) * np.exp(-z / 0.008) + band(noise(0.07), 1500, 6000) * np.exp(-z / 0.004), at, 0.9)
        place(y, np.sin(2 * np.pi * 190 * z) * np.exp(-z / 0.02), at, 0.5)
    save("Tick", y, 0.6, loop=True)

    beat = 0.62  # Nana de los ocho: melodía propia en tres por cuatro, para caja de música que se queda sin cuerda
    tune = [(76, 2), (79, 1), (77, 2), (74, 1), (76, 1), (74, 1), (72, 1), (71, 3),
            (72, 2), (76, 1), (74, 2), (69, 1), (71, 1), (72, 1), (68, 1), (69, 3)]
    total = sum(d for _, d in tune) * beat
    y = np.zeros(int((total + 1.2) * SR))
    at = 0.1
    for i, (n, d) in enumerate(tune):
        late = (i / len(tune)) ** 3 * 0.35  # se va quedando sin cuerda
        place(y, pluck(note(n) * (1 - 0.012 * (i / len(tune)) ** 2), 1.3, 0.55), at, 0.75)
        if d >= 2:
            place(y, pluck(note(n - 16), 1.3, 0.3), at + beat, 0.3)
        at += d * beat * (1 + late * 0.12)
    save("Lullaby", y, 0.55)

    x = t(1.0)  # El farol: zumbido de bombilla con polillas
    y = np.sign(np.sin(2 * np.pi * 100 * x)) * 0.3 + np.sin(2 * np.pi * 200 * x) * 0.5 + np.sin(2 * np.pi * 600 * x) * 0.15
    y = band(y, 80, 3000) * (0.85 + 0.15 * np.sin(2 * np.pi * 3 * x))
    for at in (0.21, 0.27, 0.66):
        z = t(0.03)
        place(y, band(noise(0.03), 2000, 7000) * np.exp(-z / 0.006), at, 0.6)
    save("Buzz", y, 0.45, loop=True)


def house():
    x = t(1.1)  # Bisagra: madera que se queja, a tirones que se frenan
    f = 330 + 190 * np.sin(np.pi * x / 1.1) + 40 * np.sin(2 * np.pi * 7 * x)
    ph = 2 * np.pi * np.cumsum(f) / SR
    grip = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(38 - 20 * x / 1.1) / SR))
    y = sum(np.sin(k * ph) / k ** 1.2 for k in range(1, 9)) * grip
    save("Creak", band(y, 250, 3600) * np.sin(np.pi * x / 1.1) ** 0.6 + band(noise(1.1), 600, 2500) * 0.12 * grip * np.exp(-x / 0.4), 0.55)

    y = np.zeros(int(0.9 * SR))  # Peldaño: el pie, y luego la tabla que cede
    z = t(0.35)
    place(y, np.sin(2 * np.pi * np.cumsum(92 - 90 * z) / SR) * np.exp(-z / 0.07) + band(noise(0.35), 60, 500) * np.exp(-z / 0.04) * 0.8, 0.0)
    z = t(0.5)
    ph = 2 * np.pi * np.cumsum(210 + 70 * z) / SR
    place(y, band(sum(np.sin(k * ph) / k for k in range(1, 7)), 180, 1800) * np.sin(np.pi * z / 0.5) ** 2, 0.22, 0.22)
    save("Stair", y, 0.8)

    y = np.zeros(int(1.4 * SR))  # Cada cama contada: una campanilla de cuna y un aliento
    place(y, pluck(note(67), 1.2, 0.35), 0.0, 0.8)
    z = t(0.7)
    place(y, band(noise(0.7), 500, 2600) * np.sin(np.pi * z / 0.7) ** 2, 0.05, 0.25)
    save("Tally", y, 0.5)


os.makedirs(OUT, exist_ok=True)
which = sys.argv[1:] or ["effects", "wind", "music", "horror", "night", "almanac", "house"]
for part in which:
    globals()[part]()
