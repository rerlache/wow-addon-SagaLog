# WoW: Forever (Interface 16001 / Patch 1.60.1) Addon Rules

- Target client: World of Warcraft: Forever (`## Interface: 16001`).
- Engine & API: Forever runs on the modern Retail 12.0+ (Midnight) engine, NOT Classic Era.
  - Always use modern `C_*` namespaces (`C_Spell`, `C_Container`, `C_AddOns`, `C_Timer`, `C_Item`, `C_Map`) and modern `(self, event, ...)` script/event handler signatures.
  - Never rely on removed legacy Classic globals (`GetSpellInfo`, `GetContainerItemInfo`, `GetAddOnMetadata`) or removed `COMBAT_LOG_EVENT_UNFILTERED` payloads.
  - Respect Midnight Secret Value restrictions: never perform arithmetic, string formatting, or comparisons on potentially secret values without `issecretvalue()` checks.
- WoW: Forever Specifics:
  - Keep `## Interface: 16001` in `.toc` files (do not overwrite it with `120001` unless multi-targeting).
  - Do not reference Retail-only content systems that do not exist in Forever (e.g., Warbanks, Mythic+, Dragonriding, or Retail-only continents/currencies).
  - When skinning or anchoring UI elements, prefer restyling or hooking Blizzard's modern Edit Mode frames rather than replacing protected frames.
- General Lua 5.1 Hygiene:
  - Always scope variables with `local` to avoid global pollution and taint.
- Keep Readme and Changelog files up to date with the latest changes, including new features, bug fixes, and compatibility notes.
  - Always update the changelog with the new version number and date when releasing a new version.
  - Keep the nordic flair
