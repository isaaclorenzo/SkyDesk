"""Sintetiza todos los sonidos del juego (originales, sin derechos de nadie).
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


os.makedirs(OUT, exist_ok=True)
which = sys.argv[1:] or ["effects", "wind", "music"]
for part in which:
    globals()[part]()
