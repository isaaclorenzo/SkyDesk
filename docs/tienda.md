# Publicar SkyDesk en Microsoft Store

Es la vía gratuita para que Windows acepte SkyDesk con Control inteligente de aplicaciones activado: Microsoft revisa el paquete y lo firma.

## 1. Cuenta (solo puedes hacerlo tú)

1. Entra en [storedeveloper.microsoft.com](https://storedeveloper.microsoft.com). Tiene que ser desde ahí: otras entradas pueden cobrar unos 19 dólares.
2. Elige **Individual developer**, inicia sesión con tu cuenta de Microsoft y verifica tu identidad con un documento oficial y una foto.
3. En Partner Center, ve a **Apps and games** y reserva el nombre de la app. Si «SkyDesk» está ocupado, elige otro.

## 2. Paquete

En **Product identity** aparecen tres datos. Guárdalos en GitHub, en *Settings > Secrets and variables > Actions > Variables*:

| Dato de Partner Center | Variable |
|---|---|
| Package/Identity/Name | `STORE_IDENTITY` |
| Package/Identity/Publisher | `STORE_PUBLISHER` |
| Package/Properties/PublisherDisplayName | `STORE_PUBLISHER_NAME` |

Lanza el flujo **Tienda** y descarga `SkyDesk-Tienda`. Si el nombre reservado no es «SkyDesk», cambia también `appx.displayName` en `electron-builder.yml`.

## 3. Envío

- **Audiencia: privada**, con el correo de tu cuenta de Microsoft. Hazlo en el primer envío: si empiezas con pública, ya no se puede cambiar a privada. Anthropic no permite ofrecer su inicio de sesión en apps de terceros; para publicarla para todo el mundo habría que quitar antes la opción de Claude.
- **Política de privacidad:** `https://github.com/isaaclorenzo/SkyDesk/blob/main/docs/privacidad.md`
- **Soporte:** `https://github.com/isaaclorenzo/SkyDesk/issues`
- Marca que usa **IA generativa en directo**.

**Descripción:**

> Necesita una IA conectada: ChatGPT o Claude con su programa oficial instalado, OpenCode, una clave gratuita de Google AI Studio o un servidor compatible como Ollama.
>
> SkyDesk es un agente de escritorio para Windows. Le escribes o le hablas y maneja las aplicaciones por ti: pulsa, escribe, lee documentos y te guía paso a paso. Pide permiso antes de enviar, borrar, comprar o instalar. Usa IA generativa, que puede equivocarse. Es un proyecto independiente, sin relación con OpenAI, Anthropic ni Google.

**Por qué necesita `runFullTrust`:**

> SkyDesk es una aplicación de escritorio Win32 (Electron). Usa UI Automation y la entrada simulada de Windows para leer y manejar otras ventanas cuando la persona usuaria lo pide. No requiere permisos de administrador.

**Notas para la certificación:**

> Pulse Ctrl+Alt+Espacio para abrir la barra. En Ajustes elija Google AI Studio y pegue la clave de prueba: [CLAVE]. Abra el Bloc de notas y escriba en la barra: «escribe hola en el Bloc de notas». Esc dos veces lo detiene.

Quien revisa necesita una IA para probarla. Crea para eso una clave gratuita en [aistudio.google.com/apikey](https://aistudio.google.com/apikey), ponla solo en esas notas, nunca en este repositorio, y bórrala cuando termine la revisión.

## Qué está comprobado

En cada compilación, el flujo **Tienda** instala el paquete, lo maneja, mide Smart App Control y pasa el examen de Microsoft (Windows App Certification Kit). El examen se supera; solo falla una prueba opcional, «Blocked executables», que señala textos sueltos dentro de Electron y no cuenta para el resultado. La revisión de Microsoft la hacen además personas, y pueden pedir cambios.
