<p align="center">
  <a href="https://darkhouse.pro/"><img src="docs/media/darkhouse-logo.png" width="144" alt="DarkHouse"></a>
</p>

<h1 align="center">DarkHouse Manage Bots</h1>
<p align="center"><strong>Собери группу. Управляй ботами. Возглавь рейд.</strong></p>
<p align="center">Единый инструмент управления Playerbots для оригинального клиента World of Warcraft: Wrath of the Lich King 3.3.5a.</p>

<p align="center">
  <a href="https://github.com/redlaine/DarkHouseManageBots/releases"><img alt="Версия 2.1.1 TEST" src="https://img.shields.io/badge/version-2.1.1%20TEST-caa055?style=flat-square"></a>
  <img alt="WoW 3.3.5a" src="https://img.shields.io/badge/WoW-3.3.5a%20%7C%2030300-497da7?style=flat-square">
  <img alt="AzerothCore Playerbots" src="https://img.shields.io/badge/AzerothCore-Playerbots-263e58?style=flat-square">
  <a href="LICENSE"><img alt="Лицензия GPL-3.0-only" src="https://img.shields.io/badge/license-GPL--3.0-3b8062?style=flat-square"></a>
  <a href="https://darkhouse.pro/"><img alt="Официальный сайт DarkHouse" src="https://img.shields.io/badge/Official%20project-darkhouse.pro-caa055?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://darkhouse.pro/">Официальный сайт</a> &nbsp;·&nbsp;
  <a href="https://github.com/redlaine/DarkHouseManageBots/releases">Скачать / Releases</a> &nbsp;·&nbsp;
  <a href="https://darkhouse.pro/how-to-play/">Как начать играть</a> &nbsp;·&nbsp;
  <a href="README.md">English</a>
</p>

---

**DarkHouse Manage Bots (DHMB)** объединяет управление ботами, набор группы и рейда, просмотр экипировки, таланты и боевые стратегии в одном игровом интерфейсе. Разработан для проекта **[DarkHouse](https://darkhouse.pro/)** на базе AzerothCore с mod-playerbots.

## Возможности

| | |
| :---: | :---: |
| **5 / 10 / 25 / 40** участников в шаблонах | **10** классов WotLK |
| **5** языков интерфейса | **1** компактное окно |

<p align="center">
  <a href="docs/media/01-group-roster.png"><img src="docs/media/01-group-roster.png" width="680" alt="Состав группы в DarkHouse Manage Bots"></a>
</p>

| Раздел | Описание |
| --- | --- |
| Управление ботами | Следование, остановка, отступление, атака, пул, призыв и другие поддерживаемые команды. |
| Бой и вне боя | Управление стратегиями танков, ДД, лекарей и другими доступными стратегиями. |
| Состав группы и рейда | Фильтры класса и роли, поиск; уровень, спек, iLvl, GearScore и состояние проверки. |
| Экипировка и отчёты | Осмотр доступных участников, просмотр полученных данных экипировки, персонажа и стратегий. |
| Шаблоны состава | Настраиваемые PvE/PvP-шаблоны на 5, 10, 25 и 40 мест, квоты классов и сохранение своих шаблонов. |
| Быстрый набор | Добор недостающих мест по шаблону, по одному боту за запрос, перевод в рейд при необходимости и остановка набора. |
| Таланты | Получение PvE/PvP-раскладок с сервера для всех десяти классов и применение доступной раскладки к выбранному боту. |
| Профили и языки | Личные настройки и профили, русский, английский, немецкий, испанский, французский. |
| Dungeon Control и DHP | Дополнительные возможности при поддержке соответствующих команд сервером. |

Обычные команды учитывают фактическую цель: в личный чат выбранному подходящему боту либо в чат группы/рейда. Отдельные действия, включая смену талантов, требуют подтверждённой персональной цели. Права игрока и набор поддерживаемых команд определяются сервером.

> [!NOTE]
> Данные состава и стратегий отражают последний успешный запрос или осмотр текущей сессии и не являются оценкой боевой готовности. Шаблоны сравнивают роли и спеки, но не назначают их автоматически.

## Скриншоты

| Управление ботами | Боевые стратегии |
| :---: | :---: |
| <a href="docs/media/02-bot-control.png"><img src="docs/media/02-bot-control.png" alt="Управление ботами" width="100%"></a> | <a href="docs/media/03-combat-strategies.png"><img src="docs/media/03-combat-strategies.png" alt="Боевые стратегии" width="100%"></a> |
| Управление подземельями | Таланты |
| <a href="docs/media/04-dungeon-control.png"><img src="docs/media/04-dungeon-control.png" alt="Управление подземельями" width="100%"></a> | <a href="docs/media/05-bot-talents.png"><img src="docs/media/05-bot-talents.png" alt="Варианты талантов жреца" width="100%"></a> |

[Все скриншоты в оригинальном размере](docs/media/).

## Установка

**Требования:** оригинальный WotLK 3.3.5a (сборка 12340, Interface 30300) и игровой мир с совместимыми командами Playerbots. Современные Retail и WotLK Classic не поддерживаются.

1. Закройте игру.
2. Откройте [Releases](https://github.com/redlaine/DarkHouseManageBots/releases) и скачайте ZIP-архив аддона из стабильного релиза.
3. Распакуйте папку `DarkHouseManageBots` в `World of Warcraft/Interface/AddOns/`.
4. При обновлении сделайте резервную копию старой папки аддона и замените её новой. SavedVariables персонажа не удаляйте.
5. Запустите WoW, включите аддон на экране выбора персонажа и войдите в игру.

```text
World of Warcraft/
└── Interface/
    └── AddOns/
        └── DarkHouseManageBots/
            ├── DarkHouseManageBots.toc
            ├── Main.lua
            ├── Locale.lua
            └── остальные Lua-файлы аддона
```

На сервере ничего дополнительно устанавливать или перезапускать для самого аддона не требуется, если совместимые команды Playerbots уже работают. На других сборках и форках часть команд может отличаться; эталонная среда — проект DarkHouse.

### Быстрый старт

| Действие | Как выполнить |
| --- | --- |
| Открыть аддон | Кнопка у миникарты или `/dhmb` |
| Настройки | ПКМ по кнопке у миникарты |
| Вернуть значок миникарты | `/dhmb minimap` |
| Получить данные участников | «Состав» → выбрать участника или запросить данные группы |
| Набрать группу/рейд | «Состав» → «Сводка» → «Шаблоны» → «Быстрый набор» |
| Изменить таланты бота | Взять подходящего бота в цель → «Талы» → запросить/выбрать раскладку → подтвердить |
| Переключить язык | Настройки → Язык интерфейса → Применить язык |

## Текущая тестовая сборка · 2.1.1 TEST

Сборка 2.1.1 TEST исправляет вывод актуальных русских и английских ответов DHP. Игровая логика стабильной 2.1.0 и серверные команды сохранены; требуется проверка в игре.

Стабильный релиз ветки 2.0.x сохраняет игровую логику версии 2.0.7. В игровых тестах DarkHouse подтверждены набор на 5/10/25/40 участников, добавление только недостающих мест, преобразование группы в рейд, остановка набора и отсутствие ошибок Lua в проверенных сценариях.

- [История обновлений (EN)](CHANGELOG.md)
- [Подробная история разработки (RU)](docs/DEVELOPMENT_HISTORY_RU.md)
- [Тестирование и совместимость (EN)](docs/TESTING.md)

## Играй на DarkHouse

**DarkHouse** — игровой проект WotLK 3.3.5a с поддержкой Playerbots. Познакомься с проектом, создай аккаунт и начни своё приключение в Азероте.

<p align="center">
  <a href="https://darkhouse.pro/"><strong>Официальный сайт DarkHouse.pro</strong></a>
  &nbsp;·&nbsp;
  <a href="https://darkhouse.pro/how-to-play/"><strong>Как начать играть</strong></a>
  &nbsp;·&nbsp;
  <a href="https://darkhouse.pro/en/how-to-play/"><strong>How to play (EN)</strong></a>
</p>

## Обратная связь

Об ошибках и пожеланиях сообщайте через [GitHub Issues](https://github.com/redlaine/DarkHouseManageBots/issues). Укажите версию аддона, сборку клиента, используемый сервер и версию Playerbots, действия для воспроизведения и текст ошибок Lua. Не публикуйте пароли, токены, внутренние адреса сервера и личные сведения.

## Авторство

**Проект:** [DarkHouse](https://darkhouse.pro/)  
**Исполнитель:** Dark™  
**Репозиторий:** [redlaine/DarkHouseManageBots](https://github.com/redlaine/DarkHouseManageBots)

## Лицензия

© 2026 Dark™ (DarkHouse). Исходный код аддона распространяется по **[GNU GPL версии 3](LICENSE)** (GPL-3.0-only). Подробнее о границах лицензии и исключениях для логотипа и игровых изображений — в [уведомлении об авторстве и лицензировании](NOTICE.md).

DarkHouse Manage Bots — независимый аддон сообщества; World of Warcraft и связанные товарные знаки принадлежат соответствующим правообладателям.
