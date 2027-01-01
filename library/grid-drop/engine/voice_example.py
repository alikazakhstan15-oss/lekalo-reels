import wave,sys
from piper import PiperVoice,SynthesisConfig
T=[("Впереди ещё два месяца зимы, а ты ходишь в этом колхозе? Выбрасывай! И погнали лутать топ зимних вещей с Вайлдберриз.",.9),
("На третье место залетают стильные дутые куртки, в четырёх цветах. А вот так они сидят на человеке.",.79),
("Далее лутаем зипки с принтом, чёрные и серые. Вот на них артикулы.",.86),
("И напоследок, зипки с нашивками на рукавах, три модели. А это они вживую.",.84),
("А все артикулы, в профиле.",.9)]
V=PiperVoice.load('models/ru_RU-dmitri-medium.onnx')
for i,(t,l) in enumerate(T):
    with wave.open(f'vo/v{i}.wav','wb') as w: V.synthesize_wav(t,w,syn_config=SynthesisConfig(length_scale=l))
