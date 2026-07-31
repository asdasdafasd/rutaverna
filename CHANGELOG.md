# Changelog

## Unreleased
- Добавлены качественные CC0 UI-звуки из проверенного открытого источника
  (Kenney UI SFX Set через Godot-упаковку `Calinou/kenney-ui-audio`,
  лицензия CC0 1.0, атрибуция и источник в
  `assets/audio/external/CREDITS.md`): выделенный звук наведения
  `ui_hover` (был неотличим от звука клика) и звук переключения тумблера
  `ui_toggle` (тумблеры настроек раньше вообще не издавали звук).
- Дозаписаны 10 из оставшихся 13 голосовых реплик вступительных сцен
  Марен, Фенвика и Весс — теперь озвучено 20 из 23 строк.
- Озвучка сюжетных диалогов: `DialogueVoice` подгружает записанные реплики
  Марен, Фенвика и Весс по стабильному ключу
  `<персонаж>_s<стадия>_p<страница>` из `res://assets/audio/voice/`; 10 из
  23 реплик вступительных сцен уже озвучены, остальные однозначно доедут
  следующим проходом — реплики без записи прозрачно откатываются на
  беззвучный текстовый таймлайн, ничего не ломается.
- Новая шина `Voice` в `AudioManager` (`play_voice_line`, `stop_voice_line`,
  `is_voice_playing`, `voice_playback_position`) и переключатель в
  настройках: ползунок «Озвучка диалогов» + тумблер «Голос в диалогах»
  (`SettingsManager.voice_enabled` / `voice_volume`, персистится как и
  остальные аудио-настройки).
- Диалоговая панель теперь показывает текст печатной машинкой: слова
  проявляются по мере произнесения реплики (для озвученных строк — синхронно
  с реальным таймингом воспроизведения аудио, для неозвученных — по
  синтетическому темпу чтения). Если голос отстаёт, следующие слова ждут,
  а не выскакивают все разом. Первое нажатие E/клика при ещё печатающейся
  строке моментально показывает её целиком, второе — переходит дальше.
- Все 5 языковых шифров (`StringUtils.secret_translate`) пополнены более
  качественным сленгом на основе актуальных источников: муринский — реальные
  фразы и мемы Меллстроя («дарова боровы», «плаки-плаки», «ам-ам-ам»),
  еврейский/одесский — «цимес», «мешугас», «шлемазл», «бекицер», гоп-сленг —
  «базар», «маза», «отвечаю», «попадалово»; исправлена опечатка-латиница
  `"монет": "shekeli"` в русском 18+.
- Исправлен системный логический баг переводчика: замены применялись в
  порядке объявления ключей, из-за чего короткие слова (например «монет»)
  съедали часть текста ещё до того, как более длинная и специфичная фраза
  («Не хватает монет на дозаказ.») успевала сработать — специфичные шутки
  почти никогда не показывались. Добавлена `_apply_replacements_longest_first`,
  которая всегда применяет более длинные (специфичные) ключи первыми,
  независимо от порядка объявления в словаре.
- Проект зафиксирован на движке Godot 4.7.1 (maintenance-патч линейки 4.7,
  без ломающих изменений для GDScript-проектов такого рода); README и цель
  сборки обновлены соответственно.
- Убран забытый черновой файл `ui/management/sed3G5zvo`; исправлены три
  скрипта пропсов с невалидными кириллическими `class_name`
  (`Свеча`→`Candle`, `TavernДверь`→`TavernDoor`, `Камин`→`Fireplace`);
  устранена разорванная ссылка на уникальный узел `%CandleLight`; подсказка
  HUD после взаимодействия теперь тоже проходит через `StringUtils.secret_translate`.
- Исправлен ещё один game-breaking баг: дублирующийся ключ `"Улучшения"` во
  всех 4 языковых словарях вызывал `Parser Error` и не давал игре запуститься
  вообще.

## 1.0.0 — Release (Phase 5)

### Added
- Main menu (continue / new game / settings / quit) with animated ember
  backdrop; the project now boots to the title screen.
- Pause menu with resume, save, load, settings, controls reference, and
  quit-to-title; replaces the static pause overlay.
- Reusable settings panel (mouse sensitivity, FOV, invert Y, view bob,
  and four audio volumes) shared by the main menu and pause menu.
- Full audio layer: procedural ambient tavern bed, day/night music with
  crossfades, footsteps timed to gait, and cues for interaction, doors,
  coins, brawls, quests, events, upgrades, and critical tension. All
  assets are synthesized by `tools/generate_audio.py` (CC0).
- Audio buses (Master/Music/Ambient/Sfx) driven by persisted settings.
- Hearth spark particles that intensify when the fire is stoked.

### Changed
- Saves are now atomic: written to a temp file, previous save rotated to
  `.bak`, then renamed into place. Loading falls back to the backup when
  the primary file is corrupt.
- Starting a new game resets all service state through a baseline
  payload, so replays never inherit the previous session.
- Quest and inventory managers fully reset before applying loaded data.
- HUD tension bar reuses cached styles instead of allocating per tick.
- Lantern shadows disabled (seven shadow casters -> hearth-only), cutting
  lighting cost with no visible loss.
- Seated NPCs drop out of the avoidance simulation.
- Story characters re-sync after a load that rewinds flags.

### Fixed
- Esc during a story dialogue no longer opens the pause menu underneath.
- Mouse could be recaptured while a dialogue held the tree paused.
- Failed loads from the pause menu now report instead of silently doing
  nothing.

## 0.4.0 — Story, quests, events, onboarding (Phase 4)
- Three-act story, 22 data-driven quests, 15 random events, recurring
  characters (Maren, Fenwick, Vess), dialogue panel with the Accord
  choice, skippable intro, learn-by-doing tutorial, HUD quest tracker.

## 0.3.0 — Management (Phase 3)
- Tension system, economy ledger with wages/rent, per-race reputation,
  brawl escalation/damage/interventions, menu pricing and stock,
  11-upgrade tree, Keeper's Ledger UI, SaveData v2.

## 0.2.0 — NPC life (Phase 2)
- NPC base with navmesh locomotion and timer-driven thinking, seven
  races, seat claiming, patron lifecycle, staff roles, spawner with
  daily traffic patterns, speech bubbles and race dialogue.

## 0.1.0 — Foundation (Phase 1)
- Godot 4.4 project, autoload services, first/third-person controller,
  procedural tavern interior, interaction framework, HUD, save system.
