# VANTA STRIKE
Тактический шутер 5×5 для Android на Godot 4.4.1.

- Открыть: `project.godot` в Godot 4.4.1. На ПК: WASD, мышь, R, F (осмотр), B (магазин), Tab (счёт).
- После правки карт: `godot --headless --path . res://tools/bake.tscn`
- Боты играют все режимы: `GODOT=/путь/godot tools/autotest.sh`
- Проверки касаний, экономики, повторов, сети: `WHAT=touch|econ|replay|solo` (сеть: `host` и `join` в двух процессах, `NM=tdm`) `godot --headless --fixed-fps 60 --path . res://tools/sys.tscn -- --touch --nosave`
- Сборка: `godot --headless --path . --export-release Android build/VantaStrike.apk` (нужны шаблоны экспорта, Android SDK build-tools и свой ключ)
- Лицензии ассетов: `licenses/README.md`
