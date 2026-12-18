local _, ns                          = ...
local L                              = {}
ns.L                                 = L

-- General & Buttons
L["SYNC_WRONG_ACCOUNT"]              = "Sync inbox belongs to another account or connection; nothing imported."
L["SYNC_IMPORT_CHANGED"]             = "Sync import stopped: local tasks changed or the inbox is invalid. The companion must reconcile again."
L["SYNC_IMPORTED"]                   = "Web changes imported. Use /reload again or log out to persist the confirmation."
L["SYNC_ENABLED"]                    = "Sync enabled for this connection. Use /reload to save your choice."
L["SYNC_DISABLED"]                   = "Sync disabled. Use /reload to save your choice."
L["SYNC_CONNECTION_LOCKED"]          = "This SavedVariables database is bound to another sync connection. Restore the matching companion configuration."
L["SYNC_HELP"]                       = "Usage: /sagalogsync <connection GUID> to enable, or /sagalogsync off to disable."
L["SEARCH_LABEL"]                    = "Search:"
L["DEED_LABEL"]                      = "Task:"
L["LEGACY_BTN"]                      = "Legacy"
L["HISTORY_BTN"]                     = "Annals"
L["CHARACTER_BTN"]                   = "Warrior v"
L["CHARACTER_LEGACY"]                = "previous data"
L["ADD_BTN"]                         = "Inscribe"
L["IMPORT_BTN"]                      = "Import"
L["EXPORT_ALL_BTN"]                  = "Export Scroll"
L["ARCHIVE_BTN"]                     = "Archive Deeds"
L["CLEAR_HIST_BTN"]                  = "Clear Annals"

-- Options Window
L["LANGUAGE_LABEL"]                  = "Language"
L["LANGUAGE_AUTO"]                   = "Game client"
L["LANGUAGE_ENGLISH"]                = "English"
L["LANGUAGE_GERMAN"]                 = "Deutsch"
L["LANGUAGE_RELOAD"]                 = "Language saved. Reload the UI with /reload to apply it."
L["LANGUAGE_CLIENT_HINT"]            = "Use your game client's language for item, profession, and faction names in tasks."
L["DEBUG_LOGGING"]                   = "Debug logging"
L["COMPLETION_TOAST"]                = "Herald's banner (completion toast)"
L["COMPLETION_SOUND"]                = "Herald's call (completion sound)"
L["BUFF_OPTIONS_TITLE"]              = "Supplies for the Journey"
L["BUFF_ENABLE"]                     = "Camp reminders: Well Fed and Sleeping Bag"
L["BUFF_INTERVAL"]                   = "Check interval (seconds, minimum 1)"
L["BUFF_THRESHOLD"]                  = "Remind before expiry (seconds)"
L["BUFF_FOOD"]                       = "Feast provisions (Well Fed food)"
L["BUFF_ANY_FOOD"]                   = "Any eligible food"
L["BUFF_INVALID_INTERVAL"]           = "|cffffaa00[SagaLog]|r Enter a check interval of at least 1 second."
L["BUFF_INVALID_THRESHOLD"]          = "|cffffaa00[SagaLog]|r Enter a non-negative expiry threshold."
L["BUFF_WEAPON_ENABLE"]              = "Battle readiness: temporary weapon buffs"
L["BUFF_MAIN_HAND"]                  = "Main hand"
L["BUFF_OFF_HAND"]                   = "Off hand"
L["BUFF_WEAPON_ANY"]                 = "Any available weapon buff"
L["BUFF_WEAPON_NONE"]                = "No weapon buffs available"
L["BUFF_CONSUMABLES"]                = "Battle supplies (flasks, elixirs, scrolls)"
L["BUFF_CONSUMABLE_SELECTED"]        = "%d supplies chosen"
L["BUFF_CONSUMABLE_MISSING"]         = "%s (not in bags)"
L["BUFF_CONSUMABLE_NONE"]            = "No flasks, elixirs or scrolls in bags"
L["WARLOCK_PET_OPTIONS"]             = "Demonic companions"
L["WARLOCK_PET_SOLO"]                = "Solo"
L["WARLOCK_PET_GROUP"]               = "Group outside instances"
L["WARLOCK_PET_DUNGEON"]             = "Dungeon"
L["WARLOCK_PET_RAID"]                = "Raid"
L["WARLOCK_PET_NONE"]                = "No reminder"
L["WARLOCK_PET_UNLEARNED"]           = "%s (not learned)"
L["OPTIONS_UNAVAILABLE"]             =
"|cffffaa00[SagaLog]|r Addon options are unavailable; use the main window to change notifications."
L["HIDE_MINIMAP_BUTTON"]             = "Hide the minimap button"

-- Buff Reminder Tasks & Messages
L["PROFESSION_COOLDOWN_TASK"]        = "Crafting ready: %s"
L["PROFESSION_COOLDOWN_UNAVAILABLE"] =
"|cffffaa00[SagaLog]|r Profession cooldown tracking is unavailable: the client does not provide the required profession APIs."
L["PROFESSION_COOLDOWN_UNKNOWN"]     =
"|cffffaa00[SagaLog]|r Could not read the cooldown for %s. Open its profession window to retry."
L["PET_HAPPINESS_TASK"]              = "Feed your hunting companion"
L["PET_REVIVE_TASK"]                 = "Revive your fallen companion"
L["PET_CALL_TASK"]                   = "Call your hunting companion"
L["WARLOCK_PET_TASK"]                = "Summon your demonic ally: %s"
L["PET_ACTION_TIP"]                  = "Left-click: Cast the indicated pet spell (out of combat)\nRight-click: Remove reminder"
L["PET_HAPPINESS_TIP"]               =
"Left-click: Open bags and activate Feed Pet (out of combat), then select food\nRight-click: Remove reminder"
L["PET_HAPPINESS_ALT"]               = "|cffffaa00[SagaLog]|r Pet actions are only available for your logged-in character."
L["PET_HAPPINESS_COMBAT"]            = "|cffffaa00[SagaLog]|r Leave the fray before tending your companion through SagaLog."
L["PET_HAPPINESS_UNAVAILABLE"]       =
"|cffffaa00[SagaLog]|r The pet spell must be learned and match your pet's current state."
L["BUFF_WELL_FED"]                   = "Share the feast: Well Fed"
L["BUFF_WELL_FED_FOOD"]              = "Share the feast: Well Fed (%s)"
L["BUFF_SLEEPING_BAG"]               = "Rest by the campfire: Sleeping Bag"
L["BUFF_WEAPON_TASK"]                = "%s: %s"
L["BUFF_CONSUMABLE_APPLY_TIP"]       = "Left-click: Use on yourself (out of combat)\nRight-click: Remove reminder"
L["BUFF_CONSUMABLE_ALT"]             = "|cffffaa00[SagaLog]|r Consumables can only be used on your logged-in character."
L["BUFF_CONSUMABLE_COMBAT"]          = "|cffffaa00[SagaLog]|r Leave combat before using a consumable from SagaLog."
L["BUFF_CONSUMABLE_UNAVAILABLE"]     = "|cffffaa00[SagaLog]|r Your supplies run dry: this consumable is not in your bags."
L["BUFF_WEAPON_APPLY_TIP"]           = "Left-click: Apply to this weapon (out of combat)\nRight-click: Remove reminder"
L["BUFF_WEAPON_ALT"]                 = "|cffffaa00[SagaLog]|r Weapon buffs can only be applied to your logged-in character."
L["BUFF_WEAPON_COMBAT"]              = "|cffffaa00[SagaLog]|r Leave combat before applying a weapon buff from SagaLog."
L["BUFF_WEAPON_UNAVAILABLE"]         =
"|cffffaa00[SagaLog]|r No available source for this weapon reminder. Check your bags and weapon-buff settings."

-- Main Window
L["TAB_SAGA"]                        = "The Saga"
L["TAB_ANNALS"]                      = "Annals of Deeds"
L["TAB_TRIALS"]                      = "Trials of the North"
L["TAB_LEGACY"]                      = "Legacy of Heroes"
L["TAB_SETTINGS"]                    = "The Skald's Settings"
L["MINIMIZE_TIP"]                    = "Minimize to the task HUD"
L["EXPAND_TIP"]                      = "Return to the main ledger"
L["TAG_FILTER_ALL"]                  = "All tags"
L["TAG_FILTER_TITLE"]                = "Filter by tag"
L["TASK_DRAG_TIP"]                   = "Drag to move this deed on your scroll"
L["TASK_PINNED_TIP"]                 = "Journey reminder pinned above your deeds"
L["STATUS_DEFAULT"]                  = "|cff888888Click: mark | Right-click: remove | >: send|r"
L["STATUS_VIEWING_ALT"]              = "|cffffaa00SagaLog - Clan Chronicle: %s|r"
L["IMPORT_LABEL"]                    = "Rune Import / Export (Ctrl+C to copy, Ctrl+V to paste):"
L["SWITCH_CHAR_TITLE"]               = "Choose the Warrior"
L["COPY_TASK_TITLE"]                 = "Send Rune To..."
L["NO_ALTS"]                         = "(Enter your alts once to summon them)"
L["COPY_AS_TEXT"]                    = "|cff00ccffCopy Rune as Text|r"
L["YOU_TAG"]                         = " |cff00ff00(You)|r"

-- Help Tooltip
L["HELP_TITLE"]                      = "SagaLog - Elder Runes"
L["HELP_1"]                          = "1. Quests (by ID): quest:33:Quest Name"
L["HELP_2"]                          = "2. Items (by ID): item:2589:20:20x Linen Cloth"
L["HELP_3"]                          = "3. Professions: prof:Mining:225:Mining 225"
L["HELP_4"]                          = "4. Reputation: rep:72:Exalted:Exalted Stormwind"
L["HELP_5"]                          = "5. Bosses (by ID): boss:4543:Kill Bloodmage Thalnos"
L["HELP_6"]                          = "6. Legacy (by ID): ach:62031:Novice Spelunker"
L["HELP_SMART_HEADER"]               = "Sage Words (Rune-Detected):"
L["HELP_SMART_1"]                    = "   'Level 35', 'Mining 225', 'Revered with Argent Dawn'"
L["HELP_SMART_2"]                    = "   'Finish SM:G', 'Clear HoT', '20x Linen Cloth'"

-- Chat Help (/sagalog ?)
L["CHAT_HELP_HEADER"]                = "|cff00ff00=== SagaLog - The Skald's Guide ===|r"
L["CHAT_HELP_CMD_1"]                 = "  |cffffd100/sagalog|r or |cffffd100/todo|r - Open or close the main ledger"
L["CHAT_HELP_CMD_2"]                 = "  |cffffd100/sagahistory|r - Open or close the Hall of Deeds"
L["CHAT_HELP_CMD_3"]                 = "  |cffffd100/sagainstances|r - Open or close the dungeon and raid codex"
L["CHAT_HELP_CMD_4"]                 = "  |cffffd100/sagalegacy|r - Open or close the Legacy catalog"
L["CHAT_HELP_CMD_5"]                 = "  |cffffd100/sagalog ?|r - Reveal this skald's guide"
L["CHAT_HELP_SYNTAX"]                =
"|cff00ccffSage Words:|r 'Level 35', 'Mining 225', 'Finish SM:G', '20x Linen Cloth', 'Revered with Argent Dawn'"
L["CHAT_HELP_IMPORT"]                =
"|cff00ccffRune Roll (newline or ';'):|r quest:ID:Text, item:ID:Count:Text, boss:NpcID:Text, prof:Name:Rank:Text, rep:ID:Standing:Text, ach:ID:Text"

-- History Window
L["HIST_TITLE"]                      = "SagaLog Hall of Deeds"
L["HIST_SELECT_TITLE"]               = "Choose a Warrior's Annals"
L["HIST_SUBTITLE"]                   = "[+]: Copy to Your Active Ledger | L-Click: Restore | R-Click: Banish"
L["HIST_COPY_TIP"]                   = "Copy to your current warrior's active SagaLog"

-- Legacy Window
L["LEGACY_TITLE"]                    = "Legacy Challenges"
L["LEGACY_SUBTITLE"]                 = "Choose a challenge to inscribe it for the viewed warrior"

-- Instance Window
L["INSTANCES_BTN"]                   = "Trials"
L["INST_TITLE"]                      = "Dungeons & Raids"
L["INST_SUBTITLE"]                   = "Choose a trial to inscribe it in your saga"
L["INST_CAT_FW_RAID"]                = "--- WoW: Forever Raids ---"
L["INST_CAT_FW_DUNG"]                = "--- WoW: Forever Dungeons ---"
L["INST_CAT_CL_DUNG"]                = "--- Classic Dungeons ---"
L["INST_CAT_CL_RAID"]                = "--- Classic Raids ---"

-- Minimap Tooltip
L["MM_LEFT"]                         = "Left-Click: Toggle the SagaLog window"
L["MM_RIGHT"]                        = "Right-Click: Open SagaLog settings"
L["MM_MIDDLE"]                       = "Middle-Click: Open SagaLog settings"
L["MM_DRAG"]                         = "Drag: Move the Minimap Raven"
L["HUD_PIN"]                         = "Pin HUD at this position"
L["HUD_UNPIN"]                       = "Unpin HUD to move it"
L["HUD_CLOSE"]                       = "Close the task HUD"
L["HUD_OPEN_OPTIONS"]                = "Open SagaLog settings"
L["HUD_ADD_TASK"]                    = "Add a task to the ledger"
L["HUD_RESIZE"]                      = "Drag to resize the HUD"
L["MAINFRAME_RESIZE"]                = "Drag to resize the ledger"

-- Completion Toast
L["TOAST_TITLE"]                     = "A Deed for the Sagas!"
L["TOAST_ALL_DONE"]                  = "All deeds complete — your saga is told!"

-- Chat Messages
L["MSG_COPIED"]                      = "|cff00ff00[SagaLog]|r Inscribed '%s' for |cffffd100%s|r"
L["MSG_DUPLICATE"]                   = "|cffffaa00[SagaLog]|r Warning: '%s' is already on %s's active list. Added anyway."
L["MSG_INCOMING"]                    = "|cff00ff00[SagaLog]|r The ravens bear |cffffd100%d|r new task(s) from your clan:"
L["MSG_FROM_FORMAT"]                 = "'%s' (from %s)"

ns.Locales                           = { enUS = {} }
for key, value in pairs(L) do ns.Locales.enUS[key] = value end
setmetatable(L, { __index = function(_, key) return key end })
