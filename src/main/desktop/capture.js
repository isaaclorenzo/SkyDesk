// Captura de pantalla por GDI. Las ventanas de SkyDesk no salen porque usan setContentProtection.
import koffi from 'koffi';

const user32 = koffi.load('user32.dll');
const gdi32 = koffi.load('gdi32.dll');
const GetDC = user32.func('intptr __stdcall GetDC(intptr h)');
const ReleaseDC = user32.func('int __stdcall ReleaseDC(intptr h, intptr dc)');
const CreateCompatibleDC = gdi32.func('intptr __stdcall CreateCompatibleDC(intptr dc)');
const CreateCompatibleBitmap = gdi32.func('intptr __stdcall CreateCompatibleBitmap(intptr dc, int w, int h)');
const SelectObject = gdi32.func('intptr __stdcall SelectObject(intptr dc, intptr o)');
const GetBitmapBits = gdi32.func('int __stdcall GetBitmapBits(intptr bmp, int cb, void* bits)');
const DeleteObject = gdi32.func('int __stdcall DeleteObject(intptr o)');
const DeleteDC = gdi32.func('int __stdcall DeleteDC(intptr dc)');
const SetStretchBltMode = gdi32.func('int __stdcall SetStretchBltMode(intptr dc, int m)');
const StretchBlt = gdi32.func('int __stdcall StretchBlt(intptr d, int x, int y, int w, int h, intptr s, int sx, int sy, int sw, int sh, uint32 rop)');
const GetDIBits = gdi32.func('int __stdcall GetDIBits(intptr dc, intptr bmp, uint32 start, uint32 lines, void* bits, void* info, uint32 usage)');

/** Huella de lo que se ve en una zona, a resolución reducida. Sirve para saber si algo se mueve, sin leer la ventana entera. */
export function pulse(region) {
  const less = Math.max(2, Math.ceil(Math.sqrt((region.w * region.h) / 5e5)));
  const w = Math.max(1, Math.floor(region.w / less));
  const h = Math.max(1, Math.floor(region.h / less));
  const screen = GetDC(0);
  const dc = CreateCompatibleDC(screen);
  const bmp = CreateCompatibleBitmap(screen, w, h);
  const old = SelectObject(dc, bmp);
  try {
    SetStretchBltMode(dc, 3);
    if (!StretchBlt(dc, 0, 0, w, h, screen, region.x, region.y, region.w, region.h, 0x00cc0020)) return null;
    SelectObject(dc, old);
    const px = new Int32Array(w * h);
    if (!GetBitmapBits(bmp, px.byteLength, px)) return null;
    let a = 17;
    for (let i = 0; i < px.length; i++) a = (Math.imul(a, 31) + px[i]) | 0;
    return a;
  } finally {
    DeleteObject(bmp);
    DeleteDC(dc);
    ReleaseDC(0, screen);
  }
}

/** Devuelve BGRA opaco de outW×outH con las zonas `masks` (en píxeles de la región) en negro. */
export function grab(region, outW, outH, masks = []) {
  const screen = GetDC(0);
  const dc = CreateCompatibleDC(screen);
  const bmp = CreateCompatibleBitmap(screen, outW, outH);
  const old = SelectObject(dc, bmp);
  try {
    SetStretchBltMode(dc, 4);
    if (!StretchBlt(dc, 0, 0, outW, outH, screen, region.x, region.y, region.w, region.h, 0x40cc0020)) {
      throw new Error('No se pudo capturar la pantalla');
    }
    const info = Buffer.alloc(44);
    info.writeUInt32LE(40, 0);
    info.writeInt32LE(outW, 4);
    info.writeInt32LE(-outH, 8);
    info.writeUInt16LE(1, 12);
    info.writeUInt16LE(32, 14);
    const px = Buffer.alloc(outW * outH * 4);
    SelectObject(dc, old);
    GetDIBits(dc, bmp, 0, outH, px, info, 0);
    const u32 = new Uint32Array(px.buffer, px.byteOffset, outW * outH);
    for (let i = 0; i < u32.length; i++) u32[i] |= 0xff000000;
    const sx = outW / region.w;
    const sy = outH / region.h;
    for (const m of masks) {
      const x0 = Math.max(0, Math.floor(m.x * sx));
      const x1 = Math.min(outW, Math.ceil((m.x + m.w) * sx));
      const y0 = Math.max(0, Math.floor(m.y * sy));
      const y1 = Math.min(outH, Math.ceil((m.y + m.h) * sy));
      for (let y = y0; y < y1; y++) if (x1 > x0) u32.fill(0xff000000, y * outW + x0, y * outW + x1);
    }
    return px;
  } finally {
    DeleteObject(bmp);
    DeleteDC(dc);
    ReleaseDC(0, screen);
  }
}
