# Mortoize's Realm Tools · deDE

## Einstieg

Mortoize's Realm Tools 0.3.0-alpha1: kompakter ElvUI-Arbeitsbereich (900 x 560) für originales WotLK 3.3.5a/12340. /mrealm oder linker Minimap-Klick öffnet die letzte Seite ohne Anfrage; rechter Klick öffnet ElvUI-Einstellungen. Das Kontrollkästchen GM mode zeigt/versteckt GM-Werkzeuge, sendet niemals .gm on/off und verleiht keine Rechte. Oben Modul wählen, links dessen Aufgaben. Zielkontrollen erscheinen bei Bedarf; Namen eintippen, neue Class per Dropdown. More -> Modules: manuelle Erkennung. /mrealm botbar steuert nur ausdrücklich markierte Gruppenbots. /mrealm help: Handbuch; history/stop bleiben verfügbar. Native Darstellung, Cursor, Combat und Leistung separat prüfen.

## GM-Abläufe

Der Katalog enthält 709 geprüfte native Routen:665 Core und 44 Modulregistrierungen. Kategorien, Suche, Favoriten und typisierte Formulare decken auch seltene GM-Befehle ab. Item-Suche ist manuell; ID/Link funktioniert ohne vollständigen Cache. Ausgewählte Ziele werden vor dem Senden geprüft. Für Berufe zuerst einen der 88 geprüften Rangzauber lernen, danach current/max getrennt setzen. Rezepte, all-crafts und unlearn bleiben getrennt; Riding endet 300. Geld ist eine Gold/Silver/Copper-Differenz. Der native Cap-Fehler blockiert direkte Gutschriften an andere Spieler und unsichere Eigenbeträge; Geldpost ist die Alternative. Serverrechte gelten weiterhin.

## Playerbots und Teams

Playerbots bietet Steuerung, Liste, Teamaufbau, erweiterte Funktionen, InspectData/GearLens, Einladungen und Welt-/Accountverwaltung. Sechs editierbare Rollenprofile für Party 5/Raid 10/Raid 25 berücksichtigen vorhandene Menschen und Bots. Class-Kontingente und geplante Specs prüfen; addclass wartet jeweils auf passende GUID/Class und eine frische native Liste. Geplant bedeutet nicht kampfbereit. Optionales FastForward bearbeitet nur neue Bots und wartet auf native Fertigstellung. Stop/Timeout wiederholt keine Änderung; offene Aufnahme bleibt nach normalem Reload überprüfbar. InspectData besitzt Inspect/Cache, GearLens berechnet getrennte GS/GLS, optional RaidCooldowns besitzt Einladungen. Kein Ersatz bei fehlendem Partner. Weltbot-Ausgaben können nur im Serverlog stehen.

## FastForward

FastForward 0.3.0-alpha1 unterstützt Vorschau und Apply für bestehende Charaktere sowie Reservierungen, Status und Cancel. Lies zuerst Specs und wähle das passende Rollen/Spec-Paar. Apply benötigt eine passende Vorschau, die höchstens 30 Sekunden alt ist. Für einen neuen Charakter: Accountname eingeben, Class aus der Liste wählen und reservieren (Administrator). Erstelle den Charakter selbst; die Vorbereitung beginnt bei seiner ersten Anmeldung. Vorher gibt es keine vollständige Ausrüstungsvorschau. Der Server erstellt den Plan bei Apply neu; ein abweichender Hash wird erst nach Annahme gemeldet. Gespeicherte Anfrage-IDs bleiben nach Reload erhalten. Status wird manuell abgefragt; bei Timeout niemals automatisch wiederholen. Cancel ist nur für frisch bestätigte queued/reserved-Aufträge möglich. Vergessen entfernt nur den lokalen Eintrag. Accountnamen und vollständige Antworten werden nicht gespeichert. Die strukturierte Vorschau zeigt Ausrüstung, Talents, Verbesserungen und native Cap-Ziele. Die sichtbare Uhr verfolgt 30 Sekunden Gültigkeit; geänderte Felder brauchen eine passende neue Vorschau. Caps beweisen keine Bot-AI-Bereitschaft.

## Dungeon Master und Module

Dungeon Master trennt Spielerreise/NPC-Menü und GM-Verwaltung. In/Out erhalten den Lauf; Leave fordert dessen Ende nach Serverregeln an. Für neue Expeditionen und Statistiken zuerst mit dem NPC sprechen. Eine ausdrücklich geprüfte Auswahl gilt nur für dieselbe NPC-GUID und das unveränderte Menü. Globaler Status ist kein persönlicher Laufstatus. Inspect benötigt eine sessionID, Gear einen Online-Charakternamen. Ein beobachteter aktiver Lauf blockiert Teamaufbau auch nach vorübergehendem Ausgang; nach Abschluss erneut mit dem NPC sprechen. Instance Tools übernimmt nur das offene Reset-/VoA-Menü mit nativen Preisen und Grenzen. Treasure hat fünf echte Befehle.

## Daten und Wiederherstellung

Eine begrenzte native Anfrage läuft gleichzeitig. Handler-Erfolg ist kein Nachweis der Weltwirkung; Timeout bleibt ungewiss, ohne automatische Wiederholung. Stop nimmt keine angenommenen Serverjobs zurück. Eigene Charaktereinstellungen speichern Favoriten, Fenster, maximal 32 FF-Einträge und eine offene Team-Recovery. Entwürfe, Antworten und 100 Verlaufseinträge bleiben im RAM. Geheimnisse sind maskiert; private Antworten werden nach 60 Sekunden oder Schließen gelöscht und nicht normal exportiert. Absturz vor WoWs Speicherung kann Recovery verlieren. Alte Inspect-Daten, Teilantworten und Stat-Caps beweisen keine Encounter-Bereitschaft. Fremde SavedVariables und native Zuständigkeiten bleiben erhalten.
