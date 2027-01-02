import json,base64,subprocess,sys,concurrent.futures as cf
V='ad345871bcbd4ab0af5f3af9940287d2'
L=["ГТА пять с друзьями на айфоне! И её уже сносят.",
"Это не стрим: игра идёт прямо на телефоне. По словам автора, на семнадцатом айфоне пятьдесят-шестьдесят кадров.",
"А потом он добавил мультиплеер. Лос-Сантос с друзьями. В маршрутке!",
"Но это не ГТА Онлайн. Катаешься только с теми, у кого такой же порт.",
"И тут пришла Тейк Ту. Потребовала снести проект с Гитхаба. И ещё двести шестьдесят три копии!",
"Официальной ГТА пять на айфон нет. Увидел в Апп Сторе? Это не она.",
"Фанат смог. А Рокстар почему нет?"]
def go(i):
    b=json.dumps({"text":L[i],"reference_id":V,"format":"wav","temperature":.6},ensure_ascii=False)
    r=subprocess.run(['curl','-s','-m','90','-X','POST','https://api.fish.audio/v1/tts/stream/with-timestamp','-H','model: s2.1-pro-free','-H','content-type: application/json','-d',b],capture_output=True,text=True).stdout
    ch=[json.loads(x[6:]) for x in r.split('\n') if x.startswith('data: ')]
    a=b''.join(base64.b64decode(c['audio_base64']) for c in ch if c.get('audio_base64'))
    open(f'vo/r{i}.wav','wb').write(a)
    al=[c['alignment'] for c in ch if c.get('alignment')]
    return i,(al[-1] if al else r[:300])
R={}
with cf.ThreadPoolExecutor(3) as e:
    for i,a in e.map(go,range(7)):
        R[i]=a;subprocess.run(['ffmpeg','-v','error','-y','-i',f'vo/r{i}.wav','-ac','1','-ar','44100','-af','anull',f'vo/l{i}.wav'])
        d=subprocess.run(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',f'vo/l{i}.wav'],capture_output=True,text=True).stdout.strip()
        print(i,d,' '.join(f"{s['text']}@{s['start']:.2f}" for s in a['segments']) if isinstance(a,dict) else a)
json.dump(R,open('vo/al.json','w'),ensure_ascii=False)
