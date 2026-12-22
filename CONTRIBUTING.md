# Contributing to SagaLog

> *No skald weaves the sagas alone. Every rune added strengthens the ledger for all travelers of Azeroth.*

Thank you for helping improve **SagaLog** for **World of Warcraft: Forever**! Whether you are adding a new language, reporting a missing dungeon boss, or refining the UI, every contribution is welcome.

---

## Ways to Contribute

### 1. Adding a New Language (Skald Translations)

SagaLog separates all UI strings into the `Locales/` folder so new languages can be added without touching core logic:

1. Copy `Locales/enUS.lua` to `Locales/<localeCode>.lua` (e.g., `frFR.lua`, `esES.lua`, `ruRU.lua`).
2. Add the locale guard at the very top of your new file:
   ```lua
   if GetLocale() ~= "frFR" then return end
   ```
3. Translate all string values inside `ns.L` while keeping the keys intact.
4. Register the new file in `SagaLog.toc` right after `Locales\deDE.lua`.

### 2. Adding Missing Dungeons, Raids, or Boss NPC IDs

All dungeon and raid shorthands live inside `Modules/Tasks/Parser.lua` in the `ns.InstanceCatalog` table:

1. Find the final boss's **Creature NPC ID** (language-independent).
2. Add a new entry under the matching category (`FW_RAID`, `FW_DUNG`, `CL_DUNG`, or `CL_RAID`):
   ```lua
   { cat = "FW_DUNG", code = "HoT", name = "The Hall of Thanes", lvl = "13-18", npcID = 261319, keys = { "hot", "thanes" } },
   ```
3. Both the `/sagainstances` browser and natural keyword recognition will pick it up automatically.

### 3. Reporting Bugs or Suggesting Runes

- Use the **Bug Report** or **Feature Request** templates on the [Issues](../../issues) page.
- Include your **SagaLog version**, **WoW client language**, and any **Lua error messages** if applicable.

---

## Submitting a Pull Request

1. Fork the repository and create a new branch from `main` (e.g., `feat/frFR-locale` or `fix/boss-id`).
2. Test your changes in-game and ensure no Lua errors occur. After changing the TOC, fully restart WoW; `/reload` alone does not reload TOC metadata.
3. Keep files modular (`Locales/`, `Core/`, `Modules/`, `UI/`).
4. Open a Pull Request describing what you added or fixed.

## Repository Layout and Load Order

- `Locales/` holds localized strings; English loads first and supplies the fallback.
- `Core/` contains database and event handling, the optional RHToolsCore adapter, and the
  existing sync files. `Core/SyncInbox.lua` and `Core/Sync.lua` remain at their original paths
  because RHWoWSync/SyncTool checks those exact TOC entries and writes to the inbox path.
- `Modules/Tasks/` contains the parser and instance catalog; `Modules/Buffs/` contains reminder
  and profession cooldown modules. Add other module directories only when needed.
- `UI/` contains the presentation and settings; `Assets/` contains media; `tests/` holds the
  tracked standalone specs. The release workflow packages only addon runtime files and assets.

Keep the order in `SagaLog.toc`: locales, database and optional adapter, inbox before sync,
task parser, buff and profession modules, events, and finally the UI files in their existing
order. Database namespace helpers must exist before dependent modules register callbacks;
the parser and reminders must be available when events run. Add or move runtime files in the
TOC without changing the order of existing dependencies.

### Running the Lua specs

From the repository root, using an available Lua runtime compatible with Lua 5.1 or Fengari:

```powershell
foreach ($spec in Get-ChildItem 'tests\*_spec.lua') {
    npx --yes --package fengari-node-cli fengari -e "dofile([[$($spec.FullName)]])"
    if ($LASTEXITCODE -ne 0) { throw "Failed: $($spec.Name)" }
}
```

Using `dofile` makes Fengari return a nonzero exit code for Lua errors, unlike direct script
execution in some versions. `tests/*_spec.lua` files are tracked; other local
`test*` files remain ignored. Validate the TOC and the release ZIP when changing paths.
