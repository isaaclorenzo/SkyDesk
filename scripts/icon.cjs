// Genera build/icon.png a partir del SVG. Uso: electron scripts/icon.cjs [copia]
const { app, BrowserWindow } = require('electron');
const fs = require('fs');
const path = require('path');
app.disableHardwareAcceleration();
app.whenReady().then(async () => {
  const dir = path.join(__dirname, '..', 'build');
  const w = new BrowserWindow({ width: 256, height: 256, show: false, frame: false, transparent: true, webPreferences: { offscreen: true } });
  await w.loadURL('about:blank');
  const src = `data:image/svg+xml;base64,${fs.readFileSync(path.join(dir, 'icon.svg')).toString('base64')}`;
  const url = await w.webContents.executeJavaScript(`new Promise((ok,ko)=>{const i=new Image();i.onload=()=>{const c=document.createElement('canvas');c.width=c.height=256;c.getContext('2d').drawImage(i,0,0,256,256);ok(c.toDataURL())};i.onerror=ko;i.src=${JSON.stringify(src)}})`);
  const png = Buffer.from(url.split(',')[1], 'base64');
  fs.writeFileSync(path.join(dir, 'icon.png'), png);
  if (process.argv[2]) fs.writeFileSync(process.argv[2], png);
  app.exit(0);
});
