# DeepSeek Hub V1

Открытый (open source) авто-бот для Roblox-игры **Conquer The World** (WW2 / Modern / любая карта). Скрипт сам выбирает страну, развивает экономику, армию, флот, науку и дипломатию, ведёт войны и реагирует на угрозы.

## Запуск (loadscript)

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/roblox234dd-jpg/DeepSeekHub/main/DeepSeekHub.lua"))()
```

Зеркало (CDN jsDelivr), если raw GitHub не открывается:

```lua
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/roblox234dd-jpg/DeepSeekHub@main/DeepSeekHub.lua"))()
```

## Что умеет

- Автовыбор страны, экономика, производство, исследования (копит на самый дешёвый доступный тех)
- Армия: найм, группы, генералы, движение дивизий, атака и захват клеток
- Флот: порты, погрузка десанта, морские вторжения, охота военными кораблями на вражеские флоты
- Реакция на десант: вражеский флот с погруженными транспортами у нашего берега → ближайшие здоровые дивизии бегут защищать пляж (`react=coast:<клетка>xN` в debug)
- Дипломатия: союзы, мир, обоснование и объявление войны, цель войны (список стран с поиском), подготовка к войне (стягивание дивизий к границе, форты)
- Стабильность: Crackdown, пропаганда, защита от гражданской войны и безопасное авто-подчинение (puppet)
- Меню на английском с иконками Lucide: вкладки Auto / General / Economy / Military / Diplomacy / Config / About; сворачиваемая и перетаскиваемая мини-панель для телефонов
- Пресеты в Auto: Classic, Normal, Aggressive, Money, Naval — применяются одним нажатием; каждый пресет запоминает ваши изменения (кнопка Reset preset edits в Config сбрасывает правки)
- Тумблеры модулей: что бот делает автоматически, включая Auto Defend Coast, Auto Hunt Fleets, Auto Save Research

## Настройки

- Конфиг хранится в `DeepSeekHubConfig.json` и сохраняется автоматически при изменении настроек.
- Вкладка Config: Save config / Load config / Reset to preset / Reset preset edits.
- War Target: вкладка Diplomacy → Attack country → откроется список стран с поиском (или Auto).

## Отладка

- `Workspace.AutoGameDebug` — строка статуса бота (страна, деньги, действия, staging, war, target, react и т.д.).
- `Workspace.AutoGamePerf` — время тика по менеджерам.

## Лицензия

MIT (см. [LICENSE](LICENSE)). Иконки — [Lucide](https://lucide.dev), ISC License, бесплатно для личного и коммерческого использования.

## Автор

roblox234dd-jpg
