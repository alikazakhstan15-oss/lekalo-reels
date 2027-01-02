import json,base64,subprocess,concurrent.futures as cf,os
D=os.path.dirname(os.path.abspath(__file__))+'/audio/';V='ad345871bcbd4ab0af5f3af9940287d2'
L=["Да, это Зе Форест. И да, он на телефоне.",
"Это не облако и не ремейк. Та же игра с компа, прямо на андроиде.",
"Тот же лес. Те же каннибалы. Только теперь они у тебя в кармане.",
"Играешь пальцами или с геймпадом. У автора порта до пятидесяти семи кадров.",
"Нужен андроид от десятого, лучше на Снэпдрагоне. И файлы игры со своего компа.",
"Хочешь так же? Порт лежит в моём телеграме. Ссылка в профиле!",
"Только ночью не запускай."]
def go(i):
    for k in range(3):
        b=json.dumps({"text":L[i],"reference_id":V,"format":"wav","temperature":.6},ensure_ascii=False)
        r=subprocess.run(['curl','-s','-m','90','-X','POST','https://api.fish.audio/v1/tts/stream/with-timestamp','-H','model: s2.1-pro-free','-H','content-type: application/json','-d',b],capture_output=True,text=True).stdout
        open(D+f'r{i}.txt','w').write(r)
        if len(r)>20000:return i,len(r)
    return i,r[:200]
with cf.ThreadPoolExecutor(4) as e:
    for x in e.map(go,range(len(L))):print(x)
