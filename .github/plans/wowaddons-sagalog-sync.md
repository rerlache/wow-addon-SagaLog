# Plan: Optionaler SagaLog-Mobile-Import und Desktop-Sync

## Ziel und Rahmen

Spieler sollen am Handy über ein gemeinsames Portal unter `https://robin.fam-handle.at/WoWAddons/` ein Konto registrieren und mit demselben Konto mehrere spätere Addon-Unterseiten nutzen können. SagaLog ist die erste Unterseite, vorgesehen unter `https://robin.fam-handle.at/WoWAddons/sagalog/`. Über sie lassen sich neue Tasks für einen bekannten Charakter anlegen und mit einem optionalen Windows-Programm in SagaLog übernehmen. Das Portal ist eine gemeinsame responsive React-App mit Routen; PHP 8.4 und MySQL/MariaDB stellen das Backend bereit. Konkrete Datenbankversion und Mailversand sind vor dem Deployment zu prüfen. HTTPS ist verfügbar und für Login, sämtliche API-Aufrufe und Geräteverknüpfungen verpflichtend; HTTP wird vor der Anmeldung auf HTTPS umgeleitet.

## Zuständigkeiten der Repositories

- **SagaLog (dieses Repository):** Forever-Client-Prototyp, Addon-Import, Python-Desktop-Sync, zugehörige Tests und Addon-/Desktop-Auslieferung.
- **web-interface:** React-Portal, gemeinsames Konto, PHP-API, MySQL-/MariaDB-Skripte, Webtests und Web-Deployment. Die Webaufgaben stehen im [Web-Plan](../../../web-interface/.github/plans/wowaddons-portal.md); der relative Link setzt benachbarte lokale Arbeitsverzeichnisse voraus.
- Die React-Vorschau wurde bereits nach `web-interface` verschoben. Anmeldung und Registrierung sind deaktiviert; Backend, Datenbankanbindung, Geräteverknüpfung und Task-Sync sind noch nicht implementiert.
- API-Vertrag und Zustellprotokoll gemeinsam abstimmen, bevor ein Repository Annahmen des anderen als fertige Schnittstelle behandelt. Jedes Repository veröffentlicht seine eigenen Artefakte; das Addon-ZIP enthält keine Webdateien.

## Gemeinsamer Umfang

SagaLog bleibt ohne Registrierung, Webservice, Desktop-Programm oder Internet unverändert benutzbar. Version 1 umfasst das gemeinsame Konto und SagaLog, aber weder weitere Addons noch einen generischen Multi-Addon-Desktop-Client. Die gemeinsame Kontoverwaltung wird von addon-spezifischen Daten und APIs sauber getrennt, ohne schon unbekannte zukünftige Addons zu implementieren.

Version 1 synchronisiert ausschließlich neue, auf der Website erstellte Tasks **zum Addon**. Die Website zeigt bekannte Charaktere sowie mobil erstellte Tasks und ihren Importstatus, aber nicht die vollständige oder aktuelle WoW-Liste. Keine serverseitige Bearbeitung, Erledigung oder Löschung von WoW-Tasks; kein bidirektionaler Task-Sync. Ein Webkonto verbindet genau einen ausgewählten WoW-Account mit beliebig vielen bekannten Charakteren; für Version 1 zunächst eine aktive Desktop-Installation pro Verbindung. Website und Addon bieten Deutsch und Englisch.

Die gewünschte Übernahme bei laufendem WoW nach einem manuellen `/reload` ist nur nach erfolgreichem Praxistest im Forever-Client zugesichert. Falls das nicht zuverlässig funktioniert, erfolgt die Übernahme bei geschlossenem WoW und anschließendem Spielstart. Nie SavedVariables während eines laufenden Spiels extern verändern: `/reload` schreibt den In-Memory-Stand zurück und kann Änderungen sonst überschreiben.

## Aufgaben

1. **Machbarkeit und Protokoll zuerst klären**
   - In einem minimalen lokalen Prototyp untersuchen, ob der Forever-Client eine bereits in der TOC deklarierte Importdatei nach atomarer Änderung während des Spiels bei `/reload` tatsächlich neu einliest; auch beim Neustart, auf mehreren WoW-Account-Verzeichnissen, bei fehlender/defekter Datei und nach Addon-Updates testen. TOC-Änderungen für den Test erfordern einen vollständigen Client-Neustart vor dem ersten Test.
   - Regelkonformität externer Companion-Programme und Dateibearbeitung anhand der geltenden Blizzard-/Forever-Regeln prüfen. Keine Eingabesimulation, keine Speicherinjektion, kein automatisches `/reload`.
   - Datenübergabe als dedizierte, vorab deklarierte lokale Importdatei planen, nicht als extern veränderte SavedVariables. Ihr Inhalt enthält ausschließlich streng als Lua-Datenliterale kodierte Daten; nie `loadstring` oder Serverdaten als ausführbaren Lua-Quelltext verwenden. Sonderzeichen, Unicode und bösartige Eingaben explizit testen. Importdatei kann von Addon-Managern überschrieben werden und muss deshalb aus der lokalen Warteschlange wiederherstellbar sein.
   - Bei gescheitertem `/reload`-Test Importdatei ausschließlich bei geschlossenem WoW erzeugen und beim nächsten vollständigen Start laden; Prozess- und Pfadprüfungen müssen im Zweifel abbrechen. Falls selbst dieser Weg nicht zuverlässig ist, stoppen und Alternative abstimmen.
   - Lieferprotokoll mit stabilen Task-IDs, identifizierter Account-Verbindung und wiederholbarer Zustellung festlegen: PC lädt offene Aufträge herunter und hält sie lokal vor; Addon importiert idempotent in den ausgewählten Charakter und speichert Importkennungen in `SagaLogDB`; erst nachdem der PC die tatsächlich auf Platte persistierte Bestätigung sieht, bestätigt er sie dem Server. Anzeige unterscheidet wartend, zur Übernahme bereit, im Spiel übernommen und dauerhaft bestätigt, soweit technisch beobachtbar; keine Erfolgsmeldung bei bloßem Download. Erneute Übertragung nach Abbruch darf weder Tasks verlieren noch Duplikate erzeugen. Bestätigungen, Retry, Verbindungswechsel, bereinigbare Kennungen und Speichergrenzen so entwerfen, dass alte Importdateien nicht erneut Tasks erzeugen; keine zeitbasierte Löschung ohne sichere Bestätigung.
   - Persistenzlücke erklären: Eine im Addon vorgenommene Übernahme ist erst nach einem **weiteren** Speichervorgang wie `/reload` oder Logout für den Desktop-Client auf Platte erkennbar. Abstürze vor diesem Zeitpunkt müssen einen erneuten Import erlauben.

2. **Addon behutsam erweitern**
   - Bestehende TOC-Ladereihenfolge, `Core/Database.lua`, `Modules/Tasks/Parser.lua`, `Core/Events.lua` und `Locales/` anpassen; Importdatei als sicher leere Standarddatei ausliefern und bei jeder neuen Lua-Datei die TOC synchronisieren.
   - Bestehende Task-Erkennung und Tags wiederverwenden. Parser intern so erweitern, dass für den Mobile-Import ein expliziter Zielcharakter verwendet wird und dort keine automatische Umleitung an einen anderen Charakter stattfindet; bestehende UI-Aufrufe und deren Berufsumleitung unverändert lassen. Zeichensatz, Grenzwerte und Rückmeldungen zwischen Website, API, Desktop und Addon vereinheitlichen.
   - Nach Datenbankinitialisierung und benötigter Parser-/Kataloginitialisierung importieren; fehlender Charakter oder fehlerhafter Task bleibt unerledigt und wird gemeldet. Keine Tasks stillschweigend verwerfen. Bereits importierte IDs auch nach Erledigung oder Entfernung einer Aufgabe erkennen.
   - Opt-in und transparente Status-/Fehlermeldungen vorsehen; bei nicht eingerichtetem Sync keine Netzaufrufe und keine neuen Nebenwirkungen. Nachrichten lokalisieren. Charakter-GUIDs zur eindeutigen Zuordnung innerhalb des gewählten WoW-Accounts verwenden; Namen nicht als eindeutige Schlüssel behandeln.

3. **Windows-Desktop-Sync**
   - Separates Python-Programm mit einfacher Oberfläche für Verknüpfung, WoW-Installations-/Account-Auswahl, Synchronisation, Status und Abmeldung. Pfaderkennung anbieten, Auswahl bei Mehrdeutigkeit verlangen; niemals ohne Bestätigung den falschen Account wählen. Bekannte Charaktere erst nach Zustimmung und nur mit notwendigen Metadaten hochladen.
   - SavedVariables ausschließlich lesend mittels geeignetem, begrenztem Parser für WoWs Datenformat auswerten, niemals als Lua oder Python ausführen. Unvollständige, gleichzeitig geschriebene oder unbekannte Daten explizit melden und später erneut lesen; laufendes WoW kann nur den zuletzt gespeicherten Stand liefern.
   - Importdatei über temporäre Datei und atomaren Austausch schreiben, Netzwerk-/Schreibfehler und Berechtigungen sichtbar melden. Lokale Warteschlange und Zuordnung bei Neustart wiederherstellen, Geräte-Token Windows-geschützt ablegen, nicht im Quellcode oder Log.
   - Reproduzierbaren PyInstaller-Build als Windows-Single-File-EXE inklusive Abhängigkeiten dokumentieren und testen. Kein selbstständiges Starten, kein Dienst/Autostart ohne ausdrückliches Opt-in. Trennung von Addon-ZIP und Companion-Release; kein Versand von Buildartefakten im Addon.

4. **Prüfung und Auslieferung**
   - Addon-Tests für Zielcharakter, Parserkompatibilität, Tags, Wiederholungen, Fehler, Account-Isolation, `ADDON_LOADED`-/Login-Reihenfolge und unverändertes Verhalten ohne Sync. TOC validieren; Lua-Syntax und vorhandene relevante Tests ausführen.
   - Python-Tests für serialisierte WoW-Dateien, Sonderzeichen, Atomarität, kaputte Dateien, Neustart, Rechte, Widerruf, Offlinebetrieb und EXE-Build. API-/SQL- und React-Tests liegen im Web-Repository.
   - Ende-zu-Ende mit echtem Forever-Client: zwei Charaktere, korrekter Zielcharakter, laufendes WoW und `/reload` nur bei erfolgreichem Prototyp, Spielneustart-Fallback, zweiter Persistenzschritt, Netz-/Prozessabbruch an jedem Zustellpunkt, erneutes Senden, Addon-Update und Opt-out. Kein Ergebnis ohne tatsächlich durchgeführten Clienttest als verifiziert ausgeben.
   - Anleitung für Windows-EXE, Verknüpfung, manuellen Import, Status und Deinstallation. Desktop-Dateien getrennt vom Addon-ZIP bauen und veröffentlichen. Die Web-Deployment-Anleitung und der Web-Release liegen im Web-Repository.

## Abhängigkeiten und Entscheidungen

- Prototyp und Protokoll sind Voraussetzung für Addon- und Desktop-Implementierung; bis zum bestätigten Clienttest ist `/reload` eine Zielsetzung, keine Garantie.
- Mailversand und Datenbankversion sind noch nicht bestätigt und blockieren die vollständige Deployment-Abnahme, nicht die Entwurfsarbeit.
- Gemeinsames Konto und Sitzung für das Portal; SagaLog-spezifische Daten und Geräte bleiben getrennt. Künftige Addons und ein gemeinsamer Multi-Addon-Desktop-Client sind nicht Teil dieser Version.
- Website-Taskstatus bedeutet nicht automatisch, dass der Spielstand bereits dauerhaft gespeichert ist; genauere Zustände ergeben sich aus dem getesteten Protokoll.
- Keine Synchronisierung bestehender Ingame-Tasklisten und keine Mehrgeräte-Konfliktlösung in Version 1. Spätere bidirektionale Synchronisierung benötigt gesonderten Entwurf.
