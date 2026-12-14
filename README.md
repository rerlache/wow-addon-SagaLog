# SagaLog

A lightweight, smart To-Do list and deed tracker addon built specifically for **World of Warcraft: Forever** (Interface `16001`).

SagaLog automatically detects your goals from natural text or batch imports and checks them off in real time as you level up, turn in quests, farm materials, clear dungeons, or complete Legacy Challenges.

---

## Features

* **Smart Auto-Completion:** Automatically tracks and checks off tasks without needing manual lookups:
  * **Levels:** Typing `Reach Level 35` or `lvl 40` checks off automatically upon reaching that level.
  * **Dungeon Runs:** Typing shorthand like `Finish SM:G` or `Run DM` completes automatically when the dungeon's final boss dies.
  * **Item Farming:** Typing `20x Linen Cloth` (or using item IDs) tracks your bags and bank and completes once the target count is reached.
  * **Legacy Challenges:** Automatically scans the client for WoW: Forever Legacy achievements (e.g., *Novice Spelunker*) and checks them off upon completion.
  * **Quests & IDs:** Supports explicit batch imports via `quest:<ID>:<Text>`, `item:<ID>:<Count>:<Text>`, and `ach:<ID>:<Text>`.
* **Account-Wide Alt Management:**
  * View and edit the active To-Do lists of all your characters from a single dropdown without relogging.
  * Send individual tasks directly to any alt with a single click (`>`).
* **Automatic History & Milestone Reuse:**
  * Completed tasks are automatically archived with a timestamp upon login or `/reload`.
  * Browse any character's completed history and copy past milestones (like `Reach Level 20`) straight onto new alts.
* **Built-in Legacy Browser:** Open `/sagalegacy` to browse all client Legacy Challenges with their IDs and completion status, and add them to your list with one click.
* **Draggable Minimap Button:** Quick access to your active log (Left-Click) and history (Right-Click).

---

## Installation

1. Download or clone this repository into your WoW: Forever AddOns directory:
   ```text
   <WoW Forever Folder>/Interface/AddOns/SagaLog/
   ```
2. Ensure the folder contains `SagaLog.toc`, `SagaLog.tga`, `Core/`, and `UI/`.
3. Restart your game client (or type `/reload` if updating existing files).

---

## Commands

| Command | Description |
| :--- | :--- |
| `/sagalog` or `/todo` | Toggle the main SagaLog window |
| `/sagahistory` | Toggle the completed deeds history window |
| `/sagalegacy` | Toggle the Legacy Challenges browser |

---

## Import & Input Syntax Examples

You can enter single tasks in the top bar or paste multiple lines into the bottom import box:

```text
Level 35
Finish SM:G
20x Linen Cloth
Complete Novice Spelunker
quest:33:Wolves Across the Border
item:2589:20:Farm 20x Linen Cloth
ach:62031:Novice Spelunker
```
