---
name: anime-studio
description: Dirigir y rodar escenas de anime con cualquier modelo de vídeo usando el estudio de esta carpeta. Úsala cuando pidan un corto, una escena o un opening de anime, mejorar un prompt de anime para un modelo concreto, o lanzar en Higgsfield las peticiones que prepara el estudio.
---

# Estudio de anime

La dirección vive en `proyecto.json`; el modelo solo decide cómo se traduce. Trabaja sobre el proyecto, no sobre los prompts: si un texto sale mal, cambia el plano y vuelve a compilar.

`node src/cli.js --ayuda` lista las órdenes. Usa `--json` para leer resultados y `--proyecto <carpeta>` para señalar la obra.

## Escribir o cambiar una escena

1. Pregunta como mucho tres cosas: qué pasa, cuánto dura y en qué formato. Lo demás, decídelo y dilo.
2. Escribe `proyecto.json` tú mismo siguiendo `ejemplos/faro.json`, o usa `dirigir "<idea>"`. Descripciones y acciones en inglés; frases en el idioma de la película; subtítulos en el del usuario.
3. `revisar` hasta que no queden errores. Los avisos se arreglan o se explican.
4. `modelos --escena <id>` si no han elegido modelo. El encaje es un cálculo de compatibilidad, no una medida de calidad: dilo así.

Lo que más se nota: cada acción cuenta qué se mueve, contra qué y cómo acaba (20 a 35 palabras); dos planos vecinos nunca comparten encuadre; el momento clave va cerca o con un ángulo atrevido; una frase cabe en su plano.

## Rodar en Higgsfield

1. `dibujar` y `rodar` guardan un archivo en `Peticiones/` con la herramienta y sus parámetros. No envían nada.
2. Si el archivo trae `missing`, sube o genera antes esas imágenes y apúntalas: `imagen <nombre> id:<identificador>`. Vuelve a ejecutar `rodar`: los identificadores entran en las peticiones.
3. Presupuesta con `estimate_video_cost` o `estimate_image_cost`, que no cuestan nada. Enseña el total en créditos y **espera un sí claro**. Un presupuesto no es un permiso, y un sí vale solo para lo presupuestado.
4. Lanza con la herramienta que indica `tool`, un lote por llamada. Guarda qué trabajo corresponde a qué toma con `index`.
5. Al terminar, entrega cada vídeo: `recibir <toma> <dirección>`. El programa recorta la hoja, comprueba los cortes y deja una hoja de contactos.
6. Mira la hoja de contactos antes de dar una toma por buena. Si la escena acaba distinta de lo previsto, apúntalo con `visto <escena> hecho=valor`: las siguientes cuentan con ello.

En 480p se prueba barato; el definitivo se pide cuando la acción ya funciona.

## Arreglar, de barato a caro

Quitar un plano, recortar, disolver, repetir un plano suelto, repetir la escena. `limpiar <toma> --corte 0.6` corrige un recorte de hoja mal colocado sin volver a pagar.

## Límites

- No pidas tomas de pago sin aprobación, ni repitas una toma `dudosa` sin mirar antes si se cobró.
- No nombres artistas, estudios ni personajes existentes: describe la técnica. El revisor lo marca como error.
- Un perfil con «sintaxis supuesta» necesita una prueba corta antes de un rodaje largo.
