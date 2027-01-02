<p align="center">
  <a href="https://darkhouse.pro/"><img src="docs/media/darkhouse-logo.png" width="144" alt="DarkHouse"></a>
</p>

<h1 align="center">DarkHouse Manage Bots</h1>
<p align="center"><strong>Build your party. Command your bots. Lead your raid.</strong></p>
<p align="center">A complete Playerbots companion for the original World of Warcraft: Wrath of the Lich King 3.3.5a client.</p>

<p align="center">
  <a href="https://github.com/redlaine/DarkHouseManageBots/releases"><img alt="Version 2.1.1 TEST" src="https://img.shields.io/badge/version-2.1.1%20TEST-caa055?style=flat-square"></a>
  <img alt="WoW 3.3.5a" src="https://img.shields.io/badge/WoW-3.3.5a%20%7C%2030300-497da7?style=flat-square">
  <img alt="AzerothCore Playerbots" src="https://img.shields.io/badge/AzerothCore-Playerbots-263e58?style=flat-square">
  <a href="LICENSE"><img alt="GPL-3.0-only license" src="https://img.shields.io/badge/license-GPL--3.0-3b8062?style=flat-square"></a>
  <a href="https://darkhouse.pro/"><img alt="DarkHouse website" src="https://img.shields.io/badge/Official%20project-darkhouse.pro-caa055?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://darkhouse.pro/">Official website</a> &nbsp;·&nbsp;
  <a href="https://github.com/redlaine/DarkHouseManageBots/releases">Downloads / Releases</a> &nbsp;·&nbsp;
  <a href="https://darkhouse.pro/en/how-to-play/">How to play</a> &nbsp;·&nbsp;
  <a href="README_RU.md">Русский</a>
</p>

---

**DarkHouse Manage Bots (DHMB)** brings playerbot management, party and raid recruitment, equipment information, talent presets and strategy controls together in one in-game interface. Developed for the **[DarkHouse](https://darkhouse.pro/) project**, using AzerothCore with mod-playerbots.

## At a glance

| | |
| :---: | :---: |
| **5 / 10 / 25 / 40** party and raid templates | **10** WotLK classes |
| **5** interface languages | **One** compact management interface |

<p align="center">
  <a href="docs/media/01-group-roster.png"><img src="docs/media/01-group-roster.png" width="680" alt="DarkHouse Manage Bots group roster"></a>
</p>

### What you can do

| Feature | Description |
| --- | --- |
| Bot control | Follow, stay, retreat, attack, pull, summon and other supported commands from a single panel. |
| Combat & out-of-combat strategies | Manage tank, DPS, healing and other available strategies. |
| Group & raid roster | Filter members by class or role; review level, specialization, iLvl, GearScore and scan status. |
| Equipment & reports | Inspect visible group members, review cached equipment, character data and strategy results. |
| Composition templates | Adjustable PvE/PvP presets for 5, 10, 25 and 40 total members, with class quotas and saved custom templates. |
| Quick recruitment | Fill remaining slots from a configured template, add one bot at a time, convert to raid when appropriate, and stop recruitment manually. |
| Talent presets | Request server-provided PvE/PvP builds for all ten WotLK classes and apply a supported build to the selected bot. |
| Profiles & localization | Save personal settings and profiles; select Russian, English, German, Spanish or French. |
| Dungeon control & DHP | Additional tools when the server supports their commands. |

General group commands follow the actual target: whisper to a valid selected bot, otherwise use the appropriate party or raid channel. Some sensitive actions, including talent changes, require an individual confirmed bot. Server permissions and supported command sets still apply.

> [!NOTE]
> Roster and strategy information reflects the last successful request or inspection in the current session, not a guarantee of combat readiness. Recruitment templates compare roles and specializations but do not automatically assign them.

## In-game screenshots

| Bot control | Combat strategies |
| :---: | :---: |
| <a href="docs/media/02-bot-control.png"><img src="docs/media/02-bot-control.png" alt="Bot control panel" width="100%"></a> | <a href="docs/media/03-combat-strategies.png"><img src="docs/media/03-combat-strategies.png" alt="Combat strategies panel" width="100%"></a> |
| Dungeon control | Talent presets |
| <a href="docs/media/04-dungeon-control.png"><img src="docs/media/04-dungeon-control.png" alt="Dungeon control commands" width="100%"></a> | <a href="docs/media/05-bot-talents.png"><img src="docs/media/05-bot-talents.png" alt="Priest talent presets" width="100%"></a> |

[Browse all screenshots in their original size](docs/media/).

## Installation

**Requirements:** original WotLK 3.3.5a (build 12340, Interface 30300) and a realm with compatible Playerbots commands. This is not an addon for modern Retail or WotLK Classic clients.

1. Close the game.
2. Open [Releases](https://github.com/redlaine/DarkHouseManageBots/releases) and download the addon ZIP attached to the stable release.
3. Extract the `DarkHouseManageBots` folder into `World of Warcraft/Interface/AddOns/`.
4. For an update, back up and replace the old addon folder; keep your character SavedVariables.
5. Launch WoW, enable the addon at character selection and enter the game.

The game directory should contain:

```text
World of Warcraft/
└── Interface/
    └── AddOns/
        └── DarkHouseManageBots/
            ├── DarkHouseManageBots.toc
            ├── Main.lua
            ├── Locale.lua
            └── other addon Lua files
```

No server-side installation or restart is required for the addon itself. The realm must already provide the compatible Playerbots features. Compatibility with other server forks and their custom commands may vary; the DarkHouse environment is the reference setting.

### Getting started

| Action | How to |
| --- | --- |
| Open the addon | Click the minimap button or type `/dhmb` |
| Open settings | Right-click the minimap button |
| Reset minimap button position | `/dhmb minimap` |
| Scan your party | Roster → select a member or request group data |
| Recruit a party or raid | Roster → Summary → Templates → Quick recruitment |
| Change a bot's talent build | Target a supported bot → Tal. → request/select a build → confirm |
| Switch language | Settings → Interface language → Apply |

## Current test build · 2.1.1 TEST

The 2.1.1 test build fixes the DHP report display for the current Russian and English server responses. The stable 2.1.0 gameplay logic and server commands are retained; live acceptance of this fix is pending.

This release stabilizes the 2.0.x series and retains the tested 2.0.7 gameplay logic. The DarkHouse in-game test report confirmed recruitment of 5/10/25/40 members, adding only missing slots, automatic group-to-raid conversion, cancellation and the checked Lua error-free scenarios.

- [Changelog](CHANGELOG.md)
- [Detailed development history (Russian)](docs/DEVELOPMENT_HISTORY_RU.md)
- [Testing and compatibility notes](docs/TESTING.md)

## Play on DarkHouse

**DarkHouse** is a WotLK 3.3.5a project with Playerbots support. Explore the project, create an account and build your own adventure in Azeroth.

<p align="center">
  <a href="https://darkhouse.pro/"><strong>Visit DarkHouse.pro</strong></a>
  &nbsp;·&nbsp;
  <a href="https://darkhouse.pro/en/how-to-play/"><strong>How to play (EN)</strong></a>
  &nbsp;·&nbsp;
  <a href="https://darkhouse.pro/how-to-play/"><strong>Как начать играть (RU)</strong></a>
</p>

## Help and feedback

Please use [GitHub Issues](https://github.com/redlaine/DarkHouseManageBots/issues) for bug reports and feature suggestions. Include the addon version, client build, server/core and Playerbots configuration context, steps to reproduce, and any Lua error text. Do not include passwords, tokens, private server addresses or other personal information.

## Credits

**Project:** [DarkHouse](https://darkhouse.pro/)  
**Developer:** Dark™  
**Repository:** [redlaine/DarkHouseManageBots](https://github.com/redlaine/DarkHouseManageBots)

## License

Copyright © 2026 Dark™ (DarkHouse). The addon source code is licensed under the **[GNU GPL v3.0 only](LICENSE)** (GPL-3.0-only). See [copyright and licensing notice](NOTICE.md) for the scope of the license and excluded brand/game image assets.

DarkHouse Manage Bots is an independent community addon; World of Warcraft and related marks belong to their respective owners.
