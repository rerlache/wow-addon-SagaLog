local _, ns = ...
local L = {}
ns.L = L

-- General & Buttons
L["LEGACY_BTN"]         = "Legacy"
L["HISTORY_BTN"]        = "History"
L["CHARACTER_BTN"]      = "Character v"
L["ADD_BTN"]            = "Add"
L["IMPORT_BTN"]         = "Import"
L["EXPORT_ALL_BTN"]     = "Export All"
L["ARCHIVE_BTN"]        = "Archive Done"
L["CLEAR_HIST_BTN"]     = "Clear Selected History"

-- Main Frame
L["STATUS_DEFAULT"]     = "|cff888888SagaLog | L-Click: Toggle | R-Click: Delete | [>]: Send|r"
L["STATUS_VIEWING_ALT"] = "|cffffaa00SagaLog - Viewing Alt: %s|r"
L["IMPORT_LABEL"]       = "Import / Export (Ctrl+C to copy, Ctrl+V to paste):"
L["SWITCH_CHAR_TITLE"]  = "Switch Viewed Character"
L["COPY_TASK_TITLE"]    = "Copy Task To..."
L["NO_ALTS"]            = "(Log into alts once to list)"
L["COPY_AS_TEXT"]       = "|cff00ccffCopy as Text|r"
L["YOU_TAG"]            = " |cff00ff00(You)|r"

-- Help Tooltip
L["HELP_TITLE"]         = "SagaLog - Supported Formats"
L["HELP_1"]             = "1. Quests (by ID): quest:33:Quest Name"
L["HELP_2"]             = "2. Items (by ID): item:2589:20:20x Linen Cloth"
L["HELP_3"]             = "3. Professions: prof:Mining:225:Mining 225"
L["HELP_4"]             = "4. Reputation: rep:72:Exalted:Exalted Stormwind"
L["HELP_5"]             = "5. Bosses (by ID): boss:4543:Kill Bloodmage Thalnos"
L["HELP_6"]             = "6. Legacy (by ID): ach:62031:Novice Spelunker"
L["HELP_SMART_HEADER"]  = "Smart Keywords (Auto-Detected):"
L["HELP_SMART_1"]       = "   'Level 35', 'Mining 225', 'Revered with Argent Dawn'"
L["HELP_SMART_2"]       = "   'Finish SM:G', 'Clear HoT', '20x Linen Cloth'"

-- Chat Help (/sagalog ?)
L["CHAT_HELP_HEADER"]   = "|cff00ff00=== SagaLog Help ===|r"
L["CHAT_HELP_CMD_1"]    = "  |cffffd100/sagalog|r or |cffffd100/todo|r - Toggle main window"
L["CHAT_HELP_CMD_2"]    = "  |cffffd100/sagahistory|r - Toggle completed history"
L["CHAT_HELP_CMD_3"]    = "  |cffffd100/sagainstances|r - Toggle Dungeons & Raids list"
L["CHAT_HELP_CMD_4"]    = "  |cffffd100/sagalegacy|r - Toggle Legacy Challenges list"
L["CHAT_HELP_CMD_5"]    = "  |cffffd100/sagalog ?|r - Show this help message"
L["CHAT_HELP_SYNTAX"]   = "|cff00ccffSmart Keywords:|r 'Level 35', 'Mining 225', 'Finish SM:G', '20x Linen Cloth', 'Revered with Argent Dawn'"
L["CHAT_HELP_IMPORT"]   = "|cff00ccffBatch Import (Newline or ';'):|r quest:ID:Text, item:ID:Count:Text, boss:NpcID:Text, prof:Name:Rank:Text, rep:ID:Standing:Text, ach:ID:Text"

-- History Frame
L["HIST_TITLE"]         = "SagaLog History"
L["HIST_SELECT_TITLE"]  = "Select Character History"
L["HIST_SUBTITLE"]      = "[+]: Copy to Your Active List | L-Click: Restore | R-Click: Delete"
L["HIST_COPY_TIP"]      = "Copy to your current character's active SagaLog"

-- Legacy Frame
L["LEGACY_TITLE"]       = "Legacy Challenges"
L["LEGACY_SUBTITLE"]    = "Click any challenge to add it to the viewed character"

--Instance Frame
L["INSTANCES_BTN"]      = "Dungeons"
L["INST_TITLE"]         = "Dungeons & Raids"
L["INST_SUBTITLE"]      = "Click any dungeon or raid to add it to your list"
L["INST_CAT_FW_RAID"]   = "--- WoW: Forever Raids ---"
L["INST_CAT_FW_DUNG"]   = "--- WoW: Forever Dungeons ---"
L["INST_CAT_CL_DUNG"]   = "--- Classic Dungeons ---"
L["INST_CAT_CL_RAID"]   = "--- Classic Raids ---"

-- Minimap Tooltip
L["MM_LEFT"]            = "Left-Click: Toggle SagaLog"
L["MM_RIGHT"]           = "Right-Click: Toggle History"
L["MM_DRAG"]            = "Drag: Move Minimap Button"

-- Chat Messages
L["MSG_COPIED"]         = "|cff00ff00[SagaLog]|r Copied '%s' to |cffffd100%s|r"
L["MSG_INCOMING"]       = "|cff00ff00[SagaLog]|r You have |cffffd100%d|r new task(s) from your other characters:"
L["MSG_FROM_FORMAT"]    = "'%s' (from %s)"

setmetatable(L, { __index = function(_, key) return key end })
