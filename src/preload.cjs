const { contextBridge, ipcRenderer } = require('electron');
contextBridge.exposeInMainWorld('sky', {
  invoke: (channel, ...args) => ipcRenderer.invoke(`sky:${channel}`, ...args),
  on: (fn) => { ipcRenderer.on('sky:event', (_e, m) => fn(m)); },
});
