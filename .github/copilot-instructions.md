# World of Warcraft Addon Development Instructions

## 1. Target Client & API Environment

- **Target Client:** World of Warcraft: Forever (`## Interface: 16001` / Patch 1.60.1).
- **Engine & API:** Forever runs on the modern Retail 12.0+ (Midnight) engine, **NOT** Classic Era.
  - Use modern `C_*` namespaces (`C_Spell`, `C_Container`, `C_AddOns`, `C_Timer`, `C_Item`, `C_Map`) and modern `(self, event, ...)` handler signatures.
  - Never use removed legacy Classic globals (`GetSpellInfo`, `GetContainerItemInfo`, `GetAddOnMetadata`, `InterfaceOptions_AddCategory`) or removed `COMBAT_LOG_EVENT_UNFILTERED` payloads.
  - Respect Midnight Secret Value restrictions: never perform arithmetic, string formatting, or comparisons on potentially secret values without `issecretvalue()` checks.
  - Do not reference Retail-only systems absent in Forever (Warbanks, Mythic+, Dragonriding, or Retail-only continents/currencies).

## 2. Addon Folder Architecture & Load Order

Maintain strict separation of concerns across these directories:

```text
<AddonName>/
├── <AddonName>.toc        # Metadata, SavedVariables, and strict file load order
├── Libs/                  # Third-party libraries (LibStub, CallbackHandler, etc.) - READ ONLY
├── Media/                 # Custom textures (.tga/.blp), icons, and fonts (.ttf)
├── Locales/               # Localization key-value tables only (no logic or frames)
│   ├── enUS.lua           # Base English locale with __index fallback (loads first)
│   └── deDE.lua           # Additional translations
├── Core/                  # Data, SavedVariables, events, business logic, slash commands
│   ├── Constants.lua      # Static IDs, enums, color palettes, and default config values
│   ├── Utils.lua          # Pure helper functions (table/string/time helpers)
│   ├── Init.lua           # Addon namespace setup, internal callbacks, and SavedVariables init
│   ├── Database.lua       # Data persistence, schema migrations, queries, and mutations
│   └── Events.lua         # Blizzard event registration, throttling, and dispatch
└── UI/                    # Frames, templates, widgets, settings panel, and visual updates
    ├── Widgets.lua        # Reusable UI components, custom buttons, rows, and tooltips
    ├── Settings.lua       # Blizzard Settings API (Settings.RegisterVerticalLayoutCategory)
    └── MainFrame.lua      # Primary window creation, layout, and callback listeners
```

### Architectural Rules

- **Decoupled `Core/` <-> `UI/` Communication:**
  - `Core/` must **never** call `ns.UI` directly or create frames/font strings.
  - `UI/` must **never** mutate `SavedVariables` directly or register raw Blizzard game events.
  - `Core/` broadcasts state changes via internal callbacks (`ns:FireCallback("EVENT_NAME", payload)`); `UI/` subscribes via `ns:RegisterCallback("EVENT_NAME", handler)`.
- **Dynamic Asset Paths:**
  - Never hardcode `"Interface\\AddOns\\AddonName\\..."`; always build paths dynamically with `("Interface\\AddOns\\%s\\Media\\..."):format(addonName)`.
- **Localization:**
  - Never hardcode user-facing strings in `Core/` or `UI/`; always reference `ns.L["KEY_NAME"]`.
- **Third-Party `Libs/`:**
  - Never modify files inside `Libs/`.

## 3. `.toc` Synchronization Rules

Whenever creating, renaming, or deleting any `.lua` or `.xml` file, immediately update `<AddonName>.toc` in this exact load order:

1. `Libs\` embeds (if present)
2. `Locales\enUS.lua`, followed by remaining `Locales\` files
3. `Core\Constants.lua` -> `Core\Utils.lua` -> `Core\Init.lua` -> remaining `Core\` files
4. `UI\Widgets.lua` -> `UI\Settings.lua` -> `UI\MainFrame.lua` -> remaining `UI\` files

## 4. Lua 5.1 Hygiene, Migrations & Taint Prevention

- Share state across files exclusively via `local addonName, ns = ...`.
- Scope all variables and functions with `local`; never pollute `_G` except declared `SavedVariables` and `SLASH_*` globals.
- Always include a `schemaVersion` in `SavedVariables` defaults so future updates migrate existing user data safely instead of wiping it.
- Check `InCombatLockdown()` before modifying protected frames or secure attributes.

## 5. Performance, Data Lifecycle & Developer Standards

- **SavedVariables Timing:**
  - Never read or write `SavedVariables` at file load time; initialize and run `schemaVersion` migrations inside the `ADDON_LOADED` handler when `arg1 == addonName`.
  - Enforce retention caps/pruning on historical logs so `SavedVariables` stay lightweight across `/reload`.
  - Never pass user-supplied import strings to `loadstring()`.
- **UI & Performance:**
  - Build frames in **pure Lua** unless XML is explicitly requested.
  - **Lazy-load heavy UI:** Defer creating `MainFrame` and child widgets until first shown (`Show()` / slash command), never during `PLAYER_LOGIN`.
  - Use Blizzard's modern `ScrollBox` API (`CreateScrollBoxListLinearView` + `ScrollUtil`) for scrollable lists instead of legacy `FauxScrollFrame`.
  - Avoid allocating tables (`{}`) or anonymous closures inside `OnUpdate` or high-frequency events; reuse tables via `wipe()`.
- **Debugging & Slash Commands:**
  - Never leave raw `print()` calls in code; use `ns:Debug(...)` gated by `db.debug` and prefix user messages with `|cff00ccff[<AddonName>]|r`.
  - Register slash commands cleanly via `SLASH_<ADDONNAME>1` and route subcommands (`toggle`, `config`, `reset`, `debug`) through a single handler in `Core/`.
