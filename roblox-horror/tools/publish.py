#!/usr/bin/env python3
"""Публикация без ПК: загружает звук, вписывает его номера, собирает .rbxl и выкладывает в Roblox.

  python3 tools/publish.py --user <UserId> --universe <UniverseId> --place <PlaceId> [--saved]

Ключ Open Cloud берётся из ROBLOX_API_KEY (в Claude Code его подставляет сам прокси, тогда переменная не нужна).
Права ключа: Assets (read, write) и Universe Places (write). Содержимое плейса заменяется; старые версии остаются в истории Roblox.
"""
import argparse, json, os, subprocess, sys, time, urllib.error, urllib.request, uuid

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
API = "https://apis.roblox.com"
KEY = os.environ.get("ROBLOX_API_KEY", "injected-by-proxy")
CACHE = os.path.join(ROOT, "audio", "uploaded.json")


def call(method, url, body=None, ctype=None):
    req = urllib.request.Request(API + url, data=body, method=method, headers={"x-api-key": KEY})
    if ctype:
        req.add_header("Content-Type", ctype)
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        sys.exit(f"Roblox ответил {e.code} на {method} {url}: {e.read().decode(errors='replace')[:500]}")


def upload(name, user):
    data = open(os.path.join(ROOT, "audio", name + ".ogg"), "rb").read()
    meta = {"assetType": "Audio", "displayName": f"DWH {name}", "description": "Original game audio",
            "creationContext": {"creator": {"userId": str(user)}}}
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{name}.ogg"\r\nContent-Type: audio/ogg\r\n\r\n').encode() + data + f"\r\n--{b}--\r\n".encode()
    op = call("POST", "/assets/v1/assets", body, f"multipart/form-data; boundary={b}")
    for _ in range(60):
        if op.get("done"):
            if "response" not in op:
                sys.exit(f"Звук {name} не принят: {op}")
            return str(op["response"]["assetId"])
        time.sleep(2)
        op = call("GET", "/assets/v1/" + op["path"])
    sys.exit(f"Звук {name}: Roblox не закончил обработку за 2 минуты, запусти ещё раз позже")


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--user", type=int, required=True)
    a.add_argument("--universe", type=int, required=True)
    a.add_argument("--place", type=int, required=True)
    a.add_argument("--saved", action="store_true", help="только сохранить, не публиковать")
    a = a.parse_args()
    ids = json.load(open(CACHE)) if os.path.exists(CACHE) else {}
    for n in ("sfx", "loops", "music"):
        if n not in ids:
            ids[n] = upload(n, a.user)
            json.dump(ids, open(CACHE, "w"))
        print("звук", n, "->", ids[n])
    with open(os.path.join(ROOT, "src", "shared", "AssetIds.luau"), "w") as f:
        f.write("-- Заполняется автоматически скриптом tools/publish.py после загрузки звука\nreturn { "
                + ", ".join(f'{k} = "rbxassetid://{v}"' for k, v in ids.items()) + " }\n")
    out = os.path.join(ROOT, "dist", "DontWakeHim.rbxl")
    subprocess.run(["rojo", "build", ROOT, "-o", out], check=True)
    kind = "Saved" if a.saved else "Published"
    r = call("POST", f"/universes/v1/{a.universe}/places/{a.place}/versions?versionType={kind}", open(out, "rb").read(), "application/octet-stream")
    print(f"Готово: версия {r.get('versionNumber')} ({kind}). https://www.roblox.com/games/{a.place}")


main()
