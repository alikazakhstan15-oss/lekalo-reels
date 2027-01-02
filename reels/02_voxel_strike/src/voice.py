# весь текст одним дублем, ровным тоном: python3 voice.py <файл.wav> [температура]; ключ подставляет прокси
import json,urllib.request,sys
T="У меня нет компа. Поэтому я делаю шутер. С телефона. Вместе с Клодом. Это типа кэ-эс, только все квадратные. Играть пока можно только с ботами. Зато они не орут в микрофон. Хочешь поиграть, или посмотреть, чем это кончится? Залетай в телегу. Ссылка в профиле."
r=urllib.request.Request("https://api.fish.audio/v1/tts",json.dumps({"text":T,"reference_id":"6ada82e315e648b6a30a2e2210844cbf","format":"wav","temperature":float(sys.argv[2]) if len(sys.argv)>2 else .5,"top_p":.7,"chunk_length":300,"condition_on_previous_chunks":True}).encode(),{"Authorization":"Bearer dummy","Content-Type":"application/json","model":"s2.1-pro-free"})
try: open(sys.argv[1],"wb").write(urllib.request.urlopen(r,timeout=80).read())
except urllib.error.HTTPError as e: print(e.code,e.read()[:200])
