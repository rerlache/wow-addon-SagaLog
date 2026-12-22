<div align="center">
  <img src="./Assets/SagaLog.jpg" alt="SagaLog icon" width="160">
  <h1>SagaLog</h1>
  <p><em>Every deed leaves a rune. Every victory earns a place in the sagas.</em></p>
  <p>A personal task ledger and checklist for <strong>World of Warcraft: Forever</strong></p>
  <p>
    <a href="https://github.com/rerlache/wow-addon-SagaLog/releases"><img src="https://img.shields.io/github/v/release/rerlache/wow-addon-SagaLog?style=flat-square&amp;color=d4af37&amp;label=release" alt="Latest release"></a>
    <a href="https://github.com/rerlache/wow-addon-SagaLog/releases"><img src="https://img.shields.io/github/downloads/rerlache/wow-addon-SagaLog/total?style=flat-square&amp;color=2ea44f&amp;label=downloads" alt="Total downloads"></a>
    <a href="https://github.com/rerlache/wow-addon-SagaLog/actions/workflows/release.yml"><img src="https://img.shields.io/github/actions/workflow/status/rerlache/wow-addon-SagaLog/release.yml?branch=main&amp;style=flat-square&amp;label=build" alt="Release workflow status"></a>
    <img src="https://img.shields.io/badge/interface-16001-blue?style=flat-square" alt="WoW interface 16001">
    <a href="./LICENSE"><img src="https://img.shields.io/badge/license-MIT-d4af37?style=flat-square" alt="MIT license"></a>
  </p>
</div>

Inscribe your own custom goals or offer SagaLog a prepared scroll of tasks—it tracks your trials across levels, professions, reputations, quests, materials, dungeons, raids, and Legacy Challenges, striking completed deeds from the scroll as they occur. Any personal note without an auto-trigger can also be marked off by hand at any time.

## Your Saga Awaits

No hunt through menus is needed. Speak a goal in plain words, **Shift-click** an item from your bags, or offer SagaLog a prepared roll of tasks. When the deed is done, the rune is marked.

Before a deed is carved twice, SagaLog's scribe warns in chat when the same text already appears on the destination character's active scroll. Matching ignores ASCII capitalization and surrounding whitespace; duplicates are still added.

### Ordering Your Deeds

Use the four icon tabs on the right edge of SagaLog to move between **Saga**, **Annals**, **Trials**, and **Legacy**. The Settings gear opens SagaLog's options inside the same window; the same options are also registered under **Escape → Options → AddOns**. `/sagahistory`, `/sagainstances`, and `/sagalegacy` open the main frame on the matching tab.

Use **Search** in Saga, Annals, Trials, or Legacy to narrow the visible list as you type. Search matches literal text without distinguishing ASCII uppercase and lowercase; Trials also searches abbreviations and Legacy searches achievement IDs. Press Escape in the search field to clear it.

Drag the `::` handle in the main ledger or the reorder icon in the HUD beside an active task onto another task to change its place. The order is saved for the currently viewed character between sessions. Pinned reminders and tasks owned by other characters cannot be reordered from the HUD.

When a tag filter or search is active, only the visible tasks are reordered; hidden tasks keep their positions. The task text still supports left-click to mark a deed and right-click to remove it. In history, **Clear Annals** still clears the entire selected character's history, even while searching.

### Deeds of Progress

- **Personal Notes** — `Clean bank tabs` or `Whisper guild leader` (Left-click to mark complete, Right-click to remove)
- **Levels** — `Reach Level 35` or `lvl 40`
- **Professions** — `Mining 225` or `Reach 300 First Aid`
- **Reputation** — `Revered with Argent Dawn` or `Stormwind Exalted`
- **Items** — `20x Linen Cloth`, an item ID, or **Shift-click** any item while the scroll is open
- **Dungeons & Raids** — `Finish SM:G`, `Clear HoT`, `Run Dalaran`, `Clear Barrow Deeps`, or `Run MC`
- **Legacy Challenges** — complete an achievement such as `Novice Spelunker`
- **Named Imports** — quests, items, bosses, professions, reputation, and achievements by ID

## The Strength of the Ledger

### The Scribe & the Herald

SagaLog understands your goals and updates them as the world responds:

- **Live Progress Counters** — displays real-time `(current/target)` progress directly beside item, profession, and level goals (e.g., `20x Linen Cloth (14/20)`).
- **Shift-Click Item Linking** — Shift-clicking any item in your bags, character sheet, or chat while SagaLog is open inscribes `item:<ID>:1:<Name>` straight into the input line.
- **Task HUD (`−`)** — minimize the ledger into a separate translucent task window with its own task list and quick-add field. Drag its reorder icons to rearrange tasks, use the lower-right grip to resize it, and drag the window to move it. The lock icon pins its position; its position and dimensions are saved. Press the expand icon to restore the full ledger.
- **Resizable MainFrame** — drag the lower-right grip to resize the main ledger. Its size and position are saved independently of the HUD. Annals adjusts the window height to the number of visible history entries; long lists remain scrollable. Your chosen MainFrame height is restored when you leave that tab.
- Checks bags and bank storage for crafting materials.
- Reads learned professions and rank progress.
- Honors localized faction standings.
- Recognizes final bosses through language-independent NPC IDs.
- Scans Legacy Achievements in the current client.
- Completes relevant tasks in real time, or lets you toggle any entry manually with a Left-Click.
- Summons a gold-framed **Completion Banner** with sound whenever a deed is auto-completed or the entire scroll is cleared.
- Choose whether the herald raises a banner or sounds a call: **Herald's banner (completion toast)** and **Herald's call (completion sound)** in the **Settings** tab work independently. Both settings are shared across characters and saved between sessions.
- The **Settings** tab holds notification, camp reminder, weapon buff, consumable, and Warlock companion controls. Its contents scroll within the main window, and the same panel is available under **Escape → Options → AddOns**.
- **Debug logging** is disabled by default and can be enabled in settings for troubleshooting. It prints SagaLog events and database changes to chat; logs may contain character names and task text.

### Provisions for the Long Road

No warrior should march on an empty stomach. Open the **Settings** side tab and, under **Supplies for the Journey**, enable **Camp reminders: Well Fed and Sleeping Bag** to watch the logged-in character's buffs. Reminders are off by default. SagaLog adds a task when a watched buff is missing or nearing expiry and the corresponding food or sleeping bag is in your bags; it removes the task when the buff has enough time remaining. Checks pause in combat and while dead.

Buff reminder tasks are pinned above regular tasks and marked with `*` instead of a drag handle. They respect the tag filter and disappear silently when resolved, without a completion toast or sound. SagaLog does not apply buffs or use items for you.

**Ready the steel.** The **Battle readiness: temporary weapon buffs** checkbox reveals main-hand and off-hand dropdowns listing weapon-enhancement consumables in your bags (such as stones, oils, and poisons) and learned shaman imbues (Rockbiter, Flametongue, Frostbrand, and Windfury). Each learned spell rank is listed separately, and each hand remembers its selected spell and rank. Choose a source for each hand or leave it on **Any available weapon buff**. A reminder is created only when a source is available and a weapon is equipped; shields and other non-weapons are ignored.

Weapon reminders use the same check interval and expiry threshold and stay pinned. Apply the buff yourself; SagaLog removes the reminder when the weapon enchant is detected. Right-click removes a reminder manually. Rogue poisons in your bags are included alongside other weapon consumables.

Any active temporary enchant counts as buffed, even if it differs from the selected source; permanent enchants do not count. Disabling weapon reminders removes their tasks.

**Stock the war chest.** Consumables are separate from the single buff-food selection. In the **Settings** side tab, select multiple bag items from **Battle supplies (flasks, elixirs, scrolls)**. Each selection carves its own pinned, silent reminder when its buff is missing or nearing expiry. Use the item yourself; the reminder disappears when its use-spell buff is detected and returns when it expires or reaches the shared expiry threshold. Some custom items whose use spell differs from their applied aura may not be detected.

Selections persist across sessions. Depleted items remain selectable for removal and existing tasks remain visible. Deselecting an item removes its reminder. Conflicting consumables are not prevented; choose combinations supported by your client.

Choose any eligible food or a specific food from your bags, set the check interval (default: 5 seconds), and choose how many seconds before expiry to reactivate the reminder (default: 0). The food list includes Food & Drink items with a required level greater than zero; this does not guarantee every listed item grants Well Fed. Settings are shared across characters. Disabling reminders stops checks but leaves existing reminder tasks on the scroll.

### The Hunter & the Loyal Companion

Hunters who have **Lone Wolf** learned receive no Feed Pet, Revive Pet, or Call Pet reminders; existing pet reminders are removed when the talent is learned.

No hunter walks the wilds alone. A pinned reminder can bid you **Revive your fallen companion** when dead, or **Call your hunting companion** when dismissed; SagaLog finds the learned Call spell by scanning the spellbook, including clients that display a pet-specific name such as `Call <pet name>`. Cast the spell yourself; SagaLog removes the reminder when the companion is present. On clients that still expose pet happiness, SagaLog can also remind you to **Feed your hunting companion** below maximum happiness; current Interface 16001 clients may not expose that API, so Feed Pet detection can be unavailable there.

### The Warlock & the Demonic Pact

Warlocks can choose a learned demon separately for solo travel, a group outside instances, dungeons, and raids under **Demonic companions** in the **Settings** side tab. Each choice is saved per character and defaults to **No reminder**. Dungeon and raid instances take precedence over group membership; outside an instance a raid group uses the raid choice.

When the chosen demon is missing, dead, or different from the active pet, a pinned, silent reminder appears. Summon the demon yourself; the reminder vanishes once the chosen demon is active. If a previously selected spell is no longer learned, it remains visible in options until relearned or changed. Standard imp, voidwalker, succubus, felhunter, and felguard summons are supported when learned.

### The Artisan's Hour

When you craft a recipe with a cooldown, SagaLog reads its remaining cooldown from the open profession window and saves its expected ready time for that character. Once it expires, a silent reminder is pinned above your deeds on any character, including after logging back in without reopening the profession window. Another character's reminder includes their name; click it to dismiss it for that character's current cycle. Crafting the recipe again starts a new cycle.

The recipe must be in your own open profession window when the successful craft is detected, and the client must report its cooldown shortly afterward. Recipes crafted before tracking began are not discovered automatically. Active shared cooldowns for previously tracked recipes are refreshed when their profession is open; changes made while SagaLog cannot observe them can leave saved times stale. If a previously tracked craft cannot be read, SagaLog warns you and suppresses its reminder until an active cooldown is read again. The reminder indicates that the saved cooldown has elapsed, not that materials or other crafting requirements are met.

### Marks on the Scroll

The **All tags** dropdown filters the viewed character's active list by an existing task tag. Choose **All tags** to show the full list again; switching characters resets the filter.

Add one or more tags to a new task or an imported entry, for example `20x Linen Cloth #farm #cloth`. Each tag appears in the dropdown when opened; selecting one shows all tasks carrying it. Tags may contain letters, numbers, underscores, and hyphens. Repeated identical tags are saved once, and tags are case-sensitive. Exports retain all tags for re-import.

### The Clan of Alts

Send a task to another character and it follows them across the realm:

- View and edit every known character's active list (including saved level and profession progress).
- Automatically routes profession goals to the alt who knows that craft if your active character does not.
- Send a task with a single `>` rune.
- Copy a task to an alt or export it as text.
- Receive a login notification for tasks sent or routed to you.

Characters are stored by their unique GUID, not their first name. Character selectors show the name provided by the client and the class, so characters sharing a first name remain distinguishable. Each character must log in once after updating to register its new identity. If the client provides a full name, SagaLog uses it.

The current character's SavedVariables store the client-provided `firstName` and `lastName` separately; the existing `name` field remains as their combined display name for compatibility. SagaLog also stores the faction and race tokens and their localized display names. Current Forever API documentation exposes `C_ChatInfo.GetChannelRuleset` for chat channels, but no API for the player's character ruleset; SagaLog leaves that value unknown rather than guessing.

Older name-based lists remain available as **previous data** (**Altbestand** in German). Because these lists may already contain tasks from multiple same-name characters, SagaLog does not automatically assign them to one character. Select the old list and use `>` to copy tasks to the appropriate newly registered character; old history remains accessible in Annals.

### The Hall of Deeds

Completed tasks—whether auto-scribed or checked off by hand—are carried into the history hall:

- Automatic archiving adds the date and time upon login or `/reload`.
- Browse the history of any character.
- Restore an old task or remove it from the annals.
- Copy a past milestone onto the active character.
- Clear the selected history when a new chapter begins.
- Keep the latest 2,000 entries per character; older entries beyond this limit are removed.

### Optional RHToolsCore integration

SagaLog can register an adapter with **RHToolsCore API version 1** when `_G.RHToolsCore` is available. The integration uses `RHToolsCore:RegisterAddon("SagaLog", adapter)` and can register whether RHToolsCore loads before or after SagaLog. The TOC declares RHToolsCore as an optional dependency so an installed, enabled Core is loaded first when possible.

RHToolsCore is not required: without it, SagaLog's task, character, history, and settings features continue to work normally. Registration or API-version failures do not disable SagaLog. The Windows sync tool and web portal are not required for this integration or for SagaLog.

The adapter exposes colon-style methods:

- `GetSchemaVersion()` returns `1`.
- `ExportData()` returns a copy in the `SagaLogData` schema, version `1`.
- `ValidateImport(data)` returns `true` or `false, reason`.
- `ImportData(data)` validates and merges data, returning `true, summary` or `false, reason`.

Version 1 uses this JSON-compatible shape (task arrays contain SagaLog's supported task fields such as `id`, `count`, `tags`, and `completedAt` when relevant):

```json
{
  "format": "SagaLogData",
  "schemaVersion": 1,
  "characters": {
    "<character-key>": {
      "guid": "Player-1-00000001",
      "name": "Character",
      "realm": "Realm",
      "class": "HUNTER",
      "level": 60,
      "skills": { "mining": 300 },
      "active": [
        { "type": "item", "id": 2589, "count": 20, "text": "Linen", "done": false, "syncId": "11111111-1111-4111-8111-111111111111" }
      ],
      "history": [
        { "type": "text", "text": "Completed deed", "done": true, "syncId": "22222222-2222-4222-8222-222222222222", "completedAt": "2026-12-20 12:00" }
      ]
    }
  }
}
```

The payload contains character identity, level and profession skill progress, regular active tasks and their completion state, and completed task history. Transient `auto_buff` reminders are excluded. Imports are additive: existing task entries and character identity fields are never replaced, level/skill progress only advances, and identical task IDs are skipped. A task-ID/content or location conflict, locally deleted task ID, invalid payload, or import that would exceed the existing per-character history cap rejects the entire import before changing data. No local data is deleted, and the existing `SagaLogDB` name and schema version are unchanged by this integration.

### Codices of Trials & Legends

- **Trials** contains the categorized dungeon and raid codex; **Legacy** contains the Legacy Challenge catalog.
- `/sagainstances` or `/sagadungeons` opens SagaLog on Trials. `/sagalegacy` opens it on Legacy.

### The Minimap Raven

The draggable minimap button keeps SagaLog close at hand:

- **Left-click** — toggle the last-used SagaLog window.
- **Right-click** — open SagaLog settings.
- **Drag** — choose a place around the minimap.
- The button can be hidden in SagaLog's settings or Blizzard's **Options → AddOns** panel.

## The Mead Hall

### Installation

1. Download the latest `SagaLog-<version>.zip` from the [Releases](../../releases) page, or clone this repository.
2. Place the `SagaLog` folder beneath your addon directory:
   ```text
   <WoW Forever Folder>/Interface/AddOns/SagaLog/
   ```
3. Keep these paths intact:
   ```text
   SagaLog.toc
   SagaLog.tga
  Assets/HUDIcons.tga
   Locales/
   Core/
   UI/
   ```
4. Fully restart the client after any TOC change. For Lua-only updates, `/reload` is sufficient.

### Sacred Commands

| Command | Purpose |
| :--- | :--- |
| `/sagalog` or `/todo` | Open or close the main ledger |
| `/sagalog ?` or `/sagalog help` | Print command and syntax guidance in chat |
| `/sagahistory` | Open SagaLog on Annals |
| `/sagainstances` or `/sagadungeons` | Open SagaLog on Trials |
| `/sagalegacy` | Open SagaLog on Legacy |

## The Rune Grammar

Write a single task in the Task field, or inscribe many tasks in the multiline import field below the ledger. Separate batch tasks with new lines or semicolons (`;`). Add one or more `#tags` to any task to make it filterable.

```text
Clean bank tabs
Level 35; Mining 225; Finish HoT
Reach 300 First Aid #profession
Clear Barrow Deeps
20x Linen Cloth #farm #first-aid
Revered with Argent Dawn
Complete Novice Spelunker
quest:33:Wolves Across the Border
item:2589:20:Farm 20x Linen Cloth #farm #cloth
boss:4543:Kill Bloodmage Thalnos
prof:Engineering:150:Engineering 150
rep:72:Exalted:Exalted with Stormwind
ach:62031:Novice Spelunker
```

### Elder Runes: Explicit Formats

| Rune | Form | Meaning |
| :--- | :--- | :--- |
| Quest | `quest:<ID>:<Text>` | Track a quest by ID |
| Item | `item:<ID>:<Count>:<Text>` | Track an item count by ID |
| Boss | `boss:<NpcID>:<Text>` | Track a dungeon or raid boss |
| Profession | `prof:<Name>:<Skill>:<Text>` | Track a profession rank |
| Reputation | `rep:<FactionID>:<Standing>:<Text>` | Track a faction standing |
| Achievement | `ach:<ID>:<Text>` | Track a Legacy Achievement |

## Names of the Realms

### WoW: Forever Raids

- `bd` / `barrow` — The Barrow Deeps
- `hs` / `hyjal` — Hyjal Summit

### WoW: Forever Dungeons

- `hot` / `thanes` — Hall of Thanes
- `rol` / `lordaeron` — Ruins of Lordaeron
- `esw` / `excavation` — Excavation Site: Wetlands
- `dal` / `dalaran` — City of Dalaran
- `tdc` / `drowned` — The Drowned City
- `ks` / `kroldok` — Krol'dok Stronghold
- `alcaz` — Alcaz Prison
- `bmh` / `blackmaw` — Blackmaw Hold
- `tst` / `shapers` — The Shaper's Terrace

### Classic Dungeons

`rfc`, `wc`, `dm` / `vc`, `sfk`, `bfd`, `stocks`, `gnomer`, `rfk`, `sm:g`, `sm:lib`, `sm:arm`, `sm:cath`, `rfd`, `ulda`, `zf`, `mara`, `st`, `brd`, `lbrs`, `ubrs`, `scholo`, `strat:live`, `strat:ud`, `dm:e`, `dm:w`, `dm:n`

### Classic Raids

`mc`, `ony`, `bwl`, `zg`, `aq20`, `aq40`, `naxx`

## The Longhouse

```text
SagaLog/
├── .github/                  # Contribution templates and release workflow
├── Assets/                   # Documentation media and HUD icon atlas
├── Core/                     # Database, event dispatch, integration, and sync compatibility files
├── Modules/
│   ├── Tasks/                # Task parsing and instance catalog
│   └── Buffs/                # Buff reminders and profession cooldown tracking
├── UI/                       # Windows, HUD, options, minimap, theme, and notifications
├── Locales/                  # English base and German translations
├── tests/                    # Standalone Lua regression specs
├── SagaLog.toc               # Addon manifest and SavedVariables
├── SagaLog.tga               # Addon and minimap icon
├── README.md
├── CHANGELOG.md
├── CONTRIBUTING.md
└── LICENSE
```

The TOC is the authoritative load order: English and German locales; `Core/Database.lua` and
`Core/RHToolsCoreIntegration.lua`; `Core/SyncInbox.lua` and `Core/Sync.lua`;
`Modules/Tasks/Parser.lua`; `Modules/Buffs/BuffWatcher.lua` and
`Modules/Buffs/ProfessionCooldowns.lua`; `Core/Events.lua`; then the UI files in the exact order
listed in the TOC. In particular, the database supplies namespace helpers, the inbox precedes the
sync importer, and the parser and reminder modules precede event handling.

The sync files remain in `Core/` for compatibility: the existing RHWoWSync/SyncTool checks for
both `Core\SyncInbox.lua` and `Core\Sync.lua` in the TOC and writes the inbox at the former path.
Moving either file requires a coordinated SyncTool update to its TOC validation, inbox discovery,
documentation, and tests; no external repository was changed here.

For development guidelines and the test command, see [CONTRIBUTING.md](CONTRIBUTING.md).

## Language of the Skalds

SagaLog provides full UI localization for:

- `enUS` — English
- `deDE` — German

Choose **Language** in SagaLog's settings or Blizzard's **Options → AddOns → SagaLog**.
The default follows the game client, falling back to English for other locales; English and German can also be selected independently. The choice is account-wide and takes effect after `/reload`. Existing task text and game-provided names are not translated. When entering item, profession, or faction names, use the game client's language even if the addon's language differs; some built-in examples reflect the addon language instead.

Boss tracking remains language-independent through NPC IDs.

## Send Word to the Skalds

Found a broken rune or have an idea for the next chapter? First, [search existing issues](../../issues) to see if someone has already raised it. Then open the appropriate form:

- **[Report a bug](../../issues/new?template=bug_report.yml):** Include your SagaLog version, client language, steps to reproduce, what you expected, and any relevant task text or Lua error.
- **[Request a feature](../../issues/new?template=feature_request.yml):** Describe your idea and how it should work. For a missing dungeon or raid shorthand, include its name and NPC ID if known.

Complete the form and select **Submit new issue**. You will need a GitHub account.

## The Mark of the Ravens

SagaLog is released under the MIT License. See [LICENSE](LICENSE) for the full terms.
