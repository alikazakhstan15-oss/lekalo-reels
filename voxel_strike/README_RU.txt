VOXEL STRIKE 0.7.0 — исходный проект Godot 4.7.2 (GDScript, Compatibility)

БЫСТРЫЙ ПУТЬ: установи VOXEL_STRIKE-debug.apk. Нужен 64-битный телефон (arm64), Android 7.0 или новее.
Android попросит разрешить установку из этого источника. Если старая версия не даёт обновиться
(другая отладочная подпись), сначала удали её.

СБОРКА С ТЕЛЕФОНА (пункты меню могут немного отличаться в твоей версии редактора)
1. Распакуй VOXEL_STRIKE_PROJECT.zip в папку во внутренней памяти, например Documents/voxel_strike.
2. Установи «Godot Editor 4» версии 4.7.2. Более новая предложит обновить проект — сначала сделай копию.
3. В менеджере проектов: Import → выбери project.godot → Import & Edit. Первый импорт идёт пару минут.
4. Запуск: кнопка ▶ (Run Project). Главная сцена — scenes/main.tscn.
5. Шаблоны: Editor → Manage Export Templates → Download and Install, версия ровно как у редактора.
6. Project → Export → пресет Android → Export Project, включи Export With Debug, выбери папку и имя .apk.
   Если редактор просит отладочный ключ — Editor Settings → Export → Android. Ключей в архиве нет.
   «Export PCK/ZIP» делает только набор ресурсов, это не APK.

ГДЕ ЧТО МЕНЯТЬ
data/weapons/*.tres        параметры, зерно отдачи и разброс оружия
scripts/core/match_rules.gd  время, награды, число побед
scripts/world/breakwater.gd  карта; после правки запусти сцену tests/bake.tscn
tools/blender_models.py    бойцы и руки в Blender (char_* для боя, hero_* для меню)
tools/voxel_guns.py        оружие: воксели по листу tools/concept/weapons.png
tools/import_models.gd     перенос моделей в проект (у всех трёх одна папка GLB_DIR)
scripts/range_arena.gd     полигон: боты, стена спрея, режимы
scripts/ui/touch_controls.gd  кнопки: места BASE и наборы PRESETS
scripts/menu_scene.gd сцена главного меню: свет, стена, бойцы, вращение
tools/gen_blocks.py        текстуры блоков
scripts/core/match_stats.gd  учёт матча и рейтинг
scripts/world/relief.gdshader  объём блоков
tests/run_tests.tscn       автотесты логики
Шрифты: Sofia Sans Extra Condensed, Roboto Condensed и Golos Text, лицензии OFL — в assets/fonts.
