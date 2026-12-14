# Changelog

> *Every update carved in stone, every milestone remembered in the annals of SagaLog.*

All notable changes to **SagaLog** are documented in this scroll.

---

## Unreleased

### Added
- **Consumable Multi-Select:** Select flasks, elixirs, and scrolls separately from buff food, with an individual pinned, silent click-to-use reminder for each selected item.
- **Click-to-Apply Weapon Buffs:** Left-click a weapon reminder outside combat to apply the selected consumable or spell rank to its hand. Includes explicit detection of Classic rogue poisons.
- **Weapon Buff Reminders:** Independent opt-in setting with main-hand and off-hand source dropdowns for bag consumables and learned shaman imbues, with each learned rank selectable separately. Reminders are pinned, silent, and use the shared expiry threshold.
- **Drag-and-Drop Task Ordering:** Rearrange the viewed character's active tasks using the `::` handle. The order is saved per character, and tasks hidden by a tag filter stay in place.
- **Optional Buff Reminders:** Track Well Fed and Sleeping Bag buffs with configurable check interval, expiry threshold, and food selection in addon options. Buff reminder tasks stay pinned above regular tasks and complete without a toast or sound.

---

## 1.10.0 - 2026-12-14

### Added
- **Duplicate Task Warning:** Alerts you in chat when adding a task that already exists on the target character's active scroll.
- **Toast & Sound Toggles:** Independent controls for the completion banner and sound alert in both the main ledger and Blizzard's `Options > AddOns` panel.

---

## 1.9.0 - 2026-12-14

### Added
- **Live Progress Counters:** Real-time `(current/target)` counters next to item, profession, and level goals.
- **Shift-Click Item Linking:** Shift-clicking items from bags, character sheets, or chat inserts `item:<ID>:1:<Name>` directly into the input bar.
- **Compact Dungeon Mode (`-` / `+`):** Collapses input and import scrolls into a slim checklist during dungeons and raids.

---

## 1.8.0 - 2026-12-14

### Added
- **Completion Toast Banner (`ToastFrame.lua`):** Gold-framed notification banner with sound alert upon task completion.
- **Automated Release Workflow:** GitHub Actions pipeline with tag validation and clean ZIP packaging.

---

## 1.7.0 - 2026-12-14

### Added
- **Multi-Language Support:** Full `enUS` and `deDE` UI localization alongside dynamic client reputation labels and learned skill detection.
- **Dungeons & Raids Codex (`/sagainstances`):** Categorized browser covering all Classic and WoW: Forever instances via language-independent boss NPC IDs.
- **Smart Profession Alt-Routing:** Automatically sends profession goals to the alt who knows that craft and notifies them upon login.
- **Semicolon Batch Imports & Chat Help:** Support for `;`-separated task lists and `/sagalog ?`.
- **Draggable Minimap Raven:** Custom 128x128 `.tga` icon with left-click (Ledger) and right-click (History) actions.
- **Modular Architecture:** Split core logic and UI into `Core/` and `UI/`.
- **SagaLog Rebranding:** Renamed addon to **SagaLog** with custom parchment rune artwork.
- **Cross-Character Management:** View alt lists, send tasks via `>`, and reuse milestones from any character's history.
- Initial release with smart keyword parsing (`Level`, `SM:G`, `20x Linen Cloth`, `Novice Spelunker`), batch import, and automatic history archiving.
