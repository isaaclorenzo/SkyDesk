# Estudio de anime

Dirige una escena de anime una vez y ruédala con el modelo de vídeo que quieras. El estudio guarda la dirección (planos, cámara, voces, luz, continuidad) aparte del modelo, y la traduce a la forma de hablar de cada uno: Kling, Seedance, Wan, Veo, Hailuo, un flujo tuyo de ComfyUI o cualquier modelo de fal o Replicate.

Está inspirado en el Anime Studio de Higgsfield. Es una reconstrucción independiente: sin su código, con textos propios y sin relación con la empresa. Qué se ha replicado, qué cambia y qué está por comprobar está en [docs/investigacion.md](docs/investigacion.md).

## Empezar

Hace falta Node 22 o superior y ffmpeg. No hay nada que instalar.

```sh
cd anime-studio
npm start                 # abre el estudio en http://127.0.0.1:4173
```

Pulsa **Abrir el ejemplo**, marca **Ensayo gratis** y recorre Rodaje y Montaje: verás la cadena entera con tomas simuladas, sin gastar nada.

Lo mismo desde la consola:

```sh
node src/cli.js nuevo faro --ejemplo
cd ~/"Anime Studio"/faro
anime() { node /ruta/a/anime-studio/src/cli.js "$@"; }

anime dirigir "que TERU encuentre la manivela en el tercer plano, no en el cuarto"
anime revisar                       # fallos de dirección, continuidad y encaje
anime modelos --escena apagon       # qué modelo le va mejor a esta escena
anime prompt apagon --modelo veo3_1 # el texto exacto que recibiría Veo
anime plan                          # tomas, esperas y segundos que se pagarían
anime rodar                         # enseña el gasto; con --si lo acepta
anime recoger --esperar
anime montar
```

## Cómo funciona

1. **Dirección.** Una idea o un guion se convierte en planos con encuadre, cámara, acción y voz. Un revisor busca más de 40 fallos (saltos, momentos clave lejanos, frases que no caben, hechos que no casan) y se los devuelve al guionista hasta tres veces.
2. **Reparto.** Cada personaje, lugar y objeto se describe una vez. De ahí salen las láminas de diseño y la hoja de referencia de cada escena.
3. **Reparto en tomas.** Según lo que admita el modelo, la escena va entera en una toma o se divide donde menos cueste. Si no acepta referencias, abre con un fotograma clave; si no sabe cortar, se rueda plano a plano y corta el montaje.
4. **Rodaje.** Las tomas independientes salen a la vez; las que heredan algo esperan. Nada de pago se envía sin tu visto bueno.
5. **Limpieza y montaje.** Se recorta la hoja del principio, se comprueba dónde caen los cortes, se saca una hoja de contactos y se monta con las voces por encima de la música, a −16 LUFS y con subtítulos.

## Con qué se rueda

| Servicio | Qué hace falta | Coste |
| --- | --- | --- |
| Higgsfield | El conector de Higgsfield en Claude. El estudio prepara las peticiones y Claude las presupuesta y las lanza ([SKILL.md](SKILL.md)) | Créditos |
| fal | `FAL_KEY` | De pago |
| Replicate | `REPLICATE_API_TOKEN` | De pago |
| ComfyUI | ComfyUI abierto en tu equipo y un flujo exportado en formato API | Gratis |
| Cualquier otra web | Copia el texto de la toma y trae el vídeo con **Traer vídeo** o `anime recibir` | El suyo |
| Ensayo | Nada (`--ensayo`) | Gratis |

Las claves se leen del entorno o de un archivo `.env` en la carpeta del proyecto. No se guardan en ningún otro sitio.

### Añadir cualquier modelo

fal publica qué admite cada modelo, así que basta con su dirección:

```sh
anime aprender fal:bytedance/seedance-2.0/reference-to-video --como seedance
```

El estudio lee duraciones, referencias, sonido y planos, y escribe un perfil en `modelos.json`. Es un punto de partida: revisa sus avisos y haz una prueba corta. Un flujo de ComfyUI se conecta a mano, en ese mismo archivo:

```json
{
  "wan_local": {
    "name": "Wan en mi equipo", "dialect": "prosa", "cuts": "none", "maxShots": 1,
    "dur": { "min": 2, "max": 5 }, "aspects": ["16:9", "9:16"], "res": ["720p"], "start": true, "opening": ["start"],
    "via": { "backend": "comfy", "workflow": "flujo.json", "fps": 16 }
  }
}
```

En `flujo.json` escribe `{prompt}`, `{negative}`, `{start}`, `{end}`, `{refs}`, `{width}`, `{height}`, `{frames}`, `{duration}` o `{seed}` donde el flujo los necesite. El dialecto puede ser `director`, `seedance`, `wan`, `kling3`, `veo`, `prosa` o `generico`.

### Imágenes de diseño

De serie se preparan para Higgsfield. Para pedirlas a fal, en `proyecto.json`: `"settings": { "images": { "backend": "fal" } }`. También puedes poner las tuyas con **Poner imagen**.

## Quién escribe el guion

Por defecto, tu Claude Code, sin acceso a herramientas ni archivos. Otras opciones:

```sh
npm i @anthropic-ai/sdk
ant auth login   # or set ANTHROPIC_API_KEY, ant CLI: https://platform.claude.com/docs/en/cli-sdks-libraries/cli/quickstart
ANIME_LLM=anthropic npm start

ANIME_LLM_URL=http://127.0.0.1:11434/v1 ANIME_LLM_MODEL=qwen3 npm start   # Ollama o cualquier servidor compatible
```

El modelo de serie es Claude Opus 5.6, que requiere conservar los datos 30 días; se cambia con `ANIME_LLM_MODEL`. Sin guionista también puedes escribir los planos a mano en **Guion**.

## Archivos de un proyecto

`proyecto.json` es la obra y se puede editar. `estado.json` lo lleva el programa. `Disenos`, `Tomas` (con todas las versiones y el original intacto), `Peticiones`, `Entregas` y `Copias` (las 30 últimas versiones del guion) están al lado. Los ensayos viven en `Ensayo` y no se mezclan con lo real.

## Pruebas

```sh
npm test
```

Cubren los 30 perfiles contra los límites del catálogo, siete esquemas reales de fal, la continuidad, los envíos contra servidores falsos y tres películas de ensayo montadas con ffmpeg.
