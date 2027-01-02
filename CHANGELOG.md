# Changelog

Notable updates to DarkHouse Manage Bots. For the original, detailed Russian development log, see [DEVELOPMENT_HISTORY_RU.md](docs/DEVELOPMENT_HISTORY_RU.md).

## 2.1.1 TEST — 2027-01-02

- Fixed the DHP report window rejecting the current DarkHouse Progression PvE/PvP response formats.
- Added command-specific parsing of Russian and English system replies for personal stage, PvP, status, validation and help; includes rewards, auction limits, unlocked content, Vault of Archavon and achievement requirements.
- Collects delayed and multiline replies with bounded initial, idle and hard timeouts; resets scroll and report content for each request.
- Preserves ordinary chat output, rejects unrelated system lines and leaves command routing/allowlists unchanged.
- Client-side only; no server module, database or progression mechanics changes.
- Added 11 response fixtures (119 lines) and UI regression tests. In-game acceptance pending.

## 2.1.0 Stable — 2026-12-30

- Stable milestone for the 2.0.x series, based on the tested 2.0.7 gameplay logic.
- Version metadata and documentation updated. No changes to gameplay logic or outgoing server commands compared with 2.0.7.
- In-game acceptance on DarkHouse confirmed all six reported 2.0.7 scenarios.

## 2.0.7 — Quick recruitment

- Automatic recruitment using class quotas from a complete composition template for 5, 10, 25 or 40 total members.
- Existing participants count toward the selected size. Adds only remaining slots, one supported request at a time.
- Automatic group-to-raid conversion when required and permitted outside the instance.
- Progress display, explicit confirmation, manual cancellation and capacity/permission/combat checks.
- Stops instead of retrying failed or unexpected recruitment automatically.

## 2.0.6 — Composition templates

- Eight editable PvE/PvP presets for 5, 10, 25 and 40 members.
- Class and role comparisons, snapshot of actual composition and known specializations.
- Up to 20 named, per-character saved templates.
- Confirmed single-bot recruitment based on missing class quotas.

## 2.0.5 — Selective scanning and strategy overview

- Request only missing character details, strategies or equipment data.
- Skip complete bots on missing-only rescans; preserve sequential requests and cancellation.
- New combat/out-of-combat strategy coverage overview for confirmed bots.

## 2.0.4.1 — Report and equipment fixes

- Report and Equipment buttons open without a preselected player or game target.
- Member chooser, GUID validation and cached equipment/report views.
- No automatic scans on opening a view.

## 2.0.4 — Roster summary

- Separate composition summary with role counts, coverage of known data and average GS/iLvl from successful inspections.
- Missing-data filter, column sorting and revised bottom buttons.
- Cached spec and strategy invalidation after talent changes.

## 2.0.3 — Equipment and full roster

- Dedicated visual overview for full groups and raids.
- Native sequential inspection, a 17-slot equipment card and local classic GearScore calculation.
- Configurable recruitment size outside instances and independent roster selection.

## 2.0.2.2 — Target routing

- Unified WHISPER / PARTY / RAID routing across Control, Combat and Out-of-combat.
- Separate handling of personal actions and group commands.
- Improved selected-bot validation, talent list routing and Dungeon Control reply display.
- Removed the server configuration action from the outgoing command interface.

## 2.0.1.x — Client compatibility

- Five interface languages.
- Fixed legacy FrameXML loading and minimap button problems.
- Preserved the addon settings, command profiles and class talent selector.

## Earlier releases (1.0.0 release candidates)

- Core bot control, role assistance, out-of-combat actions and talent presets.
- Gear and group management foundations, Dungeon Control and DHP integration.

---

**Project:** [DarkHouse](https://darkhouse.pro/) · **Developer:** Dark™
