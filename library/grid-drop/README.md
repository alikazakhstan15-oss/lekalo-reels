# grid-drop: шаблон ролика «вещи с WB»

Сборка: `engine/build.sh projects/wb-winter out.mp4` (~2 мин на 4 ядрах; нужны ffmpeg, numpy, scipy, opencv, pillow).

Новый ролик: скопировать `projects/wb-winter`, заменить:
- `assets/<артикул>.png` — товар без фона; `photo_*.png` — фото вживую;
- `vo/v0..v4.wav` — озвучка (пример: `engine/voice_example.py`, Piper, голос dmitri, CC0);
- `project.json` — тексты, артикулы, таймкоды, кривая камеры `zoom`, вспышки `flashes`.

Кадры для проверки: `python3 engine/render.py <project> --still /tmp/s 2.8 9.5`.

Музыка и эффекты синтезируются в `engine/audio.py`, чужих сэмплов нет. Шрифты Tektur и Montserrat — OFL.
Фото товаров — из карточек Wildberries, права у продавцов.

## Исправленные ошибки
- Смаз с фиксированным числом копий давал «лесенку» — число копий зависит от скорости.
- Синтез голоса мямлит «оверсайз» и «Grailz» — эти слова только текстом на экране.
- Вырезка BiRefNet в 2 процесса не влезает в 16 ГБ — запускать по одному.
- API цен WB отвечает 403; карточки и фото открыты на `basket-XX.wbbasket.ru`. Цены не показывать без ручной проверки.
