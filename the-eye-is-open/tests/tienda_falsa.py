#!/usr/bin/env python3
"""Prueba tools/roblox.py contra un Roblox de mentira, en una copia del proyecto. No sale de este ordenador."""
import http.server, json, os, re, shutil, subprocess, sys, tempfile, threading

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
made, calls, polls = {"game-passes": [], "developer-products": []}, [], {}
state = {"n": 1000, "limit": 1}


class Fake(http.server.BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def reply(self, value, code=200):
        data = json.dumps(value).encode()
        self.send_response(code)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def handle_any(self):
        raw = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        calls.append((self.command, self.path))
        if self.headers.get("x-api-key") != "clave-de-mentira":
            return self.reply({"message": "sin clave"}, 401)
        field = lambda n: (re.search(rb'name="%s"\r\n\r\n(.*?)\r\n' % n.encode(), raw, re.S) or [b"", b""])[1].decode()
        path = self.path.split("?")[0]
        kind = next((k for k in made if k in path), None)
        if kind:
            id_field = "gamePassId" if kind == "game-passes" else "productId"
            if self.command == "GET":  # de dos en dos, para probar la paginación
                at = int((re.search(r"pageToken=(\d+)", self.path) or [0, 0])[1])
                page = {("gamePasses" if kind == "game-passes" else "developerProducts"): made[kind][at:at + 2]}
                if at + 2 < len(made[kind]):
                    page["nextPageToken"] = str(at + 2)
                return self.reply(page)
            if state["limit"]:  # la primera vez, «vas muy deprisa»
                state["limit"] -= 1
                return self.reply({"message": "despacio"}, 429)
            assert field("name") and field("description") and int(field("price")) > 0, raw[:300]
            assert b"\x89PNG" in raw and field("isForSale") == "true"
            state["n"] += 1
            made[kind].append({"name": field("name"), id_field: state["n"]})
            return self.reply(made[kind][-1])
        if path.startswith("/assets/v1/operations/"):
            op = path.rsplit("/", 1)[1]
            polls[op] = polls.get(op, 0) + 1
            return self.reply({"path": "operations/" + op, "done": True, "response": {"assetId": op, "revisionId": "7"}})
        if path.startswith("/assets/v1/assets"):
            request = json.loads(field("request"))
            if self.command == "POST":
                assert request["creationContext"]["creator"] == {"userId": "55"}, request
            state["n"] += 1
            return self.reply({"path": "operations/%d" % state["n"], "done": False})
        if "luau-execution" in path:
            assert json.loads(raw)["script"]
            return self.reply({"state": "COMPLETE", "output": {"results": [{"modules": 40, "errors": [], "parts": 6000}]}})
        self.reply({"message": "ruta desconocida " + path}, 404)

    do_GET = do_POST = do_PATCH = handle_any


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Fake)
threading.Thread(target=server.serve_forever, daemon=True).start()
failed = 0


def check(name, ok, detail=""):
    global failed
    failed += not ok
    print(("bien  " if ok else "FALLO ") + name, "" if ok else detail)


with tempfile.TemporaryDirectory() as tmp:
    for part in ["tools", "src", "marketing", "audio", "assets", "bake", "tests"]:
        shutil.copytree(os.path.join(ROOT, part), os.path.join(tmp, part))
    shutil.copy2(os.path.join(ROOT, "TheEyeIsOpen.rbxlx"), tmp)
    config = os.path.join(tmp, "src", "shared", "Config.luau")
    before = open(config, encoding="utf-8").read()

    def run(*args, key="clave-de-mentira"):
        env = dict(os.environ, ROBLOX_API_BASE="http://127.0.0.1:%d" % server.server_port, ROBLOX_API_KEY=key, NO_PROXY="*")
        r = subprocess.run([sys.executable, os.path.join(tmp, "tools", "roblox.py"), *args], env=env, capture_output=True, text=True)
        return r.returncode, r.stdout + r.stderr

    code, out = run("tienda", "--universo", "9", key="mala")
    check("una clave mala se explica", code != 0 and "la clave no vale" in out, out)
    # Un pase que ya existía en Roblox con ese nombre: se aprovecha, no se duplica
    made["game-passes"] += [{"name": "Otro", "gamePassId": 1}, {"name": "Otro 2", "gamePassId": 2}, {"name": "2x Cash", "gamePassId": 77}]
    code, out = run("tienda", "--universo", "9")
    after = open(config, encoding="utf-8").read()
    check("crea la tienda", code == 0, out)
    check("5 pases nuevos y 7 productos", (len(made["game-passes"]), len(made["developer-products"])) == (8, 7), made)
    check("aprovecha el que ya existía", re.search(r"DoubleCash = \{\s*id = 77,", after) is not None)
    check("solo cambian los números", re.sub(r"id = \d+", "id = 0", after) == re.sub(r"id = \d+", "id = 0", before))
    run("tienda", "--universo", "9")
    check("repetir no duplica", (len(made["game-passes"]), len(made["developer-products"])) == (8, 7), made)
    code, out = run("sonidos", "--usuario", "55", "--maximo", "3")
    check("sube tres sonidos, primero los de miedo", code == 0 and re.search(r"\n\tOpen = [1-9]", open(config).read()) and "pendientes: 27" in out, out)
    code, out = run("plan")
    check("el plan encuentra todos los archivos", code == 0 and "Texturas por subir: 51" in out, out)
    code, out = run("texturas", "--usuario", "55")
    left = re.findall(r"\n\t(\w+) = 0,", open(config).read().split("Config.Textures = {")[1].split("\n}")[0])
    check("sube todas las texturas", code == 0 and not left and "pendientes: 0" in out, (out, left))
    lune = shutil.which("lune") or os.path.expanduser("~/.cargo/bin/lune")
    r = subprocess.run([lune, "run", "bake/variants"], cwd=tmp, capture_output=True, text=True)
    made_files = len([f for f in os.listdir(os.path.join(tmp, "assets", "materials")) if f.endswith(".rbxm")])
    check("con números, 22 materiales", made_files == 22 and "22 materiales listos" in r.stdout, (made_files, r.stdout, r.stderr))
    code, out = run("juego", "--lugar", "4")
    check("no sube un juego sin volver a montar", code != 0 and "rojo build" in out, out)
    os.utime(os.path.join(tmp, "TheEyeIsOpen.rbxlx"))
    code, out = run("juego", "--lugar", "4")
    check("guarda sin publicar", code == 0 and "sin publicar" in out, out)
    code, out = run("imagenes", "--usuario", "55", "--lugar", "4")
    check("icono y miniaturas", code == 0 and any("updateMask=icon" in p for _, p in calls), out)
    code, out = run("probar", "--universo", "9", "--lugar", "4")
    check("prueba en el motor", code == 0 and '"modules": 40' in out, out)
sys.exit(1 if failed else 0)
