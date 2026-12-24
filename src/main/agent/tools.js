// Herramientas que ve el modelo. El mismo esquema sirve para todos los proveedores.
export const ACTIONS = ['click', 'double_click', 'right_click', 'hover', 'drag', 'type', 'set_text', 'key', 'scroll', 'wait', 'wait_for', 'open_app', 'open_url', 'focus_window'];

const num = (description) => ({ type: 'number', description });
const str = (description) => ({ type: 'string', description });

export const TOOLS = [
  {
    name: 'act',
    description: 'Ejecuta en orden una lista de acciones en el PC y devuelve cómo queda la pantalla. Agrupa en una sola llamada todos los pasos que ya puedas prever. Se detiene en el primer fallo.',
    parameters: {
      type: 'object',
      properties: {
        actions: {
          type: 'array',
          description: 'Acciones en orden',
          items: {
            type: 'object',
            properties: {
              do: { type: 'string', enum: ACTIONS, description: 'type escribe donde está el foco (o en id); set_text sustituye todo el contenido del campo id; wait_for espera a que text aparezca en la ventana' },
              id: num('Número del elemento, tal como aparece entre corchetes. Es lo preferible si ya lo has visto.'),
              x: num('Coordenada x, solo si el elemento no tiene número'),
              y: num('Coordenada y, solo si el elemento no tiene número'),
              to_id: num('drag: elemento de destino'),
              to_x: num('drag: x de destino'),
              to_y: num('drag: y de destino'),
              text: str('type, set_text: texto. wait_for: texto que se espera'),
              gone: { type: 'boolean', description: 'wait_for: true para esperar a que text desaparezca' },
              keys: str('key: combinación, por ejemplo ctrl+s, enter, alt+tab'),
              direction: { type: 'string', enum: ['up', 'down', 'left', 'right'], description: 'scroll: dirección' },
              amount: num('scroll: muescas (3 por defecto). wait: milisegundos (máximo 5000). wait_for: milisegundos como mucho (30000 por defecto, máximo 240000)'),
              target: str('open_app: nombre de la app o carpeta (Descargas, Documentos…). open_url: dirección completa. focus_window: parte del título o del proceso. click, type, set_text, scroll…: nombre visible de un elemento que aún no has visto; se espera a que aparezca. Alternativas con |'),
              risk: str('Rellénalo solo si la acción envía, publica, borra, compra, instala o no se puede deshacer: di qué hace, en pocas palabras'),
            },
            required: ['do'],
          },
        },
        screenshot: { type: 'boolean', description: 'true si además necesitas ver la imagen (juegos, lienzos, gráficos, vídeo)' },
        final: str('Tu frase final para el usuario, si con este lote la petición queda hecha y no necesitas ver el resultado. Solo se dice si todo sale bien, y ahorra una vuelta entera.'),
      },
      required: ['actions'],
    },
  },
  {
    name: 'look',
    description: 'Mira la pantalla sin tocar nada. Devuelve los elementos de la ventana activa y, si lo pides, una captura.',
    parameters: { type: 'object', properties: { screenshot: { type: 'boolean', description: 'true para recibir también la imagen' } } },
  },
  {
    name: 'read',
    description: 'Lee el texto completo de un documento, correo, página o campo, también lo que no cabe en pantalla. Mejor que desplazarse para leer.',
    parameters: { type: 'object', properties: { id: num('Elemento que se lee. Sin él, el documento principal de la ventana.') } },
  },
  {
    name: 'annotate',
    description: 'Dibuja o escribe sobre la pantalla para señalar o explicar algo al usuario, sin tocar nada. Úsalo cuando pida que le enseñes, le guíes o le dibujes algo.',
    parameters: {
      type: 'object',
      properties: {
        clear: { type: 'boolean', description: 'true para borrar antes lo dibujado' },
        wait: { type: 'boolean', description: 'true para esperar a que el usuario haga ese paso y recibir la pantalla nueva: sirve para guiarle paso a paso' },
        items: {
          type: 'array',
          items: {
            type: 'object',
            properties: {
              kind: { type: 'string', enum: ['box', 'circle', 'arrow', 'note', 'text', 'line'], description: 'text: texto grande. line: trazo libre que pasa por points' },
              id: num('Elemento que se señala'),
              x: num('x si no hay elemento'),
              y: num('y si no hay elemento'),
              w: num('box, circle sin elemento: ancho desde x'),
              h: num('box, circle sin elemento: alto desde y'),
              points: str('line: puntos «x,y» separados por espacios'),
              fill: { type: 'boolean', description: 'line, box, circle: true para rellenar la figura' },
              color: str('Color #rrggbb'),
              text: str('Texto breve que acompaña'),
            },
            required: ['kind'],
          },
        },
        style: {
          type: 'object',
          description: 'Aspecto de tus textos en pantalla, si el usuario pide cambiarlo',
          properties: { text: str('Color del texto, #rrggbb'), background: str('Color del fondo, #rrggbb'), size: { type: 'string', enum: ['small', 'normal', 'large'] } },
        },
      },
    },
  },
  {
    name: 'remember',
    description: 'Propone guardar una preferencia duradera del usuario. Solo si el propio usuario la ha dicho.',
    parameters: { type: 'object', properties: { note: str('La preferencia, en una frase') }, required: ['note'] },
  },
];
