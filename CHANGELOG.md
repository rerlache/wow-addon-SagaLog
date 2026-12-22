# Changelog

> *Every update carved in stone, every milestone remembered in the annals of SagaLog.*

The skalds record every notable change to **SagaLog** in this scroll.

---

## Unreleased

## 2.2.2 - 2026-12-23

### Added
- Add localized Web Synchronization controls to SagaLog's Settings tab and Blizzard's AddOns options, including status, connection ID entry, connect, disconnect, and confirmed reset.

### Changed
- Open SagaLog Settings in an XPGoldTracker-style standalone window by default, with Close/ESC handling and Blizzard AddOns Settings retained as an additional entry point.
- Align Settings with the XPGoldTracker interface: use categorized navigation, consistent control spacing, shared section headers, and a dedicated Web Synchronization page in both in-addon and Blizzard settings.
- Consolidate synchronization connection handling behind shared APIs used by Settings and `/sagalogsync`.
- Keep `/sagalogsync` as the only synchronization command and support `<UUID>`, `off`, `status`, and `reset`.
- Preserve the existing connection lock until an explicit reset while keeping characters, tasks, sync account identity, and other SavedVariables intact.

## 2.2.0 - 2026-12-22

### Changed
- Move `Core/Parser.lua` to `Modules/Tasks/Parser.lua`, and move `Core/BuffWatcher.lua` and `Core/ProfessionCooldowns.lua` to `Modules/Buffs/`.
- Move the tracked Lua specs from `spec/` to `tests/`; keep both sync files in `Core/` for existing SyncTool compatibility.
  The moved specs are `CharacterIdentity_spec.lua`, `MainFramePosition_spec.lua`, `OptionsRegistration_spec.lua`,
  `ReminderCombat_spec.lua`, `Sync_spec.lua`,
  `TaskHUDLocalization_spec.lua`, and `TaskHUDReorder_spec.lua`.
- Update the documented Fengari test command to return a failure when a spec raises a Lua error.
- Validate tests and packages before tag-based GitHub releases and stable CurseForge uploads.

## 2.1.0 - 2026-12-21

### Changed
- Buff, weapon, consumable, and companion reminders no longer cast spells or use items. Resolve them manually in game.
- Remove resolved reminders instead of saving them as completed tasks; migrate previously completed active reminders without changing regular tasks or history.
- Remove the optional WindowsSync companion and its separate build workflow from this repository.

## 2.0.0 - 2026-12-20

### Added
- Give regular tasks stable GUID-shaped `syncId` identities without changing quest/item IDs; copies receive new identities.
- Add opt-in, account-bound web imports with compare-and-swap protection, persisted receipts, and explicit deletion tombstones.

## 1.15.0 - 2026-12-15

### Fixed
- Avoid nil SavedVariables errors when dropdowns are initialized before SagaLog's database is loaded.
- Keep the main window large enough to show the task list when resizing, restoring an older size, or auto-fitting the Annals tab.

### Added
- Choose English, German, or the game-client language in either settings panel; the account-wide choice takes effect after `/reload`.
- Add a SavedVariables schema version and migrate the minimap position from degrees to radians while preserving existing character data.
- Add an option to hide the draggable minimap button; left-click now toggles the SagaLog window and right-click opens Blizzard's SagaLog options.
- Build each options control tree only when its panel is first opened.
- Keep completed-task history to the newest 2,000 entries per character.
- Use the six-cell HUD icon atlas for expand, pin, close, settings, task reordering, and quick-add controls.

### Changed
- Enlarge the navigation tabs on the right side of the main window.
- Move settings, window-position, HUD, task-order, and history persistence operations behind Core database methods and internal UI callbacks.
- Use dynamic addon asset paths and stop forcing debug logging on at addon load.

## 1.14.0 - 2026-12-15

### Added
- Register SagaLog's settings under Blizzard's Options → AddOns menu while retaining the settings tab in the main window.
- Add persisted resizing to the MainFrame, reorderable HUD task rows, and Annals height that fits its visible entries.
- Resize, pin, and persist the HUD's position and dimensions; restore the last visible main-window/HUD mode on login. Minimap left-, right-, and middle-click now open the HUD, main frame, and settings respectively.

### Fixed
- Use modern-first compatibility lookups for consumable item spells and previously unwrapped spell names in profession reminders and warlock options.
- Defer buff, consumable, weapon, and pet reminder scans during combat or while dead, and defer secure reminder overlay updates until combat ends.
- Preserve the main window's own position when minimizing to the HUD and restore it independently of the HUD's position, including after reload.
- **The Skald's Signposts:** Draw the HUD pin without unsupported font symbols and give all main-window tabs Nordic-flavoured English and German names.
- Store characters by GUID instead of first name and realm, so same-name Forever characters keep separate task lists. Show character names and classes in character selectors and preserve ambiguous older lists as selectable previous data.
- Reduce the main window's bottom padding and increase the space available for tasks above the import controls.

### Changed
- Move the minimized transparent task HUD's frame construction and task-list rendering into the dedicated `UI/TaskHUD.lua` module.

## 1.13.0 - 2026-12-15

### Added
- **The Fourfold Wayfinder:** Saga, Annals, Trials, and Legacy now live behind right-side icon tabs inside one framed MainFrame, with a fifth Settings tab for SagaLog options.
- **The Quiet Scout's HUD:** Minimize the ledger into a borderless task tracker with an open/total count, quick-add bar, and a single press to restore the full frame.
- **The Scribe's Lens:** Debug logging is enabled by default for troubleshooting and records SagaLog events and state changes in chat.
- **The Artisan's Hour:** Remember profession recipe cooldowns after crafting and pin a silent reminder on any character when they are ready, even after logging out.

### Fixed
- **Runes Across New Realms:** Guarded item, spell, spellbook, profession, aura, and bag lookups for the APIs available in WoW Interface 16001.
- **The Hunter's True Call:** Find dynamically named Call Pet spells in the Hunter spellbook and use the spellbook name for the reminder action.
- **A Clearer Ledger:** Repositioned the task input, Inscribe button, status line, and list so they remain within the MainFrame.

### Changed
- **No More Parchment Veil:** Removed the parchment skin option; SagaLog now uses the restrained dark Questie-inspired frame treatment.

---

## 1.12.0 - 2026-12-14

### Fixed
- **Marks on the Scroll:** Tags entered with new tasks and imports now appear in the tag filter.

### Added
- **The Demonic Pact:** Warlocks can choose different learned demons for solo, group, dungeon, and raid play, with a pinned click-to-summon reminder when the selected companion is missing, dead, or different.
- **Search the Scrolls:** Filter active tasks, history, dungeon and raid entries, and Legacy challenges by text.
- **Many Marks per Deed:** Add multiple tags to tasks and imports; filter by any tag and preserve them when copying or exporting.

---

## 1.11.0 - 2026-12-14

*Fresh from the forge: a new chapter of the saga.*

### Added
- **The Lone Hunter:** Hunters with Lone Wolf learned no longer receive feeding, revival, or calling reminders for a companion.
- **The Hunter's Loyal Companion — Pet Care:** A pinned reminder to feed an unhappy companion, revive a fallen one, or call a dismissed pet. Click outside combat to cast the corresponding learned spell; feeding also opens bags for food selection.
- **The War Chest — Consumable Multi-Select:** Choose flasks, elixirs, and scrolls separately from feast provisions, with an individual pinned, silent click-to-use reminder for each selected item.
- **Ready the Steel — Click-to-Apply Weapon Buffs:** Left-click a weapon reminder outside combat to apply the selected consumable or spell rank to its hand. Includes explicit detection of Classic rogue poisons.
- **Battle Readiness — Weapon Buff Reminders:** Independent opt-in setting with main-hand and off-hand source dropdowns for bag consumables and learned shaman imbues, with each learned rank selectable separately. Reminders are pinned, silent, and use the shared expiry threshold.
- **Order the Scroll — Drag-and-Drop Tasks:** Rearrange the viewed character's active deeds using the `::` handle. The order is saved per character, and tasks hidden by a tag filter stay in place.
- **By the Campfire — Optional Buff Reminders:** Watch Well Fed and Sleeping Bag buffs with configurable check interval, expiry threshold, and food selection in addon options. Reminders stay pinned above regular deeds and complete without a banner or herald's call.

---

## 1.10.0 - 2026-12-14

### Added
- **The Scribe's Caution — Duplicate Task Warning:** Alerts you in chat when adding a task that already exists on the target character's active scroll.
- **The Herald's Choice — Toast & Sound Toggles:** Independent controls for the completion banner and sound alert in both the main ledger and Blizzard's `Options > AddOns` panel.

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
