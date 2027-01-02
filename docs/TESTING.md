# Testing and compatibility

DarkHouse Manage Bots targets the original WotLK 3.3.5a client (Interface 30300). The reference server is DarkHouse, running AzerothCore with mod-playerbots. The addon uses client APIs and server-supported commands; it does not implement Playerbots on the server.

## 2.1.1 TEST: DarkHouse Progression reports

The report parser is aligned with the supplied mod-darkhouse-progression source (2027-01-01). Headless tests check eleven response variants (119 server lines), all five DHP commands, the two server languages, formatting, unrelated-message rejection, multi-line replies, timeout, retry, and the report window. The existing headless UI and five localization tests continue to run.

The old four-second English-only filter is replaced with an eight-second initial wait, two-second idle timeout after matching data, and sixteen-second absolute timeout. The window is bounded to 256 lines with an explicit truncation notice; the full chat output is kept. This remains a chat-text parser, not a versioned server protocol; changes to server output may require a parser update.

In-game acceptance: with the module unchanged, install the new addon and restart the UI; click Personal stage, PvP, Status, Validation, and Help, compare the report with chat, scroll to the end, repeat a request, and switch between two reports. Test both server locales if available. Check bot commands and report/gear views afterwards. No worldserver restart is needed.

## Verification of the 2.1.0 source published here

The 2.1.0 package retains the gameplay logic of 2.0.7. The following checks passed during preparation of the repository:

- Headless UI/chat regression tests, including group and raid recruitment, inspection, role and talent control, command routing and stop/cancellation paths.
- Localization consistency: 458 UI strings, 1,832 non-Russian translations, matching placeholders.
- Compatibility listing: seven TOC-loaded Lua files; maximum 54 upvalues, within the project's conservative budget of 55 (client limit 60).
- Separate interface tests for Russian, English, German, Spanish and French.

These automated checks use a mocked game UI and do not replace testing in the actual WoW 3.3.5a client. The native Lua 5.1 compiler was not available in the repository preparation environment; the compatibility check used texluac's listing.

## In-game acceptance reported by the project

The 2.0.7 in-game test report, on which 2.1.0 Stable is based, recorded **6/6** scenarios passed:

- Party template: a solo player recruits four bots.
- Ten-player template: a solo player recruits nine bots and the group converts to a raid.
- Ten-player template: one existing bot is retained and eight more are recruited.
- Twenty-five- and forty-player templates.
- Stop recruitment button.
- Relevant capacity restrictions, existing functions and no reported Lua errors in the checked scenarios.

This does not guarantee compatibility with every server version, module fork or configuration.

## Run the included tests

Run from the root of this repository using Python 3 and TeX Live's Lua tools (`texlua`, `texluac`); optionally install a native Lua 5.1 compiler for the additional syntax check:

```sh
python3 tests/check_localization.py
python3 tests/check_legacy_lua.py
texlua tests/test_dhmb.lua .
texlua tests/test_progression.lua .

for language in ruRU enUS deDE esES frFR; do
    texlua tests/test_dhmb.lua . "$language"
done
```

The mock test scripts do not connect to a game realm.

## Report a problem

Use [Issues](https://github.com/redlaine/DarkHouseManageBots/issues). Include the client build, addon version, Playerbots/core revision if known, the action in question, reproduction steps and Lua error. Remove private information from all logs.

[Back to the project](../README.md) · [DarkHouse.pro](https://darkhouse.pro/)
