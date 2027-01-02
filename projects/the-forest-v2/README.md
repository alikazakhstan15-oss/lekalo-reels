# The Forest на телефоне, v2 · 1080×1920, 60 к/с, 26,4 с
Идея: руки вылезают из экрана телефона, телефон падает в карман, требования рисуются в книге выживания.
- `film/` сцена на HyperFrames (HTML + GSAP), `captions/` субтитры на Remotion с прозрачным фоном, звук `build_audio.py` (голос из `../the-forest/audio/vo.wav`).
- **Замена трейлера на запись с телефона:** `python3 -I prep.py T.mp4 СКРИНШОТЫ film/assets ЗАПИСЬ.mp4`, снова рендер. Подпись `#src` в `film/index.html` поменять.
- Рендер: `hyperframes render -f 60 -o film.mp4` в `film/`; `remotion render src/index.tsx Captions cap.mov --codec=prores --prores-profile=4444 --image-format=png --pixel-format=yuva444p10le` в `captions/`; наложить cap.mov на y=1200 и добавить `mix.wav`.
- `hands.webm`: кадры трейлера 19.18–21.42 с, вырезанные BiRefNet lite. Исходников игры и пака в репозитории нет.
- Правила взяты из emilkowalski/skills, Leonxlnx/taste-skill, pbakaus/impeccable, anthropics/skills (frontend-design), UI/UX Pro Max.
