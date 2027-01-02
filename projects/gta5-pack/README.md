# GTA 5 на айфоне: ролик в стиле 8389 · 1080×1920, 30 к/с, 32 с
Приёмы из `authors/rosedpeak`: буквы вплотную с отъездом, разворот каждой буквы вокруг оси Y, третье слово на предмете, размытие старой сцены под новым словом, карточки играют одновременно, инверсия половин кадра 5+5.
Исходники не в репозитории: трейлеры GTA 6 (archive.org: grand-theft-auto-vi-launch-trailer, gtavi-trailer-1-h264, gtavi-trailer-2_20250506) и пак «лучший пак для монтажа feat. filzanuty», разложенный по папкам sfx, mv, mi, mus, emo, ft, fonts с номерами по порядку в архиве.
Сборка: `cut.sh ТРЕЙЛЕРЫ ПАК КАДРЫ` → `AS=КАДРЫ node render.js ev > ev.json` → `python3 -I build_audio.py ПАК ev.json` → `AS=… FR=… node render.js part 0 960` → склейка с `audio/mix.wav`.
Правки: тексты, сцены и мемы в `main.js`, время слов в `timing.js`, громкость и звуки в `build_audio.py`.
