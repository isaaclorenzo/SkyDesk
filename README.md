# SkyDesk

Agente de escritorio para Windows: le hablas o le escribes, ve la ventana en la que estás y maneja el PC por ti. Es un proyecto personal e independiente, inspirado en Skydive; no tiene relación con OpenAI, Anthropic ni Google.

| En reposo | Trabajando | En directo |
|---|---|---|
| ![Barra de SkyDesk](https://raw.githubusercontent.com/isaaclorenzo/SkyDesk/capturas/panel-vacio.png) | ![Insignia mientras actúa](https://raw.githubusercontent.com/isaaclorenzo/SkyDesk/capturas/insignia.png) | ![Insignia mientras escucha](https://raw.githubusercontent.com/isaaclorenzo/SkyDesk/capturas/directo.png) |

![SkyDesk pide permiso antes de enviar](https://raw.githubusercontent.com/isaaclorenzo/SkyDesk/capturas/panel-permiso.png)

## Qué hace

- **Actúa**: pulsa, escribe, arrastra, usa atajos, abre apps y webs, y espera a que termine una descarga o una carga.
- **Entiende «esto»**: al llamarlo anota qué texto tenías seleccionado y qué había bajo el ratón.
- **Lee** documentos, correos y páginas enteras sin desplazarse.
- **Enseña**: escribe y dibuja sobre la pantalla, con los colores que le pidas, y te guía paso a paso; avanza cuando has hecho cada uno.
- **Escucha y habla**: transcribe en tu propio PC y lee las respuestas en voz alta.
- **Conversa en directo** con Gemini Live: te oye y ve la pantalla sin parar, y puedes interrumpirlo. Se activa en Ajustes > Voz.
- **Recuerda** tus preferencias, que puedes ver y borrar en Ajustes.

## Manejo

- **Ctrl+Alt+Espacio**: púlsalo para abrir la barra, mantenlo para hablar. Si está trabajando, lo detiene. Si otra app ya lo usa, SkyDesk elige uno libre y te lo dice.
- **Esc dos veces**, el botón cuadrado o decir «para»: detener.
- Mientras trabaja, la barra se pliega en una insignia. Púlsala para verlo todo y arrástrala a donde quieras.
- **Mueve el ratón o teclea**: SkyDesk se aparta y sigue cuando paras.
- Escríbele o háblale mientras trabaja: deja lo que estaba haciendo y sigue con lo último que has dicho.

## Con qué IA funciona

| Opción | Cómo se conecta | Qué necesitas |
|---|---|---|
| ChatGPT | `codex app-server`, el programa oficial de OpenAI | App de ChatGPT o Codex con la sesión iniciada |
| Claude | Tu propio `claude`, sin modificar | Claude Code con la sesión iniciada; la de la app de Claude es aparte y no sirve |
| Google AI Studio | API de Gemini, también en directo | Clave gratuita de aistudio.google.com/apikey |
| OpenCode | Servidor local de `opencode` | OpenCode 2; sirve cualquier modelo que tengas en él |
| Otro servidor | API compatible con OpenAI | Ollama, LM Studio, OpenRouter… |

Si falta la sesión de ChatGPT o de Claude, en Ajustes hay un botón que abre su programa oficial para iniciarla. SkyDesk no lee ni guarda las credenciales de ChatGPT, Claude u OpenCode. Las claves de API se cifran con tu usuario de Windows.

**Claude:** Anthropic no permite que apps de terceros ofrezcan el inicio de sesión de Claude y pide clave de API para productos. Esta opción es para tu uso personal; no distribuyas SkyDesk con ella.

**Planes gratuitos:** Google puede revisar lo que envías en el nivel gratuito, y algunos modelos gratuitos de OpenCode guardan datos. SkyDesk envía el contenido de la ventana activa.

## Rapidez

Casi todo el tiempo se va en esperar al modelo. En Ajustes, **Rapidez: Máxima** le pide que piense lo mínimo; los modelos que antes contestan son GPT-6.1 Terra, Haiku 5.5 y Gemini 3.5 Flash-Lite. El «Modo rápido» de ChatGPT responde antes, pero gasta más cuota del plan. `npm run test:velocidad` mide lo que tarda SkyDesk por su cuenta.

## Seguridad

Qué datos se envían y a quién: [política de privacidad](docs/privacidad.md).

Las reglas están en [safety.js](src/main/agent/safety.js) y se aplican antes de cada acción, sin depender del modelo:

- Pide permiso para enviar, publicar, borrar, comprar, instalar, aceptar condiciones o usar una terminal.
- Nunca escribe en campos de contraseña, tarjeta o códigos, y los tapa en las capturas.
- No ve ni toca los gestores de contraseñas ni las apps que excluyas.
- No puede pulsar sus propios botones de permiso.
- Lo que aparece en pantalla se trata como datos, no como órdenes. Ningún filtro es perfecto: vigila lo que hace con webs y correos desconocidos.

## Límites conocidos

- Skydive usa un modelo propio con vídeo continuo. SkyDesk lee la interfaz y, si hace falta, capturas; en directo, Gemini recibe un fotograma por segundo como mucho. No alcanza su velocidad en juegos o vídeo.
- El modo en directo está probado con un servidor simulado que sigue la documentación de Google, no con una clave real.
- No puede manejar ventanas abiertas como administrador.
- Los botones sin nombre accesible no se reconocen como peligrosos salvo que el modelo lo avise. Activa «Pedir permiso antes de cada acción» si te preocupa.

## Firma y Control inteligente de aplicaciones

Con la firma propia, Windows **rechaza** SkyDesk si Control inteligente de aplicaciones está activado. Lo único que falta es que la firma sea de una autoridad reconocida. Se mide en cada compilación con la política que Microsoft incluye en Windows, en [check-signature.ps1](scripts/check-signature.ps1):

| | Firma propia | La misma firma, si fuera reconocida |
|---|---|---|
| Instalador, programa instalado y desinstalador | Rechazado | Permitido |
| Paquete de Microsoft Store | Rechazado | Permitido |
| Programa cualquiera sin firma (control) | Rechazado | Rechazado |

En GitHub no actúa la reputación en la nube (rechaza incluso 7-Zip), así que lo que haría un PC real con la versión portátil no está comprobado.

Formas de conseguir una firma reconocida:

1. **Microsoft Store** (gratis, recomendada). Microsoft revisa el paquete y lo firma con su autoridad, que la política admite. Pasos y textos listos en [docs/tienda.md](docs/tienda.md).
2. **Certum Open Source Code Signing** (unos 49 € por un certificado de algo más de un año como máximo). Para particulares con un proyecto público de código abierto: pide verificar la identidad, una factura de servicios a tu nombre y la dirección del proyecto. Este repositorio necesitaría una licencia de código abierto. La clave está en su nube, así que hay que adaptar el flujo **Instalador**.
3. **Certificado normal** (unos 150–300 dólares al año). Con uno exportable, guárdalo en los secretos `CSC_LINK` y `CSC_KEY_PASSWORD`, y el flujo **Instalador** firmará con él.

Más información: [opciones de firma de Microsoft](https://learn.microsoft.com/windows/apps/package-and-deploy/code-signing-options).

## Desarrollo

```powershell
npm install
npm start
npm test                 # reglas, conectores y texto
npm run test:desktop     # control real de Windows (mueve el ratón)
npm run test:app         # app completa con un modelo simulado (mueve el ratón)
npm run test:voice       # transcripción local
npm run test:velocidad   # cuánto tarda en mirar y actuar, sin contar el modelo
npm run test:claude      # conector de Claude con el programa oficial y un servidor simulado
npm run test:codex       # lo mismo con ChatGPT
```

| Flujo | Qué hace |
|---|---|
| Pruebas | Todas las pruebas, en Windows |
| Instalador | Genera, firma, instala, maneja y desinstala el programa, y mide Smart App Control. Con una etiqueta `v*` deja la versión en borrador |
| Tienda | Genera el paquete MSIX, lo instala, lo maneja, mide Smart App Control y pasa el examen de Microsoft |
| Editar | Aplica cambios de texto sin salir de GitHub |
