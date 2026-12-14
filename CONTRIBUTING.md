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

All dungeon and raid shorthands live inside `Core/Parser.lua` in the `ns.InstanceCatalog` table:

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
2. Test your changes in-game with `/reload` and ensure no Lua errors occur.
3. Keep files modular (`Locales/`, `Core/`, `UI/`).
4. Open a Pull Request describing what you added or fixed.
