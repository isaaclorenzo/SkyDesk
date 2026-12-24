const { contextBridge, ipcRenderer } = require('electron');
contextBridge.exposeInMainWorld('sky', {
  // Electron antepone su propio texto al error: se deja solo la explicación.
  invoke: (channel, ...args) => ipcRenderer.invoke(`sky:${channel}`, ...args).catch((e) => { throw new Error(e.message.replace(/^Error invoking remote method '[^']*': (\w*Error: )?/, '')); }),
  on: (fn) => { ipcRenderer.on('sky:event', (_e, m) => fn(m)); },
});
