local _, ns = ...

-- Translations. Code writes L["English text"]; the lookup goes:
--   1. on a non-English client, the game's own translation when the game has the same
--      word (GAME below: "Close" -> CLOSE, "Tank" -> TANK...), so it matches the rest of
--      the UI in any language;
--   2. this addon's own translation for the client's language (deDE below);
--   3. the English text itself.
-- Names of items, spells, recipes, professions, classes, zones and quests are not here:
-- they come from the game in its own language. Boss names stay as they are.
-- Values must keep the key's %s/%d placeholders in the same order (tests check this).
local LOCALE = (GetLocale and GetLocale()) or "enUS"
ns.LOCALE = LOCALE
local ENGLISH = LOCALE == "enUS" or LOCALE == "enGB"

-- English text -> name of the game's global string with the same meaning.
local GAME = {
	["Close"] = "CLOSE",
	["Status"] = "STATUS",
	["Type"] = "TYPE",
	["Options"] = "OPTIONS",
	["Members"] = "MEMBERS",
	["Spec"] = "SPECIALIZATION",
	["Specialization"] = "SPECIALIZATION",
	["Tank"] = "TANK",
	["Tanks"] = "TANK",
	["Heal"] = "HEALER",
	["Healers"] = "HEALER",
	["Damage"] = "DAMAGER",
	["Note"] = "LABEL_NOTE",
	["Online"] = "GUILD_ONLINE_LABEL",
	["Professions"] = "TRADE_SKILLS",
	["Raid Lockouts"] = "RAID_INFO",
	["Start"] = "START",
	-- Character details
	["Melee"] = "MELEE",
	["Ranged"] = "RANGED",
	["Spells"] = "SPELLS",
	["Defense"] = "DEFENSE",
	["Resistances"] = "RESISTANCE_LABEL",
	["Other"] = "OTHER",
	["Durability"] = "DURABILITY",
	["Attack power"] = "STAT_ATTACK_POWER",
	["Haste"] = "STAT_HASTE",
	["Expertise"] = "STAT_EXPERTISE",
	["Dodge chance"] = "STAT_DODGE",
	["Parry chance"] = "STAT_PARRY",
	["Block chance"] = "STAT_BLOCK",
}
ns.L_GAME = GAME -- tests

local T = {}
ns.L_TABLES = { deDE = T } -- tests

local L = setmetatable({}, {
	__index = function(self, key)
		local value
		if not ENGLISH and GAME[key] then
			local g = _G[GAME[key]]
			if type(g) == "string" and g ~= "" then value = g end
		end
		value = value or T[key] or key
		rawset(self, key, value)
		return value
	end,
})
ns.L = L

if LOCALE ~= "deDE" then return end

-- Deutsch -----------------------------------------------------------------
-- Window and tabs
T["Characters"] = "Charaktere"
T["Raid Prep"] = "Raidvorbereitung"
T["Classes & Roles"] = "Klassen & Rollen"
T["Raids & Events"] = "Raids & Termine"
T["Polls"] = "Umfragen"
T["Gambling"] = "Glücksspiel"
T["Roster"] = "Mitglieder"
T["Online: |cffffffff%d|r / %d"] = "Online: |cffffffff%d|r / %d"
T["With %s: |cffffffff%d|r"] = "Mit %s: |cffffffff%d|r"
T["Rank: |cffffffff%s|r"] = "Rang: |cffffffff%s|r"
T["Only out of combat, in the guild."] = "Nur außerhalb des Kampfes und in der Gilde."
T["Iemon Crew is only available to members of "] = "Iemon Crew ist nur für Mitglieder von "
T["Toggle Iemon Crew"] = "Iemon Crew öffnen/schließen"

-- Chat and slash commands
T["Comparing data with online guild members."] = "Daten werden mit den Gildenmitgliedern online abgeglichen."
T["Minimap button shown."] = "Minikartenknopf wird angezeigt."
T["Minimap button hidden. /iemon minimap brings it back."] = "Minikartenknopf ausgeblendet. /iemon minimap holt ihn zurück."
T["/iemon: open the window. /iemon sync: full resync. /iemon roll: roll in your gambling game. /iemon minimap: show/hide the minimap button. /iemon key: set the key that opens the window. /iemon options: settings. /iemon check: setup check."] =
	"/iemon: Fenster öffnen. /iemon sync: alles neu abgleichen. /iemon roll: in deinem Glücksspiel würfeln. /iemon minimap: Minikartenknopf ein/aus. /iemon key: Taste zum Öffnen festlegen. /iemon options: Einstellungen. /iemon check: Einrichtungsprüfung."
T["Left-click to open"] = "Linksklick zum Öffnen"
T["Right-click for settings"] = "Rechtsklick für Einstellungen"
T["|cffffd200Left-click|r to open"] = "|cffffd200Linksklick|r zum Öffnen"
T["|cffffd200Right-click|r for settings"] = "|cffffd200Rechtsklick|r für Einstellungen"
T["Online: %d / %d"] = "Online: %d / %d"
T["Open polls: %d (%d not answered)"] = "Offene Umfragen: %d (%d unbeantwortet)"
T["Gambling games running: %d"] = "Laufende Glücksspiele: %d"
T["A newer version |cffffffff%s|r is available (you have %s). Update it from CurseForge or the CurseForge app."] =
	"Eine neuere Version |cffffffff%s|r ist verfügbar (du hast %s). Aktualisiere sie über CurseForge oder die CurseForge-App."

-- Settings
T["Officer ranks"] = "Offiziersränge"
T["Rank "] = "Rang "
T[" and above"] = " und höher"
T["Members at or above this guild rank can edit everyone's entries and read officer notes. Everyone in the guild should use the same setting."] =
	"Mitglieder ab diesem Gildenrang können alle Einträge bearbeiten und Offiziersnotizen lesen. Alle in der Gilde sollten dieselbe Einstellung nutzen."
T["Show minimap button"] = "Minikartenknopf anzeigen"
T["The button can also be collected by minimap addons such as Leatrix Plus or MinimapButtonButton. /iemon minimap toggles it."] =
	"Der Knopf kann auch von Minikarten-Addons wie Leatrix Plus oder MinimapButtonButton eingesammelt werden. /iemon minimap schaltet ihn um."
T["Announce new polls in chat"] = "Neue Umfragen im Chat melden"
T["Print a chat line when a guild member starts a poll or raid sign-up."] = "Eine Chatzeile ausgeben, wenn ein Gildenmitglied eine Umfrage oder Raidanmeldung startet."
T["Announce new gambling games in chat"] = "Neue Glücksspiele im Chat melden"
T["Print a chat line when a guild member opens a death roll or cross roll."] = "Eine Chatzeile ausgeben, wenn ein Gildenmitglied einen Death Roll oder Cross Roll eröffnet."

-- ForeverDB
T["Install ForeverDB for quest and item details."] = "Installiere ForeverDB für Quest- und Gegenstandsdetails."
T["Enable ForeverDB for quest and item details."] = "Aktiviere ForeverDB für Quest- und Gegenstandsdetails."
T["ForeverDB could not be loaded ("] = "ForeverDB konnte nicht geladen werden ("
T["Details are available out of combat."] = "Details gibt es außerhalb des Kampfes."

-- Roster
T["Main"] = "Main"
T["Main character"] = "Hauptcharakter"
T["Alts: "] = "Twinks: "
T["Guild note: "] = "Gildennotiz: "
T["%s - Level %d %s"] = "%s - Stufe %d %s"
T["%d / %d online"] = "%d / %d online"
T["Select a guild member."] = "Wähle ein Gildenmitglied."
T["You can only edit your own entry."] = "Du kannst nur deinen eigenen Eintrag bearbeiten."
T["No character data shared yet."] = "Noch keine Charakterdaten geteilt."
T["Offline: less than an hour"] = "Offline: weniger als eine Stunde"
T["Offline: %d hour"] = "Offline: %d Stunde"
T["Offline: %d hours"] = "Offline: %d Stunden"
T["Offline: %d day"] = "Offline: %d Tag"
T["Offline: %d days"] = "Offline: %d Tage"
T["Offline: %d month"] = "Offline: %d Monat"
T["Offline: %d months"] = "Offline: %d Monate"
T["Offline: %d year"] = "Offline: %d Jahr"
T["Offline: %d years"] = "Offline: %d Jahre"

-- Characters
T["All characters"] = "Alle Charaktere"
T["Attunements"] = "Zugänge"
T["Attunements: "] = "Zugänge: "
T["Attuned"] = "Zugang"
T["Not attuned"] = "Kein Zugang"
T["Onyxia's Lair"] = "Onyxias Hort"
T["Tier 0.5 (Dungeon Set 2)"] = "Tier 0.5 (Dungeonset 2)"
T["The quest chain that upgrades Dungeon Set 1 to Dungeon Set 2, from Deliana (Ironforge) or Mokvar (Orgrimmar)."] =
	"Die Questreihe, die Dungeonset 1 zu Dungeonset 2 aufwertet, bei Deliana (Eisenschmiede) oder Mokvar (Orgrimmar)."
T["Finished"] = "Abgeschlossen"
T["In progress"] = "In Arbeit"
T["Not started"] = "Nicht begonnen"
T["Every raid member needs %s in their bags (it does not need to be equipped)."] =
	"Jedes Raidmitglied braucht %s in den Taschen (es muss nicht angelegt sein)."
T["Select a character."] = "Wähle einen Charakter."
T["No addon data"] = "Keine Addondaten"
T["No data shared yet (addon not installed?)."] = "Noch keine Daten geteilt (Addon nicht installiert?)."
T["No talents"] = "Keine Talente"
T["Not shared yet"] = "Noch nicht geteilt"
T["Updated "] = "Aktualisiert "
T["%d min ago"] = "vor %d Min."
T["%d h ago"] = "vor %d Std."
T["%d days ago"] = "vor %d Tagen"
T["Level %d %s"] = "Stufe %d %s"
T["Level %d, item level %d, GearScore %d"] = "Stufe %d, Gegenstandsstufe %d, GearScore %d"
T["Item level %d   GearScore %d"] = "Gegenstandsstufe %d   GearScore %d"
T["Spec: "] = "Spezialisierung: "
T["Primary: "] = "Primär: "
T["Secondary: "] = "Sekundär: "
T["Now: "] = "Aktuell: "
T["Quest "] = "Quest "
T["ready to turn in"] = "bereit zum Abgeben"
T["Requires: "] = "Benötigt: "
T["Your progress:"] = "Dein Fortschritt:"
T["Quest chain progress: %d / %d"] = "Fortschritt der Questreihe: %d / %d"

-- Professions
T["Raid recipes"] = "Raidrezepte"
T["Crafters"] = "Hersteller"
T["All professions"] = "Alle Berufe"
T["All categories"] = "Alle Kategorien"
T["Craftable only"] = "Nur herstellbare"
T["Legendary"] = "Legendär"
T["Raid consumables"] = "Raidverbrauchsgüter"
T["Raid enchants"] = "Raidverzauberungen"
T["Key materials"] = "Wichtige Materialien"
T["Epic gear"] = "Epische Ausrüstung"
T["Recipe"] = "Rezept"
T["Recipes"] = "Rezepte"
T["Profession"] = "Beruf"
T["Cook"] = "Kochen"
T["Click to open"] = "Klicken zum Aufklappen"
T["Click to close"] = "Klicken zum Zuklappen"
T["Shift-click to open or close all categories."] = "Umschalt-Klick klappt alle Kategorien auf oder zu."
T["Recipes are read when a member opens their profession window with the addon installed."] =
	"Rezepte werden gelesen, wenn ein Mitglied mit dem Addon sein Berufsfenster öffnet."
T["Select a recipe to see who can craft it."] = "Wähle ein Rezept, um zu sehen, wer es herstellen kann."
T["Select a character to see their raid recipes."] = "Wähle einen Charakter, um seine Raidrezepte zu sehen."
T["Can craft (%d)"] = "Kann herstellen (%d)"
T["Nobody in the guild yet."] = "Noch niemand in der Gilde."
T["  (offline)"] = "  (offline)"
T["Not checked yet (%d)"] = "Noch nicht geprüft (%d)"
T["  must open "] = "  muss öffnen: "
T["No raid recipes known."] = "Keine Raidrezepte bekannt."
T["Learned and missing"] = "Gelernt und fehlend"
T["Learned by me"] = "Von mir gelernt"
T["Missing for me"] = "Fehlt mir"
T["Nobody in the guild"] = "Niemand in der Gilde"
T["Materials"] = "Materialien"
T[": not checked yet (open the profession window)."] = ": noch nicht geprüft (Berufsfenster öffnen)."

-- Raid Prep
T["Why"] = "Wofür"
T["Have"] = "Haben"
T["Craft"] = "Herst."
T["Count online members only"] = "Nur Mitglieder online zählen"
T["Useful consumables"] = "Nützliche Verbrauchsgüter"
T["Useful equipment"] = "Nützliche Ausrüstung"
T["%d players  ·  %s"] = "%d Spieler  ·  %s"
T["%s attunement"] = "%s-Zugang"
T["%d attuned, %d not attuned, %d unknown (max level)"] = "%d mit Zugang, %d ohne Zugang, %d unbekannt (Höchststufe)"
T["Not attuned (%d)"] = "Ohne Zugang (%d)"
T["How to use"] = "So geht's"
T["Click a consumable or item to see who"] = "Klicke auf ein Verbrauchsgut oder einen Gegenstand,"
T["has it and who can craft it."] = "um zu sehen, wer ihn hat und herstellen kann."
T["Have it (%d)"] = "Haben es (%d)"
T["Nobody (that has the addon)."] = "Niemand (mit dem Addon)."
T["Click the entry again to go back."] = "Klicke den Eintrag erneut, um zurückzugehen."
-- Raid Prep data: places, creature types, notes and group names
T["Cavernous / Underground · Stronghold (possibly Haunted)"] = "Höhlen / Unterirdisch · Festung (evtl. heimgesucht)"
T["Forest & Grassland · Mountainous"] = "Wald & Grasland · Gebirge"
T["Cavernous / Underground"] = "Höhlen / Unterirdisch"
T["Beast? Humanoid?"] = "Wildtier? Humanoid?"
T["Beast? Undead?"] = "Wildtier? Untoter?"
T["Beast? (wild god)"] = "Wildtier? (Wilder Gott)"
T["Elemental?"] = "Elementar?"
T["Elemental? Undead?"] = "Elementar? Untoter?"
T["Elemental? Humanoid?"] = "Elementar? Humanoid?"
T["Humanoid?"] = "Humanoid?"
T["Humanoid? (night elf)"] = "Humanoid? (Nachtelf)"
T["Humanoid? Elemental?"] = "Humanoid? Elementar?"
T["Undead?"] = "Untoter?"
T["Demon?"] = "Dämon?"
T["Dragonkin"] = "Drachkin"
T["Dragonkin?"] = "Drachkin?"
T["AoE damage to undead"] = "Flächenschaden gegen Untote"
T["AP vs undead"] = "AP gegen Untote"
T["spell damage vs undead"] = "Zauberschaden gegen Untote"
T["AP proc vs undead"] = "AP-Proc gegen Untote"
T["stuns undead"] = "betäubt Untote"
T["humanoids / Cavernous / Haunted (by class)"] = "Humanoide / Höhlen / Heimgesucht (je Klasse)"
T["beast bosses"] = "Wildtierbosse"
T["bonus agility near elementals"] = "Bonusbeweglichkeit nahe Elementaren"
T["Stronghold"] = "Festung"
T["Haunted"] = "Heimgesucht"
T["Forest"] = "Wald"
T["AP tripled in Forest"] = "AP im Wald verdreifacht"
T["mana, doubled in Mountainous"] = "Mana, im Gebirge verdoppelt"
T["undead"] = "Untote"
T["elementals"] = "Elementare"
T["Nythus? (dragonkin)"] = "Nythus? (Drachkin)"
T["breaths & fireballs"] = "Atem & Feuerbälle"
T["+15 fire resistance"] = "+15 Feuerwiderstand"
T["+400 health, +500 armor"] = "+400 Gesundheit, +500 Rüstung"
T["tanks"] = "Tanks"
T["30 sec burst"] = "30 Sek. Burst"
T["required to enter (in bags)"] = "zum Betreten nötig (in den Taschen)"

-- Classes & Roles
T["No role set"] = "Keine Rolle gesetzt"
T["%d + %d second role"] = "%d + %d Zweitrolle"
T["(2nd role)"] = "(2. Rolle)"
T["Second role"] = "Zweitrolle"
T["No second role"] = "Keine Zweitrolle"
T["Max lvl"] = "Max. St."
T["No role"] = "Keine"
T["Online only"] = "Nur online"
T["Max level only"] = "Nur Höchststufe"
T["Mains only"] = "Nur Mains"
T["%d members:  %s %d   %s %d   %s %d   %s"] = "%d Mitglieder:  %s %d   %s %d   %s %d   %s"
T[" without a role"] = " ohne Rolle"
T["All classes"] = "Alle Klassen"
T["Click the class again to show everyone."] = "Klicke die Klasse erneut, um alle zu zeigen."
T["Click a class to see only its members."] = "Klicke eine Klasse, um nur ihre Mitglieder zu sehen."

-- Raids & Events
T["Guild Event"] = "Gildenveranstaltung"
T["Guild Announcement"] = "Gildenankündigung"
T["Event"] = "Termin"
T["Community Event"] = "Communityveranstaltung"
T["Raid Reset"] = "Raid-Zurücksetzung"
T["Your Lockout Ends"] = "Deine Raidsperre endet"
T["Next "] = "Nächste "
T[" days (server time)"] = " Tage (Serverzeit)"
T["Open Calendar"] = "Kalender öffnen"
T["Weekly raid reset"] = "Wöchentliche Raid-Zurücksetzung"
T["  -  in "] = "  -  in "
T["Raid reset: "] = "Raid-Zurücksetzung: "
T["Lockout ends: "] = "Sperre endet: "
T["Weekly reset: %s (in %s)"] = "Wöchentliche Zurücksetzung: %s (in %s)"
T["%d/%d bosses"] = "%d/%d Bosse"
T["%s%s  %s\n   ID expires %s%s"] = "%s%s  %s\n   ID läuft ab: %s%s"
T[" (extended)"] = " (verlängert)"
T["You are not saved to any raid or dungeon."] = "Du bist in keinem Schlachtzug und keinem Dungeon gespeichert."
T[" (server time)"] = " (Serverzeit)"
T["Close the Blizzard calendar to see details here."] = "Schließe den Blizzard-Kalender, um hier Details zu sehen."
T["Calendar details are hidden while in an instance."] = "In Instanzen sind Kalenderdetails verborgen."
T["Loading..."] = "Lädt..."
T[" by "] = " von "
T["No sign-ups yet."] = "Noch keine Anmeldungen."
T["%d coming:  %s %d  %s %d  %s %d"] = "%d kommen:  %s %d  %s %d  %s %d"
T["The calendar isn't available on this client."] = "Der Kalender ist in diesem Client nicht verfügbar."
T["The calendar is hidden while in a dungeon, raid or PvP match."] = "Der Kalender ist in Dungeons, Schlachtzügen und PvP-Matches verborgen."
T["No upcoming events in the calendar."] = "Keine anstehenden Termine im Kalender."

-- Polls (raid answers are stored in English and only shown translated)
T["Coming"] = "Komme"
T["Late / maybe"] = "Später / vielleicht"
T["Not coming"] = "Komme nicht"
T["1 day"] = "1 Tag"
T["3 days"] = "3 Tage"
T["1 week"] = "1 Woche"
T["2 weeks"] = "2 Wochen"
T["No end date"] = "Kein Enddatum"
T["Not in the guild."] = "Nicht in der Gilde."
T["Enter a question."] = "Gib eine Frage ein."
T["Enter at least two options."] = "Gib mindestens zwei Antworten ein."
T["You already have "] = "Du hast schon "
T[" open polls. Close one first."] = " offene Umfragen. Schließe zuerst eine."
T["That poll isn't valid."] = "Diese Umfrage ist ungültig."
T["Deleted"] = "Gelöscht"
T["Closed"] = "Geschlossen"
T["Open"] = "Offen"
T["Ended"] = "Beendet"
T["Ends in "] = "Endet in "
T["New %s by %s: %s  (/iemon, Polls)"] = "Neue %s von %s: %s  (/iemon, Umfragen)"
T["raid sign-up"] = "Raidanmeldung"
T["poll"] = "Umfrage"
T["Question"] = "Frage"
T["Votes"] = "Stimmen"
T["Open polls"] = "Offene Umfragen"
T["All polls"] = "Alle Umfragen"
T["Raid sign-ups"] = "Raidanmeldungen"
T["Not voted yet"] = "Noch nicht abgestimmt"
T["New poll"] = "Neue Umfrage"
T["Votes are visible to the whole guild."] = "Stimmen sind für die ganze Gilde sichtbar."
T["Select a poll, or start a new one."] = "Wähle eine Umfrage oder starte eine neue."
T["Reopen"] = "Wieder öffnen"
T["Raid sign-up"] = "Raidanmeldung"
T["Poll"] = "Umfrage"
T["Multi choice"] = "Mehrfachauswahl"
T["Members answer: "] = "Mitglieder antworten: "
T[". Sign-ups are counted by role (from the Roster tab or the active spec)."] =
	". Anmeldungen werden nach Rolle gezählt (aus dem Mitglieder-Reiter oder der aktiven Spezialisierung)."
T["Allow more than one answer"] = "Mehr als eine Antwort erlauben"
T["Start poll"] = "Umfrage starten"
T["%s by %s   %s   %d voted"] = "%s von %s   %s   %d abgestimmt"

-- Key binding
T["Key bindings can't be changed in combat."] = "Tastenbelegungen lassen sich im Kampf nicht ändern."
T["The game refused that key."] = "Das Spiel hat diese Taste abgelehnt."
T["Set key"] = "Taste festlegen"
T["Not now"] = "Jetzt nicht"
T["Don't ask again"] = "Nicht mehr fragen"
T["You won't be asked again. Settings: /iemon options."] = "Du wirst nicht mehr gefragt. Einstellungen: /iemon options."
T["Remove key"] = "Taste entfernen"
T["Press the key (or key combination with Shift, Ctrl or Alt) that should open Iemon Crew. Escape cancels."] =
	"Drücke die Taste (oder Tastenkombination mit Umschalt, Strg oder Alt), die Iemon Crew öffnen soll. Escape bricht ab."
T["Iemon Crew opens with %s."] = "Iemon Crew öffnet sich mit %s."
T["Set another key or remove it here."] = "Hier kannst du eine andere Taste festlegen oder sie entfernen."
T["No key opens Iemon Crew yet. Set one now? It can be changed later in the settings (/iemon options) or under Key Bindings."] =
	"Noch keine Taste öffnet Iemon Crew. Jetzt eine festlegen? Später änderbar in den Einstellungen (/iemon options) oder unter Tastaturbelegung."
T["%s is used for '%s'. Press it again to use it for Iemon Crew anyway, or press another key."] =
	"%s ist mit '%s' belegt. Drücke sie erneut, um sie trotzdem für Iemon Crew zu nutzen, oder drücke eine andere Taste."
T["Key to open Iemon Crew"] = "Taste zum Öffnen von Iemon Crew"
T["Press a key or key combination to open the window. Also under Esc > Options > Key Bindings > AddOns."] =
	"Eine Taste oder Tastenkombination zum Öffnen des Fensters. Auch unter Esc > Optionen > Tastaturbelegung > AddOns."
T["Ask for a key at login"] = "Beim Einloggen nach einer Taste fragen"
T["At login or reload, offer to set a key when none opens Iemon Crew."] = "Beim Einloggen oder Neuladen anbieten, eine Taste festzulegen, wenn noch keine Iemon Crew öffnet."

-- Character details
T["Character details"] = "Charakterdetails"
T["Values the game knows about this character but doesn't show on the character pane. Hover a line for details. They update while this page is open."] =
	"Werte, die das Spiel über diesen Charakter kennt, aber im Charakterfenster nicht zeigt. Für Details mit der Maus über eine Zeile fahren. Sie aktualisieren sich, solange diese Seite offen ist."
T["Hit chance bonus"] = "Trefferchance-Bonus"
T["From gear, talents and buffs. Lowers the chance to miss."] = "Aus Ausrüstung, Talenten und Buffs. Senkt die Chance zu verfehlen."
T["Critical strike chance"] = "Chance auf kritische Treffer"
T["Weapon skill"] = "Waffenfertigkeit"
T["Main hand / off hand. Higher weapon skill means fewer misses and weaker glancing blows against higher-level enemies."] =
	"Waffenhand / Schildhand. Höhere Waffenfertigkeit bedeutet weniger Fehlschläge und schwächere Streifschläge gegen höherstufige Gegner."
T["Attack speed"] = "Angriffstempo"
T["Armor penetration"] = "Rüstungsdurchschlag"
T["Spell hit chance bonus"] = "Zaubertrefferchance-Bonus"
T["From gear, talents and buffs. Lowers the chance that a spell misses or is resisted."] =
	"Aus Ausrüstung, Talenten und Buffs. Senkt die Chance, dass ein Zauber verfehlt oder widerstanden wird."
T["Spell critical strike chance"] = "Chance auf kritische Zaubertreffer"
T["Highest of all spell schools."] = "Höchster Wert aller Zauberschulen."
T["Spell damage"] = "Zauberschaden"
T["Bonus healing"] = "Bonusheilung"
T["Spell penetration"] = "Zauberdurchschlag"
T["Mana regeneration"] = "Manaregeneration"
T["%d per 5 s (%d while casting)"] = "%d pro 5 Sek. (%d beim Zaubern)"
T["'While casting' is what you get inside the five-second rule."] = "'Beim Zaubern' ist, was du innerhalb der Fünf-Sekunden-Regel bekommst."
T["Higher defense lowers the chance that enemies hit you or land critical strikes."] =
	"Höhere Verteidigung senkt die Chance, dass Gegner dich treffen oder kritisch treffen."
T["Armor reduction vs. level 63"] = "Rüstungsminderung gegen Stufe 63"
T["Estimate with the classic armor formula: physical damage from a level 63 boss is reduced by this much (%d armor)."] =
	"Schätzung mit der klassischen Rüstungsformel: körperlicher Schaden eines Stufe-63-Bosses wird um so viel verringert (%d Rüstung)."
T["Run speed"] = "Laufgeschwindigkeit"
T["Item level (equipped / best in bags)"] = "Gegenstandsstufe (angelegt / beste in Taschen)"
T["%d%% average, lowest item %d%%"] = "%d%% im Schnitt, niedrigster Gegenstand %d%%"
T["Rested experience"] = "Erholungserfahrung"

-- Professions: learned by a guild character
T["Learned by ..."] = "Gelernt von ..."
T["Nobody has shared recipes yet."] = "Noch niemand hat Rezepte geteilt."

-- Gambling (German players use the English game names too)
T["Death Roll"] = "Death Roll"
T["Cross Roll"] = "Cross Roll"
T["Unknown game."] = "Unbekanntes Spiel."
T["The stake must be a whole number of gold, 1 to "] = "Der Einsatz muss eine ganze Zahl Gold sein, 1 bis "
T["A cross roll needs a maximum of at least 2 gold."] = "Ein Cross Roll braucht ein Maximum von mindestens 2 Gold."
T["The start roll must be a whole number, 2 to "] = "Der Startwurf muss eine ganze Zahl sein, 2 bis "
T["Waiting for players (%d joined)"] = "Warte auf Spieler (%d dabei)"
T["Cancelled"] = "Abgebrochen"
T["%s wins: %s pays %dg"] = "%s gewinnt: %s zahlt %dg"
T["%s wins %dg"] = "%s gewinnt %dg"
T["%s rolls 1-%d"] = "%s würfelt 1-%d"
T["Tie for the win"] = "Gleichstand um den Sieg"
T["Tie for last"] = "Gleichstand um den letzten Platz"
T["Everyone"] = "Alle"
T["%s: roll 1-%d (%d to go)"] = "%s: würfelt 1-%d (%d fehlen)"
T["up to %dg"] = "bis %dg"
T["Not in the guild."] = "Nicht in der Gilde."
T["You are already in a game."] = "Du bist schon in einem Spiel."
T["%s opened a %s: %s%s. Join in the %s window (/iemon)."] = "%s hat einen %s eröffnet: %s%s. Mach mit im %s-Fenster (/iemon)."
T[", start 1-"] = ", Start 1-"
T["You are already in another game."] = "Du bist schon in einem anderen Spiel."
T["%s started (%s): %s. %s"] = "%s gestartet (%s): %s. %s"
T[" cancelled."] = " abgebrochen."
T["It isn't your turn to roll."] = "Du bist nicht mit Würfeln dran."
T["|cffff7f3fWarning:|r %s reported a roll of %d, but the roll line says %d."] = "|cffff7f3fWarnung:|r %s meldete einen Wurf von %d, laut Würfelzeile aber %d."
T["%s rolled a 1 and is out. %s"] = "%s hat eine 1 gewürfelt und ist raus. %s"
T["%s opened a %s (%s). Type /iemon and open Gambling to join."] = "%s hat einen %s eröffnet (%s). Gib /iemon ein und öffne Glücksspiel, um mitzumachen."
T["Your turn in the %s: roll 1-%d (button in the Gambling tab, or /iemon roll)."] = "Du bist dran im %s: würfle 1-%d (Knopf im Reiter Glücksspiel oder /iemon roll)."
T["Game"] = "Spiel"
T["Host"] = "Gastgeber"
T["Players"] = "Spieler"
T["Owes"] = "Schuldet"
T["To"] = "An"
T["Gold"] = "Gold"
T["Date"] = "Datum"
T["Games"] = "Spiele"
T["Won"] = "Gewonnen"
T["Lost"] = "Verloren"
T["Net"] = "Saldo"
T["Players roll in turn: the first rolls 1-start, everyone after rolls 1-(previous roll). "] =
	"Die Spieler würfeln nacheinander: der erste 1-Start, jeder danach 1-(vorheriger Wurf). "
T["Rolling a 1 knocks you out and the next player starts over from the start number. "] =
	"Wer eine 1 würfelt, ist raus, und der nächste Spieler beginnt wieder bei der Startzahl. "
T["The last player left wins the stake from everyone who was knocked out."] = "Der letzte verbliebene Spieler gewinnt den Einsatz von allen, die ausgeschieden sind."
T["Everyone rolls 1-stake once. The lowest roller pays the highest roller the difference in gold. "] =
	"Alle würfeln einmal 1-Einsatz. Der niedrigste Wurf zahlt dem höchsten die Differenz in Gold. "
T["Ties for highest or lowest roll again among themselves."] = "Bei Gleichstand um den höchsten oder niedrigsten Wurf würfeln die Betroffenen erneut."
T["Who owes whom"] = "Wer schuldet wem"
T["Leaderboard"] = "Bestenliste"
T["Only mine"] = "Nur meine"
T["New game"] = "Neues Spiel"
T["The addon never moves gold: pay by trade or mail; the winner marks it paid."] =
	"Das Addon bewegt nie Gold: bezahlt per Handel oder Post; der Gewinner markiert es als bezahlt."
T["Start roll (empty: stake, min 100)"] = "Startwurf (leer: Einsatz, min. 100)"
T["Announce in guild chat"] = "Im Gildenchat ankündigen"
T["Open game"] = "Spiel eröffnen"
T["Rolls"] = "Würfe"
T["Roll"] = "Würfeln"
T["Join"] = "Mitmachen"
T["Leave"] = "Verlassen"
T["Mark as paid"] = "Als bezahlt markieren"
T["Paid"] = "Bezahlt"
T["%s rolls |cffffffff%d|r (1-%d)%s"] = "%s würfelt |cffffffff%d|r (1-%d)%s"
T["  reported"] = "  gemeldet"
T["Winner"] = "Gewinner"
T["Pays %dg"] = "Zahlt %dg"
T["Out"] = "Raus"
T["Rolling 1-"] = "Würfelt 1-"
T["To roll"] = "Muss würfeln"
T["Host: %s%s"] = "Gastgeber: %s%s"
T["   Start: 1-"] = "   Start: 1-"
T["Roll 1-"] = "Würfeln 1-"
T["%s owes %s"] = "%s schuldet %s"
T["To: %s\n%s hosted by %s on %s\n%s"] = "An: %s\n%s von %s am %s\n%s"
T["Paid (marked by "] = "Bezahlt (markiert von "
T["Not paid yet"] = "Noch nicht bezahlt"
T["You owe %s, you are owed %s"] = "Du schuldest %s, dir wird %s geschuldet"
T["Maximum roll (gold)"] = "Höchster Wurf (Gold)"
T["Stake (gold)"] = "Einsatz (Gold)"
T["Invite"] = "Einladen"
T["Invite (%d)"] = "Einladen (%d)"
T["Invites everyone who answered 'Coming' and is online, tanks and healers first. The party becomes a raid by itself."] = "Lädt alle ein, die mit 'Komme' geantwortet haben und online sind, Tanks und Heiler zuerst. Die Gruppe wird von selbst zum Schlachtzug."
T["Shift-click: also 'Late / maybe'."] = "Umschalt-Klick: auch 'Später / vielleicht'."
T["To invite"] = "Einzuladen"
T["Already in your group"] = "Schon in deiner Gruppe"
T["Offline"] = "Offline"
T["Only the group leader or a raid assistant can invite."] = "Nur der Gruppenleiter oder ein Schlachtzugsassistent kann einladen."
T["Signed up but offline: %s"] = "Angemeldet, aber offline: %s"
T["Nobody to invite: everyone who signed up is offline or already in your group."] = "Niemand einzuladen: alle Angemeldeten sind offline oder schon in deiner Gruppe."
T["Inviting %d: %s"] = "Lade %d ein: %s"
T["Stopped inviting, the raid didn't form in time. Not invited: %s"] = "Einladen abgebrochen, der Schlachtzug kam nicht rechtzeitig zustande. Nicht eingeladen: %s"
T["Demo mode: nothing is rolled or sent."] = "Demo-Modus: nichts wird gewürfelt oder gesendet."
T["Demo mode: the window shows an invented guild, and nothing is sent. Type /iemon demo again to leave it (reloads the UI)."] = "Demo-Modus: das Fenster zeigt eine erfundene Gilde, und nichts wird gesendet. Gib /iemon demo erneut ein, um ihn zu beenden (lädt die Oberfläche neu)."
T["Setup check"] = "Einrichtungsprüfung"
T["Files are missing"] = "Dateien fehlen"
T["These libraries aren't installed: %s. Install the addon from CurseForge (or the CurseForge app). The 'Source code' download on GitHub doesn't include them."] = "Diese Bibliotheken sind nicht installiert: %s. Installiere das Addon über CurseForge (oder die CurseForge-App). Der Download 'Source code' auf GitHub enthält sie nicht."
T["Wrong game client"] = "Falscher Spielclient"
T["Iemon Crew is made for WoW Forever. This game client is missing what it needs"] = "Iemon Crew ist für WoW Forever gemacht. Diesem Spielclient fehlt, was es braucht"
T["ForeverDB is not installed"] = "ForeverDB ist nicht installiert"
T["Attunement quest chains need it. Install 'ForeverDB' from CurseForge (the CurseForge app does this automatically). Everything else works without it."] = "Die Questreihen der Zugänge brauchen es. Installiere 'ForeverDB' über CurseForge (die CurseForge-App macht das automatisch). Alles andere funktioniert ohne."
T["ForeverDB is disabled"] = "ForeverDB ist deaktiviert"
T["Attunement quest chains need it. Enable it here (the UI reloads) or in the AddOns list at the character screen."] = "Die Questreihen der Zugänge brauchen es. Aktiviere es hier (die Oberfläche lädt neu) oder in der AddOn-Liste bei der Charakterauswahl."
T["Enable and reload"] = "Aktivieren und neu laden"
T["Game feature missing"] = "Spielfunktion fehlt"
T["This client has no %s, so %s won't work."] = "Dieser Client hat kein %s, daher funktioniert %s nicht."
T["the settings page in the game options"] = "die Einstellungsseite in den Spieloptionen"
T["Not in a guild"] = "Nicht in einer Gilde"
T["Other guild"] = "Andere Gilde"
T["Don't show again"] = "Nicht mehr anzeigen"
T["Iemon Crew can't start until this is fixed:"] = "Iemon Crew kann erst starten, wenn das behoben ist:"
T["Iemon Crew works, but one part is limited:"] = "Iemon Crew funktioniert, aber ein Teil ist eingeschränkt:"
T["Setup check: everything Iemon Crew needs is there."] = "Einrichtungsprüfung: alles, was Iemon Crew braucht, ist da."
T["Bosses from game data; abilities datamined, types (?) unconfirmed. May change."] = "Bosse aus Spieldaten; Fähigkeiten ausgelesen, Typen (?) unbestätigt. Kann sich ändern."
T["Bosses (%d)"] = "Bosse (%d)"
T["About this raid"] = "Über diesen Raid"
T["Hover a boss marked (?) for its abilities."] = "Bosse mit (?) zeigen beim Überfahren ihre Fähigkeiten."
T["Entrances: Mount Hyjal, Winterspring,"] = "Eingänge: Hyjal, Winterquell,"
T["Blackmaw Hold (past Varrox Bleakhoof)."] = "Blackmaw Hold (hinter Varrox Bleakhoof)."
T["8 bosses; Sonya Darkhallow likely last."] = "8 Bosse; Sonya Darkhallow wohl zuletzt."
T["Raid weapons: Holy, vs Demons & Undead."] = "Raidwaffen: Heilig, gegen Dämonen & Untote."
T["Unknown (frost?)"] = "Unbekannt (Frost?)"
T["Replaced Deepscar Matriarch of the BlizzCon demo. No abilities in public data yet."] = "Ersetzt die Deepscar Matriarch aus der BlizzCon-Demo. Noch keine Fähigkeiten in den öffentlichen Daten."
T["Beast (spider)?"] = "Wildtier (Spinne)?"
T["Spider boss: expect poisons and webs (no abilities datamined yet)."] = "Spinnenboss: rechne mit Giften und Netzen (noch keine Fähigkeiten ausgelesen)."
T["Undead / Spirit?"] = "Untoter / Geist?"
T["Crystal giant?"] = "Kristallriese?"
T["Datamined crystal giant spells (Amethyst Cleave, Amethyst Expulsion, Phase Transition) are probably his."] = "Ausgelesene Zauber eines Kristallriesen (Amethyst Cleave, Amethyst Expulsion, Phase Transition) gehören wohl zu ihm."
T["Beast? (spider pair)"] = "Wildtier? (Spinnenpaar)"
T["Two bosses fought together."] = "Zwei Bosse, die zusammen bekämpft werden."
T["Humanoid / Undead?"] = "Humanoid / Untoter?"
T["Likely the final boss: the only one with a kill statistic in the client."] = "Wohl der Endboss: der einzige mit einer Kill-Statistik im Client."
T["Chillhowl? (frost, unconfirmed)"] = "Chillhowl? (Frost, unbestätigt)"
T["barrow spirits & undead (shadow)"] = "Hügelgrabgeister & Untote (Schatten)"
T["Amethrax? (crystal magic)"] = "Amethrax? (Kristallmagie)"
T["removes a curse, disease, poison or magic effect every 5 sec"] = "entfernt alle 5 Sek. einen Fluch, eine Krankheit, ein Gift oder einen Magieeffekt"
T["removes a curse, a disease and a poison"] = "entfernt einen Fluch, eine Krankheit und ein Gift"
T["removes poisons (First Aid)"] = "entfernt Gifte (Erste Hilfe)"
T["stun & snare immunity (spiders' webs)"] = "immun gegen Betäubung & Verlangsamung (Spinnennetze)"
T["emergency heal (1050-1750)"] = "Notfallheilung (1050-1750)"
T["healers & casters: mana (1350-2250)"] = "Heiler & Zauberer: Mana (1350-2250)"
T["Forever flask: bonus in Hyjal & Barrow Deeps"] = "Forever-Fläschchen: Bonus in Hyjal & Barrow Deeps"
T["+1200 max health (tanks)"] = "+1200 max. Gesundheit (Tanks)"
T["+2000 max mana (healers)"] = "+2000 max. Mana (Heiler)"
T["+150 spell damage (casters)"] = "+150 Zauberschaden (Zauberer)"
T["+25 agility, +2% crit (physical)"] = "+25 Beweglichkeit, +2% krit. (physisch)"
T["+25 strength (melee)"] = "+25 Stärke (Nahkampf)"
T["+18 strength & stamina (tanks, melee)"] = "+18 Stärke & Ausdauer (Tanks, Nahkampf)"
T["+35 spell damage (casters)"] = "+35 Zauberschaden (Zauberer)"
T["+40 shadow damage (warlocks, shadow priests)"] = "+40 Schattenschaden (Hexenmeister, Schattenpriester)"
T["+40 fire damage (fire mages, warlocks)"] = "+40 Feuerschaden (Feuermagier, Hexenmeister)"
T["+15 frost damage (frost mages)"] = "+15 Frostschaden (Frostmagier)"
T["+12 mana every 5 sec (healers)"] = "+12 Mana alle 5 Sek. (Heiler)"
T["+18 intellect & spirit (healers)"] = "+18 Intelligenz & Willenskraft (Heiler)"
T["+450 armor (tanks)"] = "+450 Rüstung (Tanks)"
T["opens Vord'anaar Prison inside (datamined)"] = "öffnet das Vord'anaar-Gefängnis darin (ausgelesen)"
T["At the summit of Mount Hyjal."] = "Auf dem Gipfel des Hyjal."
T["Route: Everlook, Darkwhisper Gorge,"] = "Weg: Ewige Warte, Darkwhisper Gorge,"
T["then the Summit of Eternity flight point."] = "dann Flugpunkt Summit of Eternity."
T["13 bosses; The Wild King likely last."] = "13 Bosse; The Wild King wohl zuletzt."
T["Fear answers: Fear Ward, Tremor Totem."] = "Gegen Furcht: Furchtzauberschutz, Totem des Erdstoßes."
T["An ancient of decay: expect disease or nature damage (no abilities datamined yet)."] = "Ein Urtum des Verfalls: rechne mit Krankheit oder Naturschaden (noch keine Fähigkeiten ausgelesen)."
T["Datamined: Time-Lost Arrow."] = "Ausgelesen: Time-Lost Arrow."
T["Datamined: Everlasting Bond (shared health), Elune's Grace."] = "Ausgelesen: Everlasting Bond (geteilte Gesundheit), Elune's Grace."
T["Datamined: Renewing Fog."] = "Ausgelesen: Renewing Fog."
T["Datamined: Rotting Spit (nature damage over time), Unstable Possession."] = "Ausgelesen: Rotting Spit (Naturschaden über Zeit), Unstable Possession."
T["Datamined: Soul Tether, souls that deal shadow damage, Aura of Fear."] = "Ausgelesen: Soul Tether, Seelen mit Schattenschaden, Aura of Fear."
T["Datamined: Lunar and Umbral Mark (collapse when they expire), Starfall, Lunar Cascade (knockback), Singularity (pull). Spread out."] = "Ausgelesen: Lunar und Umbral Mark (brechen beim Ablaufen zusammen), Starfall, Lunar Cascade (Rückstoß), Singularity (Heranziehen). Verteilt euch."
T["Datamined: Crystallize, which makes him take extra fire damage."] = "Ausgelesen: Crystallize, danach nimmt er mehr Feuerschaden."
T["Datamined: Unstable Dream, Emerald Stasis, Dreamless Waking (stun)."] = "Ausgelesen: Unstable Dream, Emerald Stasis, Dreamless Waking (Betäubung)."
T["Likely the final boss (only kill statistic). Datamined: Dreadful Screech (area fear), Dire Laceration (bleed, less healing taken), Wild Form, Convoke the Spirits."] = "Wohl der Endboss (einzige Kill-Statistik). Ausgelesen: Dreadful Screech (Flächenfurcht), Dire Laceration (Blutung, weniger erhaltene Heilung), Wild Form, Convoke the Spirits."
T["Anara Chillwind: Starfall (arcane)"] = "Anara Chillwind: Starfall (Arkan)"
T["Kathris the Haunted: shadow souls"] = "Kathris the Haunted: Schattenseelen"
T["Gharalis: Rotting Spit (nature)"] = "Gharalis: Rotting Spit (Natur)"
T["Anara Chillwind? (frost, unconfirmed)"] = "Anara Chillwind? (Frost, unbestätigt)"
T["disease & poison (Ancient of Decay?, Gharalis)"] = "Krankheit & Gift (Ancient of Decay?, Gharalis)"
T["Nythus: Dreamless Waking (stun), roots"] = "Nythus: Dreamless Waking (Betäubung), Wurzeln"
T["+40 fire damage: Elder Minderel takes extra fire damage"] = "+40 Feuerschaden: Elder Minderel nimmt mehr Feuerschaden"
T["Dustwallow Marsh. Every member needs the"] = "Düstermarschen. Jedes Mitglied braucht das"
T["Drakefire Amulet in their bags to enter."] = "Drachenfeueramulett in der Tasche."
T["Three phases: fire breaths, fireballs, fear."] = "Drei Phasen: Feueratem, Feuerbälle, Furcht."
T["Phase 1: tank & fire breath. Phase 2: airborne, fireballs and whelps. Phase 3: Deep Breath, Bellowing Roar (fear), lava eruptions."] = "Phase 1: Tank & Feueratem. Phase 2: in der Luft, Feuerbälle und Welpen. Phase 3: Tiefer Atem, Dröhnendes Gebrüll (Furcht), Lavaausbrüche."
