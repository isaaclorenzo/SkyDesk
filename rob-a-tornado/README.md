# 🌪️ Rob a Tornado

Un tornado gigante se ha tragado una granja entera: vacas, váteres, autobuses, ovnis… Lanzas un gancho, **tiras sin romper la cuerda** y te llevas a casa lo que consigas arrancarle. Si algo pesa demasiado, es el tornado quien te arranca **a ti**.

El juego está en inglés (el idioma con más jugadores; Roblox lo traduce solo). Esta guía y los comentarios del código, en español.

## 1. Abrirlo en Roblox Studio (5 minutos)

1. Descarga `RobATornado.rbxlx` y ábrelo con doble clic (o *File → Open from File*). Lo trae todo: mapa, modelos, código e interfaz.
2. *File → Publish to Roblox As…* y crea la experiencia, **en privado**.
3. *File → Game Settings → Security →* activa **Enable Studio Access to API Services**. Sin esto se puede jugar, pero no se guarda la partida.
4. En la configuración del lugar pon el **tamaño del servidor en 8**. El mapa tiene 8 parcelas: un noveno jugador sería expulsado.
5. Pulsa **Play** (F5). Mira la ventana *Output*: no debería salir nada en rojo.

### Lista de prueba en Studio
Todo esto está probado en un simulador que imita a Roblox, no en Roblox de verdad. Dedica 10 minutos a confirmarlo:

- [ ] Apareces en tu parcela, te cae un pato o ves el tornado, y la flecha amarilla te guía.
- [ ] Enganchas algo, tiras, y soltando en la zona rosa sale PERFECT.
- [ ] Dejas el objeto en tu parcela y el dinero sube.
- [ ] Entras en el tornado a propósito: vuelas, caes bien y puedes seguir jugando.
- [ ] Sales, vuelves a entrar y conservas todo.
- [ ] *Test → Device Emulator* con un móvil: los botones no tapan el joystick.
- [ ] *Test → Clients and Servers* con 2 jugadores: los dos ven las mismas cosas y pueden tirar juntos de una.

Si algo sale en rojo, copia el texto de *Output* y me lo pasas.

## 2. Poner tus números (`ReplicatedStorage > Shared > Config`)

Todo lo que vale `0` está apagado y no lo ven los jugadores. El juego funciona sin tocar nada de esto.

| Qué | Dónde se crea | Dónde se pega |
|---|---|---|
| Sonidos y música (carpeta `audio`, 14 archivos originales) | Studio → *Asset Manager* → importar | `Config.Sounds` |
| 5 pases | Creator Hub → tu juego → *Monetization → Passes* | `Config.Passes`, campo `id` |
| 7 productos | *Monetization → Developer Products* | `Config.Products`, campo `id` |
| Tu grupo (premio por unirse) | Roblox → *Communities* | `Config.GroupId` |
| Códigos de regalo | Los inventas tú | `Config.Codes` |

`suggested` es un precio orientativo en Robux; el precio real se pone en Creator Hub. Mientras no subas los sonidos se usan los que trae Roblox, y no habrá música: **súbelos antes de lanzar**, cambian mucho la sensación.

## 3. Quién podrá jugar (léelo antes de publicar)

Según las normas consultadas en diciembre de 2026, un juego nuevo empieza visible solo para jugadores de **16 años o más** con la edad verificada. Para llegar a los menores, que son buena parte del público de este género, hace falta:

- verificar tu identidad/edad y activar la verificación en dos pasos;
- rellenar el cuestionario de contenido completo (contesta con sinceridad: aquí hay golpes de dibujos animados, sin sangre);
- Roblox Plus/Premium durante 2 meses seguidos, o una tarifa reembolsable;
- 100 partidas de jugadores distintos, muy activos y de 16+ en 60 días, y pasar la revisión.

Empieza estos trámites **cuanto antes**: es lo que más puede frenar el lanzamiento. Las normas cambian: confírmalas en [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select).

## 4. Lanzamiento

**Imágenes** (carpeta `marketing`): `icono.png` y tres miniaturas de 1920×1080 hechas con los modelos del juego. Sube las tres y deja que Roblox compare cuál funciona mejor. Hace falta una miniatura propia para que te recomiende en la página de inicio.

**Nombre:** `Rob a Tornado 🌪️`. En cada actualización: `🌪️ Rob a Tornado! [NOVEDAD]`.

**Descripción** (en inglés, lista para pegar):

> The tornado swallowed EVERYTHING. Steal it back! 🌪️🐄
> 🎣 Hook cows, toilets, buses and UFOs right out of the storm
> 💪 Pull hard, but don't snap the rope!
> 🏡 Fill your yard and earn cash, even while you're away
> 🦆 Team up to pull down THE BIG ONE
> 🌌 Galaxy Storm every hour, on the hour
> Code: TWISTER

**Plan de la primera semana**

1. **Días 1–2, sin gastar.** Juega con 5–10 amigos. Mira en Creator Hub → *Analytics* cuántos se van en el primer minuto y en qué paso del embudo (el juego ya envía esos datos).
2. **Días 3–4.** Arregla lo que más gente eche. Publica 2–3 vídeos cortos al día, empezando por el mejor segundo: el tornado llevándose a alguien, la cuerda a punto de romperse, 8 personas contra el pato gigante.
3. **Sábado.** Es el día de más tráfico: publica una novedad y prueba 10–15 $ diarios de anuncios. Sube la inversión **solo** si la gente se queda.
4. **Cada sábado siguiente,** una actualización y un código nuevo.

**Referencias para comparar** (medianas de Roblox): vuelve al día siguiente un 10,3 %, a los 7 días un 1,6 %, y la sesión dura 9,8 minutos. Por encima de eso, vas bien.

**Ideas de actualizaciones:** volcán en erupción, tornado marino con tiburones, tormenta de Halloween o Navidad, mascotas que ayudan a tirar, cambio de objetos entre amigos, segunda zona del mapa.

## 5. Cómo está pensado

| Momento | Qué pasa |
|---|---|
| Primeros segundos | Si no hay tornado, cae un pato delante del jugador. En las pruebas, el primer objeto llega entre 2 y 20 s |
| 1 minuto | Primera mejora |
| 7 min | Tercera capa de objetos (piano, tractor…) |
| ~1 hora | Primer Storm Rank |
| Cada 6 min | Ciclo completo: el tornado crece de EF1 a EF5, THE BIG ONE y lluvia de objetos |
| Cada hora en punto | Galaxy Storm en todos los servidores a la vez |

- **Nadie pierde lo suyo.** El tornado puede levantar algo de tu parcela, pero si no lo rescatas vuelve solo; si lo rescatas, gana una estrella.
- **Los amigos suman:** +10 % de dinero por cada uno, tirones en equipo e invitaciones con premio.
- **Compras limpias:** sin cajas sorpresa. Las tormentas de pago enseñan sus probabilidades y se ocultan donde la ley las restringe.

## 6. Para programadores

`src/server` manda en todo (dinero, tirones, guardado); `src/client` dibuja; `src/shared` son datos y fórmulas.

```
rojo build -o RobATornado.rbxlx        # reconstruir el archivo de Studio
lune run bake/items|launchers|map      # regenerar modelos y mapa
python3 tools/audio.py                 # regenerar los sonidos
lune run tests/scenarios               # 41 situaciones límite (guardado, compras, tramposos…)
lune run tests/play 7                  # partida de 7 minutos con 4 jugadores robot
lune run tests/arrival 0 100 330 352   # cuánto tarda alguien nuevo en conseguir algo
lune run tests/sim                     # dificultad del tirón y ritmo de progreso
lune run tests/place                   # comprobar el archivo final
```
