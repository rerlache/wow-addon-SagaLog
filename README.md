# SagaLog

A lightweight, smart To-Do list and deed tracker addon built specifically for **World of Warcraft: Forever** (Interface `16001`).

SagaLog automatically detects your goals from natural text or batch imports and checks them off in real time as you level up, turn in quests, level professions, farm materials, gain reputation, clear dungeons/raids, or complete Legacy Challenges.

---

## Features

* **Smart Auto-Completion:** Automatically tracks and checks off tasks without needing manual lookups:
  * **Levels:** Typing `Reach Level 35` or `lvl 40` checks off automatically upon reaching that level.
  * **Professions & Smart Alt-Routing:** Dynamically reads your character's learned skills (`Mining 225`, `Reach 300 First Aid`). If your current character does not have that profession, SagaLog automatically routes the task to the alt that knows it.
  * **Reputation:** Dynamically reads localized faction standings (`Revered with Argent Dawn`, `Stormwind Exalted`, or via faction IDs) and completes automatically upon reaching the target standing.
  * **Dungeons & Raids (Language-Independent NPC IDs):** Typing shorthand like `Finish SM:G`, `Clear HoT`, `Run Dalaran`, `Clear Barrow Deeps`, or `Run MC` tracks the final boss via NPC ID and completes automatically when defeated.
  * **Item Farming:** Typing `20x Linen Cloth` (or using item IDs) tracks your bags and bank and completes once the target count is reached.
  * **Legacy Challenges:** Automatically scans the client for WoW: Forever Legacy achievements (e.g., *Novice Spelunker*) and checks them off upon completion.
  * **Explicit ID Imports:** Supports `quest:<ID>:<Text>`, `item:<ID>:<Count>:<Text>`, `boss:<NpcID>:<Text>`, `prof:<Name>:<Skill>:<Text>`, `rep:<FactionID>:<Standing>:<Text>`, and `ach:<ID>:<Text>`.
* **Built-in Browsers for Instances & Legacy Challenges:**
  * Open `/sagainstances` (or click **Dungeons**) to browse all Classic and WoW: Forever dungeons and raids grouped by category and level range, and add them with one click.
  * Open `/sagalegacy` (or click **Legacy**) to browse all client Legacy Challenges with their IDs and completion status.
* **Multi-Language Support (`enUS` & `deDE`):** Full UI localization alongside language-independent boss IDs, dynamic skill detection, and client-localized reputation standings.
* **Account-Wide Alt Management & Notifications:**
  * View and edit the active To-Do lists of all your characters from a single dropdown without relogging.
  * Send individual tasks directly to any alt with a single click (`>`).
  * Receive a chat notification upon login whenever another character routed or sent new tasks to your current character.
* **Automatic History & Milestone Reuse:**
  * Completed tasks are automatically archived with a timestamp upon login or `/reload`.
  * Browse any character's completed history and copy past milestones (like `Reach Level 20`) straight onto new alts.
* **Draggable Minimap Button:** Quick access to your active log (Left-Click) and history (Right-Click).

---

## Project Structure

```text
SagaLog/
├── SagaLog.toc               # Addon manifest & SavedVariables
├── SagaLog.tga             # Custom 128x128 addon & minimap icon
├── README.md                 # Documentation
├── LICENSE                   # MIT License
├── Locales/
│   ├── enUS.lua              # English base strings & fallback
│   └── deDE.lua              # German localization
├── Core/
│   ├── Database.lua          # Per-character storage, archiving & cross-char copy
│   ├── Parser.lua            # Smart keyword recognition, instance catalog & ID parsing
│   └── Events.lua            # Real-time event listeners & progress checks
└── UI/
    ├── MinimapButton.lua     # Draggable minimap button
    ├── MainFrame.lua         # Main To-Do window, character switcher & import/export
    ├── HistoryFrame.lua      # Archived history browser & milestone reuse
    ├── LegacyListFrame.lua   # Client Legacy Challenges browser
    └── InstanceListFrame.lua # Categorized Classic & WoW: Forever Dungeon/Raid browser
```

---

## Installation

1. Download or clone this repository into your WoW: Forever AddOns directory:
   ```text
   <WoW Forever Folder>/Interface/AddOns/SagaLog/
   ```
2. Ensure all folders (`Locales/`, `Core/`, `UI/`) and files (`SagaLog.toc`, `SagaLog.tga`) are intact.
3. Restart your game client (or type `/reload` if updating existing files).

---

## Commands

| Command | Description |
| :--- | :--- |
| `/sagalog` or `/todo` | Toggle the main SagaLog window |
| `/sagalog ?` or `/sagalog help` | Print formatted command & syntax help in chat |
| `/sagahistory` | Toggle the completed deeds history window |
| `/sagainstances` or `/sagadungeons` | Toggle the Dungeons & Raids browser |
| `/sagalegacy` | Toggle the Legacy Challenges browser |

---

## Supported Dungeon & Raid Shorthands

* **WoW: Forever Raids:** `bd` / `barrow` (The Barrow Deeps), `hs` / `hyjal` (Hyjal Summit)
* **WoW: Forever Dungeons:** `hot` / `thanes` (Hall of Thanes), `rol` / `lordaeron` (Ruins of Lordaeron), `esw` / `excavation` (Excavation Site: Wetlands), `dal` / `dalaran` (City of Dalaran), `tdc` / `drowned` (The Drowned City), `ks` / `kroldok` (Krol'dok Stronghold), `alcaz` (Alcaz Prison), `bmh` / `blackmaw` (Blackmaw Hold), `tst` / `shapers` (The Shaper's Terrace)
* **Classic Dungeons:** `rfc`, `wc`, `dm` / `vc`, `sfk`, `bfd`, `stocks`, `gnomer`, `rfk`, `sm:g`, `sm:lib`, `sm:arm`, `sm:cath`, `rfd`, `ulda`, `zf`, `mara`, `st`, `brd`, `lbrs`, `ubrs`, `scholo`, `strat:live`, `strat:ud`, `dm:e`, `dm:w`, `dm:n`
* **Classic Raids:** `mc`, `ony`, `bwl`, `zg`, `aq20`, `aq40`, `naxx`

---

## Import & Input Syntax Examples

You can enter single tasks in the top bar or paste multiple tasks separated by **new lines** or **semicolons (`;`)** into the bottom import box:

```text
Level 35; Mining 225; Finish HoT
Reach 300 First Aid
Clear Barrow Deeps
20x Linen Cloth
Revered with Argent Dawn
Complete Novice Spelunker
quest:33:Wolves Across the Border
item:2589:20:Farm 20x Linen Cloth
boss:4543:Kill Bloodmage Thalnos
prof:Engineering:150:Engineering 150
rep:72:Exalted:Exalted with Stormwind
ach:62031:Novice Spelunker
```

---

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
