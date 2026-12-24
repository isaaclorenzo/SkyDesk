// Herramientas que ve el modelo. El mismo esquema sirve para todos los proveedores.
export const ACTIONS = ['click', 'double_click', 'right_click', 'hover', 'drag', 'type', 'set_text', 'key', 'scroll', 'wait', 'open_app', 'open_url', 'focus_window'];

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
              do: { type: 'string', enum: ACTIONS, description: 'type escribe donde está el foco (o en id); set_text sustituye todo el contenido del campo id' },
              id: num('Número del elemento, tal como aparece entre corchetes. Es lo preferible.'),
              x: num('Coordenada x, solo si el elemento no tiene número'),
              y: num('Coordenada y, solo si el elemento no tiene número'),
              to_id: num('drag: elemento de destino'),
              to_x: num('drag: x de destino'),
              to_y: num('drag: y de destino'),
              text: str('type, set_text: texto'),
              keys: str('key: combinación, por ejemplo ctrl+s, enter, alt+tab'),
              direction: { type: 'string', enum: ['up', 'down', 'left', 'right'], description: 'scroll: dirección' },
              amount: num('scroll: muescas (3 por defecto). wait: milisegundos (máximo 5000)'),
              target: str('open_app: nombre de la app. open_url: dirección completa. focus_window: parte del título o del proceso'),
              risk: str('Rellénalo solo si la acción envía, publica, borra, compra, instala o no se puede deshacer: di qué hace, en pocas palabras'),
            },
            required: ['do'],
          },
        },
        screenshot: { type: 'boolean', description: 'true si además necesitas ver la imagen (juegos, lienzos, gráficos, vídeo)' },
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
    name: 'annotate',
    description: 'Dibuja sobre la pantalla para señalar o explicar algo al usuario, sin tocar nada. Úsalo cuando pida que le enseñes o le guíes.',
    parameters: {
      type: 'object',
      properties: {
        clear: { type: 'boolean', description: 'true para borrar antes lo dibujado' },
        items: {
          type: 'array',
          items: {
            type: 'object',
            properties: {
              kind: { type: 'string', enum: ['box', 'circle', 'arrow', 'note'] },
              id: num('Elemento que se señala'),
              x: num('x si no hay elemento'),
              y: num('y si no hay elemento'),
              text: str('Texto breve que acompaña'),
            },
            required: ['kind'],
          },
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
