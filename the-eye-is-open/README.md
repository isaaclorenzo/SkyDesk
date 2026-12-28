# 👁️ The Eye Is Open

De día, una granja adorable donde todo tiene ojos saltones. A las **9 de la noche** llega el tornado, y dentro del tornado hay **un Ojo**.

Enganchas cosas y las arrancas de la tormenta. Cada tirón hace ruido. Si entre todos hacéis demasiado, el Ojo se abre… y ve todo lo que se mueve.

| Lo que da miedo | La regla |
|---|---|
| 👁️ **El Ojo** | Se despierta con el ruido de todos y avisa unos segundos antes. Con él abierto, ni un paso. El juego dice quién lo despertó |
| 🌾 **Los espantapájaros** | Solo se mueven cuando nadie los mira |
| 🐄 **Los impostores** | Parecen tu vaca, pero el nombre está mal escrito («Muonado») y a ratos se les ponen los ojos rojos. Si lo sueltas, premio. Si lo metes en casa, se apaga la luz y se come la mitad del tarro |
| 💀 **THE HOLLOW** | Llega pasadas las 4 de la madrugada. Hasta los otros dibujos se esconden de él. O tiráis todos juntos, o se os lleva a todos, también a quien se esconda en casa |
| 🕯️ **Dos velas por noche** | Si llegas a las 6 con una encendida, tu racha crece: +10 % de dinero por noche, hasta +100 %. Si pierdes las dos, la racha vuelve a cero |
| ☠️ **El peligro** | Cada noche que sobrevives, la siguiente es más difícil y paga mejor. Y la tormenta **aprende**: doce reglas nuevas con nombre, que se anuncian la noche que llegan (ver «La tormenta aprende»). El peligro no baja nunca: si te llevan, te espera la misma noche |
| 🏚️ **La casa abandonada** | De noche se puede entrar. Registras cajones y, si oyes pasos en la escalera, te metes en una cama |
| 🎣 **La cuota** | Para que la noche cuente hay que arrancar algo: 1 cosa al principio, hasta 6 en las noches altas. Desde casa, con luz, no se puede tirar |

### La historia

Hace sesenta años, ocho niños pasaban las noches solos en esta granja. Su almanaque tenía algo raro: **lo que se escribía en él, ocurría**. Así que dibujaron un ojo para que alguien los cuidara, y debajo pusieron: *«Si algo se mueve de noche, ponlo a salvo»*. El Ojo no es malo. Obedece una frase mal escrita. Todas las criaturas son dibujos de aquellos niños, y cada regla sale de lo que pusieron debajo.

- **Cada noche cae una página** (son 12). La ve todo el servidor y cada jugador lee la suya, así que encontrarla juntos no le quita nada a nadie.
- **Son tres libros.** Al reunir las 12 páginas se elige un final entre dos. Después el libro empieza otra vez, y alguien ha estado escribiendo en los márgenes. El tercero lo escribe Rose, que ha vuelto a casa, y termina con una puerta: 36 noches de historia, y luego llegan postales.
- **Hay dos códigos secretos** escondidos en las páginas (la primera letra de cada una), uno en el primer libro y otro en el tercero. No los anuncies: que los descubra la gente.
- Leer da **recuerdos** que cambian cómo juegas, como calcetines que hacen menos ruido o unas gafas que delatan a los impostores. Solo se lleva uno.

### Ninguna noche igual a otra

Cada noche se monta con cuatro capas, y cada jugador lleva en su partida guardada un cuaderno con las que ya ha vivido:

| Capa | Opciones | Ejemplo |
|---|---|---|
| Qué anda suelto | 13 noches del almanaque | *Suppertime*: la cabra |
| Qué se ha tragado el tornado | 9 temas | *It ate every bathroom*: dos de cada tres cosas de la parte baja son de baño |
| Qué pasa a la una de la madrugada | 10 sorpresas de medio minuto | El Ojo tiene una pesadilla, todo pesa menos y se cogen estrellas saltando, la rayuela se enciende… |
| En qué papel se imprime | 5 colores, más las 4 tormentas especiales | Verde musgo, lila, gris de periódico… |

Jugando solo, en la simulación, la primera mezcla repetida de las tres primeras capas llega hacia la noche 770 (unas 77 horas de juego). En grupo se elige mirando los cuadernos de todos. Lo único que no se puede evitar: si entras a un servidor con la noche ya empezada, te toca la que estén jugando los demás.

Todo está en `src/shared/Nights.luau`. Para añadir un tema basta con una línea en `Nights.Hauls`.

### Las trece noches del almanaque

Al atardecer, la radio dice qué toca. Primero salen las criaturas que aún no conoces, de una en una; después vuelve siempre la que hace más tiempo que no ves.

| Criatura | La regla |
|---|---|
| 🐐 **La cabra de June** | Toca la campana y te llama por tu nombre. Suelta la cuerda: quien sigue tirando ha contestado |
| 🏮 **El farol de Etta** | Un farol de más en el campo, con un regalo debajo. Se coge solo mientras está apagado |
| 🐕 **El perro de Pearl** | Es tímido. No lo mires fijamente… y se sienta justo delante del tornado |
| 🪆 **La muñeca de Sam** | Alguien la lleva a la espalda. Pásasela a otro o tírala al pozo antes de que acabe el tiempo |
| 🕛 **Miss Noon** | Una maestra con cara de reloj. Contesta a su pregunta y no te vayas |
| 👥 **The Extra One** | Walt dibujó un niño de más. Se pone el avatar de alguien que está jugando (si estás a solas, el tuyo) y se te acerca con el nombre mal escrito. Apúntale con la luz hasta que se deshaga |

También hay noches de niebla, de apagón, de oro y de los tres espantapájaros a la vez, y otras que juntan dos criaturas.

Cada noche trae además **dos encargos** de siete, y cada uno se hace de una manera distinta:

| Encargo | Cómo se hace | Qué da |
|---|---|---|
| 🌬️ El molino | Corriendo en círculos | 40 segundos en que el Ojo no oye a nadie |
| 🔔 La campana del granero | Saltando para agarrar la cuerda (hace ruido) | Todo lo que camina se va 40 segundos |
| 🕯️ Las tumbas | Quieto en cada una, o la cerilla se apaga | Una vela para quien ayude |
| 🪣 El pozo | Llevándole algo robado a la tormenta | Paga el doble |
| ☎️ El teléfono | «Rose says»: obedece solo si lo dice Rose | Dinero, y lo que se oye al otro lado |
| 🐔 La gallina de June | Persiguiéndola hasta que se canse | Era de oro |
| ✉️ La carta de Tom | Llevándola del granero a la casa sin que te lleven | Cuenta como un tirón más |

### El periódico de la mañana

A las 6 entra girando *The Morning Almanac*: cómo te ha ido y tres titulares con nombres sobre lo que ha pasado en el servidor («WHO WOKE IT? IT WAS ANA. x4. WE CHECKED»). Está pensado para que la gente le haga una captura. Los titulares están en `src/server/Paper.luau`; añadir uno es una línea.

### La casa abandonada

La puerta solo abre de noche. Arriba está el dormitorio de los ocho niños: ocho camas, ocho muebles y una ventana redonda desde la que el Ojo mira, pero no puede entrar. Dentro manda otra regla, la de **Mother**, la única criatura que no dibujó nadie.

- **Registrar.** Cada noche hay un dibujo original (**+2 % de dinero para siempre**, son ocho), una vela si te falta y dinero. Los cajones chirrían: cuantos más abras, antes sube Ella.
- **Pasos en la escalera.** Hay unos cinco segundos para meterse en una cama. Ella pasa contando. A quien pille levantado lo pone en la calle: la primera vez solo eso, después te lleva la tormenta y pierdes una vela.
- **Las ocho camas.** Lleva sesenta años contando siete. Entre todos podéis acostar cosas robadas al tornado, hasta siete. La octava tiene que ser una persona. Si le salen ocho, hay premio grande para todos los que estén dentro y esa noche ya no vuelve a subir.

La aventura se anuncia sola en la pantalla cuando ya has encontrado la página de esa noche. Los números están en `Almanac.Mother`, y la lógica, en `src/server/House.luau`.

El único sitio seguro ahí fuera es tu parcela, **mientras haya luz**, pero desde ella no se puede tirar. Nadie pierde nunca sus objetos.

La versión alegre sigue intacta en `rob-a-tornado`. Son dos juegos distintos y guardan partidas distintas. El juego está en inglés; esta guía y los comentarios del código, en español.

### El estilo: almanaque de tinta roja

De día es un almanaque de granja coloreado a mano. A las 9 la tinta sale del tornado y se come el color: queda papel claro y siluetas negras. Las reglas del juego se leen en los colores:

- **Rojo = te está viendo.** No se usa en nada más del mundo: el Ojo abierto, los ojos de los espantapájaros y los impostores. Tenlo en cuenta si añades cosas.
- **Amarillo = refugio**: farolas, linterna, tu parcela.
- **El color solo sobrevive donde hay luz.** Si se apagan tus faroles, tus cosas también se vuelven tinta.
- Cada noche especial se imprime en otro papel: naranja, azul hielo, rosa de feria y, en la del Vacío, negro con tiza blanca.

Todo sale de `src/client/Ink.luau`. Las paletas están al principio del archivo.

### Texturas y efectos

- **21 materiales** (tablones, corteza, tierra agrietada, tejas, óxido, saco…) hechos a partir de escaneos de [Poly Haven](https://polyhaven.com) y [ambientCG](https://ambientcg.com), redibujados como grabados a tinta. No llevan color: lo pone cada pieza, y por eso la noche puede entintarlos.
- **9 hojas de partículas animadas**: humo, tinta, hojas, papeles rotos, plumas, chispas, ondas, llamas y viento.
- **El aire cambia con la noche**: papeles en la normal, cenizas en la de brasas, nieve en la helada, confeti en la de feria y motas moradas en la del Vacío.
- **Cuando el Ojo se abre, todo lo que flota se queda quieto.** Es otra pista, además del silencio: tú tampoco te muevas.

Quién lleva cada material se elige en `bake/Skins.luau`. Las recetas de los efectos están en `src/client/Vfx.luau`. Los créditos, en `assets/CREDITOS.md`.

## 1. Abrirlo en Roblox Studio (5 minutos)

1. Descarga `TheEyeIsOpen.rbxlx` y ábrelo con doble clic (o *File → Open from File*). Lo trae todo menos los sonidos y las texturas propias, que se suben a tu cuenta (apartado 2).
2. *File → Publish to Roblox As…* y crea una experiencia **nueva y privada** (no encima de Rob a Tornado).
3. *File → Game Settings → Security →* activa **Enable Studio Access to API Services**. Sin esto se juega, pero no se guarda.
4. Pon el **tamaño del servidor en 8**: hay 8 parcelas.
5. Pulsa **Play** (F5) y mira la ventana *Output*: no debería salir nada en rojo.

### Lista de prueba en Studio
El juego está probado en un simulador que imita a Roblox, no en Roblox de verdad. Dedica 10 minutos a confirmarlo:

- [ ] **El cielo de papel** se ve en franjas planas, con un sol dormido de día. Pruébalo también con la calidad gráfica al mínimo. Si las franjas salen lavadas, baja `atmosphere.Density` en `src/client/Ink.luau`.
- [ ] **Los contornos negros** salen alrededor de árboles, parcelas, objetos y monstruos, y el juego sigue fluido.
- [ ] De noche las siluetas se distinguen bien. Las paletas y la luz están en `src/client/Ink.luau`.
- [ ] La linterna y las farolas de las parcelas alumbran.
- [ ] Haces ruido, el Ojo avisa y se abre. Si te mueves, te lleva (la primera vez solo te avisa).
- [ ] Un espantapájaros se para cuando lo miras y avanza cuando no. Son tres distintos (saco, calabaza y cráneo) y, cuanto más cerca, más extienden los brazos.
- [ ] En un **móvil** va fluido en plena noche. El juego ya quita adornos en pantallas táctiles (`World.lite` y `ItemVisual.strip`); si aún va justo, sube el `0.105` de `ItemVisual.strip` a `0.13`.
- [ ] Al entrar por primera vez salen cinco láminas con la historia. Se pasan tocando, y **SKIP** las quita.
- [ ] Al atardecer suena la radio y dice qué noche toca. En la noche 2 sale la primera criatura nueva.
- [ ] Dos noches seguidas se ven y se juegan distintas: otro color, otras cosas en el tornado y otra sorpresa a la 1:00 AM.
- [ ] El botón **ALMANAC** abre el libro: esta noche, dibujos, páginas y recuerdos.
- [ ] Las criaturas caminan sin temblar, y la muñeca va bien colocada en la espalda.
- [ ] En una noche de niebla (*Low Cloud*) aún se ve lo justo para jugar. Si es demasiado, baja el `0.4` de `Ink.fog` en `src/client/Ink.luau`.
- [ ] El susto se quita solo y puedes seguir jugando.
- [ ] Amanece, entra girando el periódico con los titulares y la racha se guarda al volver a entrar.
- [ ] *Test → Device Emulator* con un móvil: los botones no tapan el joystick.
- [ ] *Test → Clients and Servers* con 2 jugadores: el Ojo se abre para los dos a la vez.

Si algo sale en rojo, copia el texto de *Output* y me lo pasas.

## 2. Sonidos y texturas: hazlo antes que nada

### Sonidos

En un juego de terror, el sonido es la mitad del miedo. Hay 33 archivos originales en `audio`: susurros, latido, el gruñido del Ojo, el susto… Hasta que los subas se usan los que trae Roblox, y algunos no suenan.

Studio → *Asset Manager* → importar la carpeta `audio` → copiar cada número en `ReplicatedStorage > Shared > Config`, en `Config.Sounds`. El archivo y la línea se llaman igual.

### Texturas

Roblox no deja meter imágenes dentro del archivo del juego: tienen que estar en tu cuenta. Hasta entonces se ven los materiales y partículas de Roblox, y las hojas animadas que no tienen equivalente (onda, viento y salpicaduras en pantalla) no salen.

Sin clave ni programas, con el juego ya publicado (aunque sea en privado):

1. Studio → *Asset Manager* → *Import* → elige **las 51 imágenes** de `assets/textures`. No les cambies el nombre.
2. *View → Command Bar*. Copia la línea entera de `tools/texturas_studio.luau`, pégala y pulsa Intro. Tiene que decir «22 materiales puestos».
3. Guarda y publica.

O con una orden (apartado 3): `python3 tools/roblox.py texturas --usuario N`.

- [ ] Compruébalo: el campo tiene grietas dibujadas, el granero vetas, y al correr sale polvo. Si algo se ve gris o a cuadros, a esa imagen le falta la revisión de Roblox: suele tardar unos minutos.
- [ ] Las piezas ovaladas (colinas, cuerpos de animales) se ven lisas: Roblox no garantiza materiales en ellas, y el dibujo cuenta con eso.

## 3. Lo demás que puedes rellenar en `Config`

Todo lo que vale `0` está apagado y los jugadores no lo ven.

| Qué | Dónde se crea | Dónde se pega |
|---|---|---|
| 6 pases (el nuevo es **Extra Candle**: 3 velas por noche) | Creator Hub → *Monetization → Passes* | `Config.Passes`, campo `id` |
| 7 productos | *Monetization → Developer Products* | `Config.Products`, campo `id` |
| Tu grupo | Roblox → *Communities* | `Config.GroupId` |
| 10 insignias, ya dibujadas y con sus textos en `marketing/insignias` | *⋯ → Create Badge* (5 gratis al día) | `Config.Badges` |
| Códigos: `DONTMOVE`, `NINEPM`, `DCUK` y dos secretos | Los inventas tú | `Config.Codes` |

`suggested` es un precio orientativo en Robux; el real se pone en Creator Hub, y la tienda del juego enseña siempre el real. Los 13 iconos están en `marketing/tienda`.

**Servidores privados:** otra fuente de Robux que ya funciona con este juego. Se activan en Creator Hub → *Audience → Advanced Settings*, con el juego público.

### Subirlo todo con una orden

`tools/roblox.py` crea los pases y productos con su icono, sube sonidos e imágenes, guarda el juego y apunta cada número en `Config`. Se puede repetir: no duplica nada. **Solo publica si añades `--publicar`.**

```
python3 tools/roblox.py plan                              # qué falta, sin conectarse
python3 tools/roblox.py tienda   --universo U
python3 tools/roblox.py sonidos  --usuario N --maximo 10  # sin verificar tu identidad: 10 al mes
python3 tools/roblox.py texturas --usuario N
lune run bake/variants                                    # crea los materiales con esos números
rojo build -o TheEyeIsOpen.rbxlx                          # para que el juego lleve los números nuevos
python3 tools/roblox.py juego    --lugar L                # guarda sin publicar
python3 tools/roblox.py probar   --universo U --lugar L   # carga el código en el motor real
python3 tools/roblox.py imagenes --usuario N --lugar L
```

Necesita una clave de API tuya (Creator Hub → *Open Cloud → API Keys*) en la variable `ROBLOX_API_KEY`. No la escribas en ningún archivo ni la pegues en un chat.

## 4. Edades: esto cambia respecto al juego alegre

- En el cuestionario de contenido, contesta que **sí hay sustos y tensión**. No hay sangre ni violencia realista. Lo esperable es una clasificación **Moderate (9+)**.
- Eso te deja fuera de los más pequeños (5–8), y a cambio entras en un género que ahora mismo funciona muy bien con los de 9 en adelante.
- Contesta con sinceridad: si la clasificación no cuadra con el juego, Roblox puede retirarlo.
- Hay un interruptor de **Jumpscares** en los ajustes, para quien no quiera sustos.
- Un juego nuevo empieza visible solo para jugadores de 16+ con la edad verificada, hasta pasar los requisitos. Empieza ese trámite **cuanto antes** y confirma las normas actuales en [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select).

## 5. Lanzamiento

**Nombre:** `The Eye Is Open 👁️ [HORROR]`. No he podido comprobar si ya existe: **búscalo en Roblox antes de publicar**.

**Imágenes** (carpeta `marketing`): `icono.png` y cuatro miniaturas de 1920×1080. Sube las cuatro y deja que Roblox compare cuál funciona mejor.

**Descripción** (en inglés, lista para pegar):

> By day it's a cute little farm. At 9 PM, the storm opens its eye. 👁️
> 🎣 Hook cows, toilets and buses right out of the tornado
> 🤫 Every pull makes noise. Too much, and IT WAKES UP
> 🧍 The Eye is open? DON'T. MOVE.
> 🌾 Never look away from the scarecrows
> 🐄 "Muonado" is not a cow. DROP IT
> 🐐 The goat knows your name. DON'T ANSWER
> 📜 One page falls every night. Twelve of them tell you why
> 🕯️ Survive until 6 AM and keep your streak alive
> Code: DONTMOVE

**Vídeos cortos.** Cada regla es un vídeo de 10 segundos:
1. Ocho personas quietas como estatuas y una que se mueve.
2. «¿Ves lo que está mal en esta vaca?» (el nombre).
3. Miras atrás, el espantapájaros está lejos. Miras otra vez. Ya no.
4. El mensaje de quién despertó al Ojo, y la reacción de sus amigos.
5. La muñeca: diez segundos en la cuenta atrás y todos huyendo de ti.
6. «Si la cabra dice tu nombre, no hagas esto.»
7. «Cuenta a tus amigos. Uno no lo es.» (el nombre mal escrito, y luego el disfraz que se cae).
8. Los pasos en la escalera y ocho personas peleándose por siete camas.
9. «Rose says»: ocho personas obedeciendo a un teléfono a medianoche, y una que se equivoca.
10. La portada del periódico con el nombre de tu amigo: «WHO WOKE IT?».
11. «¿Qué dicen las primeras letras de las páginas?» Guárdalo para cuando ya haya gente jugando.

**Primera semana**
1. **Días 1–2, sin gastar.** Juega con 5–10 amigos y mira en *Analytics* en qué paso se va la gente.
2. **Días 3–4.** Arregla lo que más eche a la gente. Publica 2–3 vídeos al día.
3. **Sábado.** Publica una novedad y prueba 10–15 $ de anuncios. Sube la inversión **solo** si la gente se queda.
4. **Cada sábado,** una criatura o regla nueva y un código.

Que se haga viral no lo puede garantizar nadie. Lo que sí tiene es una regla que se entiende en un segundo y momentos que dan ganas de grabar.

**Ideas para actualizar:** un dibujo nuevo de alguno de los niños (cada uno es una criatura y una regla), qué hay detrás de la puerta de la escalera, un segundo Ojo, un modo difícil de una sola vela, una decimotercera cosa que la tormenta pueda aprender.

## 6. Ajustar la dificultad

Todos los números del terror están juntos en `src/shared/Horror.luau` (en Studio, `ReplicatedStorage > Shared > Horror`): cuánto ruido hace un tirón, cuánto dura el Ojo abierto, lo rápido que van los espantapájaros, cuántos impostores salen. Los de las criaturas nuevas, los encargos y las noches están en `src/shared/Almanac.luau`.

**Cada noche que sobrevives es más difícil que la anterior.** Todo sale de un número, el peligro, y de `Horror.heat`, que lo convierte en algo entre 0 y 1. Si lo quieres más suave, sube el 9 de esa fórmula; si lo quieres más duro, bájalo. En grupo, lo que comparten todos (tornado, Ojo, criaturas) usa la media de los presentes; la cuota y la paga son de cada uno.

**La tormenta aprende.** Además de los números, hay doce reglas con nombre. Cada una llega a su nivel, el periódico avisa la mañana antes («IT HAS LEARNED SOMETHING NEW») y esa noche una ficha dice cuál es. En el almanaque queda la lista, con la siguiente tapada. Así quien pierde sabe con qué ha perdido.

| Peligro | Regla | Qué cambia |
|---|---|---|
| 2 | *One is not enough* | Hace falta más de una cosa para que la noche cuente |
| 3 | *It learned to blink* | A veces cierra y vuelve a abrir |
| 4 | *Two drawings at a time* | De madrugada sale un segundo dibujo |
| 5 | *One more scarecrow* | Un espantapájaros más |
| 6 | *It found the fuse box* | Hacia las 2 y hacia las 4 de la madrugada, una parcela se queda 16 segundos a oscuras |
| 8 | *The drawings sleep less* | El segundo dibujo sale antes de medianoche |
| 10 | *It learned to pretend* | Puede parpadear dos veces seguidas |
| 12 | *It remembers who woke it* | A quien la despertó no le perdona ni un paso corto |
| 15 | *She can't sleep either* | En la casa, Mother sube antes |
| 18 | *Three drawings at a time* | Al final de la noche, tres dibujos |
| 22 | *Scarecrows stopped resting* | Los espantapájaros ya no descansan después de coger a alguien |
| 30 | *It knows your name* | La radio dice tu nombre. Ya no le queda nada por aprender |

Están en `Horror.Rules`. Para retrasar una, cambia su `at`.

Cuántos robots prudentes llegan al amanecer, con las trece noches y cuatro jugadores por partida:

| Peligro | Llegan | |
|---|---|---|
| 1 | 44 de 52 | 85 % |
| 5 | 73 de 104 | 70 % |
| 10 | 61 de 104 | 59 % |
| 20 | 20 de 52 | 38 % |

Es una estimación: al repetir la medida con otras noches, cada fila puede moverse unos diez puntos.

Los robots juegan siempre con el equipo del primer día, así que en los peligros altos una persona con mejores cuerdas debería irles por delante. Con gente de verdad puede cambiar: míralo en tus primeras partidas.

## 7. Para programadores

`src/server` manda en todo; `src/client` dibuja; `src/shared` son datos y fórmulas.

```
rojo build -o TheEyeIsOpen.rbxlx       # reconstruir el archivo de Studio
lune run bake/items|launchers|map|monsters   # regenerar modelos y mapa
python3 tools/texturas.py              # descargar y redibujar las texturas
python3 tools/sprites.py               # las hojas de partículas
lune run bake/variants                 # materiales de Roblox a partir de las texturas
lune run tests/vfx_shots carpeta Fire  # capturas con texturas y efectos (cuarto dato «roblox»: sin imágenes propias)
lune run tests/efectos                 # las partículas: colores, topes en móvil y el aire parado con el Ojo
python3 tools/audio.py [parte]         # sonidos: effects, wind, music, horror, night, almanac, house
lune run tests/horror                  # reglas de la noche, una por una
lune run tests/almanac cabra           # criaturas, encargos y final (cabra, perro, noon, noches, historia, encargos, sorpresas, peligro, escalera, reglas)
lune run tests/casa                    # la casa abandonada, de principio a fin
lune run tests/extra                   # The Extra One: disfraz, nombre, aviso y premio
lune run tests/casa_shots carpeta      # capturas del dormitorio y de Mother (extra_shots: las de The Extra One)
lune run tests/survive 4 1 Supper      # ¿se puede ganar esa noche? 4 jugadores prudentes, semilla 1
lune run tests/survive 4 1 Plain Toys  # la noche normal con una sorpresa concreta a la una
lune run tests/survive 4 1 Plain - 8   # la noche normal con peligro 8
lune run tests/noches 800              # cuántas noches pasan hasta que se repite una mezcla
lune run tests/peligro_shots carpeta 15  # el tornado y el amanecer con peligro 15
lune run tests/almanac_shots carpeta mundo   # capturas de las criaturas (o "libro": la interfaz; "papeles": los colores y temas)
lune run tests/scenarios               # situaciones límite (guardado, compras, tramposos…)
lune run tests/play 7                  # partida de 7 minutos con jugadores robot
lune run tests/arrival 0 100 330 352   # cuánto tarda alguien nuevo en conseguir algo
lune run tests/place                   # comprobar el archivo final
lune run tests/weight                  # cuántas piezas ve un ordenador y cuántas un móvil
lune run tests/tormentas carpeta Ice    # captura de una noche especial (Normal: sol, tienda y álbum)
lune run tests/tienda salida.json      # los dibujos de los iconos de la tienda (con «insignias» detrás, los de las insignias)
lune run tests/diario_shots carpeta    # el periódico, la regla nueva y la escalera (encargos_shots, campo_shots, puerta_shots…)
python3 tests/tienda_falsa.py          # prueba tools/roblox.py contra un Roblox de mentira
lune run tests/gallery salida.json     # monstruos, impostores y el Ojo, para el visor 3D
```
