# SkyDesk

Agente de escritorio para Windows: le hablas o le escribes, ve la ventana en la que estás y maneja el PC por ti. Es un proyecto personal e independiente, inspirado en Skydive; no tiene relación con OpenAI, Anthropic ni Google.

## Empezar

```powershell
npm install
npm start
```

- **Ctrl+Alt+Espacio**: púlsalo para abrir la barra, mantenlo para hablar.
- **Esc dos veces** o el botón cuadrado: detener.
- **Mueve el ratón o teclea**: SkyDesk se aparta y sigue cuando paras.
- Escribe mientras trabaja para corregirlo sobre la marcha.

## Con qué IA funciona

| Opción | Cómo se conecta | Qué necesitas |
|---|---|---|
| ChatGPT | `codex app-server`, el programa oficial de OpenAI | App de ChatGPT o Codex con la sesión iniciada |
| Claude | Tu propio `claude`, sin modificar | Claude Code con la sesión iniciada (`claude auth login`) |
| Google AI Studio | API de Gemini | Clave gratuita de aistudio.google.com/apikey |
| OpenCode | Servidor local de `opencode` | OpenCode 2; sirve cualquier modelo que tengas en él |
| Otro servidor | API compatible con OpenAI | Ollama, LM Studio, OpenRouter… |

SkyDesk no lee ni guarda las credenciales de ChatGPT, Claude u OpenCode. Las claves de API se cifran con tu usuario de Windows.

**Claude:** Anthropic no permite que apps de terceros ofrezcan el inicio de sesión de Claude y pide clave de API para productos. Esta opción es para tu uso personal; no distribuyas SkyDesk con ella.

**Planes gratuitos:** Google puede revisar lo que envías en el nivel gratuito, y algunos modelos gratuitos de OpenCode guardan datos. SkyDesk envía el contenido de la ventana activa.

## Seguridad

Las reglas están en [safety.js](src/main/agent/safety.js) y se aplican antes de cada acción, sin depender del modelo:

- Pide permiso para enviar, publicar, borrar, comprar, instalar, aceptar condiciones o usar una terminal.
- Nunca escribe en campos de contraseña, tarjeta o códigos, y los tapa en las capturas.
- No ve ni toca los gestores de contraseñas ni las apps que excluyas.
- No puede pulsar sus propios botones de permiso.
- Lo que aparece en pantalla se trata como datos, no como órdenes. Ningún filtro es perfecto: vigila lo que hace con webs y correos desconocidos.

## Límites conocidos

- Skydive recibe vídeo continuo; SkyDesk lee la interfaz y, si hace falta, capturas. No alcanza su velocidad en juegos o vídeo.
- No puede manejar ventanas abiertas como administrador.
- Los botones sin nombre accesible no se reconocen como peligrosos salvo que el modelo lo avise. Activa «Pedir permiso antes de cada acción» si te preocupa.

## Desarrollo

```powershell
npm test                 # reglas, conectores y texto
npm run test:desktop     # control real de Windows (mueve el ratón)
npm run test:app         # app completa con un modelo simulado (mueve el ratón)
```

El flujo **Pruebas** corre en cada subida. El flujo **Instalador** genera y firma el instalador. Para que Control inteligente de aplicaciones de Windows lo acepte hace falta un certificado de una autoridad reconocida, en los secretos `CSC_LINK` y `CSC_KEY_PASSWORD`.
