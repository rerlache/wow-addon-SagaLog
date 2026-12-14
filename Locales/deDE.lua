if GetLocale() ~= "deDE" then return end
local _, ns = ...
local L = ns.L

-- General & Buttons
L["LEGACY_BTN"]         = "Legacy"
L["HISTORY_BTN"]        = "Verlauf"
L["CHARACTER_BTN"]      = "Charakter v"
L["ADD_BTN"]            = "Hinzufügen"
L["IMPORT_BTN"]         = "Importieren"
L["EXPORT_ALL_BTN"]     = "Exportieren"
L["ARCHIVE_BTN"]        = "Archivieren"
L["CLEAR_HIST_BTN"]     = "Verlauf leeren"

-- Main Window
L["STATUS_DEFAULT"]     = "|cff888888SagaLog | L-Klick: Abhaken | R-Klick: Löschen | [>]: Senden|r"
L["STATUS_VIEWING_ALT"] = "|cffffaa00SagaLog - Twink-Ansicht: %s|r"
L["IMPORT_LABEL"]       = "Import / Export (Strg+C Kopieren, Strg+V Einfügen):"
L["SWITCH_CHAR_TITLE"]  = "Charakter-Ansicht wechseln"
L["COPY_TASK_TITLE"]    = "Aufgabe kopieren nach..."
L["NO_ALTS"]            = "(Einmal auf Twinks einloggen)"
L["COPY_AS_TEXT"]       = "|cff00ccffAls Text kopieren|r"
L["YOU_TAG"]            = " |cff00ff00(Du)|r"

-- Help Tooltip
L["HELP_TITLE"]         = "SagaLog - Unterstützte Formate"
L["HELP_1"]             = "1. Quests (ID): quest:33:Questname"
L["HELP_2"]             = "2. Items (ID): item:2589:20:20x Leinenstoff"
L["HELP_3"]             = "3. Berufe: prof:Bergbau:225:Bergbau 225"
L["HELP_4"]             = "4. Ruf: rep:72:Ehrfürchtig:Sturmwind Ehrfürchtig"
L["HELP_5"]             = "5. Bosse (ID): boss:4543:Blutmagier Thalnos"
L["HELP_6"]             = "6. Legacy (ID): ach:62031:Novice Spelunker"
L["HELP_SMART_HEADER"]  = "Smart-Keywords (Automatische Erkennung):"
L["HELP_SMART_1"]       = "   'Level 35', 'Bergbau 225', 'Argentumdämmerung Respektvoll'"
L["HELP_SMART_2"]       = "   'SM:G abschließen', 'Clear HoT', '20x Leinenstoff'"

-- Chat Help (/sagalog ?)
L["CHAT_HELP_HEADER"]   = "|cff00ff00=== SagaLog Hilfe ===|r"
L["CHAT_HELP_CMD_1"]    = "  |cffffd100/sagalog|r oder |cffffd100/todo|r - Hauptfenster öffnen/schließen"
L["CHAT_HELP_CMD_2"]    = "  |cffffd100/sagahistory|r - Verlauf öffnen/schließen"
L["CHAT_HELP_CMD_3"]    = "  |cffffd100/sagainstances|r - Dungeons & Raids öffnen/schließen"
L["CHAT_HELP_CMD_4"]    = "  |cffffd100/sagalegacy|r - Legacy-Herausforderungen öffnen/schließen"
L["CHAT_HELP_CMD_5"]    = "  |cffffd100/sagalog ?|r - Diese Hilfe im Chat anzeigen"
L["CHAT_HELP_SYNTAX"]   = "|cff00ccffSmart-Keywords:|r 'Level 35', 'Bergbau 225', 'SM:G abschließen', '20x Leinenstoff', 'Argentumdämmerung Respektvoll'"
L["CHAT_HELP_IMPORT"]   = "|cff00ccffMassen-Import (Zeilenumbruch oder ';'):|r quest:ID:Text, item:ID:Anzahl:Text, boss:NpcID:Text, prof:Name:Wert:Text, rep:ID:Stufe:Text, ach:ID:Text"

-- History Window
L["HIST_TITLE"]         = "SagaLog Verlauf"
L["HIST_SELECT_TITLE"]  = "Charakter-Verlauf wählen"
L["HIST_SUBTITLE"]      = "[+]: Auf aktuellen Char kopieren | L-Klick: Reaktivieren | R-Klick: Löschen"
L["HIST_COPY_TIP"]      = "In die aktive Liste deines aktuellen Charakters kopieren"

-- Legacy Window
L["LEGACY_TITLE"]       = "Legacy-Herausforderungen"
L["LEGACY_SUBTITLE"]    = "Klicke eine Herausforderung an, um sie hinzuzufügen"

-- Instance Window
L["INSTANCES_BTN"]      = "Instanzen"
L["INST_TITLE"]         = "Dungeons & Raids"
L["INST_SUBTITLE"]      = "Klicke eine Instanz an, um sie deiner Liste hinzuzufügen"
L["INST_CAT_FW_RAID"]   = "--- WoW: Forever Raids ---"
L["INST_CAT_FW_DUNG"]   = "--- WoW: Forever Dungeons ---"
L["INST_CAT_CL_DUNG"]   = "--- Classic Dungeons ---"
L["INST_CAT_CL_RAID"]   = "--- Classic Raids ---"

-- Minimap Tooltip
L["MM_LEFT"]            = "Linksklick: SagaLog öffnen/schließen"
L["MM_RIGHT"]           = "Rechtsklick: Verlauf öffnen/schließen"
L["MM_DRAG"]            = "Ziehen: Minimap-Button verschieben"

-- Chat Messages
L["MSG_COPIED"]         = "|cff00ff00[SagaLog]|r '%s' nach |cffffd100%s|r kopiert"
L["MSG_INCOMING"]       = "|cff00ff00[SagaLog]|r Du hast |cffffd100%d|r neue Aufgabe(n) von anderen Charakteren:"
L["MSG_FROM_FORMAT"]    = "'%s' (von %s)"
