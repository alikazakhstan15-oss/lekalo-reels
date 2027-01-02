# озвучка по строкам: python3 voice.py <папка> <голос> [дубль]; ключ подставляет прокси
import json,urllib.request,sys,os
L=["[sad] У меня нет компа.","[serious] Поэтому я делаю шутер.","[confident] С телефона. Вместе с Клодом.","[excited] Это типа кэ-эс, только все квадратные!","[relaxed] Играть пока можно только с ботами.","[excited] Зато они не орут в микрофон!","[curious] Хочешь поиграть, или посмотреть, чем это кончится?","[excited] Залетай в телегу! Ссылка в профиле."]
V={"derz":"6ada82e315e648b6a30a2e2210844cbf","paren":"e43aaac9114549edbfbfa1e4b861ed49","game":"ad345871bcbd4ab0af5f3af9940287d2"}
d,n=sys.argv[1:3]
for i,t in enumerate(L):
    r=urllib.request.Request("https://api.fish.audio/v1/tts",json.dumps({"text":t,"reference_id":V[n],"format":"wav","temperature":.75}).encode(),{"Authorization":"Bearer dummy","Content-Type":"application/json","model":"s2.1-pro-free"})
    try: open(f"{d}/{n}{i}.wav","wb").write(urllib.request.urlopen(r,timeout=60).read())
    except urllib.error.HTTPError as e: print(n,i,e.code,e.read()[:150]);break
