local _, ns                          = ...
local L                              = {}

-- General & Buttons
L["SYNC_WRONG_ACCOUNT"]              = "Sync-Import gehoert zu einem anderen Account oder einer anderen Verbindung; nichts importiert."
L["SYNC_IMPORT_CHANGED"]             = "Sync-Import gestoppt: Lokale Aufgaben wurden geaendert oder die Importdatei ist ungueltig. Das Tool muss erneut abgleichen."
L["SYNC_IMPORTED"]                   = "Webaenderungen importiert. Mit einem weiteren /reload oder Logout die Bestaetigung speichern."
L["SYNC_ENABLED"]                    = "Sync fuer diese Verbindung aktiviert. Mit /reload die Auswahl speichern."
L["SYNC_DISABLED"]                   = "Sync deaktiviert. Mit /reload die Auswahl speichern."
L["SYNC_CONNECTION_LOCKED"]          = "Diese Datenbank ist an eine andere Sync-Verbindung gebunden. Die passende Tool-Konfiguration wiederherstellen."
L["SYNC_HELP"]                       = "Aufruf: /sagalogsync <Verbindungs-GUID> zum Aktivieren oder /sagalogsync off zum Deaktivieren."
L["SEARCH_LABEL"]                    = "Suche:"
L["DEED_LABEL"]                      = "Aufgabe:"
L["LEGACY_BTN"]                      = "Legacy"
L["HISTORY_BTN"]                     = "Annalen"
L["CHARACTER_BTN"]                   = "Krieger v"
L["CHARACTER_LEGACY"]                = "Altbestand"
L["ADD_BTN"]                         = "Einritzen"
L["IMPORT_BTN"]                      = "Importieren"
L["EXPORT_ALL_BTN"]                  = "Schriftrolle"
L["ARCHIVE_BTN"]                     = "Taten archivieren"
L["CLEAR_HIST_BTN"]                  = "Annalen leeren"

-- Options Window
L["LANGUAGE_LABEL"]                  = "Sprache"
L["LANGUAGE_AUTO"]                   = "Spielclient"
L["LANGUAGE_ENGLISH"]                = "English"
L["LANGUAGE_GERMAN"]                 = "Deutsch"
L["LANGUAGE_RELOAD"]                 = "Sprache gespeichert. Mit /reload die Oberfläche neu laden, um sie anzuwenden."
L["LANGUAGE_CLIENT_HINT"]            = "Verwende in Aufgaben die Sprache des Spielclients für Gegenstände, Berufe und Fraktionen."
L["DEBUG_LOGGING"]                   = "Debug-Protokollierung"
L["COMPLETION_TOAST"]                = "Banner des Herolds (Abschlussmeldung)"
L["COMPLETION_SOUND"]                = "Ruf des Herolds (Abschlusston)"
L["BUFF_OPTIONS_TITLE"]              = "Vorräte für die Reise"
L["BUFF_ENABLE"]                     = "Lager-Erinnerungen: Satt und Schlafsack"
L["BUFF_INTERVAL"]                   = "Prüfintervall (Sekunden, mindestens 1)"
L["BUFF_THRESHOLD"]                  = "Vor Ablauf erinnern (Sekunden)"
L["BUFF_FOOD"]                       = "Proviant fürs Festmahl (Satt)"
L["BUFF_ANY_FOOD"]                   = "Beliebiges geeignetes Essen"
L["BUFF_INVALID_INTERVAL"]           = "|cffffaa00[SagaLog]|r Gib ein Prüfintervall von mindestens 1 Sekunde ein."
L["BUFF_INVALID_THRESHOLD"]          = "|cffffaa00[SagaLog]|r Gib eine nicht negative Vorwarnzeit ein."
L["BUFF_WEAPON_ENABLE"]              = "Schlachtbereitschaft: temporäre Waffen-Buffs"
L["BUFF_MAIN_HAND"]                  = "Waffenhand"
L["BUFF_OFF_HAND"]                   = "Schildhand"
L["BUFF_WEAPON_ANY"]                 = "Beliebiger verfügbarer Waffen-Buff"
L["BUFF_WEAPON_NONE"]                = "Keine Waffen-Buffs verfügbar"
L["BUFF_CONSUMABLES"]                = "Schlachtvorräte (Fläschchen, Elixiere, Schriftrollen)"
L["BUFF_CONSUMABLE_SELECTED"]        = "%d Vorräte gewählt"
L["BUFF_CONSUMABLE_MISSING"]         = "%s (nicht in den Taschen)"
L["BUFF_CONSUMABLE_NONE"]            = "Keine Fläschchen, Elixiere oder Schriftrollen in den Taschen"
L["WARLOCK_PET_OPTIONS"]             = "Dämonische Gefährten"
L["WARLOCK_PET_SOLO"]                = "Solo"
L["WARLOCK_PET_GROUP"]               = "Gruppe außerhalb von Instanzen"
L["WARLOCK_PET_DUNGEON"]             = "Dungeon"
L["WARLOCK_PET_RAID"]                = "Schlachtzug"
L["WARLOCK_PET_NONE"]                = "Keine Erinnerung"
L["WARLOCK_PET_UNLEARNED"]           = "%s (nicht erlernt)"
L["OPTIONS_UNAVAILABLE"]             =
"|cffffaa00[SagaLog]|r Addon-Optionen nicht verfügbar; ändere Benachrichtigungen im Hauptfenster."
L["HIDE_MINIMAP_BUTTON"]             = "Minimap-Schaltfläche ausblenden"

-- Buff Reminder Tasks & Messages
L["PROFESSION_COOLDOWN_TASK"]        = "Herstellung bereit: %s"
L["PROFESSION_COOLDOWN_UNAVAILABLE"] =
"|cffffaa00[SagaLog]|r Berufs-Abklingzeiten können nicht erfasst werden: Die nötigen Berufs-APIs fehlen im Spielclient."
L["PROFESSION_COOLDOWN_UNKNOWN"]     =
"|cffffaa00[SagaLog]|r Die Abklingzeit für %s konnte nicht gelesen werden. Öffne das Berufsfenster erneut."
L["PET_HAPPINESS_TASK"]              = "Jagdgefährten füttern"
L["PET_REVIVE_TASK"]                 = "Gefallenen Gefährten wiederbeleben"
L["PET_CALL_TASK"]                   = "Jagdgefährten rufen"
L["WARLOCK_PET_TASK"]                = "Dämonischen Verbündeten beschwören: %s"
L["PET_ACTION_TIP"]                  =
"Linksklick: Angezeigten Begleiterzauber wirken (außerhalb des Kampfes)\nRechtsklick: Erinnerung entfernen"
L["PET_HAPPINESS_TIP"]               =
"Linksklick: Taschen öffnen und Begleiter füttern aktivieren (außerhalb des Kampfes), dann Futter auswählen\nRechtsklick: Erinnerung entfernen"
L["PET_HAPPINESS_ALT"]               = "|cffffaa00[SagaLog]|r Begleiteraktionen sind nur für deinen angemeldeten Charakter verfügbar."
L["PET_HAPPINESS_COMBAT"]            =
"|cffffaa00[SagaLog]|r Verlasse das Schlachtgetümmel, bevor du dich über SagaLog um deinen Gefährten kümmerst."
L["PET_HAPPINESS_UNAVAILABLE"]       =
"|cffffaa00[SagaLog]|r Der Begleiterzauber muss erlernt sein und zum aktuellen Zustand deines Begleiters passen."
L["BUFF_WELL_FED"]                   = "Ans Festmahl: Satt"
L["BUFF_WELL_FED_FOOD"]              = "Ans Festmahl: Satt (%s)"
L["BUFF_SLEEPING_BAG"]               = "Rast am Lagerfeuer: Schlafsack"
L["BUFF_WEAPON_TASK"]                = "%s: %s"
L["BUFF_CONSUMABLE_APPLY_TIP"]       =
"Linksklick: Auf dich selbst anwenden (außerhalb des Kampfes)\nRechtsklick: Erinnerung entfernen"
L["BUFF_CONSUMABLE_ALT"]             =
"|cffffaa00[SagaLog]|r Verbrauchsgüter können nur auf deinen angemeldeten Charakter angewendet werden."
L["BUFF_CONSUMABLE_COMBAT"]          =
"|cffffaa00[SagaLog]|r Verlasse den Kampf, bevor du Verbrauchsgüter über SagaLog verwendest."
L["BUFF_CONSUMABLE_UNAVAILABLE"]     =
"|cffffaa00[SagaLog]|r Die Vorräte schwinden: Dieses Verbrauchsgut ist nicht in deinen Taschen."
L["BUFF_WEAPON_APPLY_TIP"]           =
"Linksklick: Auf diese Waffe anwenden (außerhalb des Kampfes)\nRechtsklick: Erinnerung entfernen"
L["BUFF_WEAPON_ALT"]                 =
"|cffffaa00[SagaLog]|r Waffen-Buffs können nur auf deinen angemeldeten Charakter angewendet werden."
L["BUFF_WEAPON_COMBAT"]              = "|cffffaa00[SagaLog]|r Verlasse den Kampf, bevor du einen Waffen-Buff über SagaLog anwendest."
L["BUFF_WEAPON_UNAVAILABLE"]         =
"|cffffaa00[SagaLog]|r Keine verfügbare Quelle für diese Waffen-Erinnerung. Prüfe Taschen und Waffen-Buff-Einstellungen."

-- Main Window
L["TAB_SAGA"]                        = "Die Saga"
L["TAB_ANNALS"]                      = "Annalen der Taten"
L["TAB_TRIALS"]                      = "Prüfungen des Nordens"
L["TAB_LEGACY"]                      = "Vermächtnis der Helden"
L["TAB_SETTINGS"]                    = "Einstellungen des Skalden"
L["MINIMIZE_TIP"]                    = "Zum Aufgaben-HUD minimieren"
L["EXPAND_TIP"]                      = "Zum Hauptbuch zurückkehren"
L["TAG_FILTER_ALL"]                  = "Alle Tags"
L["TAG_FILTER_TITLE"]                = "Nach Tag filtern"
L["TASK_DRAG_TIP"]                   = "Ziehen, um diese Tat auf deiner Schriftrolle zu verschieben"
L["TASK_PINNED_TIP"]                 = "Reise-Erinnerung über deinen Taten angeheftet"
L["STATUS_DEFAULT"]                  = "|cff888888Klick: markieren | Rechtsklick: entfernen | >: senden|r"
L["STATUS_VIEWING_ALT"]              = "|cffffaa00SagaLog - Sippen-Chronik: %s|r"
L["IMPORT_LABEL"]                    = "Runen-Import / Export (Strg+C Kopieren, Strg+V Einfügen):"
L["SWITCH_CHAR_TITLE"]               = "Krieger wählen"
L["COPY_TASK_TITLE"]                 = "Rune senden an..."
L["NO_ALTS"]                         = "(Twinks einmal betreten, um sie zu rufen)"
L["COPY_AS_TEXT"]                    = "|cff00ccffRune als Text kopieren|r"
L["YOU_TAG"]                         = " |cff00ff00(Du)|r"

-- Help Tooltip
L["HELP_TITLE"]                      = "SagaLog - Alte Runen"
L["HELP_1"]                          = "1. Quests (ID): quest:33:Questname"
L["HELP_2"]                          = "2. Items (ID): item:2589:20:20x Leinenstoff"
L["HELP_3"]                          = "3. Berufe: prof:Bergbau:225:Bergbau 225"
L["HELP_4"]                          = "4. Ruf: rep:72:Ehrfürchtig:Sturmwind Ehrfürchtig"
L["HELP_5"]                          = "5. Bosse (ID): boss:4543:Blutmagier Thalnos"
L["HELP_6"]                          = "6. Legacy (ID): ach:62031:Novice Spelunker"
L["HELP_SMART_HEADER"]               = "Weise Worte (Runenerkennung):"
L["HELP_SMART_1"]                    = "   'Level 35', 'Bergbau 225', 'Argentumdämmerung Respektvoll'"
L["HELP_SMART_2"]                    = "   'SM:G abschließen', 'Clear HoT', '20x Leinenstoff'"

-- Chat Help (/sagalog ?)
L["CHAT_HELP_HEADER"]                = "|cff00ff00=== SagaLog - Die Weisung des Skalden ===|r"
L["CHAT_HELP_CMD_1"]                 = "  |cffffd100/sagalog|r oder |cffffd100/todo|r - Hauptbuch öffnen/schließen"
L["CHAT_HELP_CMD_2"]                 = "  |cffffd100/sagahistory|r - Halle der Taten öffnen/schließen"
L["CHAT_HELP_CMD_3"]                 = "  |cffffd100/sagainstances|r - Dungeon- und Raid-Kodex öffnen/schließen"
L["CHAT_HELP_CMD_4"]                 = "  |cffffd100/sagalegacy|r - Legacy-Katalog öffnen/schließen"
L["CHAT_HELP_CMD_5"]                 = "  |cffffd100/sagalog ?|r - Diese Weisung im Chat enthüllen"
L["CHAT_HELP_SYNTAX"]                =
"|cff00ccffWeise Worte:|r 'Level 35', 'Bergbau 225', 'SM:G abschließen', '20x Leinenstoff', 'Argentumdämmerung Respektvoll'"
L["CHAT_HELP_IMPORT"]                =
"|cff00ccffRunenrolle (Zeilenumbruch oder ';'):|r quest:ID:Text, item:ID:Anzahl:Text, boss:NpcID:Text, prof:Name:Wert:Text, rep:ID:Stufe:Text, ach:ID:Text"

-- History Window
L["HIST_TITLE"]                      = "SagaLog - Halle der Taten"
L["HIST_SELECT_TITLE"]               = "Annalen eines Kriegers wählen"
L["HIST_SUBTITLE"]                   = "[+]: In aktives Buch kopieren | L-Klick: Wiederbeleben | R-Klick: Verbannen"
L["HIST_COPY_TIP"]                   = "In die aktive Liste des aktuellen Kriegers kopieren"

-- Legacy Window
L["LEGACY_TITLE"]                    = "Legacy-Herausforderungen"
L["LEGACY_SUBTITLE"]                 = "Wähle eine Herausforderung für den sichtbaren Krieger"

-- Instance Window
L["INSTANCES_BTN"]                   = "Prüfungen"
L["INST_TITLE"]                      = "Dungeons & Raids"
L["INST_SUBTITLE"]                   = "Wähle eine Prüfung, um sie deiner Saga hinzuzufügen"
L["INST_CAT_FW_RAID"]                = "--- WoW: Forever Raids ---"
L["INST_CAT_FW_DUNG"]                = "--- WoW: Forever Dungeons ---"
L["INST_CAT_CL_DUNG"]                = "--- Classic Dungeons ---"
L["INST_CAT_CL_RAID"]                = "--- Classic Raids ---"

-- Minimap Tooltip
L["MM_LEFT"]                         = "Linksklick: SagaLog-Fenster umschalten"
L["MM_RIGHT"]                        = "Rechtsklick: SagaLog-Einstellungen öffnen"
L["MM_MIDDLE"]                       = "Mittelklick: SagaLog-Einstellungen öffnen"
L["MM_DRAG"]                         = "Ziehen: Minimap-Raben bewegen"
L["HUD_PIN"]                         = "HUD an dieser Position anheften"
L["HUD_UNPIN"]                       = "HUD lösen, um es zu verschieben"
L["HUD_CLOSE"]                       = "Aufgaben-HUD schließen"
L["HUD_OPEN_OPTIONS"]                = "SagaLog-Einstellungen öffnen"
L["HUD_ADD_TASK"]                    = "Aufgabe ins Hauptbuch eintragen"
L["HUD_RESIZE"]                      = "Ziehen, um die HUD-Größe anzupassen"
L["MAINFRAME_RESIZE"]                = "Ziehen, um die Größe des Hauptbuchs anzupassen"

-- Completion Toast
L["TOAST_TITLE"]                     = "Eine Tat für die Sagen!"
L["TOAST_ALL_DONE"]                  = "Alle Taten vollbracht — deine Saga ist geschrieben!"

-- Chat Messages
L["MSG_COPIED"]                      = "|cff00ff00[SagaLog]|r '%s' für |cffffd100%s|r eingeritzt"
L["MSG_DUPLICATE"]                   =
"|cffffaa00[SagaLog]|r Warnung: '%s' steht bereits auf der aktiven Liste von %s. Trotzdem hinzugefügt."
L["MSG_INCOMING"]                    = "|cff00ff00[SagaLog]|r Die Raben bringen |cffffd100%d|r neue Aufgabe(n) aus deiner Sippe:"
L["MSG_FROM_FORMAT"]                 = "'%s' (von %s)"

ns.Locales.deDE                      = L
if GetLocale() == "deDE" then
    for key, value in pairs(L) do ns.L[key] = value end
end
