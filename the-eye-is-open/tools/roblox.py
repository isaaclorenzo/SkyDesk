#!/usr/bin/env python3
"""Sube el juego a Roblox con su API oficial (Open Cloud) y deja los números puestos en Config.luau.

    python3 tools/roblox.py plan                     lo que haría, sin conectarse a nada
    python3 tools/roblox.py tienda   --universo U    crea los pases y productos que falten
    python3 tools/roblox.py sonidos  --usuario N     sube los sonidos que falten
    python3 tools/roblox.py texturas --usuario N     sube las texturas y partículas que falten
    python3 tools/roblox.py imagenes --usuario N --lugar L   icono y miniaturas
    python3 tools/roblox.py juego    --lugar L       guarda el juego SIN publicarlo
    python3 tools/roblox.py juego    --lugar L --publicar    lo publica
    python3 tools/roblox.py probar   --universo U --lugar L  arranca el juego en Roblox y busca errores

La clave se lee de la variable ROBLOX_API_KEY; nunca se escribe en ningún archivo.
Se puede repetir sin miedo: lo que ya tiene número, o ya existe con el mismo nombre, no se crea otra vez.
"""
import argparse, json, os, re, sys, time, urllib.error, urllib.request, uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONFIG = os.path.join(ROOT, "src", "shared", "Config.luau")
BASE = os.environ.get("ROBLOX_API_BASE", "https://apis.roblox.com")
# Sin identificación, Roblox deja subir 10 sonidos al mes: primero los que más miedo dan.
SOUND_ORDER = ["Open", "Stir", "Whisper", "Scare", "Heartbeat", "Night", "LightsOut", "Goat", "Music", "Hook",
               "Dawn", "Radio", "Growl", "Lullaby", "Page", "Giggle"]


class Fallo(Exception):
    pass


# ---------------------------------------------------------------- Config.luau
def read_config():
    with open(CONFIG, encoding="utf-8") as f:
        return f.read()


def block(source, name):
    start = source.index("Config.%s = {" % name)
    return start, source.index("\n}", start) + 2


def entries(source, name):
    a, b = block(source, name)
    found = []
    for m in re.finditer(r"^\t(\w+) = \{(.*?)\},?$(?=\n\t\w|\n\})", source[a:b], re.S | re.M):
        body = m.group(2)
        text = lambda key: re.search(key + r' = "([^"]*)"', body).group(1)
        number = lambda key: int(re.search(key + r" = (\d+)", body).group(1))
        found.append({"key": m.group(1), "id": number(r"\bid"), "name": text("name"),
                      "desc": text("desc"), "price": number("suggested")})
    return found


def numbers(source, name):
    a, b = block(source, name)
    return {k: int(v) for k, v in re.findall(r"^\t(\w+) = (\d+),", source[a:b], re.M)}


def write_id(section, key, value):
    source = read_config()
    a, b = block(source, section)
    if section in ("Sounds", "Textures"):
        pattern, new = r"(\n\t%s = )\d+" % key, r"\g<1>%d" % value
    else:
        pattern, new = r"(\n\t%s = \{\s*id = )\d+" % key, r"\g<1>%d" % value
    text, n = re.subn(pattern, new, source[a:b])
    if n != 1:
        raise Fallo("No encuentro %s.%s en Config.luau" % (section, key))
    with open(CONFIG, "w", encoding="utf-8") as f:
        f.write(source[:a] + text + source[b:])


# ---------------------------------------------------------------- Red
def call(method, path, fields=None, files=None, body=None):
    # Si la clave la pone el intermediario seguro de la sesión, basta con un texto de relleno.
    headers = {"x-api-key": os.environ.get("ROBLOX_API_KEY", "la-pone-el-proxy"), "Accept": "application/json",
               "User-Agent": "place-tools/1.0"}
    data = None
    if body is not None:
        data, headers["Content-Type"] = json.dumps(body).encode(), "application/json"
    elif fields is not None or files:
        mark = uuid.uuid4().hex
        chunks = []
        for key, value in (fields or {}).items():
            chunks.append(('--%s\r\nContent-Disposition: form-data; name="%s"\r\n\r\n%s\r\n' % (mark, key, value)).encode())
        for key, (name, content, kind) in (files or {}).items():
            chunks.append(('--%s\r\nContent-Disposition: form-data; name="%s"; filename="%s"\r\nContent-Type: %s\r\n\r\n'
                           % (mark, key, name, kind)).encode() + content + b"\r\n")
        data = b"".join(chunks) + ("--%s--\r\n" % mark).encode()
        headers["Content-Type"] = "multipart/form-data; boundary=" + mark
    for attempt in range(5):
        try:
            with urllib.request.urlopen(urllib.request.Request(BASE + path, data, headers, method=method), timeout=120) as r:
                text = r.read().decode()
                return json.loads(text) if text else {}
        except urllib.error.HTTPError as e:
            detail = e.read().decode(errors="replace")[:400]
            # Solo se repite lo que Roblox rechazó por ir deprisa: repetir otra cosa podría crear duplicados.
            if e.code == 429 and attempt < 4:
                time.sleep(2 ** attempt)
                continue
            hint = {401: " (la clave no vale o ha caducado)", 403: " (a la clave le falta un permiso)"}.get(e.code, "")
            raise Fallo("%s %s -> %d%s: %s" % (method, path, e.code, hint, detail))
        except urllib.error.URLError as e:
            raise Fallo("No hay conexión con Roblox: %s" % e.reason)


def wait(operation):
    path = operation["path"]
    for _ in range(60):
        if operation.get("done"):
            if operation.get("error"):
                raise Fallo("Roblox lo ha rechazado: %s" % operation["error"].get("message"))
            return operation["response"]
        time.sleep(2)
        operation = call("GET", "/assets/v1/" + path)
    raise Fallo("Roblox sigue procesando %s. Espera un rato antes de repetir, para no subirlo dos veces." % path)


def content(*path):
    with open(os.path.join(ROOT, *path), "rb") as f:
        return f.read()


def listing(path, field):
    out, token = [], None
    while True:
        page = call("GET", path + ("?pageSize=50" + ("&pageToken=" + token if token else "")))
        out += page.get(field) or []
        token = page.get("nextPageToken")
        if not token:
            return out


# ---------------------------------------------------------------- Órdenes
KINDS = [("Passes", "/game-passes/v1/universes/%s/game-passes", "gamePasses", "gamePassId"),
         ("Products", "/developer-products/v2/universes/%s/developer-products", "developerProducts", "productId")]


def shop(a):
    for section, path, field, id_field in KINDS:
        path %= a.universo
        todo = [e for e in entries(read_config(), section) if e["id"] == 0]
        if not todo:
            print("%s: todo creado ya" % section)
            continue
        existing = {x["name"]: x[id_field] for x in listing(path + "/creator", field)}
        for e in todo:
            number = existing.get(e["name"])
            if not number:
                icon = content("marketing", "tienda", e["key"] + ".png")
                made = call("POST", path, {"name": e["name"], "description": e["desc"], "price": e["price"],
                                           "isForSale": "true"}, {"imageFile": (e["key"] + ".png", icon, "image/png")})
                number = made[id_field]
                time.sleep(0.5)
            write_id(section, e["key"], number)
            print("  %-22s %4d Robux  ->  %d" % (e["name"], e["price"], number))


def upload(a, kind, name, data, mime, filename, extra=None):
    context = {"creator": {"groupId": str(a.grupo)} if a.grupo else {"userId": str(a.usuario)}}
    context.update(extra or {})
    request = {"assetType": kind, "displayName": name, "description": "The Eye Is Open", "creationContext": context}
    return int(wait(call("POST", "/assets/v1/assets", {"request": json.dumps(request)},
                         {"fileContent": (filename, data, mime)}))["assetId"])


def upload_sounds(a):
    pending = [k for k, v in numbers(read_config(), "Sounds").items() if v == 0]
    pending.sort(key=lambda k: SOUND_ORDER.index(k) if k in SOUND_ORDER else 99)
    for key in pending[: a.maximo]:
        number = upload(a, "Audio", "Eye " + key, content("audio", key + ".ogg"), "audio/ogg", key + ".ogg")
        write_id("Sounds", key, number)
        print("  %-12s -> %d" % (key, number))
    left = len(pending) - min(len(pending), a.maximo)
    print("Sonidos pendientes: %d" % left)


def texture_file(key):
    return key + (".png" if key.startswith("Fx_") else ".jpg")


def upload_textures(a):
    pending = [k for k, v in numbers(read_config(), "Textures").items() if v == 0]
    for key in pending[: a.maximo]:
        name = texture_file(key)
        mime = "image/png" if name.endswith(".png") else "image/jpeg"
        number = upload(a, "Image", "Eye " + key, content("assets", "textures", name), mime, name,
                        {"assetPrivacy": "OpenUse"})
        write_id("Textures", key, number)
        print("  %-12s -> %d" % (key, number))
    print("Texturas pendientes: %d" % max(0, len(pending) - a.maximo))
    print("Ahora: lune run bake/variants && rojo build -o TheEyeIsOpen.rbxlx")


def images(a):
    ids = {}
    for name in ["icono", "miniatura1", "miniatura2", "miniatura3", "miniatura4"]:
        ids[name] = upload(a, "Image", "Eye " + name, content("marketing", name + ".png"), "image/png", name + ".png",
                           {"assetPrivacy": "OpenUse"})
        print("  %-12s -> %d" % (name, ids[name]))
    where = "/assets/v1/assets/%s?updateMask=" % a.lugar
    call("PATCH", where + "icon", {"request": json.dumps({"assetId": str(a.lugar), "icon": "assets/%d" % ids["icono"]})})
    previews = [{"asset": "assets/%d" % ids["miniatura%d" % i], "altText": alt} for i, alt in
                enumerate(["A giant eye opens in the storm", "Scarecrows close in at night", "A cow that is not a cow",
                           "A goat calls you in for supper"], 1)]
    call("PATCH", where + "previews", {"request": json.dumps({"assetId": str(a.lugar), "previews": previews})})
    print("Icono y miniaturas puestos. Se verán cuando Roblox los revise.")


def place(a):
    file = os.path.join(ROOT, "TheEyeIsOpen.rbxlx")
    if os.path.getmtime(file) < os.path.getmtime(CONFIG):
        raise Fallo("Config ha cambiado después de montar el juego. Ejecuta antes: rojo build -o TheEyeIsOpen.rbxlx")
    request = {"assetId": int(a.lugar), "assetType": "Place", "published": bool(a.publicar)}
    done = wait(call("PATCH", "/assets/v1/assets/%s" % a.lugar, {"request": json.dumps(request)},
                     {"fileContent": ("TheEyeIsOpen.rbxlx", content("TheEyeIsOpen.rbxlx"), "application/xml")}))
    print("Versión %s %s" % (done.get("revisionId"), "PUBLICADA" if done.get("isPublished") else "guardada, sin publicar"))


# Carga todos los módulos en el motor de verdad y cuenta lo que hay en el mapa.
PROBE = """
local bad, good = {}, 0
for _, root in { game.ReplicatedStorage, game.ServerScriptService } do
	for _, m in root:GetDescendants() do
		if m:IsA("ModuleScript") then
			local ok, err = pcall(require, m)
			if ok then good += 1 else table.insert(bad, m:GetFullName() .. ": " .. tostring(err)) end
		end
	end
end
local parts = 0
for _, d in workspace:GetDescendants() do if d:IsA("BasePart") then parts += 1 end end
return { modules = good, errors = bad, parts = parts }
"""


def probe(a):
    task = call("POST", "/cloud/v2/universes/%s/places/%s/luau-execution-session-tasks" % (a.universo, a.lugar),
                body={"script": PROBE, "timeout": "60s"})
    for _ in range(60):
        if task["state"] in ("COMPLETE", "FAILED", "CANCELLED"):
            break
        time.sleep(3)
        task = call("GET", "/cloud/v2/" + task["path"])
    if task["state"] != "COMPLETE":
        raise Fallo("La prueba no terminó bien: %s %s" % (task["state"], task.get("error")))
    print(json.dumps(task["output"]["results"][0], indent=2, ensure_ascii=False))


def plan(_):
    source = read_config()
    missing = []
    for section, *_rest in KINDS:
        for e in entries(source, section):
            icon = os.path.join(ROOT, "marketing", "tienda", e["key"] + ".png")
            if not os.path.exists(icon):
                missing.append(e["key"])
            print("%-9s %-22s %4d Robux  %s" % (section, e["name"], e["price"], e["id"] or "por crear"))
    pending = [k for k, v in numbers(source, "Sounds").items() if v == 0]
    print("Sonidos por subir: %d" % len(pending))
    missing += [k for k in pending if not os.path.exists(os.path.join(ROOT, "audio", k + ".ogg"))]
    pending = [k for k, v in numbers(source, "Textures").items() if v == 0]
    print("Texturas por subir: %d" % len(pending))
    missing += [k for k in pending if not os.path.exists(os.path.join(ROOT, "assets", "textures", texture_file(k)))]
    if missing:
        raise Fallo("Faltan archivos para: " + ", ".join(missing))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    needs = {"plan": (plan, []), "tienda": (shop, ["universo"]), "sonidos": (upload_sounds, ["autor"]), "texturas": (upload_textures, ["autor"]),
             "imagenes": (images, ["autor", "lugar"]), "juego": (place, ["lugar"]), "probar": (probe, ["universo", "lugar"])}
    p.add_argument("orden", choices=needs)
    for name in ["universo", "lugar", "usuario", "grupo"]:
        p.add_argument("--" + name, type=int)
    p.add_argument("--maximo", type=int, default=100, help="cuántos sonidos o texturas subir como mucho")
    p.add_argument("--publicar", action="store_true")
    a = p.parse_args()
    run, required = needs[a.orden]
    for name in required:
        if name == "autor" and not (a.usuario or a.grupo):
            p.error("falta --usuario o --grupo")
        elif name != "autor" and not getattr(a, name):
            p.error("falta --" + name)
    try:
        run(a)
    except Fallo as e:
        sys.exit("ERROR: %s" % e)


if __name__ == "__main__":
    main()
