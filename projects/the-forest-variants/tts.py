import sys,json,base64,subprocess,concurrent.futures as cf,os
D=os.path.dirname(os.path.abspath(__file__))+'/'+sys.argv[1]+'/audio/';V='ad345871bcbd4ab0af5f3af9940287d2'
L={
"a": [
"[whispering] Смотри внимательно.",
"[calm] Это телефон.",
"[calm] В телефоне лес.",
"[calm] В лесу забор.",
"[whispering] За забором... уже не ты.",
"[excited] Это Зе Форест. На андроиде!",
"[excited] Хочешь внутрь? Порт в моём телеграме. Ссылка в профиле!"
],
"b": [
"[cheerful] Как выжить в Зе Форест на телефоне!",
"[calm] Шаг первый: построй дом.",
"[sarcastic] Шаг второй: познакомься с соседями.",
"[panicked] Шаг третий: беги!",
"[sad] Шаг четвёртый... поздно.",
"[excited] Порт в моём телеграме, Гейм Хант. Ссылка в профиле!",
"[whispering] И не играй ночью."
],
"c": [
"[shouting] Лес! Топор! Каннибалы!",
"[excited] И всё это на телефоне!",
"[shouting] Рубишь! Строишь! Бежишь!",
"[excited] Полный Зе Форест. На андроиде.",
"[excited] Забирай в телеграме Гейм Хант. Ссылка в профиле!"
]
}[sys.argv[1]]
def go(i):
    for k in range(3):
        b=json.dumps({"text":L[i],"reference_id":V,"format":"wav","temperature":.8},ensure_ascii=False)
        r=subprocess.run(['curl','-s','-m','90','-X','POST','https://api.fish.audio/v1/tts/stream/with-timestamp','-H','model: s2.1-pro-free','-H','content-type: application/json','-d',b],capture_output=True,text=True).stdout
        open(D+f'r{i}.txt','w').write(r)
        if len(r)>20000:return i,len(r)
    return i,r[:200]
with cf.ThreadPoolExecutor(4) as e:
    for x in e.map(go,range(len(L))):print(x)
