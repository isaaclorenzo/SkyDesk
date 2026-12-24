# Política de privacidad de SkyDesk

Última actualización: 24 de diciembre de 2026.

SkyDesk no tiene servidores propios, publicidad ni estadísticas de uso. Quien lo desarrolla no recibe ningún dato tuyo.

## Qué se envía y a quién

Cuando le pides algo, SkyDesk envía **a la IA que tú hayas elegido en Ajustes** lo que necesita para hacerlo: tu petición, el texto y los controles de las ventanas que usa, capturas de pantalla y tus preferencias guardadas. Eso puede incluir datos personales que tengas a la vista.

| Si eliges | Los datos van a |
|---|---|
| ChatGPT | OpenAI, a través de su programa oficial y con tu cuenta |
| Claude | Anthropic, a través de su programa oficial y con tu cuenta |
| Gemini | Google, con tu clave de Google AI Studio. En el nivel gratuito Google puede revisar lo que envías |
| OpenCode | El proveedor del modelo que uses en OpenCode. Algunos modelos gratuitos guardan datos |
| Otro servidor | La dirección que tú escribas |

Si cambias de IA, a la nueva no se le envía lo que hablaste con la anterior.

Cada uno aplica su propia política de privacidad y puede guardar su propio historial.

**Voz.** El micrófono solo se usa cuando lo activas. La transcripción se hace en tu PC, salvo que elijas Google AI Studio; en ese caso el audio va a Google. Si tu IA es Gemini, o si lo eliges en Ajustes, al pulsar el micrófono hablas **en directo**: mientras la conversación está abierta Google recibe todo lo que oye el micrófono y una imagen de la pantalla por segundo como mucho, aunque no le pidas nada; se corta en cuanto pulsas detener. Para evitarlo, elige «Frase a frase» en Ajustes > Voz. La primera vez se descarga el modelo de voz de huggingface.co.

## Qué se guarda en tu PC

Tus ajustes, preferencias y rutinas, las claves de API que escribas (cifradas con tu usuario de Windows), el modelo de voz y un registro de errores internos. Está en la carpeta `SkyDesk` de `%APPDATA%`.

## Qué controlas tú

- Elegir la IA, o usar una que funcione en tu propio PC, como Ollama. Así nada sale de él.
- Excluir aplicaciones en Ajustes: SkyDesk no las ve ni las toca.
- Desactivar las capturas automáticas y pedir permiso antes de cada acción.
- Ver y borrar en Ajustes lo que recuerda.
- Borrar la carpeta de datos cuando quieras.

SkyDesk no escribe en campos de contraseña, tarjeta o códigos y los tapa en las capturas que envía. Ningún filtro es perfecto: no lo uses con información que no quieras compartir con la IA elegida.

## Contacto

Dudas, problemas o respuestas inapropiadas de la IA: [abre un aviso en GitHub](https://github.com/isaaclorenzo/SkyDesk/issues). Es público, no incluyas datos personales.
