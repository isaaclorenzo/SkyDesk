# 轟雷 Gōrai

Escena de anime de dos minutos hecha solo con código: un robot de combate apalea a un oficinista. No usa imágenes, modelos, vídeos ni sonidos externos. Todo se genera en el navegador con three.js y Web Audio.

Para verla, sirve esta carpeta (`python3 -m http.server`) y abre `index.html`.

- `js/shots.js`: guion, planos, golpes y sonidos. Aquí se cambia la historia.
- `js/director.js`: calcula el fotograma de cualquier instante `t`.
- `js/human.js`, `js/robot.js`, `js/rig.js`: personajes y esqueleto.
- `js/city.js`, `js/stage.js`: cruce, edificios y escena.
- `js/render.js`, `js/fx.js`: tinta, sombreado cel, cielo, humo, líneas de velocidad y textos.
- `js/audio.js`: música y efectos sintetizados.

El reproductor busca `gorai.mp3`. Si no está, compone el sonido al abrirse, lo que tarda un poco más.

La escena contiene destellos. La casilla «Sin destellos» los quita.
