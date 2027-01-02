import json,urllib.request,sys,concurrent.futures as c
T="[excited] Я делаю свой шутер! Без компьютера. [relaxed] Просто пишу Клоду. С телефона. [confident] Тут квадратное — всё. Даже дым. [excited] Стрелять уже можно! [sad] А вот друзей... пока нет. [shouting] В игре! В игре пока нет! [joyful] Что добавить первым? Пиши!"
V={"derz":"6ada82e315e648b6a30a2e2210844cbf","game":"ad345871bcbd4ab0af5f3af9940287d2","anal":"868377a7b08f4c0d9acf8c9f059571aa"}
def go(n):
    r=urllib.request.Request("https://api.fish.audio/v1/tts",json.dumps({"text":T,"reference_id":V["game"],"format":"wav","temperature":.8}).encode(),{"Authorization":"Bearer dummy","Content-Type":"application/json","model":"s2.1-pro-free"})
    try: open(f"{sys.argv[1]}/{n}.wav","wb").write(urllib.request.urlopen(r,timeout=90).read())
    except urllib.error.HTTPError as e: print(n,e.code,e.read()[:200])
with c.ThreadPoolExecutor(1) as p: list(p.map(go,["g1","g2","g3"]))
