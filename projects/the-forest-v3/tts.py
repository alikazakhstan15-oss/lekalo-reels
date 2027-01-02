import json,base64,subprocess,concurrent.futures as cf,os
D=os.path.dirname(os.path.abspath(__file__))+'/audio/';V='ad345871bcbd4ab0af5f3af9940287d2'
L=[
"[shouting] Не ставьте Зе Форест на телефон!",
"[calm] Я лёг спать. Думаю: пять минуточек.",
"[satisfied] Домик построил. Забор. Красота!",
"[whispering] И тут... кто-то дышит.",
"[panicked] Один бежит! Второй прыгает! А у этого рук больше, чем у меня друзей!",
"[whispering] Три часа ночи. Я под одеялом. С топором.",
"[excited] Короче, не ставьте! Порт в моём телеграме, ссылка в профиле. Я предупредил!"
]
def go(i):
    for k in range(3):
        b=json.dumps({"text":L[i],"reference_id":V,"format":"wav","temperature":.8},ensure_ascii=False)
        r=subprocess.run(['curl','-s','-m','90','-X','POST','https://api.fish.audio/v1/tts/stream/with-timestamp','-H','model: s2.1-pro-free','-H','content-type: application/json','-d',b],capture_output=True,text=True).stdout
        open(D+f'r{i}.txt','w').write(r)
        if len(r)>20000:return i,len(r)
    return i,r[:200]
with cf.ThreadPoolExecutor(4) as e:
    for x in e.map(go,range(len(L))):print(x)
